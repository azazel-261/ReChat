const std = @import("std");
const dvui = @import("dvui");
const connection = @import("connection.zig");

const AppState = enum {
    CONNECT,
    TEST_CONNECTION,
    LOGIN,
    CHAT
};

const StateContext = union {
    
};

const AppContext = struct {
    allocator: std.mem.Allocator = std.heap.page_allocator,
    state: AppState = .CONNECT,
    state_ctx: ?StateContext = null,
    
    conn: ?connection.Connection = null
};

var context: ?*AppContext = undefined;
pub fn init_app_context(allocator: std.mem.Allocator) !void {
    context = try allocator.create(AppContext);
    context.?.* = .{};
}

pub fn get_app_context() *AppContext {
    return context orelse @panic("FATAL: lost app context");
}

pub fn deinit_app_context(allocator: std.mem.Allocator) void {
    allocator.destroy(context.?);
} 

pub fn connect_screen() ?dvui.App.Result {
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
    });
    const ip = ip_entry.textGet();
    ip_entry.deinit();

    dvui.labelNoFmt(@src(), "Port: ", .{}, .{});
    const port_entry = dvui.textEntry(@src(), .{
        .scroll_vertical = false
    }, .{
        .expand = .horizontal,
        .label = .{ .text = "IP address" },
    });
    const port = port_entry.textGet();
    port_entry.deinit();

    if(dvui.button(@src(), "Connect", .{}, .{
        .expand = .horizontal
    })) {
        const ctx = get_app_context();

        if(connection.Connection.from_str(ctx.allocator, 
        dvui.App.main_init.?.io, 
        ip, 
        port)) |*conn| {
            get_app_context().*.conn = conn.*;
            dvui.log.info("Connection init", .{});
            const testWriter = (&conn.writer.interface);
            if(@constCast(testWriter).flush()) |_| {
                dvui.log.info("Connection success", .{});
            } else |err| {
                dvui.log.warn("Connection error: {}", .{err});
            }
        } else |err| {
            switch (err) {
                error.InvalidIP => {
                    dvui.log.warn("Invalid IP", .{});
                },
                error.InvalidPort => {
                    dvui.log.warn("Invalid Port", .{});
                },
                else => {
                    dvui.log.warn("Error: {}", .{err});
                }
            }
        }
    }

    return .ok;
}
