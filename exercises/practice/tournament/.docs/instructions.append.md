# Instructions append

## Input

Instead of a file, `tally` receives the contents of the input as a single string.
Each line describes one match, and the lines are separated by `\n`.
The last line may or may not be followed by a `\n`.
The tests only pass valid input: every line has two different team names and one of `win`, `draw` and `loss`, separated by semicolons.
There can be any number of teams.

## Output

Return the table as a single string in which every line, including the last one, is followed by `\n`.
The team names are at most 30 characters long, and no number in the table has more than two digits.
Teams that are level on points are ordered by comparing the bytes of their names.
The caller owns the returned memory, and frees it with the `allocator` it passed in.
