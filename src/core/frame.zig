const std = @import("std");
const OwaObject = @import("object.zig").OwaObject;
const OwaFunction = @import("function.zig").OwaFunction;

pub const OwaFrame = struct {
    prev: ?*OwaFrame,
    func: *OwaFunction,
    ip: usize,
    locals: *std.StringHashMap(*OwaObject),

    pub fn init(allocator: std.mem.Allocator, func: *OwaFunction) !*OwaFrame {
        const locals = try allocator.create(std.StringHashMap(*OwaObject));
        const frame = try allocator.create(OwaFrame);
        frame.prev = null;
        frame.ip = 0;
        frame.func = func;
        frame.locals = locals;
        return frame;
    }
};
