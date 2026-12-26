const std = @import("std");
const testing = std.testing;

const bestHands = @import("poker.zig").bestHands;

fn testBestHands(
    allocator: std.mem.Allocator,
    hands: []const []const u8,
    expected: []const []const u8,
) !void {
    const actual = try bestHands(allocator, hands);
    defer allocator.free(actual);
    try testing.expectEqual(expected.len, actual.len);
    for (expected, actual) |e, a| {
        try testing.expectEqualStrings(e, a);
    }
}

test "single hand always wins" {
    const hands = [_][]const u8{
        "4S 5S 7H 8D JC", //
    };
    const expected = [_][]const u8{
        "4S 5S 7H 8D JC", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "highest card out of all hands wins" {
    const hands = [_][]const u8{
        "4D 5S 6S 8D 3C", //
        "2S 4C 7S 9H 10H", //
        "3S 4S 5D 6H JH", //
    };
    const expected = [_][]const u8{
        "3S 4S 5D 6H JH", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "a tie has multiple winners" {
    const hands = [_][]const u8{
        "4D 5S 6S 8D 3C", //
        "2S 4C 7S 9H 10H", //
        "3S 4S 5D 6H JH", //
        "3H 4H 5C 6C JD", //
    };
    const expected = [_][]const u8{
        "3S 4S 5D 6H JH", //
        "3H 4H 5C 6C JD", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "multiple hands with the same high cards, tie compares next highest ranked, down to last card" {
    const hands = [_][]const u8{
        "3S 5H 6S 8D 7H", //
        "2S 5D 6D 8C 7S", //
    };
    const expected = [_][]const u8{
        "3S 5H 6S 8D 7H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "winning high card hand also has the lowest card" {
    const hands = [_][]const u8{
        "2S 5H 6S 8D 7H", //
        "3S 4D 6D 8C 7S", //
    };
    const expected = [_][]const u8{
        "2S 5H 6S 8D 7H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "one pair beats high card" {
    const hands = [_][]const u8{
        "4S 5H 6C 8D KH", //
        "2S 4H 6S 4D JH", //
    };
    const expected = [_][]const u8{
        "2S 4H 6S 4D JH", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "highest pair wins" {
    const hands = [_][]const u8{
        "4S 2H 6S 2D JH", //
        "2S 4H 6C 4D JD", //
    };
    const expected = [_][]const u8{
        "2S 4H 6C 4D JD", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have the same pair, high card wins" {
    const hands = [_][]const u8{
        "4H 4S AH JC 3D", //
        "4C 4D AS 5D 6C", //
    };
    const expected = [_][]const u8{
        "4H 4S AH JC 3D", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "two pairs beats one pair" {
    const hands = [_][]const u8{
        "2S 8H 6S 8D JH", //
        "4S 5H 4C 8C 5C", //
    };
    const expected = [_][]const u8{
        "4S 5H 4C 8C 5C", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have two pairs, highest ranked pair wins" {
    const hands = [_][]const u8{
        "2S 8H 2D 8D 3H", //
        "4S 5H 4C 8S 5D", //
    };
    const expected = [_][]const u8{
        "2S 8H 2D 8D 3H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have two pairs, with the same highest ranked pair, tie goes to low pair" {
    const hands = [_][]const u8{
        "2S QS 2C QD JH", //
        "JD QH JS 8D QC", //
    };
    const expected = [_][]const u8{
        "JD QH JS 8D QC", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have two identically ranked pairs, tie goes to remaining card (kicker)" {
    const hands = [_][]const u8{
        "JD QH JS 8D QC", //
        "JS QS JC 2D QD", //
    };
    const expected = [_][]const u8{
        "JD QH JS 8D QC", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have two pairs that add to the same value, win goes to highest pair" {
    const hands = [_][]const u8{
        "6S 6H 3S 3H AS", //
        "7H 7S 2H 2S AC", //
    };
    const expected = [_][]const u8{
        "7H 7S 2H 2S AC", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "two pairs first ranked by largest pair" {
    const hands = [_][]const u8{
        "5C 2S 5S 4H 4C", //
        "6S 2S 6H 7C 2C", //
    };
    const expected = [_][]const u8{
        "6S 2S 6H 7C 2C", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "three of a kind beats two pair" {
    const hands = [_][]const u8{
        "2S 8H 2H 8D JH", //
        "4S 5H 4C 8S 4H", //
    };
    const expected = [_][]const u8{
        "4S 5H 4C 8S 4H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have three of a kind, tie goes to highest ranked triplet" {
    const hands = [_][]const u8{
        "2S 2H 2C 8D JH", //
        "4S AH AS 8C AD", //
    };
    const expected = [_][]const u8{
        "4S AH AS 8C AD", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "with multiple decks, two players can have same three of a kind, ties go to highest remaining cards" {
    const hands = [_][]const u8{
        "5S AH AS 7C AD", //
        "4S AH AS 8C AD", //
    };
    const expected = [_][]const u8{
        "4S AH AS 8C AD", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "a straight beats three of a kind" {
    const hands = [_][]const u8{
        "4S 5H 4C 8D 4H", //
        "3S 4D 2S 6D 5C", //
    };
    const expected = [_][]const u8{
        "3S 4D 2S 6D 5C", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "aces can end a straight (10 J Q K A)" {
    const hands = [_][]const u8{
        "4S 5H 4C 8D 4H", //
        "10D JH QS KD AC", //
    };
    const expected = [_][]const u8{
        "10D JH QS KD AC", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "aces can start a straight (A 2 3 4 5)" {
    const hands = [_][]const u8{
        "4S 5H 4C 8D 4H", //
        "4D AH 3S 2D 5C", //
    };
    const expected = [_][]const u8{
        "4D AH 3S 2D 5C", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "aces cannot be in the middle of a straight (Q K A 2 3)" {
    const hands = [_][]const u8{
        "2C 3D 7H 5H 2S", //
        "QS KH AC 2D 3S", //
    };
    const expected = [_][]const u8{
        "2C 3D 7H 5H 2S", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands with a straight, tie goes to highest ranked card" {
    const hands = [_][]const u8{
        "4S 6C 7S 8D 5H", //
        "5S 7H 8S 9D 6H", //
    };
    const expected = [_][]const u8{
        "5S 7H 8S 9D 6H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "even though an ace is usually high, a 5-high straight is the lowest-scoring straight" {
    const hands = [_][]const u8{
        "2H 3C 4D 5D 6H", //
        "4S AH 3S 2D 5H", //
    };
    const expected = [_][]const u8{
        "2H 3C 4D 5D 6H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "flush beats a straight" {
    const hands = [_][]const u8{
        "4C 6H 7D 8D 5H", //
        "2S 4S 5S 6S 7S", //
    };
    const expected = [_][]const u8{
        "2S 4S 5S 6S 7S", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have a flush, tie goes to high card, down to the last one if necessary" {
    const hands = [_][]const u8{
        "2H 7H 8H 9H 6H", //
        "3S 5S 6S 7S 8S", //
    };
    const expected = [_][]const u8{
        "2H 7H 8H 9H 6H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "full house beats a flush" {
    const hands = [_][]const u8{
        "3H 6H 7H 8H 5H", //
        "4S 5H 4C 5D 4H", //
    };
    const expected = [_][]const u8{
        "4S 5H 4C 5D 4H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have a full house, tie goes to highest-ranked triplet" {
    const hands = [_][]const u8{
        "4H 4S 4D 9S 9D", //
        "5H 5S 5D 8S 8D", //
    };
    const expected = [_][]const u8{
        "5H 5S 5D 8S 8D", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "with multiple decks, both hands have a full house with the same triplet, tie goes to the pair" {
    const hands = [_][]const u8{
        "5H 5S 5D 9S 9D", //
        "5H 5S 5D 8S 8D", //
    };
    const expected = [_][]const u8{
        "5H 5S 5D 9S 9D", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "four of a kind beats a full house" {
    const hands = [_][]const u8{
        "4S 5H 4D 5D 4H", //
        "3S 3H 2S 3D 3C", //
    };
    const expected = [_][]const u8{
        "3S 3H 2S 3D 3C", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have four of a kind, tie goes to high quad" {
    const hands = [_][]const u8{
        "2S 2H 2C 8D 2D", //
        "4S 5H 5S 5D 5C", //
    };
    const expected = [_][]const u8{
        "4S 5H 5S 5D 5C", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "with multiple decks, both hands with identical four of a kind, tie determined by kicker" {
    const hands = [_][]const u8{
        "3S 3H 2S 3D 3C", //
        "3S 3H 4S 3D 3C", //
    };
    const expected = [_][]const u8{
        "3S 3H 4S 3D 3C", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "straight flush beats four of a kind" {
    const hands = [_][]const u8{
        "4S 5H 5S 5D 5C", //
        "7S 8S 9S 6S 10S", //
    };
    const expected = [_][]const u8{
        "7S 8S 9S 6S 10S", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "aces can end a straight flush (10 J Q K A)" {
    const hands = [_][]const u8{
        "KC AH AS AD AC", //
        "10C JC QC KC AC", //
    };
    const expected = [_][]const u8{
        "10C JC QC KC AC", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "aces can start a straight flush (A 2 3 4 5)" {
    const hands = [_][]const u8{
        "KS AH AS AD AC", //
        "4H AH 3H 2H 5H", //
    };
    const expected = [_][]const u8{
        "4H AH 3H 2H 5H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "aces cannot be in the middle of a straight flush (Q K A 2 3)" {
    const hands = [_][]const u8{
        "2C AC QC 10C KC", //
        "QH KH AH 2H 3H", //
    };
    const expected = [_][]const u8{
        "2C AC QC 10C KC", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have a straight flush, tie goes to highest-ranked card" {
    const hands = [_][]const u8{
        "4H 6H 7H 8H 5H", //
        "5S 7S 8S 9S 6S", //
    };
    const expected = [_][]const u8{
        "5S 7S 8S 9S 6S", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "even though an ace is usually high, a 5-high straight flush is the lowest-scoring straight flush" {
    const hands = [_][]const u8{
        "2H 3H 4H 5H 6H", //
        "4D AD 3D 2D 5D", //
    };
    const expected = [_][]const u8{
        "2H 3H 4H 5H 6H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "tied winners need not be next to each other" {
    // Catches solutions that return a contiguous run of hands, or that only compare neighbouring hands.
    const hands = [_][]const u8{
        "AS KS QD JH 9H", //
        "2C 4D 6H 8S 10C", //
        "AD KD QC JC 9S", //
    };
    const expected = [_][]const u8{
        "AS KS QD JH 9H", //
        "AD KD QC JC 9S", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "hands that are tied with each other can both lose to a later hand" {
    // Catches solutions that drop only one of the earlier tied hands when a better hand turns up.
    const hands = [_][]const u8{
        "3S 4S 5D 6H JH", //
        "3H 4H 5C 6C JD", //
        "2S 2H 7D 8C 9H", //
    };
    const expected = [_][]const u8{
        "2S 2H 7D 8C 9H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "highest pair wins, even when the other hand has the highest card" {
    // Catches solutions that compare the cards from highest to lowest, without first comparing the rank of the pair.
    const hands = [_][]const u8{
        "3S 3H AD QC JH", //
        "KS KH 2D 3C 4H", //
    };
    const expected = [_][]const u8{
        "KS KH 2D 3C 4H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have two pairs, highest ranked pair wins, even when the other hand has the highest card" {
    // Catches solutions that compare the kicker before the pairs.
    const hands = [_][]const u8{
        "3S 3H 2D 2C AH", //
        "KS KH QD QC 4H", //
    };
    const expected = [_][]const u8{
        "KS KH QD QC 4H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have two pairs, with the same highest ranked pair, tie goes to low pair, even when the other hand has the highest kicker" {
    // Catches solutions that compare the kicker before the low pair.
    const hands = [_][]const u8{
        "KS KH 2D 2C AH", //
        "KD KC QD QH 3S", //
    };
    const expected = [_][]const u8{
        "KD KC QD QH 3S", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "both hands have three of a kind, tie goes to highest ranked triplet, even when the other hand has the highest card" {
    // Catches solutions that compare the cards from highest to lowest, without first comparing the rank of the triplet.
    const hands = [_][]const u8{
        "5S 5H 5D AC KH", //
        "QS QH QD 2C 3H", //
    };
    const expected = [_][]const u8{
        "QS QH QD 2C 3H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "an ace with four consecutive cards that do not start at 2 is not a straight (3 4 5 6 A)" {
    // Catches solutions that detect an ace-low straight as an ace plus any four consecutive ranks.
    const hands = [_][]const u8{
        "3S 4H 5D 6C AS", //
        "2S 2H 7D 8C 9H", //
    };
    const expected = [_][]const u8{
        "2S 2H 7D 8C 9H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "an ace with a 5 as the next highest card is not necessarily a straight (A 2 3 5 5)" {
    // Catches solutions that detect an ace-low straight from the highest two ranks, without checking that all five ranks are different.
    const hands = [_][]const u8{
        "2S 3C 5H 5D AS", //
        "6S 6H 2D 3C 4H", //
    };
    const expected = [_][]const u8{
        "6S 6H 2D 3C 4H", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}

test "an ace is high unless it starts a straight (A 2 3 4 6)" {
    // Catches solutions that count the ace as low whenever the hand also holds low cards.
    const hands = [_][]const u8{
        "AS 2H 3D 4C 6S", //
        "KS QH 10D 9C 7S", //
    };
    const expected = [_][]const u8{
        "AS 2H 3D 4C 6S", //
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testBestHands,
        .{ &hands, &expected },
    );
}
