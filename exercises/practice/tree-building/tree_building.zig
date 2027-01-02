const std = @import("std");
const mem = std.mem;

pub const TreeError = error{
    /// The record ids are not exactly `0`, `1`, ..., `records.len - 1`.
    InvalidRecordId,
    /// The root record is not its own parent,
    /// or another record has a parent id that is not lower than its own id.
    InvalidParent,
};

pub const Record = struct {
    id: usize,
    parent_id: usize,
};

pub const Node = struct {
    id: usize,
    /// The children of this node, in ascending order of id.
    children: []const *const Node,
};

// The tests use only the `root` field and the `deinit` method of `Tree`.
// You are free to change everything else about it.
pub const Tree = struct {
    /// The node with id 0, or `null` when the tree is empty.
    root: ?*const Node,

    a: mem.Allocator,

    /// Frees all memory owned by the tree.
    pub fn deinit(self: *Tree) void {
        if (self.root != null) {
            freeNode(self.a, self.root.?);
        }
    }
};

fn freeNode(a: mem.Allocator, n: *const Node) void {
    var i: usize = 0;
    while (i < n.children.len) {
        freeNode(a, n.children[i]);
        i = i + 1;
    }
    a.free(n.children);
    a.destroy(n);
}

/// Builds a tree from `records`, which may be in any order.
/// Caller owns the returned tree, and must call `deinit` on it.
///
/// This implementation works, but it is slow and hard to follow.
/// Please refactor it!
pub fn buildTree(
    allocator: mem.Allocator,
    records: []const Record,
) (mem.Allocator.Error || TreeError)!Tree {
    if (records.len == 0) {
        return Tree{ .root = null, .a = allocator };
    } else {
        var i: usize = 0;
        while (i < records.len) {
            var cnt: usize = 0;
            var j: usize = 0;
            while (j < records.len) {
                if (records[j].id == i) {
                    cnt = cnt + 1;
                }
                j = j + 1;
            }
            if (cnt == 0) {
                return TreeError.InvalidRecordId;
            } else if (cnt > 1) {
                return TreeError.InvalidRecordId;
            }
            i = i + 1;
        }
        i = 0;
        while (i < records.len) {
            if (records[i].id == 0) {
                if (records[i].parent_id != 0) {
                    return TreeError.InvalidParent;
                }
            } else {
                if (records[i].parent_id > records[i].id) {
                    return TreeError.InvalidParent;
                } else if (records[i].parent_id == records[i].id) {
                    return TreeError.InvalidParent;
                }
            }
            i = i + 1;
        }
        var tmp = try allocator.alloc(*Node, records.len);
        defer allocator.free(tmp);
        var made: usize = 0;
        var ok = false;
        defer {
            if (!ok) {
                var k: usize = 0;
                while (k < made) {
                    allocator.free(tmp[k].children);
                    allocator.destroy(tmp[k]);
                    k = k + 1;
                }
            }
        }
        i = 0;
        while (i < records.len) {
            var j: usize = 0;
            while (j < records.len) {
                if (records[j].id == i) {
                    const n = try allocator.create(Node);
                    n.id = i;
                    n.children = &[_]*const Node{};
                    tmp[made] = n;
                    made = made + 1;
                    if (i != 0) {
                        var k: usize = 0;
                        while (k < made) {
                            if (tmp[k].id == records[j].parent_id) {
                                const old = tmp[k].children;
                                var new = try allocator.alloc(*const Node, old.len + 1);
                                var m: usize = 0;
                                while (m < old.len) {
                                    new[m] = old[m];
                                    m = m + 1;
                                }
                                new[old.len] = n;
                                allocator.free(old);
                                tmp[k].children = new;
                            }
                            k = k + 1;
                        }
                    }
                }
                j = j + 1;
            }
            i = i + 1;
        }
        ok = true;
        return Tree{ .root = tmp[0], .a = allocator };
    }
}
