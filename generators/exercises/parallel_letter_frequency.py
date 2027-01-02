from collections import Counter

from lib import zint, zmultiline, zstr

HEADER = """const calculateFrequencies = parallel_letter_frequency.calculateFrequencies;
const Frequencies = parallel_letter_frequency.Frequencies;

const io = testing.io;

/// `text`, `count` times over.
fn repeat(comptime text: []const u8, comptime count: usize) []const u8 {
    const copies: [count][text.len]u8 = comptime @splat(text[0..text.len].*);
    return std.mem.sliceAsBytes(&copies);
}

fn calculateFrequenciesTestFn(allocator: std.mem.Allocator, texts: []const []const u8) anyerror!void {
    _ = try calculateFrequencies(allocator, io, texts);
}
"""


def _is_plain(text):
    return all(0x20 <= ord(ch) < 0x7F or ch == "\n" for ch in text)


def _texts(texts):
    """Declarations for `texts`, an array of the input texts.

    A text is a string, or an object for input that is too big to write out:
    {"text": s, "repeat": r, "copies": c} stands for `c` texts (default 1) that each
    consist of `s`, `r` times over (default 1).

    Returns the declarations and the texts as Python strings.
    """
    decls = []
    groups = []
    plain = []
    values = []

    def flush():
        if plain:
            groups.append("[_][]const u8{ " + ", ".join(plain) + " }")
            plain.clear()

    for text in texts:
        if isinstance(text, str):
            values.append(text)
            if "\n" in text and _is_plain(text):
                # A long passage is easier to read as a multiline string literal.
                name = f"text_{len(decls) + 1}"
                decls.append(f"const {name} =\n{zmultiline(text)}\n;\n")
                plain.append(name)
            else:
                plain.append(zstr(text))
            continue
        flush()
        repeat = text.get("repeat", 1)
        copies = text.get("copies", 1)
        values.extend([text["text"] * repeat] * copies)
        literal = zstr(text["text"])
        if repeat != 1:
            literal = f"repeat({literal}, {zint(repeat)})"
        if copies != 1:
            group = f"@as([{zint(copies)}][]const u8, @splat({literal}))"
        else:
            group = f"[_][]const u8{{{literal}}}"
        groups.append(group)
    flush()
    if not groups:
        groups.append("[_][]const u8{}")
    return "".join(decls) + "const texts = " + " ++ ".join(groups) + ";\n", values


def _count(texts):
    counts = Counter()
    for text in texts:
        counts.update(ch.lower() for ch in text if ch.isascii() and ch.isalpha())
    return dict(counts)


def gen_case(case):
    out = "".join(f"// {line}\n" for line in case.get("comment", "").splitlines())
    decls, values = _texts(case["input"]["texts"])
    out += decls

    if case["property"] == "calculateFrequenciesAllocationFailures":
        return out + (
            "try testing.checkAllAllocationFailures(\n"
            "testing.allocator,\n"
            "calculateFrequenciesTestFn,\n"
            ".{&texts},\n"
            ");\n"
        )

    expected = case["expected"]
    # Guards the expectations of hand-written supplementary cases.
    assert _count(values) == expected, case["description"]
    if expected:
        out += "var expected: Frequencies = @splat(0);\n"
        for letter, count in sorted(expected.items()):
            out += f"expected['{letter}' - 'a'] = {zint(count)};\n"
    else:
        out += "const expected: Frequencies = @splat(0);\n"
    return out + (
        "const actual = try calculateFrequencies(testing.allocator, io, &texts);\n"
        "try testing.expectEqualSlices(u64, &expected, &actual);\n"
    )
