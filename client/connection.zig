const std = @import("std");
const base = @import("RCBase");
const main = @import("main.zig");

pub const ListenerContext = struct {
    active: bool = true
};

pub const Connection = struct {
    stream: std.Io.net.Stream,

    reader: std.Io.net.Stream.Reader,
    writer: std.Io.net.Stream.Writer,

    pub fn transmit(self: *Connection, allocator: std.mem.Allocator, data: base.types.DataExchange) !void {
        const str = try data.serialize(allocator);
        defer allocator.free(str);
        
        _ = try self.stream_writer.interface.write(str);
        _ = try self.stream_writer.interface.write("\x00");
    }
    
    pub fn init(allocator: std.mem.Allocator, io: std.Io, stream: std.Io.net.Stream) !Connection {
        const reader_buf = try allocator.alloc(u8, 1024);
        const writer_buf = try allocator.alloc(u8, 1024);

        return .{
            .stream = stream,
            .reader = stream.reader(io, reader_buf),
            .writer = stream.writer(io, writer_buf),
        };
    }

    pub fn deinit(self: *Connection, allocator: std.mem.Allocator, io: std.Io) void {
        self.stream.close(io);
        
        allocator.free(self.reader.interface.buffer);
        allocator.free(self.writer.interface.buffer);
    }

    pub fn from_str(allocator: std.mem.Allocator, io: std.Io, ip_str: []const u8, port_str: []const u8) !Connection {
        const port = std.fmt.parseInt(u16, port_str, 10) catch return error.InvalidPort;
        const ip = std.Io.net.IpAddress.parse(ip_str, port) catch return error.InvalidIP;

        const stream = try ip.connect(io, .{
            .mode = .stream
        });

        return try init(allocator, io, stream);
    }
};

pub fn handle_incoming_data(data: []u8, allocator: std.mem.Allocator, io: std.Io) !void {
    var exchange = try base.types.DataExchange.deserialize(allocator, data);
    defer exchange.deinit(allocator);

    main.stdout_lock.lock(io) catch return;
    switch (exchange.payload) {
        .err => |err| {
            std.debug.print("Server returned error: {s}\n", .{err.description});
        },
        .msg_broadcast => |msg| {
            std.debug.print("<{s}> {s}\n", .{msg.author, msg.message});
        },
        else => {}
    }
    main.stdout_lock.unlock(io);
} 

pub fn listener_thread(conn: *Connection, context: *ListenerContext, allocator: std.mem.Allocator, io: std.Io) void {
    var reader = &conn.reader.interface;

    while (context.active) {
        var allocating: std.Io.Writer.Allocating = .init(allocator);
        defer allocating.deinit();

        _ = reader.streamDelimiter(&allocating.writer, 0) catch |err| {
            std.debug.print("Reader error: {}\n", .{err});
            break;
        };

        reader.toss(1);

        const received_data = allocating.written();

        handle_incoming_data(@constCast(received_data), allocator, io) catch |err| {
            std.debug.print("Deserialization error: {}\n", .{err});
            break;
        };
    }

    context.active = false;
}