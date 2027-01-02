# Instructions append

## Refactoring

`ledger.zig` already contains a working implementation, and all the tests pass.
Your task is to rewrite it so that it is easy to read and to change, while the tests keep passing.
The tests use the public declarations `Currency`, `Locale`, `Date`, `Entry` and `formatEntries`, so keep their names and fields.

## Output

`formatEntries` returns the table as a single string in which every line, including the last one, is followed by `\n`.
The entries are ordered by date, then by description (comparing bytes), then by amount.
The descriptions in the tests are ASCII.
An amount that is too wide for its column is printed in full, so its line is longer than the others.

## Memory

`formatEntries` returns a newly allocated string, which the caller frees with the allocator passed to `formatEntries`.
The tests use `std.testing.allocator`, which reports memory that was not freed, and they also check that nothing is leaked when an allocation fails.
