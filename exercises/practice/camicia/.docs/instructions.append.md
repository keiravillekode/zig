# Instructions append

## Cards

Each deck is a slice of cards, and each card is one of the strings `"2"` to `"10"`, `"J"`, `"Q"`, `"K"` and `"A"`.
The decks can be of any size, and the two decks need not be the same size.
The tests only pass valid cards, and each player starts with at least one card.

## Loops

The decks are compared at the start of each round, which is when the central pile is empty.
The game enters a loop only when it returns to a position it has already been in: both decks are what they were at the start of an earlier round, not counting number cards, and the same player is about to play the first card.
When the decks come back but the other player is about to play, the game goes on, and it may well end.

## Memory

`simulateGame` may use `allocator` for working memory, and must free all of it before it returns, also when an allocation fails.
