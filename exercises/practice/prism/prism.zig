const std = @import("std");
const mem = std.mem;

/// A laser beam that leaves the point (`x`, `y`) at `angle` degrees,
/// measured counterclockwise from the positive x-axis.
pub const Beam = struct {
    x: f64,
    y: f64,
    angle: f64,
};

/// A prism at the point (`x`, `y`) that turns a beam passing through it by
/// `angle` degrees counterclockwise.
pub const Prism = struct {
    id: u32,
    x: f64,
    y: f64,
    angle: f64,
};

/// Returns the ids of the prisms that the beam hits, in order.
/// The caller owns the returned memory.
pub fn findSequence(allocator: mem.Allocator, start: Beam, prisms: []const Prism) mem.Allocator.Error![]u32 {
    _ = allocator;
    _ = start;
    _ = prisms;
    @compileError("please implement the findSequence function");
}
