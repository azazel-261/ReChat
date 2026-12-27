const std = @import("std");
const dvui = @import("dvui");
const connection = @import("connection.zig");

pub const connect_screen = @import("connect_screen.zig");
pub const login_screen = @import("login_screen.zig");
pub const chat_screen = @import("chat_screen.zig");

const AppState = enum {
    CONNECT,
    LOGIN,
    CHAT
};

const StateContext = union {
    none: void,
    connectScreenContext: connect_screen.ConnectScreenContext,
    loginScreenContext: login_screen.LoginScreenContext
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
