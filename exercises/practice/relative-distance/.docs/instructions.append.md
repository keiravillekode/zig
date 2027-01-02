# Instructions append

## Family tree

The family tree is a slice of `Family` values, each of which names one parent and that parent's children.
A child with two parents appears in the `children` of two `Family` values.
The families can be listed in any order.

## Result

Return `null` when there is no known relationship between the two people, which includes the case where one of them is not in the family tree at all.
A person is at a distance of 0 from themselves.

## Memory

Use the `allocator` for any memory that you need, and free all of it before returning.
If an allocation fails, free what you have allocated so far and return `error.OutOfMemory`.
