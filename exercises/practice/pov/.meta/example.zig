const std = @import("std");
const mem = std.mem;

pub const PovError = error{NodeNotFound};

/// A tree whose nodes carry a label of type `T`.
/// Labels are compared with `eql`, and are unique within a tree.
pub fn Tree(comptime T: type, comptime eql: fn (a: T, b: T) bool) type {
    return struct {
        const Self = @This();

        label: T,
        children: []const Self = &.{},

        /// Frees a tree that was returned by `fromPov`.
        pub fn deinit(self: Self, allocator: mem.Allocator) void {
            for (self.children) |child| child.deinit(allocator);
            allocator.free(self.children);
        }

        /// Returns a copy of the tree, re-rooted on the node labelled `from`.
        /// Caller owns the returned tree, and frees it with `deinit`.
        pub fn fromPov(self: *const Self, allocator: mem.Allocator, from: T) (mem.Allocator.Error || PovError)!Self {
            var path: Path = .empty;
            defer path.deinit(allocator);
            if (!try self.find(allocator, from, &path)) return PovError.NodeNotFound;

            // Walk down from the old root to the new one. At each step, `above` is
            // everything that is not below `node`, already turned upside down.
            var above: ?Self = null;
            errdefer if (above) |tree| tree.deinit(allocator);
            for (path.items[0 .. path.items.len - 1], path.items[1..]) |node, next| {
                above = try node.cloneReplacing(allocator, next, above);
            }
            return path.getLast().cloneReplacing(allocator, null, above);
        }

        /// Returns the labels of the nodes on the way from `from` to `to`.
        /// Caller owns the returned slice.
        pub fn pathTo(self: *const Self, allocator: mem.Allocator, from: T, to: T) (mem.Allocator.Error || PovError)![]T {
            var source: Path = .empty;
            defer source.deinit(allocator);
            if (!try self.find(allocator, from, &source)) return PovError.NodeNotFound;

            var destination: Path = .empty;
            defer destination.deinit(allocator);
            if (!try self.find(allocator, to, &destination)) return PovError.NodeNotFound;

            // Both paths start at the root.
            // The last node they share is where the route turns around.
            var shared: usize = 1;
            while (shared < source.items.len and shared < destination.items.len and
                source.items[shared] == destination.items[shared]) shared += 1;

            const up = source.items[shared - 1 ..];
            const down = destination.items[shared..];
            const labels = try allocator.alloc(T, up.len + down.len);
            for (labels[0..up.len], 0..) |*label, i| label.* = up[up.len - 1 - i].label;
            for (labels[up.len..], down) |*label, node| label.* = node.label;
            return labels;
        }

        const Path = std.ArrayList(*const Self);

        /// Appends to `path` the nodes from `self` down to the node labelled `label`.
        /// Leaves `path` as it was, and returns false, when there is no such node.
        fn find(self: *const Self, allocator: mem.Allocator, label: T, path: *Path) mem.Allocator.Error!bool {
            try path.append(allocator, self);
            if (eql(self.label, label)) return true;
            for (self.children) |*child| {
                if (try child.find(allocator, label, path)) return true;
            }
            _ = path.pop();
            return false;
        }

        /// Returns a deep copy of `self`, without its child `removed`,
        /// and with `added` as an extra, last child.
        /// Takes ownership of `added` only on success.
        fn cloneReplacing(self: *const Self, allocator: mem.Allocator, removed: ?*const Self, added: ?Self) mem.Allocator.Error!Self {
            const count = self.children.len - @intFromBool(removed != null) + @intFromBool(added != null);
            const children = try allocator.alloc(Self, count);
            var cloned: usize = 0;
            errdefer {
                for (children[0..cloned]) |child| child.deinit(allocator);
                allocator.free(children);
            }
            for (self.children) |*child| {
                if (child == removed) continue;
                children[cloned] = try child.cloneReplacing(allocator, null, null);
                cloned += 1;
            }
            if (added) |tree| children[cloned] = tree;
            return .{ .label = self.label, .children = children };
        }
    };
}
