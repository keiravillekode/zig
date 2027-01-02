# Instructions append

## Integer types

`Rational(T)` is generic over the signed integer type `T` of its numerator and denominator.
The tests use it with `i8`, `i32`, `i64` and `i128`.

## Overflow

Whenever the reduced result of an operation fits in `T`, the operation must succeed, even if an intermediate value such as the product of the two denominators does not fit in `T`.
For example, with `T = i8`, `1/100 + 1/100` is `1/50`, although `100 * 100` overflows an `i8`.
You could compute intermediate values in a wider integer type, or cancel common factors before multiplying.

You may assume that the denominator passed to `init` is not zero, that a divisor is not zero, and that the reduced result of every operation fits in `T`.
