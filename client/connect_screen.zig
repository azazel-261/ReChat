const std = @import("std");
const dvui = @import("dvui");
const ui = @import("ui.zig");
const connection = @import("connection.zig");

pub const ConnectScreenContext = struct {
    ip_error: bool = false,
    port_error: bool = false,
    error_msg: []const u8 = "",
};

pub fn connect_screen() ?dvui.App.Result {
    const ctx = ui.get_app_context();

    const main = dvui.box(@src(), .{ .dir = .vertical }, .{ .padding = .{ .h = 10, .w = 10, .x = 10, .y = 10 }, .expand = .horizontal, .gravity_y = 0.5 });

    defer main.deinit();
    dvui.labelNoFmt(@src(), "ReChat GUI v0.0.2", .{}, .{
        .font = .{
            .size = 24
        }
    });

    dvui.labelNoFmt(@src(), "Server IP address: ", .{}, .{});
    const ip_entry = dvui.textEntry(@src(), .{ .scroll_vertical = false, .placeholder = "Ip (e.g. 127.0.0.1)" }, .{ .expand = .horizontal, .color_border = if (ctx.state_ctx.connectScreenCtx.ip_error) .{ .color = .fromHex("#FF0000") } else null });
    const ip = ip_entry.textGet();
    const ip_entry_enter = ip_entry.enter_pressed;
    ip_entry.deinit();

    dvui.labelNoFmt(@src(), "Port: ", .{}, .{});
    const port_entry = dvui.textEntry(@src(), .{ .scroll_vertical = false, .placeholder = "Port (e.g. 4004)" }, .{ .expand = .horizontal, .color_border = if (ctx.state_ctx.connectScreenCtx.port_error) .{ .color = .fromHex("#FF0000") } else null });
    const port = port_entry.textGet();
    const port_entry_enter = port_entry.enter_pressed;
    port_entry.deinit();

    if (ctx.state_ctx.connectScreenCtx.error_msg.len > 0) {
        const msg_box = dvui.box(@src(), .{}, .{
            .expand = .horizontal,
            .corners = .round(5),
            .color_border = .{ .color = .fromHex("#FF0000") },
            // .color_fill = .{ .color = .fromHex("#ff6464")},
            .border = .all(1),
            .margin = .all(3),
            .background = true,
        });
        defer msg_box.deinit();

        dvui.label(@src(), "{s}", .{ctx.state_ctx.connectScreenCtx.error_msg}, .{});
    }

    if (dvui.button(@src(), "Connect", .{}, .{ .expand = .horizontal }) or ip_entry_enter or port_entry_enter) {
        ctx.state_ctx.connectScreenCtx.ip_error = false;
        ctx.state_ctx.connectScreenCtx.port_error = false;
        ctx.state_ctx.connectScreenCtx.error_msg = "";

        dvui.log.info("Acquiring a connection...", .{});
        if (connection.Connection.from_str(ctx.allocator, dvui.App.main_init.?.io, ip, port)) |*conn| {
            dvui.App.main_init.?.io.sleep(.fromSeconds(1), .awake) catch {};
            dvui.log.info("Testing connection...", .{});
            if (connection.test_connection(ctx.allocator, dvui.App.main_init.?.io, @constCast(conn), 500)) {
                ctx.*.conn = conn.*;
                dvui.log.info("Connection init", .{});
                ctx.*.state_ctx = .{ .registerScreenCtx = .{} };
                ctx.*.state = .LOGIN;
                dvui.refresh(null, @src(), null);
                return .ok;
            } else {
                conn.*.deinit(ctx.allocator, dvui.App.main_init.?.io);
                ctx.*.state_ctx.connectScreenCtx.error_msg = "Connection refused heartbeat";
                dvui.log.err("Connection test fail", .{});
            }
        } else |err| {
            switch (err) {
                error.InvalidIP => {
                    dvui.log.warn("Invalid IP", .{});
                    ctx.*.state_ctx.connectScreenCtx.ip_error = true;
                },
                error.InvalidPort => {
                    dvui.log.warn("Invalid Port", .{});
                    ctx.*.state_ctx.connectScreenCtx.port_error = true;
                },
                else => {
                    ctx.*.state_ctx.connectScreenCtx.error_msg = "Failed to connect";
                    dvui.log.warn("Error: {}", .{err});
                },
            }
        }
    }

    return .ok;
}
