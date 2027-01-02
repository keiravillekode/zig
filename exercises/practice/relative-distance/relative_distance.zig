const std = @import("std");
const mem = std.mem;

pub const Family = struct {
    parent: []const u8,
    children: []const []const u8,
};

/// Returns the degree of separation between `person_a` and `person_b`, or
/// null when there is no known relationship between them.
pub fn degreeOfSeparation(
    allocator: mem.Allocator,
    family_tree: []const Family,
    person_a: []const u8,
    person_b: []const u8,
) mem.Allocator.Error!?usize {
    _ = allocator;
    _ = family_tree;
    _ = person_a;
    _ = person_b;
    @compileError("please implement the degreeOfSeparation function");
}
