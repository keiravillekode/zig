const std = @import("std");
const mem = std.mem;

/// A plain binary tree, as the caller describes it.
pub fn Tree(comptime T: type) type {
    return struct {
        value: T,
        left: ?*const @This() = null,
        right: ?*const @This() = null,
    };
}

/// A position in a binary tree that the zipper owns.
pub fn Zipper(comptime T: type) type {
    return struct {
        const Self = @This();

        /// A node of the tree that the zipper owns.
        /// You may add fields, as long as they have a default value.
        pub const Node = struct {
            value: T,
            left: ?*Node = null,
            right: ?*Node = null,
            parent: ?*Node = null,
        };

        // This struct, as well as its fields and methods, needs to be implemented.

        /// Copies `tree`, and returns a zipper focused on the root of the copy.
        /// Caller releases the copy with `deinit`.
        pub fn fromTree(allocator: mem.Allocator, tree: *const Tree(T)) mem.Allocator.Error!Self {
            _ = allocator;
            _ = tree;
            @compileError("please implement the fromTree method");
        }

        /// Frees the whole tree, whatever the focus is.
        pub fn deinit(self: Self) void {
            _ = self;
            @compileError("please implement the deinit method");
        }

        /// Returns the root of the whole tree, whatever the focus is.
        pub fn toTree(self: Self) *const Node {
            _ = self;
            @compileError("please implement the toTree method");
        }

        pub fn value(self: Self) T {
            _ = self;
            @compileError("please implement the value method");
        }

        pub fn left(self: Self) ?Self {
            _ = self;
            @compileError("please implement the left method");
        }

        pub fn right(self: Self) ?Self {
            _ = self;
            @compileError("please implement the right method");
        }

        pub fn up(self: Self) ?Self {
            _ = self;
            @compileError("please implement the up method");
        }

        pub fn setValue(self: Self, new_value: T) void {
            _ = self;
            _ = new_value;
            @compileError("please implement the setValue method");
        }

        /// Replaces the left subtree of the focus with a copy of `tree`.
        pub fn setLeft(self: Self, tree: ?*const Tree(T)) mem.Allocator.Error!void {
            _ = self;
            _ = tree;
            @compileError("please implement the setLeft method");
        }

        /// Replaces the right subtree of the focus with a copy of `tree`.
        pub fn setRight(self: Self, tree: ?*const Tree(T)) mem.Allocator.Error!void {
            _ = self;
            _ = tree;
            @compileError("please implement the setRight method");
        }
    };
}
