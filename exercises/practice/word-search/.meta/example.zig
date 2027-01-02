/// A position in the grid: the top left corner is row 1, column 1.
pub const Point = struct {
    row: usize,
    column: usize,
};

pub const Location = struct {
    start: Point,
    end: Point,
};

const Direction = struct {
    rows: isize,
    columns: isize,
};

const directions = [_]Direction{
    .{ .rows = 0, .columns = 1 },
    .{ .rows = 1, .columns = 1 },
    .{ .rows = 1, .columns = 0 },
    .{ .rows = 1, .columns = -1 },
    .{ .rows = 0, .columns = -1 },
    .{ .rows = -1, .columns = -1 },
    .{ .rows = -1, .columns = 0 },
    .{ .rows = -1, .columns = 1 },
};

/// Returns where `word` is written in the `grid`, in any of the eight
/// directions, or null when it is not there.
pub fn search(comptime T: type, grid: []const []const T, word: []const T) ?Location {
    if (word.len == 0) return null;
    for (grid, 1..) |line, row| {
        for (1..line.len + 1) |column| {
            const start: Point = .{ .row = row, .column = column };
            for (directions) |direction| {
                const end = endOf(T, grid, word, start, direction) orelse continue;
                return .{ .start = start, .end = end };
            }
        }
    }
    return null;
}

/// Returns where `word` ends when it is written from `start` in the given
/// `direction`, or null when it is not written there.
fn endOf(comptime T: type, grid: []const []const T, word: []const T, start: Point, direction: Direction) ?Point {
    var point = start;
    for (word, 1..) |letter, length| {
        if (grid[point.row - 1][point.column - 1] != letter) return null;
        if (length == word.len) break;
        point = step(point, direction);
        // Stepping off the top or the left of the grid wraps around to a
        // huge number, which is out of bounds as well.
        if (point.row -% 1 >= grid.len) return null;
        if (point.column -% 1 >= grid[point.row - 1].len) return null;
    }
    return point;
}

fn step(point: Point, direction: Direction) Point {
    return .{
        .row = point.row +% @as(usize, @bitCast(direction.rows)),
        .column = point.column +% @as(usize, @bitCast(direction.columns)),
    };
}
