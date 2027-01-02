const std = @import("std");
const mem = std.mem;

/// A singly linked list of items of type `T`.
/// Items are pushed to, and popped from, the end of the list.
pub fn LinkedList(comptime T: type) type {
    return struct {
        const Self = @This();

        const Node = struct {
            item: T,
            /// The node that was pushed just before this one.
            previous: ?*Node,
        };

        allocator: mem.Allocator,
        /// The most recently pushed node.
        last: ?*Node = null,
        count: usize = 0,

        /// Creates an empty list.
        /// Call `deinit` to free it.
        pub fn init(allocator: mem.Allocator) Self {
            return .{ .allocator = allocator };
        }

        /// Creates a list holding the given `items`, pushed from first to last.
        /// Call `deinit` to free it.
        pub fn fromSlice(allocator: mem.Allocator, items: []const T) mem.Allocator.Error!Self {
            var self = init(allocator);
            errdefer self.deinit();
            for (items) |item| try self.push(item);
            return self;
        }

        /// Frees the memory held by the list.
        pub fn deinit(self: *Self) void {
            while (self.pop()) |_| {}
        }

        /// Returns the number of items in the list.
        pub fn len(self: Self) usize {
            return self.count;
        }

        /// Adds `item` to the end of the list.
        pub fn push(self: *Self, item: T) mem.Allocator.Error!void {
            const node = try self.allocator.create(Node);
            node.* = .{ .item = item, .previous = self.last };
            self.last = node;
            self.count += 1;
        }

        /// Removes the last item of the list and returns it, or returns null if the list is empty.
        pub fn pop(self: *Self) ?T {
            const node = self.last orelse return null;
            defer self.allocator.destroy(node);
            self.last = node.previous;
            self.count -= 1;
            return node.item;
        }

        /// Returns the last item of the list without removing it, or null if the list is empty.
        pub fn peek(self: Self) ?T {
            const node = self.last orelse return null;
            return node.item;
        }

        /// Reverses the order of the items, in place.
        pub fn reverse(self: *Self) void {
            var reversed: ?*Node = null;
            var remaining = self.last;
            while (remaining) |node| {
                remaining = node.previous;
                node.previous = reversed;
                reversed = node;
            }
            self.last = reversed;
        }

        /// Returns the items of the list, from the first pushed to the last.
        /// Caller owns the returned memory.
        pub fn toSlice(self: Self, allocator: mem.Allocator) mem.Allocator.Error![]T {
            const items = try allocator.alloc(T, self.count);
            var index = items.len;
            var next = self.last;
            while (next) |node| : (next = node.previous) {
                index -= 1;
                items[index] = node.item;
            }
            return items;
        }
    };
}
