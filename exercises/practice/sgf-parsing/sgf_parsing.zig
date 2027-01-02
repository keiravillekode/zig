const std = @import("std");
const mem = std.mem;

pub const ParseError = error{
    /// The input does not start with `(`.
    TreeMissing,
    /// The `(` that opens a tree is not followed by `;`.
    TreeWithNoNodes,
    /// A property key has a lowercase letter.
    PropertyMustBeInUppercase,
    /// A property key is not followed by `[`.
    PropertiesWithoutDelimiter,
    /// The input ends before the `]` that closes a property value.
    UnclosedValue,
    /// The nodes and variations of a tree are not followed by `)`.
    UnclosedTree,
    /// The input continues after the `)` that closes the outermost tree.
    TrailingData,
};

pub const Property = struct {
    key: []const u8,
    values: []const []const u8,
};

pub const Node = struct {
    /// The properties of this node, in the order they appear in the input.
    properties: []const Property = &.{},
    /// The nodes that follow this node, one for each variation.
    children: []const Node = &.{},
};

pub const Tree = struct {
    // This struct, as well as its fields and methods, needs to be implemented.

    root: Node,

    /// Frees all memory owned by the tree.
    pub fn deinit(self: *Tree) void {
        _ = self;
        @compileError("please implement the deinit method");
    }
};

/// Parses `encoded`, which holds one tree in Smart Game Format.
/// The returned tree does not refer to `encoded`.
/// Caller owns the returned tree, and must call `deinit` on it.
pub fn parse(allocator: mem.Allocator, encoded: []const u8) (mem.Allocator.Error || ParseError)!Tree {
    _ = allocator;
    _ = encoded;
    @compileError("please implement the parse function");
}
