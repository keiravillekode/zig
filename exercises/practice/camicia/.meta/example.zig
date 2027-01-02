const std = @import("std");
const mem = std.mem;

pub const Status = enum { finished, loop };

pub const Result = struct {
    status: Status,
    cards: usize,
    tricks: usize,
};

/// A card is held as the number of cards the opponent must pay for it,
/// which is zero for every number card.
const Card = u8;
const Deck = std.Deque(Card);

fn penalty(card: []const u8) Card {
    return switch (card[0]) {
        'J' => 1,
        'Q' => 2,
        'K' => 3,
        'A' => 4,
        else => 0,
    };
}

pub fn simulateGame(
    allocator: mem.Allocator,
    player_a: []const []const u8,
    player_b: []const []const u8,
) mem.Allocator.Error!Result {
    var arena_state: std.heap.ArenaAllocator = .init(allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    // Either player can end up holding every card.
    const total = player_a.len + player_b.len;
    var decks: [2]Deck = undefined;
    for (&decks, [_][]const []const u8{ player_a, player_b }) |*deck, cards| {
        deck.* = try .initCapacity(arena, total);
        for (cards) |card| deck.pushBackAssumeCapacity(penalty(card));
    }
    var pile: std.ArrayList(Card) = try .initCapacity(arena, total);
    var seen: std.StringHashMapUnmanaged(void) = .empty;

    var result: Result = .{ .status = .finished, .cards = 0, .tricks = 0 };
    var leader: u1 = 0;
    while (true) {
        const position = try snapshot(arena, &decks, leader);
        if ((try seen.getOrPut(arena, position)).found_existing) {
            result.status = .loop;
            return result;
        }

        const winner = playRound(&decks, &pile, leader);
        result.cards += pile.items.len;
        result.tricks += 1;
        decks[winner].pushBackSliceAssumeCapacity(pile.items);
        pile.clearRetainingCapacity();

        if (decks[~winner].len == 0) return result;
        leader = winner;
    }
}

/// Moves cards from the decks to the pile until one player may collect it,
/// and returns that player.
fn playRound(decks: *[2]Deck, pile: *std.ArrayList(Card), leader: u1) u1 {
    var player = leader;
    // How many cards `player` still has to pay; zero when no penalty is due.
    var debt: Card = 0;
    while (decks[player].popFront()) |card| {
        pile.appendAssumeCapacity(card);
        if (card != 0) {
            debt = card;
            player = ~player;
        } else if (debt == 0) {
            player = ~player;
        } else {
            debt -= 1;
            if (debt == 0) return ~player;
        }
    }
    // `player` has no card to play.
    return ~player;
}

/// Describes the start of a round: both decks, and who plays first.
/// Number cards already look alike, because a `Card` is only its penalty.
fn snapshot(arena: mem.Allocator, decks: *const [2]Deck, leader: u1) mem.Allocator.Error![]const u8 {
    const end_of_deck = 0xff;
    var position: std.ArrayList(u8) = try .initCapacity(arena, decks[0].len + decks[1].len + 2);
    for (decks) |*deck| {
        var cards = deck.iterator();
        while (cards.next()) |card| position.appendAssumeCapacity(card);
        position.appendAssumeCapacity(end_of_deck);
    }
    position.items[position.items.len - 1] = leader;
    return position.items;
}
