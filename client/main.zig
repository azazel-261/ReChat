const std = @import("std");
const net = std.Io.net;
const base = @import("RCBase");
const listener = @import("connection.zig");

var default_allocator: std.mem.Allocator = undefined;
pub var stdout_lock = std.Io.Mutex.init;

pub fn take_user_input(allocator: std.mem.Allocator, io: std.Io) ![] u8 {
    var buffer: [1024]u8 = undefined;
    var stdin_scanner = std.Io.File.stdin().reader(io, &buffer);
    return try allocator.dupe(u8, try stdin_scanner.interface.takeDelimiter('\n') orelse try allocator.dupe(u8, ""));
}

pub fn main(init: std.process.Init) !void {
    default_allocator = std.heap.page_allocator;

    std.debug.print("Welcome to the ReChat client v0.0000000001\n\n", .{});

    std.debug.print("Please, provide the target server address:\n> ", .{});
    const addr = try take_user_input(default_allocator, init.io);
    defer default_allocator.free(addr);

    const port: u16 = 4004;
    const address = net.IpAddress.parseIp4(addr, port) catch {
        std.debug.print("Incorrect IPv4 address\n", .{});
        return;
    };

    var conn = try default_allocator.create(listener.Connection);
    conn.* = listener.Connection.init(default_allocator, init.io, try address.connect(init.io, .{
        .mode = net.Socket.Mode.stream
    })) catch {
        std.debug.print("Failed to connect\n", .{});
        return;
    };
    
    std.debug.print("Enter your username:\n> ", .{});
    const username = try take_user_input(default_allocator, init.io);
    defer default_allocator.free(username);
    if(username.len == 0) {
        std.debug.print("Cannot have an empty username!\n", .{});
        return;
    }

    const thread_ctx = try default_allocator.create(listener.ListenerContext);
    thread_ctx.* = .{};
    _ = try std.Thread.spawn(.{}, listener.listener_thread, .{conn, thread_ctx, default_allocator, init.io});
    
    const reg_exch: base.types.DataExchange = .{
        .payload = .{
            .register = .{ .username = username }
        }
    };
    const reg_str = try reg_exch.serialize(default_allocator);
    defer default_allocator.free(reg_str);
    
    _ = try conn.writer.interface.write(reg_str);
    _ = try conn.writer.interface.write("\x00");
    try conn.writer.interface.flush();

    while (true) {
        default_allocator.free(try take_user_input(default_allocator, init.io));
        try stdout_lock.lock(init.io);
        
        std.debug.print("> ", .{});
        
        const message = try take_user_input(default_allocator, init.io);
        defer default_allocator.free(message);

        stdout_lock.unlock(init.io);

        const msg_exch: base.types.DataExchange = .{
            .payload = .{
                .msg_create = .{ .message = @constCast(message) }
            }
        };
        const msg_str = try msg_exch.serialize(default_allocator);
        defer default_allocator.free(msg_str);

        _ = try conn.writer.interface.write(msg_str);
        _ = try conn.writer.interface.write("\x00");
        try conn.writer.interface.flush();
    }
}