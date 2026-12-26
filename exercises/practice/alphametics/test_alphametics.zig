const std = @import("std");
const testing = std.testing;

const alphametics = @import("alphametics.zig");
const Solution = alphametics.Solution;
const solve = alphametics.solve;

test "puzzle with three letters" {
    var expected: Solution = @splat(null);
    expected['B' - 'A'] = 9;
    expected['I' - 'A'] = 1;
    expected['L' - 'A'] = 0;
    try testing.expectEqual(@as(?Solution, expected), solve("I + BB == ILL"));
}

test "solution must have unique value for each letter" {
    try testing.expectEqual(@as(?Solution, null), solve("A == B"));
}

test "leading zero solution is invalid" {
    try testing.expectEqual(@as(?Solution, null), solve("ACA + DD == BD"));
}

test "puzzle with two digits final carry" {
    var expected: Solution = @splat(null);
    expected['A' - 'A'] = 9;
    expected['B' - 'A'] = 1;
    expected['C' - 'A'] = 0;
    try testing.expectEqual(@as(?Solution, expected), solve("A + A + A + A + A + A + A + A + A + A + A + B == BCC"));
}

test "puzzle with four letters" {
    var expected: Solution = @splat(null);
    expected['A' - 'A'] = 9;
    expected['M' - 'A'] = 1;
    expected['O' - 'A'] = 0;
    expected['S' - 'A'] = 2;
    try testing.expectEqual(@as(?Solution, expected), solve("AS + A == MOM"));
}

test "puzzle with six letters" {
    var expected: Solution = @splat(null);
    expected['A' - 'A'] = 0;
    expected['E' - 'A'] = 2;
    expected['L' - 'A'] = 1;
    expected['N' - 'A'] = 7;
    expected['O' - 'A'] = 4;
    expected['T' - 'A'] = 9;
    try testing.expectEqual(@as(?Solution, expected), solve("NO + NO + TOO == LATE"));
}

test "puzzle with seven letters" {
    var expected: Solution = @splat(null);
    expected['E' - 'A'] = 4;
    expected['G' - 'A'] = 2;
    expected['H' - 'A'] = 5;
    expected['I' - 'A'] = 0;
    expected['L' - 'A'] = 1;
    expected['S' - 'A'] = 9;
    expected['T' - 'A'] = 7;
    try testing.expectEqual(@as(?Solution, expected), solve("HE + SEES + THE == LIGHT"));
}

test "puzzle with eight letters" {
    var expected: Solution = @splat(null);
    expected['D' - 'A'] = 7;
    expected['E' - 'A'] = 5;
    expected['M' - 'A'] = 1;
    expected['N' - 'A'] = 6;
    expected['O' - 'A'] = 0;
    expected['R' - 'A'] = 8;
    expected['S' - 'A'] = 9;
    expected['Y' - 'A'] = 2;
    try testing.expectEqual(@as(?Solution, expected), solve("SEND + MORE == MONEY"));
}

test "puzzle with ten letters" {
    var expected: Solution = @splat(null);
    expected['A' - 'A'] = 5;
    expected['D' - 'A'] = 3;
    expected['E' - 'A'] = 4;
    expected['F' - 'A'] = 7;
    expected['G' - 'A'] = 8;
    expected['N' - 'A'] = 0;
    expected['O' - 'A'] = 2;
    expected['R' - 'A'] = 1;
    expected['S' - 'A'] = 6;
    expected['T' - 'A'] = 9;
    try testing.expectEqual(@as(?Solution, expected), solve("AND + A + STRONG + OFFENSE + AS + A + GOOD == DEFENSE"));
}

test "puzzle with ten letters and 199 addends" {
    var expected: Solution = @splat(null);
    expected['A' - 'A'] = 1;
    expected['E' - 'A'] = 0;
    expected['F' - 'A'] = 5;
    expected['H' - 'A'] = 8;
    expected['I' - 'A'] = 7;
    expected['L' - 'A'] = 2;
    expected['O' - 'A'] = 6;
    expected['R' - 'A'] = 3;
    expected['S' - 'A'] = 4;
    expected['T' - 'A'] = 9;
    try testing.expectEqual(@as(?Solution, expected), solve("THIS + A + FIRE + THEREFORE + FOR + ALL + HISTORIES + I + TELL + A + TALE + THAT + FALSIFIES + ITS + TITLE + TIS + A + LIE + THE + TALE + OF + THE + LAST + FIRE + HORSES + LATE + AFTER + THE + FIRST + FATHERS + FORESEE + THE + HORRORS + THE + LAST + FREE + TROLL + TERRIFIES + THE + HORSES + OF + FIRE + THE + TROLL + RESTS + AT + THE + HOLE + OF + LOSSES + IT + IS + THERE + THAT + SHE + STORES + ROLES + OF + LEATHERS + AFTER + SHE + SATISFIES + HER + HATE + OFF + THOSE + FEARS + A + TASTE + RISES + AS + SHE + HEARS + THE + LEAST + FAR + HORSE + THOSE + FAST + HORSES + THAT + FIRST + HEAR + THE + TROLL + FLEE + OFF + TO + THE + FOREST + THE + HORSES + THAT + ALERTS + RAISE + THE + STARES + OF + THE + OTHERS + AS + THE + TROLL + ASSAILS + AT + THE + TOTAL + SHIFT + HER + TEETH + TEAR + HOOF + OFF + TORSO + AS + THE + LAST + HORSE + FORFEITS + ITS + LIFE + THE + FIRST + FATHERS + HEAR + OF + THE + HORRORS + THEIR + FEARS + THAT + THE + FIRES + FOR + THEIR + FEASTS + ARREST + AS + THE + FIRST + FATHERS + RESETTLE + THE + LAST + OF + THE + FIRE + HORSES + THE + LAST + TROLL + HARASSES + THE + FOREST + HEART + FREE + AT + LAST + OF + THE + LAST + TROLL + ALL + OFFER + THEIR + FIRE + HEAT + TO + THE + ASSISTERS + FAR + OFF + THE + TROLL + FASTS + ITS + LIFE + SHORTER + AS + STARS + RISE + THE + HORSES + REST + SAFE + AFTER + ALL + SHARE + HOT + FISH + AS + THEIR + AFFILIATES + TAILOR + A + ROOFS + FOR + THEIR + SAFE == FORTRESSES"));
}

test "leading zero in the result is invalid" {
    // Two two-digit numbers add up to less than 200, so the sum only works with E = 0: this catches a solution that rejects leading zeros in the addends only.
    try testing.expectEqual(@as(?Solution, null), solve("AB + CD == EFGH"));
}

test "puzzle with eleven letters has no solution" {
    // There are only ten digits: this catches a solution that reuses a digit, or that overflows a buffer of ten letters.
    try testing.expectEqual(@as(?Solution, null), solve("ABCDEF + GHIJK == ABCDEF"));
}
