from lib import zbool, zcomment_list, zint, zstr

HEADER = """const School = grade_school.School;

const Student = struct { []const u8, u32 };

fn expectNames(expected: []const []const u8, actual: []const []const u8) !void {
    try testing.expectEqual(expected.len, actual.len);
    for (expected, actual) |e, a| {
        try testing.expectEqualStrings(e, a);
    }
}

fn expectRoster(allocator: std.mem.Allocator, students: []const Student, expected: []const []const u8) !void {
    var school = School.init(allocator);
    defer school.deinit();
    for (students) |student| {
        _ = try school.add(student[0], student[1]);
    }

    const actual = try school.roster(allocator);
    defer allocator.free(actual);
    try expectNames(expected, actual);
}
"""


def _names(names):
    return "&[_][]const u8" + zcomment_list([zstr(n) for n in names])


def _students(students):
    return "&[_]Student" + zcomment_list(
        [f".{{ {zstr(name)}, {zint(grade)} }}" for name, grade in students]
    )


def _add_all(students, school="school"):
    return "".join(
        f"_ = try {school}.add({zstr(name)}, {zint(grade)});\n"
        for name, grade in students
    )


def _expect_query(query, expected, school="school", suffix=""):
    return (
        f"const actual{suffix} = try {school}.{query};\n"
        f"defer testing.allocator.free(actual{suffix});\n"
        f"try expectNames({_names(expected)}, actual{suffix});\n"
    )


def _reused_buffer(students, expected):
    """Every name is passed to `add` in the same buffer, which is then overwritten."""
    size = max(len(name) for name, _ in students)
    out = f"var buffer: [{size}]u8 = undefined;\n"
    for (name, grade), added in zip(students, expected["added"]):
        out += (
            f"@memcpy(buffer[0..{len(name)}], {zstr(name)});\n"
            f"try testing.expectEqual({zbool(added)}, try school.add(buffer[0..{len(name)}], {zint(grade)}));\n"
        )
    out += "@memset(&buffer, '#');\n"
    return out + _expect_query("roster(testing.allocator)", expected["roster"])


def gen_case(case):
    prop = case["property"]
    inp = case["input"]
    expected = case["expected"]
    comment = f"// {case['comment']}\n" if case.get("comment") else ""

    if prop == "allocationFailures":
        return (
            comment
            + "try testing.checkAllAllocationFailures(testing.allocator, expectRoster, .{\n"
            + f"{_students(inp['students'])},\n{_names(expected)},\n}});\n"
        )

    if prop == "independentSchools":
        out = comment
        for key in ("first", "second"):
            out += (
                f"var {key} = School.init(testing.allocator);\n"
                f"defer {key}.deinit();\n"
            )
        for key in ("first", "second"):
            out += _add_all(inp[key], key)
        for key in ("first", "second"):
            out += _expect_query(
                "roster(testing.allocator)", expected[key], key, "_" + key
            )
        return out

    out = comment + (
        "var school = School.init(testing.allocator);\ndefer school.deinit();\n"
    )
    students = inp["students"]
    if prop == "add":
        for (name, grade), added in zip(students, expected):
            out += f"try testing.expectEqual({zbool(added)}, try school.add({zstr(name)}, {zint(grade)}));\n"
        return out
    if prop == "addFromReusedBuffer":
        return out + _reused_buffer(students, expected)

    out += _add_all(students)
    if prop == "roster":
        return out + _expect_query("roster(testing.allocator)", expected)
    if prop == "grade":
        return out + _expect_query(
            f"grade(testing.allocator, {inp['desiredGrade']})", expected
        )
    raise ValueError(f"unknown property {prop}")
