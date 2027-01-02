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

pub const Tree = struct {
    /// The node with id 0, or `null` when the tree is empty.
    root: ?*const Node,

    allocator: mem.Allocator,
    /// Every node of the tree; the node with id `i` is `nodes[i]`.
    nodes: []Node,
    /// Backing storage for all the `children` slices.
    links: []*const Node,

    /// Frees all memory owned by the tree.
    pub fn deinit(self: *Tree) void {
        self.allocator.free(self.links);
        self.allocator.free(self.nodes);
        self.* = undefined;
    }
};

/// Builds a tree from `records`, which may be in any order.
/// Caller owns the returned tree, and must call `deinit` on it.
pub fn buildTree(
    allocator: mem.Allocator,
    records: []const Record,
) (mem.Allocator.Error || TreeError)!Tree {
    const count = records.len;

    // parents[id] is the parent id of the record `id`.
    const unseen = std.math.maxInt(usize);
    const parents = try allocator.alloc(usize, count);
    defer allocator.free(parents);
    @memset(parents, unseen);
    for (records) |record| {
        if (record.id >= count or parents[record.id] != unseen) return TreeError.InvalidRecordId;
        parents[record.id] = record.parent_id;
    }
    // There are `count` distinct ids below `count`, so every id is present.
    for (parents, 0..) |parent, id| {
        if (parent >= id and id != 0) return TreeError.InvalidParent;
        if (parent != 0 and id == 0) return TreeError.InvalidParent;
    }

    const nodes = try allocator.alloc(Node, count);
    errdefer allocator.free(nodes);
    const links = try allocator.alloc(*const Node, count -| 1);
    errdefer allocator.free(links);

    // slots[id] starts as the number of children of node `id`,
    // and then becomes the index in `links` where its next child goes.
    const slots = try allocator.alloc(usize, count);
    defer allocator.free(slots);
    @memset(slots, 0);
    if (count > 0) {
        for (parents[1..]) |parent| slots[parent] += 1;
    }
    var start: usize = 0;
    for (nodes, slots, 0..) |*node, *slot, id| {
        const child_count = slot.*;
        node.* = .{ .id = id, .children = links[start..][0..child_count] };
        slot.* = start;
        start += child_count;
    }
    // Visiting the nodes in ascending order of id leaves each `children` slice sorted.
    if (count > 0) {
        for (parents[1..], nodes[1..]) |parent, *node| {
            links[slots[parent]] = node;
            slots[parent] += 1;
        }
    }

    return .{
        .root = if (count > 0) &nodes[0] else null,
        .allocator = allocator,
        .nodes = nodes,
        .links = links,
    };
}
