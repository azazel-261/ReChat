const std = @import("std");
const handler = @import("conn_handler.zig");
const server_context = @import("context.zig");
const base = @import("RCBase");

pub const Server = struct {
    server: std.Io.net.Server,
    threads: *std.ArrayList(handler.ConnectionThread),
    running: bool = true,

    thread_arr_lock: std.Io.Mutex = std.Io.Mutex.init,

    pub fn init(allocator: std.mem.Allocator, io: std.Io, host: std.Io.net.IpAddress) !Server {
        const thread_array = try allocator.create(std.ArrayList(handler.ConnectionThread));
        thread_array.* = try std.ArrayList(handler.ConnectionThread).initCapacity(allocator, 5);
        return .{
            .server = try host.listen(io, .{
                .reuse_address = true
            }),
            .threads = thread_array
        };
    }

    pub fn cleanup_inactive(self: *Server, allocator: std.mem.Allocator, io: std.Io) void {
        var index: usize = 0;
        self.thread_arr_lock.lock(io) catch return;
        
        while(index < self.threads.items.len) {
            var conn_thread = self.threads.items[index];
            if(!conn_thread.data.active) {
                conn_thread.deinit(allocator, io);
                _ = self.threads.swapRemove(index);
            } else {
                index += 1;
            }
        }

        self.thread_arr_lock.unlock(io);
    }
    
    pub fn main_thread(self: *Server, allocator: std.mem.Allocator, io: std.Io, context: *server_context.ServerContext) void {
        while(self.running) {
            const client = self.server.accept(io) catch |err| {
                std.debug.print("Failed to accept with error {}\n", .{err});
                continue;
            };
            
            const conn_data = allocator.create(handler.Connection) catch |err| {
                std.debug.print("Failed to init connection data with error {}", .{err});
                continue;
            };
            
            conn_data.* = handler.Connection.init(allocator, io, client) catch |err| {
                std.debug.print("Failed to init connection data with error {}", .{err});
                continue;
            };
            
            const thread = std.Thread.spawn(.{}, handler.connection_handler_thread, .{allocator, conn_data, io, context}) catch |err| {
                std.debug.print("Failed to start handler thread with error {}\n", .{err});
                continue;
            };
            
            self.threads.append(allocator, .{
                .data = conn_data,
                .thread = thread
            }) catch {
                std.debug.print("Failed to alloc memory to append element\n", .{});
                continue;
            };
            self.cleanup_inactive(allocator, io);
        }
    }

    pub fn broadcast_message(self: *Server, allocator: std.mem.Allocator, io: std.Io, message: base.types.UserMessage) void {
        self.thread_arr_lock.lock(io) catch return;
        
        const msg = std.mem.trim(u8, message.message, &std.ascii.whitespace);
        for(self.threads.items) |conn_thread| {
            if(!conn_thread.data.active) continue;
            
            conn_thread.data.transmit(allocator, .{
                .payload = .{
                    .user_msg_broadcast = .{
                        .author = message.author,
                        .message = @constCast(msg)
                    }
                }
            }) catch continue;
        }
        
        self.thread_arr_lock.unlock(io);
    }

    pub fn broadcast_server_message(self: *Server, allocator: std.mem.Allocator, io: std.Io, message: base.types.ServerMessage) void {
        self.thread_arr_lock.lock(io) catch return;
        
        for(self.threads.items) |conn_thread| {
            if(!conn_thread.data.active) continue;
            
            conn_thread.data.transmit(allocator, .{
                .payload = .{
                    .server_msg_broadcast = .{
                        .message = message.message
                    }
                }
            }) catch continue;
        }
        
        self.thread_arr_lock.unlock(io);
    }

    pub fn deinit(self: *Server, allocator: std.mem.Allocator, io: std.Io) void {
        for (self.threads.items) |*conn_thread| {
            conn_thread.data.active = false;
            conn_thread.thread.join();
            conn_thread.*.deinit(allocator, io);
        }
        
        self.threads.*.deinit(allocator);
        allocator.destroy(self.threads);
        self.server.deinit(io);
    }
};
