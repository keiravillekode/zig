from lib import zstr, is_error

IMPORT_SELF = False

# The canonical data asks each track to create these three files before the
# tests run. Every test gets its own temporary directory holding them.
FILES = {
    "iliad.txt": [
        "Achilles sing, O Goddess! Peleus' son;",
        "His wrath pernicious, who ten thousand woes",
        "Caused to Achaia's host, sent many a soul",
        "Illustrious into Ades premature,",
        "And Heroes gave (so stood the will of Jove)",
        "To dogs and to all ravening fowls a prey,",
        "When fierce dispute had separated once",
        "The noble Chief Achilles from the son",
        "Of Atreus, Agamemnon, King of men.",
    ],
    "midsummer-night.txt": [
        "I do entreat your grace to pardon me.",
        "I know not by what power I am made bold,",
        "Nor how it may concern my modesty,",
        "In such a presence here to plead my thoughts;",
        "But I beseech your grace that I may know",
        "The worst that may befall me in this case,",
        "If I refuse to wed Demetrius.",
    ],
    "paradise-lost.txt": [
        "Of Mans First Disobedience, and the Fruit",
        "Of that Forbidden Tree, whose mortal tast",
        "Brought Death into the World, and all our woe,",
        "With loss of Eden, till one greater Man",
        "Restore us, and regain the blissful Seat,",
        "Sing Heav'nly Muse, that on the secret top",
        "Of Oreb, or of Sinai, didst inspire",
        "That Shepherd, who first taught the chosen Seed",
    ],
}

FLAGS = {
    "-n": "line_numbers",
    "-l": "files_with_matches",
    "-i": "ignore_case",
    "-v": "invert_match",
    "-x": "match_entire_line",
}


def _const_name(file):
    return file.removesuffix(".txt").replace("-", "_")


def _lines(lines):
    """Newline-terminated lines as a concatenation, one source line each."""
    if not lines:
        return '""'
    return " ++\n        ".join(zstr(line + "\n") for line in lines)


def _header():
    out = [
        'const grep = @import("grep.zig").grep;\n',
        'const Flags = @import("grep.zig").Flags;\n',
        "const Dir = std.Io.Dir;\n",
        "const io = testing.io;\n\n",
    ]
    for file, lines in FILES.items():
        body = "\n".join("    \\\\" + line for line in lines)
        out.append(f"const {_const_name(file)} =\n{body}\n    \\\\\n;\n\n")
    out.append("fn writeFiles(dir: Dir) !void {\n")
    for file in FILES:
        out.append(
            f"    try dir.writeFile(io, .{{ .sub_path = {zstr(file)}, .data = {_const_name(file)} }});\n"
        )
    out.append("}\n\n")
    out.append(
        """fn grepTestFn(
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
"""
    )
    return "".join(out)


HEADER = _header()


def describe(case, parent):
    # The group names ("Test grepping a single file") add nothing to the
    # already self-contained case descriptions.
    return case["description"]


def _content(parts):
    """A supplement file's contents: a string, or a list of strings and
    {"repeat": c, "times": n} objects (the character `c`, `n` times) that are
    concatenated at comptime."""
    if isinstance(parts, str):
        parts = [parts]
    out = []
    for part in parts:
        if isinstance(part, str):
            out.append(zstr(part))
        else:
            (char,) = part["repeat"]
            out.append(f"@as([{part['times']}]u8, @splat('{char}'))")
    return " ++ ".join(out)


def gen_case(case):
    inp = case["input"]
    expected = case["expected"]
    flags = ", ".join(f".{FLAGS[f]} = true" for f in inp["flags"])
    flags = f".{{ {flags} }}" if flags else ".{}"
    files = ", ".join(zstr(f) for f in inp["files"])
    files = f"&.{{ {files} }}" if files else "&.{}"
    pattern = zstr(inp["pattern"])

    body = ""
    if case.get("comment"):
        for line in case["comment"].split("\n"):
            body += f"    // {line}\n"
    body += (
        "    var tmp = testing.tmpDir(.{});\n"
        "    defer tmp.cleanup();\n"
        "    try writeFiles(tmp.dir);\n"
    )
    for name, content in inp.get("extra_files", {}).items():
        body += f"    try tmp.dir.writeFile(io, .{{ .sub_path = {zstr(name)}, .data = {_content(content)} }});\n"

    if case["property"] == "grepAllocationFailures":
        return body + (
            "    try testing.checkAllAllocationFailures(\n"
            "        testing.allocator,\n"
            "        grepTestFn,\n"
            f"        .{{ tmp.dir, {pattern}, @as(Flags, {flags}), {files} }},\n"
            "    );\n"
        )

    call = f"grep(testing.allocator, io, tmp.dir, {pattern}, {flags}, {files})"
    if is_error(expected):
        return body + f"    try testing.expectError(error.{expected['error']}, {call});\n"
    return body + (
        f"    const expected =\n        {_lines(expected)};\n"
        f"    const actual = try {call};\n"
        "    defer testing.allocator.free(actual);\n"
        "    try testing.expectEqualStrings(expected, actual);\n"
    )
