const std = @import("std");
const net = std.Io.net;
const base = @import("RCBase");
const listener = @import("connection.zig");
const ui = @import("ui.zig");
const dvui = @import("dvui");

pub var allocator: std.mem.Allocator = undefined;

pub const dvui_app: dvui.App = .{ .config = .{
    .options = .{
        .size = .{ .w = 400.0, .h = 600.0 },
        .min_size = .{ .w = 400.0, .h = 600.0 },

        .title = "ReChat client",
        .app = "ReChatClientUI",
        .org = "org.zya.rechat",

        .window_init_options = .{ .theme = dvui.Theme.builtin.adwaita_light }
    },
}, .frameFn = app_frame, .initFn = app_init, .deinitFn = app_deinit };

pub const main = dvui.App.main;
pub const panic = dvui.App.panic;

pub const std_options: std.Options = .{
    .logFn = dvui.App.logFn,

    .log_scope_levels = &.{.{
        .scope = .scope,
        .level = .debug,
    }},
};

pub fn app_init(win: *dvui.Window) !void {
    _ = win;
    allocator = dvui.App.main_init.?.gpa;
    try ui.init_app_context(allocator);
}

pub fn app_deinit(win: *dvui.Window) void {
    _ = win;
    ui.deinit_app_context(allocator);
}

pub fn app_frame() !dvui.App.Result {
    const bg = dvui.box(@src(), .{}, .{ 
        .expand = .both,
        .background = true,
        .max_size_content = .height(dvui.windowRect().h)
    });
    defer bg.deinit();

    if (switch (ui.get_app_context().state) {
        .CONNECT => ui.connect_screen.connect_screen(),
        .LOGIN => ui.register_screen.register_screen(),
        .CHAT => ui.chat_screen.chat_screen(),
    }) |res| {
        return res;
    }
    return .ok;
}
