import textwrap

from lib import zstr


def _comment(case):
    # Supplementary cases say, in a `comment`, which mistake they are there to catch.
    lines = textwrap.wrap(case.get("comment", ""), width=90)
    return "".join(f"    // {line}\n" for line in lines)


def gen_case(case):
    markdown = case["input"]["markdown"]
    expected = case["expected"]
    return (
        f"{_comment(case)}"
        f"    const expected = {zstr(expected)};\n"
        f"    const actual = try markdown.parse(testing.allocator, {zstr(markdown)});\n"
        f"    defer testing.allocator.free(actual);\n"
        f"    try testing.expectEqualStrings(expected, actual);\n"
    )
