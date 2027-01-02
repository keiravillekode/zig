from lib import zstr, zcomment_list, is_error

USE_MEM = True

# Every case is run with each of its allocations failing in turn, to detect leaks on the error
# paths (for example when the second of three result slices cannot be allocated).
# `testing.checkAllAllocationFailures` is not used because it requires every run to allocate
# the same number of times, and `testing.allocator` does not guarantee that: shrinking a buffer
# (as `ArrayList.toOwnedSlice` does) sometimes succeeds in place and sometimes needs a new
# allocation.
HEADER = """const Owner = go_counting.Owner;
const Point = go_counting.Point;

fn lessThan(_: void, a: Point, b: Point) bool {
    return if (a.x != b.x) a.x < b.x else a.y < b.y;
}

/// Points may be returned in any order, so sort them before comparing.
fn expectEqualPoints(expected: []const Point, actual: []Point) !void {
    mem.sort(Point, actual, {}, lessThan);
    try testing.expectEqualSlices(Point, expected, actual);
}

/// Calls `run` with an allocator that fails the first allocation, then with one that fails
/// the second allocation, and so on, until `run` succeeds without a failed allocation.
/// A `run` that fails must free all the memory that it allocated.
fn checkAllocationFailures(comptime run: anytype, args: anytype) !void {
    var fail_index: usize = 0;
    while (true) : (fail_index += 1) {
        var failing = testing.FailingAllocator.init(testing.allocator, .{ .fail_index = fail_index });
        if (@call(.auto, run, .{failing.allocator()} ++ args)) |_| {
            if (!failing.has_induced_failure) return;
        } else |err| {
            if (err != error.OutOfMemory) return err;
            if (failing.allocated_bytes != failing.freed_bytes) return error.MemoryLeakDetected;
        }
    }
}

fn testTerritory(
    allocator: mem.Allocator,
    board: []const []const u8,
    x: usize,
    y: usize,
    expected_owner: Owner,
    expected_points: []const Point,
) anyerror!void {
    const actual = try go_counting.territory(allocator, board, x, y);
    defer allocator.free(actual.points);
    try testing.expectEqual(expected_owner, actual.owner);
    try expectEqualPoints(expected_points, actual.points);
}

fn testTerritories(
    allocator: mem.Allocator,
    board: []const []const u8,
    expected_black: []const Point,
    expected_white: []const Point,
    expected_none: []const Point,
) anyerror!void {
    const actual = try go_counting.territories(allocator, board);
    defer allocator.free(actual.black);
    defer allocator.free(actual.white);
    defer allocator.free(actual.none);
    try expectEqualPoints(expected_black, actual.black);
    try expectEqualPoints(expected_white, actual.white);
    try expectEqualPoints(expected_none, actual.none);
}
"""


def _coordinate(value):
    # JSON cannot portably hold 2^64 - 1, so supplements spell it "max".
    return "std.math.maxInt(usize)" if value == "max" else str(value)


def _points(name, points):
    elems = [f".{{ .x = {x}, .y = {y} }}" for x, y in sorted(map(tuple, points))]
    return f"    const {name} = [_]Point{zcomment_list(elems)};\n"


def gen_case(case):
    inp = case["input"]
    expected = case["expected"]
    body = ""
    if case.get("comment"):
        body += f"    // {case['comment']}\n"
    board = zcomment_list([zstr(row) for row in inp["board"]])
    body += f"    const board = [_][]const u8{board};\n"

    if case["property"] == "territories":
        body += _points("black", expected["territoryBlack"])
        body += _points("white", expected["territoryWhite"])
        body += _points("none", expected["territoryNone"])
        return body + (
            "    try checkAllocationFailures(testTerritories, .{ &board, &black, &white, &none });\n"
        )

    x = _coordinate(inp["x"])
    y = _coordinate(inp["y"])
    if is_error(expected):
        return body + (
            "    try testing.expectError(\n"
            "        error.InvalidCoordinate,\n"
            f"        go_counting.territory(testing.allocator, &board, {x}, {y}),\n"
            "    );\n"
        )

    body += _points("points", expected["territory"])
    return body + (
        "    try checkAllocationFailures(\n"
        "        testTerritory,\n"
        f"        .{{ &board, {x}, {y}, Owner.{expected['owner'].lower()}, &points }},\n"
        "    );\n"
    )
