const std = @import("std");
const testing = std.testing;

const resistor_color_tolerance = @import("resistor_color_tolerance.zig");
const ColorBand = resistor_color_tolerance.ColorBand;

fn labelTest(allocator: std.mem.Allocator, colors: []const ColorBand, expected: []const u8) anyerror!void {
    const actual = try resistor_color_tolerance.label(allocator, colors);
    defer allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Orange, orange, black and red" {
    const colors = [_]ColorBand{ .orange, .orange, .black, .red };
    const expected: []const u8 = "33 ohms ±2%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Blue, grey, brown and violet" {
    const colors = [_]ColorBand{ .blue, .grey, .brown, .violet };
    const expected: []const u8 = "680 ohms ±0.1%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Red, black, red and green" {
    const colors = [_]ColorBand{ .red, .black, .red, .green };
    const expected: []const u8 = "2 kiloohms ±0.5%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Green, brown, orange and grey" {
    const colors = [_]ColorBand{ .green, .brown, .orange, .grey };
    const expected: []const u8 = "51 kiloohms ±0.05%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Only one band" {
    const colors = [_]ColorBand{.black};
    const expected: []const u8 = "0 ohms";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Orange, orange, yellow, black and brown" {
    const colors = [_]ColorBand{ .orange, .orange, .yellow, .black, .brown };
    const expected: []const u8 = "334 ohms ±1%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Red, green, yellow, yellow and brown" {
    const colors = [_]ColorBand{ .red, .green, .yellow, .yellow, .brown };
    const expected: []const u8 = "2.54 megaohms ±1%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Blue, grey, white, brown and brown" {
    const colors = [_]ColorBand{ .blue, .grey, .white, .brown, .brown };
    const expected: []const u8 = "6.89 kiloohms ±1%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Violet, orange, red and grey" {
    const colors = [_]ColorBand{ .violet, .orange, .red, .grey };
    const expected: []const u8 = "7.3 kiloohms ±0.05%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Brown, red, orange, green and blue" {
    const colors = [_]ColorBand{ .brown, .red, .orange, .green, .blue };
    const expected: []const u8 = "12.3 megaohms ±0.25%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Brown, black, brown, yellow and violet" {
    const colors = [_]ColorBand{ .brown, .black, .brown, .yellow, .violet };
    const expected: []const u8 = "1.01 megaohms ±0.1%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Brown, black, red and red" {
    const colors = [_]ColorBand{ .brown, .black, .red, .red };
    const expected: []const u8 = "1 kiloohms ±2%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Gold tolerance band" {
    // No canonical case has a gold band, so a tolerance table without it would pass.
    const colors = [_]ColorBand{ .yellow, .violet, .brown, .gold };
    const expected: []const u8 = "470 ohms ±5%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Silver tolerance band" {
    // No canonical case has a silver band, so a tolerance table without it, or with gold and silver swapped, would pass.
    const colors = [_]ColorBand{ .green, .blue, .yellow, .silver };
    const expected: []const u8 = "560 kiloohms ±10%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Leading black band" {
    // Catches a label assembled from the digits of the bands, which would read "01 ohms".
    const colors = [_]ColorBand{ .black, .brown, .black, .brown };
    const expected: []const u8 = "1 ohms ±1%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Zero ohms with a large multiplier" {
    // Catches a unit chosen from the multiplier band instead of the value ("0 kiloohms"), and a logarithm of zero.
    const colors = [_]ColorBand{ .black, .black, .orange, .red };
    const expected: []const u8 = "0 ohms ±2%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Five bands with a trailing zero after the decimal point" {
    // Catches a value always written with three significant digits, which would read "1.20 kiloohms".
    const colors = [_]ColorBand{ .brown, .red, .black, .brown, .green };
    const expected: []const u8 = "1.2 kiloohms ±0.5%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}

test "Gigaohms" {
    // 99 * 10^9 ohms overflows a 32-bit integer, and catches a list of units that stops at megaohms.
    const colors = [_]ColorBand{ .white, .white, .white, .silver };
    const expected: []const u8 = "99 gigaohms ±10%";
    try testing.checkAllAllocationFailures(
        testing.allocator,
        labelTest,
        .{ &colors, expected },
    );
}
