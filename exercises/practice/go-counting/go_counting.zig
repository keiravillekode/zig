const std = @import("std");
const mem = std.mem;

pub const Owner = enum { none, black, white };

pub const Point = struct {
    x: usize,
    y: usize,
};

pub const Territory = struct {
    owner: Owner,
    points: []Point,
};

pub const Territories = struct {
    black: []Point,
    white: []Point,
    none: []Point,
};

pub const BoardError = error{InvalidCoordinate};

/// Returns the territory that contains the intersection at column `x` and row `y`.
/// Caller owns the returned points.
pub fn territory(
    allocator: mem.Allocator,
    board: []const []const u8,
    x: usize,
    y: usize,
) (mem.Allocator.Error || BoardError)!Territory {
    _ = allocator;
    _ = board;
    _ = x;
    _ = y;
    @compileError("please implement the territory function");
}

/// Returns the territories of both players, and the empty intersections that belong to neither.
/// Caller owns the returned points.
pub fn territories(
    allocator: mem.Allocator,
    board: []const []const u8,
) mem.Allocator.Error!Territories {
    _ = allocator;
    _ = board;
    @compileError("please implement the territories function");
}
