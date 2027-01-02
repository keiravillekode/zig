const std = @import("std");

/// Returns a rational number type whose numerator and denominator are of the
/// signed integer type `T`.
pub fn Rational(comptime T: type) type {
    return struct {
        const Self = @This();

        numer: T,
        denom: T,

        /// Initializes a rational number, reduced to lowest terms and with a
        /// positive denominator.
        /// Asserts that `denom` is not zero.
        pub fn init(numer: T, denom: T) Self {
            _ = numer;
            _ = denom;
            @compileError("please implement the init function");
        }

        /// Returns the sum of two rational numbers.
        pub fn add(self: Self, other: Self) Self {
            _ = self;
            _ = other;
            @compileError("please implement the add function");
        }

        /// Returns the difference of two rational numbers.
        pub fn sub(self: Self, other: Self) Self {
            _ = self;
            _ = other;
            @compileError("please implement the sub function");
        }

        /// Returns the product of two rational numbers.
        pub fn mul(self: Self, other: Self) Self {
            _ = self;
            _ = other;
            @compileError("please implement the mul function");
        }

        /// Returns the quotient of two rational numbers.
        /// Asserts that `other` is not zero.
        pub fn div(self: Self, other: Self) Self {
            _ = self;
            _ = other;
            @compileError("please implement the div function");
        }

        /// Returns the absolute value.
        pub fn abs(self: Self) Self {
            _ = self;
            @compileError("please implement the abs function");
        }

        /// Returns the rational number raised to the integer power `n`.
        pub fn expRational(self: Self, n: i32) Self {
            _ = self;
            _ = n;
            @compileError("please implement the expRational function");
        }

        /// Returns the real number `x` raised to the power of the rational number.
        pub fn expReal(self: Self, x: f64) f64 {
            _ = self;
            _ = x;
            @compileError("please implement the expReal function");
        }
    };
}
