const std = @import("std");

const server = @import("server.zig");

pub const ServerContext = struct {
    server: ?*server.Server = null
};