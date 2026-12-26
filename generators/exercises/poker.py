from lib import zstr, zcomment_list

IMPORT_SELF = False

# The hands are passed through `testBestHands`'s runtime parameters, so a solution that
# declares `bestHands`'s parameters `comptime` is rejected at compile time.
HEADER = """const bestHands = @import("poker.zig").bestHands;

fn testBestHands(
    allocator: std.mem.Allocator,
    hands: []const []const u8,
    expected: []const []const u8,
) !void {
    const actual = try bestHands(allocator, hands);
    defer allocator.free(actual);
    try testing.expectEqual(expected.len, actual.len);
    for (expected, actual) |e, a| {
        try testing.expectEqualStrings(e, a);
    }
}
"""


def _hands(values):
    return "[_][]const u8" + zcomment_list([zstr(v) for v in values])


def gen_case(case):
    comment = ""
    if case.get("comment"):
        comment = f"    // {case['comment']}\n"
    return (
        f"{comment}"
        f"    const hands = {_hands(case['input']['hands'])};\n"
        f"    const expected = {_hands(case['expected'])};\n"
        "    try testing.checkAllAllocationFailures(\n"
        "        testing.allocator,\n"
        "        testBestHands,\n"
        "        .{ &hands, &expected },\n"
        "    );\n"
    )
