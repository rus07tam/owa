const std = @import("std");
const owa = @import("Owa");

pub var OWA_TYPE = owa.OwaObject{};

pub var OWA_OBJECT = owa.OwaObject{
    .prototype = &OWA_TYPE,
};

pub var OWA_FUNCTION = owa.OwaObject{
    .prototype = &OWA_TYPE,
};

pub var OWA_NULL = owa.OwaObject{
    .prototype = &OWA_TYPE,
};

pub var OWA_STR = owa.OwaObject{
    .prototype = &OWA_TYPE,
};

pub fn createFunction(allocator: owa.OwaAllocator, func: owa.OwaFunctionNative) !*owa.OwaObject {
    const obj = try owa.OwaObject.init(allocator);
    obj.call_fn = .{ .native = func };
    obj.prototype = &OWA_FUNCTION;
    return obj;
}

fn _owaBuiltinPrint(_: *owa.OwaThread, args: []const *owa.OwaObject) !*owa.OwaObject {
    std.debug.print("{any}\n", .{args});
    return &OWA_NULL;
}

pub var print = owa.OwaObject{
    .prototype = &OWA_FUNCTION,
    .call_fn = .{ .native = _owaBuiltinPrint },
};
