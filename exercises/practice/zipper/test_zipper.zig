const std = @import("std");
const testing = std.testing;

const zipper = @import("zipper.zig");

const Tree = zipper.Tree;
const Zipper = zipper.Zipper;

/// A tree where every node has only a left child, with values from 0 to `depth`.
fn leftChain(comptime depth: i32) Tree(i32) {
    @setEvalBranchQuota(10_000);
    const result = comptime result: {
        var tree: Tree(i32) = .{ .value = depth };
        var value = depth;
        while (value > 0) {
            value -= 1;
            const child = tree;
            tree = .{ .value = value, .left = &child };
        }
        break :result tree;
    };
    return result;
}

fn expectEqualTrees(comptime T: type, expected: ?*const Tree(T), actual: ?*const Zipper(T).Node) anyerror!void {
    const expected_node = expected orelse return testing.expectEqual(null, actual);
    const actual_node = actual orelse return error.TestExpectedEqual;
    try testing.expectEqualDeep(expected_node.value, actual_node.value);
    try expectEqualTrees(T, expected_node.left, actual_node.left);
    try expectEqualTrees(T, expected_node.right, actual_node.right);
}

test "data is retained" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    }, root.toTree());
}

test "left, right and value" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try testing.expectEqual(3, root.left().?.right().?.value());
}

test "dead end" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try testing.expectEqual(null, root.left().?.left());
}

test "tree from deep focus" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    }, root.left().?.right().?.toTree());
}

test "traversing up from top" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try testing.expectEqual(null, root.up());
}

test "left, right, and up" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try testing.expectEqual(3, root.left().?.up().?.right().?.up().?.left().?.right().?.value());
}

test "test ability to descend multiple levels and return" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try testing.expectEqual(1, root.left().?.right().?.up().?.up().?.value());
}

test "set_value" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    const focus = root.left().?;
    focus.setValue(5);
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{
            .value = 5,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    }, focus.toTree());
}

test "set_value after traversing up" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    const focus = root.left().?.right().?.up().?;
    focus.setValue(5);
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{
            .value = 5,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    }, focus.toTree());
}

test "set_left with leaf" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    const focus = root.left().?;
    try focus.setLeft(&.{ .value = 5 });
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .left = &.{ .value = 5 },
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    }, focus.toTree());
}

test "set_right with null" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    const focus = root.left().?;
    try focus.setRight(null);
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{ .value = 2 },
        .right = &.{ .value = 4 },
    }, focus.toTree());
}

test "set_right with subtree" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try root.setRight(&.{
        .value = 6,
        .left = &.{ .value = 7 },
        .right = &.{ .value = 8 },
    });
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{
            .value = 6,
            .left = &.{ .value = 7 },
            .right = &.{ .value = 8 },
        },
    }, root.toTree());
}

test "set_value on deep focus" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    const focus = root.left().?.right().?;
    focus.setValue(5);
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 5 },
        },
        .right = &.{ .value = 4 },
    }, focus.toTree());
}

test "different paths to same zipper" {
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try testing.expectEqual(root.right().?, root.left().?.up().?.right().?);
}

test "dead end on the right" {
    // A leaf has no right child either: `right` is usually written separately from `left`.
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try testing.expectEqual(null, root.right().?.right());
}

test "set_left replaces a subtree with children" {
    // The old subtree has two nodes, and all of them must be freed: freeing only its root leaks the rest.
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try root.setLeft(&.{ .value = 5 });
    try expectEqualTrees(i32, &.{
        .value = 1,
        .left = &.{ .value = 5 },
        .right = &.{ .value = 4 },
    }, root.toTree());
}

test "set_left with null removes a subtree with children" {
    // Removing a subtree must free every node in it, not only its root.
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try root.setLeft(null);
    try expectEqualTrees(i32, &.{
        .value = 1,
        .right = &.{ .value = 4 },
    }, root.toTree());
}

test "up from a subtree added with set_left" {
    // The nodes of the new subtree must know their parents, including the node it hangs from.
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    const focus = root.left().?;
    try focus.setLeft(&.{
        .value = 5,
        .left = &.{ .value = 6 },
    });
    try testing.expectEqual(1, focus.left().?.left().?.up().?.up().?.up().?.value());
}

test "up from a subtree added with set_right" {
    // The nodes of the new subtree must know their parents, including the node it hangs from.
    const root = try Zipper(i32).fromTree(testing.allocator, &.{
        .value = 1,
        .left = &.{
            .value = 2,
            .right = &.{ .value = 3 },
        },
        .right = &.{ .value = 4 },
    });
    defer root.deinit();
    try root.setRight(&.{
        .value = 6,
        .left = &.{ .value = 7 },
        .right = &.{ .value = 8 },
    });
    try testing.expectEqual(1, root.right().?.right().?.up().?.up().?.value());
}

test "tree with string values" {
    // `Zipper` is generic over the type of the values.
    const root = try Zipper([]const u8).fromTree(testing.allocator, &.{
        .value = "alpha",
        .left = &.{
            .value = "b",
            .right = &.{ .value = "gamma" },
        },
        .right = &.{ .value = "delta" },
    });
    defer root.deinit();
    const focus = root.left().?;
    focus.setValue("beta");
    try focus.setLeft(&.{ .value = "epsilon" });
    try expectEqualTrees([]const u8, &.{
        .value = "alpha",
        .left = &.{
            .value = "beta",
            .left = &.{ .value = "epsilon" },
            .right = &.{ .value = "gamma" },
        },
        .right = &.{ .value = "delta" },
    }, focus.right().?.up().?.toTree());
}

test "value in a tree with string values" {
    // `Zipper` is generic over the type of the values.
    const root = try Zipper([]const u8).fromTree(testing.allocator, &.{
        .value = "alpha",
        .left = &.{
            .value = "b",
            .right = &.{ .value = "gamma" },
        },
        .right = &.{ .value = "delta" },
    });
    defer root.deinit();
    try testing.expectEqualStrings("gamma", root.left().?.right().?.value());
}

test "tree with floating-point values" {
    // `Zipper` is generic over the type of the values.
    const root = try Zipper(f64).fromTree(testing.allocator, &.{
        .value = 1.5,
        .right = &.{ .value = 4.0 },
    });
    defer root.deinit();
    var focus = root.right().?;
    focus.setValue(-0.25);
    focus = focus.up().?;
    try focus.setLeft(&.{ .value = 2.5 });
    try expectEqualTrees(f64, &.{
        .value = 1.5,
        .left = &.{ .value = 2.5 },
        .right = &.{ .value = -0.25 },
    }, focus.toTree());
}

test "very deep tree" {
    // A chain of 1001 nodes: the way back to the root cannot be kept in a small fixed-size buffer.
    const root = try Zipper(i32).fromTree(testing.allocator, &leftChain(1_000));
    defer root.deinit();
    var focus = root;
    for (0..1_000) |_| focus = focus.left().?;
    for (0..600) |_| focus = focus.up().?;
    try testing.expectEqual(400, focus.value());
}

test "does not leak or corrupt the tree when running out of memory" {
    // Every allocation is made to fail in turn. A half-built copy must be freed (`errdefer`), and the old subtree must stay in place until its replacement is complete: otherwise `deinit` frees it twice.
    const run = struct {
        fn run(allocator: std.mem.Allocator) anyerror!void {
            const root = try Zipper(i32).fromTree(allocator, &.{
                .value = 1,
                .left = &.{
                    .value = 2,
                    .right = &.{ .value = 3 },
                },
                .right = &.{ .value = 4 },
            });
            defer root.deinit();
            const focus = root.left().?;
            try focus.setRight(&.{
                .value = 5,
                .left = &.{ .value = 6 },
                .right = &.{ .value = 7 },
            });
            try expectEqualTrees(i32, &.{
                .value = 1,
                .left = &.{
                    .value = 2,
                    .right = &.{
                        .value = 5,
                        .left = &.{ .value = 6 },
                        .right = &.{ .value = 7 },
                    },
                },
                .right = &.{ .value = 4 },
            }, focus.toTree());
        }
    }.run;
    try testing.checkAllAllocationFailures(testing.allocator, run, .{});
}
