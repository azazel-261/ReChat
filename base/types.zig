const std = @import("std");
const json = std.json;

pub const SerializationError = error{ MalformedData };

pub const RegisterPayload = struct {
    username: []u8,

    pub fn deinit(self: *const RegisterPayload, allocator: std.mem.Allocator) void {
        allocator.free(self.username);
    }
};

pub const MsgCreatePayload = struct {
    message: []u8,

    pub fn deinit(self: *const MsgCreatePayload, allocator: std.mem.Allocator) void {
        allocator.free(self.message);
    }
};

pub const UserMsgBroadcastPayload = struct {
    author: []u8,
    message: []u8,
    
    pub fn deinit(self: *const UserMsgBroadcastPayload, allocator: std.mem.Allocator) void {
        allocator.free(self.author);
        allocator.free(self.message);
    }
};

pub const ServerMsgBroadcastPayload = struct {
    message: []u8,

    pub fn deinit(self: *const ServerMsgBroadcastPayload, allocator: std.mem.Allocator) void {
        allocator.free(self.message);
    }
};

pub const AcknowledgePayload = struct {};

pub const HeartbeatPayload = struct {};

pub const ErrorPayload = struct {
    description: []u8,

    pub fn deinit(self: *const ErrorPayload, allocator: std.mem.Allocator) void {
        allocator.free(self.description);
    }
};

pub const ExchangePayload = union(enum) {
    heartbeat: HeartbeatPayload,
    acknowledge: AcknowledgePayload,
    err: ErrorPayload,
    register: RegisterPayload,
    msg_create: MsgCreatePayload,
    user_msg_broadcast: UserMsgBroadcastPayload,
    server_msg_broadcast: ServerMsgBroadcastPayload,

    pub fn deinit(self: *const ExchangePayload, allocator: std.mem.Allocator) void {
        switch (self.*) {
            .acknowledge => {},
            .heartbeat => {},
            .register => |*reg| reg.*.deinit(allocator),
            .msg_create => |*msgc| msgc.*.deinit(allocator),
            .user_msg_broadcast => |*ub| ub.*.deinit(allocator),
            .server_msg_broadcast => |*sb| sb.*.deinit(allocator),
            .err => |*err| err.*.deinit(allocator)
        }
    }
};

pub const DataExchange = struct {
    payload: ExchangePayload,

    pub fn serialize(self: *const DataExchange, allocator: std.mem.Allocator) ![]u8 {
        return json.Stringify.valueAlloc(allocator, self.*, .{});
    }
    pub fn deserialize(allocator: std.mem.Allocator, data: []u8) SerializationError!DataExchange {
        return (json.parseFromSliceLeaky(DataExchange, allocator,  data, .{}) catch return SerializationError.MalformedData);
    }

    pub fn deinit(self: *const DataExchange, allocator: std.mem.Allocator) void {
        self.payload.deinit(allocator);
    }
};

pub const Message = union(enum) {
    server_message: ServerMessage,
    user_message: UserMessage,

    pub fn deinit(self: *const Message, allocator: std.mem.Allocator) void {
        switch (self.*) {
            .server_message => |*s| s.deinit(allocator),
            .user_message => |*u| u.deinit(allocator)
        }
    }
};

pub const ServerMessage = struct {
    message: []u8,

    pub fn deinit(self: *const ServerMessage, allocator: std.mem.Allocator) void {
        allocator.free(self.message);
    }
};

pub const UserMessage = struct {
    author: []u8,
    message: []u8,

    pub fn deinit(self: *const UserMessage, allocator: std.mem.Allocator) void {
        allocator.free(self.author);
        allocator.free(self.message);
    }
};