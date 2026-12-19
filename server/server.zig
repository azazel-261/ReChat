const std = @import("std");
const handler = @import("conn_handler.zig");

pub const Server = struct {
    server: std.Io.net.Server,
    threads: std.ArrayList(handler.ConnectionThread),
    running: bool = true
};

pub fn server_main_thread(allocator: std.mem.Allocator, io: std.Io, host: std.Io.net.IpAddress) !void {
    var server: Server = .{
        .server = try host.listen(io, .{
            .reuse_address = true
        }),
        .threads = try std.ArrayList(handler.ConnectionThread).initCapacity(allocator, 5)
    };
    while(server.running) {
        const client = server.server.accept(io) catch |err| {
            std.debug.print("Failed to accept with error {}\n", .{err});
            continue;
        };
        const conn_data = handler.Connection.init(allocator, io, client) catch |err| {
            std.debug.print("Failed to init connection data with error {}", .{err});
            continue;
        };
        const thread = std.Thread.spawn(.{}, handler.connection_handler_thread, .{conn_data}) catch |err| {
            std.debug.print("Failed to start handler thread with error {}\n", .{err});
            continue;
        };
        try server.threads.append(allocator, .{
            .data = conn_data,
            .thread = thread
        });
    }
}