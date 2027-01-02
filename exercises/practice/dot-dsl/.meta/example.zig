const std = @import("std");
const ascii = std.ascii;
const mem = std.mem;

pub const ParseError = error{
    InvalidGraph,
    InvalidNodeName,
    InvalidEdge,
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

/// An undirected edge between the two nodes that are named.
pub const Edge = struct {
    nodes: [2][]const u8,
    attrs: []const Attribute = &.{},
};

pub const Graph = struct {
    nodes: []const Node,
    edges: []const Edge,
    attrs: []const Attribute,
    arena: std.heap.ArenaAllocator,

    pub fn deinit(self: *Graph) void {
        self.arena.deinit();
    }
};

/// Parses the description of a graph.
/// The strings of the graph are slices of `text`.
/// Caller releases the graph with `deinit`.
pub fn parse(allocator: mem.Allocator, text: []const u8) ParseError!Graph {
    var arena: std.heap.ArenaAllocator = .init(allocator);
    errdefer arena.deinit();

    var parser: Parser = .{ .allocator = arena.allocator(), .tokens = .{ .text = text } };
    try parser.parseGraph();

    const nodes = try arena.allocator().alloc(Node, parser.nodes.items.len);
    for (nodes, parser.nodes.items) |*node, item| node.* = .{ .name = item.key, .attrs = item.attrs.items };
    const edges = try arena.allocator().alloc(Edge, parser.edges.items.len);
    for (edges, parser.edges.items) |*edge, item| edge.* = .{ .nodes = item.key, .attrs = item.attrs.items };

    return .{ .nodes = nodes, .edges = edges, .attrs = parser.attrs.items, .arena = arena };
}

const Token = union(enum) {
    /// A run of letters and digits.
    word: []const u8,
    /// The text between two double quotes.
    string: []const u8,
    /// `--`
    link,
    /// One of `{}[]=,;`.
    symbol: u8,
    invalid,
    end,
};

const Tokenizer = struct {
    text: []const u8,
    index: usize = 0,

    fn next(self: *Tokenizer) Token {
        self.skipSpaceAndComments();
        const rest = self.text[self.index..];
        if (rest.len == 0) return .end;

        const c = rest[0];
        if (ascii.isAlphanumeric(c)) {
            const len = for (rest, 0..) |r, i| {
                if (!ascii.isAlphanumeric(r)) break i;
            } else rest.len;
            self.index += len;
            return .{ .word = rest[0..len] };
        }
        if (c == '"') {
            const len = mem.indexOfScalarPos(u8, rest, 1, '"') orelse return .invalid;
            self.index += len + 1;
            return .{ .string = rest[1..len] };
        }
        if (mem.startsWith(u8, rest, "--")) {
            self.index += 2;
            return .link;
        }
        if (mem.indexOfScalar(u8, "{}[]=,;", c) == null) return .invalid;
        self.index += 1;
        return .{ .symbol = c };
    }

    fn skipSpaceAndComments(self: *Tokenizer) void {
        while (self.index < self.text.len) {
            const rest = self.text[self.index..];
            if (ascii.isWhitespace(rest[0])) {
                self.index += 1;
            } else if (rest[0] == '#' or mem.startsWith(u8, rest, "//")) {
                self.index += mem.indexOfScalar(u8, rest, '\n') orelse rest.len;
            } else break;
        }
    }
};

const Attributes = std.ArrayList(Attribute);

/// The attributes of a node or of an edge, while the graph is being built.
fn Entry(comptime Key: type) type {
    return struct {
        key: Key,
        attrs: Attributes = .empty,
    };
}

const Parser = struct {
    allocator: mem.Allocator,
    tokens: Tokenizer,
    nodes: std.ArrayList(Entry([]const u8)) = .empty,
    edges: std.ArrayList(Entry([2][]const u8)) = .empty,
    attrs: Attributes = .empty,

    fn parseGraph(self: *Parser) ParseError!void {
        switch (self.tokens.next()) {
            .word => |word| if (!mem.eql(u8, word, "graph")) return error.InvalidGraph,
            else => return error.InvalidGraph,
        }
        if (!self.acceptSymbol('{')) return error.InvalidGraph;

        while (true) {
            switch (self.tokens.next()) {
                .symbol => |symbol| switch (symbol) {
                    '}' => break,
                    '[' => {
                        try self.parseAttributes(&self.attrs);
                        if (!self.acceptSymbol(';')) return error.InvalidAttribute;
                    },
                    else => return error.InvalidNodeName,
                },
                .word => |name| try self.parseNodeOrEdges(name),
                .end => return error.InvalidGraph,
                else => return error.InvalidNodeName,
            }
        }
        if (self.tokens.next() != .end) return error.InvalidGraph;
    }

    /// Parses the rest of a statement that starts with the name of a node.
    fn parseNodeOrEdges(self: *Parser, first: []const u8) ParseError!void {
        var names: std.ArrayList([]const u8) = .empty;
        try names.append(self.allocator, first);
        var attrs: Attributes = .empty;

        while (true) {
            switch (self.tokens.next()) {
                .link => switch (self.tokens.next()) {
                    .word => |name| try names.append(self.allocator, name),
                    else => return error.InvalidEdge,
                },
                .symbol => |symbol| switch (symbol) {
                    ';' => break,
                    '[' => {
                        try self.parseAttributes(&attrs);
                        if (!self.acceptSymbol(';')) return error.InvalidAttribute;
                        break;
                    },
                    else => return error.InvalidEdge,
                },
                else => return error.InvalidEdge,
            }
        }

        // The attributes belong to the only node, or else to every edge.
        for (names.items) |name| {
            const node = try self.nodeEntry(name);
            if (names.items.len == 1) try self.setAll(&node.attrs, attrs.items);
        }
        for (names.items[1..], names.items[0 .. names.items.len - 1]) |name, previous| {
            const edge = try self.edgeEntry(previous, name);
            try self.setAll(&edge.attrs, attrs.items);
        }
    }

    /// Parses the rest of `[name=value, name=value]`.
    fn parseAttributes(self: *Parser, attrs: *Attributes) ParseError!void {
        while (true) {
            const name = switch (self.tokens.next()) {
                .word => |word| word,
                else => return error.InvalidAttribute,
            };
            if (!self.acceptSymbol('=')) return error.InvalidAttribute;
            const value: Value = switch (self.tokens.next()) {
                .string => |string| .{ .string = string },
                .word => |word| try wordValue(word),
                else => return error.InvalidAttribute,
            };
            try self.set(attrs, .{ .name = name, .value = value });

            switch (self.tokens.next()) {
                .symbol => |symbol| switch (symbol) {
                    ',' => {},
                    ']' => return,
                    else => return error.InvalidAttribute,
                },
                else => return error.InvalidAttribute,
            }
        }
    }

    fn wordValue(word: []const u8) ParseError!Value {
        if (mem.eql(u8, word, "true")) return .{ .boolean = true };
        if (mem.eql(u8, word, "false")) return .{ .boolean = false };
        for (word) |c| {
            if (!ascii.isDigit(c)) return .{ .string = word };
        }
        const integer = std.fmt.parseInt(i64, word, 10) catch return error.InvalidAttribute;
        return .{ .integer = integer };
    }

    fn acceptSymbol(self: *Parser, expected: u8) bool {
        return switch (self.tokens.next()) {
            .symbol => |symbol| symbol == expected,
            else => false,
        };
    }

    /// Finds or adds the node with the given name.
    fn nodeEntry(self: *Parser, name: []const u8) ParseError!*Entry([]const u8) {
        for (self.nodes.items) |*item| {
            if (mem.eql(u8, item.key, name)) return item;
        }
        try self.nodes.append(self.allocator, .{ .key = name });
        return &self.nodes.items[self.nodes.items.len - 1];
    }

    /// Finds or adds the edge between two nodes, whichever way round they are given.
    fn edgeEntry(self: *Parser, a: []const u8, b: []const u8) ParseError!*Entry([2][]const u8) {
        for (self.edges.items) |*item| {
            const x, const y = item.key;
            if (mem.eql(u8, x, a) and mem.eql(u8, y, b)) return item;
            if (mem.eql(u8, x, b) and mem.eql(u8, y, a)) return item;
        }
        try self.edges.append(self.allocator, .{ .key = .{ a, b } });
        return &self.edges.items[self.edges.items.len - 1];
    }

    fn setAll(self: *Parser, attrs: *Attributes, new: []const Attribute) ParseError!void {
        for (new) |attr| try self.set(attrs, attr);
    }

    /// Adds an attribute, replacing the one that has the same name.
    fn set(self: *Parser, attrs: *Attributes, new: Attribute) ParseError!void {
        for (attrs.items) |*attr| {
            if (mem.eql(u8, attr.name, new.name)) {
                attr.value = new.value;
                return;
            }
        }
        try attrs.append(self.allocator, new);
    }
};
