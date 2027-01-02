/// A position in the grid: the top left corner is row 1, column 1.
pub const Point = struct {
    row: usize,
    column: usize,
};

pub const Location = struct {
    start: Point,
    end: Point,
};

/// Returns where `word` is written in the `grid`, in any of the eight
/// directions, or null when it is not there.
pub fn search(comptime T: type, grid: []const []const T, word: []const T) ?Location {
    _ = grid;
    _ = word;
    @compileError("please implement the search function");
}
