from lib import zstr, is_error

HEADER = """const Node = sgf_parsing.Node;
const ParseError = sgf_parsing.ParseError;
const parse = sgf_parsing.parse;

fn expectNode(expected: Node, actual: Node) !void {
    try testing.expectEqual(expected.properties.len, actual.properties.len);
    for (expected.properties, actual.properties) |expected_property, actual_property| {
        try testing.expectEqualStrings(expected_property.key, actual_property.key);
        try testing.expectEqual(expected_property.values.len, actual_property.values.len);
        for (expected_property.values, actual_property.values) |expected_value, actual_value| {
            try testing.expectEqualStrings(expected_value, actual_value);
        }
    }
    try testing.expectEqual(expected.children.len, actual.children.len);
    for (expected.children, actual.children) |expected_child, actual_child| {
        try expectNode(expected_child, actual_child);
    }
}

fn testParse(allocator: std.mem.Allocator, encoded: []const u8, expected: Node) !void {
    var tree = try parse(allocator, encoded);
    defer tree.deinit();
    try expectNode(expected, tree.root);
}

/// Parses a copy of `encoded`, and overwrites the copy before it looks at the tree.
fn testParseOwned(encoded: []const u8, expected: Node) !void {
    const copy = try testing.allocator.dupe(u8, encoded);
    defer testing.allocator.free(copy);
    var tree = try parse(testing.allocator, copy);
    defer tree.deinit();
    @memset(copy, '?');
    try expectNode(expected, tree.root);
}
"""

_ERROR_MAP = {
    "tree missing": "TreeMissing",
    "tree with no nodes": "TreeWithNoNodes",
    "property must be in uppercase": "PropertyMustBeInUppercase",
    "properties without delimiter": "PropertiesWithoutDelimiter",
    "value not closed": "UnclosedValue",
    "tree not closed": "UnclosedTree",
    "trailing data": "TrailingData",
}


def describe(case, parent):
    return case["description"]


def _node(node):
    fields = []
    if node["properties"]:
        properties = "".join(
            f".{{ .key = {zstr(key)}, .values = &.{{ {', '.join(map(zstr, values))} }} }},\n"
            for key, values in node["properties"].items()
        )
        fields.append(f".properties = &.{{\n{properties}}}")
    if node["children"]:
        children = "".join(f"{_node(child)},\n" for child in node["children"])
        fields.append(f".children = &.{{\n{children}}}")
    return f".{{ {', '.join(fields)} }}"


def gen_case(case):
    comment = "".join(f"    // {line}\n" for line in case.get("comment", []))
    encoded = zstr(case["input"]["encoded"])
    expected = case["expected"]

    if is_error(expected):
        error = _ERROR_MAP[expected["error"]]
        return (
            f"{comment}"
            f"    try testing.expectError(ParseError.{error}, parse(testing.allocator, {encoded}));\n"
        )
    if case["property"] == "allocationFailures":
        return (
            f"{comment}"
            "    try testing.checkAllAllocationFailures(\n"
            "        testing.allocator,\n"
            "        testParse,\n"
            f"        .{{ {encoded}, Node{_node(expected)[1:]} }},\n"
            "    );\n"
        )
    if case["property"] == "parseOwned":
        return f"{comment}    try testParseOwned({encoded}, {_node(expected)});\n"
    return (
        f"{comment}"
        f"    try testParse(testing.allocator, {encoded}, {_node(expected)});\n"
    )
