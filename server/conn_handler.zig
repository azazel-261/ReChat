const std = @import("std");
const server_context = @import("context.zig");
const base = @import("RCBase");

pub const UserData = struct {
    username: []u8,

    pub fn deinit(self: *UserData, allocator: std.mem.Allocator) void {
        allocator.free(self.username);
    } 
};

pub const Connection = struct {
    stream: std.Io.net.Stream,
    
    stream_reader: std.Io.net.Stream.Reader,
    stream_writer: std.Io.net.Stream.Writer,

    active: bool = true,
    userdata: ?UserData,

    pub fn init(allocator: std.mem.Allocator, io: std.Io, stream: std.Io.net.Stream) !Connection {
        const reader_buf = try allocator.alloc(u8, 1024);
        const writer_buf = try allocator.alloc(u8, 1024);

        return .{
            .stream = stream,
            .stream_reader = stream.reader(io, reader_buf),
            .stream_writer = stream.writer(io, writer_buf),
            .userdata = null
        };
    }

    pub fn transmit(self: *Connection, allocator: std.mem.Allocator, data: base.types.DataExchange) !void {
        const str = try data.serialize(allocator);
        defer allocator.free(str);

        std.debug.print("Dispatching: {s}\n", .{str});
        
        _ = try self.stream_writer.interface.write(str);
        _ = try self.stream_writer.interface.write("\x00");
        try self.stream_writer.interface.flush();
    }

    pub fn deinit(self: *Connection, allocator: std.mem.Allocator, io: std.Io) void {
        self.stream.close(io);
        allocator.free(self.stream_reader.interface.buffer);
        allocator.free(self.stream_writer.interface.buffer);

        if(self.userdata) |*d|
        {
            d.*.deinit(allocator);
        }
    }
};

pub const ConnectionThread = struct {
    thread: std.Thread,
    data: *Connection,

    pub fn deinit(self: *ConnectionThread, allocator: std.mem.Allocator, io: std.Io) void {
        self.data.deinit(allocator, io);
        allocator.destroy(self.data);
    }
};

pub const ExchangeError = error{
    AlreadyRegistered,
    MissingRegistration
};

pub fn handle_message_create(msg: base.types.MsgCreatePayload, allocator: std.mem.Allocator, io: std.Io, conn: *Connection, context: *server_context.ServerContext) !void {
    if(conn.userdata) |user| {
        const message: base.types.UserMessage = .{
            .author = user.username,
            .message = msg.message
        };
        context.server.?.broadcast_message(allocator, io, message);
    } else return ExchangeError.MissingRegistration;
}

pub fn handle_incoming_data(data: []u8, allocator: std.mem.Allocator, conn: *Connection, io: std.Io, context: *server_context.ServerContext) !void {
    std.debug.print("Incoming data: {s}\n", .{data});
    var exchange = try base.types.DataExchange.deserialize(allocator, data);
    defer exchange.deinit(allocator);
    const payload = exchange.payload;

    switch (payload) {
        .heartbeat => {
            const reply: base.types.DataExchange = .{
                .payload = .{ .heartbeat = .{} }
            };
            conn.transmit(allocator, reply) catch return;
        },
        .register => |reg| {
            if(conn.userdata) |_| return ExchangeError.AlreadyRegistered;
            const trimmed_name = std.mem.trim(u8, reg.username, &std.ascii.whitespace);
            conn.userdata = .{
                .username = try allocator.dupe(u8, trimmed_name)
            };
            conn.transmit(allocator, .{ .payload = .{ .acknowledge = .{} }}) catch return;
            var buffer: [1024]u8 = undefined;
            const msg = std.mem.print(&buffer, "User {s} connected", .{trimmed_name}) catch return;
            const message: base.types.ServerMessage = .{
                .message = msg
            };
            context.server.?.broadcast_server_message(allocator, io, message);
        },
        .msg_create => |msg| {
            try handle_message_create(msg, allocator, io, conn, context);
            conn.transmit(allocator, .{ .payload = .{ .acknowledge = .{} }}) catch return;
        },
        else => {}
    }
}

pub fn connection_handler_thread(allocator: std.mem.Allocator, conn: *Connection, io: std.Io, context: *server_context.ServerContext) void {
    var reader = &conn.stream_reader.interface;
    std.debug.print("New connection created\n", .{});
    conn.transmit(allocator, .{ .payload = .{ .acknowledge = .{} }}) catch return;
    
    while(conn.*.active) {
        var allocating: std.Io.Writer.Allocating = .init(allocator);
        defer allocating.deinit();

        _ = reader.streamDelimiter(&allocating.writer, 0) catch break;
        reader.toss(1);
        
        const received_data: []u8 = allocating.written();

        
        if(handle_incoming_data(received_data, allocator, conn, io, context)) |_| {
            
        } else |err| {
            switch (err) {
                base.types.SerializationError.MalformedData => {
                    conn.transmit(allocator, .{
                        .payload = .{
                            .err = .{
                                .description = @constCast("Serialization error: malformed header")
                            }
                        }
                    }) catch break;
                },
                ExchangeError.AlreadyRegistered => {
                    conn.transmit(allocator, .{
                        .payload = .{
                            .err = .{
                                .description = @constCast("Data exchange error: user attempted to register twice")
                            }
                        }
                    }) catch break;
                },
                ExchangeError.MissingRegistration => {
                    conn.transmit(allocator, .{
                        .payload = .{
                            .err = .{
                                .description = @constCast("No REG packet provided")
                            }
                        }
                    }) catch break;
                },
                else => {
                    conn.transmit(allocator, .{
                        .payload = .{
                            .err = .{
                                .description = @constCast("Internal server error")
                            }
                        }
                    }) catch break;
                    break;
                }
            }
        }
    }

    if(conn.userdata) |usr| {
        var buffer: [1024]u8 = undefined;
        const msg = std.mem.print(&buffer, "User {s} disconnected!", .{usr.username}) catch return;
        const message: base.types.ServerMessage = .{
            .message = msg
        };
        context.server.?.broadcast_server_message(allocator, io, message);
    }

    std.debug.print("Connection terminated\n", .{});
    conn.*.active = false;
}
