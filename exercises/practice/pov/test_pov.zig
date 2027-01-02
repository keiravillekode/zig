const std = @import("std");
const testing = std.testing;

const pov = @import("pov.zig");

const StringTree = pov.Tree([]const u8, eqlStrings);
const IntTree = pov.Tree(u32, eqlInts);
const CaselessTree = pov.Tree([]const u8, std.ascii.eqlIgnoreCase);

fn eqlStrings(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

fn eqlInts(a: u32, b: u32) bool {
    return a == b;
}

/// A tree where every node has one child, labelled from `first` to `last`.
/// It is built at compile time, like the tree literals in the tests.
fn chain(comptime first: u32, comptime last: u32) IntTree {
    @setEvalBranchQuota(10_000);
    const result = comptime result: {
        var tree: IntTree = .{ .label = last };
        var label = last;
        while (label != first) {
            label = if (first < last) label - 1 else label + 1;
            const child = tree;
            tree = .{ .label = label, .children = &.{child} };
        }
        break :result tree;
    };
    return result;
}

fn sameLabels(comptime T: type, a: T, b: T) bool {
    return if (T == []const u8) std.mem.eql(u8, a, b) else a == b;
}

/// The order of the children of a node does not matter.
fn sameTrees(comptime T: type, a: anytype, b: @TypeOf(a)) bool {
    if (!sameLabels(T, a.label, b.label)) return false;
    if (a.children.len != b.children.len) return false;
    outer: for (a.children) |a_child| {
        for (b.children) |b_child| {
            if (sameTrees(T, a_child, b_child)) continue :outer;
        }
        return false;
    }
    return true;
}

fn printTree(comptime T: type, tree: anytype) void {
    std.debug.print(if (T == []const u8) "{s}" else "{any}", .{tree.label});
    if (tree.children.len == 0) return;
    for (tree.children, 0..) |child, i| {
        std.debug.print("{s}", .{if (i == 0) "(" else " "});
        printTree(T, child);
    }
    std.debug.print(")", .{});
}

fn expectEqualTrees(comptime T: type, expected: anytype, actual: @TypeOf(expected)) !void {
    if (sameTrees(T, expected, actual)) return;
    std.debug.print("expected ", .{});
    printTree(T, expected);
    std.debug.print(", found ", .{});
    printTree(T, actual);
    std.debug.print("\n", .{});
    return error.TestExpectedEqual;
}

fn fromPovTest(
    allocator: std.mem.Allocator,
    comptime T: type,
    tree: anytype,
    from: T,
    expected: @TypeOf(tree),
) !void {
    const actual = try tree.fromPov(allocator, from);
    defer actual.deinit(allocator);
    try expectEqualTrees(T, expected, actual);
}

fn pathToTest(
    allocator: std.mem.Allocator,
    comptime T: type,
    tree: anytype,
    from: T,
    to: T,
    expected: []const T,
) !void {
    const actual = try tree.pathTo(allocator, from, to);
    defer allocator.free(actual);
    try testing.expectEqualDeep(expected, actual);
}

// `checkAllAllocationFailures` cannot call a generic function.

fn fromPovStringsTest(
    allocator: std.mem.Allocator,
    tree: StringTree,
    from: []const u8,
    expected: StringTree,
) !void {
    return fromPovTest(allocator, []const u8, tree, from, expected);
}

fn pathToStringsTest(
    allocator: std.mem.Allocator,
    tree: StringTree,
    from: []const u8,
    to: []const u8,
    expected: []const []const u8,
) !void {
    return pathToTest(allocator, []const u8, tree, from, to, expected);
}

test "Results in the same tree if the input tree is a singleton" {
    const tree: StringTree = .{ .label = "x" };
    const expected: StringTree = .{ .label = "x" };
    try fromPovTest(testing.allocator, []const u8, tree, "x", expected);
}

test "Can reroot a tree with a parent and one sibling" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{ .label = "x" },
            .{ .label = "sibling" },
        },
    };
    const expected: StringTree = .{
        .label = "x",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{ .label = "sibling" },
                },
            },
        },
    };
    try fromPovTest(testing.allocator, []const u8, tree, "x", expected);
}

test "Can reroot a tree with a parent and many siblings" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{ .label = "a" },
            .{ .label = "x" },
            .{ .label = "b" },
            .{ .label = "c" },
        },
    };
    const expected: StringTree = .{
        .label = "x",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{ .label = "a" },
                    .{ .label = "b" },
                    .{ .label = "c" },
                },
            },
        },
    };
    try fromPovTest(testing.allocator, []const u8, tree, "x", expected);
}

test "Can reroot a tree with new root deeply nested in tree" {
    const tree: StringTree = .{
        .label = "level-0",
        .children = &.{
            .{
                .label = "level-1",
                .children = &.{
                    .{
                        .label = "level-2",
                        .children = &.{
                            .{
                                .label = "level-3",
                                .children = &.{
                                    .{ .label = "x" },
                                },
                            },
                        },
                    },
                },
            },
        },
    };
    const expected: StringTree = .{
        .label = "x",
        .children = &.{
            .{
                .label = "level-3",
                .children = &.{
                    .{
                        .label = "level-2",
                        .children = &.{
                            .{
                                .label = "level-1",
                                .children = &.{
                                    .{ .label = "level-0" },
                                },
                            },
                        },
                    },
                },
            },
        },
    };
    try fromPovTest(testing.allocator, []const u8, tree, "x", expected);
}

test "Moves children of the new root to same level as former parent" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{
                .label = "x",
                .children = &.{
                    .{ .label = "kid-0" },
                    .{ .label = "kid-1" },
                },
            },
        },
    };
    const expected: StringTree = .{
        .label = "x",
        .children = &.{
            .{ .label = "kid-0" },
            .{ .label = "kid-1" },
            .{ .label = "parent" },
        },
    };
    try fromPovTest(testing.allocator, []const u8, tree, "x", expected);
}

test "Can reroot a complex tree with cousins" {
    const tree: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{
                        .label = "x",
                        .children = &.{
                            .{ .label = "kid-0" },
                            .{ .label = "kid-1" },
                        },
                    },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
            .{
                .label = "uncle",
                .children = &.{
                    .{ .label = "cousin-0" },
                    .{ .label = "cousin-1" },
                },
            },
        },
    };
    const expected: StringTree = .{
        .label = "x",
        .children = &.{
            .{ .label = "kid-1" },
            .{ .label = "kid-0" },
            .{
                .label = "parent",
                .children = &.{
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                    .{
                        .label = "grandparent",
                        .children = &.{
                            .{
                                .label = "uncle",
                                .children = &.{
                                    .{ .label = "cousin-0" },
                                    .{ .label = "cousin-1" },
                                },
                            },
                        },
                    },
                },
            },
        },
    };
    try fromPovTest(testing.allocator, []const u8, tree, "x", expected);
}

test "Errors if target does not exist in a singleton tree" {
    const tree: StringTree = .{ .label = "x" };
    const actual = tree.fromPov(testing.allocator, "nonexistent");
    defer if (actual) |a| a.deinit(testing.allocator) else |_| {};
    try testing.expectError(error.NodeNotFound, actual);
}

test "Errors if target does not exist in a large tree" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{
                .label = "x",
                .children = &.{
                    .{ .label = "kid-0" },
                    .{ .label = "kid-1" },
                },
            },
            .{ .label = "sibling-0" },
            .{ .label = "sibling-1" },
        },
    };
    const actual = tree.fromPov(testing.allocator, "nonexistent");
    defer if (actual) |a| a.deinit(testing.allocator) else |_| {};
    try testing.expectError(error.NodeNotFound, actual);
}

test "Can find path to parent" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{ .label = "x" },
            .{ .label = "sibling" },
        },
    };
    const expected = [_][]const u8{ "x", "parent" };
    try pathToTest(testing.allocator, []const u8, tree, "x", "parent", &expected);
}

test "Can find path to sibling" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{ .label = "a" },
            .{ .label = "x" },
            .{ .label = "b" },
            .{ .label = "c" },
        },
    };
    const expected = [_][]const u8{ "x", "parent", "b" };
    try pathToTest(testing.allocator, []const u8, tree, "x", "b", &expected);
}

test "Can find path to cousin" {
    const tree: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{
                        .label = "x",
                        .children = &.{
                            .{ .label = "kid-0" },
                            .{ .label = "kid-1" },
                        },
                    },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
            .{
                .label = "uncle",
                .children = &.{
                    .{ .label = "cousin-0" },
                    .{ .label = "cousin-1" },
                },
            },
        },
    };
    const expected = [_][]const u8{ "x", "parent", "grandparent", "uncle", "cousin-1" };
    try pathToTest(testing.allocator, []const u8, tree, "x", "cousin-1", &expected);
}

test "Can find path not involving root" {
    const tree: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{ .label = "x" },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
        },
    };
    const expected = [_][]const u8{ "x", "parent", "sibling-1" };
    try pathToTest(testing.allocator, []const u8, tree, "x", "sibling-1", &expected);
}

test "Can find path from nodes other than x" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{ .label = "a" },
            .{ .label = "x" },
            .{ .label = "b" },
            .{ .label = "c" },
        },
    };
    const expected = [_][]const u8{ "a", "parent", "c" };
    try pathToTest(testing.allocator, []const u8, tree, "a", "c", &expected);
}

test "Errors if destination does not exist" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{
                .label = "x",
                .children = &.{
                    .{ .label = "kid-0" },
                    .{ .label = "kid-1" },
                },
            },
            .{ .label = "sibling-0" },
            .{ .label = "sibling-1" },
        },
    };
    const actual = tree.pathTo(testing.allocator, "x", "nonexistent");
    defer if (actual) |a| testing.allocator.free(a) else |_| {};
    try testing.expectError(error.NodeNotFound, actual);
}

test "Errors if source does not exist" {
    const tree: StringTree = .{
        .label = "parent",
        .children = &.{
            .{
                .label = "x",
                .children = &.{
                    .{ .label = "kid-0" },
                    .{ .label = "kid-1" },
                },
            },
            .{ .label = "sibling-0" },
            .{ .label = "sibling-1" },
        },
    };
    const actual = tree.pathTo(testing.allocator, "nonexistent", "x");
    defer if (actual) |a| testing.allocator.free(a) else |_| {};
    try testing.expectError(error.NodeNotFound, actual);
}

test "Results in a copy of the same tree if the target is already the root" {
    // The result is freed by the caller, even when nothing moved: returning the input itself would free memory that was never allocated.
    const tree: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{
                        .label = "x",
                        .children = &.{
                            .{ .label = "kid-0" },
                            .{ .label = "kid-1" },
                        },
                    },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
            .{
                .label = "uncle",
                .children = &.{
                    .{ .label = "cousin-0" },
                    .{ .label = "cousin-1" },
                },
            },
        },
    };
    const expected: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{
                        .label = "x",
                        .children = &.{
                            .{ .label = "kid-0" },
                            .{ .label = "kid-1" },
                        },
                    },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
            .{
                .label = "uncle",
                .children = &.{
                    .{ .label = "cousin-0" },
                    .{ .label = "cousin-1" },
                },
            },
        },
    };
    try fromPovTest(testing.allocator, []const u8, tree, "grandparent", expected);
}

test "Can reroot a tree with integer labels" {
    // The tree from the instructions: `Tree` is generic over the label type.
    const tree: IntTree = .{
        .label = 0,
        .children = &.{
            .{
                .label = 1,
                .children = &.{
                    .{ .label = 4 },
                    .{ .label = 5 },
                },
            },
            .{
                .label = 2,
                .children = &.{
                    .{ .label = 6 },
                    .{ .label = 7 },
                },
            },
            .{
                .label = 3,
                .children = &.{
                    .{ .label = 8 },
                    .{ .label = 9 },
                },
            },
        },
    };
    const expected: IntTree = .{
        .label = 6,
        .children = &.{
            .{
                .label = 2,
                .children = &.{
                    .{ .label = 7 },
                    .{
                        .label = 0,
                        .children = &.{
                            .{
                                .label = 1,
                                .children = &.{
                                    .{ .label = 4 },
                                    .{ .label = 5 },
                                },
                            },
                            .{
                                .label = 3,
                                .children = &.{
                                    .{ .label = 8 },
                                    .{ .label = 9 },
                                },
                            },
                        },
                    },
                },
            },
        },
    };
    try fromPovTest(testing.allocator, u32, tree, 6, expected);
}

test "Finds the target with the supplied equality function" {
    // Labels must be compared with `eql`, here ignoring case. The new root keeps the label found in the tree, not the one that was asked for.
    const tree: CaselessTree = .{
        .label = "Parent",
        .children = &.{
            .{ .label = "a" },
            .{
                .label = "x",
                .children = &.{
                    .{ .label = "Kid" },
                },
            },
            .{ .label = "B" },
        },
    };
    const expected: CaselessTree = .{
        .label = "x",
        .children = &.{
            .{ .label = "Kid" },
            .{
                .label = "Parent",
                .children = &.{
                    .{ .label = "a" },
                    .{ .label = "B" },
                },
            },
        },
    };
    try fromPovTest(testing.allocator, []const u8, tree, "X", expected);
}

test "Can reroot a very deep tree" {
    // A chain of 300 nodes: the path to the target cannot be kept in a small fixed-size buffer.
    const tree: IntTree = chain(0, 299);
    const expected: IntTree = chain(299, 0);
    try fromPovTest(testing.allocator, u32, tree, 299, expected);
}

test "Does not leak when running out of memory while rerooting" {
    // Every allocation is made to fail in turn: a half-built tree must be freed (`errdefer`) before the error is returned.
    const tree: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{
                        .label = "x",
                        .children = &.{
                            .{ .label = "kid-0" },
                            .{ .label = "kid-1" },
                        },
                    },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
            .{
                .label = "uncle",
                .children = &.{
                    .{ .label = "cousin-0" },
                    .{ .label = "cousin-1" },
                },
            },
        },
    };
    const expected: StringTree = .{
        .label = "x",
        .children = &.{
            .{ .label = "kid-0" },
            .{ .label = "kid-1" },
            .{
                .label = "parent",
                .children = &.{
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                    .{
                        .label = "grandparent",
                        .children = &.{
                            .{
                                .label = "uncle",
                                .children = &.{
                                    .{ .label = "cousin-0" },
                                    .{ .label = "cousin-1" },
                                },
                            },
                        },
                    },
                },
            },
        },
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        fromPovStringsTest,
        .{ tree, "x", expected },
    );
}

test "Can find path from a node to itself" {
    // The shortest path has a single node: it is not `from` followed by `to`, and has no turning point above both ends.
    const tree: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{
                        .label = "x",
                        .children = &.{
                            .{ .label = "kid-0" },
                            .{ .label = "kid-1" },
                        },
                    },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
            .{
                .label = "uncle",
                .children = &.{
                    .{ .label = "cousin-0" },
                    .{ .label = "cousin-1" },
                },
            },
        },
    };
    const expected = [_][]const u8{"x"};
    try pathToTest(testing.allocator, []const u8, tree, "x", "x", &expected);
}

test "Can find path from the root down to a leaf" {
    // The source is an ancestor of the destination, so the path only goes down: one root-to-node path is a prefix of the other.
    const tree: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{
                        .label = "x",
                        .children = &.{
                            .{ .label = "kid-0" },
                            .{ .label = "kid-1" },
                        },
                    },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
            .{
                .label = "uncle",
                .children = &.{
                    .{ .label = "cousin-0" },
                    .{ .label = "cousin-1" },
                },
            },
        },
    };
    const expected = [_][]const u8{ "grandparent", "parent", "x", "kid-1" };
    try pathToTest(testing.allocator, []const u8, tree, "grandparent", "kid-1", &expected);
}

test "Can find path in a tree with integer labels" {
    // The path from the instructions: `Tree` is generic over the label type.
    const tree: IntTree = .{
        .label = 0,
        .children = &.{
            .{
                .label = 1,
                .children = &.{
                    .{ .label = 4 },
                    .{ .label = 5 },
                },
            },
            .{
                .label = 2,
                .children = &.{
                    .{ .label = 6 },
                    .{ .label = 7 },
                },
            },
            .{
                .label = 3,
                .children = &.{
                    .{ .label = 8 },
                    .{ .label = 9 },
                },
            },
        },
    };
    const expected = [_]u32{ 6, 2, 0, 3, 9 };
    try pathToTest(testing.allocator, u32, tree, 6, 9, &expected);
}

test "Finds both ends of the path with the supplied equality function" {
    // Labels must be compared with `eql`, here ignoring case. The path holds the labels found in the tree, not the ones that were asked for.
    const tree: CaselessTree = .{
        .label = "Parent",
        .children = &.{
            .{ .label = "a" },
            .{
                .label = "x",
                .children = &.{
                    .{ .label = "Kid" },
                },
            },
            .{ .label = "B" },
        },
    };
    const expected = [_][]const u8{ "Kid", "x", "Parent", "B" };
    try pathToTest(testing.allocator, []const u8, tree, "KID", "b", &expected);
}

test "Can find path in a very deep tree" {
    // A chain of 300 nodes: neither the route to a node nor the result fits in a small fixed-size buffer.
    const tree: IntTree = chain(0, 299);
    const actual = try tree.pathTo(testing.allocator, 250, 20);
    defer testing.allocator.free(actual);
    try testing.expectEqual(231, actual.len);
    for (actual, 0..) |label, i| try testing.expectEqual(250 - i, label);
}

test "Does not leak when running out of memory while finding a path" {
    // Every allocation is made to fail in turn: whatever was allocated so far must be freed before the error is returned.
    const tree: StringTree = .{
        .label = "grandparent",
        .children = &.{
            .{
                .label = "parent",
                .children = &.{
                    .{
                        .label = "x",
                        .children = &.{
                            .{ .label = "kid-0" },
                            .{ .label = "kid-1" },
                        },
                    },
                    .{ .label = "sibling-0" },
                    .{ .label = "sibling-1" },
                },
            },
            .{
                .label = "uncle",
                .children = &.{
                    .{ .label = "cousin-0" },
                    .{ .label = "cousin-1" },
                },
            },
        },
    };
    const expected = [_][]const u8{ "kid-0", "x", "parent", "grandparent", "uncle", "cousin-1" };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        pathToStringsTest,
        .{ tree, "kid-0", "cousin-1", &expected },
    );
}
