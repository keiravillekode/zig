const std = @import("std");
const mem = std.mem;

pub const PovError = error{NodeNotFound};

/// A tree whose nodes carry a label of type `T`.
/// Labels are compared with `eql`, and are unique within a tree.
pub fn Tree(comptime T: type, comptime eql: fn (a: T, b: T) bool) type {
    _ = eql;
    return struct {
        const Self = @This();

        label: T,
        children: []const Self = &.{},

        /// Frees a tree that was returned by `fromPov`.
        pub fn deinit(self: Self, allocator: mem.Allocator) void {
            _ = self;
            _ = allocator;
            @compileError("please implement the deinit method");
        }

        /// Returns a copy of the tree, re-rooted on the node labelled `from`.
        /// Caller owns the returned tree, and frees it with `deinit`.
        pub fn fromPov(self: *const Self, allocator: mem.Allocator, from: T) (mem.Allocator.Error || PovError)!Self {
            _ = self;
            _ = allocator;
            _ = from;
            @compileError("please implement the fromPov method");
        }

        /// Returns the labels of the nodes on the way from `from` to `to`.
        /// Caller owns the returned slice.
        pub fn pathTo(self: *const Self, allocator: mem.Allocator, from: T, to: T) (mem.Allocator.Error || PovError)![]T {
            _ = self;
            _ = allocator;
            _ = from;
            _ = to;
            @compileError("please implement the pathTo method");
        }
    };
}
