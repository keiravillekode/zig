from lib import zstr, zint

HEADER = """
const StringTree = pov.Tree([]const u8, eqlStrings);
const IntTree = pov.Tree(u32, eqlInts);
const CaselessTree = pov.Tree([]const u8, std.ascii.eqlIgnoreCase);

fn eqlStrings(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

fn eqlInts(a: u32, b: u32) bool {
    return a == b;
}

/// A tree where every node has one child, labelled from `first` to `last`.
/// It is built at compile time, like the tree literals in the tests.
fn chain(comptime first: u32, comptime last: u32) IntTree {
    @setEvalBranchQuota(10_000);
    const result = comptime result: {
        var tree: IntTree = .{ .label = last };
        var label = last;
        while (label != first) {
            label = if (first < last) label - 1 else label + 1;
            const child = tree;
            tree = .{ .label = label, .children = &.{child} };
        }
        break :result tree;
    };
    return result;
}

fn sameLabels(comptime T: type, a: T, b: T) bool {
    return if (T == []const u8) std.mem.eql(u8, a, b) else a == b;
}

/// The order of the children of a node does not matter.
fn sameTrees(comptime T: type, a: anytype, b: @TypeOf(a)) bool {
    if (!sameLabels(T, a.label, b.label)) return false;
    if (a.children.len != b.children.len) return false;
    outer: for (a.children) |a_child| {
        for (b.children) |b_child| {
            if (sameTrees(T, a_child, b_child)) continue :outer;
        }
        return false;
    }
    return true;
}

fn printTree(comptime T: type, tree: anytype) void {
    std.debug.print(if (T == []const u8) "{s}" else "{any}", .{tree.label});
    if (tree.children.len == 0) return;
    for (tree.children, 0..) |child, i| {
        std.debug.print("{s}", .{if (i == 0) "(" else " "});
        printTree(T, child);
    }
    std.debug.print(")", .{});
}

fn expectEqualTrees(comptime T: type, expected: anytype, actual: @TypeOf(expected)) !void {
    if (sameTrees(T, expected, actual)) return;
    std.debug.print("expected ", .{});
    printTree(T, expected);
    std.debug.print(", found ", .{});
    printTree(T, actual);
    std.debug.print("\\n", .{});
    return error.TestExpectedEqual;
}

fn fromPovTest(
    allocator: std.mem.Allocator,
    comptime T: type,
    tree: anytype,
    from: T,
    expected: @TypeOf(tree),
) !void {
    const actual = try tree.fromPov(allocator, from);
    defer actual.deinit(allocator);
    try expectEqualTrees(T, expected, actual);
}

fn pathToTest(
    allocator: std.mem.Allocator,
    comptime T: type,
    tree: anytype,
    from: T,
    to: T,
    expected: []const T,
) !void {
    const actual = try tree.pathTo(allocator, from, to);
    defer allocator.free(actual);
    try testing.expectEqualDeep(expected, actual);
}

// `checkAllAllocationFailures` cannot call a generic function.

fn fromPovStringsTest(
    allocator: std.mem.Allocator,
    tree: StringTree,
    from: []const u8,
    expected: StringTree,
) !void {
    return fromPovTest(allocator, []const u8, tree, from, expected);
}

fn pathToStringsTest(
    allocator: std.mem.Allocator,
    tree: StringTree,
    from: []const u8,
    to: []const u8,
    expected: []const []const u8,
) !void {
    return pathToTest(allocator, []const u8, tree, from, to, expected);
}
"""

_TYPES = {
    "string": ("StringTree", "[]const u8"),
    "int": ("IntTree", "u32"),
    "caseless": ("CaselessTree", "[]const u8"),
}


def describe(case, parent):
    return case["description"]


def _label(value):
    return zstr(value) if isinstance(value, str) else zint(value)


def _tree(node):
    if "chain" in node:
        first, last = node["chain"]
        return f"chain({zint(first)}, {zint(last)})"
    fields = f".label = {_label(node['label'])}"
    children = node.get("children", [])
    if children:
        # The trailing commas make `zig fmt` put each child on its own line.
        inner = "".join(_tree(child) + ",\n" for child in children)
        fields += f",\n.children = &.{{\n{inner}}},\n"
    return f".{{ {fields} }}"


def gen_case(case):
    inp = case["input"]
    expected = case["expected"]
    tree_ty, label_ty = _TYPES[case.get("type", "string")]
    is_path = case["property"] == "pathTo"
    args = _label(inp["from"])
    if is_path:
        args += ", " + _label(inp["to"])

    out = []
    if case.get("comment"):
        out.append(f"// {case['comment']}\n")
    out.append(f"const tree: {tree_ty} = {_tree(inp['tree'])};\n")

    if expected is None:
        method = "pathTo" if is_path else "fromPov"
        release = "testing.allocator.free(a)" if is_path else "a.deinit(testing.allocator)"
        out.append(f"const actual = tree.{method}(testing.allocator, {args});\n")
        out.append(f"defer if (actual) |a| {release} else |_| {{}};\n")
        out.append("try testing.expectError(error.NodeNotFound, actual);\n")
        return "".join(out)

    if is_path and isinstance(expected, dict):
        # A path too long to spell out: every label from `first` to `last`.
        first, last = expected["range"]
        step = "+" if first < last else "-"
        out.append(f"const actual = try tree.pathTo(testing.allocator, {args});\n")
        out.append("defer testing.allocator.free(actual);\n")
        out.append(f"try testing.expectEqual({zint(abs(last - first) + 1)}, actual.len);\n")
        out.append(f"for (actual, 0..) |label, i| try testing.expectEqual({zint(first)} {step} i, label);\n")
        return "".join(out)

    if is_path:
        labels = ", ".join(_label(label) for label in expected)
        out.append(f"const expected = [_]{label_ty}{{ {labels} }};\n")
        expected_arg = "&expected"
    else:
        out.append(f"const expected: {tree_ty} = {_tree(expected)};\n")
        expected_arg = "expected"

    helper = "pathToTest" if is_path else "fromPovTest"
    if case.get("allocationFailures"):
        assert tree_ty == "StringTree"
        helper = helper.replace("Test", "StringsTest")
        out.append(
            "try testing.checkAllAllocationFailures(\n"
            "    testing.allocator,\n"
            f"    {helper},\n"
            f"    .{{ tree, {args}, {expected_arg} }},\n"
            ");\n"
        )
    else:
        out.append(f"try {helper}(testing.allocator, {label_ty}, tree, {args}, {expected_arg});\n")
    return "".join(out)
