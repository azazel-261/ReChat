const std = @import("std");
const dvui = @import("dvui");
const ui = @import("ui.zig");
const base = @import("RCBase");
const connection = @import("connection.zig");

const message_history_size = 50;

pub const ChatScreenContext = struct {
    messages: std.ArrayList(base.types.Message),
    messages_lock: std.Io.Mutex = .init,
    conn_active: bool = true,

    pub fn init(allocator: std.mem.Allocator) !ChatScreenContext {
        return .{
            .messages = try .initCapacity(allocator, 0)
        };
    }
    pub fn deinit(self: *ChatScreenContext, allocator: std.mem.Allocator) void {
        self.messages.deinit(allocator);
    }
};

pub fn chat_screen() ?dvui.App.Result {
    const ctx = ui.get_app_context();

    const main = dvui.box(@src(), .{
        .dir = .vertical
    }, .{
        .padding = .{
            .h = 10,
            .w = 10,
            .x = 10,
            .y = 10
        },
        .expand = .both,
        .gravity_y = 0.5
    });

    defer main.deinit();

    const message_container = dvui.scrollArea(@src(), .{}, .{
        .expand = .both,
        .max_size_content = .height(dvui.windowRect().h * 0.7)
    });
    ctx.state_ctx.chatScreenCtx.messages_lock.lock(dvui.App.main_init.?.io) catch {};
    for(ctx.state_ctx.chatScreenCtx.messages.items, 0..) |msg, i| {
        switch (msg) {
            .user_message => |user_msg| message_box(user_msg, i),
            .server_message => |server_msg| server_message_box(server_msg, i)
        }
    }
    ctx.state_ctx.chatScreenCtx.messages_lock.unlock(dvui.App.main_init.?.io);
    message_container.deinit();

    const message_entry = dvui.textEntry(@src(), .{
        .multiline = true,
        .placeholder = "Write a message...",
        .scroll_vertical = true,
        .break_lines = true,
    }, .{
        .expand = .horizontal,
        .max_size_content = .height(dvui.windowRect().h * 0.2),
    });
    const entry_id = message_entry.data().id;

    if(dvui.dataGet(null, entry_id, "send", bool) == true) {
        msg_send: {
            if(message_entry.getText().len == 0) { break :msg_send; }
            
            const message = ctx.allocator.dupe(u8, message_entry.getText()) catch break :msg_send;
            defer ctx.allocator.free(message);

            message_entry.textSet("", false);
            ctx.conn.?.transmit(ctx.allocator, .{ 
                .payload = .{ .msg_create = .{ .message = message } } 
            }) catch break :msg_send;
        }
    }

    message_entry.deinit();

    if(dvui.button(@src(), "Send", .{}, .{
        .expand = .horizontal
    })) {
        dvui.dataSet(null, entry_id, "send", true);
        dvui.refresh(null, @src(), null);
    } else {
        dvui.dataSet(null, entry_id, "send", false);   
    }
    
    return .ok;
}

fn message_box(message: base.types.UserMessage, index: usize) void {
    const container = dvui.box(@src(), .{}, .{
        .expand = .horizontal,
        .color_border = .fromHex("#5757cf"),
        .border = .all(1),
        .corners = .round(3),
        .margin = .all(5),
        .id_extra = index
    });
    defer container.deinit();

    dvui.label(@src(), "{s}", .{message.author}, .{
        .font = .{ .weight = .bold },
        .id_extra = index
    });
    dvui.label(@src(), "{s}", .{message.message}, .{
        .id_extra = index
    });
}

fn server_message_box(message: base.types.ServerMessage, index: usize) void {
    const container = dvui.box(@src(), .{}, .{
        .expand = .horizontal,
        .color_border = .fromHex("#5757cf"),
        .background = true,
        .color_fill = .fromHex("#aaaaff"),
        .border = .all(1),
        .corners = .round(3),
        .margin = .all(5),
        .id_extra = index
    });
    defer container.deinit();

    dvui.label(@src(), "{s}", .{message.message}, .{
        .id_extra = index,
        .gravity_x = 0.5
    });
}

pub fn ui_handle_incoming_data(data: []u8) !void {
    const ctx = ui.get_app_context();
    const exch = try base.types.DataExchange.deserialize(ctx.allocator, data);
    defer exch.deinit(ctx.allocator);

    switch (exch.payload) {
        .user_msg_broadcast => |msg| {
            ctx.state_ctx.chatScreenCtx.messages_lock.lock(dvui.App.main_init.?.io) catch {};

            if(ctx.state_ctx.chatScreenCtx.messages.items.len >= message_history_size) {
                ctx.state_ctx.chatScreenCtx.messages.items[0].deinit(ctx.allocator);
                _ = ctx.state_ctx.chatScreenCtx.messages.orderedRemove(0);
            }
            try ctx.state_ctx.chatScreenCtx.messages.append(ctx.allocator, .{ .user_message = .{
                .author = try ctx.allocator.dupe(u8, msg.author),
                .message = try ctx.allocator.dupe(u8, msg.message)
            } });

            ctx.state_ctx.chatScreenCtx.messages_lock.unlock(dvui.App.main_init.?.io);
        },
        .server_msg_broadcast => |server_msg| {
            ctx.state_ctx.chatScreenCtx.messages_lock.lock(dvui.App.main_init.?.io) catch {};

            if(ctx.state_ctx.chatScreenCtx.messages.items.len >= message_history_size) {
                ctx.state_ctx.chatScreenCtx.messages.items[0].deinit(ctx.allocator);
                _ = ctx.state_ctx.chatScreenCtx.messages.orderedRemove(0);
            }
            try ctx.state_ctx.chatScreenCtx.messages.append(ctx.allocator, .{ .server_message = .{
                .message = try ctx.allocator.dupe(u8, server_msg.message)
            } });

            ctx.state_ctx.chatScreenCtx.messages_lock.unlock(dvui.App.main_init.?.io);
        },
        else => {}
    }
}

pub fn ui_listener_thread() void {
    const ctx = ui.get_app_context();
    var reader = &ctx.conn.?.reader.interface;

    while(ctx.state_ctx.chatScreenCtx.conn_active) {
        var allocating: std.Io.Writer.Allocating = .init(ctx.allocator);
        defer allocating.deinit();

        _ = reader.streamDelimiter(&allocating.writer, 0) catch break;
        reader.toss(1);

        const data = allocating.written();

        ui_handle_incoming_data(data) catch |err| {
            dvui.log.warn("Error handling server packet: {}", .{err});
        };
    }

    ctx.state_ctx.chatScreenCtx.conn_active = false;
    ctx.state_ctx.chatScreenCtx.deinit(ctx.allocator);
    ctx.state_ctx = .{ .connectScreenCtx = .{ .error_msg = "Connection terminated" } };
    ctx.state = .CONNECT;
}