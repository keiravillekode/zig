const std = @import("std");
const mem = std.mem;

pub const ParseError = error{
    /// The text is not of the form `graph { ... }`.
    InvalidGraph,
    /// A statement starts with something other than `[` or an alphanumeric node name.
    InvalidNodeName,
    /// A node name is followed by something other than `--`, `[` or `;`,
    /// or `--` is not followed by a node name.
    InvalidEdge,
    /// An attribute list is not of the form `[name=value, name=value]`.
    InvalidAttribute,
} || mem.Allocator.Error;

pub const Value = union(enum) {
    integer: i64,
    boolean: bool,
    string: []const u8,
};

pub const Attribute = struct {
    name: []const u8,
    value: Value,
};

pub const Node = struct {
    name: []const u8,
    attrs: []const Attribute = &.{},
};

/// An edge between the two nodes that are named.
/// An edge has no direction, so the names may be in either order.
pub const Edge = struct {
    nodes: [2][]const u8,
    attrs: []const Attribute = &.{},
};

/// The nodes, edges and attributes of a graph, each in any order.
/// You may add fields, for example to remember how to free the graph.
pub const Graph = struct {
    nodes: []const Node,
    edges: []const Edge,
    attrs: []const Attribute,

    /// Frees all the memory that `parse` allocated for this graph.
    pub fn deinit(self: *Graph) void {
        _ = self;
        @compileError("please implement the deinit method");
    }
};

/// Parses the description of a graph.
/// The names and strings of the graph may be slices of `text`, which outlives the graph.
/// Caller releases the graph with `deinit`.
pub fn parse(allocator: mem.Allocator, text: []const u8) ParseError!Graph {
    _ = allocator;
    _ = text;
    @compileError("please implement the parse function");
}
