const std = @import("std");
const builtin = @import("builtin");
const OwaFrame = @import("frame.zig").OwaFrame;
const OwaFunction = @import("function.zig").OwaFunction;
const OwaInterpreter = @import("interpreter.zig").OwaInterpreter;
const OwaInstruction = @import("../vm/instruction.zig").OwaInstruction;
const OwaMagic = @import("magic.zig").OwaMagic;
const OwaObject = @import("object.zig").OwaObject;

pub const OwaThreadState = union(enum) {
    initializing,
    running: struct {
        frame: *OwaFrame,
    },
    finished,
    exception: struct {
        frame: *OwaFrame,
        exception: *OwaObject,
    },
};

pub const OwaThread = struct {
    interpreter: *OwaInterpreter,
    state: OwaThreadState,
    stack: *std.ArrayList(*OwaObject),

    pub fn init(interpreter: *OwaInterpreter) !OwaThread {
        const stack = try interpreter.allocator.create(std.ArrayList(*OwaObject));
        stack.* = std.ArrayList(*OwaObject).empty;

        return OwaThread{
            .interpreter = interpreter,
            .state = .initializing,
            .stack = stack,
        };
    }

    pub fn deinit(self: *OwaThread) void {
        self.stack.deinit(self.interpreter.allocator);
    }

    pub fn execute(self: *OwaThread, func: *OwaFunction) !void {
        self.state = .initializing;
        self.state = .{
            .running = .{
                .frame = try OwaFrame.init(self.interpreter.allocator, func),
            },
        };
        while (self.state == .running) {
            try self.step();
        }
        if (self.state == .initializing) return error.NotValidState;
        if (self.state == .exception) return error.NotImplemented;
        self.stack.clearRetainingCapacity();
    }

    fn step(self: *OwaThread) !void {
        if (self.state != .running) return;
        switch (self.state.running.frame.func.*) {
            .owa => {
                if (self.state.running.frame.ip >= self.state.running.frame.func.owa.code.len) {
                    self.state = .finished;
                } else {
                    const code = self.state.running.frame.func.owa.code[self.state.running.frame.ip..];
                    const parsed = try OwaInstruction.decode(code);
                    self.state.running.frame.ip += parsed.len;
                    try self.dispatch(parsed.inst);
                }
            },
            .native => {
                const val = try self.state.running.frame.func.native(self, &.{});
                try self.stack.append(self.interpreter.allocator, val);
                self.prev_frame();
            },
        }
    }

    fn dispatch(self: *OwaThread, instr: OwaInstruction) !void {
        switch (instr) {
            .Nop => |_| {},
            .PopTop => |_| {
                _ = self.stack.pop();
            },
            .DupTop => |_| {
                const x = self.stack.getLast();
                try self.stack.append(self.interpreter.allocator, x);
            },
            .RotTwo => |_| {
                if (self.stack.items.len < 2) return;
                const a = self.stack.pop().?;
                const b = self.stack.pop().?;
                try self.stack.append(self.interpreter.allocator, a);
                try self.stack.append(self.interpreter.allocator, b);
            },
            .RotThree => |_| {
                if (self.stack.items.len < 3) return;
                const a = self.stack.pop().?;
                const b = self.stack.pop().?;
                const c = self.stack.pop().?;
                try self.stack.append(self.interpreter.allocator, a);
                try self.stack.append(self.interpreter.allocator, b);
                try self.stack.append(self.interpreter.allocator, c);
            },
            .RotFour => |_| {
                if (self.stack.items.len < 4) return;
                const a = self.stack.pop().?;
                const b = self.stack.pop().?;
                const c = self.stack.pop().?;
                const d = self.stack.pop().?;
                try self.stack.append(self.interpreter.allocator, a);
                try self.stack.append(self.interpreter.allocator, b);
                try self.stack.append(self.interpreter.allocator, c);
                try self.stack.append(self.interpreter.allocator, d);
            },
            .LoadConst => |arg| {
                const val = self.state.running.frame.func.owa.var_const[arg];
                try self.stack.append(self.interpreter.allocator, val);
            },
            .LoadFast => |arg| {
                const name = self.state.running.frame.func.owa.var_names[arg];
                const val = self.state.running.frame.locals.get(name);
                try self.stack.append(self.interpreter.allocator, val.?);
            },
            .LoadAttr => |name_idx| {
                const name = self.state.running.frame.func.owa.var_names[name_idx];
                var obj = self.stack.pop().?;
                const val = obj.getAttr(name).?;
                try self.stack.append(self.interpreter.allocator, val);
            },
            .StoreFast => |arg| {
                const name = self.state.running.frame.func.owa.var_names[arg];
                const val = self.stack.pop();
                try self.state.running.frame.locals.put(name, val.?);
            },
            .StoreAttr => |name_idx| {
                const name = self.state.running.frame.func.owa.var_names[name_idx];
                var obj = self.stack.pop().?;
                const val = self.stack.pop().?;
                try obj.setAttr(self.interpreter.allocator, name, val);
            },
            .DeleteFast => |arg| {
                const name = self.state.running.frame.func.owa.var_names[arg];
                _ = self.state.running.frame.locals.remove(name);
            },
            .DeleteAttr => |name_idx| {
                const name = self.state.running.frame.func.owa.var_names[name_idx];
                var obj = self.stack.pop().?;
                obj.delAttr(name);
            },
            .Return => |_| {
                const val = self.stack.pop();
                try self.stack.append(self.interpreter.allocator, val.?);
                self.prev_frame();
            },
            .ReturnConst => |arg| {
                const val = self.state.running.frame.func.owa.var_const[arg];
                try self.stack.append(self.interpreter.allocator, val);
                self.prev_frame();
            },
            .ReturnFast => |arg| {
                const name = self.state.running.frame.func.owa.var_names[arg];
                const val = self.state.running.frame.locals.get(name);
                try self.stack.append(self.interpreter.allocator, val.?);
                self.prev_frame();
            },
            .ReturnAttr => |name_idx| {
                const name = self.state.running.frame.func.owa.var_names[name_idx];
                var obj = self.stack.pop().?;
                const val = obj.getAttr(name).?;
                try self.stack.append(self.interpreter.allocator, val);
                self.prev_frame();
            },
            .Call => |args_count| {
                var args: []*OwaObject = try self.interpreter.allocator.alloc(*OwaObject, args_count);
                if (args_count >= self.stack.items.len) unreachable;
                for (0..args_count) |i| {
                    args[i] = self.stack.pop().?;
                }
                const func = self.stack.pop().?;
                if (func.call_fn != null) {
                    _ = try self.new_frame(func);
                }
            },
            .Jump => |value| {
                if (value >= self.state.running.frame.func.owa.code.len) unreachable;
                self.state.running.frame.ip = value;
            },
            else => {
                unreachable;
            },
        }
    }

    pub fn call(self: *OwaThread, obj: *OwaObject) !*OwaObject {
        const prev_depth = self.get_depth();
        _ = try self.new_frame(&obj.call_fn.?);
        while (self.state == .running and self.get_depth() != prev_depth) {
            try self.step();
        }
        if (self.state == .initializing or self.stack.capacity == 0) return error.NotValidState;
        if (self.state == .exception) return error.NotImplemented;
        return self.stack.pop().?;
    }

    fn get_depth(self: @This()) usize {
        if (self.state == .finished or self.state == .initializing) return 0;
        var depth: usize = 1;
        var frame = if (self.state == .exception) self.state.exception.frame else self.state.running.frame;
        while (frame.prev != null) {
            depth += 1;
            frame = frame.prev.?;
        }
        return depth;
    }

    inline fn new_frame(self: *OwaThread, obj: *OwaObject) !*OwaFrame {
        const prev = self.state.running.frame;
        const func = obj.getFunc().?;
        self.state.running.frame = try OwaFrame.init(self.interpreter.allocator, func);
        self.state.running.frame.prev = prev;
        return self.state.running.frame;
    }

    inline fn prev_frame(self: *OwaThread) void {
        if (self.state.running.frame.prev != null) {
            self.state.running.frame = self.state.running.frame.prev.?;
        } else {
            self.state = .finished;
        }
    }
};
