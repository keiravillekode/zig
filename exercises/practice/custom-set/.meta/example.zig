const std = @import("std");
const mem = std.mem;

/// A set of unique elements of type `T`.
/// Elements are compared with `std.meta.eql`.
pub fn Set(comptime T: type) type {
    return struct {
        const Self = @This();

        allocator: mem.Allocator,
        /// The elements, in no particular order and without duplicates.
        elements: std.ArrayList(T) = .empty,

        /// Creates a set holding the distinct elements of `elements`.
        /// Call `deinit` to free it.
        pub fn init(allocator: mem.Allocator, elements: []const T) mem.Allocator.Error!Self {
            var self: Self = .{ .allocator = allocator };
            errdefer self.deinit();
            for (elements) |element| try self.add(element);
            return self;
        }

        /// Frees the memory held by the set.
        pub fn deinit(self: *Self) void {
            self.elements.deinit(self.allocator);
        }

        /// Returns whether the set has no elements.
        pub fn isEmpty(self: Self) bool {
            return self.elements.items.len == 0;
        }

        /// Returns whether `element` is in the set.
        pub fn contains(self: Self, element: T) bool {
            for (self.elements.items) |item| {
                if (std.meta.eql(item, element)) return true;
            }
            return false;
        }

        /// Returns whether every element of the set is also in `other`.
        pub fn subsetOf(self: Self, other: Self) bool {
            for (self.elements.items) |item| {
                if (!other.contains(item)) return false;
            }
            return true;
        }

        /// Returns whether the set and `other` have no element in common.
        pub fn disjointFrom(self: Self, other: Self) bool {
            for (self.elements.items) |item| {
                if (other.contains(item)) return false;
            }
            return true;
        }

        /// Returns whether the set and `other` have exactly the same elements.
        pub fn eql(self: Self, other: Self) bool {
            return self.elements.items.len == other.elements.items.len and self.subsetOf(other);
        }

        /// Adds `element` to the set, which is left unchanged if it is already there.
        pub fn add(self: *Self, element: T) mem.Allocator.Error!void {
            if (self.contains(element)) return;
            try self.elements.append(self.allocator, element);
        }

        /// Returns a new set of the elements that are in both the set and `other`.
        /// The new set uses the allocator of this set; call `deinit` to free it.
        pub fn intersectWith(self: Self, other: Self) mem.Allocator.Error!Self {
            var result: Self = .{ .allocator = self.allocator };
            errdefer result.deinit();
            for (self.elements.items) |item| {
                if (other.contains(item)) try result.elements.append(result.allocator, item);
            }
            return result;
        }

        /// Returns a new set of the elements of the set that are not in `other`.
        /// The new set uses the allocator of this set; call `deinit` to free it.
        pub fn differenceWith(self: Self, other: Self) mem.Allocator.Error!Self {
            var result: Self = .{ .allocator = self.allocator };
            errdefer result.deinit();
            for (self.elements.items) |item| {
                if (!other.contains(item)) try result.elements.append(result.allocator, item);
            }
            return result;
        }

        /// Returns a new set of the elements that are in the set, in `other`, or in both.
        /// The new set uses the allocator of this set; call `deinit` to free it.
        pub fn unionWith(self: Self, other: Self) mem.Allocator.Error!Self {
            var result = try Self.init(self.allocator, self.elements.items);
            errdefer result.deinit();
            for (other.elements.items) |item| try result.add(item);
            return result;
        }
    };
}
