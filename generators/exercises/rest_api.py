import json

from lib import zmultiline, zstr

IMPORT_SELF = False

HEADER = """const RestApi = @import("rest_api.zig").RestApi;

/// Amounts in a response may differ from the expected ones by less than this.
const tolerance = 1e-6;

/// Checks that the JSON text `actual` has the same value as the JSON text `expected`, then frees `actual`.
/// The order of the members of an object, whitespace, and the way numbers are written do not matter.
fn expectResponse(expected: []const u8, actual: []u8) !void {
    defer testing.allocator.free(actual);

    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();

    const Value = std.json.Value;
    const expected_value = try std.json.parseFromSliceLeaky(Value, arena.allocator(), expected, .{});
    const actual_value = std.json.parseFromSliceLeaky(Value, arena.allocator(), actual, .{}) catch |err| {
        std.debug.print("\\nresponse is not valid JSON ({t}):\\n{s}\\n", .{ err, actual });
        return error.TestExpectedEqual;
    };
    if (!jsonEql(expected_value, actual_value)) {
        std.debug.print("\\nexpected response:\\n{s}\\nactual response:\\n{s}\\n", .{ expected, actual });
        return error.TestExpectedEqual;
    }
}

fn jsonEql(a: std.json.Value, b: std.json.Value) bool {
    switch (a) {
        .null => return b == .null,
        .bool => |a_bool| return b == .bool and a_bool == b.bool,
        .integer, .float => {
            const a_number = jsonNumber(a) orelse return false;
            const b_number = jsonNumber(b) orelse return false;
            return std.math.approxEqAbs(f64, a_number, b_number, tolerance);
        },
        .number_string => |a_digits| return b == .number_string and std.mem.eql(u8, a_digits, b.number_string),
        .string => |a_string| return b == .string and std.mem.eql(u8, a_string, b.string),
        .array => |a_items| {
            if (b != .array or a_items.items.len != b.array.items.len) return false;
            for (a_items.items, b.array.items) |a_item, b_item| {
                if (!jsonEql(a_item, b_item)) return false;
            }
            return true;
        },
        .object => |a_members| {
            if (b != .object or a_members.count() != b.object.count()) return false;
            var members = a_members.iterator();
            while (members.next()) |member| {
                const b_value = b.object.get(member.key_ptr.*) orelse return false;
                if (!jsonEql(member.value_ptr.*, b_value)) return false;
            }
            return true;
        },
    }
}

fn jsonNumber(value: std.json.Value) ?f64 {
    return switch (value) {
        .integer => |integer| @floatFromInt(integer),
        .float => |float| float,
        else => null,
    };
}

/// Runs `scenario` repeatedly, making its first allocation fail, then its second one, and so on,
/// until it completes without a failure.
/// Every failed run has to return `error.OutOfMemory` after freeing all the memory it allocated.
///
/// This is `testing.checkAllAllocationFailures`, except that resizing in place always fails, so that
/// every run makes the same allocations: the one of Zig 0.17.0 lacks that, and reports
/// `error.NondeterministicMemoryUsage` for code that grows an `ArrayList` or an arena.
fn expectNoLeaksOnAllocationFailure(comptime scenario: fn (std.mem.Allocator) anyerror!void) !void {
    var fail_index: usize = 0;
    while (true) : (fail_index += 1) {
        var failing: testing.FailingAllocator = .init(testing.allocator, .{
            .fail_index = fail_index,
            .resize_fail_index = 0,
        });
        if (scenario(failing.allocator())) {
            if (failing.has_induced_failure) return error.SwallowedOutOfMemoryError;
            return;
        } else |err| switch (err) {
            // A `std.Io.Writer.Allocating` reports allocation failure as `error.WriteFailed`.
            error.OutOfMemory, error.WriteFailed => {},
            else => return err,
        }
        if (failing.allocated_bytes != failing.freed_bytes) {
            std.debug.print("\\nleaked {d} bytes when allocation number {d} failed\\n", .{
                failing.allocated_bytes - failing.freed_bytes,
                fail_index + 1,
            });
            return error.MemoryLeakDetected;
        }
    }
}
"""


def describe(case, parent):
    # The group names ("user management", "iou") add nothing to the case descriptions.
    return case["description"]


def _compact(value):
    return json.dumps(value, separators=(",", ":"), ensure_ascii=False)


def _json(value):
    """JSON text for `value`, with each user of a list of users on a line of its own."""
    users = value.get("users") if isinstance(value, dict) else None
    if not users or not isinstance(users[0], dict):
        return _compact(value)
    lines = ",\n".join("  " + _compact(user) for user in users)
    return '{"users":[\n' + lines + "\n]}"


def _literal(value):
    return zmultiline(_json(value)) + "\n"


def _requests(case):
    """The canonical cases make a single request; the supplements make several."""
    inp = case["input"]
    if "requests" in inp:
        return inp["requests"]
    request = {"method": case["property"], "url": inp["url"], "expected": case["expected"]}
    if "payload" in inp:
        request["payload"] = inp["payload"]
    return [request]


def _call(request, payload):
    url = zstr(request["url"])
    if request["method"] == "get":
        return f"api.get({url}, {payload or 'null'})"
    return f"api.post({url}, {payload})"


def _check(request, payload):
    call = _call(request, payload)
    expected = request["expected"]
    if set(expected) == {"error"}:
        return f"try testing.expectError(error.{expected['error']}, {call});\n"
    return f"try expectResponse(\n{_literal(expected)}, try {call});\n"


def _transient(case):
    """Every input lives in a buffer that is overwritten as soon as the call returns."""
    allocate = "try testing.allocator.dupe(u8,\n{});\ndefer testing.allocator.free({});\n"
    body = "const database = " + allocate.format(_literal(case["input"]["database"]), "database")
    body += "var api = try RestApi.init(testing.allocator, database);\n"
    body += "defer api.deinit();\n"
    body += "@memset(database, '#');\n"
    for index, request in enumerate(_requests(case), start=1):
        if "payload" not in request:
            body += "\n" + _check(request, None)
            continue
        name = f"payload_{index}"
        body += f"\nconst {name} = " + allocate.format(_literal(request["payload"]), name)
        body += _check(request, name)
        body += f"@memset({name}, '#');\n"
    return body


def _allocation_failures(case):
    calls = ""
    for request in _requests(case):
        payload = "\n" + _literal(request["payload"]) if "payload" in request else None
        calls += f"allocator.free(try {_call(request, payload)});\n"
    return f"""const scenario = struct {{
        fn run(allocator: std.mem.Allocator) anyerror!void {{
            var api = try RestApi.init(allocator,
            {_literal(case["input"]["database"])});
            defer api.deinit();
            {calls}
        }}
    }};
    try expectNoLeaksOnAllocationFailure(scenario.run);
"""


def gen_case(case):
    body = ""
    for line in case.get("comment", "").splitlines():
        body += f"// {line}\n"
    if case["property"] == "transientInput":
        return body + _transient(case)
    if case["property"] == "allocationFailures":
        return body + _allocation_failures(case)

    body += f"var api = try RestApi.init(testing.allocator,\n{_literal(case['input']['database'])});\n"
    body += "defer api.deinit();\n"
    for request in _requests(case):
        payload = "\n" + _literal(request["payload"]) if "payload" in request else None
        body += "\n" + _check(request, payload)
    return body
