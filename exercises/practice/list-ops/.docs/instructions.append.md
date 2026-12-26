# Instructions append

## Lists are slices

In this track a list is a slice, and every operation is generic over the element type `T`.
The tests call the operations with integers, floats, strings (slices of `u8`), and lists of lists.
`map` takes a second type `U` for the items of its result, and the folds take a type `Acc` for the accumulator: neither has to be the same as `T`.

## No existing functions

The point of this exercise is to write the loops yourself.
Please do not call the equivalents in the standard library, such as `std.mem.concat`, `std.mem.reverse`, or the methods of `std.ArrayList`.
Using an allocator to obtain the memory for a result is fine.

## Memory

`append`, `concat`, `filter`, `map`, and `reverse` return a newly allocated slice that the caller frees, even when it is empty or has the same items as an input.
The inputs must not be modified.
If an allocation fails, return the error without leaking any memory that was allocated along the way.

## Folds

The function passed to `foldl` and `foldr` takes the accumulator first and the list item second.
`foldl` visits the items from first to last, `foldr` from last to first.
Some tests fold a list of a million items, so prefer a loop to recursion: Zig does not guarantee that a recursive call is free of stack growth.
