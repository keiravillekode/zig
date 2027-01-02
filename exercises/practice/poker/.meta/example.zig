const std = @import("std");
const mem = std.mem;

const Category = enum(u4) {
    high_card,
    one_pair,
    two_pairs,
    three_of_a_kind,
    straight,
    flush,
    full_house,
    four_of_a_kind,
    straight_flush,
};

const ace = 14;

fn parseRank(card: []const u8) u4 {
    return switch (card[0]) {
        '2'...'9' => |digit| @intCast(digit - '0'),
        '1' => 10,
        'J' => 11,
        'Q' => 12,
        'K' => 13,
        'A' => ace,
        else => unreachable,
    };
}

/// Orders ranks by how many cards of the hand share them, then by rank, both descending.
fn moreSignificant(counts: *const [ace + 1]u3, a: u4, b: u4) bool {
    if (counts[a] != counts[b]) return counts[a] > counts[b];
    return a > b;
}

/// Returns the strength of `hand` as a single integer, so that a better hand has a higher score.
/// The category is in the most significant four bits.
/// It is followed by the five ranks, starting with the one that matters most when breaking a tie.
fn score(hand: []const u8) u24 {
    var ranks: [5]u4 = undefined;
    var counts: [ace + 1]u3 = @splat(0);
    var distinct: u3 = 0;
    var flush = true;

    // Every card ends with its suit, so the hand ends with the suit of its last card.
    const suit = hand[hand.len - 1];
    var cards = mem.tokenizeScalar(u8, hand, ' ');
    for (&ranks) |*rank| {
        const card = cards.next().?;
        rank.* = parseRank(card);
        if (counts[rank.*] == 0) distinct += 1;
        counts[rank.*] += 1;
        flush = flush and card[card.len - 1] == suit;
    }
    mem.sort(u4, &ranks, &counts, moreSignificant);

    var straight = distinct == 5 and ranks[0] - ranks[4] == 4;
    if (mem.eql(u4, &ranks, &.{ ace, 5, 4, 3, 2 })) {
        // The ace is the lowest card of a five-high straight.
        straight = true;
        ranks = .{ 5, 4, 3, 2, 1 };
    }

    const category: Category = switch (counts[ranks[0]]) {
        4 => .four_of_a_kind,
        3 => if (distinct == 2) .full_house else .three_of_a_kind,
        2 => if (distinct == 3) .two_pairs else .one_pair,
        else => if (straight and flush)
            .straight_flush
        else if (flush)
            .flush
        else if (straight)
            .straight
        else
            .high_card,
    };

    var result: u24 = @intFromEnum(category);
    for (ranks) |rank| {
        result = result << 4 | rank;
    }
    return result;
}

/// Returns the hands that are tied for the best hand, in the order they appear in `hands`.
/// Each returned hand is the very slice that was passed in.
/// Caller owns the returned memory.
pub fn bestHands(allocator: mem.Allocator, hands: []const []const u8) mem.Allocator.Error![]const []const u8 {
    var best: u24 = 0;
    var count: usize = 0;
    for (hands) |hand| {
        const current = score(hand);
        if (current > best) {
            best = current;
            count = 0;
        }
        if (current == best) count += 1;
    }

    const result = try allocator.alloc([]const u8, count);
    var index: usize = 0;
    for (hands) |hand| {
        if (score(hand) == best) {
            result[index] = hand;
            index += 1;
        }
    }
    return result;
}
