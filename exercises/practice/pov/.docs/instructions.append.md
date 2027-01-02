# Instructions append

## Tree representation

`Tree(T, eql)` is a tree whose nodes carry a label of type `T`.
A node is a struct with a `label` and a slice of `children`, which are nodes themselves.
The order of the children of a node does not matter.
Labels are unique within a tree, and are compared with the supplied `eql` function, never with `==`.

## Ownership

The input tree is never modified: the tests build it at compile time, so it cannot be.
`fromPov` returns a new tree, in which every `children` slice is allocated with the given allocator.
The caller releases that tree with `deinit`, which you also need to implement.
Labels are copied as plain values, so a label such as a string is shared with the input tree and is not freed by `deinit`.

`pathTo` returns a slice of labels allocated with the given allocator, which the caller frees.
Anything else that you allocate along the way must be freed before returning, also when returning an error.

## Error handling

Both functions return `error.NodeNotFound` when the tree has no node with a requested label.
