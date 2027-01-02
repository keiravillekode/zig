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
    /// Guards `funds`, so that each operation sees and leaves a consistent account.
    mutex: Io.Mutex = .init,
    /// The money in the account, or `null` while the account is not open.
    funds: ?i64 = null,

    /// Returns an account that has not been opened yet.
    pub fn init() BankAccount {
        return .{};
    }

    pub fn open(self: *BankAccount, io: Io) AccountError!void {
        self.mutex.lockUncancelable(io);
        defer self.mutex.unlock(io);

        if (self.funds != null) return error.AccountAlreadyOpen;
        self.funds = 0;
    }

    pub fn close(self: *BankAccount, io: Io) AccountError!void {
        self.mutex.lockUncancelable(io);
        defer self.mutex.unlock(io);

        if (self.funds == null) return error.AccountNotOpen;
        self.funds = null;
    }

    pub fn balance(self: *BankAccount, io: Io) AccountError!i64 {
        self.mutex.lockUncancelable(io);
        defer self.mutex.unlock(io);

        return self.funds orelse error.AccountNotOpen;
    }

    pub fn deposit(self: *BankAccount, io: Io, amount: i64) AccountError!void {
        self.mutex.lockUncancelable(io);
        defer self.mutex.unlock(io);

        const funds = if (self.funds) |*funds| funds else return error.AccountNotOpen;
        if (amount <= 0) return error.InvalidAmount;
        funds.* = std.math.add(i64, funds.*, amount) catch return error.BalanceOverflow;
    }

    pub fn withdraw(self: *BankAccount, io: Io, amount: i64) AccountError!void {
        self.mutex.lockUncancelable(io);
        defer self.mutex.unlock(io);

        const funds = if (self.funds) |*funds| funds else return error.AccountNotOpen;
        if (amount <= 0) return error.InvalidAmount;
        if (amount > funds.*) return error.InsufficientFunds;
        funds.* -= amount;
    }
};
