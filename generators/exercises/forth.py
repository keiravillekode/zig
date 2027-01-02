import textwrap

from lib import zstr, zint, is_error

HEADER = """const evaluate = forth.evaluate;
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
"""

# Canonical error message -> ForthError
_ERROR_MAP = {
    "empty stack": "EmptyStack",
    "only one value on the stack": "OnlyOneValueOnStack",
    "divide by zero": "DivisionByZero",
    "overflow": "Overflow",
    "illegal operation": "IllegalOperation",
    "undefined operation": "UndefinedOperation",
}


def _comment(case):
    # Supplementary cases say, in a `comment`, which mistake they are there to catch.
    lines = textwrap.wrap(case.get("comment", ""), width=90)
    return "".join(f"    // {line}\n" for line in lines)


def _lines(name, instructions):
    items = "".join(f"\n        {zstr(line)}," for line in instructions)
    return f"    const {name} = [_][]const u8{{{items}\n    }};\n"


def _stack(name, ty, values):
    inner = ", ".join(zint(v) for v in values)
    return f"    const {name} = [_]{ty}{{{' ' + inner + ' ' if inner else ''}}};\n"


def _check(ty, fn, args):
    return (
        "    try testing.checkAllAllocationFailures(\n"
        "        testing.allocator,\n"
        f"        Case({ty}).{fn},\n"
        f"        .{{ {args} }},\n"
        "    );\n"
    )


def gen_case(case):
    inp = case["input"]
    expected = case["expected"]
    ty = inp.get("type", "i32")
    out = _comment(case)

    if case["property"] == "evaluateBoth":
        out += _lines("instructions_first", inp["instructionsFirst"])
        out += _stack("expected_first", ty, expected[0])
        out += _check(ty, "expectStack", "&instructions_first, &expected_first")
        out += _lines("instructions_second", inp["instructionsSecond"])
        out += _stack("expected_second", ty, expected[1])
        out += _check(ty, "expectStack", "&instructions_second, &expected_second")
        return out

    out += _lines("instructions", inp["instructions"])
    if is_error(expected):
        variant = _ERROR_MAP[expected["error"]]
        return out + _check(ty, "expectError", f"&instructions, ForthError.{variant}")

    out += _stack("expected", ty, expected)
    if "memoryLimit" in inp:
        return out + (
            f"    var buffer: [{zint(inp['memoryLimit'])}]u8 = undefined;\n"
            "    var limited = std.heap.FixedBufferAllocator.init(&buffer);\n"
            f"    try Case({ty}).expectStack(limited.allocator(), &instructions, &expected);\n"
        )
    return out + _check(ty, "expectStack", "&instructions, &expected")
