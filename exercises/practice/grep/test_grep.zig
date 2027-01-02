const std = @import("std");
const testing = std.testing;

const grep = @import("grep.zig").grep;
const Flags = @import("grep.zig").Flags;
const Dir = std.Io.Dir;
const io = testing.io;

const iliad =
    \\Achilles sing, O Goddess! Peleus' son;
    \\His wrath pernicious, who ten thousand woes
    \\Caused to Achaia's host, sent many a soul
    \\Illustrious into Ades premature,
    \\And Heroes gave (so stood the will of Jove)
    \\To dogs and to all ravening fowls a prey,
    \\When fierce dispute had separated once
    \\The noble Chief Achilles from the son
    \\Of Atreus, Agamemnon, King of men.
    \\
;

const midsummer_night =
    \\I do entreat your grace to pardon me.
    \\I know not by what power I am made bold,
    \\Nor how it may concern my modesty,
    \\In such a presence here to plead my thoughts;
    \\But I beseech your grace that I may know
    \\The worst that may befall me in this case,
    \\If I refuse to wed Demetrius.
    \\
;

const paradise_lost =
    \\Of Mans First Disobedience, and the Fruit
    \\Of that Forbidden Tree, whose mortal tast
    \\Brought Death into the World, and all our woe,
    \\With loss of Eden, till one greater Man
    \\Restore us, and regain the blissful Seat,
    \\Sing Heav'nly Muse, that on the secret top
    \\Of Oreb, or of Sinai, didst inspire
    \\That Shepherd, who first taught the chosen Seed
    \\
;

fn writeFiles(dir: Dir) !void {
    try dir.writeFile(io, .{ .sub_path = "iliad.txt", .data = iliad });
    try dir.writeFile(io, .{ .sub_path = "midsummer-night.txt", .data = midsummer_night });
    try dir.writeFile(io, .{ .sub_path = "paradise-lost.txt", .data = paradise_lost });
}

fn grepTestFn(
    allocator: std.mem.Allocator,
    dir: Dir,
    pattern: []const u8,
    flags: Flags,
    files: []const []const u8,
) anyerror!void {
    const actual = grep(allocator, io, dir, pattern, flags, files) catch |err| switch (err) {
        // A `std.Io.Writer.Allocating` reports allocation failure as `error.WriteFailed`.
        error.WriteFailed => return error.OutOfMemory,
        else => return err,
    };
    allocator.free(actual);
}

test "One file, one match, no flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "Of Atreus, Agamemnon, King of men.\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "Agamemnon", .{}, &.{"iliad.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, one match, print line numbers flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "2:Of that Forbidden Tree, whose mortal tast\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "Forbidden", .{ .line_numbers = true }, &.{"paradise-lost.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, one match, case-insensitive flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "Of that Forbidden Tree, whose mortal tast\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "FORBIDDEN", .{ .ignore_case = true }, &.{"paradise-lost.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, one match, print file names flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "paradise-lost.txt\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "Forbidden", .{ .files_with_matches = true }, &.{"paradise-lost.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, one match, match entire lines flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "With loss of Eden, till one greater Man\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "With loss of Eden, till one greater Man", .{ .match_entire_line = true }, &.{"paradise-lost.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, one match, multiple flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "9:Of Atreus, Agamemnon, King of men.\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "OF ATREUS, Agamemnon, KIng of MEN.", .{ .line_numbers = true, .ignore_case = true, .match_entire_line = true }, &.{"iliad.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, several matches, no flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "Nor how it may concern my modesty,\n" ++
        "But I beseech your grace that I may know\n" ++
        "The worst that may befall me in this case,\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "may", .{}, &.{"midsummer-night.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, several matches, print line numbers flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "3:Nor how it may concern my modesty,\n" ++
        "5:But I beseech your grace that I may know\n" ++
        "6:The worst that may befall me in this case,\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "may", .{ .line_numbers = true }, &.{"midsummer-night.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, several matches, match entire lines flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "";
    const actual = try grep(testing.allocator, io, tmp.dir, "may", .{ .match_entire_line = true }, &.{"midsummer-night.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, several matches, case-insensitive flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "Achilles sing, O Goddess! Peleus' son;\n" ++
        "The noble Chief Achilles from the son\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "ACHILLES", .{ .ignore_case = true }, &.{"iliad.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, several matches, inverted flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "Brought Death into the World, and all our woe,\n" ++
        "With loss of Eden, till one greater Man\n" ++
        "Restore us, and regain the blissful Seat,\n" ++
        "Sing Heav'nly Muse, that on the secret top\n" ++
        "That Shepherd, who first taught the chosen Seed\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "Of", .{ .invert_match = true }, &.{"paradise-lost.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, no matches, various flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "";
    const actual = try grep(testing.allocator, io, tmp.dir, "Gandalf", .{ .line_numbers = true, .files_with_matches = true, .match_entire_line = true, .ignore_case = true }, &.{"iliad.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, one match, file flag takes precedence over line flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "iliad.txt\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "ten", .{ .line_numbers = true, .files_with_matches = true }, &.{"iliad.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "One file, several matches, inverted and match entire lines flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "Achilles sing, O Goddess! Peleus' son;\n" ++
        "His wrath pernicious, who ten thousand woes\n" ++
        "Caused to Achaia's host, sent many a soul\n" ++
        "And Heroes gave (so stood the will of Jove)\n" ++
        "To dogs and to all ravening fowls a prey,\n" ++
        "When fierce dispute had separated once\n" ++
        "The noble Chief Achilles from the son\n" ++
        "Of Atreus, Agamemnon, King of men.\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "Illustrious into Ades premature,", .{ .match_entire_line = true, .invert_match = true }, &.{"iliad.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, one match, no flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "iliad.txt:Of Atreus, Agamemnon, King of men.\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "Agamemnon", .{}, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, several matches, no flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "midsummer-night.txt:Nor how it may concern my modesty,\n" ++
        "midsummer-night.txt:But I beseech your grace that I may know\n" ++
        "midsummer-night.txt:The worst that may befall me in this case,\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "may", .{}, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, several matches, print line numbers flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "midsummer-night.txt:5:But I beseech your grace that I may know\n" ++
        "midsummer-night.txt:6:The worst that may befall me in this case,\n" ++
        "paradise-lost.txt:2:Of that Forbidden Tree, whose mortal tast\n" ++
        "paradise-lost.txt:6:Sing Heav'nly Muse, that on the secret top\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "that", .{ .line_numbers = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, several matches, print file names flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "iliad.txt\n" ++
        "paradise-lost.txt\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "who", .{ .files_with_matches = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, several matches, case-insensitive flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "iliad.txt:Caused to Achaia's host, sent many a soul\n" ++
        "iliad.txt:Illustrious into Ades premature,\n" ++
        "iliad.txt:And Heroes gave (so stood the will of Jove)\n" ++
        "iliad.txt:To dogs and to all ravening fowls a prey,\n" ++
        "midsummer-night.txt:I do entreat your grace to pardon me.\n" ++
        "midsummer-night.txt:In such a presence here to plead my thoughts;\n" ++
        "midsummer-night.txt:If I refuse to wed Demetrius.\n" ++
        "paradise-lost.txt:Brought Death into the World, and all our woe,\n" ++
        "paradise-lost.txt:Restore us, and regain the blissful Seat,\n" ++
        "paradise-lost.txt:Sing Heav'nly Muse, that on the secret top\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "TO", .{ .ignore_case = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, several matches, inverted flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "iliad.txt:Achilles sing, O Goddess! Peleus' son;\n" ++
        "iliad.txt:The noble Chief Achilles from the son\n" ++
        "midsummer-night.txt:If I refuse to wed Demetrius.\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "a", .{ .invert_match = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, one match, match entire lines flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "midsummer-night.txt:But I beseech your grace that I may know\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "But I beseech your grace that I may know", .{ .match_entire_line = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, one match, multiple flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "paradise-lost.txt:4:With loss of Eden, till one greater Man\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "WITH LOSS OF EDEN, TILL ONE GREATER MAN", .{ .line_numbers = true, .ignore_case = true, .match_entire_line = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, no matches, various flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "";
    const actual = try grep(testing.allocator, io, tmp.dir, "Frodo", .{ .line_numbers = true, .files_with_matches = true, .match_entire_line = true, .ignore_case = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, several matches, file flag takes precedence over line number flag" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "iliad.txt\n" ++
        "paradise-lost.txt\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "who", .{ .line_numbers = true, .files_with_matches = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Multiple files, several matches, inverted and match entire lines flags" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    const expected =
        "iliad.txt:Achilles sing, O Goddess! Peleus' son;\n" ++
        "iliad.txt:His wrath pernicious, who ten thousand woes\n" ++
        "iliad.txt:Caused to Achaia's host, sent many a soul\n" ++
        "iliad.txt:And Heroes gave (so stood the will of Jove)\n" ++
        "iliad.txt:To dogs and to all ravening fowls a prey,\n" ++
        "iliad.txt:When fierce dispute had separated once\n" ++
        "iliad.txt:The noble Chief Achilles from the son\n" ++
        "iliad.txt:Of Atreus, Agamemnon, King of men.\n" ++
        "midsummer-night.txt:I do entreat your grace to pardon me.\n" ++
        "midsummer-night.txt:I know not by what power I am made bold,\n" ++
        "midsummer-night.txt:Nor how it may concern my modesty,\n" ++
        "midsummer-night.txt:In such a presence here to plead my thoughts;\n" ++
        "midsummer-night.txt:But I beseech your grace that I may know\n" ++
        "midsummer-night.txt:The worst that may befall me in this case,\n" ++
        "midsummer-night.txt:If I refuse to wed Demetrius.\n" ++
        "paradise-lost.txt:Of Mans First Disobedience, and the Fruit\n" ++
        "paradise-lost.txt:Of that Forbidden Tree, whose mortal tast\n" ++
        "paradise-lost.txt:Brought Death into the World, and all our woe,\n" ++
        "paradise-lost.txt:With loss of Eden, till one greater Man\n" ++
        "paradise-lost.txt:Restore us, and regain the blissful Seat,\n" ++
        "paradise-lost.txt:Sing Heav'nly Muse, that on the secret top\n" ++
        "paradise-lost.txt:Of Oreb, or of Sinai, didst inspire\n" ++
        "paradise-lost.txt:That Shepherd, who first taught the chosen Seed\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "Illustrious into Ades premature,", .{ .match_entire_line = true, .invert_match = true }, &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Last line without a trailing newline is still searched" {
    // Catches solutions that only see lines terminated by a newline.
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    try tmp.dir.writeFile(io, .{ .sub_path = "no-newline.txt", .data = "the beginning\nthe end" });
    const expected =
        "2:the end\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "end", .{ .line_numbers = true }, &.{"no-newline.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Empty lines are lines too" {
    // Catches solutions that skip empty lines while tokenizing (for example with
    // `std.mem.tokenizeScalar`), which loses lines and shifts the line numbers.
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    try tmp.dir.writeFile(io, .{ .sub_path = "gaps.txt", .data = "one\n\nthree\n\n\nsix\n" });
    const expected =
        "2:\n" ++
        "4:\n" ++
        "5:\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "", .{ .line_numbers = true, .match_entire_line = true }, &.{"gaps.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Empty file has no lines" {
    // Catches solutions that report one (empty) line for an empty file.
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    try tmp.dir.writeFile(io, .{ .sub_path = "empty.txt", .data = "" });
    const expected =
        "iliad.txt:Achilles sing, O Goddess! Peleus' son;\n" ++
        "iliad.txt:His wrath pernicious, who ten thousand woes\n" ++
        "iliad.txt:Caused to Achaia's host, sent many a soul\n" ++
        "iliad.txt:Illustrious into Ades premature,\n" ++
        "iliad.txt:And Heroes gave (so stood the will of Jove)\n" ++
        "iliad.txt:To dogs and to all ravening fowls a prey,\n" ++
        "iliad.txt:When fierce dispute had separated once\n" ++
        "iliad.txt:The noble Chief Achilles from the son\n" ++
        "iliad.txt:Of Atreus, Agamemnon, King of men.\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "anything", .{ .invert_match = true }, &.{ "empty.txt", "iliad.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Line numbers can have several digits" {
    // Catches solutions that format the line number as a single digit character.
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    try tmp.dir.writeFile(io, .{ .sub_path = "numbers.txt", .data = "a0\na1\na2\na3\na4\na5\na6\na7\na8\na9\nb0\nb1\nb2\n" });
    const expected =
        "2:a1\n" ++
        "12:b1\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "1", .{ .line_numbers = true }, &.{"numbers.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Lines can be very long" {
    // Catches solutions that read lines into a fixed-size buffer: they either fail
    // on the 20 000 byte line or split it, which shifts the line numbers.
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    try tmp.dir.writeFile(io, .{ .sub_path = "haystack.txt", .data = @as([20000]u8, @splat('x')) ++ "\nthe needle\n" });
    const expected =
        "2:the needle\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "needle", .{ .line_numbers = true }, &.{"haystack.txt"});
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Inverted print file names flag lists files with a non-matching line" {
    // Catches solutions that apply `-l` before `-v`, or that list a file once per
    // selected line. Every line of all-of.txt contains the pattern.
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    try tmp.dir.writeFile(io, .{ .sub_path = "all-of.txt", .data = "Of mice\nOf men\n" });
    const expected =
        "paradise-lost.txt\n" ++
        "iliad.txt\n";
    const actual = try grep(testing.allocator, io, tmp.dir, "Of", .{ .files_with_matches = true, .invert_match = true }, &.{ "all-of.txt", "paradise-lost.txt", "iliad.txt" });
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "Missing file is an error" {
    // The error from opening the file should be passed on to the caller, and the
    // output collected from the earlier files must not be leaked.
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    try testing.expectError(error.FileNotFound, grep(testing.allocator, io, tmp.dir, "Agamemnon", .{}, &.{ "iliad.txt", "odyssey.txt" }));
}

test "No memory is leaked when an allocation fails" {
    // Fails every allocation in turn. Catches solutions that leak the contents of
    // a file or the output collected so far when a later allocation fails.
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    try writeFiles(tmp.dir);
    try testing.checkAllAllocationFailures(
        testing.allocator,
        grepTestFn,
        .{ tmp.dir, "that", @as(Flags, .{ .line_numbers = true }), &.{ "iliad.txt", "midsummer-night.txt", "paradise-lost.txt" } },
    );
}
