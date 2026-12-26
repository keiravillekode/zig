const std = @import("std");
const mem = std.mem;

/// The digit assigned to each letter: `solution[letter - 'A']`.
/// Letters that do not occur in the puzzle are `null`.
pub const Solution = [26]?u8;

const Letter = struct {
    index: usize,
    /// The amount by which (addends - result) grows per unit of this letter's digit.
    weight: i64 = 0,
    leading: bool = false,
};

/// Returns the digits that make `puzzle` a true sum, or `null` if there are none.
/// `puzzle` consists of words of uppercase ASCII letters, separated by " + " and " == ".
pub fn solve(puzzle: []const u8) ?Solution {
    var table: [26]?Letter = @splat(null);

    var sides = mem.splitSequence(u8, puzzle, "==");
    var sign: i64 = 1;
    while (sides.next()) |side| : (sign = -1) {
        var words = mem.tokenizeAny(u8, side, " +");
        while (words.next()) |word| {
            var place = sign;
            var i = word.len;
            while (i > 0) : (place *= 10) {
                i -= 1;
                const index = word[i] - 'A';
                if (table[index] == null) table[index] = .{ .index = index };
                table[index].?.weight += place;
            }
            if (word.len > 1) table[word[0] - 'A'].?.leading = true;
        }
    }

    var buffer: [26]Letter = undefined;
    var count: usize = 0;
    for (table) |entry| {
        if (entry) |letter| {
            buffer[count] = letter;
            count += 1;
        }
    }

    var solution: Solution = @splat(null);
    return if (search(buffer[0..count], 0, 0, &solution)) solution else null;
}

/// Tries every unused digit for the first of `letters`, and recursively for the rest.
/// `sum` is the weighted total of the digits chosen so far; `used` has a bit set for each of them.
fn search(letters: []const Letter, sum: i64, used: u10, solution: *Solution) bool {
    if (letters.len == 0) return sum == 0;
    const letter = letters[0];
    var digit: u4 = if (letter.leading) 1 else 0;
    while (digit < 10) : (digit += 1) {
        const bit = @as(u10, 1) << digit;
        if (used & bit != 0) continue;
        if (search(letters[1..], sum + letter.weight * digit, used | bit, solution)) {
            solution[letter.index] = digit;
            return true;
        }
    }
    return false;
}
