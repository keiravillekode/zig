const std = @import("std");
const mem = std.mem;

pub const Owner = enum { none, black, white };

pub const Point = struct {
    x: usize,
    y: usize,
};

pub const Territory = struct {
    owner: Owner,
    points: []Point,
};

pub const Territories = struct {
    black: []Point,
    white: []Point,
    none: []Point,
};

pub const BoardError = error{InvalidCoordinate};

/// Tracks which intersections of a board have been reached so far.
const Visited = struct {
    flags: []bool,
    width: usize,

    fn init(allocator: mem.Allocator, board: []const []const u8) mem.Allocator.Error!Visited {
        const width = if (board.len == 0) 0 else board[0].len;
        const flags = try allocator.alloc(bool, board.len * width);
        @memset(flags, false);
        return .{ .flags = flags, .width = width };
    }

    fn deinit(self: Visited, allocator: mem.Allocator) void {
        allocator.free(self.flags);
    }

    /// Marks `point` as visited, returning whether this is the first visit.
    fn visit(self: Visited, point: Point) bool {
        const flag = &self.flags[point.y * self.width + point.x];
        defer flag.* = true;
        return !flag.*;
    }
};

/// Appends to `region` every empty intersection connected to the empty intersection `start`,
/// and returns the owner of that region.
fn flood(
    allocator: mem.Allocator,
    board: []const []const u8,
    visited: Visited,
    start: Point,
    region: *std.ArrayList(Point),
) mem.Allocator.Error!Owner {
    var black = false;
    var white = false;

    // `region` doubles as the queue of a breadth-first search: `next` is the queue's head.
    var next = region.items.len;
    if (visited.visit(start)) try region.append(allocator, start);
    while (next < region.items.len) : (next += 1) {
        const point = region.items[next];
        const neighbors = [_]?Point{
            if (point.x > 0) .{ .x = point.x - 1, .y = point.y } else null,
            if (point.y > 0) .{ .x = point.x, .y = point.y - 1 } else null,
            if (point.x + 1 < visited.width) .{ .x = point.x + 1, .y = point.y } else null,
            if (point.y + 1 < board.len) .{ .x = point.x, .y = point.y + 1 } else null,
        };
        for (neighbors) |maybe_neighbor| {
            const neighbor = maybe_neighbor orelse continue;
            switch (board[neighbor.y][neighbor.x]) {
                'B' => black = true,
                'W' => white = true,
                else => if (visited.visit(neighbor)) try region.append(allocator, neighbor),
            }
        }
    }

    if (black == white) return .none;
    return if (black) .black else .white;
}

/// Returns the territory that contains the intersection at column `x` and row `y`.
/// Caller owns the returned points.
pub fn territory(
    allocator: mem.Allocator,
    board: []const []const u8,
    x: usize,
    y: usize,
) (mem.Allocator.Error || BoardError)!Territory {
    if (y >= board.len or x >= board[y].len) return BoardError.InvalidCoordinate;
    if (board[y][x] != ' ') return .{ .owner = .none, .points = &.{} };

    const visited = try Visited.init(allocator, board);
    defer visited.deinit(allocator);
    var region: std.ArrayList(Point) = .empty;
    defer region.deinit(allocator);

    const owner = try flood(allocator, board, visited, .{ .x = x, .y = y }, &region);
    return .{ .owner = owner, .points = try region.toOwnedSlice(allocator) };
}

/// Returns the territories of both players, and the empty intersections that belong to neither.
/// Caller owns the returned points.
pub fn territories(
    allocator: mem.Allocator,
    board: []const []const u8,
) mem.Allocator.Error!Territories {
    const visited = try Visited.init(allocator, board);
    defer visited.deinit(allocator);
    var regions: std.EnumArray(Owner, std.ArrayList(Point)) = .initFill(.empty);
    defer for (&regions.values) |*region| region.deinit(allocator);
    var region: std.ArrayList(Point) = .empty;
    defer region.deinit(allocator);

    for (board, 0..) |row, y| {
        for (row, 0..) |cell, x| {
            if (cell != ' ') continue;
            region.clearRetainingCapacity();
            const owner = try flood(allocator, board, visited, .{ .x = x, .y = y }, &region);
            try regions.getPtr(owner).appendSlice(allocator, region.items);
        }
    }

    const black = try regions.getPtr(.black).toOwnedSlice(allocator);
    errdefer allocator.free(black);
    const white = try regions.getPtr(.white).toOwnedSlice(allocator);
    errdefer allocator.free(white);
    const none = try regions.getPtr(.none).toOwnedSlice(allocator);
    return .{ .black = black, .white = white, .none = none };
}
