const std = @import("std");
const mem = std.mem;
const testing = std.testing;

const go_counting = @import("go_counting.zig");
const Owner = go_counting.Owner;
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

test "Black corner territory on 5x5 board" {
    const board = [_][]const u8{
        "  B  ", //
        " B B ", //
        "B W B", //
        " W W ", //
        "  W  ", //
    };
    const points = [_]Point{
        .{ .x = 0, .y = 0 }, //
        .{ .x = 0, .y = 1 }, //
        .{ .x = 1, .y = 0 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 0, 1, Owner.black, &points },
    );
}

test "White center territory on 5x5 board" {
    const board = [_][]const u8{
        "  B  ", //
        " B B ", //
        "B W B", //
        " W W ", //
        "  W  ", //
    };
    const points = [_]Point{
        .{ .x = 2, .y = 3 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 2, 3, Owner.white, &points },
    );
}

test "Open corner territory on 5x5 board" {
    const board = [_][]const u8{
        "  B  ", //
        " B B ", //
        "B W B", //
        " W W ", //
        "  W  ", //
    };
    const points = [_]Point{
        .{ .x = 0, .y = 3 }, //
        .{ .x = 0, .y = 4 }, //
        .{ .x = 1, .y = 4 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 1, 4, Owner.none, &points },
    );
}

test "A stone and not a territory on 5x5 board" {
    const board = [_][]const u8{
        "  B  ", //
        " B B ", //
        "B W B", //
        " W W ", //
        "  W  ", //
    };
    const points = [_]Point{};
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 1, 1, Owner.none, &points },
    );
}

test "Invalid because X is too high for 5x5 board" {
    const board = [_][]const u8{
        "  B  ", //
        " B B ", //
        "B W B", //
        " W W ", //
        "  W  ", //
    };
    try testing.expectError(
        error.InvalidCoordinate,
        go_counting.territory(testing.allocator, &board, 5, 1),
    );
}

test "Invalid because Y is too high for 5x5 board" {
    const board = [_][]const u8{
        "  B  ", //
        " B B ", //
        "B W B", //
        " W W ", //
        "  W  ", //
    };
    try testing.expectError(
        error.InvalidCoordinate,
        go_counting.territory(testing.allocator, &board, 1, 5),
    );
}

test "One territory is the whole board" {
    const board = [_][]const u8{
        " ", //
    };
    const black = [_]Point{};
    const white = [_]Point{};
    const none = [_]Point{
        .{ .x = 0, .y = 0 }, //
    };
    try checkAllocationFailures(testTerritories, .{ &board, &black, &white, &none });
}

test "Two territory rectangular board" {
    const board = [_][]const u8{
        " BW ", //
        " BW ", //
    };
    const black = [_]Point{
        .{ .x = 0, .y = 0 }, //
        .{ .x = 0, .y = 1 }, //
    };
    const white = [_]Point{
        .{ .x = 3, .y = 0 }, //
        .{ .x = 3, .y = 1 }, //
    };
    const none = [_]Point{};
    try checkAllocationFailures(testTerritories, .{ &board, &black, &white, &none });
}

test "Two region rectangular board" {
    const board = [_][]const u8{
        " B ", //
    };
    const black = [_]Point{
        .{ .x = 0, .y = 0 }, //
        .{ .x = 2, .y = 0 }, //
    };
    const white = [_]Point{};
    const none = [_]Point{};
    try checkAllocationFailures(testTerritories, .{ &board, &black, &white, &none });
}

test "Invalid because X is the largest possible value" {
    // Catches bounds checks that overflow or wrap around, such as `x + 1 > width` or a cast to a signed type.
    const board = [_][]const u8{
        "  B  ", //
        " B B ", //
        "B W B", //
        " W W ", //
        "  W  ", //
    };
    try testing.expectError(
        error.InvalidCoordinate,
        go_counting.territory(testing.allocator, &board, std.math.maxInt(usize), 1),
    );
}

test "Invalid because Y is the largest possible value" {
    // Catches bounds checks that overflow or wrap around, such as `y + 1 > height` or a cast to a signed type.
    const board = [_][]const u8{
        "  B  ", //
        " B B ", //
        "B W B", //
        " W W ", //
        "  W  ", //
    };
    try testing.expectError(
        error.InvalidCoordinate,
        go_counting.territory(testing.allocator, &board, 1, std.math.maxInt(usize)),
    );
}

test "X can exceed the height of a wide board" {
    // Catches solutions that swap x and y, or that compare x with the number of rows.
    const board = [_][]const u8{
        " B   W ", //
        " B   W ", //
    };
    const points = [_]Point{
        .{ .x = 6, .y = 0 }, //
        .{ .x = 6, .y = 1 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 6, 1, Owner.white, &points },
    );
}

test "Invalid because Y is too high for a wide board" {
    // Y is less than the width: catches solutions that compare y with the number of columns.
    const board = [_][]const u8{
        " B   W ", //
        " B   W ", //
    };
    try testing.expectError(
        error.InvalidCoordinate,
        go_counting.territory(testing.allocator, &board, 1, 2),
    );
}

test "Y can exceed the width of a tall board" {
    // Catches solutions that swap x and y, or that compare y with the number of columns.
    const board = [_][]const u8{
        " W", //
        "W ", //
        "  ", //
        "B ", //
        " B", //
    };
    const points = [_]Point{
        .{ .x = 0, .y = 4 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 0, 4, Owner.black, &points },
    );
}

test "Invalid because X is too high for a tall board" {
    // X is less than the height: catches solutions that compare x with the number of rows.
    const board = [_][]const u8{
        " W", //
        "W ", //
        "  ", //
        "B ", //
        " B", //
    };
    try testing.expectError(
        error.InvalidCoordinate,
        go_counting.territory(testing.allocator, &board, 2, 1),
    );
}

test "Winding territory reaches a distant stone" {
    // The region runs down, right and up, and only its far end touches the white stone: catches fills that sweep the board once from the top left, or that never move up or left.
    const board = [_][]const u8{
        " B   BW", //
        " B B B ", //
        " B B B ", //
        "   B   ", //
    };
    const points = [_]Point{
        .{ .x = 0, .y = 0 }, //
        .{ .x = 0, .y = 1 }, //
        .{ .x = 0, .y = 2 }, //
        .{ .x = 0, .y = 3 }, //
        .{ .x = 1, .y = 3 }, //
        .{ .x = 2, .y = 0 }, //
        .{ .x = 2, .y = 1 }, //
        .{ .x = 2, .y = 2 }, //
        .{ .x = 2, .y = 3 }, //
        .{ .x = 3, .y = 0 }, //
        .{ .x = 4, .y = 0 }, //
        .{ .x = 4, .y = 1 }, //
        .{ .x = 4, .y = 2 }, //
        .{ .x = 4, .y = 3 }, //
        .{ .x = 5, .y = 3 }, //
        .{ .x = 6, .y = 1 }, //
        .{ .x = 6, .y = 2 }, //
        .{ .x = 6, .y = 3 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 0, 0, Owner.none, &points },
    );
}

test "Winding territory is found from its far end" {
    // The search must also spread left and up from the starting point.
    const board = [_][]const u8{
        " B   BW", //
        " B B B ", //
        " B B B ", //
        "   B   ", //
    };
    const points = [_]Point{
        .{ .x = 0, .y = 0 }, //
        .{ .x = 0, .y = 1 }, //
        .{ .x = 0, .y = 2 }, //
        .{ .x = 0, .y = 3 }, //
        .{ .x = 1, .y = 3 }, //
        .{ .x = 2, .y = 0 }, //
        .{ .x = 2, .y = 1 }, //
        .{ .x = 2, .y = 2 }, //
        .{ .x = 2, .y = 3 }, //
        .{ .x = 3, .y = 0 }, //
        .{ .x = 4, .y = 0 }, //
        .{ .x = 4, .y = 1 }, //
        .{ .x = 4, .y = 2 }, //
        .{ .x = 4, .y = 3 }, //
        .{ .x = 5, .y = 3 }, //
        .{ .x = 6, .y = 1 }, //
        .{ .x = 6, .y = 2 }, //
        .{ .x = 6, .y = 3 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 6, 3, Owner.none, &points },
    );
}

test "Territory around which the search can loop" {
    // The empty intersections form a block, so each one can be reached along several paths: catches searches that report a point once per path.
    const board = [_][]const u8{
        " WWWW ", //
        "W    W", //
        "W    W", //
        " WWWW ", //
        "  B   ", //
    };
    const points = [_]Point{
        .{ .x = 1, .y = 1 }, //
        .{ .x = 1, .y = 2 }, //
        .{ .x = 2, .y = 1 }, //
        .{ .x = 2, .y = 2 }, //
        .{ .x = 3, .y = 1 }, //
        .{ .x = 3, .y = 2 }, //
        .{ .x = 4, .y = 1 }, //
        .{ .x = 4, .y = 2 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 2, 1, Owner.white, &points },
    );
}

test "Territory is a single region" {
    // Other white territory exists elsewhere on the board: catches solutions that return every point with the same owner.
    const board = [_][]const u8{
        " WWWW ", //
        "W    W", //
        "W    W", //
        " WWWW ", //
        "  B   ", //
    };
    const points = [_]Point{
        .{ .x = 0, .y = 0 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 0, 0, Owner.white, &points },
    );
}

test "Stones that only touch diagonally do not border a territory" {
    // The corner is diagonally next to a black stone, but only white stones are adjacent to it.
    const board = [_][]const u8{
        " W ", //
        "WB ", //
        "   ", //
    };
    const points = [_]Point{
        .{ .x = 0, .y = 0 }, //
    };
    try checkAllocationFailures(
        testTerritory,
        .{ &board, 0, 0, Owner.white, &points },
    );
}

test "Winding territory with stones of both colors" {
    // The whole region is connected, so none of it belongs to black: catches fills that sweep the board once from the top left.
    const board = [_][]const u8{
        " B   BW", //
        " B B B ", //
        " B B B ", //
        "   B   ", //
    };
    const black = [_]Point{};
    const white = [_]Point{};
    const none = [_]Point{
        .{ .x = 0, .y = 0 }, //
        .{ .x = 0, .y = 1 }, //
        .{ .x = 0, .y = 2 }, //
        .{ .x = 0, .y = 3 }, //
        .{ .x = 1, .y = 3 }, //
        .{ .x = 2, .y = 0 }, //
        .{ .x = 2, .y = 1 }, //
        .{ .x = 2, .y = 2 }, //
        .{ .x = 2, .y = 3 }, //
        .{ .x = 3, .y = 0 }, //
        .{ .x = 4, .y = 0 }, //
        .{ .x = 4, .y = 1 }, //
        .{ .x = 4, .y = 2 }, //
        .{ .x = 4, .y = 3 }, //
        .{ .x = 5, .y = 3 }, //
        .{ .x = 6, .y = 1 }, //
        .{ .x = 6, .y = 2 }, //
        .{ .x = 6, .y = 3 }, //
    };
    try checkAllocationFailures(testTerritories, .{ &board, &black, &white, &none });
}

test "Several territories for each player" {
    // Each player has several separate territories: catches solutions that keep only one region per player.
    const board = [_][]const u8{
        " WWWW  B ", //
        "W    WB B", //
        "W    W B ", //
        "BWWWW   W", //
        " B     W ", //
    };
    const black = [_]Point{
        .{ .x = 0, .y = 4 }, //
        .{ .x = 7, .y = 1 }, //
        .{ .x = 8, .y = 0 }, //
    };
    const white = [_]Point{
        .{ .x = 0, .y = 0 }, //
        .{ .x = 1, .y = 1 }, //
        .{ .x = 1, .y = 2 }, //
        .{ .x = 2, .y = 1 }, //
        .{ .x = 2, .y = 2 }, //
        .{ .x = 3, .y = 1 }, //
        .{ .x = 3, .y = 2 }, //
        .{ .x = 4, .y = 1 }, //
        .{ .x = 4, .y = 2 }, //
        .{ .x = 8, .y = 4 }, //
    };
    const none = [_]Point{
        .{ .x = 2, .y = 4 }, //
        .{ .x = 3, .y = 4 }, //
        .{ .x = 4, .y = 4 }, //
        .{ .x = 5, .y = 0 }, //
        .{ .x = 5, .y = 3 }, //
        .{ .x = 5, .y = 4 }, //
        .{ .x = 6, .y = 0 }, //
        .{ .x = 6, .y = 2 }, //
        .{ .x = 6, .y = 3 }, //
        .{ .x = 6, .y = 4 }, //
        .{ .x = 7, .y = 3 }, //
        .{ .x = 8, .y = 2 }, //
    };
    try checkAllocationFailures(testTerritories, .{ &board, &black, &white, &none });
}
