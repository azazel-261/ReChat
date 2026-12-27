const std = @import("std");
const dvui = @import("dvui");
const connection = @import("connection.zig");

const AppState = enum {
    CONNECT,
    TEST_CONNECTION,
    LOGIN,
    CHAT
};

const ConnectScreenContext = struct {
    ip_error: bool = false,
    port_error: bool = false, 
    error_msg: []const u8 = "",
};

const StateContext = union {
    none: void,
    connectScreenContext: ConnectScreenContext  
};

const AppContext = struct {
    allocator: std.mem.Allocator = std.heap.page_allocator,
    state: AppState = .CONNECT,
    state_ctx: StateContext = .{ .none = {} },
    
    conn: ?connection.Connection = null
};

var context: ?*AppContext = undefined;
pub fn init_app_context(allocator: std.mem.Allocator) !void {
    context = try allocator.create(AppContext);
    context.?.* = .{
        .state_ctx = .{ .connectScreenContext = .{} }
    };
}

pub fn get_app_context() *AppContext {
    return context orelse @panic("FATAL: lost app context");
}

pub fn deinit_app_context(allocator: std.mem.Allocator) void {
    allocator.destroy(context.?);
} 

pub fn connect_screen() ?dvui.App.Result {
    const ctx = get_app_context();

    const main = dvui.box(@src(), .{
        .dir = .vertical
    }, .{
        .padding = .{
            .h = 10,
            .w = 10,
            .x = 10,
            .y = 10
        },
        .expand = .horizontal,
        .gravity_y = 0.5
    });

    defer main.deinit();
    dvui.labelNoFmt(@src(), "Server IP address: ", .{}, .{});
    const ip_entry = dvui.textEntry(@src(), .{
        .scroll_vertical = false
    }, .{
        .expand = .horizontal,
        .label = .{ .text = "IP address" },
        .color_border = if (ctx.state_ctx.connectScreenContext.ip_error) .{ .color = .fromHex("#FF0000") } else null
    });
    const ip = ip_entry.textGet();
    ip_entry.deinit();

    dvui.labelNoFmt(@src(), "Port: ", .{}, .{});
    const port_entry = dvui.textEntry(@src(), .{
        .scroll_vertical = false
    }, .{
        .expand = .horizontal,
        .label = .{ .text = "IP address" },
        .color_border = if (ctx.state_ctx.connectScreenContext.port_error) .{ .color = .fromHex("#FF0000") } else null
    });
    const port = port_entry.textGet();
    port_entry.deinit();

    if(ctx.state_ctx.connectScreenContext.error_msg.len > 0) {
        const msg_box = dvui.box(@src(), .{}, .{
            .expand = .horizontal,
            .color_border = .{ .color = .fromHex("#FF0000") },
            .color_fill = .{ .color = .fromHex("#ff6464")},
            .background = true
        });
        defer msg_box.deinit();

        dvui.label(@src(), "{s}", .{ctx.state_ctx.connectScreenContext.error_msg}, .{});
    }

    if(dvui.button(@src(), "Connect", .{}, .{
        .expand = .horizontal
    })) {
        ctx.state_ctx.connectScreenContext.ip_error = false;
        ctx.state_ctx.connectScreenContext.port_error = false;
        ctx.state_ctx.connectScreenContext.error_msg = "";

        dvui.log.info("Acquiring a connection...", .{});
        if(connection.Connection.from_str(ctx.allocator, 
        dvui.App.main_init.?.io, 
        ip, 
        port)) |*conn| {
            dvui.log.info("Testing connection...", .{});
            if(connection.test_connection(ctx.allocator, dvui.App.main_init.?.io, @constCast(conn), 500)) {
                get_app_context().*.conn = conn.*;
                dvui.log.info("Connection init", .{});
            } else {
                conn.*.deinit(ctx.allocator, dvui.App.main_init.?.io);
                ctx.*.state_ctx.connectScreenContext.error_msg = "Connection refused heartbeat";
                dvui.log.err("Connection test fail", .{});
            }
        } else |err| {
            switch (err) {
                error.InvalidIP => {
                    dvui.log.warn("Invalid IP", .{});
                    ctx.*.state_ctx.connectScreenContext.ip_error = true;
                },
                error.InvalidPort => {
                    dvui.log.warn("Invalid Port", .{});
                    ctx.*.state_ctx.connectScreenContext.port_error = true;
                },
                else => {
                    ctx.*.state_ctx.connectScreenContext.error_msg = "Failed to connect";
                    dvui.log.warn("Error: {}", .{err});
                }
            }
        }
    }

    return .ok;
}
