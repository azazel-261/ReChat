const std = @import("std");

pub const UserData = struct {
    username: []u8,

    pub fn deinit(self: *UserData, allocator: std.mem.Allocator) void {
        allocator.free(self.username);
    } 
};

pub const Connection = struct {
    stream: std.Io.net.Stream,
    
    stream_reader: std.Io.Reader,
    stream_writer: std.Io.Writer,

    userdata: ?UserData,

    pub fn init(allocator: std.mem.Allocator, io: std.Io, stream: std.Io.net.Stream) !Connection {
        const reader_buf = try allocator.alloc(u8, 1024);
        const writer_buf = try allocator.alloc(u8, 1024);

        const reader = stream.reader(io, reader_buf).interface;
        const writer = stream.writer(io, writer_buf).interface;

        return .{
            .stream = stream,
            .stream_reader = reader,
            .stream_writer = writer,
            .userdata = null
        };
    }

    pub fn deinit(self: *Connection, allocator: std.mem.Allocator, io: std.Io) void {
        self.stream.close(io);
        
        allocator.free(self.stream_reader.buffer);
        allocator.free(self.stream_writer.buffer);

        self.userdata.deinit(allocator);
    }
};

pub const ConnectionThread = struct {
    thread: std.Thread,
    data: Connection
};

pub fn connection_handler_thread(conn: Connection) !void {
    _ = conn;
    std.debug.print("Accepted new connection\n", .{});
}
