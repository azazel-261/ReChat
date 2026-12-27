const std = @import("std");
const dvui = @import("dvui");
const ui = @import("ui.zig");
const base = @import("RCBase");
const connection = @import("connection.zig");

pub const ChatScreenContext = struct {
    messages: std.ArrayList(base.types.Message),

    pub fn init(allocator: std.mem.Allocator) !ChatScreenContext {
        return .{
            .messages = std.ArrayList(base.types.Message).initCapacity(allocator, 0)
        };
    }
    pub fn deinit(self: *ChatScreenContext, allocator: std.mem.Allocator) void {
        self.messages.deinit(allocator);
    }
};

pub fn chat_screen() ?dvui.App.Result {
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
        .expand = .both
    });
    message_box(.{
        .author = @constCast("zya"),
        .message = @constCast("hello")
    });
    message_container.deinit();

    const message_entry = dvui.textEntry(@src(), .{
        .multiline = true,
        .placeholder = "Write a message...",
        .scroll_vertical = true,
        .break_lines = true
    }, .{
        .expand = .horizontal,
        .gravity_y = 1,
        .max_size_content = .height(100)
    });
    const message = message_entry.textGet();
    _ = message;
    message_entry.deinit();
    
    return .ok;
}

fn message_box(message: base.types.Message) void {
    const container = dvui.box(@src(), .{}, .{
        .expand = .horizontal,
        .color_border = .fromHex("#5757cf"),
        .border = .all(1),
        .margin = .all(5)
    });

    dvui.label(@src(), "{s}", .{message.author}, .{});
    dvui.label(@src(), "{s}", .{message.message}, .{});

    defer container.deinit();
}

pub fn ui_handle_incoming_data() !void {

}

pub fn ui_listener_thread() void {

}