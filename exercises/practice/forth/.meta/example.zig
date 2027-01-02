const std = @import("std");
const ascii = std.ascii;
const math = std.math;
const mem = std.mem;

pub const ForthError = error{
    EmptyStack,
    OnlyOneValueOnStack,
    DivisionByZero,
    Overflow,
    IllegalOperation,
    UndefinedOperation,
};

/// Evaluates the given lines of Forth, using `T` as the type of the values on
/// the stack, and returns the final stack, from bottom to top.
/// The caller owns the returned memory.
pub fn evaluate(
    comptime T: type,
    allocator: mem.Allocator,
    instructions: []const []const u8,
) (mem.Allocator.Error || ForthError)![]T {
    // Everything the interpreter allocates lives until `evaluate` returns,
    // so an arena releases it all at once, on success and on every error path.
    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();

    var interpreter: Interpreter(T) = .{ .arena = arena.allocator() };
    for (instructions) |line| {
        try interpreter.evaluateLine(line);
    }
    return allocator.dupe(T, interpreter.stack.items);
}

const Builtin = enum { @"+", @"-", @"*", @"/", dup, drop, swap, over };

fn Interpreter(comptime T: type) type {
    return struct {
        const Self = @This();

        /// Words are compiled when they are read: a word used in a definition
        /// refers to the meaning it had at that moment, however it is
        /// redefined later. Compiling to a reference (rather than pasting in a
        /// copy of the other definition) keeps definitions small.
        const Op = union(enum) {
            push: T,
            builtin: Builtin,
            call: []const Op,
        };

        arena: mem.Allocator,
        stack: std.ArrayList(T) = .empty,
        definitions: std.StringHashMapUnmanaged([]const Op) = .empty,

        fn evaluateLine(self: *Self, source: []const u8) !void {
            // The lower-cased copy outlives this call: definition names point into it.
            const line = try ascii.allocLowerString(self.arena, source);
            var tokens = mem.tokenizeScalar(u8, line, ' ');
            while (tokens.next()) |token| {
                if (mem.eql(u8, token, ":")) {
                    try self.define(&tokens);
                } else {
                    try self.execute(try self.compile(token));
                }
            }
        }

        fn define(self: *Self, tokens: *mem.TokenIterator(u8, .scalar)) !void {
            const name = tokens.next() orelse return ForthError.IllegalOperation;
            if (isNumber(name)) return ForthError.IllegalOperation;

            var body: std.ArrayList(Op) = .empty;
            while (tokens.next()) |token| {
                if (mem.eql(u8, token, ";")) {
                    return self.definitions.put(self.arena, name, body.items);
                }
                try body.append(self.arena, try self.compile(token));
            }
            return ForthError.IllegalOperation; // missing `;`
        }

        fn compile(self: *const Self, token: []const u8) ForthError!Op {
            if (isNumber(token)) {
                // `token` is well-formed, so the only possible failure is overflow.
                const number = std.fmt.parseInt(T, token, 10) catch return ForthError.Overflow;
                return .{ .push = number };
            }
            if (self.definitions.get(token)) |body| return .{ .call = body };
            if (std.meta.stringToEnum(Builtin, token)) |builtin| return .{ .builtin = builtin };
            return ForthError.UndefinedOperation;
        }

        fn execute(self: *Self, op: Op) (mem.Allocator.Error || ForthError)!void {
            const stack = &self.stack;
            switch (op) {
                .push => |number| try stack.append(self.arena, number),
                .call => |body| for (body) |inner| try self.execute(inner),
                .builtin => |builtin| switch (builtin) {
                    .dup => {
                        try self.require(1);
                        try stack.append(self.arena, stack.getLast());
                    },
                    .drop => {
                        try self.require(1);
                        _ = stack.pop();
                    },
                    .swap => {
                        try self.require(2);
                        const top = stack.items.len - 1;
                        mem.swap(T, &stack.items[top], &stack.items[top - 1]);
                    },
                    .over => {
                        try self.require(2);
                        try stack.append(self.arena, stack.items[stack.items.len - 2]);
                    },
                    .@"+", .@"-", .@"*", .@"/" => {
                        try self.require(2);
                        const rhs = stack.pop().?;
                        const lhs = stack.pop().?;
                        stack.appendAssumeCapacity(switch (builtin) {
                            .@"+" => try math.add(T, lhs, rhs),
                            .@"-" => try math.sub(T, lhs, rhs),
                            .@"*" => try math.mul(T, lhs, rhs),
                            .@"/" => try math.divTrunc(T, lhs, rhs),
                            else => unreachable,
                        });
                    },
                },
            }
        }

        fn require(self: *const Self, count: usize) ForthError!void {
            if (self.stack.items.len >= count) return;
            return switch (self.stack.items.len) {
                0 => ForthError.EmptyStack,
                else => ForthError.OnlyOneValueOnStack,
            };
        }
    };
}

/// A number is an optional minus sign followed by one or more digits.
fn isNumber(token: []const u8) bool {
    const digits = if (token[0] == '-') token[1..] else token;
    if (digits.len == 0) return false;
    for (digits) |c| {
        if (!ascii.isDigit(c)) return false;
    }
    return true;
}
