# Instructions append

## A working solution is provided

The provided `buildTree` already passes the tests, but it is slow and hard to follow.
Rewrite it so that it is clear, and so that it takes time proportional to the number of records.
The last tests build large trees: they are noticeably slow with the provided code, and should be instant with yours.

## The tree

`buildTree` returns a `Tree`, whose `root` is `null` when there are no records.
The `children` of each `Node` are in ascending order of id.
The tree owns its nodes: the caller frees them all by calling `deinit`.
The tests use only the `root` field and the `deinit` method of `Tree`, so you may change its other fields freely.

## Error handling

The records may come from an untrusted source, so `buildTree` must validate them.
Return `TreeError.InvalidRecordId` unless the record ids are exactly `0`, `1`, ..., `records.len - 1`, in any order.
Otherwise, return `TreeError.InvalidParent` if the root record is not its own parent, or if any other record has a parent id that is not lower than its own id.
No memory may be leaked when `buildTree` returns an error, including `error.OutOfMemory`.
