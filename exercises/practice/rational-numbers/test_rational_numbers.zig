const std = @import("std");
const testing = std.testing;

const rational_numbers = @import("rational_numbers.zig");
const Rational = rational_numbers.Rational;

const tolerance = 1e-12;

fn expectRational(comptime T: type, numer: T, denom: T, actual: Rational(T)) !void {
    try testing.expectEqual(numer, actual.numer);
    try testing.expectEqual(denom, actual.denom);
}

test "Arithmetic-Addition-Add two positive rational numbers" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(2, 3);
    try expectRational(i32, 7, 6, r1.add(r2));
}

test "Arithmetic-Addition-Add a positive rational number and a negative rational number" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(-2, 3);
    try expectRational(i32, -1, 6, r1.add(r2));
}

test "Arithmetic-Addition-Add two negative rational numbers" {
    const R = Rational(i32);
    const r1 = R.init(-1, 2);
    const r2 = R.init(-2, 3);
    try expectRational(i32, -7, 6, r1.add(r2));
}

test "Arithmetic-Addition-Add a rational number to its additive inverse" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(-1, 2);
    try expectRational(i32, 0, 1, r1.add(r2));
}

test "Arithmetic-Subtraction-Subtract two positive rational numbers" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(2, 3);
    try expectRational(i32, -1, 6, r1.sub(r2));
}

test "Arithmetic-Subtraction-Subtract a positive rational number and a negative rational number" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(-2, 3);
    try expectRational(i32, 7, 6, r1.sub(r2));
}

test "Arithmetic-Subtraction-Subtract two negative rational numbers" {
    const R = Rational(i32);
    const r1 = R.init(-1, 2);
    const r2 = R.init(-2, 3);
    try expectRational(i32, 1, 6, r1.sub(r2));
}

test "Arithmetic-Subtraction-Subtract a rational number from itself" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(1, 2);
    try expectRational(i32, 0, 1, r1.sub(r2));
}

test "Arithmetic-Multiplication-Multiply two positive rational numbers" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(2, 3);
    try expectRational(i32, 1, 3, r1.mul(r2));
}

test "Arithmetic-Multiplication-Multiply a negative rational number by a positive rational number" {
    const R = Rational(i32);
    const r1 = R.init(-1, 2);
    const r2 = R.init(2, 3);
    try expectRational(i32, -1, 3, r1.mul(r2));
}

test "Arithmetic-Multiplication-Multiply two negative rational numbers" {
    const R = Rational(i32);
    const r1 = R.init(-1, 2);
    const r2 = R.init(-2, 3);
    try expectRational(i32, 1, 3, r1.mul(r2));
}

test "Arithmetic-Multiplication-Multiply a rational number by its reciprocal" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(2, 1);
    try expectRational(i32, 1, 1, r1.mul(r2));
}

test "Arithmetic-Multiplication-Multiply a rational number by 1" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(1, 1);
    try expectRational(i32, 1, 2, r1.mul(r2));
}

test "Arithmetic-Multiplication-Multiply a rational number by 0" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(0, 1);
    try expectRational(i32, 0, 1, r1.mul(r2));
}

test "Arithmetic-Division-Divide two positive rational numbers" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(2, 3);
    try expectRational(i32, 3, 4, r1.div(r2));
}

test "Arithmetic-Division-Divide a positive rational number by a negative rational number" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(-2, 3);
    try expectRational(i32, -3, 4, r1.div(r2));
}

test "Arithmetic-Division-Divide two negative rational numbers" {
    const R = Rational(i32);
    const r1 = R.init(-1, 2);
    const r2 = R.init(-2, 3);
    try expectRational(i32, 3, 4, r1.div(r2));
}

test "Arithmetic-Division-Divide a rational number by 1" {
    const R = Rational(i32);
    const r1 = R.init(1, 2);
    const r2 = R.init(1, 1);
    try expectRational(i32, 1, 2, r1.div(r2));
}

test "Absolute value-Absolute value of a positive rational number" {
    const R = Rational(i32);
    const r = R.init(1, 2);
    try expectRational(i32, 1, 2, r.abs());
}

test "Absolute value-Absolute value of a positive rational number with negative numerator and denominator" {
    const R = Rational(i32);
    const r = R.init(-1, -2);
    try expectRational(i32, 1, 2, r.abs());
}

test "Absolute value-Absolute value of a negative rational number" {
    const R = Rational(i32);
    const r = R.init(-1, 2);
    try expectRational(i32, 1, 2, r.abs());
}

test "Absolute value-Absolute value of a negative rational number with negative denominator" {
    const R = Rational(i32);
    const r = R.init(1, -2);
    try expectRational(i32, 1, 2, r.abs());
}

test "Absolute value-Absolute value of zero" {
    const R = Rational(i32);
    const r = R.init(0, 1);
    try expectRational(i32, 0, 1, r.abs());
}

test "Absolute value-Absolute value of a rational number is reduced to lowest terms" {
    const R = Rational(i32);
    const r = R.init(2, 4);
    try expectRational(i32, 1, 2, r.abs());
}

test "Exponentiation of a rational number-Raise a positive rational number to a positive integer power" {
    const R = Rational(i32);
    const r = R.init(1, 2);
    try expectRational(i32, 1, 8, r.expRational(3));
}

test "Exponentiation of a rational number-Raise a negative rational number to a positive integer power" {
    const R = Rational(i32);
    const r = R.init(-1, 2);
    try expectRational(i32, -1, 8, r.expRational(3));
}

test "Exponentiation of a rational number-Raise a positive rational number to a negative integer power" {
    const R = Rational(i32);
    const r = R.init(3, 5);
    try expectRational(i32, 25, 9, r.expRational(-2));
}

test "Exponentiation of a rational number-Raise a negative rational number to an even negative integer power" {
    const R = Rational(i32);
    const r = R.init(-3, 5);
    try expectRational(i32, 25, 9, r.expRational(-2));
}

test "Exponentiation of a rational number-Raise a negative rational number to an odd negative integer power" {
    const R = Rational(i32);
    const r = R.init(-3, 5);
    try expectRational(i32, -125, 27, r.expRational(-3));
}

test "Exponentiation of a rational number-Raise zero to an integer power" {
    const R = Rational(i32);
    const r = R.init(0, 1);
    try expectRational(i32, 0, 1, r.expRational(5));
}

test "Exponentiation of a rational number-Raise one to an integer power" {
    const R = Rational(i32);
    const r = R.init(1, 1);
    try expectRational(i32, 1, 1, r.expRational(4));
}

test "Exponentiation of a rational number-Raise a positive rational number to the power of zero" {
    const R = Rational(i32);
    const r = R.init(1, 2);
    try expectRational(i32, 1, 1, r.expRational(0));
}

test "Exponentiation of a rational number-Raise a negative rational number to the power of zero" {
    const R = Rational(i32);
    const r = R.init(-1, 2);
    try expectRational(i32, 1, 1, r.expRational(0));
}

test "Exponentiation of a real number to a rational number-Raise a real number to a positive rational number" {
    const R = Rational(i32);
    const r = R.init(4, 3);
    try testing.expectApproxEqAbs(16.0, r.expReal(8.0), tolerance);
}

test "Exponentiation of a real number to a rational number-Raise a real number to a negative rational number" {
    const R = Rational(i32);
    const r = R.init(-1, 2);
    try testing.expectApproxEqAbs(0.3333333333333333, r.expReal(9.0), tolerance);
}

test "Exponentiation of a real number to a rational number-Raise a real number to a zero rational number" {
    const R = Rational(i32);
    const r = R.init(0, 1);
    try testing.expectApproxEqAbs(1.0, r.expReal(2.0), tolerance);
}

test "Reduction to lowest terms-Reduce a positive rational number to lowest terms" {
    const R = Rational(i32);
    const r = R.init(2, 4);
    try expectRational(i32, 1, 2, r);
}

test "Reduction to lowest terms-Reduce places the minus sign on the numerator" {
    const R = Rational(i32);
    const r = R.init(3, -4);
    try expectRational(i32, -3, 4, r);
}

test "Reduction to lowest terms-Reduce a negative rational number to lowest terms" {
    const R = Rational(i32);
    const r = R.init(-4, 6);
    try expectRational(i32, -2, 3, r);
}

test "Reduction to lowest terms-Reduce a rational number with a negative denominator to lowest terms" {
    const R = Rational(i32);
    const r = R.init(3, -9);
    try expectRational(i32, -1, 3, r);
}

test "Reduction to lowest terms-Reduce zero to lowest terms" {
    const R = Rational(i32);
    const r = R.init(0, 6);
    try expectRational(i32, 0, 1, r);
}

test "Reduction to lowest terms-Reduce an integer to lowest terms" {
    const R = Rational(i32);
    const r = R.init(-14, 7);
    try expectRational(i32, -2, 1, r);
}

test "Reduction to lowest terms-Reduce one to lowest terms" {
    const R = Rational(i32);
    const r = R.init(13, 13);
    try expectRational(i32, 1, 1, r);
}

test "Reduction to lowest terms-Reduce a rational number with negative numerator and denominator to lowest terms" {
    // Both signs must cancel; a gcd computed from negative operands can itself come out negative.
    const R = Rational(i32);
    const r = R.init(-6, -4);
    try expectRational(i32, 3, 2, r);
}

test "Reduction to lowest terms-Reduce zero with a negative denominator to lowest terms" {
    // Zero has a single representation, 0/1, whatever the sign of the denominator.
    const R = Rational(i32);
    const r = R.init(0, -5);
    try expectRational(i32, 0, 1, r);
}

test "Other integer types-Add rational numbers that need 64 bits" {
    // Rational(T) must compute with T, not with a fixed 32-bit integer.
    const R = Rational(i64);
    const r1 = R.init(5_000_000_007, 2);
    const r2 = R.init(5_000_000_009, 2);
    try expectRational(i64, 5_000_000_008, 1, r1.add(r2));
}

test "Other integer types-Subtract rational numbers that need 128 bits" {
    // Rational(T) must compute with T, not with a fixed 64-bit integer.
    const R = Rational(i128);
    const r1 = R.init(1_267_650_600_228_229_401_496_703_205_376, 3);
    const r2 = R.init(1, 3);
    try expectRational(i128, 422_550_200_076_076_467_165_567_735_125, 1, r1.sub(r2));
}

test "Other integer types-Reduce the most negative 8-bit numerator to lowest terms" {
    // -128 has no positive counterpart in an i8, so the gcd must not be computed by negating within i8.
    const R = Rational(i8);
    const r = R.init(-128, 64);
    try expectRational(i8, -2, 1, r);
}

test "Intermediate results must not overflow-Add 8-bit rational numbers with a common denominator" {
    // The product of the denominators, 100 * 100, does not fit in an i8, but the result 1/50 does.
    const R = Rational(i8);
    const r1 = R.init(1, 100);
    const r2 = R.init(1, 100);
    try expectRational(i8, 1, 50, r1.add(r2));
}

test "Intermediate results must not overflow-Subtract 8-bit rational numbers with a common factor in the denominators" {
    // 12 * 18 does not fit in an i8, but the least common denominator 36 does.
    const R = Rational(i8);
    const r1 = R.init(5, 12);
    const r2 = R.init(7, 18);
    try expectRational(i8, 1, 36, r1.sub(r2));
}

test "Intermediate results must not overflow-Multiply 8-bit rational numbers whose factors cancel" {
    // 63 * 8 does not fit in an i8, but 63/4 * 8/9 = 14/1 does.
    const R = Rational(i8);
    const r1 = R.init(63, 4);
    const r2 = R.init(8, 9);
    try expectRational(i8, 14, 1, r1.mul(r2));
}

test "Intermediate results must not overflow-Divide 8-bit rational numbers whose factors cancel" {
    // 63 * 8 does not fit in an i8, but 63/4 / (-9/8) = -14/1 does.
    const R = Rational(i8);
    const r1 = R.init(63, 4);
    const r2 = R.init(-9, 8);
    try expectRational(i8, -14, 1, r1.div(r2));
}

test "Intermediate results must not overflow-Raise an 8-bit rational number to a power that just fits" {
    // 3^4 = 81 fits in an i8; exponentiation by squaring must not square once more than needed (81 * 81).
    const R = Rational(i8);
    const r = R.init(2, 3);
    try expectRational(i8, 16, 81, r.expRational(4));
}
