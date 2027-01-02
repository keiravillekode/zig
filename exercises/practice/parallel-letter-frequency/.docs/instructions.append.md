# Instructions append

## Letters

A text is a slice of bytes.
Count the ASCII letters `a` to `z`, treating an uppercase letter as its lowercase letter.
Ignore every other byte, including the bytes of UTF-8 encoded letters outside ASCII.

## Parallelism

Use the `std.Io` interface `io` to count the letters of several texts at the same time, for example with a `std.Io.Group`.
Take care that tasks do not update the same memory without synchronization.

## Memory

You may use `allocator` for any memory you need while counting, and must free that memory before returning, also when returning an error.
Allocators are not thread-safe in general, so only allocate and free on the calling thread, not in the tasks you start.
