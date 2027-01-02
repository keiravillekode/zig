const std = @import("std");
const mem = std.mem;
const Order = std.math.Order;

pub const School = struct {
    const Student = struct {
        grade: u32,
        /// Owned by the school.
        name: []const u8,

        fn order(a: Student, b: Student) Order {
            return switch (std.math.order(a.grade, b.grade)) {
                .eq => mem.order(u8, a.name, b.name),
                else => |grade_order| grade_order,
            };
        }

        fn orderGrade(grade_number: u32, student: Student) Order {
            return std.math.order(grade_number, student.grade);
        }
    };

    allocator: mem.Allocator,
    /// Every student, kept sorted by grade and then by name.
    students: std.ArrayList(Student) = .empty,

    pub fn init(allocator: mem.Allocator) School {
        return .{ .allocator = allocator };
    }

    pub fn deinit(self: *School) void {
        for (self.students.items) |student| {
            self.allocator.free(student.name);
        }
        self.students.deinit(self.allocator);
    }

    /// Enrols a student, and returns whether they were added.
    /// A student who is already in the school, in any grade, is not added again.
    pub fn add(self: *School, name: []const u8, grade_number: u32) mem.Allocator.Error!bool {
        for (self.students.items) |student| {
            if (mem.eql(u8, student.name, name)) return false;
        }

        const student: Student = .{
            .grade = grade_number,
            .name = try self.allocator.dupe(u8, name),
        };
        errdefer self.allocator.free(student.name);

        const index = std.sort.lowerBound(Student, self.students.items, student, Student.order);
        try self.students.insert(self.allocator, index, student);
        return true;
    }

    /// Returns the names of all students, ordered by grade and then by name.
    /// Caller owns the returned slice; the names themselves belong to the school.
    pub fn roster(self: *const School, allocator: mem.Allocator) mem.Allocator.Error![]const []const u8 {
        return names(allocator, self.students.items);
    }

    /// Returns the names of the students in one grade, ordered by name.
    /// Caller owns the returned slice; the names themselves belong to the school.
    pub fn grade(self: *const School, allocator: mem.Allocator, grade_number: u32) mem.Allocator.Error![]const []const u8 {
        const students = self.students.items;
        const start, const end = std.sort.equalRange(Student, students, grade_number, Student.orderGrade);
        return names(allocator, students[start..end]);
    }

    fn names(allocator: mem.Allocator, students: []const Student) mem.Allocator.Error![]const []const u8 {
        const result = try allocator.alloc([]const u8, students.len);
        for (result, students) |*name, student| {
            name.* = student.name;
        }
        return result;
    }
};
