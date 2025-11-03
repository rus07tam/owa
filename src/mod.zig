pub const OwaInstruction = @import("vm/instruction.zig").OwaInstruction;
pub const OwaOpcode = @import("vm/instruction.zig").OwaOpcode;

pub const OwaFrame = @import("core/frame.zig").OwaFrame;

pub const OwaFunction = @import("core/function.zig").OwaFunction;
pub const OwaFunctionNative = @import("core/function.zig").OwaFunctionNative;
pub const OwaFunctionFlags = @import("core/function.zig").OwaFunctionFlags;

pub const OwaInterpreter = @import("core/interpreter.zig").OwaInterpreter;
pub const OwaInterpreterState = @import("core/interpreter.zig").OwaInterpreterState;

pub const OwaMagic = @import("core/magic.zig").OwaMagic;
pub const OwaModule = @import("core/module.zig").OwaModule;
pub const OwaObject = @import("core/object.zig").OwaObject;
pub const OwaThread = @import("core/thread.zig").OwaThread;
pub const OwaThreadState = @import("core/thread.zig").OwaThreadState;
