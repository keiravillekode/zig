# Instructions append

## Reactor

`Reactor(T)` is a reactive system whose cells hold values of type `T`.
The tests use integers, floats, booleans and a struct, so compare values with `std.meta.eql` rather than `==`.

A reactor owns its cells.
`createInput` and `createCompute` return a `Cell`, which is a handle that remains valid until the reactor's `deinit`.
Everything the reactor allocates comes from the allocator given to `init`, and is freed by `deinit`.
When an allocation fails, the function returns `error.OutOfMemory`, and the reactor remains usable and leaks nothing.

## Compute cells

A compute cell is created from a slice of the cells it depends on and a function.
The function is called with the values of those cells, in the same order.
A cell can only depend on cells that exist already, so dependencies never form a cycle.
The slice of dependencies belongs to the caller, who may change or free it as soon as `createCompute` returns.

## Setting a value

`setValue` is only called with input cells, and cannot fail.
This means that any memory needed to propagate a change has to be allocated beforehand, when cells and callbacks are created.
There can be very many paths from an input cell to a compute cell, so make sure each cell is computed only once per change.

## Callbacks

A callback is a function pointer together with a `context` pointer that is passed back to the function, along with the cell's new value.
The context is how the function reaches its state, as function pointers in Zig cannot capture variables.
Callbacks are called during `setValue`, once every cell has its new value, so a callback may read any cell.
A callback must not change the reactor.

`addCallback` returns an id that is unique among the callbacks ever added to that cell.
`removeCallback` does nothing when the callback has already been removed.
