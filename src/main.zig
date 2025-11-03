const std = @import("std");
const owa = @import("Owa");
const modules = @import("modules");

pub fn main() !void {
    const allocator = std.heap.page_allocator;
    var interpreter = try owa.OwaInterpreter.init(allocator);
    var thread1 = try interpreter.spawn();

    var func2 = owa.OwaFunction{
        .owa = .{
            .code = try owa.OwaInstruction.encode_program(&.{
                owa.OwaInstruction{ .LoadConst = 0 }, // BUILTIN_PRINT
                owa.OwaInstruction{ .LoadConst = 1 }, // OWA_NULL
                owa.OwaInstruction{ .Call = 1 },
                owa.OwaInstruction{ .Return = {} },
            }, allocator),
            .var_const = &.{
                &modules.builtins.print,
                &modules.builtins.OWA_NULL,
            },
        },
    };

    try thread1.execute(&func2);

    interpreter.deinit();
}
