# Instructions append

## Memory ownership

The school must keep its own copy of each name it is given.
The caller is free to reuse or release the memory of a name as soon as `add` returns.

`roster` and `grade` return a newly allocated slice that the caller frees.
The names in that slice still belong to the school, and stay valid until `deinit` is called.

`add` returns `false`, rather than an error, when the student is already enrolled.
