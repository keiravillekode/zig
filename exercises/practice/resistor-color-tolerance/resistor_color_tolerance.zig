const std = @import("std");
const mem = std.mem;

pub const ColorBand = enum {
    black,
    brown,
    red,
    orange,
    yellow,
    green,
    blue,
    violet,
    grey,
    white,
    gold,
    silver,
};

/// Returns the label of a resistor with one, four or five color bands.
/// The caller owns the returned memory.
pub fn label(allocator: mem.Allocator, colors: []const ColorBand) mem.Allocator.Error![]u8 {
    _ = allocator;
    _ = colors;
    @compileError("please implement the label function");
}
