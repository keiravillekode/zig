const std = @import("std");
const ascii = std.ascii;
const mem = std.mem;

pub const Flags = struct {
    /// `-n`: prepend the line number and a colon to each matching line.
    line_numbers: bool = false,
    /// `-l`: output only the names of the files that contain a matching line.
    files_with_matches: bool = false,
    /// `-i`: match using a case-insensitive comparison.
    ignore_case: bool = false,
    /// `-v`: select the lines that fail to match.
    invert_match: bool = false,
    /// `-x`: a line matches only if the pattern matches the entire line.
    match_entire_line: bool = false,
};

fn matches(line: []const u8, pattern: []const u8, flags: Flags) bool {
    const found = if (flags.match_entire_line)
        if (flags.ignore_case) ascii.eqlIgnoreCase(line, pattern) else mem.eql(u8, line, pattern)
    else if (flags.ignore_case)
        ascii.findIgnoreCase(line, pattern) != null
    else
        mem.find(u8, line, pattern) != null;
    return found != flags.invert_match;
}

/// Searches each of the `files`, found in `dir`, for lines matching `pattern`.
/// Returns the selected lines, each terminated by a newline.
/// Caller owns the returned memory.
pub fn grep(
    allocator: mem.Allocator,
    io: std.Io,
    dir: std.Io.Dir,
    pattern: []const u8,
    flags: Flags,
    files: []const []const u8,
) ![]u8 {
    var output: std.Io.Writer.Allocating = .init(allocator);
    defer output.deinit();
    const writer = &output.writer;

    for (files) |file| {
        const contents = try dir.readFileAlloc(io, file, allocator, .unlimited);
        defer allocator.free(contents);

        if (contents.len == 0) continue;
        // The final line of a file need not be terminated by a newline.
        const text = if (contents[contents.len - 1] == '\n') contents[0 .. contents.len - 1] else contents;

        var line_number: usize = 0;
        var lines = mem.splitScalar(u8, text, '\n');
        while (lines.next()) |line| {
            line_number += 1;
            if (!matches(line, pattern, flags)) continue;

            if (flags.files_with_matches) {
                try writer.print("{s}\n", .{file});
                break;
            }
            if (files.len > 1) try writer.print("{s}:", .{file});
            if (flags.line_numbers) try writer.print("{d}:", .{line_number});
            try writer.print("{s}\n", .{line});
        }
    }
    return output.toOwnedSlice();
}
