const std = @import("std");
const testing = std.testing;

const tree_building = @import("tree_building.zig");
const Node = tree_building.Node;
const Record = tree_building.Record;
const TreeError = tree_building.TreeError;
const buildTree = tree_building.buildTree;

const Expected = struct {
    id: usize,
    children: []const Expected = &.{},
};

fn expectTree(expected: Expected, actual: *const Node) !void {
    try testing.expectEqual(expected.id, actual.id);
    try testing.expectEqual(expected.children.len, actual.children.len);
    for (expected.children, actual.children) |expected_child, actual_child| {
        try expectTree(expected_child, actual_child);
    }
}

fn testBuildTree(allocator: std.mem.Allocator, records: []const Record, expected: Expected) !void {
    var tree = try buildTree(allocator, records);
    defer tree.deinit();
    try testing.expect(tree.root != null);
    try expectTree(expected, tree.root.?);
}

const Shape = enum {
    /// The parent of node `id` is node `(id - 1) / 2`.
    binary,
    /// The parent of every node is the root.
    star,

    fn parent(shape: Shape, id: usize) usize {
        return switch (shape) {
            .binary => (id -| 1) / 2,
            .star => 0,
        };
    }
};

/// Checks the children of `node`, and returns the number of nodes at or below it.
fn expectShape(shape: Shape, node: *const Node) !usize {
    var count: usize = 1;
    for (node.children, 0..) |child, i| {
        try testing.expectEqual(node.id, shape.parent(child.id));
        if (i > 0) try testing.expect(node.children[i - 1].id < child.id);
        count += try expectShape(shape, child);
    }
    return count;
}

/// Builds a tree of `count` nodes from shuffled records.
fn testLargeTree(shape: Shape, comptime count: usize) !void {
    // Stepping through the ids by a prime that does not divide `count` visits each id once.
    const step = 7_919;
    comptime std.debug.assert(count % step != 0);

    const records = try testing.allocator.alloc(Record, count);
    defer testing.allocator.free(records);
    for (records, 0..) |*record, i| {
        const id = (i * step + count / 2) % count;
        record.* = .{ .id = id, .parent_id = shape.parent(id) };
    }

    var tree = try buildTree(testing.allocator, records);
    defer tree.deinit();
    try testing.expect(tree.root != null);
    try testing.expectEqual(0, tree.root.?.id);
    try testing.expectEqual(count, try expectShape(shape, tree.root.?));
}

test "empty list" {
    const records = [_]Record{};
    var tree = try buildTree(testing.allocator, &records);
    defer tree.deinit();
    try testing.expectEqual(null, tree.root);
}

test "single record" {
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
    };
    try testBuildTree(testing.allocator, &records, .{ .id = 0 });
}

test "three records in order" {
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 2, .parent_id = 0 }, //
    };
    try testBuildTree(testing.allocator, &records, .{ .id = 0, .children = &.{
        .{ .id = 1 },
        .{ .id = 2 },
    } });
}

test "three records in reverse order" {
    const records = [_]Record{
        .{ .id = 2, .parent_id = 0 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 0, .parent_id = 0 }, //
    };
    try testBuildTree(testing.allocator, &records, .{ .id = 0, .children = &.{
        .{ .id = 1 },
        .{ .id = 2 },
    } });
}

test "more than two children" {
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 2, .parent_id = 0 }, //
        .{ .id = 3, .parent_id = 0 }, //
    };
    try testBuildTree(testing.allocator, &records, .{ .id = 0, .children = &.{
        .{ .id = 1 },
        .{ .id = 2 },
        .{ .id = 3 },
    } });
}

test "binary tree" {
    const records = [_]Record{
        .{ .id = 5, .parent_id = 1 }, //
        .{ .id = 3, .parent_id = 2 }, //
        .{ .id = 2, .parent_id = 0 }, //
        .{ .id = 4, .parent_id = 1 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 6, .parent_id = 2 }, //
    };
    try testBuildTree(testing.allocator, &records, .{ .id = 0, .children = &.{
        .{ .id = 1, .children = &.{
            .{ .id = 4 },
            .{ .id = 5 },
        } },
        .{ .id = 2, .children = &.{
            .{ .id = 3 },
            .{ .id = 6 },
        } },
    } });
}

test "unbalanced tree" {
    const records = [_]Record{
        .{ .id = 5, .parent_id = 2 }, //
        .{ .id = 3, .parent_id = 2 }, //
        .{ .id = 2, .parent_id = 0 }, //
        .{ .id = 4, .parent_id = 1 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 6, .parent_id = 2 }, //
    };
    try testBuildTree(testing.allocator, &records, .{ .id = 0, .children = &.{
        .{ .id = 1, .children = &.{
            .{ .id = 4 },
        } },
        .{ .id = 2, .children = &.{
            .{ .id = 3 },
            .{ .id = 5 },
            .{ .id = 6 },
        } },
    } });
}

test "one root node and has parent" {
    const records = [_]Record{
        .{ .id = 0, .parent_id = 1 }, //
    };
    try testing.expectError(TreeError.InvalidParent, buildTree(testing.allocator, &records));
}

test "root node has parent" {
    const records = [_]Record{
        .{ .id = 0, .parent_id = 1 }, //
        .{ .id = 1, .parent_id = 0 }, //
    };
    try testing.expectError(TreeError.InvalidParent, buildTree(testing.allocator, &records));
}

test "no root node" {
    const records = [_]Record{
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 2, .parent_id = 0 }, //
    };
    try testing.expectError(TreeError.InvalidRecordId, buildTree(testing.allocator, &records));
}

test "duplicate node" {
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 1, .parent_id = 0 }, //
    };
    try testing.expectError(TreeError.InvalidRecordId, buildTree(testing.allocator, &records));
}

test "duplicate root" {
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 0, .parent_id = 0 }, //
    };
    try testing.expectError(TreeError.InvalidRecordId, buildTree(testing.allocator, &records));
}

test "non-continuous" {
    const records = [_]Record{
        .{ .id = 2, .parent_id = 0 }, //
        .{ .id = 4, .parent_id = 2 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 0, .parent_id = 0 }, //
    };
    try testing.expectError(TreeError.InvalidRecordId, buildTree(testing.allocator, &records));
}

test "cycle directly" {
    const records = [_]Record{
        .{ .id = 5, .parent_id = 2 }, //
        .{ .id = 3, .parent_id = 2 }, //
        .{ .id = 2, .parent_id = 2 }, //
        .{ .id = 4, .parent_id = 1 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 6, .parent_id = 3 }, //
    };
    try testing.expectError(TreeError.InvalidParent, buildTree(testing.allocator, &records));
}

test "cycle indirectly" {
    const records = [_]Record{
        .{ .id = 5, .parent_id = 2 }, //
        .{ .id = 3, .parent_id = 2 }, //
        .{ .id = 2, .parent_id = 6 }, //
        .{ .id = 4, .parent_id = 1 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 6, .parent_id = 3 }, //
    };
    try testing.expectError(TreeError.InvalidParent, buildTree(testing.allocator, &records));
}

test "higher id parent of lower id" {
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 2, .parent_id = 0 }, //
        .{ .id = 1, .parent_id = 2 }, //
    };
    try testing.expectError(TreeError.InvalidParent, buildTree(testing.allocator, &records));
}

test "duplicate id hides a missing id" {
    // The highest id is `records.len - 1`, but id 1 is missing.
    // This catches solutions that only check the highest id, or the number of records.
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 2, .parent_id = 0 }, //
        .{ .id = 2, .parent_id = 0 }, //
    };
    try testing.expectError(TreeError.InvalidRecordId, buildTree(testing.allocator, &records));
}

test "record id far out of range" {
    // This catches solutions that compute `highest_id + 1`, which overflows,
    // or that allocate a table as large as the highest id.
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = std.math.maxInt(usize), .parent_id = 0 }, //
    };
    try testing.expectError(TreeError.InvalidRecordId, buildTree(testing.allocator, &records));
}

test "parent id out of range" {
    // This catches solutions that look up the parent node before validating the parent id.
    const records = [_]Record{
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 2, .parent_id = 7 }, //
    };
    try testing.expectError(TreeError.InvalidParent, buildTree(testing.allocator, &records));
}

test "no memory is leaked when an allocation fails" {
    // This makes each allocation fail in turn, and expects `error.OutOfMemory` without a leak.
    // This catches a missing `errdefer` for the part of the tree that is already built.
    const records = [_]Record{
        .{ .id = 5, .parent_id = 2 }, //
        .{ .id = 3, .parent_id = 2 }, //
        .{ .id = 2, .parent_id = 0 }, //
        .{ .id = 4, .parent_id = 1 }, //
        .{ .id = 1, .parent_id = 0 }, //
        .{ .id = 0, .parent_id = 0 }, //
        .{ .id = 6, .parent_id = 2 }, //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBuildTree,
        .{ &records, Expected{ .id = 0, .children = &.{
            .{ .id = 1, .children = &.{
                .{ .id = 4 },
            } },
            .{ .id = 2, .children = &.{
                .{ .id = 3 },
                .{ .id = 5 },
                .{ .id = 6 },
            } },
        } } },
    );
}

test "large binary tree" {
    // A solution that searches the records for each id, or for each parent, takes quadratic time.
    // It is visibly slow here, whereas a linear time solution is instant.
    try testLargeTree(.binary, 10_000);
}

test "large tree where every node is a child of the root" {
    // A solution that copies or sorts the children of a node for each child it adds
    // takes quadratic time, and is visibly slow here.
    try testLargeTree(.star, 10_000);
}
