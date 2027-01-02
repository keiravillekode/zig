import textwrap

from lib import zstr

# The letters of the `Gem` grids in `.meta/supplements.json`.
GEMS = {"d": "diamond", "e": "emerald", "r": "ruby", "s": "sapphire", "t": "topaz"}

HEADER = f"""const Location = word_search.Location;
const search = word_search.search;

const Gem = enum {{ {", ".join(GEMS.values())} }};
"""


def _letters(ty, word):
    """`word` as a Zig expression that coerces to `[]const ty`."""
    if ty == "u8":
        return zstr(word)
    if ty == "u21":
        letters = [f"'{letter}'" for letter in word]
    else:
        letters = [f".{GEMS[letter]}" for letter in word]
    return f"&.{{ {', '.join(letters)} }}"


def _point(point):
    return f".{{ .row = {point['row']}, .column = {point['column']} }}"


def _location(location):
    if location is None:
        return "null"
    return f".{{ .start = {_point(location['start'])}, .end = {_point(location['end'])} }}"


def gen_case(case):
    inp = case["input"]
    ty = inp.get("type", "u8")
    body = "".join(
        f"    // {line}\n" for line in textwrap.wrap(case.get("comment", ""), 76)
    )
    body += f"    const grid = [_][]const {ty}{{\n"
    for row in inp["grid"]:
        body += f"        {_letters(ty, row)},\n"
    body += "    };\n"
    for word in inp["wordsToSearchFor"]:
        body += (
            f"    try testing.expectEqual(@as(?Location, {_location(case['expected'][word])}), "
            f"search({ty}, &grid, {_letters(ty, word)}));\n"
        )
    return body
