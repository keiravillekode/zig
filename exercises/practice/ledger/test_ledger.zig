const std = @import("std");
const testing = std.testing;

const ledger = @import("ledger.zig");
const Entry = ledger.Entry;

fn testFormatEntries(
    allocator: std.mem.Allocator,
    currency: ledger.Currency,
    locale: ledger.Locale,
    entries: []const Entry,
    expected: []const u8,
) !void {
    const actual = try ledger.formatEntries(allocator, currency, locale, entries);
    defer allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "empty ledger" {
    const entries = [_]Entry{};
    const expected =
        "Date       | Description               | Change       \n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "one entry" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Buy present", .amount_in_cents = -1_000 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Buy present               |      ($10.00)\n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "credit and debit" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 2 }, .description = "Get present", .amount_in_cents = 1_000 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Buy present", .amount_in_cents = -1_000 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Buy present               |      ($10.00)\n" ++
        "01/02/2015 | Get present               |       $10.00 \n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "final order tie breaker is change" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Something", .amount_in_cents = 0 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Something", .amount_in_cents = -1 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Something", .amount_in_cents = 1 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Something                 |       ($0.01)\n" ++
        "01/01/2015 | Something                 |        $0.00 \n" ++
        "01/01/2015 | Something                 |        $0.01 \n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "overlong description is truncated" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Freude schoner Gotterfunken", .amount_in_cents = -123_456 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Freude schoner Gotterf... |   ($1,234.56)\n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "euros" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Buy present", .amount_in_cents = -1_000 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Buy present               |      (€10.00)\n";
    try testFormatEntries(testing.allocator, .eur, .en_us, &entries, expected);
}

test "Dutch locale" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 3, .day = 12 }, .description = "Buy present", .amount_in_cents = 123_456 },
    };
    const expected =
        "Datum      | Omschrijving              | Verandering  \n" ++
        "12-03-2015 | Buy present               |   $ 1.234,56 \n";
    try testFormatEntries(testing.allocator, .usd, .nl_nl, &entries, expected);
}

test "Dutch locale and euros" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 3, .day = 12 }, .description = "Buy present", .amount_in_cents = 123_456 },
    };
    const expected =
        "Datum      | Omschrijving              | Verandering  \n" ++
        "12-03-2015 | Buy present               |   € 1.234,56 \n";
    try testFormatEntries(testing.allocator, .eur, .nl_nl, &entries, expected);
}

test "Dutch negative number with 3 digits before decimal point" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 3, .day = 12 }, .description = "Buy present", .amount_in_cents = -12_345 },
    };
    const expected =
        "Datum      | Omschrijving              | Verandering  \n" ++
        "12-03-2015 | Buy present               |    $ -123,45 \n";
    try testFormatEntries(testing.allocator, .usd, .nl_nl, &entries, expected);
}

test "American negative number with 3 digits before decimal point" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 3, .day = 12 }, .description = "Buy present", .amount_in_cents = -12_345 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "03/12/2015 | Buy present               |     ($123.45)\n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "multiple entries on same date ordered by description" {
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Get present", .amount_in_cents = 1_000 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Buy present", .amount_in_cents = -1_000 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Buy present               |      ($10.00)\n" ++
        "01/01/2015 | Get present               |       $10.00 \n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "digits after a separator are padded with zeros" {
    // Canonical amounts have no zero after a separator. Catches printing the thousands and the
    // rest as two unpadded numbers, as in `$1,2.03`.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Buy laptop", .amount_in_cents = -100_203 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 2 }, .description = "Sell laptop", .amount_in_cents = 100_005 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Buy laptop                |   ($1,002.03)\n" ++
        "01/02/2015 | Sell laptop               |    $1,000.05 \n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "amount too wide for its column is not truncated" {
    // Canonical amounts have at most one separator, and all fit in the 13 columns. Catches
    // inserting a single separator, and truncating the amount to the width of the column.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Sell house", .amount_in_cents = 123_456_789 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Sell car", .amount_in_cents = 1_234_567 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Sell car                  |   $12,345.67 \n" ++
        "01/01/2015 | Sell house                | $1,234,567.89 \n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "most negative amount" {
    // Catches negating the amount in its own type, which overflows for the most negative 64-bit
    // integer.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Bankruptcy", .amount_in_cents = -9_223_372_036_854_775_808 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Bankruptcy                | ($92,233,720,368,547,758.08)\n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "Dutch negative amount smaller than one" {
    // Catches taking the minus sign from the whole part of the amount, which is zero here.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 3, .day = 12 }, .description = "Buy gum", .amount_in_cents = -5 },
    };
    const expected =
        "Datum      | Omschrijving              | Verandering  \n" ++
        "12-03-2015 | Buy gum                   |      $ -0,05 \n";
    try testFormatEntries(testing.allocator, .usd, .nl_nl, &entries, expected);
}

test "description that exactly fills its column is not truncated" {
    // The canonical case has a description of 27 characters. Catches an off-by-one in the limit:
    // 25 characters fit, 26 do not.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Twenty-five characters ok", .amount_in_cents = 100 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 2 }, .description = "Twenty-six characters long", .amount_in_cents = 100 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Twenty-five characters ok |        $1.00 \n" ++
        "01/02/2015 | Twenty-six characters ... |        $1.00 \n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "entries are ordered by year, then month, then day" {
    // Canonical dates differ only in the day. Catches comparing the dates as they are printed,
    // with the year last, and comparing only some of the three fields.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2016, .month = 1, .day = 15 }, .description = "Rent", .amount_in_cents = -50_000 },
        .{ .date = .{ .year = 2015, .month = 12, .day = 1 }, .description = "Rent", .amount_in_cents = -50_000 },
        .{ .date = .{ .year = 2015, .month = 2, .day = 28 }, .description = "Rent", .amount_in_cents = -50_000 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "02/28/2015 | Rent                      |     ($500.00)\n" ++
        "12/01/2015 | Rent                      |     ($500.00)\n" ++
        "01/15/2016 | Rent                      |     ($500.00)\n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "date takes precedence over description" {
    // In the canonical cases the earlier entry also has the smaller description. Catches
    // comparing descriptions before dates.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 2 }, .description = "Apples", .amount_in_cents = -500 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Bananas", .amount_in_cents = -500 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Bananas                   |       ($5.00)\n" ++
        "01/02/2015 | Apples                    |       ($5.00)\n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "description takes precedence over amount" {
    // In the canonical cases the smaller description also has the smaller amount. Catches
    // comparing amounts before descriptions.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Bananas", .amount_in_cents = -500 },
        .{ .date = .{ .year = 2015, .month = 1, .day = 1 }, .description = "Apples", .amount_in_cents = 500 },
    };
    const expected =
        "Date       | Description               | Change       \n" ++
        "01/01/2015 | Apples                    |        $5.00 \n" ++
        "01/01/2015 | Bananas                   |       ($5.00)\n";
    try testFormatEntries(testing.allocator, .usd, .en_us, &entries, expected);
}

test "no memory is leaked when an allocation fails" {
    // Fails each allocation in turn. Catches memory that is not freed when a later allocation
    // fails.
    const entries = [_]Entry{
        .{ .date = .{ .year = 2015, .month = 3, .day = 12 }, .description = "Sell present", .amount_in_cents = 123_456 },
        .{ .date = .{ .year = 2015, .month = 3, .day = 11 }, .description = "Buy present", .amount_in_cents = -12_345 },
    };
    const expected =
        "Datum      | Omschrijving              | Verandering  \n" ++
        "11-03-2015 | Buy present               |    € -123,45 \n" ++
        "12-03-2015 | Sell present              |   € 1.234,56 \n";
    try testing.checkAllAllocationFailures(testing.allocator, testFormatEntries, .{ .eur, .nl_nl, &entries, expected });
}
