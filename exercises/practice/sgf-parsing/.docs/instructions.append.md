# Instructions append

## The tree

`parse` returns a `Tree`, whose `root` is the first node of the input.
The `properties` of a `Node` are in the order they appear in the input, and so are the `values` of a `Property`.
A node that is followed by another node has that node as its only child.
A node that is followed by variations has the first node of each variation as its children.

## Memory

The tree owns all of its keys, values and nodes: the caller frees them all by calling `deinit`.
The tree must stay valid after the input string is changed or freed, so it must not hold slices of the input.
No memory may be leaked when `parse` returns an error, including `error.OutOfMemory`.
An [arena allocator][arena] is a convenient way to free everything at once.

## Error handling

The input may be malformed or cut short, and `parse` must never read past its end.
The doc comments of `ParseError` say when to return each error.

[arena]: https://ziglang.org/documentation/master/std/#std.heap.ArenaAllocator
