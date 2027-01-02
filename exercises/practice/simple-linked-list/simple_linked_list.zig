const std = @import("std");
const mem = std.mem;

/// A singly linked list of items of type `T`.
/// Items are pushed to, and popped from, the end of the list.
pub fn LinkedList(comptime T: type) type {
    return struct {
        const Self = @This();

        // This struct, as well as its fields and methods, needs to be implemented.

        /// Creates an empty list.
        /// Call `deinit` to free it.
        pub fn init(allocator: mem.Allocator) Self {
            _ = allocator;
            @compileError("please implement the init method");
        }

        /// Creates a list holding the given `items`, pushed from first to last.
        /// Call `deinit` to free it.
        pub fn fromSlice(allocator: mem.Allocator, items: []const T) mem.Allocator.Error!Self {
            _ = allocator;
            _ = items;
            @compileError("please implement the fromSlice method");
        }

        /// Frees the memory held by the list.
        pub fn deinit(self: *Self) void {
            _ = self;
            @compileError("please implement the deinit method");
        }

        /// Returns the number of items in the list.
        pub fn len(self: Self) usize {
            _ = self;
            @compileError("please implement the len method");
        }

        /// Adds `item` to the end of the list.
        pub fn push(self: *Self, item: T) mem.Allocator.Error!void {
            _ = self;
            _ = item;
            @compileError("please implement the push method");
        }

        /// Removes the last item of the list and returns it, or returns null if the list is empty.
        pub fn pop(self: *Self) ?T {
            _ = self;
            @compileError("please implement the pop method");
        }

        /// Returns the last item of the list without removing it, or null if the list is empty.
        pub fn peek(self: Self) ?T {
            _ = self;
            @compileError("please implement the peek method");
        }

        /// Reverses the order of the items, in place.
        pub fn reverse(self: *Self) void {
            _ = self;
            @compileError("please implement the reverse method");
        }

        /// Returns the items of the list, from the first pushed to the last.
        /// Caller owns the returned memory.
        pub fn toSlice(self: Self, allocator: mem.Allocator) mem.Allocator.Error![]T {
            _ = self;
            _ = allocator;
            @compileError("please implement the toSlice method");
        }
    };
}
