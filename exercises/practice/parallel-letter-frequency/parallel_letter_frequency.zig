const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;

/// How often each letter occurs: the count for 'a' is at index 0, the count for 'z' at index 25.
pub const Frequencies = [26]u64;

pub fn calculateFrequencies(allocator: Allocator, io: Io, texts: []const []const u8) !Frequencies {
    _ = allocator;
    _ = io;
    _ = texts;
    @compileError("please implement the calculateFrequencies function");
}
