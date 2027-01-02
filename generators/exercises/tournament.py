from lib import zmultiline, zstr

IMPORT_SELF = False

HEADER = """const tally = @import("tournament.zig").tally;

fn testTally(allocator: std.mem.Allocator, input: []const u8, expected: []const u8) !void {
    const actual = try tally(allocator, input);
    defer allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}
"""


def _text(lines):
    """The lines joined by newlines, as a multiline string literal where there
    is more than one line."""
    text = "\n".join(lines)
    if "\n" not in text:
        return zstr(text)
    return "\n" + zmultiline(text) + "\n"


def gen_case(case):
    body = ""
    for line in case.get("comment", "").splitlines():
        body += f"    // {line}\n"
    # In a supplement, a final empty row stands for a newline after the last line.
    body += f"    const input = {_text(case['input']['rows'])};\n"
    # Every line of the table, including the last one, is terminated by a newline.
    body += f"    const expected = {_text(case['expected'] + [''])};\n"
    if case["property"] == "tallyAllocationFailures":
        body += "    try testing.checkAllAllocationFailures(testing.allocator, testTally, .{ input, expected });\n"
    else:
        body += "    try testTally(testing.allocator, input, expected);\n"
    return body
