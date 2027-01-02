# Instructions append

## The list

`LinkedList(T)` is a list of items of any type `T`.
Items are added to, and removed from, the end of the list: `push` followed by `pop` gives back the item that was pushed.
`pop` and `peek` return `null` when the list is empty.

`fromSlice` pushes the given items from first to last, and `toSlice` returns the items in the order they were pushed, so the last item of the slice is the one that `pop` would return.

## Memory

The list allocates a node for each item with the allocator given to `init` or `fromSlice`, and frees the node when the item is popped.
`deinit` frees the nodes that remain.
If an allocation fails, return `error.OutOfMemory` and leave the list as it was; `fromSlice` must then free the nodes it has already allocated.

The slice returned by `toSlice` is allocated with the allocator passed to `toSlice`, and is owned by the caller.

## Performance

`push`, `pop` and `peek` should take constant time, and no method should recurse once per item: the tests use a list of a million items.
