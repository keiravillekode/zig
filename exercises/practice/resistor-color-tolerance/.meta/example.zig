const std = @import("std");
const assert = std.debug.assert;
const mem = std.mem;

pub const ColorBand = enum(u4) {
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

const units = [_][]const u8{ "ohms", "kiloohms", "megaohms", "gigaohms" };

/// Returns the digit that a color stands for in a value or multiplier band.
fn colorCode(color: ColorBand) u4 {
    const code = @intFromEnum(color);
    assert(code <= 9);
    return code;
}

/// Returns the tolerance, in percent, that a color stands for in a tolerance band.
fn tolerance(color: ColorBand) []const u8 {
    return switch (color) {
        .grey => "0.05",
        .violet => "0.1",
        .blue => "0.25",
        .green => "0.5",
        .brown => "1",
        .red => "2",
        .gold => "5",
        .silver => "10",
        else => unreachable,
    };
}

/// Returns the label of a resistor with one, four or five color bands.
/// The caller owns the returned memory.
pub fn label(allocator: mem.Allocator, colors: []const ColorBand) mem.Allocator.Error![]u8 {
    if (colors.len == 1) {
        assert(colors[0] == .black);
        return allocator.dupe(u8, "0 ohms");
    }
    assert(colors.len == 4 or colors.len == 5);
    const value_bands = colors[0 .. colors.len - 2];
    const multiplier_band = colors[colors.len - 2];
    const tolerance_band = colors[colors.len - 1];

    // At most 999 gigaohms, which fits in a `u64` and is exact as an `f64`.
    var ohms: u64 = 0;
    for (value_bands) |color| {
        ohms = ohms * 10 + colorCode(color);
    }
    ohms *= std.math.pow(u64, 10, colorCode(multiplier_band));

    var unit: usize = 0;
    var scale: u64 = 1;
    while (ohms >= scale * 1000) {
        unit += 1;
        scale *= 1000;
    }

    const value = @as(f64, @floatFromInt(ohms)) / @as(f64, @floatFromInt(scale));
    return std.fmt.allocPrint(
        allocator,
        "{d} {s} ±{s}%",
        .{ value, units[unit], tolerance(tolerance_band) },
    );
}
