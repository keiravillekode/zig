# Instructions append

## A generic set

`Set(T)` is a function that returns the type of a set whose elements have the type `T`.
The tests use sets of integers of several sizes, of enum values, and of structs with integer fields.
They do not use floats or slices, so you are free to compare elements with `==` or [`std.meta.eql`][eql], or to hash them with [`std.hash.autoHash`][auto-hash].
Please do not build your set on top of the hash maps or bit sets of the standard library: the point of this exercise is to write your own.
Keeping the elements in a slice or a `std.ArrayList` is fine.

## Memory

`init` is given the allocator that the set uses for as long as it lives, and `deinit` frees everything the set holds.
`intersectWith`, `differenceWith`, and `unionWith` return a new set that uses the same allocator as the set they are called on.
The new set shares no memory with the two sets it was made from, which are left unchanged, and the caller must call `deinit` on all three.
If an allocation fails, return the error without leaking memory, and leave any existing set in a state where `deinit` is still safe to call.

[eql]: https://ziglang.org/documentation/master/std/#std.meta.eql
[auto-hash]: https://ziglang.org/documentation/master/std/#std.hash.autoHash
