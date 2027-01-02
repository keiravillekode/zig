const std = @import("std");
const mem = std.mem;

/// A set of unique elements of type `T`.
pub fn Set(comptime T: type) type {
    return struct {
        const Self = @This();

        // This struct, as well as its fields and methods, needs to be implemented.

        /// Creates a set holding the distinct elements of `elements`.
        /// Call `deinit` to free it.
        pub fn init(allocator: mem.Allocator, elements: []const T) mem.Allocator.Error!Self {
            _ = allocator;
            _ = elements;
            @compileError("please implement the init method");
        }

        /// Frees the memory held by the set.
        pub fn deinit(self: *Self) void {
            _ = self;
            @compileError("please implement the deinit method");
        }

        /// Returns whether the set has no elements.
        pub fn isEmpty(self: Self) bool {
            _ = self;
            @compileError("please implement the isEmpty method");
        }

        /// Returns whether `element` is in the set.
        pub fn contains(self: Self, element: T) bool {
            _ = self;
            _ = element;
            @compileError("please implement the contains method");
        }

        /// Returns whether every element of the set is also in `other`.
        pub fn subsetOf(self: Self, other: Self) bool {
            _ = self;
            _ = other;
            @compileError("please implement the subsetOf method");
        }

        /// Returns whether the set and `other` have no element in common.
        pub fn disjointFrom(self: Self, other: Self) bool {
            _ = self;
            _ = other;
            @compileError("please implement the disjointFrom method");
        }

        /// Returns whether the set and `other` have exactly the same elements.
        pub fn eql(self: Self, other: Self) bool {
            _ = self;
            _ = other;
            @compileError("please implement the eql method");
        }

        /// Adds `element` to the set, which is left unchanged if it is already there.
        pub fn add(self: *Self, element: T) mem.Allocator.Error!void {
            _ = self;
            _ = element;
            @compileError("please implement the add method");
        }

        /// Returns a new set of the elements that are in both the set and `other`.
        /// The new set uses the allocator of this set; call `deinit` to free it.
        pub fn intersectWith(self: Self, other: Self) mem.Allocator.Error!Self {
            _ = self;
            _ = other;
            @compileError("please implement the intersectWith method");
        }

        /// Returns a new set of the elements of the set that are not in `other`.
        /// The new set uses the allocator of this set; call `deinit` to free it.
        pub fn differenceWith(self: Self, other: Self) mem.Allocator.Error!Self {
            _ = self;
            _ = other;
            @compileError("please implement the differenceWith method");
        }

        /// Returns a new set of the elements that are in the set, in `other`, or in both.
        /// The new set uses the allocator of this set; call `deinit` to free it.
        pub fn unionWith(self: Self, other: Self) mem.Allocator.Error!Self {
            _ = self;
            _ = other;
            @compileError("please implement the unionWith method");
        }
    };
}
