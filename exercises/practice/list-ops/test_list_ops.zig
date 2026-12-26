const std = @import("std");
const testing = std.testing;

const list_ops = @import("list_ops.zig");

fn isOdd(x: i32) bool {
    return @mod(x, 2) == 1;
}

fn increment(x: i32) i32 {
    return x + 1;
}

fn multiply(acc: i32, el: i32) i32 {
    return el * acc;
}

fn add(acc: i32, el: i32) i32 {
    return el + acc;
}

fn divide(acc: f64, el: f64) f64 {
    return el / acc;
}

fn isNegative(x: f64) bool {
    return x < 0;
}

fn byteCount(s: []const u8) usize {
    return s.len;
}

fn appendDigit(acc: u64, digit: u8) u64 {
    return acc * 10 + digit;
}

fn addByte(acc: u64, el: u8) u64 {
    return acc + el;
}

test "append-empty lists" {
    const list1: []const i32 = &.{};
    const list2: []const i32 = &.{};
    const expected: []const i32 = &.{};
    const actual = try list_ops.append(i32, testing.allocator, list1, list2);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "append-list to empty list" {
    const list1: []const i32 = &.{};
    const list2: []const i32 = &.{ 1, 2, 3, 4 };
    const expected: []const i32 = &.{ 1, 2, 3, 4 };
    const actual = try list_ops.append(i32, testing.allocator, list1, list2);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "append-empty list to list" {
    const list1: []const i32 = &.{ 1, 2, 3, 4 };
    const list2: []const i32 = &.{};
    const expected: []const i32 = &.{ 1, 2, 3, 4 };
    const actual = try list_ops.append(i32, testing.allocator, list1, list2);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "append-non-empty lists" {
    const list1: []const i32 = &.{ 1, 2 };
    const list2: []const i32 = &.{ 2, 3, 4, 5 };
    const expected: []const i32 = &.{ 1, 2, 2, 3, 4, 5 };
    const actual = try list_ops.append(i32, testing.allocator, list1, list2);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "append-strings are lists of bytes" {
    // Genericity: the element type is u8 rather than i32.
    const list1: []const u8 = "hello, ";
    const list2: []const u8 = "world";
    const expected: []const u8 = "hello, world";
    const actual = try list_ops.append(u8, testing.allocator, list1, list2);
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "concat-empty list" {
    const lists: []const []const i32 = &.{};
    const expected: []const i32 = &.{};
    const actual = try list_ops.concat(i32, testing.allocator, lists);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "concat-list of lists" {
    const lists: []const []const i32 = &.{ &.{ 1, 2 }, &.{3}, &.{}, &.{ 4, 5, 6 } };
    const expected: []const i32 = &.{ 1, 2, 3, 4, 5, 6 };
    const actual = try list_ops.concat(i32, testing.allocator, lists);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "concat-list of nested lists" {
    const lists: []const []const []const i32 = &.{ &.{ &.{1}, &.{2} }, &.{&.{3}}, &.{&.{}}, &.{&.{ 4, 5, 6 }} };
    const expected: []const []const i32 = &.{ &.{1}, &.{2}, &.{3}, &.{}, &.{ 4, 5, 6 } };
    const actual = try list_ops.concat([]const i32, testing.allocator, lists);
    defer testing.allocator.free(actual);
    try testing.expectEqualDeep(expected, actual);
}

test "concat-list of strings" {
    // Genericity: the element type is u8 rather than i32.
    const lists: []const []const u8 = &.{ "con", "", "cat", "enate" };
    const expected: []const u8 = "concatenate";
    const actual = try list_ops.concat(u8, testing.allocator, lists);
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "concat-frees everything when an allocation fails" {
    // Fails each allocation in turn: a concat built from repeated appends must not leak the
    // intermediate lists.
    const lists: []const []const i32 = &.{ &.{ 1, 2 }, &.{3}, &.{}, &.{ 4, 5, 6 } };
    const expected: []const i32 = &.{ 1, 2, 3, 4, 5, 6 };
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn run(allocator: std.mem.Allocator, input: []const []const i32, wanted: []const i32) !void {
            const actual = try list_ops.concat(i32, allocator, input);
            defer allocator.free(actual);
            try testing.expectEqualSlices(i32, wanted, actual);
        }
    }.run, .{ lists, expected });
}

test "filter-empty list" {
    const list: []const i32 = &.{};
    const expected: []const i32 = &.{};
    const actual = try list_ops.filter(i32, testing.allocator, list, isOdd);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "filter-non-empty list" {
    const list: []const i32 = &.{ 1, 2, 3, 5 };
    const expected: []const i32 = &.{ 1, 3, 5 };
    const actual = try list_ops.filter(i32, testing.allocator, list, isOdd);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "filter-floats, keeping duplicates in their original order" {
    // Genericity: the element type is f64 rather than i32.
    const list: []const f64 = &.{ -2.5, 3.0, -0.5, 0.0, -2.5, 7.25 };
    const expected: []const f64 = &.{ -2.5, -0.5, -2.5 };
    const actual = try list_ops.filter(f64, testing.allocator, list, isNegative);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(f64, expected, actual);
}

test "filter-frees everything when an allocation fails" {
    // Fails each allocation in turn: a filter that over-allocates and then shrinks must not leak
    // its buffer.
    const list: []const i32 = &.{ 1, 2, 3, 5 };
    const expected: []const i32 = &.{ 1, 3, 5 };
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn run(allocator: std.mem.Allocator, input: []const i32, wanted: []const i32) !void {
            const actual = try list_ops.filter(i32, allocator, input, isOdd);
            defer allocator.free(actual);
            try testing.expectEqualSlices(i32, wanted, actual);
        }
    }.run, .{ list, expected });
}

test "length-empty list" {
    const list: []const i32 = &.{};
    try testing.expectEqual(0, list_ops.length(i32, list));
}

test "length-non-empty list" {
    const list: []const i32 = &.{ 1, 2, 3, 4 };
    try testing.expectEqual(4, list_ops.length(i32, list));
}

test "length-list of strings" {
    // Genericity: the elements are slices, and it is the outer list that is measured.
    const list: []const []const u8 = &.{ "one", "", "three" };
    try testing.expectEqual(3, list_ops.length([]const u8, list));
}

test "map-empty list" {
    const list: []const i32 = &.{};
    const expected: []const i32 = &.{};
    const actual = try list_ops.map(i32, i32, testing.allocator, list, increment);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "map-non-empty list" {
    const list: []const i32 = &.{ 1, 3, 5, 7 };
    const expected: []const i32 = &.{ 2, 4, 6, 8 };
    const actual = try list_ops.map(i32, i32, testing.allocator, list, increment);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "map-result type differs from element type" {
    // Genericity: maps []const u8 to usize, so the result cannot be allocated as a list of the
    // input's element type.
    const list: []const []const u8 = &.{ "", "a", "list", "of", "strings" };
    const expected: []const usize = &.{ 0, 1, 4, 2, 7 };
    const actual = try list_ops.map([]const u8, usize, testing.allocator, list, byteCount);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(usize, expected, actual);
}

test "foldl-empty list" {
    const list: []const i32 = &.{};
    const actual = list_ops.foldl(i32, i32, list, 2, multiply);
    try testing.expectEqual(2, actual);
}

test "foldl-direction independent function applied to non-empty list" {
    const list: []const i32 = &.{ 1, 2, 3, 4 };
    const actual = list_ops.foldl(i32, i32, list, 5, add);
    try testing.expectEqual(15, actual);
}

test "foldl-direction dependent function applied to non-empty list" {
    const list: []const f64 = &.{ 1.0, 2.0, 3.0, 4.0 };
    const actual = list_ops.foldl(f64, f64, list, 24.0, divide);
    try testing.expectApproxEqRel(64.0, actual, 1e-12);
}

test "foldl-accumulator type differs from element type" {
    // Genericity: folds u8 digits into a u64 that overflows u8, with a function that is neither
    // commutative nor associative.
    const list: []const u8 = &.{ 1, 2, 3, 4 };
    const actual = list_ops.foldl(u8, u64, list, 0, appendDigit);
    try testing.expectEqual(1234, actual);
}

test "foldl-large list" {
    // A recursive fold overflows the stack here: Zig does not guarantee tail call elimination.
    const list: []const u8 = &@as([1_000_000]u8, @splat(1));
    const actual = list_ops.foldl(u8, u64, list, 0, addByte);
    try testing.expectEqual(1_000_000, actual);
}

test "foldr-empty list" {
    const list: []const i32 = &.{};
    const actual = list_ops.foldr(i32, i32, list, 2, multiply);
    try testing.expectEqual(2, actual);
}

test "foldr-direction independent function applied to non-empty list" {
    const list: []const i32 = &.{ 1, 2, 3, 4 };
    const actual = list_ops.foldr(i32, i32, list, 5, add);
    try testing.expectEqual(15, actual);
}

test "foldr-direction dependent function applied to non-empty list" {
    const list: []const f64 = &.{ 1.0, 2.0, 3.0, 4.0 };
    const actual = list_ops.foldr(f64, f64, list, 24.0, divide);
    try testing.expectApproxEqRel(9.0, actual, 1e-12);
}

test "foldr-accumulator type differs from element type" {
    // Genericity: folds u8 digits into a u64 that overflows u8, with a function that is neither
    // commutative nor associative.
    const list: []const u8 = &.{ 1, 2, 3, 4 };
    const actual = list_ops.foldr(u8, u64, list, 0, appendDigit);
    try testing.expectEqual(4321, actual);
}

test "foldr-large list" {
    // A recursive fold overflows the stack here: Zig does not guarantee tail call elimination.
    const list: []const u8 = &@as([1_000_000]u8, @splat(1));
    const actual = list_ops.foldr(u8, u64, list, 0, addByte);
    try testing.expectEqual(1_000_000, actual);
}

test "reverse-empty list" {
    const list: []const i32 = &.{};
    const expected: []const i32 = &.{};
    const actual = try list_ops.reverse(i32, testing.allocator, list);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "reverse-non-empty even-length list" {
    const list: []const i32 = &.{ 1, 3, 5, 7 };
    const expected: []const i32 = &.{ 7, 5, 3, 1 };
    const actual = try list_ops.reverse(i32, testing.allocator, list);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "reverse-non-empty odd-length list" {
    const list: []const i32 = &.{ 1, 3, 5, 7, 9, 11, 13 };
    const expected: []const i32 = &.{ 13, 11, 9, 7, 5, 3, 1 };
    const actual = try list_ops.reverse(i32, testing.allocator, list);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, expected, actual);
}

test "reverse-list of lists is not flattened" {
    const list: []const []const i32 = &.{ &.{ 1, 2 }, &.{3}, &.{}, &.{ 4, 5, 6 } };
    const expected: []const []const i32 = &.{ &.{ 4, 5, 6 }, &.{}, &.{3}, &.{ 1, 2 } };
    const actual = try list_ops.reverse([]const i32, testing.allocator, list);
    defer testing.allocator.free(actual);
    try testing.expectEqualDeep(expected, actual);
}

test "reverse-string" {
    // Genericity: the element type is u8 rather than i32.
    const list: []const u8 = "stressed";
    const expected: []const u8 = "desserts";
    const actual = try list_ops.reverse(u8, testing.allocator, list);
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "reverse-list of strings is not flattened" {
    // Genericity: the elements are slices, which must be moved whole rather than reversed
    // themselves.
    const list: []const []const u8 = &.{ "first", "second", "third" };
    const expected: []const []const u8 = &.{ "third", "second", "first" };
    const actual = try list_ops.reverse([]const u8, testing.allocator, list);
    defer testing.allocator.free(actual);
    try testing.expectEqualDeep(expected, actual);
}
