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

        pub const Node = struct {
            value: T,
            left: ?*Node = null,
            right: ?*Node = null,
            parent: ?*Node = null,
        };

        allocator: mem.Allocator,
        focus: *Node,

        /// Copies `tree`, and returns a zipper focused on the root of the copy.
        /// Caller releases the copy with `deinit`.
        pub fn fromTree(allocator: mem.Allocator, tree: *const Tree(T)) mem.Allocator.Error!Self {
            return .{ .allocator = allocator, .focus = try clone(allocator, tree, null) };
        }

        /// Frees the whole tree, whatever the focus is.
        pub fn deinit(self: Self) void {
            destroy(self.allocator, self.root());
        }

        /// Returns the root of the whole tree, whatever the focus is.
        pub fn toTree(self: Self) *const Node {
            return self.root();
        }

        pub fn value(self: Self) T {
            return self.focus.value;
        }

        pub fn left(self: Self) ?Self {
            return self.at(self.focus.left);
        }

        pub fn right(self: Self) ?Self {
            return self.at(self.focus.right);
        }

        pub fn up(self: Self) ?Self {
            return self.at(self.focus.parent);
        }

        pub fn setValue(self: Self, new_value: T) void {
            self.focus.value = new_value;
        }

        /// Replaces the left subtree of the focus with a copy of `tree`.
        pub fn setLeft(self: Self, tree: ?*const Tree(T)) mem.Allocator.Error!void {
            try self.replace(&self.focus.left, tree);
        }

        /// Replaces the right subtree of the focus with a copy of `tree`.
        pub fn setRight(self: Self, tree: ?*const Tree(T)) mem.Allocator.Error!void {
            try self.replace(&self.focus.right, tree);
        }

        fn at(self: Self, node: ?*Node) ?Self {
            return .{ .allocator = self.allocator, .focus = node orelse return null };
        }

        fn root(self: Self) *Node {
            var node = self.focus;
            while (node.parent) |parent| node = parent;
            return node;
        }

        /// The copy is made before the old subtree is freed,
        /// so that the tree is unchanged when there is not enough memory.
        fn replace(self: Self, child: *?*Node, tree: ?*const Tree(T)) mem.Allocator.Error!void {
            const new_child = if (tree) |t| try clone(self.allocator, t, self.focus) else null;
            if (child.*) |old_child| destroy(self.allocator, old_child);
            child.* = new_child;
        }

        fn clone(allocator: mem.Allocator, tree: *const Tree(T), parent: ?*Node) mem.Allocator.Error!*Node {
            const node = try allocator.create(Node);
            node.* = .{ .value = tree.value, .parent = parent };
            errdefer destroy(allocator, node);
            if (tree.left) |child| node.left = try clone(allocator, child, node);
            if (tree.right) |child| node.right = try clone(allocator, child, node);
            return node;
        }

        fn destroy(allocator: mem.Allocator, node: *Node) void {
            if (node.left) |child| destroy(allocator, child);
            if (node.right) |child| destroy(allocator, child);
            allocator.destroy(node);
        }
    };
}
