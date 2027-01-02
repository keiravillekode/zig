const std = @import("std");
const testing = std.testing;

const tally = @import("tournament.zig").tally;

fn testTally(allocator: std.mem.Allocator, input: []const u8, expected: []const u8) !void {
    const actual = try tally(allocator, input);
    defer allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "just the header if no input" {
    const input = "";
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "a win is three points, a loss is zero points" {
    const input = "Allegoric Alaskans;Blithering Badgers;win";
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             |  1 |  1 |  0 |  0 |  3
        \\Blithering Badgers             |  1 |  0 |  0 |  1 |  0
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "a win can also be expressed as a loss" {
    const input = "Blithering Badgers;Allegoric Alaskans;loss";
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             |  1 |  1 |  0 |  0 |  3
        \\Blithering Badgers             |  1 |  0 |  0 |  1 |  0
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "a different team can win" {
    const input = "Blithering Badgers;Allegoric Alaskans;win";
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Blithering Badgers             |  1 |  1 |  0 |  0 |  3
        \\Allegoric Alaskans             |  1 |  0 |  0 |  1 |  0
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "a draw is one point each" {
    const input = "Allegoric Alaskans;Blithering Badgers;draw";
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             |  1 |  0 |  1 |  0 |  1
        \\Blithering Badgers             |  1 |  0 |  1 |  0 |  1
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "There can be more than one match" {
    const input =
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Allegoric Alaskans;Blithering Badgers;win
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             |  2 |  2 |  0 |  0 |  6
        \\Blithering Badgers             |  2 |  0 |  0 |  2 |  0
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "There can be more than one winner" {
    const input =
        \\Allegoric Alaskans;Blithering Badgers;loss
        \\Allegoric Alaskans;Blithering Badgers;win
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             |  2 |  1 |  0 |  1 |  3
        \\Blithering Badgers             |  2 |  1 |  0 |  1 |  3
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "There can be more than two teams" {
    const input =
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Blithering Badgers;Courageous Californians;win
        \\Courageous Californians;Allegoric Alaskans;loss
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             |  2 |  2 |  0 |  0 |  6
        \\Blithering Badgers             |  2 |  1 |  0 |  1 |  3
        \\Courageous Californians        |  2 |  0 |  0 |  2 |  0
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "typical input" {
    const input =
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Devastating Donkeys;Courageous Californians;draw
        \\Devastating Donkeys;Allegoric Alaskans;win
        \\Courageous Californians;Blithering Badgers;loss
        \\Blithering Badgers;Devastating Donkeys;loss
        \\Allegoric Alaskans;Courageous Californians;win
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Devastating Donkeys            |  3 |  2 |  1 |  0 |  7
        \\Allegoric Alaskans             |  3 |  2 |  0 |  1 |  6
        \\Blithering Badgers             |  3 |  1 |  0 |  2 |  3
        \\Courageous Californians        |  3 |  0 |  1 |  2 |  1
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "incomplete competition (not all pairs have played)" {
    const input =
        \\Allegoric Alaskans;Blithering Badgers;loss
        \\Devastating Donkeys;Allegoric Alaskans;loss
        \\Courageous Californians;Blithering Badgers;draw
        \\Allegoric Alaskans;Courageous Californians;win
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             |  3 |  2 |  0 |  1 |  6
        \\Blithering Badgers             |  2 |  1 |  1 |  0 |  4
        \\Courageous Californians        |  2 |  0 |  1 |  1 |  1
        \\Devastating Donkeys            |  1 |  0 |  0 |  1 |  0
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "ties broken alphabetically" {
    const input =
        \\Courageous Californians;Devastating Donkeys;win
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Devastating Donkeys;Allegoric Alaskans;loss
        \\Courageous Californians;Blithering Badgers;win
        \\Blithering Badgers;Devastating Donkeys;draw
        \\Allegoric Alaskans;Courageous Californians;draw
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             |  3 |  2 |  1 |  0 |  7
        \\Courageous Californians        |  3 |  2 |  1 |  0 |  7
        \\Blithering Badgers             |  3 |  0 |  1 |  2 |  1
        \\Devastating Donkeys            |  3 |  0 |  1 |  2 |  1
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "ensure points sorted numerically" {
    const input =
        \\Devastating Donkeys;Blithering Badgers;win
        \\Devastating Donkeys;Blithering Badgers;win
        \\Devastating Donkeys;Blithering Badgers;win
        \\Devastating Donkeys;Blithering Badgers;win
        \\Blithering Badgers;Devastating Donkeys;win
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Devastating Donkeys            |  5 |  4 |  0 |  1 | 12
        \\Blithering Badgers             |  5 |  1 |  0 |  4 |  3
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "input that ends with a newline" {
    // A solution that splits the input at every newline
    // finds an empty line after the last match.
    const input =
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Devastating Donkeys;Courageous Californians;draw
        \\Devastating Donkeys;Allegoric Alaskans;win
        \\Courageous Californians;Blithering Badgers;loss
        \\Blithering Badgers;Devastating Donkeys;loss
        \\Allegoric Alaskans;Courageous Californians;win
        \\
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Devastating Donkeys            |  3 |  2 |  1 |  0 |  7
        \\Allegoric Alaskans             |  3 |  2 |  0 |  1 |  6
        \\Blithering Badgers             |  3 |  1 |  0 |  2 |  3
        \\Courageous Californians        |  3 |  0 |  1 |  2 |  1
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "every number is right-aligned in a column of width two" {
    // In the canonical data only the points reach two digits.
    // Here the matches played, wins, draws and losses do too.
    const input =
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;draw
        \\Blithering Badgers;Allegoric Alaskans;loss
        \\Blithering Badgers;Allegoric Alaskans;loss
        \\Blithering Badgers;Allegoric Alaskans;loss
        \\Blithering Badgers;Allegoric Alaskans;loss
        \\Blithering Badgers;Allegoric Alaskans;loss
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Allegoric Alaskans             | 20 | 10 | 10 |  0 | 40
        \\Blithering Badgers             | 20 |  0 | 10 | 10 | 10
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "ties between teams whose names start alike" {
    // The canonical names all differ in their first letter.
    // These differ only after a common prefix, and one name is a prefix of another:
    // this catches a comparison of first letters,
    // or of only as many letters as the shorter name has.
    const input =
        \\Blithering Badgers Reserves;Blithering Badgers;draw
        \\Blithering Bats;Blithering Baboons;draw
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Blithering Baboons             |  1 |  0 |  1 |  0 |  1
        \\Blithering Badgers             |  1 |  0 |  1 |  0 |  1
        \\Blithering Badgers Reserves    |  1 |  0 |  1 |  0 |  1
        \\Blithering Bats                |  1 |  0 |  1 |  0 |  1
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "many teams that each play one match" {
    // Both teams of every match are new.
    // This catches a solution that keeps a pointer to the first team's record
    // while it adds the second team, which may move the records,
    // and a solution with room for only a few teams.
    const input =
        \\Otters;Hares;win
        \\Wolves;Eagles;draw
        \\Newts;Bears;loss
        \\Yaks;Lynxes;win
        \\Ravens;Foxes;draw
        \\Zebras;Moles;loss
        \\Cranes;Ibexes;win
        \\Seals;Gulls;draw
        \\Vipers;Koalas;loss
        \\Ants;Jays;win
        \\Pumas;Tigers;draw
        \\Dingoes;Quails;loss
        \\Uakaris;Xeruses;win
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Ants                           |  1 |  1 |  0 |  0 |  3
        \\Bears                          |  1 |  1 |  0 |  0 |  3
        \\Cranes                         |  1 |  1 |  0 |  0 |  3
        \\Koalas                         |  1 |  1 |  0 |  0 |  3
        \\Moles                          |  1 |  1 |  0 |  0 |  3
        \\Otters                         |  1 |  1 |  0 |  0 |  3
        \\Quails                         |  1 |  1 |  0 |  0 |  3
        \\Uakaris                        |  1 |  1 |  0 |  0 |  3
        \\Yaks                           |  1 |  1 |  0 |  0 |  3
        \\Eagles                         |  1 |  0 |  1 |  0 |  1
        \\Foxes                          |  1 |  0 |  1 |  0 |  1
        \\Gulls                          |  1 |  0 |  1 |  0 |  1
        \\Pumas                          |  1 |  0 |  1 |  0 |  1
        \\Ravens                         |  1 |  0 |  1 |  0 |  1
        \\Seals                          |  1 |  0 |  1 |  0 |  1
        \\Tigers                         |  1 |  0 |  1 |  0 |  1
        \\Wolves                         |  1 |  0 |  1 |  0 |  1
        \\Dingoes                        |  1 |  0 |  0 |  1 |  0
        \\Hares                          |  1 |  0 |  0 |  1 |  0
        \\Ibexes                         |  1 |  0 |  0 |  1 |  0
        \\Jays                           |  1 |  0 |  0 |  1 |  0
        \\Lynxes                         |  1 |  0 |  0 |  1 |  0
        \\Newts                          |  1 |  0 |  0 |  1 |  0
        \\Vipers                         |  1 |  0 |  0 |  1 |  0
        \\Xeruses                        |  1 |  0 |  0 |  1 |  0
        \\Zebras                         |  1 |  0 |  0 |  1 |  0
        \\
    ;
    try testTally(testing.allocator, input, expected);
}

test "no memory is leaked when an allocation fails" {
    // Fails every allocation in turn:
    // a solution that returns early without freeing what it already holds
    // is reported as a leak.
    const input =
        \\Allegoric Alaskans;Blithering Badgers;win
        \\Devastating Donkeys;Courageous Californians;draw
        \\Devastating Donkeys;Allegoric Alaskans;win
        \\Courageous Californians;Blithering Badgers;loss
        \\Blithering Badgers;Devastating Donkeys;loss
        \\Allegoric Alaskans;Courageous Californians;win
    ;
    const expected =
        \\Team                           | MP |  W |  D |  L |  P
        \\Devastating Donkeys            |  3 |  2 |  1 |  0 |  7
        \\Allegoric Alaskans             |  3 |  2 |  0 |  1 |  6
        \\Blithering Badgers             |  3 |  1 |  0 |  2 |  3
        \\Courageous Californians        |  3 |  0 |  1 |  2 |  1
        \\
    ;
    try testing.checkAllAllocationFailures(testing.allocator, testTally, .{ input, expected });
}
