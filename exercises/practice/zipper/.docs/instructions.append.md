# Instructions append

## Binary trees

This exercise is about binary trees, so the operations are `fromTree`, `toTree`, `value`, `left`, `right`, `up`, `setValue`, `setLeft` and `setRight`.
`Tree(T)` is a plain binary tree with values of type `T`, and is how the tests describe a tree.

## Zippers in Zig

In a functional language, every operation on a zipper returns a new zipper and leaves the old one untouched.
Without a garbage collector that is costly, so here a zipper edits its tree in place.

`Zipper(T)` is a small value that is cheap to copy: it points at one node, the focus, of a tree of `Zipper(T).Node`.
`left`, `right` and `up` return a new zipper with another focus on the same tree, or `null` when there is no such node.
Two zippers with the same focus on the same tree must be equal when compared with `std.testing.expectEqual`.
`setValue`, `setLeft` and `setRight` change the tree itself, so the change is visible through every zipper on that tree.

## Ownership

`fromTree` copies the given tree, allocating each node with the given allocator.
All the zippers on that copy share it, and the caller frees it by calling `deinit` once, on the zipper that `fromTree` returned.
`toTree` returns a pointer to the root of the copy, which remains owned by the zipper.

`setLeft` and `setRight` copy the given subtree too, and free the subtree that it replaces.
A zipper that was focused on a node of the replaced subtree must no longer be used.
When there is not enough memory for the copy, they return `error.OutOfMemory` and leave the tree as it was.
