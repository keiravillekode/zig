const std = @import("std");
const mem = std.mem;
const testing = std.testing;

const custom_set = @import("custom_set.zig");
const Set = custom_set.Set;

const Color = enum { red, green, blue };

const Point = struct { x: i8, y: i8 };

test "sets with no elements are empty" {
    var set = try Set(i32).init(testing.allocator, &.{});
    defer set.deinit();
    try testing.expect(set.isEmpty());
}

test "sets with elements are not empty" {
    var set = try Set(i32).init(testing.allocator, &.{1});
    defer set.deinit();
    try testing.expect(!set.isEmpty());
}

test "nothing is contained in an empty set" {
    var set = try Set(i32).init(testing.allocator, &.{});
    defer set.deinit();
    try testing.expect(!set.contains(1));
}

test "when the element is in the set" {
    var set = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set.deinit();
    try testing.expect(set.contains(1));
}

test "when the element is not in the set" {
    var set = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set.deinit();
    try testing.expect(!set.contains(4));
}

test "zero is an element like any other" {
    // Catches hash tables that use 0 to mark an unused slot: the canonical cases never use 0.
    var set = try Set(i32).init(testing.allocator, &.{ 0, 7 });
    defer set.deinit();
    try testing.expect(set.contains(0));
}

test "zero is not in a set it was not added to" {
    // Catches sets that keep their elements in zero-initialized storage and search all of it,
    // and so find 0 in every set.
    var set = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set.deinit();
    try testing.expect(!set.contains(0));
}

test "negative numbers" {
    // Catches hashing a negative number with @intCast or @rem, which panics or gives a negative
    // slot index.
    var set = try Set(i32).init(testing.allocator, &.{ -1, -1000, 5 });
    defer set.deinit();
    try testing.expect(set.contains(-1000));
}

test "smallest and largest 64-bit integers" {
    // Genericity: i64 elements at the bounds of the type, where negating or offsetting a value
    // overflows.
    var set = try Set(i64).init(testing.allocator, &.{ -9_223_372_036_854_775_808, 0, 9_223_372_036_854_775_807 });
    defer set.deinit();
    try testing.expect(set.contains(-9_223_372_036_854_775_808));
}

test "enum values" {
    // Genericity: the element type is an enum.
    var set = try Set(Color).init(testing.allocator, &.{ .red, .blue });
    defer set.deinit();
    try testing.expect(!set.contains(.green));
}

test "structs are compared field by field" {
    // Genericity: the element type is a struct, and every field of it counts.
    var set = try Set(Point).init(testing.allocator, &.{ .{ .x = 1, .y = 2 }, .{ .x = 3, .y = 4 } });
    defer set.deinit();
    try testing.expect(!set.contains(.{ .x = 1, .y = 4 }));
}

test "empty set is a subset of another empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    try testing.expect(set1.subsetOf(set2));
}

test "empty set is a subset of non-empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{1});
    defer set2.deinit();
    try testing.expect(set1.subsetOf(set2));
}

test "non-empty set is not a subset of empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{1});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    try testing.expect(!set1.subsetOf(set2));
}

test "set is a subset of set with exact same elements" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set2.deinit();
    try testing.expect(set1.subsetOf(set2));
}

test "set is a subset of larger set with same elements" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 4, 1, 2, 3 });
    defer set2.deinit();
    try testing.expect(set1.subsetOf(set2));
}

test "set is not a subset of set that does not contain its elements" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 4, 1, 3 });
    defer set2.deinit();
    try testing.expect(!set1.subsetOf(set2));
}

test "set of structs is a subset of a larger set" {
    // Genericity: the element type is a struct.
    var set1 = try Set(Point).init(testing.allocator, &.{.{ .x = 1, .y = 2 }});
    defer set1.deinit();
    var set2 = try Set(Point).init(testing.allocator, &.{ .{ .x = 2, .y = 1 }, .{ .x = 1, .y = 2 }, .{ .x = 0, .y = 0 } });
    defer set2.deinit();
    try testing.expect(set1.subsetOf(set2));
}

test "the empty set is disjoint with itself" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    try testing.expect(set1.disjointFrom(set2));
}

test "empty set is disjoint with non-empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{1});
    defer set2.deinit();
    try testing.expect(set1.disjointFrom(set2));
}

test "non-empty set is disjoint with empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{1});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    try testing.expect(set1.disjointFrom(set2));
}

test "sets are not disjoint if they share an element" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 2, 3 });
    defer set2.deinit();
    try testing.expect(!set1.disjointFrom(set2));
}

test "sets are disjoint if they share no elements" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 3, 4 });
    defer set2.deinit();
    try testing.expect(set1.disjointFrom(set2));
}

test "sets of bytes built from strings that share a letter are not disjoint" {
    // Genericity: the element type is u8, and the sets are built from strings with repeated
    // letters.
    var set1 = try Set(u8).init(testing.allocator, "banana");
    defer set1.deinit();
    var set2 = try Set(u8).init(testing.allocator, "cherry cake");
    defer set2.deinit();
    try testing.expect(!set1.disjointFrom(set2));
}

test "empty sets are equal" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    try testing.expect(set1.eql(set2));
}

test "empty set is not equal to non-empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set2.deinit();
    try testing.expect(!set1.eql(set2));
}

test "non-empty set is not equal to empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    try testing.expect(!set1.eql(set2));
}

test "sets with the same elements are equal" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 2, 1 });
    defer set2.deinit();
    try testing.expect(set1.eql(set2));
}

test "sets with different elements are not equal" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 1, 2, 4 });
    defer set2.deinit();
    try testing.expect(!set1.eql(set2));
}

test "set is not equal to larger set with same elements" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3, 4 });
    defer set2.deinit();
    try testing.expect(!set1.eql(set2));
}

test "set is equal to a set constructed from an array with duplicates" {
    var set1 = try Set(i32).init(testing.allocator, &.{1});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 1, 1 });
    defer set2.deinit();
    try testing.expect(set1.eql(set2));
}

test "sets of the same size whose structs differ in one field are not equal" {
    // Genericity: the element type is a struct, and every field of it counts.
    var set1 = try Set(Point).init(testing.allocator, &.{ .{ .x = 1, .y = 2 }, .{ .x = 3, .y = 4 } });
    defer set1.deinit();
    var set2 = try Set(Point).init(testing.allocator, &.{ .{ .x = 1, .y = 2 }, .{ .x = 4, .y = 3 } });
    defer set2.deinit();
    try testing.expect(!set1.eql(set2));
}

test "sets built from the same duplicated elements in a different order are equal" {
    // Genericity: the element type is u8, and the sets are built from strings with repeated
    // letters.
    var set1 = try Set(u8).init(testing.allocator, "mississippi");
    defer set1.deinit();
    var set2 = try Set(u8).init(testing.allocator, "simp");
    defer set2.deinit();
    try testing.expect(set1.eql(set2));
}

test "add to empty set" {
    var set = try Set(i32).init(testing.allocator, &.{});
    defer set.deinit();
    try set.add(3);
    var expected = try Set(i32).init(testing.allocator, &.{3});
    defer expected.deinit();
    try testing.expect(set.eql(expected));
}

test "add to non-empty set" {
    var set = try Set(i32).init(testing.allocator, &.{ 1, 2, 4 });
    defer set.deinit();
    try set.add(3);
    var expected = try Set(i32).init(testing.allocator, &.{ 1, 2, 3, 4 });
    defer expected.deinit();
    try testing.expect(set.eql(expected));
}

test "adding an existing element does not change the set" {
    var set = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set.deinit();
    try set.add(3);
    var expected = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer expected.deinit();
    try testing.expect(set.eql(expected));
}

test "add many elements, each of them twice" {
    // Catches sets whose storage never grows beyond its initial capacity, and hash tables that
    // lose elements when they are resized.
    var set = try Set(u16).init(testing.allocator, &.{});
    defer set.deinit();
    for (0..2) |_| {
        for (1..1001) |n| try set.add(@intCast(n));
    }
    for (1..1001) |n| try testing.expect(set.contains(@intCast(n)));
    try testing.expect(!set.contains(0));
    try testing.expect(!set.contains(1001));
}

test "add frees everything when an allocation fails" {
    // Fails each allocation in turn: a set that fails to grow must stay valid, so that deinit
    // frees it exactly once.
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn run(allocator: mem.Allocator) !void {
            var set = try Set(i64).init(allocator, &.{ 1, 2, 3, 4, 5, 6, 7, 8 });
            defer set.deinit();
            try set.add(9);
            var expected = try Set(i64).init(allocator, &.{ 9, 8, 7, 6, 5, 4, 3, 2, 1 });
            defer expected.deinit();
            try testing.expect(set.eql(expected));
        }
    }.run, .{});
}

test "intersection of two empty sets is an empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    var actual = try set1.intersectWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "intersection of an empty set and non-empty set is an empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 3, 2, 5 });
    defer set2.deinit();
    var actual = try set1.intersectWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "intersection of a non-empty set and an empty set is an empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3, 4 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    var actual = try set1.intersectWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "intersection of two sets with no shared elements is an empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 4, 5, 6 });
    defer set2.deinit();
    var actual = try set1.intersectWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "intersection of two sets with shared elements is a set of the shared elements" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3, 4 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 3, 2, 5 });
    defer set2.deinit();
    var actual = try set1.intersectWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{ 2, 3 });
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "intersection of sets of bytes built from strings" {
    // Genericity: the element type is u8, and the sets are built from strings with repeated
    // letters.
    var set1 = try Set(u8).init(testing.allocator, "hello");
    defer set1.deinit();
    var set2 = try Set(u8).init(testing.allocator, "world");
    defer set2.deinit();
    var actual = try set1.intersectWith(set2);
    defer actual.deinit();
    var expected = try Set(u8).init(testing.allocator, "lo");
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "intersection frees everything when an allocation fails" {
    // Fails each allocation in turn: the partly built result must not leak.
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn run(allocator: mem.Allocator) !void {
            var set1 = try Set(i64).init(allocator, &.{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20 });
            defer set1.deinit();
            var set2 = try Set(i64).init(allocator, &.{ 0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30, 32, 34, 36, 38 });
            defer set2.deinit();
            var actual = try set1.intersectWith(set2);
            defer actual.deinit();
            var expected = try Set(i64).init(allocator, &.{ 2, 4, 6, 8, 10, 12, 14, 16, 18, 20 });
            defer expected.deinit();
            try testing.expect(actual.eql(expected));
        }
    }.run, .{});
}

test "difference of two empty sets is an empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    var actual = try set1.differenceWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "difference of empty set and non-empty set is an empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 3, 2, 5 });
    defer set2.deinit();
    var actual = try set1.differenceWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "difference of a non-empty set and an empty set is the non-empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 2, 3, 4 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    var actual = try set1.differenceWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{ 1, 2, 3, 4 });
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "difference of two non-empty sets is a set of elements that are only in the first set" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 3, 2, 1 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 2, 4 });
    defer set2.deinit();
    var actual = try set1.differenceWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{ 1, 3 });
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "difference removes all duplicates in the first set" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 1 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{1});
    defer set2.deinit();
    var actual = try set1.differenceWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "difference of sets of 64-bit integers" {
    // Genericity: i64 elements at the bounds of the type.
    var set1 = try Set(i64).init(testing.allocator, &.{ -9_223_372_036_854_775_808, 0, 9_223_372_036_854_775_807 });
    defer set1.deinit();
    var set2 = try Set(i64).init(testing.allocator, &.{ 0, -9_223_372_036_854_775_807 });
    defer set2.deinit();
    var actual = try set1.differenceWith(set2);
    defer actual.deinit();
    var expected = try Set(i64).init(testing.allocator, &.{ 9_223_372_036_854_775_807, -9_223_372_036_854_775_808 });
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "difference frees everything when an allocation fails" {
    // Fails each allocation in turn: the partly built result must not leak.
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn run(allocator: mem.Allocator) !void {
            var set1 = try Set(i64).init(allocator, &.{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20 });
            defer set1.deinit();
            var set2 = try Set(i64).init(allocator, &.{ 5, 10, 15, 20, 25 });
            defer set2.deinit();
            var actual = try set1.differenceWith(set2);
            defer actual.deinit();
            var expected = try Set(i64).init(allocator, &.{ 1, 2, 3, 4, 6, 7, 8, 9, 11, 12, 13, 14, 16, 17, 18, 19 });
            defer expected.deinit();
            try testing.expect(actual.eql(expected));
        }
    }.run, .{});
}

test "union of empty sets is an empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    var actual = try set1.unionWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "union of an empty set and non-empty set is the non-empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{});
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{2});
    defer set2.deinit();
    var actual = try set1.unionWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{2});
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "union of a non-empty set and empty set is the non-empty set" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{});
    defer set2.deinit();
    var actual = try set1.unionWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{ 1, 3 });
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "union of non-empty sets contains all unique elements" {
    var set1 = try Set(i32).init(testing.allocator, &.{ 1, 3 });
    defer set1.deinit();
    var set2 = try Set(i32).init(testing.allocator, &.{ 2, 3 });
    defer set2.deinit();
    var actual = try set1.unionWith(set2);
    defer actual.deinit();
    var expected = try Set(i32).init(testing.allocator, &.{ 3, 2, 1 });
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "union of sets of enum values" {
    // Genericity: the element type is an enum.
    var set1 = try Set(Color).init(testing.allocator, &.{ .red, .green });
    defer set1.deinit();
    var set2 = try Set(Color).init(testing.allocator, &.{ .green, .blue });
    defer set2.deinit();
    var actual = try set1.unionWith(set2);
    defer actual.deinit();
    var expected = try Set(Color).init(testing.allocator, &.{ .blue, .green, .red });
    defer expected.deinit();
    try testing.expect(actual.eql(expected));
}

test "union frees everything when an allocation fails" {
    // Fails each allocation in turn: the partly built result must not leak.
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn run(allocator: mem.Allocator) !void {
            var set1 = try Set(i64).init(allocator, &.{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20 });
            defer set1.deinit();
            var set2 = try Set(i64).init(allocator, &.{ 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30 });
            defer set2.deinit();
            var actual = try set1.unionWith(set2);
            defer actual.deinit();
            var expected = try Set(i64).init(allocator, &.{ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30 });
            defer expected.deinit();
            try testing.expect(actual.eql(expected));
        }
    }.run, .{});
}
