const std = @import("std");
const mem = std.mem;

/// Returns the hands that are tied for the best hand, in the order they appear in `hands`.
/// Each returned hand is the very slice that was passed in.
/// Caller owns the returned memory.
pub fn bestHands(allocator: mem.Allocator, hands: []const []const u8) mem.Allocator.Error![]const []const u8 {
    _ = allocator;
    _ = hands;
    @compileError("please implement the bestHands function");
}
