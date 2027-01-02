import re

from lib import is_error, zbool, zint, zmultiline, zstr

HEADER = """
const Attribute = dot_dsl.Attribute;
const Edge = dot_dsl.Edge;
const Graph = dot_dsl.Graph;
const Node = dot_dsl.Node;

const Expected = struct {
    nodes: []const Node = &.{},
    edges: []const Edge = &.{},
    attrs: []const Attribute = &.{},
};

/// Checks a graph, whatever the order of its nodes, edges and attributes.
fn expectGraph(expected: Expected, actual: Graph) !void {
    try testing.expectEqual(expected.nodes.len, actual.nodes.len);
    for (expected.nodes) |node| {
        const found = for (actual.nodes) |candidate| {
            if (std.mem.eql(u8, node.name, candidate.name)) break candidate;
        } else {
            std.debug.print("\\nnode {s} is missing\\n", .{node.name});
            return error.TestExpectedEqual;
        };
        try expectAttributes(node.attrs, found.attrs);
    }

    try testing.expectEqual(expected.edges.len, actual.edges.len);
    for (expected.edges) |edge| {
        const found = for (actual.edges) |candidate| {
            if (connects(candidate, edge.nodes[0], edge.nodes[1])) break candidate;
            if (connects(candidate, edge.nodes[1], edge.nodes[0])) break candidate;
        } else {
            std.debug.print("\\nedge {s} -- {s} is missing\\n", .{ edge.nodes[0], edge.nodes[1] });
            return error.TestExpectedEqual;
        };
        try expectAttributes(edge.attrs, found.attrs);
    }

    try expectAttributes(expected.attrs, actual.attrs);
}

fn connects(edge: Edge, first: []const u8, second: []const u8) bool {
    return std.mem.eql(u8, edge.nodes[0], first) and std.mem.eql(u8, edge.nodes[1], second);
}

fn expectAttributes(expected: []const Attribute, actual: []const Attribute) !void {
    try testing.expectEqual(expected.len, actual.len);
    for (expected) |attribute| {
        const found = for (actual) |candidate| {
            if (std.mem.eql(u8, attribute.name, candidate.name)) break candidate;
        } else {
            std.debug.print("\\nattribute {s} is missing\\n", .{attribute.name});
            return error.TestExpectedEqual;
        };
        try testing.expectEqualDeep(attribute.value, found.value);
    }
}

/// Runs `scenario` repeatedly, making its first allocation fail, then its second one, and so on,
/// until it completes without a failure.
/// Every failed run has to return `error.OutOfMemory` after freeing all the memory it allocated.
///
/// This is `testing.checkAllAllocationFailures`, except that resizing in place always fails, so that
/// every run makes the same allocations: the one of Zig 0.17.0 lacks that, and reports
/// `error.NondeterministicMemoryUsage` for code that grows an `ArrayList` or an arena.
fn expectNoLeaksOnAllocationFailure(comptime scenario: fn (std.mem.Allocator) anyerror!void) !void {
    var fail_index: usize = 0;
    while (true) : (fail_index += 1) {
        var failing: testing.FailingAllocator = .init(testing.allocator, .{
            .fail_index = fail_index,
            .resize_fail_index = 0,
        });
        if (scenario(failing.allocator())) {
            if (failing.has_induced_failure) return error.SwallowedOutOfMemoryError;
            return;
        } else |err| switch (err) {
            error.OutOfMemory => {},
            else => return err,
        }
        if (failing.allocated_bytes != failing.freed_bytes) {
            std.debug.print("\\nleaked {d} bytes when allocation number {d} failed\\n", .{
                failing.allocated_bytes - failing.freed_bytes,
                fail_index + 1,
            });
            return error.MemoryLeakDetected;
        }
    }
}
"""

_ERRORS = {
    "invalid graph": "InvalidGraph",
    "invalid edge": "InvalidEdge",
    "invalid attribute": "InvalidAttribute",
    "node name must be alphanumeric": "InvalidNodeName",
}


def _value(value):
    if isinstance(value, bool):
        return f".{{ .boolean = {zbool(value)} }}"
    if isinstance(value, int):
        return f".{{ .integer = {zint(value)} }}"
    return f".{{ .string = {zstr(value)} }}"


def _list(items):
    # The trailing commas make `zig fmt` put each item on its own line.
    return "&.{" + "".join(f"\n{item}," for item in items) + "}"


def _attrs(attrs):
    return _list(f".{{ .name = {zstr(name)}, .value = {_value(value)} }}" for name, value in attrs.items())


def _with_attrs(fields, attrs):
    if attrs:
        fields += f", .attrs = {_attrs(attrs)}"
    return f".{{ {fields} }}"


def _expected(expected):
    fields = []
    if expected["nodes"]:
        nodes = (_with_attrs(f".name = {zstr(name)}", attrs) for name, attrs in expected["nodes"].items())
        fields.append(f".nodes = {_list(nodes)},\n")
    if expected["edges"]:
        edges = []
        for key, attrs in expected["edges"].items():
            first, second = re.fullmatch(r"\{(\w+) (\w+)\}", key).groups()
            edges.append(_with_attrs(f".nodes = .{{ {zstr(first)}, {zstr(second)} }}", attrs))
        fields.append(f".edges = {_list(edges)},\n")
    if expected["attrs"]:
        fields.append(f".attrs = {_attrs(expected['attrs'])},\n")
    return ".{" + "".join(fields) + "}"


def _text(case):
    lines = case["input"]["text"]
    if len(lines) == 1 or any(line != line.rstrip() for line in lines):
        # A multiline literal would hide trailing whitespace, and put it in the source file.
        return zstr("\n".join(lines))
    return "\n" + zmultiline("\n".join(lines)) + "\n"


def _statements(case, allocator):
    return (
        f"var graph = try dot_dsl.parse({allocator}, {_text(case)});\n"
        "defer graph.deinit();\n"
        f"try expectGraph({_expected(case['expected'])}, graph);\n"
    )


def gen_case(case):
    comment = f"// {case['comment']}\n" if case.get("comment") else ""
    expected = case["expected"]
    if is_error(expected):
        error = _ERRORS[expected["error"]]
        return comment + f"try testing.expectError(error.{error}, dot_dsl.parse(testing.allocator, {_text(case)}));\n"
    if not case.get("allocationFailures"):
        return comment + _statements(case, "testing.allocator")
    return (
        comment
        + "const scenario = struct {\n"
        + "fn scenario(allocator: std.mem.Allocator) anyerror!void {\n"
        + _statements(case, "allocator")
        + "}\n"
        + "}.scenario;\n"
        + "try expectNoLeaksOnAllocationFailure(scenario);\n"
    )
