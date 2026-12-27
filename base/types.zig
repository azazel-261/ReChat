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

pub const MsgBroadcastPayload = struct {
    author: []u8,
    message: []u8,
    
    pub fn deinit(self: *const MsgBroadcastPayload, allocator: std.mem.Allocator) void {
        allocator.free(self.author);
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
    msg_broadcast: MsgBroadcastPayload,

    pub fn deinit(self: *const ExchangePayload, allocator: std.mem.Allocator) void {
        switch (self.*) {
            .acknowledge => {},
            .heartbeat => {},
            .register => |*reg| reg.*.deinit(allocator),
            .msg_create => |*msgc| msgc.*.deinit(allocator),
            .msg_broadcast => |*msgb| msgb.*.deinit(allocator),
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

pub const Message = struct {
    author: []u8,
    message: []u8,

    pub fn deinit(self: *const Message, allocator: std.mem.Allocator) void {
        allocator.free(self.author);
        allocator.free(self.message);
    }
};