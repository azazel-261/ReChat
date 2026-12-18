const std = @import("std");
const net = std.Io.net;
const base = @import("RCBase");

pub fn main(init: std.process.Init) !void {
    _ = init;
    const exchange: base.types.DataExchange = .{
        .type = base.types.ExchangeType.MSG_CREATE,
        .payload = .{
            .msg_create = .{
                .message = "Hellowww"
            }
        }
    };
    const str = try exchange.serialize(std.heap.page_allocator);
    std.debug.print("Serialized: {s}\n", .{str});
    const deserialized = try base.types.DataExchange.deserialize(std.heap.page_allocator, str);
    std.debug.print("Deserialized: {any}, payload: {s}\n", .{deserialized, deserialized.payload.msg_create.message});
    // const ip = [_]u8{127, 0, 0, 1};
    // const port: u16 = 4004;
    // 
    // const address = try net.IpAddress.parseIp4("127.0.0.1", port);
    // const conn = try address.connect(init.io, .{
    //     .mode = net.Socket.Mode.stream
    // });
    // 
    // defer conn.close(init.io);
    // 
    // var buffer: [1024]u8 = undefined;
    // var writer = conn.writer(init.io, &buffer);
    // 
    // _ = try writer.interface.write("Hello from the client!");
    // try writer.interface.flush();
}