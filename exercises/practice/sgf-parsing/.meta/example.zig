const std = @import("std");
const ascii = std.ascii;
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
    root: Node,
    /// Owns every slice that is reachable from `root`.
    arena: std.heap.ArenaAllocator,

    /// Frees all memory owned by the tree.
    pub fn deinit(self: *Tree) void {
        self.arena.deinit();
        self.* = undefined;
    }
};

/// Parses `encoded`, which holds one tree in Smart Game Format.
/// The returned tree does not refer to `encoded`.
/// Caller owns the returned tree, and must call `deinit` on it.
pub fn parse(allocator: mem.Allocator, encoded: []const u8) (mem.Allocator.Error || ParseError)!Tree {
    var arena = std.heap.ArenaAllocator.init(allocator);
    errdefer arena.deinit();

    var parser: Parser = .{ .allocator = arena.allocator(), .input = encoded };
    const root = try parser.tree();
    if (parser.position != encoded.len) return ParseError.TrailingData;

    return .{ .root = root, .arena = arena };
}

/// A recursive descent parser.
/// It allocates from an arena, so it never has to free what it has built so far.
const Parser = struct {
    const Error = mem.Allocator.Error || ParseError;

    allocator: mem.Allocator,
    input: []const u8,
    position: usize = 0,

    fn peek(self: *const Parser) ?u8 {
        return if (self.position < self.input.len) self.input[self.position] else null;
    }

    fn next(self: *Parser) ?u8 {
        const char = self.peek() orelse return null;
        self.position += 1;
        return char;
    }

    /// Consumes the next character if it is `char`.
    fn accept(self: *Parser, char: u8) bool {
        if (self.peek() != char) return false;
        self.position += 1;
        return true;
    }

    /// Parses `(`, a sequence of nodes and its variations, and `)`.
    /// Returns the first node of the sequence.
    fn tree(self: *Parser) Error!Node {
        if (!self.accept('(')) return ParseError.TreeMissing;
        if (self.peek() != ';') return ParseError.TreeWithNoNodes;
        const first = try self.node();
        if (!self.accept(')')) return ParseError.UnclosedTree;
        return first;
    }

    /// Parses `;`, the properties of a node, and everything below the node:
    /// either the next node of the sequence, or the variations that end the sequence.
    fn node(self: *Parser) Error!Node {
        std.debug.assert(self.accept(';'));
        const properties = try self.propertyList();

        var children: std.ArrayList(Node) = .empty;
        if (self.peek() == ';') {
            try children.append(self.allocator, try self.node());
        } else {
            while (self.peek() == '(') {
                try children.append(self.allocator, try self.tree());
            }
        }

        return .{
            .properties = properties,
            .children = try children.toOwnedSlice(self.allocator),
        };
    }

    fn propertyList(self: *Parser) Error![]const Property {
        var properties: std.ArrayList(Property) = .empty;
        while (ascii.isAlphabetic(self.peek() orelse 0)) {
            try properties.append(self.allocator, try self.property());
        }
        return properties.toOwnedSlice(self.allocator);
    }

    /// Parses a key and the values that follow it.
    fn property(self: *Parser) Error!Property {
        const start = self.position;
        while (ascii.isAlphabetic(self.peek() orelse 0)) self.position += 1;
        const key = self.input[start..self.position];

        if (mem.indexOfAny(u8, key, "abcdefghijklmnopqrstuvwxyz") != null) {
            return ParseError.PropertyMustBeInUppercase;
        }
        if (self.peek() != '[') return ParseError.PropertiesWithoutDelimiter;

        var values: std.ArrayList([]const u8) = .empty;
        while (self.accept('[')) {
            try values.append(self.allocator, try self.value());
        }

        return .{
            .key = try self.allocator.dupe(u8, key),
            .values = try values.toOwnedSlice(self.allocator),
        };
    }

    /// Parses the text of a value and the `]` that closes it.
    fn value(self: *Parser) Error![]const u8 {
        var text: std.ArrayList(u8) = .empty;
        while (true) {
            const char = self.next() orelse return ParseError.UnclosedValue;
            switch (char) {
                ']' => break,
                '\\' => {
                    const escaped = self.next() orelse return ParseError.UnclosedValue;
                    if (escaped != '\n') try text.append(self.allocator, plain(escaped));
                },
                else => try text.append(self.allocator, plain(char)),
            }
        }
        return text.toOwnedSlice(self.allocator);
    }

    /// Whitespace other than a newline becomes a space.
    fn plain(char: u8) u8 {
        return if (ascii.isWhitespace(char) and char != '\n') ' ' else char;
    }
};
