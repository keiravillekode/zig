# Instructions append

## Puzzle format

A puzzle consists of words of uppercase ASCII letters `A` to `Z`.
The addends are separated by `" + "`, and the result follows `" == "`.
You may assume the puzzle is well formed.

## Solution format

`solve` returns `null` when the puzzle has no solution.
Otherwise it returns an array with one entry per letter of the alphabet: the entry for `'A'` is at index 0, and the entry for `'Z'` is at index 25.
The entry is the letter's digit, or `null` when the letter does not occur in the puzzle.
No memory allocation is needed.
