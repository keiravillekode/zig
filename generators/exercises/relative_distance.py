import textwrap

from lib import zstr

HEADER = """const Family = relative_distance.Family;
const degreeOfSeparation = relative_distance.degreeOfSeparation;

fn discardDegreeOfSeparation(
    allocator: std.mem.Allocator,
    family_tree: []const Family,
    person_a: []const u8,
    person_b: []const u8,
) anyerror!void {
    _ = try degreeOfSeparation(allocator, family_tree, person_a, person_b);
}
"""


def _family(parent, children):
    names = ", ".join(zstr(child) for child in children)
    return f"        .{{ .parent = {zstr(parent)}, .children = &.{{{names}}} }},\n"


def gen_case(case):
    inp = case["input"]
    comment = "".join(
        f"    // {line}\n" for line in textwrap.wrap(case.get("comment", ""), 76)
    )
    families = "".join(_family(p, c) for p, c in inp["familyTree"].items())
    args = f"&family_tree, {zstr(inp['personA'])}, {zstr(inp['personB'])}"
    body = f"{comment}    const family_tree = [_]Family{{\n{families}    }};\n"

    if case["property"] == "allocationFailures":
        return body + (
            "    try testing.checkAllAllocationFailures(\n"
            "        testing.allocator,\n"
            "        discardDegreeOfSeparation,\n"
            f"        .{{ {args} }},\n"
            "    );\n"
        )

    expected = "null" if case["expected"] is None else case["expected"]
    return body + (
        f"    const actual = try degreeOfSeparation(testing.allocator, {args});\n"
        f"    try testing.expectEqual(@as(?usize, {expected}), actual);\n"
    )
