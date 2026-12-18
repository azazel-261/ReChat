const std = @import("std");
const json = std.json;

const SerializationError = error{ InvalidHeader, MalformedData };

pub const ExchangeType = enum {
    ACKNOWLEDGE,
    REGISTER,
    MSG_CREATE,
    MSG_BROADCAST,

    pub fn toString(self: ExchangeType) []const u8 {
        return switch (self) {
            .ACKNOWLEDGE => "ACK",
            .REGISTER => "REG",
            .MSG_CREATE => "MSG_CREATE",
            .MSG_BROADCAST => "MSG_BROADCAST"
        };
    }
    pub fn fromString(data: []const u8) ?ExchangeType {
        if(std.mem.eql(u8, data, "ACK")) return .ACKNOWLEDGE;
        if(std.mem.eql(u8, data, "REG")) return .REGISTER;
        if(std.mem.eql(u8, data, "MSG_CREATE")) return .MSG_CREATE;
        if(std.mem.eql(u8, data, "MSG_BROADCAST")) return .MSG_BROADCAST;
        return null;
    }
};

pub const RegisterPayload = struct {
    username: []const u8
};

pub const MsgCreatePayload = struct {
    message: []const u8
};

pub const MsgBroadcastPayload = struct {
    author: []const u8,
    message: []const u8
};

pub const ExchangePayload = union {
    acknowledge: void,
    register: RegisterPayload,
    msg_create: MsgCreatePayload,
    msg_broadcast: MsgBroadcastPayload
};

// Packet struct: 
// {
//      header = ""
//      data = { . . . }
// }
pub const DataExchange = struct {
    type: ExchangeType,
    payload: ExchangePayload,

    pub fn serialize(self: *const DataExchange, allocator: std.mem.Allocator) ![]u8 {
        var out: json.Value = .{
            .object = try json.ObjectMap.init(allocator, &[_][]u8{}, &[_]json.Value{})
        };
        try out.object.put(allocator, "type", .{
            .string = self.type.toString()
        });
        const payload_str = switch (self.type) {
            .ACKNOWLEDGE => "",
            .REGISTER => try json.Stringify.valueAlloc(allocator, self.payload.register, .{}),
            .MSG_CREATE => try json.Stringify.valueAlloc(allocator, self.payload.msg_create, .{}),
            .MSG_BROADCAST => try json.Stringify.valueAlloc(allocator, self.payload.msg_broadcast, .{})
        };

        try out.object.put(allocator, "data", .{
            .string = payload_str
        });
        return json.Stringify.valueAlloc(allocator, out, .{});
    }
    pub fn deserialize(allocator: std.mem.Allocator, data: []u8) SerializationError!DataExchange {
        const parsed = json.parseFromSlice(json.Value, allocator, data, .{}) catch return SerializationError.MalformedData;
        const root = parsed.value.object;
        
        const type_str = switch (root.get("type") orelse return SerializationError.InvalidHeader) {
            .string => |str| str,
            else => { return SerializationError.InvalidHeader; }
        };
        const exchange_type = ExchangeType.fromString(type_str) orelse return SerializationError.InvalidHeader;
        const data_str = switch (root.get("data") orelse return SerializationError.MalformedData) {
            .string => |str| str,
            else => { 
                return SerializationError.MalformedData; 
            }
        };
        const payload: ExchangePayload = switch (exchange_type) {
            .ACKNOWLEDGE => .{
                .acknowledge = {}
            },
            .REGISTER => .{
                .register = (json.parseFromSlice(RegisterPayload, allocator, data_str, .{}) catch return SerializationError.MalformedData).value
            },
            .MSG_CREATE => .{
                .msg_create = (json.parseFromSlice(MsgCreatePayload, allocator, data_str, .{}) catch return SerializationError.MalformedData).value
            },
            .MSG_BROADCAST => .{
                .msg_broadcast = (json.parseFromSlice(MsgBroadcastPayload, allocator, data_str, .{}) catch return SerializationError.MalformedData).value
            }
        };
        return .{
            .type = exchange_type,
            .payload = payload
        };
    }
};