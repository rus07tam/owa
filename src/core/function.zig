const std = @import("std");
const OwaObject = @import("object.zig").OwaObject;
const OwaThread = @import("thread.zig").OwaThread;

pub const OwaFunctionNative = *const fn (thread: *OwaThread, args: []const *OwaObject) anyerror!*OwaObject;

pub const OwaFunctionFlags = packed struct(u16) {
    varargs: bool = false,
    varkwargs: bool = false,
    __reserved3: bool = false,
    __reserved4: bool = false,
    __reserved5: bool = false,
    __reserved6: bool = false,
    __reserved7: bool = false,
    __reserved8: bool = false,
    __reserved9: bool = false,
    __reserved10: bool = false,
    __reserved11: bool = false,
    __reserved12: bool = false,
    __reserved13: bool = false,
    __reserved14: bool = false,
    __reserved15: bool = false,
    __reserved16: bool = false,
};

pub const OwaFunction = union(enum) {
    owa: struct {
        flags: OwaFunctionFlags = .{},
        code: []const u8 = "",
        n_posonly: u8 = 0,
        n_kwonly: u8 = 0,
        var_const: []const *OwaObject = &.{},
        var_names: []([]const u8) = &.{},
    },
    native: OwaFunctionNative,

    pub fn init_native(native: OwaFunctionNative) OwaFunction {
        return OwaFunction{ .native = native };
    }
};
