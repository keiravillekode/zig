const std = @import("std");
const assert = std.debug.assert;
const math = std.math;

/// Returns a rational number type whose numerator and denominator are of the
/// signed integer type `T`.
pub fn Rational(comptime T: type) type {
    if (@typeInfo(T) != .int or @typeInfo(T).int.signedness != .signed) {
        @compileError("Rational requires a signed integer type, found " ++ @typeName(T));
    }

    return struct {
        const Self = @This();

        /// An integer type twice as wide as `T`.
        /// The product of any two `T` values fits in it, and so does the sum or
        /// difference of two such products, so intermediate results cannot
        /// overflow before they are reduced to lowest terms.
        const Wide = @Int(.signed, 2 * @bitSizeOf(T));

        numer: T,
        denom: T,

        /// Initializes a rational number, reduced to lowest terms and with a
        /// positive denominator.
        /// Asserts that `denom` is not zero.
        pub fn init(numer: T, denom: T) Self {
            return reduce(numer, denom);
        }

        fn reduce(numer: Wide, denom: Wide) Self {
            assert(denom != 0);
            // `@abs` returns an unsigned integer, which is what `math.gcd` requires.
            const divisor: Wide = @intCast(math.gcd(@abs(numer), @abs(denom)));
            const sign: Wide = if (denom < 0) -1 else 1;
            return .{
                .numer = @intCast(@divExact(sign * numer, divisor)),
                .denom = @intCast(@divExact(sign * denom, divisor)),
            };
        }

        /// Returns the sum of two rational numbers.
        pub fn add(self: Self, other: Self) Self {
            return reduce(
                math.mulWide(T, self.numer, other.denom) + math.mulWide(T, other.numer, self.denom),
                math.mulWide(T, self.denom, other.denom),
            );
        }

        /// Returns the difference of two rational numbers.
        pub fn sub(self: Self, other: Self) Self {
            return reduce(
                math.mulWide(T, self.numer, other.denom) - math.mulWide(T, other.numer, self.denom),
                math.mulWide(T, self.denom, other.denom),
            );
        }

        /// Returns the product of two rational numbers.
        pub fn mul(self: Self, other: Self) Self {
            return reduce(
                math.mulWide(T, self.numer, other.numer),
                math.mulWide(T, self.denom, other.denom),
            );
        }

        /// Returns the quotient of two rational numbers.
        /// Asserts that `other` is not zero.
        pub fn div(self: Self, other: Self) Self {
            return reduce(
                math.mulWide(T, self.numer, other.denom),
                math.mulWide(T, self.denom, other.numer),
            );
        }

        /// Returns the absolute value.
        pub fn abs(self: Self) Self {
            return .{
                .numer = @intCast(@abs(self.numer)),
                .denom = self.denom,
            };
        }

        /// Returns the rational number raised to the integer power `n`.
        pub fn expRational(self: Self, n: i32) Self {
            const numer = intPow(self.numer, @abs(n));
            const denom = intPow(self.denom, @abs(n));
            // The powers of two coprime integers are coprime, so there is
            // nothing to reduce; `init` only has to fix the sign.
            return if (n < 0) init(denom, numer) else init(numer, denom);
        }

        fn intPow(base: T, exponent: u32) T {
            var result: T = 1;
            for (0..exponent) |_| result *= base;
            return result;
        }

        /// Returns the real number `x` raised to the power of the rational number.
        pub fn expReal(self: Self, x: f64) f64 {
            const numer: f64 = @floatFromInt(self.numer);
            const denom: f64 = @floatFromInt(self.denom);
            return math.pow(f64, x, numer / denom);
        }
    };
}
