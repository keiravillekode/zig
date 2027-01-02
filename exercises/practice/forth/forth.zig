const std = @import("std");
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
    _ = allocator;
    _ = instructions;
    @compileError("please implement the evaluate function");
}
