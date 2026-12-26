# Instructions append

## Hands

Each hand is a string of five cards that are separated by single spaces, such as `"4S 5H 10C QD AS"`.
A card is its rank (`2` to `10`, `J`, `Q`, `K` or `A`) followed by its suit (`S`, `H`, `D` or `C`).
The tests only pass valid hands.

## Result

`bestHands` returns every hand that is tied for the best hand, in the order they were passed in.
The caller frees the returned slice, but not the hands in it, so return the hands you were given rather than copies of them.
The tests also check that no memory is leaked when an allocation fails.
