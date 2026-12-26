const std = @import("std");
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
    _ = allocator;
    _ = io;
    _ = dir;
    _ = pattern;
    _ = flags;
    _ = files;
    @compileError("please implement the grep function");
}
