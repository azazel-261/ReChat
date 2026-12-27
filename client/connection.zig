const std = @import("std");
const base = @import("RCBase");
const main = @import("main.zig");

pub const ListenerContext = struct { active: bool = true };

pub const Connection = struct {
    stream: std.Io.net.Stream,

    reader: std.Io.net.Stream.Reader,
    writer: std.Io.net.Stream.Writer,

    pub fn transmit(self: *Connection, allocator: std.mem.Allocator, data: base.types.DataExchange) !void {
        const str = try data.serialize(allocator);
        defer allocator.free(str);

        std.debug.print("Dispatching: {s}\n", .{str});

        _ = try self.writer.interface.write(str);
        _ = try self.writer.interface.write("\x00");
        try self.writer.interface.flush();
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

    pub fn deinit(self: *const Connection, allocator: std.mem.Allocator, io: std.Io) void {
        self.stream.close(io);

        allocator.free(self.reader.interface.buffer);
        allocator.free(self.writer.interface.buffer);
    }

    pub fn from_str(allocator: std.mem.Allocator, io: std.Io, ip_str: []const u8, port_str: []const u8) !Connection {
        const port = std.fmt.parseInt(u16, port_str, 10) catch return error.InvalidPort;
        const ip = std.Io.net.IpAddress.parse(ip_str, port) catch return error.InvalidIP;

        const stream = try ip.connect(io, .{
            .mode = .stream,
        });

        return try init(allocator, io, stream);
    }

    pub fn check_for_data(self: *const Connection, timeout: i32) bool {
        var fds = [_]std.posix.pollfd{.{
            .fd = self.stream.socket.handle,
            .events = std.posix.POLL.IN,
            .revents = 0,
        }};
        const res = std.posix.poll(&fds, timeout) catch return false;

        return res > 0;
    }

    pub fn clear_pending_messages(self: *Connection) void {
        while (true) {
            const res = self.check_for_data(0);
            if (!res) {
                std.debug.print("Nothing else to discard from stream\n", .{});
                break;
            }
            std.debug.print("Discarded: {s}\n", .{(self.reader.interface.takeDelimiter(0) catch break) orelse break});
        }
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
            std.debug.print("<{s}> {s}\n", .{ msg.author, msg.message });
        },
        else => {},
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

pub fn test_connection(allocator: std.mem.Allocator, io: std.Io, conn: *Connection, timeout: i32) bool {
    while (true) {
        const res = conn.check_for_data(0);
        if (!res) {
            std.debug.print("Nothing else to discard from stream\n", .{});
            break;
        }
        std.debug.print("Discarded: {s}\n", .{(conn.reader.interface.takeDelimiter(0) catch return false) orelse break});
    }

    conn.transmit(allocator, .{ .payload = .{ .heartbeat = .{} } }) catch return false;

    io.sleep(.fromMilliseconds(timeout), .awake) catch return false;

    std.debug.print("Checking for data...\n", .{});

    if (!conn.check_for_data(timeout)) {
        std.debug.print("No more data received!\n", .{});
        return false;
    }

    const data = (conn.reader.interface.takeDelimiter(0) catch return false) orelse return false;
    std.debug.print("Received data: {s}\n", .{data});

    const exch = base.types.DataExchange.deserialize(allocator, data) catch return false;
    defer exch.deinit(allocator);
    return exch.payload == .heartbeat;
}

pub fn wait_for_ack_timeout(allocator: std.mem.Allocator, conn: *Connection, timeout: i32) bool {
    if (!conn.check_for_data(timeout)) {
        std.debug.print("No data received!\n", .{});
        return false;
    }

    while (conn.check_for_data(0)) {
        const data = (conn.reader.interface.takeDelimiter(0) catch return false) orelse return false;
        std.debug.print("Received data: {s}\n", .{data});

        const exch = base.types.DataExchange.deserialize(allocator, data) catch return false;
        defer exch.deinit(allocator);
        if(exch.payload == .acknowledge) return true;
    }

    return false;
}
