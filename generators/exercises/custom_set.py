import textwrap

from lib import zbool, zint, zstr

USE_MEM = True

HEADER = """const Set = custom_set.Set;

const Color = enum { red, green, blue };

const Point = struct { x: i8, y: i8 };
"""

PROPERTIES = [
    "empty",
    "contains",
    "subset",
    "disjoint",
    "equal",
    "add",
    "intersection",
    "difference",
    "union",
]

# property -> method, for the properties that take two sets
PREDICATES = {"subset": "subsetOf", "disjoint": "disjointFrom", "equal": "eql"}
OPERATIONS = {
    "intersection": "intersectWith",
    "difference": "differenceWith",
    "union": "unionWith",
}


def describe(case, parent):
    # The (long) group descriptions add nothing to the descriptions of their cases.
    return case["description"]


def order_key(case):
    # Keep each operation's supplementary cases next to its canonical ones.
    return PROPERTIES.index(case["property"])


def element(value, ty):
    if ty == "Color":
        return f".{value}"
    if ty == "Point":
        x, y = value
        return f".{{ .x = {x}, .y = {y} }}"
    return zint(value) if abs(value) >= 10000 else str(value)


def elements(values, ty):
    """An expression coercible to `[]const ty`."""
    if isinstance(values, str):
        return zstr(values)
    if not values:
        return "&.{}"
    return "&.{ " + ", ".join(element(v, ty) for v in values) + " }"


def declare(name, values, ty, allocator):
    return (
        f"    var {name} = try Set({ty}).init({allocator}, {elements(values, ty)});\n"
        f"    defer {name}.deinit();\n"
    )


def comment_lines(case):
    if not case.get("comment"):
        return ""
    return "".join(f"    // {line}\n" for line in textwrap.wrap(case["comment"], 90))


def expect(expected, actual):
    return f"    try testing.expect({'' if expected else '!'}{actual});\n"


def gen_add_range(case, ty):
    """Adds every integer of a range, twice over, to an empty set."""
    first, last = case["input"]["range"]
    return (
        f"    var set = try Set({ty}).init(testing.allocator, &.{{}});\n"
        "    defer set.deinit();\n"
        "    for (0..2) |_| {\n"
        f"        for ({first}..{last + 1}) |n| try set.add(@intCast(n));\n"
        "    }\n"
        f"    for ({first}..{last + 1}) |n| try testing.expect(set.contains(@intCast(n)));\n"
        f"    try testing.expect(!set.contains({first - 1}));\n"
        f"    try testing.expect(!set.contains({last + 1}));\n"
    )


def gen_body(case, ty, allocator):
    prop = case["property"]
    inp = case["input"]
    expected = case["expected"]

    if prop == "empty":
        return declare("set", inp["set"], ty, allocator) + expect(expected, "set.isEmpty()")

    if prop == "contains":
        call = f"set.contains({element(inp['element'], ty)})"
        return declare("set", inp["set"], ty, allocator) + expect(expected, call)

    if prop == "add":
        return (
            declare("set", inp["set"], ty, allocator)
            + f"    try set.add({element(inp['element'], ty)});\n"
            + declare("expected", expected, ty, allocator)
            + "    try testing.expect(set.eql(expected));\n"
        )

    out = declare("set1", inp["set1"], ty, allocator) + declare("set2", inp["set2"], ty, allocator)

    if prop in PREDICATES:
        return out + expect(expected, f"set1.{PREDICATES[prop]}(set2)")

    return (
        out
        + f"    var actual = try set1.{OPERATIONS[prop]}(set2);\n"
        + "    defer actual.deinit();\n"
        + declare("expected", expected, ty, allocator)
        + "    try testing.expect(actual.eql(expected));\n"
    )


def gen_case(case):
    ty = case["input"].get("type", "i32")
    out = comment_lines(case)

    if "range" in case["input"]:
        return out + gen_add_range(case, ty)

    if case.get("check") == "allocation failures":
        return (
            out
            + "    try testing.checkAllAllocationFailures(testing.allocator, struct {\n"
            + "        fn run(allocator: mem.Allocator) !void {\n"
            + gen_body(case, ty, "allocator")
            + "        }\n"
            + "    }.run, .{});\n"
        )

    return out + gen_body(case, ty, "testing.allocator")
