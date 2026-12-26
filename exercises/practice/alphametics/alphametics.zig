/// The digit assigned to each letter: `solution[letter - 'A']`.
/// Letters that do not occur in the puzzle are `null`.
pub const Solution = [26]?u8;

/// Returns the digits that make `puzzle` a true sum, or `null` if there are none.
pub fn solve(puzzle: []const u8) ?Solution {
    _ = puzzle;
    @compileError("please implement the solve function");
}
