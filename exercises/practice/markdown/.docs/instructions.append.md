# Instructions append

## Refactoring

`markdown.zig` already contains a working implementation, and all the tests pass.
Your task is to rewrite it so that it is easy to read and to change, while the tests keep passing.

## Memory

`parse` returns a newly allocated string, which the caller frees with the allocator passed to `parse`.
The tests use `std.testing.allocator`, which reports memory that was not freed.
