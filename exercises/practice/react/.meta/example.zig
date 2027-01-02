const std = @import("std");
const mem = std.mem;

/// A reactive system of cells that hold values of type `T`.
pub fn Reactor(comptime T: type) type {
    return struct {
        const Self = @This();

        /// A handle to a cell: its position in `cells`.
        pub const Cell = enum(usize) { _ };

        /// Identifies a callback among those of its cell.
        pub const CallbackId = enum(usize) { _ };

        pub const ComputeFn = *const fn (inputs: []const T) T;
        pub const CallbackFn = *const fn (context: *anyopaque, value: T) void;

        const Callback = struct {
            id: CallbackId,
            context: *anyopaque,
            function: CallbackFn,
        };

        const Compute = struct {
            dependencies: []const Cell,
            /// Scratch space for the values of the dependencies.
            inputs: []T,
            function: ComputeFn,
        };

        const Node = struct {
            value: T,
            /// The value at the last stable state.
            settled: T,
            /// `null` for an input cell.
            compute: ?Compute = null,
            callbacks: std.ArrayList(Callback) = .empty,
            next_callback_id: usize = 0,
        };

        allocator: mem.Allocator,
        /// A cell only depends on cells created before it,
        /// so the order of creation is a valid order of evaluation.
        cells: std.ArrayList(Node) = .empty,

        /// Creates a reactor without cells, which allocates with `allocator`.
        pub fn init(allocator: mem.Allocator) Self {
            return .{ .allocator = allocator };
        }

        pub fn deinit(self: *Self) void {
            for (self.cells.items) |*node| {
                if (node.compute) |compute| {
                    self.allocator.free(compute.dependencies);
                    self.allocator.free(compute.inputs);
                }
                node.callbacks.deinit(self.allocator);
            }
            self.cells.deinit(self.allocator);
        }

        /// Creates a cell whose value is set by the caller.
        pub fn createInput(self: *Self, initial: T) mem.Allocator.Error!Cell {
            try self.cells.append(self.allocator, .{ .value = initial, .settled = initial });
            return @enumFromInt(self.cells.items.len - 1);
        }

        /// Creates a cell whose value is `function` applied to the values of `dependencies`.
        /// The slice `dependencies` is copied.
        pub fn createCompute(
            self: *Self,
            dependencies: []const Cell,
            function: ComputeFn,
        ) mem.Allocator.Error!Cell {
            const owned = try self.allocator.dupe(Cell, dependencies);
            errdefer self.allocator.free(owned);
            const inputs = try self.allocator.alloc(T, dependencies.len);
            errdefer self.allocator.free(inputs);

            const compute: Compute = .{ .dependencies = owned, .inputs = inputs, .function = function };
            const initial = self.evaluate(compute);
            try self.cells.append(self.allocator, .{ .value = initial, .settled = initial, .compute = compute });
            return @enumFromInt(self.cells.items.len - 1);
        }

        pub fn value(self: *const Self, cell: Cell) T {
            return self.cells.items[@intFromEnum(cell)].value;
        }

        /// Sets the value of an input cell, updates the compute cells, and then calls
        /// the callbacks of each cell whose value has changed.
        pub fn setValue(self: *Self, cell: Cell, new_value: T) void {
            const index = @intFromEnum(cell);
            const nodes = self.cells.items;
            std.debug.assert(nodes[index].compute == null);
            nodes[index].value = new_value;

            // Every cell is evaluated once, after all the cells it depends on.
            for (nodes[index + 1 ..]) |*node| {
                if (node.compute) |compute| node.value = self.evaluate(compute);
            }

            // The system is stable: report the cells that differ from the previous stable state.
            for (nodes[index..]) |*node| {
                if (std.meta.eql(node.value, node.settled)) continue;
                node.settled = node.value;
                for (node.callbacks.items) |callback| callback.function(callback.context, node.value);
            }
        }

        /// Registers `function` to be called with `context` and the new value of `cell`
        /// whenever that value has changed.
        pub fn addCallback(
            self: *Self,
            cell: Cell,
            context: *anyopaque,
            function: CallbackFn,
        ) mem.Allocator.Error!CallbackId {
            const node = &self.cells.items[@intFromEnum(cell)];
            const id: CallbackId = @enumFromInt(node.next_callback_id);
            try node.callbacks.append(self.allocator, .{ .id = id, .context = context, .function = function });
            node.next_callback_id += 1;
            return id;
        }

        /// Does nothing when the callback has been removed already.
        pub fn removeCallback(self: *Self, cell: Cell, id: CallbackId) void {
            const callbacks = &self.cells.items[@intFromEnum(cell)].callbacks;
            for (callbacks.items, 0..) |callback, i| {
                if (callback.id == id) {
                    _ = callbacks.orderedRemove(i);
                    return;
                }
            }
        }

        fn evaluate(self: *const Self, compute: Compute) T {
            for (compute.inputs, compute.dependencies) |*input, dependency| {
                input.* = self.value(dependency);
            }
            return compute.function(compute.inputs);
        }
    };
}
