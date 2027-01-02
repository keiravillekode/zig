const std = @import("std");
const testing = std.testing;

const grade_school = @import("grade_school.zig");
const School = grade_school.School;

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

test "Roster is empty when no student is added" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{}, actual);
}

test "Add a student" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    try testing.expectEqual(true, try school.add("Aimee", 2));
}

test "Student is added to the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Aimee", 2);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Aimee", //
    }, actual);
}

test "Adding multiple students in the same grade in the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    try testing.expectEqual(true, try school.add("Blair", 2));
    try testing.expectEqual(true, try school.add("James", 2));
    try testing.expectEqual(true, try school.add("Paul", 2));
}

test "Multiple students in the same grade are added to the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Blair", 2);
    _ = try school.add("James", 2);
    _ = try school.add("Paul", 2);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Blair", //
        "James", //
        "Paul", //
    }, actual);
}

test "Cannot add student to same grade in the roster more than once" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    try testing.expectEqual(true, try school.add("Blair", 2));
    try testing.expectEqual(true, try school.add("James", 2));
    try testing.expectEqual(false, try school.add("James", 2));
    try testing.expectEqual(true, try school.add("Paul", 2));
}

test "Student not added to same grade in the roster more than once" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Blair", 2);
    _ = try school.add("James", 2);
    _ = try school.add("James", 2);
    _ = try school.add("Paul", 2);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Blair", //
        "James", //
        "Paul", //
    }, actual);
}

test "Adding students in multiple grades" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    try testing.expectEqual(true, try school.add("Chelsea", 3));
    try testing.expectEqual(true, try school.add("Logan", 7));
}

test "Students in multiple grades are added to the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Chelsea", 3);
    _ = try school.add("Logan", 7);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Chelsea", //
        "Logan", //
    }, actual);
}

test "Cannot add same student to multiple grades in the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    try testing.expectEqual(true, try school.add("Blair", 2));
    try testing.expectEqual(true, try school.add("James", 2));
    try testing.expectEqual(false, try school.add("James", 3));
    try testing.expectEqual(true, try school.add("Paul", 3));
}

test "Student not added to multiple grades in the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Blair", 2);
    _ = try school.add("James", 2);
    _ = try school.add("James", 3);
    _ = try school.add("Paul", 3);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Blair", //
        "James", //
        "Paul", //
    }, actual);
}

test "Students are sorted by grades in the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Jim", 3);
    _ = try school.add("Peter", 2);
    _ = try school.add("Anna", 1);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Anna", //
        "Peter", //
        "Jim", //
    }, actual);
}

test "Students are sorted by name in the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Peter", 2);
    _ = try school.add("Zoe", 2);
    _ = try school.add("Alex", 2);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Alex", //
        "Peter", //
        "Zoe", //
    }, actual);
}

test "Students are sorted by grades and then by name in the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Peter", 2);
    _ = try school.add("Anna", 1);
    _ = try school.add("Barb", 1);
    _ = try school.add("Zoe", 2);
    _ = try school.add("Alex", 2);
    _ = try school.add("Jim", 3);
    _ = try school.add("Charlie", 1);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Anna", //
        "Barb", //
        "Charlie", //
        "Alex", //
        "Peter", //
        "Zoe", //
        "Jim", //
    }, actual);
}

test "Grade is empty if no students in the roster" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    const actual = try school.grade(testing.allocator, 1);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{}, actual);
}

test "Grade is empty if no students in that grade" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Peter", 2);
    _ = try school.add("Zoe", 2);
    _ = try school.add("Alex", 2);
    _ = try school.add("Jim", 3);
    const actual = try school.grade(testing.allocator, 1);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{}, actual);
}

test "Student not added to same grade more than once" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Blair", 2);
    _ = try school.add("James", 2);
    _ = try school.add("James", 2);
    _ = try school.add("Paul", 2);
    const actual = try school.grade(testing.allocator, 2);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Blair", //
        "James", //
        "Paul", //
    }, actual);
}

test "Student not added to multiple grades" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Blair", 2);
    _ = try school.add("James", 2);
    _ = try school.add("James", 3);
    _ = try school.add("Paul", 3);
    const actual = try school.grade(testing.allocator, 2);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Blair", //
        "James", //
    }, actual);
}

test "Student not added to other grade for multiple grades" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Blair", 2);
    _ = try school.add("James", 2);
    _ = try school.add("James", 3);
    _ = try school.add("Paul", 3);
    const actual = try school.grade(testing.allocator, 3);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Paul", //
    }, actual);
}

test "Students are sorted by name in a grade" {
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Franklin", 5);
    _ = try school.add("Bradley", 5);
    _ = try school.add("Jeff", 1);
    const actual = try school.grade(testing.allocator, 5);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Bradley", //
        "Franklin", //
    }, actual);
}

test "A name that is a prefix of another name is sorted first" {
    // Catches a name comparison that stops at the first letter, or at the length of the shorter name.
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Alexa", 4);
    _ = try school.add("Al", 4);
    _ = try school.add("Alex", 4);
    _ = try school.add("Alec", 4);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Al", //
        "Alec", //
        "Alex", //
        "Alexa", //
    }, actual);
}

test "Grades are sorted numerically and are not limited to a small range" {
    // Catches a fixed-size table indexed by grade.
    var school = School.init(testing.allocator);
    defer school.deinit();
    _ = try school.add("Kyle", 10);
    _ = try school.add("Nora", 4_000_000_000);
    _ = try school.add("Omar", 9);
    _ = try school.add("Ida", 0);
    _ = try school.add("Lena", 100);
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Ida", //
        "Omar", //
        "Kyle", //
        "Lena", //
        "Nora", //
    }, actual);
}

test "The school keeps its own copy of each name" {
    // Catches a school that stores the caller's slice instead of copying the name.
    var school = School.init(testing.allocator);
    defer school.deinit();
    var buffer: [5]u8 = undefined;
    @memcpy(buffer[0..5], "Priya");
    try testing.expectEqual(true, try school.add(buffer[0..5], 6));
    @memcpy(buffer[0..3], "Dan");
    try testing.expectEqual(true, try school.add(buffer[0..3], 6));
    @memcpy(buffer[0..5], "Priya");
    try testing.expectEqual(false, try school.add(buffer[0..5], 5));
    @memcpy(buffer[0..2], "Mo");
    try testing.expectEqual(true, try school.add(buffer[0..2], 5));
    @memset(&buffer, '#');
    const actual = try school.roster(testing.allocator);
    defer testing.allocator.free(actual);
    try expectNames(&[_][]const u8{
        "Mo", //
        "Dan", //
        "Priya", //
    }, actual);
}

test "Two schools do not share students" {
    // Catches a roster kept in a global variable instead of in the School.
    var first = School.init(testing.allocator);
    defer first.deinit();
    var second = School.init(testing.allocator);
    defer second.deinit();
    _ = try first.add("Hana", 2);
    _ = try first.add("Gus", 1);
    _ = try second.add("Hana", 1);
    _ = try second.add("Ravi", 1);
    const actual_first = try first.roster(testing.allocator);
    defer testing.allocator.free(actual_first);
    try expectNames(&[_][]const u8{
        "Gus", //
        "Hana", //
    }, actual_first);
    const actual_second = try second.roster(testing.allocator);
    defer testing.allocator.free(actual_second);
    try expectNames(&[_][]const u8{
        "Hana", //
        "Ravi", //
    }, actual_second);
}

test "No memory is leaked when an allocation fails" {
    // Catches a copied name or a partly built roster that is not freed when a later allocation fails.
    try testing.checkAllAllocationFailures(testing.allocator, expectRoster, .{
        &[_]Student{
            .{ "Peter", 2 }, //
            .{ "Anna", 1 }, //
            .{ "Peter", 1 }, //
            .{ "Zoe", 2 }, //
            .{ "Alex", 2 }, //
        },
        &[_][]const u8{
            "Anna", //
            "Alex", //
            "Peter", //
            "Zoe", //
        },
    });
}
