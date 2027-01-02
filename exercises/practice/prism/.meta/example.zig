const std = @import("std");
const math = std.math;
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

/// A beam hits a prism when it passes within this distance of the prism's position.
const hit_radius = 0.01;

/// Returns the ids of the prisms that the beam hits, in order.
/// The caller owns the returned memory.
pub fn findSequence(allocator: mem.Allocator, start: Beam, prisms: []const Prism) mem.Allocator.Error![]u32 {
    var sequence: std.ArrayList(u32) = .empty;
    errdefer sequence.deinit(allocator);

    var beam = start;
    while (nextPrism(beam, prisms)) |prism| {
        try sequence.append(allocator, prism.id);
        beam = .{
            .x = prism.x,
            .y = prism.y,
            .angle = beam.angle + prism.angle,
        };
    }

    return sequence.toOwnedSlice(allocator);
}

/// Returns the first prism that the beam hits, if any.
fn nextPrism(beam: Beam, prisms: []const Prism) ?Prism {
    const radians = math.degreesToRadians(beam.angle);
    const direction_x = @cos(radians);
    const direction_y = @sin(radians);

    var nearest: ?Prism = null;
    var nearest_distance = math.inf(f64);
    for (prisms) |prism| {
        const dx = prism.x - beam.x;
        const dy = prism.y - beam.y;
        // Split the offset to the prism into a part along the beam and a part across it.
        // The prism the beam is leaving has `along == 0`, so it is not hit again.
        const along = dx * direction_x + dy * direction_y;
        const across = dy * direction_x - dx * direction_y;
        if (along > 0 and @abs(across) <= hit_radius and along < nearest_distance) {
            nearest = prism;
            nearest_distance = along;
        }
    }
    return nearest;
}
