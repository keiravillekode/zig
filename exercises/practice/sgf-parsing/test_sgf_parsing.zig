const std = @import("std");
const testing = std.testing;

const sgf_parsing = @import("sgf_parsing.zig");
const Node = sgf_parsing.Node;
const ParseError = sgf_parsing.ParseError;
const parse = sgf_parsing.parse;

fn expectNode(expected: Node, actual: Node) !void {
    try testing.expectEqual(expected.properties.len, actual.properties.len);
    for (expected.properties, actual.properties) |expected_property, actual_property| {
        try testing.expectEqualStrings(expected_property.key, actual_property.key);
        try testing.expectEqual(expected_property.values.len, actual_property.values.len);
        for (expected_property.values, actual_property.values) |expected_value, actual_value| {
            try testing.expectEqualStrings(expected_value, actual_value);
        }
    }
    try testing.expectEqual(expected.children.len, actual.children.len);
    for (expected.children, actual.children) |expected_child, actual_child| {
        try expectNode(expected_child, actual_child);
    }
}

fn testParse(allocator: std.mem.Allocator, encoded: []const u8, expected: Node) !void {
    var tree = try parse(allocator, encoded);
    defer tree.deinit();
    try expectNode(expected, tree.root);
}

/// Parses a copy of `encoded`, and overwrites the copy before it looks at the tree.
fn testParseOwned(encoded: []const u8, expected: Node) !void {
    const copy = try testing.allocator.dupe(u8, encoded);
    defer testing.allocator.free(copy);
    var tree = try parse(testing.allocator, copy);
    defer tree.deinit();
    @memset(copy, '?');
    try expectNode(expected, tree.root);
}

test "empty input" {
    try testing.expectError(ParseError.TreeMissing, parse(testing.allocator, ""));
}

test "tree with no nodes" {
    try testing.expectError(ParseError.TreeWithNoNodes, parse(testing.allocator, "()"));
}

test "node without tree" {
    try testing.expectError(ParseError.TreeMissing, parse(testing.allocator, ";"));
}

test "node without properties" {
    try testParse(testing.allocator, "(;)", .{});
}

test "single node tree" {
    try testParse(testing.allocator, "(;A[B])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"B"} },
    } });
}

test "multiple properties" {
    try testParse(testing.allocator, "(;A[b]C[d])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"b"} },
        .{ .key = "C", .values = &.{"d"} },
    } });
}

test "properties without delimiter" {
    try testing.expectError(ParseError.PropertiesWithoutDelimiter, parse(testing.allocator, "(;A)"));
}

test "all lowercase property" {
    try testing.expectError(ParseError.PropertyMustBeInUppercase, parse(testing.allocator, "(;a[b])"));
}

test "upper and lowercase property" {
    try testing.expectError(ParseError.PropertyMustBeInUppercase, parse(testing.allocator, "(;Aa[b])"));
}

test "two nodes" {
    try testParse(testing.allocator, "(;A[B];B[C])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"B"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "B", .values = &.{"C"} },
        } },
    } });
}

test "two child trees" {
    try testParse(testing.allocator, "(;A[B](;B[C])(;C[D]))", .{ .properties = &.{
        .{ .key = "A", .values = &.{"B"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "B", .values = &.{"C"} },
        } },
        .{ .properties = &.{
            .{ .key = "C", .values = &.{"D"} },
        } },
    } });
}

test "multiple property values" {
    try testParse(testing.allocator, "(;A[b][c][d])", .{ .properties = &.{
        .{ .key = "A", .values = &.{ "b", "c", "d" } },
    } });
}

test "within property values, whitespace characters such as tab are converted to spaces" {
    try testParse(testing.allocator, "(;A[hello\t\tworld])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"hello  world"} },
    } });
}

test "within property values, newlines remain as newlines" {
    try testParse(testing.allocator, "(;A[hello\n\nworld])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"hello\n\nworld"} },
    } });
}

test "escaped closing bracket within property value becomes just a closing bracket" {
    try testParse(testing.allocator, "(;A[\\]])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"]"} },
    } });
}

test "escaped backslash in property value becomes just a backslash" {
    try testParse(testing.allocator, "(;A[\\\\])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"\\"} },
    } });
}

test "opening bracket within property value doesn't need to be escaped" {
    try testParse(testing.allocator, "(;A[x[y\\]z][foo]B[bar];C[baz])", .{ .properties = &.{
        .{ .key = "A", .values = &.{ "x[y]z", "foo" } },
        .{ .key = "B", .values = &.{"bar"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "C", .values = &.{"baz"} },
        } },
    } });
}

test "semicolon in property value doesn't need to be escaped" {
    try testParse(testing.allocator, "(;A[a;b][foo]B[bar];C[baz])", .{ .properties = &.{
        .{ .key = "A", .values = &.{ "a;b", "foo" } },
        .{ .key = "B", .values = &.{"bar"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "C", .values = &.{"baz"} },
        } },
    } });
}

test "parentheses in property value don't need to be escaped" {
    try testParse(testing.allocator, "(;A[x(y)z][foo]B[bar];C[baz])", .{ .properties = &.{
        .{ .key = "A", .values = &.{ "x(y)z", "foo" } },
        .{ .key = "B", .values = &.{"bar"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "C", .values = &.{"baz"} },
        } },
    } });
}

test "escaped tab in property value is converted to space" {
    try testParse(testing.allocator, "(;A[hello\\\tworld])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"hello world"} },
    } });
}

test "escaped newline in property value is converted to nothing at all" {
    try testParse(testing.allocator, "(;A[hello\\\nworld])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"helloworld"} },
    } });
}

test "escaped t and n in property value are just letters, not whitespace" {
    try testParse(testing.allocator, "(;A[\\t = t and \\n = n])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"t = t and n = n"} },
    } });
}

test "mixing various kinds of whitespace and escaped characters in property value" {
    try testParse(testing.allocator, "(;A[\\]b\nc\\\nd\t\te\\\\ \\\n\\]])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"]b\ncd  e\\ ]"} },
    } });
}

test "keys with several letters, and a sequence of three nodes" {
    // Every canonical key is a single letter, and no canonical sequence has more than two nodes.
    // This catches solutions that read one character as the key,
    // and solutions that attach every later node to the root.
    try testParse(testing.allocator, "(;FF[4]C[root]SZ[19];B[aa];W[ab])", .{ .properties = &.{
        .{ .key = "FF", .values = &.{"4"} },
        .{ .key = "C", .values = &.{"root"} },
        .{ .key = "SZ", .values = &.{"19"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "B", .values = &.{"aa"} },
        }, .children = &.{
            .{ .properties = &.{
                .{ .key = "W", .values = &.{"ab"} },
            } },
        } },
    } });
}

test "variations that are sequences of nodes" {
    // This catches solutions that keep only the first node of each variation.
    try testParse(testing.allocator, "(;FF[4](;B[aa];W[ab])(;B[dd];W[ee]))", .{ .properties = &.{
        .{ .key = "FF", .values = &.{"4"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "B", .values = &.{"aa"} },
        }, .children = &.{
            .{ .properties = &.{
                .{ .key = "W", .values = &.{"ab"} },
            } },
        } },
        .{ .properties = &.{
            .{ .key = "B", .values = &.{"dd"} },
        }, .children = &.{
            .{ .properties = &.{
                .{ .key = "W", .values = &.{"ee"} },
            } },
        } },
    } });
}

test "variations within variations" {
    // The second child of the root comes after a nested tree has been closed.
    // This catches solutions that lose track of the enclosing tree.
    try testParse(testing.allocator, "(;A[a](;B[b];C[c](;D[d])(;E[e];F[f]))(;G[g]))", .{ .properties = &.{
        .{ .key = "A", .values = &.{"a"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "B", .values = &.{"b"} },
        }, .children = &.{
            .{ .properties = &.{
                .{ .key = "C", .values = &.{"c"} },
            }, .children = &.{
                .{ .properties = &.{
                    .{ .key = "D", .values = &.{"d"} },
                } },
                .{ .properties = &.{
                    .{ .key = "E", .values = &.{"e"} },
                }, .children = &.{
                    .{ .properties = &.{
                        .{ .key = "F", .values = &.{"f"} },
                    } },
                } },
            } },
        } },
        .{ .properties = &.{
            .{ .key = "G", .values = &.{"g"} },
        } },
    } });
}

test "empty property values" {
    // This catches solutions that skip a value of length zero, or that expect a character before the `]`.
    try testParse(testing.allocator, "(;A[][b][]C[])", .{ .properties = &.{
        .{ .key = "A", .values = &.{ "", "b", "" } },
        .{ .key = "C", .values = &.{""} },
    } });
}

test "within property values, other whitespace characters are converted to spaces" {
    // A vertical tab and a form feed, then an escaped vertical tab.
    // This catches solutions that convert only tabs.
    try testParse(testing.allocator, "(;A[a\x0bb\x0cc\\\x0bd])", .{ .properties = &.{
        .{ .key = "A", .values = &.{"a b c d"} },
    } });
}

test "tree does not refer to the input" {
    // The test overwrites the input before it looks at the tree.
    // This catches solutions whose keys or values are slices of the input.
    try testParseOwned("(;FF[4](;B[aa];W[ab])(;B[dd];W[ee]))", .{ .properties = &.{
        .{ .key = "FF", .values = &.{"4"} },
    }, .children = &.{
        .{ .properties = &.{
            .{ .key = "B", .values = &.{"aa"} },
        }, .children = &.{
            .{ .properties = &.{
                .{ .key = "W", .values = &.{"ab"} },
            } },
        } },
        .{ .properties = &.{
            .{ .key = "B", .values = &.{"dd"} },
        }, .children = &.{
            .{ .properties = &.{
                .{ .key = "W", .values = &.{"ee"} },
            } },
        } },
    } });
}

test "opening parenthesis only" {
    // The input is cut short here and in the next tests.
    // This catches solutions that read past the end of the input.
    try testing.expectError(ParseError.TreeWithNoNodes, parse(testing.allocator, "("));
}

test "input ends after a node" {
    try testing.expectError(ParseError.UnclosedTree, parse(testing.allocator, "(;"));
}

test "input ends after a key" {
    try testing.expectError(ParseError.PropertiesWithoutDelimiter, parse(testing.allocator, "(;AB"));
}

test "input ends within a value" {
    try testing.expectError(ParseError.UnclosedValue, parse(testing.allocator, "(;A[b];C[d"));
}

test "input ends after an escape character" {
    // This catches solutions that read the character after a `\` without checking that there is one.
    try testing.expectError(ParseError.UnclosedValue, parse(testing.allocator, "(;A[b\\"));
}

test "input ends before a variation is closed" {
    // The error is found after several nodes have been built.
    // This catches solutions that leak the nodes, keys or values they built before the error.
    try testing.expectError(ParseError.UnclosedTree, parse(testing.allocator, "(;A[b][c];D[e](;F[g])(;H[i];J[k]"));
}

test "lowercase property in a later variation" {
    // This catches solutions that leak what they built before the error,
    // and solutions that check only the first key.
    try testing.expectError(ParseError.PropertyMustBeInUppercase, parse(testing.allocator, "(;A[b][c];D[e](;F[g])(;H[i];j[k]))"));
}

test "variation with no nodes" {
    // This catches solutions that check for a missing node only in the outermost tree.
    try testing.expectError(ParseError.TreeWithNoNodes, parse(testing.allocator, "(;A[b](;C[d])())"));
}

test "data after the tree" {
    // This catches solutions that stop at the closing parenthesis and ignore the rest of the input.
    try testing.expectError(ParseError.TrailingData, parse(testing.allocator, "(;A[b]);C[d]"));
}

test "no memory is leaked when an allocation fails" {
    // This makes each allocation fail in turn, and expects `error.OutOfMemory` without a leak.
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testParse,
        .{ "(;FF[4]AB[aa][ab](;B[a\\]];W[ab])(;B[dd];W[ee]))", Node{ .properties = &.{
            .{ .key = "FF", .values = &.{"4"} },
            .{ .key = "AB", .values = &.{ "aa", "ab" } },
        }, .children = &.{
            .{ .properties = &.{
                .{ .key = "B", .values = &.{"a]"} },
            }, .children = &.{
                .{ .properties = &.{
                    .{ .key = "W", .values = &.{"ab"} },
                } },
            } },
            .{ .properties = &.{
                .{ .key = "B", .values = &.{"dd"} },
            }, .children = &.{
                .{ .properties = &.{
                    .{ .key = "W", .values = &.{"ee"} },
                } },
            } },
        } } },
    );
}
