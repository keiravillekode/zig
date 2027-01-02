const std = @import("std");
const Io = std.Io;

pub const AccountError = error{
    AccountNotOpen,
    AccountAlreadyOpen,
    InvalidAmount,
    InsufficientFunds,
    BalanceOverflow,
};

pub const BankAccount = struct {
    // This struct, as well as its fields and methods, needs to be implemented.

    /// Returns an account that has not been opened yet.
    pub fn init() BankAccount {
        @compileError("please implement the init method");
    }

    pub fn open(self: *BankAccount, io: Io) AccountError!void {
        _ = self;
        _ = io;
        @compileError("please implement the open method");
    }

    pub fn close(self: *BankAccount, io: Io) AccountError!void {
        _ = self;
        _ = io;
        @compileError("please implement the close method");
    }

    pub fn balance(self: *BankAccount, io: Io) AccountError!i64 {
        _ = self;
        _ = io;
        @compileError("please implement the balance method");
    }

    pub fn deposit(self: *BankAccount, io: Io, amount: i64) AccountError!void {
        _ = self;
        _ = io;
        _ = amount;
        @compileError("please implement the deposit method");
    }

    pub fn withdraw(self: *BankAccount, io: Io, amount: i64) AccountError!void {
        _ = self;
        _ = io;
        _ = amount;
        @compileError("please implement the withdraw method");
    }
};
