const std = @import("std");
const testing = std.testing;

const RestApi = @import("rest_api.zig").RestApi;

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
        std.debug.print("\nresponse is not valid JSON ({t}):\n{s}\n", .{ err, actual });
        return error.TestExpectedEqual;
    };
    if (!jsonEql(expected_value, actual_value)) {
        std.debug.print("\nexpected response:\n{s}\nactual response:\n{s}\n", .{ expected, actual });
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
            std.debug.print("\nleaked {d} bytes when allocation number {d} failed\n", .{
                failing.allocated_bytes - failing.freed_bytes,
                fail_index + 1,
            });
            return error.MemoryLeakDetected;
        }
    }
}

test "no users" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[]}
    , try api.get("/users", null));
}

test "add user" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"name":"Adam","owes":{},"owed_by":{},"balance":0.0}
    , try api.post("/add",
        \\{"user":"Adam"}
    ));
}

test "get single user" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    , try api.get("/users",
        \\{"users":["Bob"]}
    ));
}

test "both users have 0 balance" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{"Bob":3.0},"balance":3.0},
        \\  {"name":"Bob","owes":{"Adam":3.0},"owed_by":{},"balance":-3.0}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":3.0}
    ));
}

test "borrower has negative balance" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{"Chuck":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{"Bob":3.0},"balance":3.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{"Bob":3.0},"balance":3.0},
        \\  {"name":"Bob","owes":{"Adam":3.0,"Chuck":3.0},"owed_by":{},"balance":-6.0}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":3.0}
    ));
}

test "lender has negative balance" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{"Chuck":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{"Bob":3.0},"balance":3.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Bob","owes":{"Chuck":3.0},"owed_by":{"Adam":3.0},"balance":0.0}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Bob","borrower":"Adam","amount":3.0}
    ));
}

test "lender owes borrower" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":1.0},"owed_by":{},"balance":-1.0},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":1.0},"balance":1.0}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":2.0}
    ));
}

test "lender owes borrower less than new loan" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{"Bob":1.0},"balance":1.0},
        \\  {"name":"Bob","owes":{"Adam":1.0},"owed_by":{},"balance":-1.0}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":4.0}
    ));
}

test "lender owes borrower same as new loan" {
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":3.0}
    ));
}

test "added user is listed afterwards" {
    // Catches solutions that build the response to `/add` without storing the new user.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"name":"Adam","owes":{},"owed_by":{},"balance":0.0}
    , try api.post("/add",
        \\{"user":"Adam"}
    ));

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    , try api.get("/users", null));
}

test "all users are listed sorted by name" {
    // Catches solutions that list the users in the order in which they were added.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Chuck","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"name":"Bob","owes":{},"owed_by":{},"balance":0.0}
    , try api.post("/add",
        \\{"user":"Bob"}
    ));

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    , try api.get("/users", null));
}

test "requested users are listed sorted by name" {
    // Catches solutions that list the users in the order of the payload.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    , try api.get("/users",
        \\{"users":["Chuck","Adam"]}
    ));
}

test "loan is remembered" {
    // Catches solutions that build the response to `/iou` without storing the loan,
    // and solutions that store it for only one of the two users.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Chuck":5.25},"owed_by":{},"balance":-5.25},
        \\  {"name":"Chuck","owes":{},"owed_by":{"Adam":5.25},"balance":5.25}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Chuck","borrower":"Adam","amount":5.25}
    ));

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Chuck":5.25},"owed_by":{},"balance":-5.25},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{"Adam":5.25},"balance":5.25}
        \\]}
    , try api.get("/users", null));
}

test "amount is not truncated to a lower cent" {
    // Catches solutions that convert an amount to cents by truncating:
    // 0.29 * 100 is 28.999999999999996 in floating point, which truncates to 28 cents.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{"Bob":0.29},"balance":0.29},
        \\  {"name":"Bob","owes":{"Adam":0.29},"owed_by":{},"balance":-0.29}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":0.29}
    ));
}

test "small loans cancel a debt exactly" {
    // Catches solutions that add up amounts in floating point: 0.3 - 0.1 - 0.2 is not zero,
    // so a debt of a tiny fraction of a cent would remain instead of the debt disappearing.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":0.3},"owed_by":{},"balance":-0.3},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":0.3},"balance":0.3}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":0.2},"owed_by":{},"balance":-0.2},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":0.2},"balance":0.2}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":0.1}
    ));

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":0.2}
    ));
}

test "names are escaped in JSON" {
    // Catches solutions that write names into the response without JSON string escaping.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try expectResponse(
        \\{"name":"Robert \"Bob\" O'Neil \\ Sons","owes":{},"owed_by":{},"balance":0.0}
    , try api.post("/add",
        \\{"user":"Robert \"Bob\" O'Neil \\ Sons"}
    ));

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Robert \"Bob\" O'Neil \\ Sons":2.75},"owed_by":{},"balance":-2.75},
        \\  {"name":"Robert \"Bob\" O'Neil \\ Sons","owes":{},"owed_by":{"Adam":2.75},"balance":2.75}
        \\]}
    , try api.post("/iou",
        \\{"lender":"Robert \"Bob\" O'Neil \\ Sons","borrower":"Adam","amount":2.75}
    ));
}

test "adding an existing user is an error" {
    // Catches solutions that add a second user of the same name, or that reset the debts of the existing one.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0}
        \\]}
    );
    defer api.deinit();

    try testing.expectError(error.DuplicateUser, api.post("/add",
        \\{"user":"Adam"}
    ));

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0}
        \\]}
    , try api.get("/users", null));
}

test "getting an unknown user is an error" {
    // Catches solutions that skip unknown names, or invent a user for them.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try testing.expectError(error.UnknownUser, api.get("/users",
        \\{"users":["Adam","Bob"]}
    ));
}

test "loan involving an unknown user is an error and changes nothing" {
    // Catches solutions that record one side of the loan before noticing that the other user is unknown,
    // and solutions that add the unknown user.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try testing.expectError(error.UnknownUser, api.post("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":3.0}
    ));

    try testing.expectError(error.UnknownUser, api.post("/iou",
        \\{"lender":"Bob","borrower":"Adam","amount":3.0}
    ));

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    , try api.get("/users", null));
}

test "unknown URL is an error" {
    // Catches solutions that treat every GET as `/users`, or every POST that is not `/add` as `/iou`.
    // `/add` and `/iou` exist for POST only, and `/users` for GET only.
    var api = try RestApi.init(testing.allocator,
        \\{"users":[
        \\  {"name":"Adam","owes":{},"owed_by":{},"balance":0.0},
        \\  {"name":"Bob","owes":{},"owed_by":{},"balance":0.0}
        \\]}
    );
    defer api.deinit();

    try testing.expectError(error.NotFound, api.get("/iou",
        \\{"lender":"Adam","borrower":"Bob","amount":3.0}
    ));

    try testing.expectError(error.NotFound, api.get("/user", null));

    try testing.expectError(error.NotFound, api.post("/users",
        \\{"users":["Adam"]}
    ));

    try testing.expectError(error.NotFound, api.post("/iou/",
        \\{"lender":"Adam","borrower":"Bob","amount":3.0}
    ));
}

test "database and payloads are not referenced after the call returns" {
    // Catches solutions that keep slices of the database or of a payload (for example the names that
    // `std.json` parsed without copying them) instead of copies: each buffer is overwritten after its call.
    const database = try testing.allocator.dupe(u8,
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0},"owed_by":{},"balance":-3.0},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0}
        \\]}
    );
    defer testing.allocator.free(database);
    var api = try RestApi.init(testing.allocator, database);
    defer api.deinit();
    @memset(database, '#');

    const payload_1 = try testing.allocator.dupe(u8,
        \\{"user":"Chuck"}
    );
    defer testing.allocator.free(payload_1);
    try expectResponse(
        \\{"name":"Chuck","owes":{},"owed_by":{},"balance":0.0}
    , try api.post("/add", payload_1));
    @memset(payload_1, '#');

    const payload_2 = try testing.allocator.dupe(u8,
        \\{"lender":"Chuck","borrower":"Adam","amount":1.5}
    );
    defer testing.allocator.free(payload_2);
    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0,"Chuck":1.5},"owed_by":{},"balance":-4.5},
        \\  {"name":"Chuck","owes":{},"owed_by":{"Adam":1.5},"balance":1.5}
        \\]}
    , try api.post("/iou", payload_2));
    @memset(payload_2, '#');

    const payload_3 = try testing.allocator.dupe(u8,
        \\{"users":["Chuck","Bob"]}
    );
    defer testing.allocator.free(payload_3);
    try expectResponse(
        \\{"users":[
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{"Adam":1.5},"balance":1.5}
        \\]}
    , try api.get("/users", payload_3));
    @memset(payload_3, '#');

    try expectResponse(
        \\{"users":[
        \\  {"name":"Adam","owes":{"Bob":3.0,"Chuck":1.5},"owed_by":{},"balance":-4.5},
        \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0},
        \\  {"name":"Chuck","owes":{},"owed_by":{"Adam":1.5},"balance":1.5}
        \\]}
    , try api.get("/users", null));
}

test "no memory is leaked when an allocation fails" {
    // Catches leaks and double frees on the error paths: the scenario is repeated, failing a different
    // allocation each time, and every failed run must return `error.OutOfMemory` without leaking.
    const scenario = struct {
        fn run(allocator: std.mem.Allocator) anyerror!void {
            var api = try RestApi.init(allocator,
                \\{"users":[
                \\  {"name":"Adam","owes":{"Bob":3.0},"owed_by":{},"balance":-3.0},
                \\  {"name":"Bob","owes":{},"owed_by":{"Adam":3.0},"balance":3.0}
                \\]}
            );
            defer api.deinit();
            allocator.free(try api.post("/add",
                \\{"user":"Chuck"}
            ));
            allocator.free(try api.post("/iou",
                \\{"lender":"Chuck","borrower":"Adam","amount":1.5}
            ));
            allocator.free(try api.post("/iou",
                \\{"lender":"Adam","borrower":"Bob","amount":3.0}
            ));
            allocator.free(try api.get("/users",
                \\{"users":["Chuck","Bob"]}
            ));
            allocator.free(try api.get("/users", null));
        }
    };
    try expectNoLeaksOnAllocationFailure(scenario.run);
}
