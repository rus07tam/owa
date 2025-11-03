const std = @import("std");
const OwaThread = @import("thread.zig").OwaThread;

pub const OwaInterpreterState = enum { idle, running, paused };

pub const OwaInterpreter = struct {
    allocator: std.mem.Allocator,
    status: OwaInterpreterState,
    threads: *std.ArrayList(OwaThread),
    modules: *std.ArrayList(OwaThread),

    pub fn init(allocator: std.mem.Allocator) !OwaInterpreter {
        const threads = try allocator.create(std.ArrayList(OwaThread));
        threads.* = std.ArrayList(OwaThread).empty;

        const modules = try allocator.create(std.ArrayList(OwaThread));
        modules.* = std.ArrayList(OwaThread).empty;

        return OwaInterpreter{
            .allocator = allocator,
            .status = .idle,
            .threads = threads,
            .modules = modules,
        };
    }

    pub fn deinit(self: *OwaInterpreter) void {
        defer self.allocator.destroy(self.modules);
        defer self.allocator.destroy(self.threads);
        for (self.threads.items) |*thread| {
            thread.deinit();
        }

        for (self.modules.items) |*module| {
            module.deinit();
        }
    }

    pub fn spawn(self: *OwaInterpreter) !*OwaThread {
        try self.threads.append(self.allocator, try OwaThread.init(self));
        return &self.threads.items[self.threads.items.len - 1];
    }
};
