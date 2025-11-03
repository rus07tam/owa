const std = @import("std");
const builtin = @import("builtin");
const OwaFunction = @import("function.zig").OwaFunction;
const OwaMagic = @import("magic.zig").OwaMagic;
const OwaThread = @import("thread.zig").OwaThread;

pub const OwaObject = struct {
    attrs: std.StringHashMapUnmanaged(*OwaObject) = std.StringHashMapUnmanaged(*OwaObject).empty,
    prototype: ?*OwaObject = null,
    call_fn: ?OwaFunction = null,
    cell: []const u8 = "",

    pub fn init(allocator: std.mem.Allocator) !*OwaObject {
        const obj = try allocator.create(OwaObject);
        obj.* = OwaObject{};
        return obj;
    }

    pub fn getAttr(self: *OwaObject, name: []const u8) ?*OwaObject {
        if (self.attrs.get(name)) |val| return val;
        if (self.prototype) |proto| return proto.getAttr(name);
        return null;
    }

    pub fn setAttr(self: *OwaObject, allocator: std.mem.Allocator, name: []const u8, val: *OwaObject) !void {
        try self.attrs.put(allocator, name, val);
    }

    pub fn delAttr(self: *OwaObject, name: []const u8) void {
        _ = self.attrs.remove(name);
    }

    pub fn getFunc(self: *OwaObject) ?*OwaFunction {
        const call_attr = self.getAttr(OwaMagic.call);
        if (call_attr) |attr| return attr.getFunc();
        return &self.call_fn.?;
    }
};
