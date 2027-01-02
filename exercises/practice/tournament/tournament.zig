const std = @import("std");
const mem = std.mem;

/// Tallies the match results in `input`, which holds one match per line.
/// Returns the table, in which every line is terminated by a newline.
/// Caller owns the returned memory.
pub fn tally(allocator: mem.Allocator, input: []const u8) mem.Allocator.Error![]u8 {
    _ = allocator;
    _ = input;
    @compileError("please implement the tally function");
}
