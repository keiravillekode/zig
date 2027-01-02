from lib import zstr, zint, zfloat

HEADER = """
const Tree = zipper.Tree;
const Zipper = zipper.Zipper;

/// A tree where every node has only a left child, with values from 0 to `depth`.
fn leftChain(comptime depth: i32) Tree(i32) {
    @setEvalBranchQuota(10_000);
    const result = comptime result: {
        var tree: Tree(i32) = .{ .value = depth };
        var value = depth;
        while (value > 0) {
            value -= 1;
            const child = tree;
            tree = .{ .value = value, .left = &child };
        }
        break :result tree;
    };
    return result;
}

fn expectEqualTrees(comptime T: type, expected: ?*const Tree(T), actual: ?*const Zipper(T).Node) anyerror!void {
    const expected_node = expected orelse return testing.expectEqual(null, actual);
    const actual_node = actual orelse return error.TestExpectedEqual;
    try testing.expectEqualDeep(expected_node.value, actual_node.value);
    try expectEqualTrees(T, expected_node.left, actual_node.left);
    try expectEqualTrees(T, expected_node.right, actual_node.right);
}
"""

_TYPES = {"int": "i32", "string": "[]const u8", "float": "f64"}
_MOVES = ("left", "right", "up")
_SETTERS = {"set_value": "setValue", "set_left": "setLeft", "set_right": "setRight"}


def _value(value):
    if isinstance(value, str):
        return zstr(value)
    if isinstance(value, float):
        return zfloat(value)
    return zint(value)


def _fields(node):
    fields = [f".value = {_value(node['value'])}"]
    fields += [f".{side} = {_tree(node[side])}" for side in ("left", "right") if node.get(side) is not None]
    if len(fields) == 1:
        return fields[0]
    # The trailing commas make `zig fmt` put each field on its own line.
    return "".join(field + ",\n" for field in fields)


def _tree(node):
    if node is None:
        return "null"
    if "leftChain" in node:
        return f"&leftChain({zint(node['leftChain'])})"
    return f"&.{{ {_fields(node)} }}"


class _Body:
    """The statements of a test, following the focus through a list of operations."""

    def __init__(self, ty, allocator):
        self.ty = ty
        self.allocator = allocator
        self.lines = []
        self.focus = "root"  # the variable that moves are applied to
        self.moves = ""  # moves not yet stored in a variable
        self.moved = False

    def start(self, tree):
        self.lines.append(
            f"const root = try Zipper({self.ty}).fromTree({self.allocator}, {_tree(tree)});\n"
            "defer root.deinit();\n"
        )

    def settle(self):
        """Stores pending moves in a variable, for a statement that is not a move."""
        if self.moves:
            self.lines.append(self._assign(f"{self.focus}{self.moves}"))
            self.moves = ""

    def _assign(self, expression):
        if self.focus == "root":
            self.focus = "focus"
            return f"var focus = {expression};\n"
        self.moved = True
        return f"focus = {expression};\n"

    def apply(self, op):
        name = op["operation"]
        if name in _MOVES and "times" in op:
            self.settle()
            if self.focus == "root":
                self.lines.append(self._assign("root"))
            self.moved = True
            self.lines.append(f"for (0..{zint(op['times'])}) |_| focus = focus.{name}().?;\n")
        elif name in _MOVES:
            self.moves += f".{name}().?"
        elif name == "set_value":
            self.settle()
            self.lines.append(f"{self.focus}.setValue({_value(op['item'])});\n")
        else:
            self.settle()
            self.lines.append(f"try {self.focus}.{_SETTERS[name]}({_tree(op['item'])});\n")

    def position(self):
        return f"{self.focus}{self.moves}"

    def render(self):
        text = "".join(self.lines)
        if not self.moved:
            text = text.replace("var focus = ", "const focus = ")
        return text


def _position(operations):
    """A zipper expression for a list of moves from the root."""
    assert all(op["operation"] in _MOVES for op in operations)
    return "root" + "".join(f".{op['operation']}().?" for op in operations)


def describe(case, parent):
    return case["description"]


def _statements(case, allocator):
    inp = case["input"]
    expected = case["expected"]
    ty = _TYPES[case.get("type", "int")]
    body = _Body(ty, allocator)
    body.start(inp["initialTree"])
    operations = list(inp["operations"])

    if case["property"] == "sameResultFromOperations":
        assert expected["initialTree"] == inp["initialTree"]
        for op in operations:
            body.apply(op)
        check = f"try testing.expectEqual({_position(expected['operations'])}, {body.position()});\n"
    elif expected["type"] == "zipper":
        assert expected["value"] is None
        for op in operations:
            body.apply(op)
        # The last move is the one that fails.
        position = body.position()
        assert position.endswith(".?")
        check = f"try testing.expectEqual(null, {position[:-2]});\n"
    else:
        last = operations.pop()["operation"]
        for op in operations:
            body.apply(op)
        if last == "to_tree":
            assert expected["type"] == "tree"
            check = f"try expectEqualTrees({ty}, {_tree(expected['value'])}, {body.position()}.toTree());\n"
        else:
            assert last == "value"
            expect = "expectEqualStrings" if ty == "[]const u8" else "expectEqual"
            check = f"try testing.{expect}({_value(expected['value'])}, {body.position()}.value());\n"
    return body.render() + check


def gen_case(case):
    comment = f"// {case['comment']}\n" if case.get("comment") else ""
    if not case.get("allocationFailures"):
        return comment + _statements(case, "testing.allocator")
    return (
        comment
        + "const run = struct {\n"
        + "fn run(allocator: std.mem.Allocator) anyerror!void {\n"
        + _statements(case, "allocator")
        + "}\n"
        + "}.run;\n"
        + "try testing.checkAllAllocationFailures(testing.allocator, run, .{});\n"
    )
