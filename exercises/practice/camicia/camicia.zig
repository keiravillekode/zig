const std = @import("std");
const mem = std.mem;

pub const Status = enum { finished, loop };

pub const Result = struct {
    status: Status,
    /// How many cards were played.
    cards: usize,
    /// How many times the central pile was collected.
    tricks: usize,
};

/// Simulates a game in which player A plays the first card.
/// The first card of each slice is the top of that player's deck.
pub fn simulateGame(
    allocator: mem.Allocator,
    player_a: []const []const u8,
    player_b: []const []const u8,
) mem.Allocator.Error!Result {
    _ = allocator;
    _ = player_a;
    _ = player_b;
    @compileError("please implement the simulateGame function");
}
