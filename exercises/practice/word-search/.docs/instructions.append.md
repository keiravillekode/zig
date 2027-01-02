# Instructions append

## One word at a time

The `search` function looks for a single word, and the tests call it once for each word.
It returns the `Location` of the word, or `null` when the word is not in the grid.
Rows and columns are numbered from 1, starting at the top left corner of the grid.

## Any type of letter

The grid does not have to be made of bytes.
Like many functions in `std.mem`, `search` takes the type `T` of a letter as its first parameter.
The tests use `u8`, `u21` (a Unicode code point) and an `enum`, so compare letters with `==` only.
