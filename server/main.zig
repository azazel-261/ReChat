const std = @import("std");
const net = std.Io.net;

const server = @import("server.zig");

pub fn main(init: std.process.Init) !void {
    // const ip = [_]u8{127, 0, 0, 1};
    const port: u16 = 4004;

    const address = try net.IpAddress.parseIp4("127.0.0.1", port);

    try server.server_main_thread(std.heap.page_allocator, init.io, address);
//     var server = try address.listen(init.io, .{});
//     defer server.deinit(init.io);
// 
//     const buffer: []u8 = try init.gpa.alloc(u8, 1024);
//     defer init.gpa.free(buffer);
//     
//     const conn = try server.accept(init.io);
//     defer conn.close(init.io);
// 
//     var reader = conn.reader(init.io, buffer);
//     const result = try reader.interface.allocRemaining(init.gpa, .unlimited);
//     defer init.gpa.free(result);
//     
//     std.debug.print("Received {d} bytes: {s}\n", .{result.len, result});
    std.debug.print("Server shut down\n", .{});
}