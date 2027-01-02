const std = @import("std");
const mem = std.mem;

/// A reactive system of cells that hold values of type `T`.
pub fn Reactor(comptime T: type) type {
    return struct {
        const Self = @This();

        /// A handle to a cell of this reactor, either an input cell or a compute cell.
        /// The tests only pass handles around, so you may define this type differently.
        pub const Cell = enum(usize) { _ };

        /// Identifies a callback among the callbacks of its cell.
        /// The tests only pass ids around, so you may define this type differently.
        pub const CallbackId = enum(usize) { _ };

        pub const ComputeFn = *const fn (inputs: []const T) T;
        pub const CallbackFn = *const fn (context: *anyopaque, value: T) void;

        // This struct, as well as its fields and methods, needs to be implemented.

        /// Creates a reactor without cells, which allocates with `allocator`.
        pub fn init(allocator: mem.Allocator) Self {
            _ = allocator;
            @compileError("please implement the init method");
        }

        /// Frees all the cells and callbacks.
        pub fn deinit(self: *Self) void {
            _ = self;
            @compileError("please implement the deinit method");
        }

        /// Creates a cell whose value is set by the caller.
        pub fn createInput(self: *Self, initial: T) mem.Allocator.Error!Cell {
            _ = self;
            _ = initial;
            @compileError("please implement the createInput method");
        }

        /// Creates a cell whose value is `function` applied to the values of `dependencies`.
        /// The slice `dependencies` is only valid during the call.
        pub fn createCompute(
            self: *Self,
            dependencies: []const Cell,
            function: ComputeFn,
        ) mem.Allocator.Error!Cell {
            _ = self;
            _ = dependencies;
            _ = function;
            @compileError("please implement the createCompute method");
        }

        pub fn value(self: *const Self, cell: Cell) T {
            _ = self;
            _ = cell;
            @compileError("please implement the value method");
        }

        /// Sets the value of an input cell, updates the compute cells, and then calls
        /// the callbacks of each cell whose value has changed.
        pub fn setValue(self: *Self, cell: Cell, new_value: T) void {
            _ = self;
            _ = cell;
            _ = new_value;
            @compileError("please implement the setValue method");
        }

        /// Registers `function` to be called with `context` and the new value of `cell`
        /// whenever that value has changed.
        pub fn addCallback(
            self: *Self,
            cell: Cell,
            context: *anyopaque,
            function: CallbackFn,
        ) mem.Allocator.Error!CallbackId {
            _ = self;
            _ = cell;
            _ = context;
            _ = function;
            @compileError("please implement the addCallback method");
        }

        /// Does nothing when the callback has been removed already.
        pub fn removeCallback(self: *Self, cell: Cell, id: CallbackId) void {
            _ = self;
            _ = cell;
            _ = id;
            @compileError("please implement the removeCallback method");
        }
    };
}
