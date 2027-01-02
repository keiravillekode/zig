# Instructions append

## Bands

The tests only use valid resistors: one black band, or four or five bands whose last band is one of the tolerance colors and whose other bands are not gold or silver.

## Gigaohms

When there are billions of ohms, we say "gigaohms".
So `.white, .white, .white, .silver` is "99 gigaohms ±10%".

## Label

Write the value with as many decimal places as it needs and no more: "1.2 kiloohms", not "1.20 kiloohms".
The label is UTF-8 encoded, so the `±` sign takes two bytes.

## Memory

The caller owns the returned slice and frees it with the allocator passed to `label`.
The tests also check that no memory is leaked when an allocation fails.
