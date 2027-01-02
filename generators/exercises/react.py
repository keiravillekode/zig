from lib import zbool, zfloat, zint

HEADER = """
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
"""

# The canonical data describes each compute function in pseudocode.
# A supplementary case gives a Zig expression instead.
_FUNCTIONS = {
    "if inputs[0] < 3 then 111 else 222": "if (inputs[0] < 3) 111 else 222",
}


def _value(value):
    if isinstance(value, bool):
        return zbool(value)
    if isinstance(value, float):
        return zfloat(value)
    if isinstance(value, dict):
        return ".{ " + ", ".join(f".{k} = {_value(v)}" for k, v in value.items()) + " }"
    return zint(value)


def _function(ty, expression):
    expression = _FUNCTIONS.get(expression, expression)
    return (
        "struct {\n"
        f"fn compute(inputs: []const {ty}) {ty} {{\n"
        f"return {expression};\n"
        "}\n"
        "}.compute"
    )


def _used_names(inp):
    used = set()
    for cell in inp["cells"]:
        used.update(cell.get("inputs", []))
        used.update(cell.get("overwrite_inputs_with", []))
        if "ladder_from" in cell:
            used.add(cell["ladder_from"])
    for op in inp["operations"]:
        used.add(op["cell"])
        if "observe" in op:
            used.add(op["observe"])
        if op["type"] == "remove_callback":
            used.add(op["name"] + "_id")
    return used


def _statements(case, allocator):
    inp = case["input"]
    ty = case.get("type", "i32")
    used = _used_names(inp)
    out = [
        f"var reactor: Reactor({ty}) = .init({allocator});\n",
        "defer reactor.deinit();\n",
    ]

    for cell in inp["cells"]:
        name = cell["name"]
        assert name in used, name
        if cell["type"] == "input":
            out.append(f"const {name} = try reactor.createInput({_value(cell['initial_value'])});\n")
        elif cell["type"] == "ladder":
            # Two cells on each level, each the sum of the two cells on the level below.
            source = cell["ladder_from"]
            function = _function(ty, "inputs[0] + inputs[1]")
            out.append(
                f"var left = {source};\n"
                f"var right = {source};\n"
                f"for (0..{zint(cell['levels'])}) |_| {{\n"
                f"const sum = try reactor.createCompute(&.{{ left, right }}, {function});\n"
                f"right = try reactor.createCompute(&.{{ left, right }}, {function});\n"
                "left = sum;\n"
                "}\n"
                f"const {name} = try reactor.createCompute(&.{{ left, right }}, {function});\n"
            )
        else:
            assert cell["type"] == "compute"
            function = _function(ty, cell["compute_function"])
            inputs = ", ".join(cell["inputs"])
            if "overwrite_inputs_with" in cell:
                others = ", ".join(cell["overwrite_inputs_with"])
                out.append(
                    f"var {name}_inputs = [_]Reactor({ty}).Cell{{ {inputs} }};\n"
                    f"const {name} = try reactor.createCompute(&{name}_inputs, {function});\n"
                    f"{name}_inputs = .{{ {others} }};\n"
                )
            else:
                out.append(f"const {name} = try reactor.createCompute(&.{{ {inputs} }}, {function});\n")

    callbacks = []
    for op in inp["operations"]:
        kind = op["type"]
        if kind == "expect_cell_value":
            expected = _value(op["value"])
            if isinstance(op["value"], dict):
                expected = ty + expected[1:]  # an anonymous struct literal has a type of its own
            out.append(f"try testing.expectEqual({expected}, reactor.value({op['cell']}));\n")
        elif kind == "add_callback":
            name = op["name"]
            callbacks.append(name)
            if "observe" in op:
                context = f"Observer({ty})"
                out.append(f"var {name}: {context} = .{{ .reactor = &reactor, .cell = {op['observe']} }};\n")
            else:
                context = f"Recorder({ty})"
                out.append(f"var {name}: {context} = .{{}};\n")
            target = f"const {name}_id" if f"{name}_id" in used else "_"
            out.append(f"{target} = try reactor.addCallback({op['cell']}, &{name}, {context}.record);\n")
        elif kind == "remove_callback":
            out.append(f"reactor.removeCallback({op['cell']}, {op['name']}_id);\n")
        else:
            assert kind == "set_value"
            out.append(f"reactor.setValue({op['cell']}, {_value(op['value'])});\n")
            called = op.get("expect_callbacks", {})
            not_called = op.get("expect_callbacks_not_to_be_called", [])
            # Every callback is checked after every change, so that no call goes unnoticed.
            for name in callbacks:
                assert not (name in called and name in not_called)
                if name in called:
                    out.append(f"try {name}.expectCalls(&.{{{_value(called[name])}}});\n")
                else:
                    out.append(f"try {name}.expectCalls(&.{{}});\n")
            assert set(called) | set(not_called) <= set(callbacks)
    return "".join(out)


def gen_case(case):
    comment = f"// {case['comment']}\n" if case.get("comment") else ""
    if not case.get("allocationFailures"):
        return comment + _statements(case, "testing.allocator")
    return (
        comment
        + "const run = struct {\n"
        + "fn run(allocator: std.mem.Allocator) anyerror!void {\n"
        + _statements(case, "allocator")
        + "}\n"
        + "}.run;\n"
        + "try testing.checkAllAllocationFailures(testing.allocator, run, .{});\n"
    )
