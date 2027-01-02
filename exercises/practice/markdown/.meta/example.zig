const std = @import("std");
const mem = std.mem;

/// Converts Markdown to HTML. Caller owns the returned memory.
pub fn parse(allocator: mem.Allocator, markdown: []const u8) mem.Allocator.Error![]u8 {
    var html: std.ArrayList(u8) = .empty;
    errdefer html.deinit(allocator);

    var in_list = false;
    var lines = mem.splitScalar(u8, markdown, '\n');
    while (lines.next()) |line| {
        if (line.len == 0) continue;

        const block: Block = .parse(line);
        const is_list_item = mem.eql(u8, block.tag, "li");
        if (is_list_item and !in_list) try html.appendSlice(allocator, "<ul>");
        if (!is_list_item and in_list) try html.appendSlice(allocator, "</ul>");
        in_list = is_list_item;

        try html.print(allocator, "<{s}>", .{block.tag});
        try appendInline(&html, allocator, block.text);
        try html.print(allocator, "</{s}>", .{block.tag});
    }
    if (in_list) try html.appendSlice(allocator, "</ul>");

    return html.toOwnedSlice(allocator);
}

/// A line of Markdown: the HTML element it becomes, and the text inside it.
const Block = struct {
    tag: []const u8,
    text: []const u8,

    const heading_tags = [_][]const u8{ "h1", "h2", "h3", "h4", "h5", "h6" };

    fn parse(line: []const u8) Block {
        if (mem.startsWith(u8, line, "* ")) {
            return .{ .tag = "li", .text = line[2..] };
        }
        // A heading is one to six `#` characters, followed by a space.
        const level = mem.indexOfNone(u8, line, "#") orelse line.len;
        if (1 <= level and level <= heading_tags.len and mem.startsWith(u8, line[level..], " ")) {
            return .{ .tag = heading_tags[level - 1], .text = line[level + 1 ..] };
        }
        return .{ .tag = "p", .text = line };
    }
};

/// Text between a pair of matching delimiters, and the HTML element it becomes.
const Emphasis = struct {
    delimiter: []const u8,
    tag: []const u8,

    /// In order of precedence, so that `__` is not read as two `_`.
    const kinds = [_]Emphasis{
        .{ .delimiter = "__", .tag = "strong" },
        .{ .delimiter = "_", .tag = "em" },
    };
};

const Span = struct {
    tag: []const u8,
    /// Index of the opening delimiter.
    start: usize,
    content: []const u8,
    /// Index just past the closing delimiter.
    end: usize,
};

/// Finds the first emphasized span in `text`.
/// A delimiter without a matching closing delimiter is ordinary text, and so
/// is a pair of delimiters with nothing in between.
fn findSpan(text: []const u8) ?Span {
    var search_from: usize = 0;
    while (mem.indexOfScalarPos(u8, text, search_from, '_')) |start| : (search_from = start + 1) {
        for (Emphasis.kinds) |kind| {
            if (!mem.startsWith(u8, text[start..], kind.delimiter)) continue;
            const content_start = start + kind.delimiter.len;
            const content_end = mem.indexOfPos(u8, text, content_start + 1, kind.delimiter) orelse continue;
            return .{
                .tag = kind.tag,
                .start = start,
                .content = text[content_start..content_end],
                .end = content_end + kind.delimiter.len,
            };
        }
    }
    return null;
}

/// Appends `text` to `html`, converting `__bold__` and `_italic_` spans.
fn appendInline(html: *std.ArrayList(u8), allocator: mem.Allocator, text: []const u8) mem.Allocator.Error!void {
    var rest = text;
    while (findSpan(rest)) |span| {
        try html.appendSlice(allocator, rest[0..span.start]);
        try html.print(allocator, "<{s}>", .{span.tag});
        try appendInline(html, allocator, span.content);
        try html.print(allocator, "</{s}>", .{span.tag});
        rest = rest[span.end..];
    }
    try html.appendSlice(allocator, rest);
}
