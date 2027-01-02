from lib import zstr

HEADER = (
    "const ColorBand = resistor_color_tolerance.ColorBand;\n"
    "\n"
    "fn labelTest(allocator: std.mem.Allocator, colors: []const ColorBand, expected: []const u8) anyerror!void {\n"
    "    const actual = try resistor_color_tolerance.label(allocator, colors);\n"
    "    defer allocator.free(actual);\n"
    "    try testing.expectEqualStrings(expected, actual);\n"
    "}\n"
)


def _number(v):
    # Canonical values are JSON numbers: 33, 2.54, ...
    return str(int(v)) if float(v).is_integer() else repr(v)


def _label(expected):
    # Supplements give the whole label; canonical cases give its parts.
    if isinstance(expected, str):
        return expected
    label = f"{_number(expected['value'])} {expected['unit']}"
    if "tolerance" in expected:
        label += " " + expected["tolerance"]
    return label


def gen_case(case):
    colors = ", ".join("." + c for c in case["input"]["colors"])
    out = ""
    if case.get("comment"):
        out += f"    // {case['comment']}\n"
    return out + (
        f"    const colors = [_]ColorBand{{ {colors} }};\n"
        f"    const expected: []const u8 = {zstr(_label(case['expected']))};\n"
        # Running under every possible allocation failure also checks for leaks on error paths.
        f"    try testing.checkAllAllocationFailures(\n"
        f"        testing.allocator,\n"
        f"        labelTest,\n"
        f"        .{{ &colors, expected }},\n"
        f"    );\n"
    )
