from lib import zstr

HEADER = """const Solution = alphametics.Solution;
const solve = alphametics.solve;
"""


def gen_case(case):
    puzzle = zstr(case["input"]["puzzle"])
    expected = case["expected"]
    lines = []
    if case.get("comment"):
        lines.append(f"    // {case['comment']}\n")
    if expected is None:
        lines.append(f"    try testing.expectEqual(@as(?Solution, null), solve({puzzle}));\n")
        return "".join(lines)
    lines.append("    var expected: Solution = @splat(null);\n")
    for letter in sorted(expected):
        lines.append(f"    expected['{letter}' - 'A'] = {expected[letter]};\n")
    lines.append(f"    try testing.expectEqual(@as(?Solution, expected), solve({puzzle}));\n")
    return "".join(lines)
