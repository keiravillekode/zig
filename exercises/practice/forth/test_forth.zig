const std = @import("std");
const testing = std.testing;

const forth = @import("forth.zig");
const evaluate = forth.evaluate;
const ForthError = forth.ForthError;

/// Binds the type of the values on the stack, providing allocation-checked
/// wrappers around `evaluate`.
fn Case(comptime T: type) type {
    return struct {
        fn expectStack(allocator: std.mem.Allocator, instructions: []const []const u8, expected: []const T) !void {
            const actual = try evaluate(T, allocator, instructions);
            defer allocator.free(actual);
            try testing.expectEqualSlices(T, expected, actual);
        }

        fn expectError(allocator: std.mem.Allocator, instructions: []const []const u8, expected: ForthError) !void {
            const actual = evaluate(T, allocator, instructions) catch |err| switch (err) {
                error.OutOfMemory => return err,
                else => return testing.expectEqual(expected, err),
            };
            defer allocator.free(actual);
            return error.TestExpectedError;
        }
    };
}

test "parsing and numbers-numbers just get pushed onto the stack" {
    const instructions = [_][]const u8{
        "1 2 3 4 5",
    };
    const expected = [_]i32{ 1, 2, 3, 4, 5 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "parsing and numbers-pushes negative numbers onto the stack" {
    const instructions = [_][]const u8{
        "-1 -2 -3 -4 -5",
    };
    const expected = [_]i32{ -1, -2, -3, -4, -5 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "addition-can add two numbers" {
    const instructions = [_][]const u8{
        "1 2 +",
    };
    const expected = [_]i32{3};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "addition-errors if there is nothing on the stack" {
    const instructions = [_][]const u8{
        "+",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.EmptyStack },
    );
}

test "addition-errors if there is only one value on the stack" {
    const instructions = [_][]const u8{
        "1 +",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.OnlyOneValueOnStack },
    );
}

test "addition-more than two values on the stack" {
    const instructions = [_][]const u8{
        "1 2 3 +",
    };
    const expected = [_]i32{ 1, 5 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "subtraction-can subtract two numbers" {
    const instructions = [_][]const u8{
        "3 4 -",
    };
    const expected = [_]i32{-1};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "subtraction-errors if there is nothing on the stack" {
    const instructions = [_][]const u8{
        "-",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.EmptyStack },
    );
}

test "subtraction-errors if there is only one value on the stack" {
    const instructions = [_][]const u8{
        "1 -",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.OnlyOneValueOnStack },
    );
}

test "subtraction-more than two values on the stack" {
    const instructions = [_][]const u8{
        "1 12 3 -",
    };
    const expected = [_]i32{ 1, 9 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "multiplication-can multiply two numbers" {
    const instructions = [_][]const u8{
        "2 4 *",
    };
    const expected = [_]i32{8};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "multiplication-errors if there is nothing on the stack" {
    const instructions = [_][]const u8{
        "*",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.EmptyStack },
    );
}

test "multiplication-errors if there is only one value on the stack" {
    const instructions = [_][]const u8{
        "1 *",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.OnlyOneValueOnStack },
    );
}

test "multiplication-more than two values on the stack" {
    const instructions = [_][]const u8{
        "1 2 3 *",
    };
    const expected = [_]i32{ 1, 6 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "division-can divide two numbers" {
    const instructions = [_][]const u8{
        "12 3 /",
    };
    const expected = [_]i32{4};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "division-performs integer division" {
    const instructions = [_][]const u8{
        "8 3 /",
    };
    const expected = [_]i32{2};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "division-errors if dividing by zero" {
    const instructions = [_][]const u8{
        "4 0 /",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.DivisionByZero },
    );
}

test "division-errors if there is nothing on the stack" {
    const instructions = [_][]const u8{
        "/",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.EmptyStack },
    );
}

test "division-errors if there is only one value on the stack" {
    const instructions = [_][]const u8{
        "1 /",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.OnlyOneValueOnStack },
    );
}

test "division-more than two values on the stack" {
    const instructions = [_][]const u8{
        "1 12 3 /",
    };
    const expected = [_]i32{ 1, 4 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "combined arithmetic-addition and subtraction" {
    const instructions = [_][]const u8{
        "1 2 + 4 -",
    };
    const expected = [_]i32{-1};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "combined arithmetic-multiplication and division" {
    const instructions = [_][]const u8{
        "2 4 * 3 /",
    };
    const expected = [_]i32{2};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "combined arithmetic-multiplication and addition" {
    const instructions = [_][]const u8{
        "1 3 4 * +",
    };
    const expected = [_]i32{13};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "combined arithmetic-addition and multiplication" {
    const instructions = [_][]const u8{
        "1 3 4 + *",
    };
    const expected = [_]i32{7};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "dup-copies a value on the stack" {
    const instructions = [_][]const u8{
        "1 dup",
    };
    const expected = [_]i32{ 1, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "dup-copies the top value on the stack" {
    const instructions = [_][]const u8{
        "1 2 dup",
    };
    const expected = [_]i32{ 1, 2, 2 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "dup-errors if there is nothing on the stack" {
    const instructions = [_][]const u8{
        "dup",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.EmptyStack },
    );
}

test "drop-removes the top value on the stack if it is the only one" {
    const instructions = [_][]const u8{
        "1 drop",
    };
    const expected = [_]i32{};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "drop-removes the top value on the stack if it is not the only one" {
    const instructions = [_][]const u8{
        "1 2 drop",
    };
    const expected = [_]i32{1};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "drop-errors if there is nothing on the stack" {
    const instructions = [_][]const u8{
        "drop",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.EmptyStack },
    );
}

test "swap-swaps the top two values on the stack if they are the only ones" {
    const instructions = [_][]const u8{
        "1 2 swap",
    };
    const expected = [_]i32{ 2, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "swap-swaps the top two values on the stack if they are not the only ones" {
    const instructions = [_][]const u8{
        "1 2 3 swap",
    };
    const expected = [_]i32{ 1, 3, 2 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "swap-errors if there is nothing on the stack" {
    const instructions = [_][]const u8{
        "swap",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.EmptyStack },
    );
}

test "swap-errors if there is only one value on the stack" {
    const instructions = [_][]const u8{
        "1 swap",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.OnlyOneValueOnStack },
    );
}

test "over-copies the second element if there are only two" {
    const instructions = [_][]const u8{
        "1 2 over",
    };
    const expected = [_]i32{ 1, 2, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "over-copies the second element if there are more than two" {
    const instructions = [_][]const u8{
        "1 2 3 over",
    };
    const expected = [_]i32{ 1, 2, 3, 2 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "over-errors if there is nothing on the stack" {
    const instructions = [_][]const u8{
        "over",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.EmptyStack },
    );
}

test "over-errors if there is only one value on the stack" {
    const instructions = [_][]const u8{
        "1 over",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.OnlyOneValueOnStack },
    );
}

test "user-defined words-can consist of built-in words" {
    const instructions = [_][]const u8{
        ": dup-twice dup dup ;",
        "1 dup-twice",
    };
    const expected = [_]i32{ 1, 1, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-execute in the right order" {
    const instructions = [_][]const u8{
        ": countup 1 2 3 ;",
        "countup",
    };
    const expected = [_]i32{ 1, 2, 3 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-can override other user-defined words" {
    const instructions = [_][]const u8{
        ": foo dup ;",
        ": foo dup dup ;",
        "1 foo",
    };
    const expected = [_]i32{ 1, 1, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-can override built-in words" {
    const instructions = [_][]const u8{
        ": swap dup ;",
        "1 swap",
    };
    const expected = [_]i32{ 1, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-can override built-in operators" {
    const instructions = [_][]const u8{
        ": + * ;",
        "3 4 +",
    };
    const expected = [_]i32{12};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-can use different words with the same name" {
    const instructions = [_][]const u8{
        ": foo 5 ;",
        ": bar foo ;",
        ": foo 6 ;",
        "bar foo",
    };
    const expected = [_]i32{ 5, 6 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-can define word that uses word with the same name" {
    const instructions = [_][]const u8{
        ": foo 10 ;",
        ": foo foo 1 + ;",
        "foo",
    };
    const expected = [_]i32{11};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-cannot redefine non-negative numbers" {
    const instructions = [_][]const u8{
        ": 1 2 ;",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.IllegalOperation },
    );
}

test "user-defined words-cannot redefine negative numbers" {
    const instructions = [_][]const u8{
        ": -1 2 ;",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.IllegalOperation },
    );
}

test "user-defined words-errors if executing a non-existent word" {
    const instructions = [_][]const u8{
        "foo",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.UndefinedOperation },
    );
}

test "user-defined words-only defines locally" {
    const instructions_first = [_][]const u8{
        ": + - ;",
        "1 1 +",
    };
    const expected_first = [_]i32{0};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions_first, &expected_first },
    );
    const instructions_second = [_][]const u8{
        "1 1 +",
    };
    const expected_second = [_]i32{2};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions_second, &expected_second },
    );
}

test "case-insensitivity-DUP is case-insensitive" {
    const instructions = [_][]const u8{
        "1 DUP Dup dup",
    };
    const expected = [_]i32{ 1, 1, 1, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "case-insensitivity-DROP is case-insensitive" {
    const instructions = [_][]const u8{
        "1 2 3 4 DROP Drop drop",
    };
    const expected = [_]i32{1};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "case-insensitivity-SWAP is case-insensitive" {
    const instructions = [_][]const u8{
        "1 2 SWAP 3 Swap 4 swap",
    };
    const expected = [_]i32{ 2, 3, 4, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "case-insensitivity-OVER is case-insensitive" {
    const instructions = [_][]const u8{
        "1 2 OVER Over over",
    };
    const expected = [_]i32{ 1, 2, 1, 2, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "case-insensitivity-user-defined words are case-insensitive" {
    const instructions = [_][]const u8{
        ": foo dup ;",
        "1 FOO Foo foo",
    };
    const expected = [_]i32{ 1, 1, 1, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "case-insensitivity-definitions are case-insensitive" {
    const instructions = [_][]const u8{
        ": SWAP DUP Dup dup ;",
        "1 swap",
    };
    const expected = [_]i32{ 1, 1, 1, 1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "parsing and numbers-the stack is kept between lines" {
    // Every canonical program does all of its stack work on one line. This catches an evaluator
    // that starts each line with a fresh stack.
    const instructions = [_][]const u8{
        "1 2",
        "+",
    };
    const expected = [_]i32{3};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "parsing and numbers-ignores extra spaces and empty lines" {
    // Catches splitting on single spaces (which yields empty tokens; `std.mem.tokenize*` skips
    // them) and indexing into an empty line.
    const instructions = [_][]const u8{
        "",
        "  1   2  ",
        "   ",
        " + ",
    };
    const expected = [_]i32{3};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "parsing and numbers-words may begin with a digit or a minus sign" {
    // A word is anything that is not a number. This catches classifying a token as a number by
    // looking only at its first character.
    const instructions = [_][]const u8{
        ": 1+ 1 + ;",
        ": -1+ 1 - ;",
        "5 1+ 1+ -1+",
    };
    const expected = [_]i32{6};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "integer types-values may use the whole range of a 64-bit stack" {
    // Proves `evaluate` is generic: this fails to compile, or overflows, when the stack type is
    // hard-coded to a narrower integer. Parsing the most negative number catches negating a
    // parsed magnitude.
    const instructions = [_][]const u8{
        "9223372036854775807 -9223372036854775808 +",
        "3037000499 dup *",
    };
    const expected = [_]i64{ -1, 9_223_372_030_926_249_001 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i64).expectStack,
        .{ &instructions, &expected },
    );
}

test "integer types-values may use the whole range of a 16-bit stack" {
    // Proves `evaluate` is generic at a small type, and that nothing is computed in a type other
    // than T.
    const instructions = [_][]const u8{
        "-32768 32767 over over + swap drop",
    };
    const expected = [_]i16{ -32_768, -1 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i16).expectStack,
        .{ &instructions, &expected },
    );
}

test "integer types-128-bit stack" {
    // Proves `evaluate` is generic at a type wider than any register; catches parsing through
    // i64 or usize.
    const instructions = [_][]const u8{
        "170141183460469231731687303715884105727 2 /",
        "-170141183460469231731687303715884105728 -2 /",
    };
    const expected = [_]i128{ 85_070_591_730_234_615_865_843_651_857_942_052_863, 85_070_591_730_234_615_865_843_651_857_942_052_864 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i128).expectStack,
        .{ &instructions, &expected },
    );
}

test "integer types-addition overflow is an error" {
    // Zig's `+` has illegal behavior on overflow (a panic in a test build). This catches
    // unchecked arithmetic; `std.math.add` reports the overflow instead.
    const instructions = [_][]const u8{
        "32767 1 +",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i16).expectError,
        .{ &instructions, ForthError.Overflow },
    );
}

test "integer types-subtraction overflow is an error" {
    // As for addition, at the lower bound of the type.
    const instructions = [_][]const u8{
        "-32768 1 -",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i16).expectError,
        .{ &instructions, ForthError.Overflow },
    );
}

test "integer types-multiplication overflow is an error" {
    // As for addition: 256 * 128 is one more than the largest i16.
    const instructions = [_][]const u8{
        "256 128 *",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i16).expectError,
        .{ &instructions, ForthError.Overflow },
    );
}

test "integer types-division overflow is an error" {
    // The one division that overflows: the most negative value divided by -1. `@divTrunc` panics
    // here even when the divisor has been checked for zero.
    const instructions = [_][]const u8{
        "-32768 -1 /",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i16).expectError,
        .{ &instructions, ForthError.Overflow },
    );
}

test "integer types-a number too large for the stack type is an error" {
    // Catches treating every token that `std.fmt.parseInt` rejects as a word, which would report
    // an undefined operation for what is a number.
    const instructions = [_][]const u8{
        "32768",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i16).expectError,
        .{ &instructions, ForthError.Overflow },
    );
}

test "division-truncates toward zero when dividend is negative" {
    // Canonical data only divides positive numbers. Zig makes you choose between `@divTrunc` and
    // `@divFloor` for signed integers; flooring gives -4 here.
    const instructions = [_][]const u8{
        "-7 2 /",
    };
    const expected = [_]i32{-3};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "division-truncates toward zero when divisor is negative" {
    // As above, with the signs the other way around.
    const instructions = [_][]const u8{
        "7 -2 /",
    };
    const expected = [_]i32{-3};
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "division-errors if dividing by zero with only one value on the stack" {
    // Catches testing the divisor for zero before checking that there are two values on the
    // stack.
    const instructions = [_][]const u8{
        "0 /",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.OnlyOneValueOnStack },
    );
}

test "user-defined words-several definitions and instructions on one line" {
    // Catches recognising a definition only when the line starts with `:` and assuming it takes
    // up the whole line.
    const instructions = [_][]const u8{
        "1 : foo 2 ; foo : bar foo 3 ; bar",
    };
    const expected = [_]i32{ 1, 2, 2, 3 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-keep the meaning of built-in words they were defined with" {
    // Canonical data checks that a definition captures the user-defined words it uses, but not
    // the built-in ones. This catches expanding user-defined words at definition time while
    // still looking up built-in words at run time.
    const instructions = [_][]const u8{
        ": foo dup ;",
        ": dup 5 ;",
        "1 foo dup",
    };
    const expected = [_]i32{ 1, 1, 5 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-keep the meaning of operators they were defined with" {
    // As above, for an operator.
    const instructions = [_][]const u8{
        ": add + ;",
        ": + - ;",
        "5 2 add 5 2 +",
    };
    const expected = [_]i32{ 7, 3 };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectStack,
        .{ &instructions, &expected },
    );
}

test "user-defined words-deeply nested definitions stay small" {
    // Each word here is two copies of the one before, 40 levels deep, and only a small one is
    // run. Pasting a copy of each definition into the next (instead of referring to it) needs
    // about 2^40 entries for the last word, so it runs out of the memory provided.
    const instructions = [_][]const u8{
        ": wa 1 ;",
        ": wb wa wa ;",
        ": wc wb wb ;",
        ": wd wc wc ;",
        ": we wd wd ;",
        ": wf we we ;",
        ": wg wf wf ;",
        ": wh wg wg ;",
        ": wi wh wh ;",
        ": wj wi wi ;",
        ": wk wj wj ;",
        ": wl wk wk ;",
        ": wm wl wl ;",
        ": wn wm wm ;",
        ": wo wn wn ;",
        ": wp wo wo ;",
        ": wq wp wp ;",
        ": wr wq wq ;",
        ": ws wr wr ;",
        ": wt ws ws ;",
        ": wu wt wt ;",
        ": wv wu wu ;",
        ": ww wv wv ;",
        ": wx ww ww ;",
        ": wy wx wx ;",
        ": wz wy wy ;",
        ": xa wz wz ;",
        ": xb xa xa ;",
        ": xc xb xb ;",
        ": xd xc xc ;",
        ": xe xd xd ;",
        ": xf xe xe ;",
        ": xg xf xf ;",
        ": xh xg xg ;",
        ": xi xh xh ;",
        ": xj xi xi ;",
        ": xk xj xj ;",
        ": xl xk xk ;",
        ": xm xl xl ;",
        ": xn xm xm ;",
        "wc",
    };
    const expected = [_]i32{ 1, 1, 1, 1 };
    var buffer: [262_144]u8 = undefined;
    var limited = std.heap.FixedBufferAllocator.init(&buffer);
    try Case(i32).expectStack(limited.allocator(), &instructions, &expected);
}

test "user-defined words-errors if the definition uses a non-existent word" {
    // Words are looked up when a definition is read, so this fails even though `bar` is never
    // run. Catches deferring the lookup until the word is run.
    const instructions = [_][]const u8{
        ": foo 1 ;",
        ": bar foo baz ;",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.UndefinedOperation },
    );
}

test "user-defined words-errors if a word is defined in terms of itself before it exists" {
    // `foo` has no earlier meaning to capture. Catches registering the name before compiling the
    // body, which makes a word that calls itself forever.
    const instructions = [_][]const u8{
        ": foo foo ;",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.UndefinedOperation },
    );
}

test "user-defined words-errors if the definition has no name" {
    // Catches reading the name without checking that there is a token there.
    const instructions = [_][]const u8{
        ":",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.IllegalOperation },
    );
}

test "user-defined words-errors if the definition is not terminated" {
    // Catches scanning for `;` past the end of the line, or silently accepting the definition.
    const instructions = [_][]const u8{
        ": foo 1 2",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.IllegalOperation },
    );
}

test "user-defined words-releases memory when an error follows definitions" {
    // Canonical error cases never define a word first. This catches freeing the definitions and
    // the stack only on the success path (`testing.allocator` reports the leak).
    const instructions = [_][]const u8{
        ": foo 1 2 ;",
        ": bar foo foo ;",
        "bar + + + +",
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        Case(i32).expectError,
        .{ &instructions, ForthError.OnlyOneValueOnStack },
    );
}
