const std = @import("std");

pub const OwaOpcode = @typeInfo(OwaInstruction).@"union".tag_type.?;

pub const OWA_INSTRUCTION_COUNT = @typeInfo(OwaInstruction).@"union".fields.len;

pub const OwaInstruction = union(enum(u8)) {
    Nop: void = 0x00,
    PopTop: void = 0x01,
    DupTop: void = 0x02,
    RotTwo: void = 0x03,
    RotThree: void = 0x04,
    RotFour: void = 0x05,
    LoadConst: usize = 0x06,
    LoadFast: usize = 0x07,
    LoadAttr: usize = 0x08,
    LoadItem: usize = 0x09,
    StoreFast: usize = 0x0A,
    StoreAttr: usize = 0x0B,
    StoreItem: usize = 0x0C,
    DeleteFast: usize = 0x0D,
    DeleteAttr: usize = 0x0E,
    DeleteItem: usize = 0x0F,
    Return: void = 0x10,
    ReturnConst: usize = 0x11,
    ReturnFast: usize = 0x12,
    ReturnAttr: usize = 0x13,
    Call: usize = 0x14,
    Jump: usize = 0x15,
    Unknown: void = 0xFF,

    pub fn encode(self: OwaInstruction, allocator: std.mem.Allocator) ![]const u8 {
        inline for (@typeInfo(OwaInstruction).@"union".fields, @typeInfo(OwaOpcode).@"enum".fields) |field, e_field| {
            if (std.mem.eql(u8, field.name, @tagName(self))) {
                const size: comptime_int = @sizeOf(field.type);
                const total_size: comptime_int = size + 1;
                const args = try allocator.alloc(u8, total_size);
                args[0] = e_field.value;

                switch (field.type) {
                    void => {},
                    usize => {
                        std.mem.writeInt(usize, args[1..total_size], @field(self, field.name), .big);
                    },
                    else => {
                        std.debug.panic("Not implemented type: {any} of .{s}\n", .{ field.type, field.name });
                        unreachable;
                    },
                }

                return args;
            }
        }
        var fallback = try allocator.alloc(u8, 1);
        fallback[0] = 0x00;
        return fallback;
    }

    pub fn decode(raw: []const u8) !struct { inst: OwaInstruction, len: usize } {
        if (raw.len < 1) return error.InstructionTooShort;

        const opcode = raw[0];
        var ret_size: usize = 1;
        var inst: OwaInstruction = OwaInstruction{ .Nop = {} };

        inline for (@typeInfo(OwaOpcode).@"enum".fields, @typeInfo(OwaInstruction).@"union".fields) |o, field| {
            if (o.value == opcode) {
                const size = @sizeOf(field.type);
                ret_size = size;

                if (raw.len < size + 1) return error.InvalidArgumentCount;
                const args: *const [size]u8 = raw[1 .. size + 1];

                switch (field.type) {
                    void => {
                        inst = @unionInit(OwaInstruction, field.name, {});
                    },
                    usize => {
                        const val = std.mem.readInt(usize, args, .big);
                        inst = @unionInit(OwaInstruction, field.name, val);
                    },
                    else => {
                        std.debug.panic("Not implemented type: {any} of .{s}\n", .{ field.type, field.name });
                        unreachable;
                    },
                }
            }
        }
        return .{ .inst = inst, .len = ret_size + 1 };
    }

    pub fn encode_program(program: []const OwaInstruction, allocator: std.mem.Allocator) ![]const u8 {
        var buffer = std.array_list.Managed(u8).init(allocator);
        for (program) |instr| {
            const encoded = try instr.encode(allocator);
            try buffer.appendSlice(encoded);
        }
        return buffer.toOwnedSlice();
    }
};
