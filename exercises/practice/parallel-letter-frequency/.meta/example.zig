const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;

/// How often each letter occurs: the count for 'a' is at index 0, the count for 'z' at index 25.
pub const Frequencies = [26]u64;

pub fn calculateFrequencies(
    allocator: Allocator,
    io: Io,
    texts: []const []const u8,
) (Allocator.Error || Io.Cancelable)!Frequencies {
    // Every task counts into a slot of its own, so the tasks share no mutable state.
    const counts = try allocator.alloc(Frequencies, texts.len);
    defer allocator.free(counts);

    var group: Io.Group = .init;
    defer group.cancel(io);
    for (texts, counts) |text, *count| group.async(io, countLetters, .{ text, count });
    try group.await(io);

    var total: Frequencies = @splat(0);
    for (counts) |count| {
        for (&total, count) |*sum, n| sum.* += n;
    }
    return total;
}

fn countLetters(text: []const u8, frequencies: *Frequencies) void {
    frequencies.* = @splat(0);
    for (text) |c| switch (c) {
        'a'...'z' => frequencies[c - 'a'] += 1,
        'A'...'Z' => frequencies[c - 'A'] += 1,
        else => {},
    };
}
