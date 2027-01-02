const std = @import("std");
const testing = std.testing;

const react = @import("react.zig");

const Reactor = react.Reactor;

const Vector = struct { x: i32, y: i32 };

/// A callback context that records the values that the callback is called with.
fn Recorder(comptime T: type) type {
    return struct {
        const Self = @This();

        values: [4]T = undefined,
        count: usize = 0,

        fn record(context: *anyopaque, value: T) void {
            const self: *Self = @ptrCast(@alignCast(context));
            if (self.count < self.values.len) self.values[self.count] = value;
            self.count += 1;
        }

        /// Checks the values recorded since the previous check.
        fn expectCalls(self: *Self, expected: []const T) !void {
            defer self.count = 0;
            try testing.expectEqual(expected.len, self.count);
            try testing.expectEqualSlices(T, expected, self.values[0..self.count]);
        }
    };
}

/// A callback context that records the value that `cell` has at the time of the call.
fn Observer(comptime T: type) type {
    return struct {
        const Self = @This();

        reactor: *const Reactor(T),
        cell: Reactor(T).Cell,
        recorder: Recorder(T) = .{},

        fn record(context: *anyopaque, _: T) void {
            const self: *Self = @ptrCast(@alignCast(context));
            Recorder(T).record(&self.recorder, self.reactor.value(self.cell));
        }

        fn expectCalls(self: *Self, expected: []const T) !void {
            try self.recorder.expectCalls(expected);
        }
    };
}

test "input cells have a value" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(10);
    try testing.expectEqual(10, reactor.value(input));
}

test "an input cell's value can be set" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(4);
    reactor.setValue(input, 20);
    try testing.expectEqual(20, reactor.value(input));
}

test "compute cells calculate initial value" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    try testing.expectEqual(2, reactor.value(output));
}

test "compute cells take inputs in the right order" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const one = try reactor.createInput(1);
    const two = try reactor.createInput(2);
    const output = try reactor.createCompute(&.{ one, two }, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + inputs[1] * 10;
        }
    }.compute);
    try testing.expectEqual(21, reactor.value(output));
}

test "compute cells update value when dependencies are changed" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    reactor.setValue(input, 3);
    try testing.expectEqual(4, reactor.value(output));
}

test "compute cells can depend on other compute cells" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const times_two = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] * 2;
        }
    }.compute);
    const times_thirty = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] * 30;
        }
    }.compute);
    const output = try reactor.createCompute(&.{ times_two, times_thirty }, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + inputs[1];
        }
    }.compute);
    try testing.expectEqual(32, reactor.value(output));
    reactor.setValue(input, 3);
    try testing.expectEqual(96, reactor.value(output));
}

test "compute cells fire callbacks" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    reactor.setValue(input, 3);
    try callback1.expectCalls(&.{4});
}

test "callback cells only fire on change" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return if (inputs[0] < 3) 111 else 222;
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    reactor.setValue(input, 2);
    try callback1.expectCalls(&.{});
    reactor.setValue(input, 4);
    try callback1.expectCalls(&.{222});
}

test "callbacks do not report already reported values" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    reactor.setValue(input, 2);
    try callback1.expectCalls(&.{3});
    reactor.setValue(input, 3);
    try callback1.expectCalls(&.{4});
}

test "callbacks can fire from multiple cells" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const plus_one = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    const minus_one = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] - 1;
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    _ = try reactor.addCallback(plus_one, &callback1, Recorder(i32).record);
    var callback2: Recorder(i32) = .{};
    _ = try reactor.addCallback(minus_one, &callback2, Recorder(i32).record);
    reactor.setValue(input, 10);
    try callback1.expectCalls(&.{11});
    try callback2.expectCalls(&.{9});
}

test "callbacks can be added and removed" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(11);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    const callback1_id = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    var callback2: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback2, Recorder(i32).record);
    reactor.setValue(input, 31);
    try callback1.expectCalls(&.{32});
    try callback2.expectCalls(&.{32});
    reactor.removeCallback(output, callback1_id);
    var callback3: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback3, Recorder(i32).record);
    reactor.setValue(input, 41);
    try callback1.expectCalls(&.{});
    try callback2.expectCalls(&.{42});
    try callback3.expectCalls(&.{42});
}

test "removing a callback multiple times doesn't interfere with other callbacks" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    const callback1_id = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    var callback2: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback2, Recorder(i32).record);
    reactor.removeCallback(output, callback1_id);
    reactor.removeCallback(output, callback1_id);
    reactor.removeCallback(output, callback1_id);
    reactor.setValue(input, 2);
    try callback1.expectCalls(&.{});
    try callback2.expectCalls(&.{3});
}

test "callbacks should only be called once even if multiple dependencies change" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const plus_one = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    const minus_one1 = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] - 1;
        }
    }.compute);
    const minus_one2 = try reactor.createCompute(&.{minus_one1}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] - 1;
        }
    }.compute);
    const output = try reactor.createCompute(&.{ plus_one, minus_one2 }, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] * inputs[1];
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    reactor.setValue(input, 4);
    try callback1.expectCalls(&.{10});
}

test "callbacks should not be called if dependencies change but output value doesn't change" {
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const plus_one = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    const minus_one = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] - 1;
        }
    }.compute);
    const always_two = try reactor.createCompute(&.{ plus_one, minus_one }, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] - inputs[1];
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    _ = try reactor.addCallback(always_two, &callback1, Recorder(i32).record);
    reactor.setValue(input, 2);
    try callback1.expectCalls(&.{});
    reactor.setValue(input, 3);
    try callback1.expectCalls(&.{});
    reactor.setValue(input, 4);
    try callback1.expectCalls(&.{});
    reactor.setValue(input, 5);
    try callback1.expectCalls(&.{});
}

test "compute cells can take more than two inputs" {
    // The other tests use at most two inputs: the number of inputs must not be fixed.
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const ones = try reactor.createInput(1);
    const tens = try reactor.createInput(2);
    const hundreds = try reactor.createInput(3);
    const thousands = try reactor.createInput(4);
    const myriads = try reactor.createInput(5);
    const output = try reactor.createCompute(&.{ ones, tens, hundreds, thousands, myriads }, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 10 * inputs[1] + 100 * inputs[2] + 1000 * inputs[3] + 10_000 * inputs[4];
        }
    }.compute);
    try testing.expectEqual(54_321, reactor.value(output));
    reactor.setValue(hundreds, 0);
    try testing.expectEqual(54_021, reactor.value(output));
    reactor.setValue(myriads, 9);
    try testing.expectEqual(94_021, reactor.value(output));
}

test "compute cells keep their own list of inputs" {
    // The slice given to createCompute is overwritten afterwards: the reactor must have copied it.
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const one = try reactor.createInput(1);
    const two = try reactor.createInput(2);
    var output_inputs = [_]Reactor(i32).Cell{ one, two };
    const output = try reactor.createCompute(&output_inputs, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + inputs[1] * 10;
        }
    }.compute);
    output_inputs = .{ two, two };
    try testing.expectEqual(21, reactor.value(output));
    var callback1: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    reactor.setValue(one, 5);
    try callback1.expectCalls(&.{25});
    try testing.expectEqual(25, reactor.value(output));
    reactor.setValue(two, 7);
    try callback1.expectCalls(&.{75});
    try testing.expectEqual(75, reactor.value(output));
}

test "callbacks report a change back to an earlier value" {
    // The value changes before the callback is added, and then returns to its first value: a change is relative to the previous stable state, not to the value last seen by a callback.
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    reactor.setValue(input, 2);
    var callback1: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    reactor.setValue(input, 1);
    try callback1.expectCalls(&.{2});
    reactor.setValue(input, 2);
    try callback1.expectCalls(&.{3});
    reactor.setValue(input, 2);
    try callback1.expectCalls(&.{});
}

test "removing a callback again doesn't remove a callback that was added later" {
    // Catches callback ids that are reused, such as the number of callbacks the cell has at the time.
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const output = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    var callback1: Recorder(i32) = .{};
    const callback1_id = try reactor.addCallback(output, &callback1, Recorder(i32).record);
    var callback2: Recorder(i32) = .{};
    const callback2_id = try reactor.addCallback(output, &callback2, Recorder(i32).record);
    reactor.removeCallback(output, callback1_id);
    var callback3: Recorder(i32) = .{};
    _ = try reactor.addCallback(output, &callback3, Recorder(i32).record);
    reactor.removeCallback(output, callback2_id);
    reactor.removeCallback(output, callback2_id);
    reactor.removeCallback(output, callback1_id);
    reactor.setValue(input, 2);
    try callback1.expectCalls(&.{});
    try callback2.expectCalls(&.{});
    try callback3.expectCalls(&.{3});
}

test "callbacks are called when every cell has its new value" {
    // Each callback reads another cell: a callback called while values still propagate sees a stale value there.
    var reactor: Reactor(i32) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    const plus_one = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + 1;
        }
    }.compute);
    const times_two = try reactor.createCompute(&.{input}, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] * 2;
        }
    }.compute);
    const sum = try reactor.createCompute(&.{ plus_one, times_two }, struct {
        fn compute(inputs: []const i32) i32 {
            return inputs[0] + inputs[1];
        }
    }.compute);
    var callback1: Observer(i32) = .{ .reactor = &reactor, .cell = sum };
    _ = try reactor.addCallback(plus_one, &callback1, Observer(i32).record);
    var callback2: Observer(i32) = .{ .reactor = &reactor, .cell = times_two };
    _ = try reactor.addCallback(plus_one, &callback2, Observer(i32).record);
    var callback3: Observer(i32) = .{ .reactor = &reactor, .cell = plus_one };
    _ = try reactor.addCallback(times_two, &callback3, Observer(i32).record);
    var callback4: Observer(i32) = .{ .reactor = &reactor, .cell = input };
    _ = try reactor.addCallback(sum, &callback4, Observer(i32).record);
    reactor.setValue(input, 5);
    try callback1.expectCalls(&.{16});
    try callback2.expectCalls(&.{10});
    try callback3.expectCalls(&.{6});
    try callback4.expectCalls(&.{5});
    reactor.setValue(input, 7);
    try callback1.expectCalls(&.{22});
    try callback2.expectCalls(&.{14});
    try callback3.expectCalls(&.{8});
    try callback4.expectCalls(&.{7});
}

test "many paths lead from an input to a compute cell" {
    // There are 2^51 paths from the input to the output: each cell must be computed once per change, not once per path.
    var reactor: Reactor(i64) = .init(testing.allocator);
    defer reactor.deinit();
    const input = try reactor.createInput(1);
    var left = input;
    var right = input;
    for (0..50) |_| {
        const sum = try reactor.createCompute(&.{ left, right }, struct {
            fn compute(inputs: []const i64) i64 {
                return inputs[0] + inputs[1];
            }
        }.compute);
        right = try reactor.createCompute(&.{ left, right }, struct {
            fn compute(inputs: []const i64) i64 {
                return inputs[0] + inputs[1];
            }
        }.compute);
        left = sum;
    }
    const output = try reactor.createCompute(&.{ left, right }, struct {
        fn compute(inputs: []const i64) i64 {
            return inputs[0] + inputs[1];
        }
    }.compute);
    try testing.expectEqual(2_251_799_813_685_248, reactor.value(output));
    var callback1: Recorder(i64) = .{};
    _ = try reactor.addCallback(output, &callback1, Recorder(i64).record);
    reactor.setValue(input, 3);
    try callback1.expectCalls(&.{6_755_399_441_055_744});
    try testing.expectEqual(6_755_399_441_055_744, reactor.value(output));
    reactor.setValue(input, -4_096);
    try callback1.expectCalls(&.{-9_223_372_036_854_775_808});
    try testing.expectEqual(-9_223_372_036_854_775_808, reactor.value(output));
}

test "reactor of floats" {
    // The reactor is generic over the type of its values.
    var reactor: Reactor(f64) = .init(testing.allocator);
    defer reactor.deinit();
    const width = try reactor.createInput(1.5);
    const height = try reactor.createInput(4.0);
    const area = try reactor.createCompute(&.{ width, height }, struct {
        fn compute(inputs: []const f64) f64 {
            return inputs[0] * inputs[1];
        }
    }.compute);
    const is_large = try reactor.createCompute(&.{area}, struct {
        fn compute(inputs: []const f64) f64 {
            return if (inputs[0] > 10.0) 1.0 else 0.0;
        }
    }.compute);
    try testing.expectEqual(6.0, reactor.value(area));
    var callback1: Recorder(f64) = .{};
    _ = try reactor.addCallback(area, &callback1, Recorder(f64).record);
    var callback2: Recorder(f64) = .{};
    _ = try reactor.addCallback(is_large, &callback2, Recorder(f64).record);
    reactor.setValue(width, 2.25);
    try callback1.expectCalls(&.{9.0});
    try callback2.expectCalls(&.{});
    reactor.setValue(height, 8.0);
    try callback1.expectCalls(&.{18.0});
    try callback2.expectCalls(&.{1.0});
    reactor.setValue(width, 0.5);
    try callback1.expectCalls(&.{4.0});
    try callback2.expectCalls(&.{0.0});
}

test "reactor of booleans" {
    // The reactor is generic over the type of its values.
    var reactor: Reactor(bool) = .init(testing.allocator);
    defer reactor.deinit();
    const a = try reactor.createInput(false);
    const b = try reactor.createInput(true);
    const either = try reactor.createCompute(&.{ a, b }, struct {
        fn compute(inputs: []const bool) bool {
            return inputs[0] or inputs[1];
        }
    }.compute);
    const both = try reactor.createCompute(&.{ a, b }, struct {
        fn compute(inputs: []const bool) bool {
            return inputs[0] and inputs[1];
        }
    }.compute);
    const exactly_one = try reactor.createCompute(&.{ either, both }, struct {
        fn compute(inputs: []const bool) bool {
            return inputs[0] and !inputs[1];
        }
    }.compute);
    try testing.expectEqual(true, reactor.value(exactly_one));
    var callback1: Recorder(bool) = .{};
    _ = try reactor.addCallback(either, &callback1, Recorder(bool).record);
    var callback2: Recorder(bool) = .{};
    _ = try reactor.addCallback(both, &callback2, Recorder(bool).record);
    var callback3: Recorder(bool) = .{};
    _ = try reactor.addCallback(exactly_one, &callback3, Recorder(bool).record);
    reactor.setValue(a, true);
    try callback1.expectCalls(&.{});
    try callback2.expectCalls(&.{true});
    try callback3.expectCalls(&.{false});
    reactor.setValue(b, false);
    try callback1.expectCalls(&.{});
    try callback2.expectCalls(&.{false});
    try callback3.expectCalls(&.{true});
    reactor.setValue(a, false);
    try callback1.expectCalls(&.{false});
    try callback2.expectCalls(&.{});
    try callback3.expectCalls(&.{false});
}

test "reactor of structs" {
    // The reactor is generic over the type of its values: structs cannot be compared with `==`.
    var reactor: Reactor(Vector) = .init(testing.allocator);
    defer reactor.deinit();
    const position = try reactor.createInput(.{ .x = 1, .y = 2 });
    const offset = try reactor.createInput(.{ .x = 10, .y = 20 });
    const moved = try reactor.createCompute(&.{ position, offset }, struct {
        fn compute(inputs: []const Vector) Vector {
            return .{ .x = inputs[0].x + inputs[1].x, .y = inputs[0].y + inputs[1].y };
        }
    }.compute);
    const flattened = try reactor.createCompute(&.{moved}, struct {
        fn compute(inputs: []const Vector) Vector {
            return .{ .x = inputs[0].x, .y = 0 };
        }
    }.compute);
    try testing.expectEqual(Vector{ .x = 11, .y = 22 }, reactor.value(moved));
    var callback1: Recorder(Vector) = .{};
    _ = try reactor.addCallback(moved, &callback1, Recorder(Vector).record);
    var callback2: Recorder(Vector) = .{};
    _ = try reactor.addCallback(flattened, &callback2, Recorder(Vector).record);
    reactor.setValue(offset, .{ .x = 10, .y = 30 });
    try callback1.expectCalls(&.{.{ .x = 11, .y = 32 }});
    try callback2.expectCalls(&.{});
    reactor.setValue(position, .{ .x = -1, .y = 2 });
    try callback1.expectCalls(&.{.{ .x = 9, .y = 32 }});
    try callback2.expectCalls(&.{.{ .x = 9, .y = 0 }});
    reactor.setValue(position, .{ .x = -1, .y = 2 });
    try callback1.expectCalls(&.{});
    try callback2.expectCalls(&.{});
    try testing.expectEqual(Vector{ .x = 9, .y = 0 }, reactor.value(flattened));
}

test "no memory is leaked when an allocation fails" {
    // Every allocation in turn is made to fail: what was allocated before it must still be freed, exactly once.
    const run = struct {
        fn run(allocator: std.mem.Allocator) anyerror!void {
            var reactor: Reactor(i32) = .init(allocator);
            defer reactor.deinit();
            const one = try reactor.createInput(1);
            const two = try reactor.createInput(2);
            const sum = try reactor.createCompute(&.{ one, two }, struct {
                fn compute(inputs: []const i32) i32 {
                    return inputs[0] + inputs[1];
                }
            }.compute);
            const product = try reactor.createCompute(&.{ sum, two }, struct {
                fn compute(inputs: []const i32) i32 {
                    return inputs[0] * inputs[1];
                }
            }.compute);
            var callback1: Recorder(i32) = .{};
            _ = try reactor.addCallback(sum, &callback1, Recorder(i32).record);
            var callback2: Recorder(i32) = .{};
            const callback2_id = try reactor.addCallback(product, &callback2, Recorder(i32).record);
            var callback3: Recorder(i32) = .{};
            _ = try reactor.addCallback(product, &callback3, Recorder(i32).record);
            reactor.removeCallback(product, callback2_id);
            reactor.setValue(one, 3);
            try callback1.expectCalls(&.{5});
            try callback2.expectCalls(&.{});
            try callback3.expectCalls(&.{10});
            try testing.expectEqual(10, reactor.value(product));
        }
    }.run;
    try testing.checkAllAllocationFailures(testing.allocator, run, .{});
}
