const std = @import("std");
const testing = std.testing;

const bank_account = @import("bank_account.zig");
const AccountError = bank_account.AccountError;
const BankAccount = bank_account.BankAccount;

const io = testing.io;

const thread_count = 8;

/// Calls `function` with `args` on several threads at once, and waits for all of them.
fn runConcurrently(comptime function: anytype, args: anytype) !void {
    var threads: [thread_count]std.Thread = undefined;
    var spawned: usize = 0;
    defer for (threads[0..spawned]) |thread| thread.join();

    for (&threads) |*thread| {
        thread.* = try std.Thread.spawn(.{}, function, args);
        spawned += 1;
    }
}

const Counter = std.atomic.Value(usize);

/// Repeats a deposit, counting the ones that succeed.
fn depositRepeatedly(account: *BankAccount, amount: i64, repetitions: usize, successes: *Counter) void {
    for (0..repetitions) |_| {
        account.deposit(io, amount) catch continue;
        _ = successes.fetchAdd(1, .monotonic);
    }
}

/// Repeats an attempt to withdraw `amount`, which is all the money in the account, and to
/// deposit it again. Counts the times that the money was withdrawn while another thread
/// still held it.
fn withdrawAndDepositRepeatedly(account: *BankAccount, amount: i64, repetitions: usize, holders: *Counter, overdrafts: *Counter) void {
    for (0..repetitions) |_| {
        account.withdraw(io, amount) catch continue;
        if (holders.fetchAdd(1, .seq_cst) != 0) _ = overdrafts.fetchAdd(1, .monotonic);
        _ = holders.fetchSub(1, .seq_cst);
        account.deposit(io, amount) catch unreachable;
    }
}

/// Repeats a deposit followed by a withdrawal of the same amount, counting the pairs that succeed.
fn depositAndWithdrawRepeatedly(account: *BankAccount, amount: i64, repetitions: usize, successes: *Counter) void {
    for (0..repetitions) |_| {
        account.deposit(io, amount) catch continue;
        account.withdraw(io, amount) catch continue;
        _ = successes.fetchAdd(1, .monotonic);
    }
}

test "Newly opened account has zero balance" {
    var account = BankAccount.init();
    try account.open(io);
    try testing.expectEqual(0, try account.balance(io));
}

test "Single deposit" {
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 100);
    try testing.expectEqual(100, try account.balance(io));
}

test "Multiple deposits" {
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 100);
    try account.deposit(io, 50);
    try testing.expectEqual(150, try account.balance(io));
}

test "Withdraw once" {
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 100);
    try account.withdraw(io, 75);
    try testing.expectEqual(25, try account.balance(io));
}

test "Withdraw twice" {
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 100);
    try account.withdraw(io, 80);
    try account.withdraw(io, 20);
    try testing.expectEqual(0, try account.balance(io));
}

test "Can do multiple operations sequentially" {
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 100);
    try account.deposit(io, 110);
    try account.withdraw(io, 200);
    try account.deposit(io, 60);
    try account.withdraw(io, 50);
    try testing.expectEqual(20, try account.balance(io));
}

test "Cannot check balance of closed account" {
    var account = BankAccount.init();
    try account.open(io);
    try account.close(io);
    try testing.expectError(AccountError.AccountNotOpen, account.balance(io));
}

test "Cannot deposit into closed account" {
    var account = BankAccount.init();
    try account.open(io);
    try account.close(io);
    try testing.expectError(AccountError.AccountNotOpen, account.deposit(io, 50));
}

test "Cannot deposit into unopened account" {
    var account = BankAccount.init();
    try testing.expectError(AccountError.AccountNotOpen, account.deposit(io, 50));
}

test "Cannot withdraw from closed account" {
    var account = BankAccount.init();
    try account.open(io);
    try account.close(io);
    try testing.expectError(AccountError.AccountNotOpen, account.withdraw(io, 50));
}

test "Cannot close an account that was not opened" {
    var account = BankAccount.init();
    try testing.expectError(AccountError.AccountNotOpen, account.close(io));
}

test "Cannot open an already opened account" {
    var account = BankAccount.init();
    try account.open(io);
    try testing.expectError(AccountError.AccountAlreadyOpen, account.open(io));
}

test "Reopened account does not retain balance" {
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 50);
    try account.close(io);
    try account.open(io);
    try testing.expectEqual(0, try account.balance(io));
}

test "Cannot withdraw more than deposited" {
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 25);
    try testing.expectError(AccountError.InsufficientFunds, account.withdraw(io, 50));
}

test "Cannot withdraw negative" {
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 100);
    try testing.expectError(AccountError.InvalidAmount, account.withdraw(io, -50));
}

test "Cannot deposit negative" {
    var account = BankAccount.init();
    try account.open(io);
    try testing.expectError(AccountError.InvalidAmount, account.deposit(io, -50));
}

test "Can handle concurrent transactions" {
    var account = BankAccount.init();
    try account.open(io);
    {
        var successes: Counter = .init(0);
        try runConcurrently(depositAndWithdrawRepeatedly, .{ &account, 1, 1_000, &successes });
        try testing.expectEqual(thread_count * 1_000, successes.load(.monotonic));
    }
    try testing.expectEqual(0, try account.balance(io));
}

test "Cannot deposit zero" {
    // Catches an amount check that only rejects negative amounts.
    var account = BankAccount.init();
    try account.open(io);
    try testing.expectError(AccountError.InvalidAmount, account.deposit(io, 0));
}

test "Cannot withdraw zero" {
    // Catches an amount check that only rejects negative amounts.
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 100);
    try testing.expectError(AccountError.InvalidAmount, account.withdraw(io, 0));
}

test "Balance is unchanged by a rejected withdrawal" {
    // Catches a withdrawal that subtracts the amount before it checks the balance,
    // and a check that lets the balance go one below zero.
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 25);
    try testing.expectError(AccountError.InsufficientFunds, account.withdraw(io, 26));
    try testing.expectEqual(25, try account.balance(io));
}

test "Cannot deposit more than the balance can hold" {
    // Catches an unchecked addition, which overflows at the upper bound of the balance type.
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, std.math.maxInt(i64));
    try testing.expectError(AccountError.BalanceOverflow, account.deposit(io, 1));
    try testing.expectEqual(std.math.maxInt(i64), try account.balance(io));
}

test "Cannot withdraw the most negative amount" {
    // Catches negating the amount, or subtracting it from the balance, before
    // checking its sign: both overflow.
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 100);
    try testing.expectError(AccountError.InvalidAmount, account.withdraw(io, std.math.minInt(i64)));
}

test "Concurrent deposits are all counted" {
    // Catches an unsynchronised read-modify-write of the balance: deposits from
    // different threads overwrite each other, and the total comes up short.
    // The threads of the canonical concurrent test finish too quickly to overlap much.
    var account = BankAccount.init();
    try account.open(io);
    {
        var successes: Counter = .init(0);
        try runConcurrently(depositRepeatedly, .{ &account, 3, 200_000, &successes });
        try testing.expectEqual(thread_count * 200_000, successes.load(.monotonic));
    }
    try testing.expectEqual(4_800_000, try account.balance(io));
}

test "Concurrent withdrawals cannot overdraw the account" {
    // Catches a balance that is updated atomically but checked separately: two
    // threads both see the last unit of money, and both withdraw it.
    // The threads pass a single unit of money around, so they race for it again
    // and again, and no two of them may hold it at once.
    var account = BankAccount.init();
    try account.open(io);
    try account.deposit(io, 1);
    {
        var holders: Counter = .init(0);
        var overdrafts: Counter = .init(0);
        try runConcurrently(withdrawAndDepositRepeatedly, .{ &account, 1, 100_000, &holders, &overdrafts });
        try testing.expectEqual(0, overdrafts.load(.monotonic));
    }
    try testing.expectEqual(1, try account.balance(io));
}
