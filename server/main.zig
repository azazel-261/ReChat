const std = @import("std");
const net = std.Io.net;

const server = @import("server.zig");
const context = @import("context.zig");
var allocator: std.mem.Allocator = undefined;

pub fn main(init: std.process.Init) !void {
    allocator = std.heap.page_allocator;
    const port: u16 = 4004;

    const address = try net.IpAddress.parseIp4("127.0.0.1", port);
    var ctx: context.ServerContext = .{};

    var s = try server.Server.init(allocator, init.io, address);
    
    ctx.server = &s;
    ctx.server.?.main_thread(allocator, init.io, &ctx);
    
    ctx.server.?.deinit(allocator, init.io);
    std.debug.print("Server shut down\n", .{});
}