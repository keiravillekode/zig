# Instructions append

## Function signature

Instead of command-line arguments, `grep` receives the search string, a `Flags` struct with one `bool` field per flag, and a slice of file names.
The file names are relative to the directory `dir`, and the files are read through the `std.Io` interface `io`.

## Files

A file consists of lines separated by `\n`.
The last line of a file may or may not be followed by a `\n`.
Lines may be empty, and they may be arbitrarily long.
If a file cannot be read, return the error.

## Output

Return the selected lines as a single string in which every line, including the last one, is followed by `\n`.
When no lines are selected, return an empty string.
The caller owns the returned memory, and frees it with the `allocator` it passed in.
