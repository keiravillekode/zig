from lib import zcomment_list

HEADER = """const Beam = prism.Beam;
const Prism = prism.Prism;

fn expectSequence(allocator: std.mem.Allocator, expected: []const u32, start: Beam, prisms: []const Prism) !void {
    const actual = try prism.findSequence(allocator, start, prisms);
    defer allocator.free(actual);
    try testing.expectEqualSlices(u32, expected, actual);
}
"""


def _number(v):
    # Whole numbers read better without a trailing `.0`; Zig coerces them to `f64`.
    return str(int(v)) if float(v).is_integer() else repr(v)


def _fields(obj, names):
    return ", ".join(f".{name} = {_number(obj[name])}" for name in names)


def gen_case(case):
    start = case["input"]["start"]
    prisms = case["input"]["prisms"]
    expected = case["expected"]["sequence"]

    prism_elems = [f".{{ {_fields(p, ('id', 'x', 'y', 'angle'))} }}" for p in prisms]
    expected_lit = f"[_]u32{{ {', '.join(map(str, expected))} }}" if expected else "[_]u32{}"

    out = ""
    if case.get("comment"):
        out += f"    // {case['comment']}\n"
    return out + (
        f"    const start: Beam = .{{ {_fields(start, ('x', 'y', 'angle'))} }};\n"
        f"    const prisms = [_]Prism{zcomment_list(prism_elems)};\n"
        f"    const expected = {expected_lit};\n"
        # Running under every possible allocation failure also checks for leaks on error paths.
        "    try testing.checkAllAllocationFailures(\n"
        "        testing.allocator,\n"
        "        expectSequence,\n"
        "        .{ &expected, start, &prisms },\n"
        "    );\n"
    )
