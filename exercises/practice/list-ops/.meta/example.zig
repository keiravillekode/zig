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
    return concat(T, allocator, &.{ list1, list2 });
}

/// Returns a new list holding the items of every list in `lists`, in order.
/// Caller owns the returned memory.
pub fn concat(
    comptime T: type,
    allocator: mem.Allocator,
    lists: []const []const T,
) mem.Allocator.Error![]T {
    var total: usize = 0;
    for (lists) |list| total += list.len;

    const result = try allocator.alloc(T, total);
    var index: usize = 0;
    for (lists) |list| {
        for (list) |item| {
            result[index] = item;
            index += 1;
        }
    }
    return result;
}

/// Returns a new list holding the items of `list` for which `predicate` is true, in order.
/// Caller owns the returned memory.
pub fn filter(
    comptime T: type,
    allocator: mem.Allocator,
    list: []const T,
    comptime predicate: fn (T) bool,
) mem.Allocator.Error![]T {
    var count: usize = 0;
    for (list) |item| {
        if (predicate(item)) count += 1;
    }

    const result = try allocator.alloc(T, count);
    var index: usize = 0;
    for (list) |item| {
        if (predicate(item)) {
            result[index] = item;
            index += 1;
        }
    }
    return result;
}

/// Returns the number of items in `list`.
pub fn length(comptime T: type, list: []const T) usize {
    var count: usize = 0;
    for (list) |_| count += 1;
    return count;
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
    const result = try allocator.alloc(U, list.len);
    for (list, result) |item, *slot| slot.* = function(item);
    return result;
}

/// Folds each item of `list` into the accumulator, from the first item to the last.
pub fn foldl(
    comptime T: type,
    comptime Acc: type,
    list: []const T,
    initial: Acc,
    comptime function: fn (Acc, T) Acc,
) Acc {
    var acc = initial;
    for (list) |item| acc = function(acc, item);
    return acc;
}

/// Folds each item of `list` into the accumulator, from the last item to the first.
pub fn foldr(
    comptime T: type,
    comptime Acc: type,
    list: []const T,
    initial: Acc,
    comptime function: fn (Acc, T) Acc,
) Acc {
    var acc = initial;
    var index = list.len;
    while (index > 0) {
        index -= 1;
        acc = function(acc, list[index]);
    }
    return acc;
}

/// Returns a new list holding the items of `list` in reverse order.
/// Caller owns the returned memory.
pub fn reverse(
    comptime T: type,
    allocator: mem.Allocator,
    list: []const T,
) mem.Allocator.Error![]T {
    const result = try allocator.alloc(T, list.len);
    for (list, 0..) |item, index| result[list.len - 1 - index] = item;
    return result;
}
