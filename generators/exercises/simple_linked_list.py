import textwrap

from lib import is_error, zint, zstr

USE_MEM = True

HEADER = """const LinkedList = simple_linked_list.LinkedList;

const Song = struct { id: u32, seconds: u16 };
"""

GROUPS = ["count", "pop", "push", "peek", "toList", "reverse", "element types", "memory"]


def describe(case, parent):
    if parent is None:
        # "toList FIFO": the LIFO group is excluded, so there is nothing to tell it from.
        return case["description"].removesuffix(" FIFO")
    return f"{parent}-{case['description']}"


def order_key(case):
    # Keep each group's supplementary cases next to its canonical ones.
    return GROUPS.index(case["description"].split("-")[0])


def item(value, ty):
    if ty == "[]const u8":
        return zstr(value)
    if ty == "Song":
        return f".{{ .id = {value['id']}, .seconds = {value['seconds']} }}"
    return zint(value) if abs(value) >= 10000 else str(value)


def items(values, ty):
    """An expression coercible to `[]const ty`."""
    if not values:
        return "&.{}"
    return "&.{ " + ", ".join(item(v, ty) for v in values) + " }"


def comment_lines(case):
    if not case.get("comment"):
        return ""
    return "".join(f"    // {line}\n" for line in textwrap.wrap(case["comment"], 90))


def expect_item(expected, ty, call):
    if is_error(expected):
        return f"    try testing.expectEqual(null, {call});\n"
    if ty == "[]const u8":
        return f"    try testing.expectEqualStrings({item(expected, ty)}, {call}.?);\n"
    if ty == "Song":
        return f"    try testing.expectEqual(Song{item(expected, ty)[1:]}, {call});\n"
    return f"    try testing.expectEqual({item(expected, ty)}, {call});\n"


def expect_slice(expected, ty, name):
    if ty == "[]const u8":
        expectation = f"try testing.expectEqualDeep(@as([]const {ty}, {items(expected, ty)}), {name});"
    else:
        expectation = f"try testing.expectEqualSlices({ty}, {items(expected, ty)}, {name});"
    return (
        f"    const {name} = try list.toSlice(testing.allocator);\n"
        f"    defer testing.allocator.free({name});\n"
        f"    {expectation}\n"
    )


def gen_operations(operations, ty):
    out = ""
    slices = sum(op["operation"] == "toList" for op in operations)
    slice_index = 0
    for op in operations:
        kind = op["operation"]
        if kind == "count":
            out += f"    try testing.expectEqual({zint(op['expected'])}, list.len());\n"
        elif kind == "push" and "expected" in op:
            out += (
                "    failing.fail_index = failing.alloc_index; // the next allocation fails\n"
                f"    try testing.expectError(error.OutOfMemory, list.push({item(op['value'], ty)}));\n"
            )
        elif kind == "push":
            out += f"    try list.push({item(op['value'], ty)});\n"
        elif kind == "pushRange":
            first, last = op["range"]
            out += f"    for ({zint(first)}..{zint(last + 1)}) |n| try list.push(n);\n"
        elif kind in ("pop", "peek"):
            out += expect_item(op["expected"], ty, f"list.{kind}()")
        elif kind == "reverse":
            out += "    list.reverse();\n"
        elif kind == "toList":
            slice_index += 1
            name = "actual" if slices == 1 else f"actual{slice_index}"
            out += expect_slice(op["expected"], ty, name)
        else:
            raise ValueError(f"unknown operation {kind}")
    return out


def gen_body(case, ty, allocator):
    inp = case["input"]
    if "initialValues" in inp:
        values = items(inp["initialValues"], ty)
        out = f"    var list = try LinkedList({ty}).fromSlice({allocator}, {values});\n"
    else:
        out = f"    var list = LinkedList({ty}).init({allocator});\n"
    return out + "    defer list.deinit();\n" + gen_operations(inp["operations"], ty)


def gen_case(case):
    inp = case["input"]
    ty = inp.get("type", "i32")
    out = comment_lines(case)

    if case.get("check") == "allocation failures":
        return (
            out
            + "    try testing.checkAllAllocationFailures(testing.allocator, struct {\n"
            + "        fn run(allocator: mem.Allocator) !void {\n"
            + gen_body(case, ty, "allocator")
            + "        }\n"
            + "    }.run, .{});\n"
        )

    if any(op["operation"] == "push" and "expected" in op for op in inp["operations"]):
        return (
            out
            + "    var failing = testing.FailingAllocator.init(testing.allocator, .{});\n"
            + gen_body(case, ty, "failing.allocator()")
        )

    return out + gen_body(case, ty, "testing.allocator")
