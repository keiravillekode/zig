from lib import is_error, zint

THREAD_COUNT = 8

HEADER = f"""const AccountError = bank_account.AccountError;
const BankAccount = bank_account.BankAccount;

const io = testing.io;

const thread_count = {THREAD_COUNT};

/// Calls `function` with `args` on several threads at once, and waits for all of them.
fn runConcurrently(comptime function: anytype, args: anytype) !void {{
    var threads: [thread_count]std.Thread = undefined;
    var spawned: usize = 0;
    defer for (threads[0..spawned]) |thread| thread.join();

    for (&threads) |*thread| {{
        thread.* = try std.Thread.spawn(.{{}}, function, args);
        spawned += 1;
    }}
}}

const Counter = std.atomic.Value(usize);

/// Repeats a deposit, counting the ones that succeed.
fn depositRepeatedly(account: *BankAccount, amount: i64, repetitions: usize, successes: *Counter) void {{
    for (0..repetitions) |_| {{
        account.deposit(io, amount) catch continue;
        _ = successes.fetchAdd(1, .monotonic);
    }}
}}

/// Repeats an attempt to withdraw `amount`, which is all the money in the account, and to
/// deposit it again. Counts the times that the money was withdrawn while another thread
/// still held it.
fn withdrawAndDepositRepeatedly(account: *BankAccount, amount: i64, repetitions: usize, holders: *Counter, overdrafts: *Counter) void {{
    for (0..repetitions) |_| {{
        account.withdraw(io, amount) catch continue;
        if (holders.fetchAdd(1, .seq_cst) != 0) _ = overdrafts.fetchAdd(1, .monotonic);
        _ = holders.fetchSub(1, .seq_cst);
        account.deposit(io, amount) catch unreachable;
    }}
}}

/// Repeats a deposit followed by a withdrawal of the same amount, counting the pairs that succeed.
fn depositAndWithdrawRepeatedly(account: *BankAccount, amount: i64, repetitions: usize, successes: *Counter) void {{
    for (0..repetitions) |_| {{
        account.deposit(io, amount) catch continue;
        account.withdraw(io, amount) catch continue;
        _ = successes.fetchAdd(1, .monotonic);
    }}
}}
"""

ERRORS = {
    "account not open": "AccountNotOpen",
    "account already open": "AccountAlreadyOpen",
    "amount must be greater than 0": "InvalidAmount",
    "amount must be less than balance": "InsufficientFunds",
    "balance overflow": "BalanceOverflow",
}

I64_MAX = 2**63 - 1
I64_MIN = -(2**63)


def _amount(n):
    if n == I64_MAX:
        return "std.math.maxInt(i64)"
    if n == I64_MIN:
        return "std.math.minInt(i64)"
    return zint(n)


def _call(op):
    kind = op["operation"]
    if kind in ("deposit", "withdraw"):
        return f"account.{kind}(io, {_amount(op['amount'])})"
    return f"account.{kind}(io)"


def _concurrent(op):
    """The canonical concurrent operation: every thread repeats a deposit and a withdrawal."""
    deposit, withdraw = op["operations"]
    assert deposit["operation"] == "deposit" and withdraw["operation"] == "withdraw"
    assert deposit["amount"] == withdraw["amount"]
    return _run("depositAndWithdrawRepeatedly", deposit["amount"], op["number"])


def _run(worker, amount, repetitions):
    return (
        "{\n"
        "var successes: Counter = .init(0);\n"
        f"try runConcurrently({worker}, .{{ &account, {_amount(amount)}, {zint(repetitions)}, &successes }});\n"
        f"try testing.expectEqual(thread_count * {zint(repetitions)}, successes.load(.monotonic));\n"
        "}\n"
    )


def _run_withdrawals_and_deposits(amount, repetitions):
    return (
        "{\n"
        "var holders: Counter = .init(0);\n"
        "var overdrafts: Counter = .init(0);\n"
        "try runConcurrently(withdrawAndDepositRepeatedly, "
        f".{{ &account, {_amount(amount)}, {zint(repetitions)}, &holders, &overdrafts }});\n"
        "try testing.expectEqual(0, overdrafts.load(.monotonic));\n"
        "}\n"
    )


def _step(op, expected):
    """One operation, whose outcome is `expected` (None when it only has to succeed)."""
    kind = op["operation"]
    if kind == "concurrent":
        return _concurrent(op)
    if kind == "concurrentDeposits":
        return _run("depositRepeatedly", op["amount"], op["number"])
    if kind == "concurrentWithdrawalsAndDeposits":
        return _run_withdrawals_and_deposits(op["amount"], op["number"])
    call = _call(op)
    if is_error(expected):
        return f"try testing.expectError(AccountError.{ERRORS[expected['error']]}, {call});\n"
    if kind == "balance":
        return f"try testing.expectEqual({_amount(expected)}, try {call});\n"
    return f"try {call};\n"


def gen_case(case):
    comment = "".join(f"// {line}\n" for line in case.get("comment", "").splitlines())
    operations = case["input"]["operations"]
    out = comment + "var account = BankAccount.init();\n"
    for i, op in enumerate(operations):
        # The case's `expected` is the outcome of the last operation; a supplementary
        # case may also give the outcome of an earlier one in that operation's `expected`.
        expected = case["expected"] if i == len(operations) - 1 else op.get("expected")
        out += _step(op, expected)
    return out
