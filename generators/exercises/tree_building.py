from lib import zint, zcomment_list, is_error

HEADER = """const Node = tree_building.Node;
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
"""


def describe(case, parent):
    return case["description"]


def _id(value):
    return "std.math.maxInt(usize)" if value == "maxInt" else zint(value)


def _records(records):
    elems = [
        f".{{ .id = {_id(r['recordId'])}, .parent_id = {_id(r['parentId'])} }}"
        for r in records
    ]
    return f"[_]Record{zcomment_list(elems)}"


def _expected(node):
    node_id = node["id"] if "id" in node else node["recordId"]
    children = node.get("children", [])
    if not children:
        return f".{{ .id = {node_id} }}"
    inner = "".join(f"{_expected(c)},\n" for c in children)
    return f".{{ .id = {node_id}, .children = &.{{\n{inner}}} }}"


def _error(records):
    """The track has one error for bad ids and one for bad parents; ids are checked first."""
    ids = {r["recordId"] for r in records}
    if ids != set(range(len(records))):
        return "InvalidRecordId"
    return "InvalidParent"


def gen_case(case):
    comment = "".join(f"    // {line}\n" for line in case.get("comment", []))
    prop = case["property"]
    inp = case["input"]
    expected = case["expected"]

    if prop == "largeTree":
        return (
            f"{comment}"
            f"    try testLargeTree(.{inp['shape']}, {zint(inp['count'])});\n"
        )

    records = f"{comment}    const records = {_records(inp['records'])};\n"

    if prop == "allocationFailures":
        return (
            f"{records}"
            "    try testing.checkAllAllocationFailures(\n"
            "        testing.allocator,\n"
            "        testBuildTree,\n"
            f"        .{{ &records, Expected{_expected(expected['node'])[1:]} }},\n"
            "    );\n"
        )
    if is_error(expected):
        return (
            f"{records}"
            f"    try testing.expectError(TreeError.{_error(inp['records'])}, buildTree(testing.allocator, &records));\n"
        )
    if "node" not in expected:
        return (
            f"{records}"
            "    var tree = try buildTree(testing.allocator, &records);\n"
            "    defer tree.deinit();\n"
            "    try testing.expectEqual(null, tree.root);\n"
        )
    return (
        f"{records}"
        f"    try testBuildTree(testing.allocator, &records, {_expected(expected['node'])});\n"
    )
