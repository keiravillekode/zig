# Instructions append

## Board representation

The board is a slice of rows, and every row has the same length.
The board does not have to be square.
Each intersection is `'B'` for a black stone, `'W'` for a white stone, or `' '` when it is empty.

A `Point` has a zero-based column `x`, counted from the left, and a zero-based row `y`, counted from the top.
So the intersection at `Point{ .x = 3, .y = 1 }` is `board[1][3]`.

## Results

`territory` returns `BoardError.InvalidCoordinate` when the coordinate is not on the board.
When there is a stone at the coordinate, the territory has no points and its owner is `.none`.

Points may be returned in any order, but each point must appear only once.

Use the supplied allocator to allocate the returned points.
The caller owns every returned slice and will free it.
