const std = @import("std");
const testing = std.testing;

const dot_dsl = @import("dot_dsl.zig");

const Attribute = dot_dsl.Attribute;
const Edge = dot_dsl.Edge;
const Graph = dot_dsl.Graph;
const Node = dot_dsl.Node;

const Expected = struct {
    nodes: []const Node = &.{},
    edges: []const Edge = &.{},
    attrs: []const Attribute = &.{},
};

/// Checks a graph, whatever the order of its nodes, edges and attributes.
fn expectGraph(expected: Expected, actual: Graph) !void {
    try testing.expectEqual(expected.nodes.len, actual.nodes.len);
    for (expected.nodes) |node| {
        const found = for (actual.nodes) |candidate| {
            if (std.mem.eql(u8, node.name, candidate.name)) break candidate;
        } else {
            std.debug.print("\nnode {s} is missing\n", .{node.name});
            return error.TestExpectedEqual;
        };
        try expectAttributes(node.attrs, found.attrs);
    }

    try testing.expectEqual(expected.edges.len, actual.edges.len);
    for (expected.edges) |edge| {
        const found = for (actual.edges) |candidate| {
            if (connects(candidate, edge.nodes[0], edge.nodes[1])) break candidate;
            if (connects(candidate, edge.nodes[1], edge.nodes[0])) break candidate;
        } else {
            std.debug.print("\nedge {s} -- {s} is missing\n", .{ edge.nodes[0], edge.nodes[1] });
            return error.TestExpectedEqual;
        };
        try expectAttributes(edge.attrs, found.attrs);
    }

    try expectAttributes(expected.attrs, actual.attrs);
}

fn connects(edge: Edge, first: []const u8, second: []const u8) bool {
    return std.mem.eql(u8, edge.nodes[0], first) and std.mem.eql(u8, edge.nodes[1], second);
}

fn expectAttributes(expected: []const Attribute, actual: []const Attribute) !void {
    try testing.expectEqual(expected.len, actual.len);
    for (expected) |attribute| {
        const found = for (actual) |candidate| {
            if (std.mem.eql(u8, attribute.name, candidate.name)) break candidate;
        } else {
            std.debug.print("\nattribute {s} is missing\n", .{attribute.name});
            return error.TestExpectedEqual;
        };
        try testing.expectEqualDeep(attribute.value, found.value);
    }
}

/// Runs `scenario` repeatedly, making its first allocation fail, then its second one, and so on,
/// until it completes without a failure.
/// Every failed run has to return `error.OutOfMemory` after freeing all the memory it allocated.
///
/// This is `testing.checkAllAllocationFailures`, except that resizing in place always fails, so that
/// every run makes the same allocations: the one of Zig 0.17.0 lacks that, and reports
/// `error.NondeterministicMemoryUsage` for code that grows an `ArrayList` or an arena.
fn expectNoLeaksOnAllocationFailure(comptime scenario: fn (std.mem.Allocator) anyerror!void) !void {
    var fail_index: usize = 0;
    while (true) : (fail_index += 1) {
        var failing: testing.FailingAllocator = .init(testing.allocator, .{
            .fail_index = fail_index,
            .resize_fail_index = 0,
        });
        if (scenario(failing.allocator())) {
            if (failing.has_induced_failure) return error.SwallowedOutOfMemoryError;
            return;
        } else |err| switch (err) {
            error.OutOfMemory => {},
            else => return err,
        }
        if (failing.allocated_bytes != failing.freed_bytes) {
            std.debug.print("\nleaked {d} bytes when allocation number {d} failed\n", .{
                failing.allocated_bytes - failing.freed_bytes,
                fail_index + 1,
            });
            return error.MemoryLeakDetected;
        }
    }
}

test "empty graph" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{}, graph);
}

test "graph with one node" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a;
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a" },
        },
    }, graph);
}

test "graph with one node with attribute" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [color=green];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a", .attrs = &.{
                .{ .name = "color", .value = .{ .string = "green" } },
            } },
        },
    }, graph);
}

test "graph with one edge" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a -- b;
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a" },
            .{ .name = "b" },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" } },
        },
    }, graph);
}

test "graph with one attribute" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    [foo=1];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .attrs = &.{
            .{ .name = "foo", .value = .{ .integer = 1 } },
        },
    }, graph);
}

test "graph with comments" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    // a C-like comment
        \\    # a shell-like comment
        \\    [foo=1];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .attrs = &.{
            .{ .name = "foo", .value = .{ .integer = 1 } },
        },
    }, graph);
}

test "graph with nodes, edges, and attributes" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    [foo=1];
        \\    [title="Testing Attrs"];
        \\    a [color=green];
        \\    b [label="Beta!"];
        \\    b -- c;
        \\    a -- b [color=blue];
        \\    [bar=true];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a", .attrs = &.{
                .{ .name = "color", .value = .{ .string = "green" } },
            } },
            .{ .name = "b", .attrs = &.{
                .{ .name = "label", .value = .{ .string = "Beta!" } },
            } },
            .{ .name = "c" },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" }, .attrs = &.{
                .{ .name = "color", .value = .{ .string = "blue" } },
            } },
            .{ .nodes = .{ "b", "c" } },
        },
        .attrs = &.{
            .{ .name = "foo", .value = .{ .integer = 1 } },
            .{ .name = "title", .value = .{ .string = "Testing Attrs" } },
            .{ .name = "bar", .value = .{ .boolean = true } },
        },
    }, graph);
}

test "multiple edges on one line" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a -- b -- c -- d [style=dotted];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a" },
            .{ .name = "b" },
            .{ .name = "c" },
            .{ .name = "d" },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" }, .attrs = &.{
                .{ .name = "style", .value = .{ .string = "dotted" } },
            } },
            .{ .nodes = .{ "b", "c" }, .attrs = &.{
                .{ .name = "style", .value = .{ .string = "dotted" } },
            } },
            .{ .nodes = .{ "c", "d" }, .attrs = &.{
                .{ .name = "style", .value = .{ .string = "dotted" } },
            } },
        },
    }, graph);
}

test "only 1 edge between nodes" {
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a -- b;
        \\    a -- b;
        \\    b -- a [color=blue];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a" },
            .{ .name = "b" },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" }, .attrs = &.{
                .{ .name = "color", .value = .{ .string = "blue" } },
            } },
        },
    }, graph);
}

test "malformed input" {
    try testing.expectError(error.InvalidGraph, dot_dsl.parse(testing.allocator,
        \\graphical {
        \\}
    ));
}

test "malformed edge" {
    try testing.expectError(error.InvalidEdge, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a --;
        \\}
    ));
}

test "malformed edge 2" {
    try testing.expectError(error.InvalidEdge, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a b;
        \\}
    ));
}

test "invalid edge type" {
    try testing.expectError(error.InvalidEdge, dot_dsl.parse(testing.allocator, "graph {\n    a == b;\n} "));
}

test "multiple edges missing a node" {
    try testing.expectError(error.InvalidEdge, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a -- b --;
        \\}
    ));
}

test "multiple edges missing a connector" {
    try testing.expectError(error.InvalidEdge, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a -- b c;
        \\}
    ));
}

test "empty attribute" {
    try testing.expectError(error.InvalidAttribute, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [];
        \\}
    ));
}

test "malformed attribute" {
    try testing.expectError(error.InvalidAttribute, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [name];
        \\}
    ));
}

test "empty attribute name" {
    try testing.expectError(error.InvalidAttribute, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [=value];
        \\}
    ));
}

test "non-alphanumeric node name" {
    try testing.expectError(error.InvalidNodeName, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    ? [key=value];
        \\}
    ));
}

test "several attributes in one list" {
    // An attribute list may hold several attributes, separated by commas.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    [rankdir=LR, dpi=96];
        \\    a [color=red, size=2, bold=true];
        \\    a -- b [color=blue, weight=3];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a", .attrs = &.{
                .{ .name = "color", .value = .{ .string = "red" } },
                .{ .name = "size", .value = .{ .integer = 2 } },
                .{ .name = "bold", .value = .{ .boolean = true } },
            } },
            .{ .name = "b" },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" }, .attrs = &.{
                .{ .name = "color", .value = .{ .string = "blue" } },
                .{ .name = "weight", .value = .{ .integer = 3 } },
            } },
        },
        .attrs = &.{
            .{ .name = "rankdir", .value = .{ .string = "LR" } },
            .{ .name = "dpi", .value = .{ .integer = 96 } },
        },
    }, graph);
}

test "attributes of a node accumulate" {
    // A node that is mentioned again keeps its attributes, and gains or updates those of the new statement: catches replacing the whole node, and listing an attribute twice.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [color=red];
        \\    a -- b;
        \\    a [shape=box];
        \\    a;
        \\    b [size=1];
        \\    a [color=blue];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a", .attrs = &.{
                .{ .name = "color", .value = .{ .string = "blue" } },
                .{ .name = "shape", .value = .{ .string = "box" } },
            } },
            .{ .name = "b", .attrs = &.{
                .{ .name = "size", .value = .{ .integer = 1 } },
            } },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" } },
        },
    }, graph);
}

test "attributes of an edge accumulate" {
    // The canonical cases only repeat an edge that has no attributes yet: catches replacing the attributes of the edge instead of merging them.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a -- b [color=red, weight=1];
        \\    b -- a [style=dotted];
        \\    a -- b;
        \\    a -- b [color=blue];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a" },
            .{ .name = "b" },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" }, .attrs = &.{
                .{ .name = "color", .value = .{ .string = "blue" } },
                .{ .name = "weight", .value = .{ .integer = 1 } },
                .{ .name = "style", .value = .{ .string = "dotted" } },
            } },
        },
    }, graph);
}

test "a graph attribute can be set again" {
    // Catches listing a graph attribute twice.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    [foo=1];
        \\    [bar=2];
        \\    [foo=three];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .attrs = &.{
            .{ .name = "foo", .value = .{ .string = "three" } },
            .{ .name = "bar", .value = .{ .integer = 2 } },
        },
    }, graph);
}

test "quoted values are always strings" {
    // Catches removing the quotes before deciding what kind of value it is, and rejecting an empty string.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [count="1"];
        \\    b [flag="true"];
        \\    c [label=""];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a", .attrs = &.{
                .{ .name = "count", .value = .{ .string = "1" } },
            } },
            .{ .name = "b", .attrs = &.{
                .{ .name = "flag", .value = .{ .string = "true" } },
            } },
            .{ .name = "c", .attrs = &.{
                .{ .name = "label", .value = .{ .string = "" } },
            } },
        },
    }, graph);
}

test "values that only look like integers or booleans" {
    // The largest i64 is an integer; a word that merely starts with digits, or with `true`, is a string.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    [big=9223372036854775807];
        \\    [zero=0];
        \\    [version=2a];
        \\    [answer=trueish];
        \\    [off=false];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .attrs = &.{
            .{ .name = "big", .value = .{ .integer = 9_223_372_036_854_775_807 } },
            .{ .name = "zero", .value = .{ .integer = 0 } },
            .{ .name = "version", .value = .{ .string = "2a" } },
            .{ .name = "answer", .value = .{ .string = "trueish" } },
            .{ .name = "off", .value = .{ .boolean = false } },
        },
    }, graph);
}

test "comment markers inside a string" {
    // Catches removing comments before looking for strings.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [url="http://example.com/#top"];
        \\    b [label="# 1"];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a", .attrs = &.{
                .{ .name = "url", .value = .{ .string = "http://example.com/#top" } },
            } },
            .{ .name = "b", .attrs = &.{
                .{ .name = "label", .value = .{ .string = "# 1" } },
            } },
        },
    }, graph);
}

test "punctuation inside a string" {
    // Catches splitting statements at `;`, attributes at `,` or `=`, and looking for `--` or `]` anywhere in a statement.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [label="x -- y; [z=1], done"];
        \\    [title="a=b"];
        \\}
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a", .attrs = &.{
                .{ .name = "label", .value = .{ .string = "x -- y; [z=1], done" } },
            } },
        },
        .attrs = &.{
            .{ .name = "title", .value = .{ .string = "a=b" } },
        },
    }, graph);
}

test "comments after statements" {
    // The canonical case only has comments on lines of their own.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph { // a graph
        \\    a -- b; // an edge
        \\    c; # a node
        \\    // d -- e;
        \\    #[foo=1];
        \\} # the end
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a" },
            .{ .name = "b" },
            .{ .name = "c" },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" } },
        },
    }, graph);
}

test "no whitespace" {
    // Whitespace between tokens is optional: catches splitting a statement at spaces.
    var graph = try dot_dsl.parse(testing.allocator, "graph{a--b--c[color=red,weight=2];d[size=1];[foo=bar];e;}");
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a" },
            .{ .name = "b" },
            .{ .name = "c" },
            .{ .name = "d", .attrs = &.{
                .{ .name = "size", .value = .{ .integer = 1 } },
            } },
            .{ .name = "e" },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" }, .attrs = &.{
                .{ .name = "color", .value = .{ .string = "red" } },
                .{ .name = "weight", .value = .{ .integer = 2 } },
            } },
            .{ .nodes = .{ "b", "c" }, .attrs = &.{
                .{ .name = "color", .value = .{ .string = "red" } },
                .{ .name = "weight", .value = .{ .integer = 2 } },
            } },
        },
        .attrs = &.{
            .{ .name = "foo", .value = .{ .string = "bar" } },
        },
    }, graph);
}

test "statements are not tied to lines" {
    // A statement ends at its semicolon, not at the end of the line.
    var graph = try dot_dsl.parse(testing.allocator,
        \\graph
        \\{
        \\    a
        \\        -- b
        \\        [ color = red ,
        \\          weight = 2 ]
        \\    ;
        \\    c ; d [ size = 1 ] ; [ foo = bar ] ;
        \\}
        \\
    );
    defer graph.deinit();
    try expectGraph(.{
        .nodes = &.{
            .{ .name = "a" },
            .{ .name = "b" },
            .{ .name = "c" },
            .{ .name = "d", .attrs = &.{
                .{ .name = "size", .value = .{ .integer = 1 } },
            } },
        },
        .edges = &.{
            .{ .nodes = .{ "a", "b" }, .attrs = &.{
                .{ .name = "color", .value = .{ .string = "red" } },
                .{ .name = "weight", .value = .{ .integer = 2 } },
            } },
        },
        .attrs = &.{
            .{ .name = "foo", .value = .{ .string = "bar" } },
        },
    }, graph);
}

test "empty text" {
    // Catches reading the first character or line without checking that there is one.
    try testing.expectError(error.InvalidGraph, dot_dsl.parse(testing.allocator, ""));
}

test "missing closing brace" {
    // Catches accepting the end of the text as the end of the graph.
    try testing.expectError(error.InvalidGraph, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a;
    ));
}

test "text after the closing brace" {
    // Catches ignoring whatever follows the graph.
    try testing.expectError(error.InvalidGraph, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a;
        \\}
        \\b;
    ));
}

test "attribute without a value" {
    // An unquoted value cannot be empty; an empty string is written `""`.
    try testing.expectError(error.InvalidAttribute, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [name=];
        \\}
    ));
}

test "attribute list that is not closed" {
    // Catches dropping the last character instead of checking for `]`.
    try testing.expectError(error.InvalidAttribute, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [color=red;
        \\}
    ));
}

test "string that is not closed" {
    // Catches searching for the closing quote without handling its absence.
    try testing.expectError(error.InvalidAttribute, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [label="oops];
        \\}
    ));
}

test "attributes without a separator" {
    // Catches skipping commas as if they were whitespace.
    try testing.expectError(error.InvalidAttribute, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    a [color=red size=2];
        \\}
    ));
}

test "no memory is leaked when an allocation fails" {
    // Every allocation in turn is made to fail: what was allocated before it must still be freed, exactly once.
    const scenario = struct {
        fn scenario(allocator: std.mem.Allocator) anyerror!void {
            var graph = try dot_dsl.parse(allocator,
                \\graph {
                \\    [title="Testing"];
                \\    a [color=green, size=1];
                \\    b [label="Beta!"];
                \\    b -- c -- d [style=dotted];
                \\    a -- b [color=blue];
                \\    c [bold=true];
                \\}
            );
            defer graph.deinit();
            try expectGraph(.{
                .nodes = &.{
                    .{ .name = "a", .attrs = &.{
                        .{ .name = "color", .value = .{ .string = "green" } },
                        .{ .name = "size", .value = .{ .integer = 1 } },
                    } },
                    .{ .name = "b", .attrs = &.{
                        .{ .name = "label", .value = .{ .string = "Beta!" } },
                    } },
                    .{ .name = "c", .attrs = &.{
                        .{ .name = "bold", .value = .{ .boolean = true } },
                    } },
                    .{ .name = "d" },
                },
                .edges = &.{
                    .{ .nodes = .{ "b", "c" }, .attrs = &.{
                        .{ .name = "style", .value = .{ .string = "dotted" } },
                    } },
                    .{ .nodes = .{ "c", "d" }, .attrs = &.{
                        .{ .name = "style", .value = .{ .string = "dotted" } },
                    } },
                    .{ .nodes = .{ "a", "b" }, .attrs = &.{
                        .{ .name = "color", .value = .{ .string = "blue" } },
                    } },
                },
                .attrs = &.{
                    .{ .name = "title", .value = .{ .string = "Testing" } },
                },
            }, graph);
        }
    }.scenario;
    try expectNoLeaksOnAllocationFailure(scenario);
}

test "no memory is leaked when the text is invalid" {
    // The graph is invalid after nodes, edges and attributes have been allocated: all of them must be freed.
    try testing.expectError(error.InvalidAttribute, dot_dsl.parse(testing.allocator,
        \\graph {
        \\    [foo=1];
        \\    a [color=green, size=1];
        \\    a -- b -- c [style=dotted];
        \\    d -- e [color=red, weight];
        \\}
    ));
}
