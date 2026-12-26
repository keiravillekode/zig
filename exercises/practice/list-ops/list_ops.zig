const std = @import("std");
const mem = std.mem;

/// Returns a new list holding the items of `list1` followed by the items of `list2`.
/// Caller owns the returned memory.
pub fn append(
    comptime T: type,
    allocator: mem.Allocator,
    list1: []const T,
    list2: []const T,
) mem.Allocator.Error![]T {
    _ = allocator;
    _ = list1;
    _ = list2;
    @compileError("please implement the append function");
}

/// Returns a new list holding the items of every list in `lists`, in order.
/// Caller owns the returned memory.
pub fn concat(
    comptime T: type,
    allocator: mem.Allocator,
    lists: []const []const T,
) mem.Allocator.Error![]T {
    _ = allocator;
    _ = lists;
    @compileError("please implement the concat function");
}

/// Returns a new list holding the items of `list` for which `predicate` is true, in order.
/// Caller owns the returned memory.
pub fn filter(
    comptime T: type,
    allocator: mem.Allocator,
    list: []const T,
    comptime predicate: fn (T) bool,
) mem.Allocator.Error![]T {
    _ = allocator;
    _ = list;
    _ = predicate;
    @compileError("please implement the filter function");
}

/// Returns the number of items in `list`.
pub fn length(comptime T: type, list: []const T) usize {
    _ = list;
    @compileError("please implement the length function");
}

/// Returns a new list holding the result of applying `function` to each item of `list`.
/// Caller owns the returned memory.
pub fn map(
    comptime T: type,
    comptime U: type,
    allocator: mem.Allocator,
    list: []const T,
    comptime function: fn (T) U,
) mem.Allocator.Error![]U {
    _ = allocator;
    _ = list;
    _ = function;
    @compileError("please implement the map function");
}

/// Folds each item of `list` into the accumulator, from the first item to the last.
pub fn foldl(
    comptime T: type,
    comptime Acc: type,
    list: []const T,
    initial: Acc,
    comptime function: fn (Acc, T) Acc,
) Acc {
    _ = list;
    _ = initial;
    _ = function;
    @compileError("please implement the foldl function");
}

/// Folds each item of `list` into the accumulator, from the last item to the first.
pub fn foldr(
    comptime T: type,
    comptime Acc: type,
    list: []const T,
    initial: Acc,
    comptime function: fn (Acc, T) Acc,
) Acc {
    _ = list;
    _ = initial;
    _ = function;
    @compileError("please implement the foldr function");
}

/// Returns a new list holding the items of `list` in reverse order.
/// Caller owns the returned memory.
pub fn reverse(
    comptime T: type,
    allocator: mem.Allocator,
    list: []const T,
) mem.Allocator.Error![]T {
    _ = allocator;
    _ = list;
    @compileError("please implement the reverse function");
}
