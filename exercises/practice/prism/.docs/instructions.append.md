# Instructions append

## Angles

All angles are in degrees, measured counterclockwise from the positive x-axis.
An angle may be negative or larger than 360.

## Hitting a prism

The coordinates and angles are floating-point numbers, so a beam rarely passes exactly through a prism's position.
Treat a prism as hit when the beam passes within a distance of `0.01` of the prism's position.
After a hit, the beam continues from the exact position of the prism.

## Memory

The caller owns the returned slice and frees it with the allocator passed to `findSequence`.
The tests also check that no memory is leaked when an allocation fails.
