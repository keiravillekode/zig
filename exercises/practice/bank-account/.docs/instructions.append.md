# Instructions append

## The `io` parameter

Every operation receives a `std.Io`, so that it can use the synchronization primitives that need one, such as `std.Io.Mutex`.
You are free to ignore it, for example if you synchronize with `std.atomic.Value` alone.

## Amounts and errors

Amounts are in whole units of money.
Opening an account that is already open fails with `error.AccountAlreadyOpen`.
Every other operation fails with `error.AccountNotOpen` when the account is not open.
An amount that is zero or negative is rejected with `error.InvalidAmount`.
A withdrawal of more money than the account holds is rejected with `error.InsufficientFunds`.
A deposit that would take the balance above the largest `i64` is rejected with `error.BalanceOverflow`.
An operation that is rejected leaves the account unchanged.

## Concurrency

The tests call the methods of one account from several threads at once.
Making each operation atomic is enough: the tests do not need one thread to wait for another thread's deposit.
