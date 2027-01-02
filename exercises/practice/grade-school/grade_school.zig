const std = @import("std");
const mem = std.mem;

pub const School = struct {
    // This struct, as well as its fields and methods, needs to be implemented.

    pub fn init(allocator: mem.Allocator) School {
        _ = allocator;
        @compileError("please implement the init method");
    }

    pub fn deinit(self: *School) void {
        _ = self;
        @compileError("please implement the deinit method");
    }

    /// Enrols a student, and returns whether they were added.
    /// A student who is already in the school, in any grade, is not added again.
    pub fn add(self: *School, name: []const u8, grade_number: u32) mem.Allocator.Error!bool {
        _ = self;
        _ = name;
        _ = grade_number;
        @compileError("please implement the add method");
    }

    /// Returns the names of all students, ordered by grade and then by name.
    /// Caller owns the returned slice; the names themselves belong to the school.
    pub fn roster(self: *const School, allocator: mem.Allocator) mem.Allocator.Error![]const []const u8 {
        _ = self;
        _ = allocator;
        @compileError("please implement the roster method");
    }

    /// Returns the names of the students in one grade, ordered by name.
    /// Caller owns the returned slice; the names themselves belong to the school.
    pub fn grade(self: *const School, allocator: mem.Allocator, grade_number: u32) mem.Allocator.Error![]const []const u8 {
        _ = self;
        _ = allocator;
        _ = grade_number;
        @compileError("please implement the grade method");
    }
};
