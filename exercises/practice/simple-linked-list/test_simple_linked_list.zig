const std = @import("std");
const mem = std.mem;
const testing = std.testing;

const simple_linked_list = @import("simple_linked_list.zig");
const LinkedList = simple_linked_list.LinkedList;

const Song = struct { id: u32, seconds: u16 };

test "count-Empty list has length of zero" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    try testing.expectEqual(0, list.len());
}

test "count-Singleton list has length of one" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{1});
    defer list.deinit();
    try testing.expectEqual(1, list.len());
}

test "count-Non-empty list has correct length" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2, 3 });
    defer list.deinit();
    try testing.expectEqual(3, list.len());
}

test "pop-Pop from empty list is an error" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    try testing.expectEqual(null, list.pop());
}

test "pop-Can pop from singleton list" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{1});
    defer list.deinit();
    try testing.expectEqual(1, list.pop());
}

test "pop-Can pop from non-empty list" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2 });
    defer list.deinit();
    try testing.expectEqual(2, list.pop());
}

test "pop-Can pop multiple items" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2 });
    defer list.deinit();
    try testing.expectEqual(2, list.pop());
    try testing.expectEqual(1, list.pop());
}

test "pop-Pop updates the count" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2 });
    defer list.deinit();
    try testing.expectEqual(2, list.len());
    try testing.expectEqual(2, list.pop());
    try testing.expectEqual(1, list.len());
    try testing.expectEqual(1, list.pop());
    try testing.expectEqual(0, list.len());
}

test "pop-Can push after the list has been emptied" {
    // Catches lists that keep a pointer to a node that was freed when the only item was popped.
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{1});
    defer list.deinit();
    try testing.expectEqual(1, list.pop());
    try testing.expectEqual(null, list.pop());
    try testing.expectEqual(0, list.len());
    try list.push(2);
    try testing.expectEqual(2, list.peek());
    try testing.expectEqual(1, list.len());
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, &.{2}, actual);
}

test "push-Can push to an empty list" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    try list.push(1);
}

test "push-Can push to a non-empty list" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2 });
    defer list.deinit();
    try list.push(3);
}

test "push-Push updates count" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2 });
    defer list.deinit();
    try list.push(3);
    try testing.expectEqual(3, list.len());
}

test "push-Push and pop" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    try list.push(1);
    try list.push(2);
    try testing.expectEqual(2, list.pop());
    try list.push(3);
    try testing.expectEqual(2, list.len());
    try testing.expectEqual(3, list.pop());
    try testing.expectEqual(1, list.pop());
    try testing.expectEqual(0, list.len());
}

test "peek-Peek on empty list is an error" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    try testing.expectEqual(null, list.peek());
}

test "peek-Can peek on singleton list" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{1});
    defer list.deinit();
    try testing.expectEqual(1, list.peek());
}

test "peek-Can peek on non-empty list" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2 });
    defer list.deinit();
    try testing.expectEqual(2, list.peek());
}

test "peek-Peek does not change the count" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2 });
    defer list.deinit();
    try testing.expectEqual(2, list.peek());
    try testing.expectEqual(2, list.len());
}

test "peek-Can peek after a pop and push" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    try list.push(1);
    try list.push(2);
    try testing.expectEqual(2, list.peek());
    try testing.expectEqual(2, list.pop());
    try testing.expectEqual(1, list.peek());
    try list.push(3);
    try testing.expectEqual(3, list.peek());
}

test "toList-Empty linked list to list is empty" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, &.{}, actual);
}

test "toList-To list with multiple values" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2, 3 });
    defer list.deinit();
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, &.{ 1, 2, 3 }, actual);
}

test "toList-To list after a pop" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    try list.push(1);
    try list.push(2);
    try list.push(3);
    try testing.expectEqual(3, list.pop());
    try list.push(4);
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, &.{ 1, 2, 4 }, actual);
}

test "toList-To list does not change the list" {
    // Catches a toSlice that empties the list by popping its items.
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2, 3 });
    defer list.deinit();
    const actual1 = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual1);
    try testing.expectEqualSlices(i32, &.{ 1, 2, 3 }, actual1);
    try testing.expectEqual(3, list.len());
    const actual2 = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual2);
    try testing.expectEqualSlices(i32, &.{ 1, 2, 3 }, actual2);
    try testing.expectEqual(3, list.pop());
}

test "reverse-Reversed empty list has same values" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{});
    defer list.deinit();
    list.reverse();
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, &.{}, actual);
}

test "reverse-Reversed singleton list is same list" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{1});
    defer list.deinit();
    list.reverse();
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, &.{1}, actual);
}

test "reverse-Reversed non-empty list is reversed" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2, 3 });
    defer list.deinit();
    list.reverse();
    try testing.expectEqual(3, list.len());
    try testing.expectEqual(1, list.pop());
    try testing.expectEqual(2, list.pop());
    try testing.expectEqual(3, list.pop());
}

test "reverse-Double reverse" {
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2, 3 });
    defer list.deinit();
    list.reverse();
    list.reverse();
    try testing.expectEqual(3, list.pop());
    try testing.expectEqual(2, list.pop());
    try testing.expectEqual(1, list.pop());
}

test "reverse-Can push and pop after reverse" {
    // Catches lists that keep a pointer to each end, when reverse updates only one of them: the
    // canonical cases only pop from a reversed list.
    var list = try LinkedList(i32).fromSlice(testing.allocator, &.{ 1, 2, 3 });
    defer list.deinit();
    list.reverse();
    try list.push(4);
    try testing.expectEqual(4, list.len());
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, &.{ 3, 2, 1, 4 }, actual);
    try testing.expectEqual(4, list.pop());
    try testing.expectEqual(1, list.pop());
    try testing.expectEqual(2, list.peek());
}

test "reverse-Reverse a long list" {
    // Catches recursive implementations of reverse or deinit, which overflow the stack (Zig does
    // not guarantee tail call elimination), and a push that walks the whole list.
    var list = LinkedList(usize).init(testing.allocator);
    defer list.deinit();
    for (1..1_000_001) |n| try list.push(n);
    try testing.expectEqual(1_000_000, list.len());
    list.reverse();
    try testing.expectEqual(1_000_000, list.len());
    try testing.expectEqual(1, list.pop());
    try testing.expectEqual(2, list.pop());
    list.reverse();
    try testing.expectEqual(1_000_000, list.pop());
}

test "element types-List of strings" {
    // Genericity: the items are slices rather than integers. The list stores the slices, without
    // copying the bytes they point to.
    var list = try LinkedList([]const u8).fromSlice(testing.allocator, &.{ "intro", "verse", "chorus" });
    defer list.deinit();
    try testing.expectEqualStrings("chorus", list.peek().?);
    try testing.expectEqualStrings("chorus", list.pop().?);
    try list.push("bridge");
    list.reverse();
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualDeep(@as([]const []const u8, &.{ "bridge", "verse", "intro" }), actual);
}

test "element types-List of structs" {
    // Genericity: the item type is a struct, which has no zero value.
    var list = LinkedList(Song).init(testing.allocator);
    defer list.deinit();
    try list.push(.{ .id = 7, .seconds = 215 });
    try list.push(.{ .id = 3, .seconds = 187 });
    try testing.expectEqual(2, list.len());
    try testing.expectEqual(Song{ .id = 3, .seconds = 187 }, list.pop());
    try testing.expectEqual(Song{ .id = 7, .seconds = 215 }, list.peek());
    try testing.expectEqual(Song{ .id = 7, .seconds = 215 }, list.pop());
    try testing.expectEqual(null, list.pop());
}

test "memory-Everything is freed when an allocation fails" {
    // Fails each allocation in turn: a fromSlice that fails part-way must free the nodes it has
    // already made.
    try testing.checkAllAllocationFailures(testing.allocator, struct {
        fn run(allocator: mem.Allocator) !void {
            var list = try LinkedList(i32).fromSlice(allocator, &.{ 1, 2, 3, 4, 5 });
            defer list.deinit();
            try list.push(6);
            const actual = try list.toSlice(testing.allocator);
            defer testing.allocator.free(actual);
            try testing.expectEqualSlices(i32, &.{ 1, 2, 3, 4, 5, 6 }, actual);
        }
    }.run, .{});
}

test "memory-A push that fails leaves the list unchanged" {
    // Catches a push that counts or links the new item before the allocation of its node has
    // succeeded.
    var failing = testing.FailingAllocator.init(testing.allocator, .{});
    var list = try LinkedList(i32).fromSlice(failing.allocator(), &.{ 1, 2 });
    defer list.deinit();
    failing.fail_index = failing.alloc_index; // the next allocation fails
    try testing.expectError(error.OutOfMemory, list.push(3));
    try testing.expectEqual(2, list.len());
    try testing.expectEqual(2, list.peek());
    const actual = try list.toSlice(testing.allocator);
    defer testing.allocator.free(actual);
    try testing.expectEqualSlices(i32, &.{ 1, 2 }, actual);
    try testing.expectEqual(2, list.pop());
}
