from lib import zstr

HEADER = """const Result = camicia.Result;
const simulateGame = camicia.simulateGame;

fn testSimulateGame(
    allocator: std.mem.Allocator,
    player_a: []const []const u8,
    player_b: []const []const u8,
    expected: Result,
) !void {
    try testing.expectEqual(expected, try simulateGame(allocator, player_a, player_b));
}
"""

# Two rows of 13 hold a player's half of a standard deck.
CARDS_PER_ROW = 13


def _deck(cards):
    if len(cards) <= CARDS_PER_ROW:
        return "[_][]const u8{ " + ", ".join(zstr(c) for c in cards) + " }"
    # A trailing comma makes `zig fmt` keep the rows, and line up their columns.
    rows = [
        ", ".join(zstr(c) for c in cards[i : i + CARDS_PER_ROW]) + ","
        for i in range(0, len(cards), CARDS_PER_ROW)
    ]
    return "[_][]const u8{\n" + "\n".join(rows) + "\n}"


def gen_case(case):
    expected = case["expected"]
    lines = []
    for line in case.get("comment", "").splitlines():
        lines.append(f"    // {line}\n")
    lines.append(f"    const player_a = {_deck(case['input']['playerA'])};\n")
    lines.append(f"    const player_b = {_deck(case['input']['playerB'])};\n")
    lines.append(
        f"    const expected: Result = .{{ .status = .{expected['status']}, "
        f".cards = {expected['cards']}, .tricks = {expected['tricks']} }};\n"
    )
    if case["property"] == "simulateGameWithAllocationFailures":
        lines.append(
            "    try testing.checkAllAllocationFailures(\n"
            "        testing.allocator,\n"
            "        testSimulateGame,\n"
            "        .{ &player_a, &player_b, expected },\n"
            "    );\n"
        )
    else:
        lines.append(
            "    try testSimulateGame(testing.allocator, &player_a, &player_b, expected);\n"
        )
    return "".join(lines)
