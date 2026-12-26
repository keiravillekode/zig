import textwrap

from lib import zstr, zint, zfloat

HEADER = """
fn isOdd(x: i32) bool {
    return @mod(x, 2) == 1;
}

fn increment(x: i32) i32 {
    return x + 1;
}

fn multiply(acc: i32, el: i32) i32 {
    return el * acc;
}

fn add(acc: i32, el: i32) i32 {
    return el + acc;
}

fn divide(acc: f64, el: f64) f64 {
    return el / acc;
}

fn isNegative(x: f64) bool {
    return x < 0;
}

fn byteCount(s: []const u8) usize {
    return s.len;
}

fn appendDigit(acc: u64, digit: u8) u64 {
    return acc * 10 + digit;
}

fn addByte(acc: u64, el: u8) u64 {
    return acc + el;
}
"""

# canonical / supplement function description -> (helper, element type, result type)
FUNCTIONS = {
    "(x) -> x modulo 2 == 1": ("isOdd", "i32", "bool"),
    "(x) -> x + 1": ("increment", "i32", "i32"),
    "(acc, el) -> el * acc": ("multiply", "i32", "i32"),
    "(acc, el) -> el + acc": ("add", "i32", "i32"),
    "(acc, el) -> el / acc": ("divide", "f64", "f64"),
    "(x) -> x < 0": ("isNegative", "f64", "bool"),
    "(s) -> number of bytes in s": ("byteCount", "[]const u8", "usize"),
    "(acc, digit) -> acc * 10 + digit": ("appendDigit", "u8", "u64"),
    "(acc, el) -> acc + el": ("addByte", "u8", "u64"),
}


PROPERTIES = ["append", "concat", "filter", "length", "map", "foldl", "foldr", "reverse"]


def describe(case, parent):
    # Descriptions such as "empty list" repeat across the (long-named) groups.
    if "property" in case:
        return f"{case['property']}-{case['description']}"
    return case["description"]


def order_key(case):
    # Keep each operation's supplementary cases next to its canonical ones.
    return PROPERTIES.index(case["property"])


def zint5(n):
    # Only digit-group values that are five digits or more.
    return zint(n) if abs(int(n)) >= 10000 else str(n)


def scalar(value, ty):
    if ty == "f64":
        return zfloat(value)
    if ty == "[]const u8":
        return zstr(value)
    if ty.startswith("[]const "):
        return slice_literal(value, ty[len("[]const ") :])
    return zint5(value)


def slice_literal(values, ty):
    """An expression coercible to `[]const ty`."""
    if isinstance(values, dict):
        # {"repeat": x, "count": n}: too long to spell out
        return f"&@as([{zint(values['count'])}]{ty}, @splat({scalar(values['repeat'], ty)}))"
    if isinstance(values, str):
        return zstr(values)
    if not values:
        return "&.{}"
    return "&.{ " + ", ".join(scalar(v, ty) for v in values) + " }"


def decl(name, values, ty):
    return f"    const {name}: []const {ty} = {slice_literal(values, ty)};\n"


def expect_list(ty, expected="expected"):
    if ty == "u8":
        return f"    try testing.expectEqualStrings({expected}, actual);\n"
    if ty.startswith("[]"):
        return f"    try testing.expectEqualDeep({expected}, actual);\n"
    return f"    try testing.expectEqualSlices({ty}, {expected}, actual);\n"


def element_type(inp, values):
    if "type" in inp:
        return inp["type"]
    if values and isinstance(values[0], list):
        if values[0] and isinstance(values[0][0], list):
            return "[]const []const i32"
        return "[]const i32"
    return "i32"


def comment_lines(case):
    if not case.get("comment"):
        return ""
    return "".join(f"    // {line}\n" for line in textwrap.wrap(case["comment"], 90))


def gen_allocating(case, types, input_ty, result_ty, args):
    """Test body for a property that returns an allocated list.

    `types` are the leading comptime type arguments; `args` are the arguments after the
    allocator, as a format string in which `{0}` stands for the input list.
    """
    prop = case["property"]
    out = decl("expected", case["expected"], result_ty)
    if case.get("check") == "allocation failures":
        return (
            out
            + "    try testing.checkAllAllocationFailures(testing.allocator, struct {\n"
            + f"        fn run(allocator: std.mem.Allocator, input: []const {input_ty}, wanted: []const {result_ty}) !void {{\n"
            + f"            const actual = try list_ops.{prop}({types}, allocator, {args.format('input')});\n"
            + "            defer allocator.free(actual);\n"
            + expect_list(result_ty, "wanted")
            + "        }\n"
            + f"    }}.run, .{{ {next(iter(case['input']))}, expected }});\n"
        )
    return (
        out
        + f"    const actual = try list_ops.{prop}({types}, testing.allocator, {args});\n"
        + "    defer testing.allocator.free(actual);\n"
        + expect_list(result_ty)
    )


def gen_case(case):
    prop = case["property"]
    inp = case["input"]
    out = comment_lines(case)

    if prop == "append":
        ty = element_type(inp, inp["list1"] or inp["list2"])
        out += decl("list1", inp["list1"], ty) + decl("list2", inp["list2"], ty)
        return out + gen_allocating(case, ty, ty, ty, "list1, list2")

    if prop == "concat":
        # the element type of the result is one level shallower than that of `lists`
        ty = inp.get("type") or element_type(inp, inp["lists"])[len("[]const ") :] or "i32"
        out += decl("lists", inp["lists"], f"[]const {ty}")
        args = "{0}" if "check" in case else "lists"
        return out + gen_allocating(case, ty, f"[]const {ty}", ty, args)

    if prop == "reverse":
        ty = element_type(inp, inp["list"])
        out += decl("list", inp["list"], ty)
        return out + gen_allocating(case, ty, ty, ty, "list")

    if prop == "length":
        ty = element_type(inp, inp["list"])
        return (
            out
            + decl("list", inp["list"], ty)
            + f"    try testing.expectEqual({zint5(case['expected'])}, list_ops.length({ty}, list));\n"
        )

    function, ty, result_ty = FUNCTIONS[inp["function"]]
    out += decl("list", inp["list"], ty)

    if prop == "filter":
        args = "{0}, " + function if "check" in case else f"list, {function}"
        return out + gen_allocating(case, ty, ty, ty, args)

    if prop == "map":
        return out + gen_allocating(case, f"{ty}, {result_ty}", ty, result_ty, f"list, {function}")

    if prop in ("foldl", "foldr"):
        out += f"    const actual = list_ops.{prop}({ty}, {result_ty}, list, {scalar(inp['initial'], result_ty)}, {function});\n"
        if result_ty == "f64":
            out += f"    try testing.expectApproxEqRel({zfloat(case['expected'])}, actual, 1e-12);\n"
        else:
            out += f"    try testing.expectEqual({zint5(case['expected'])}, actual);\n"
        return out

    raise ValueError(f"unknown property {prop}")
