const std = @import("std");
const dvui = @import("dvui");
const ui = @import("ui.zig");
const base = @import("base");

const connection = @import("connection.zig");

pub const RegisterScreenContext = struct { name_error: bool = false };

pub fn register_screen() ?dvui.App.Result {
    const ctx = ui.get_app_context();

    const main = dvui.box(@src(), .{ .dir = .vertical }, .{ .padding = .{ .h = 10, .w = 10, .x = 10, .y = 10 }, .expand = .horizontal, .gravity_y = 0.5 });

    defer main.deinit();

    dvui.labelNoFmt(@src(), "Name:", .{}, .{});
    const name_entry = dvui.textEntry(@src(), .{ .placeholder = "Username" }, .{ .expand = .horizontal, .label = .{ .text = "Name" }, .color_border = if (ctx.state_ctx.registerScreenCtx.name_error) .fromHex("#FF0000") else null });

    const name_entry_enter = name_entry.enter_pressed;
    const username = name_entry.textGet();

    name_entry.deinit();

    if (dvui.button(@src(), "Continue", .{}, .{ .expand = .horizontal }) or name_entry_enter) {
        register: {
            ctx.state_ctx.registerScreenCtx.name_error = false;
            if (username.len <= 0) {
                ctx.state_ctx.registerScreenCtx.name_error = true;
                break :register;
            }

            ctx.conn.?.clear_pending_messages();
            ctx.conn.?.transmit(ctx.allocator, .{ .payload = .{ .register = .{ .username = username } } }) catch {};
            if (!connection.wait_for_ack_timeout(ctx.allocator, &ctx.conn.?, 1000)) {
                ctx.*.state_ctx = .{ .connectScreenCtx = .{ .error_msg = "Server failed to respond" } };
                ctx.*.state = .CONNECT;
                dvui.refresh(null, @src(), null);
                return .ok;
            }
            ctx.*.state_ctx = .{ .chatScreenCtx = ui.chat_screen.ChatScreenContext.init(ctx.allocator) catch {
                dvui.log.err("Failed to init chat context", .{});
                return .close;
            } };
            ctx.*.state = .CHAT;
            dvui.refresh(null, @src(), null);
            _ = std.Thread.spawn(.{}, ui.chat_screen.ui_listener_thread, .{}) catch {
                dvui.log.err("Failed to start the listener thread", .{});
            };
        }
    }

    return .ok;
}
