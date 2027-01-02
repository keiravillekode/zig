# Instructions append

## Stack values

`evaluate` takes the type of the values on the stack as its first argument.
The tests use several signed integer types, such as `i16`, `i32` and `i128`.
Numbers in the input are decimal, with an optional leading minus sign.
Division truncates toward zero.

## Input

The program is given as a slice of lines.
The stack and the defined words carry over from one line to the next.
Words are separated by one or more spaces, and a line may contain any number of definitions and other words.
A definition can only use words that already exist, so a word cannot call itself.

## Error handling

Return the matching error from `ForthError` when the program is invalid:

- `EmptyStack` or `OnlyOneValueOnStack` when a word needs more values than the stack holds.
- `DivisionByZero` when dividing by zero.
- `Overflow` when a number in the input, or the result of an arithmetic operation, does not fit in the stack type.
- `IllegalOperation` when a definition tries to redefine a number, has no name, or has no closing `;`.
- `UndefinedOperation` when a word has not been defined, whether it is run directly or used inside a definition.

## Memory

The caller owns the returned stack and frees it with the allocator passed to `evaluate`.
Everything else you allocate must be freed before returning, also when returning an error.
The tests make each allocation fail in turn to check that nothing is leaked, and that `error.OutOfMemory` is passed on to the caller.
A definition should refer to the words it uses instead of holding a copy of their definitions; otherwise, a short program can need an enormous amount of memory.
