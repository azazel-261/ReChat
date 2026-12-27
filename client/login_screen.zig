const std = @import("std");
const dvui = @import("dvui");
const ui = @import("ui.zig");
const base = @import("base");

const connection = @import("connection.zig");

pub const LoginScreenContext = struct { name_error: bool = false };

pub fn login_screen() ?dvui.App.Result {
    const ctx = ui.get_app_context();

    const main = dvui.box(@src(), .{ .dir = .vertical }, .{ .padding = .{ .h = 10, .w = 10, .x = 10, .y = 10 }, .expand = .horizontal, .gravity_y = 0.5 });

    defer main.deinit();

    dvui.labelNoFmt(@src(), "Name:", .{}, .{});
    const name_entry = dvui.textEntry(@src(), .{
        .placeholder = "Username"
    }, .{ .expand = .horizontal, .label = .{ .text = "Name" }, .color_border = if (ctx.state_ctx.loginScreenContext.name_error) .fromHex("#FF0000") else null });

    const username = name_entry.textGet();

    name_entry.deinit();

    if (dvui.button(@src(), "Continue", .{}, .{ .expand = .horizontal })) {
        ctx.state_ctx.loginScreenContext.name_error = false;
        if (username.len <= 0) {
            ctx.state_ctx.loginScreenContext.name_error = true;
        }

        ctx.conn.?.clear_pending_messages();
        ctx.conn.?.transmit(ctx.allocator, .{ .payload = .{ .register = .{ .username = username } } }) catch {};
        if (!connection.wait_for_ack_timeout(ctx.allocator, &ctx.conn.?, 1000)) {
            ctx.*.state_ctx = .{ .connectScreenContext = .{ .error_msg = "Server failed to respond" } };
            ctx.*.state = .CONNECT;
            dvui.refresh(null, @src(), null);
            return .ok;
        }
        ctx.*.state_ctx = .{ .none = {} };
        ctx.*.state = .CHAT;
        dvui.refresh(null, @src(), null); 
    }

    return .ok;
}
