const std = @import("std");
const math = std.math;
const mem = std.mem;

pub const Currency = enum {
    usd,
    eur,

    fn symbol(self: Currency) []const u8 {
        return switch (self) {
            .usd => "$",
            .eur => "€",
        };
    }
};

pub const Locale = enum {
    en_us,
    nl_nl,

    fn header(self: Locale) []const u8 {
        return switch (self) {
            .en_us => "Date       | Description               | Change       \n",
            .nl_nl => "Datum      | Omschrijving              | Verandering  \n",
        };
    }
};

pub const Date = struct {
    year: u16,
    month: u8,
    day: u8,

    fn order(a: Date, b: Date) math.Order {
        return math.order(a.year, b.year).differ() orelse
            math.order(a.month, b.month).differ() orelse
            math.order(a.day, b.day);
    }
};

pub const Entry = struct {
    date: Date,
    description: []const u8,
    amount_in_cents: i64,

    /// Orders entries by date, then by description, then by amount.
    fn lessThan(_: void, a: Entry, b: Entry) bool {
        const order = a.date.order(b.date).differ() orelse
            mem.order(u8, a.description, b.description).differ() orelse
            math.order(a.amount_in_cents, b.amount_in_cents);
        return order == .lt;
    }
};

const description_width = 25;
const change_width = 13;
const ellipsis = "...";

/// Long enough for any `i64` amount, with its separators, sign and currency symbol.
const max_change_len = 40;

/// Returns the ledger as a table: a header line, then a line for each entry.
/// Every line is followed by a newline.
/// Caller owns the returned memory.
pub fn formatEntries(
    allocator: mem.Allocator,
    currency: Currency,
    locale: Locale,
    entries: []const Entry,
) mem.Allocator.Error![]u8 {
    const sorted = try allocator.dupe(Entry, entries);
    defer allocator.free(sorted);
    mem.sort(Entry, sorted, {}, Entry.lessThan);

    var table: std.ArrayList(u8) = .empty;
    errdefer table.deinit(allocator);
    try table.appendSlice(allocator, locale.header());
    for (sorted) |entry| {
        try appendDate(&table, allocator, locale, entry.date);
        try table.appendSlice(allocator, " | ");
        try appendDescription(&table, allocator, entry.description);
        try table.appendSlice(allocator, " | ");
        try appendChange(&table, allocator, currency, locale, entry.amount_in_cents);
        try table.append(allocator, '\n');
    }
    return table.toOwnedSlice(allocator);
}

fn appendDate(
    table: *std.ArrayList(u8),
    allocator: mem.Allocator,
    locale: Locale,
    date: Date,
) mem.Allocator.Error!void {
    switch (locale) {
        .en_us => try table.print(allocator, "{d:0>2}/{d:0>2}/{d:0>4}", .{ date.month, date.day, date.year }),
        .nl_nl => try table.print(allocator, "{d:0>2}-{d:0>2}-{d:0>4}", .{ date.day, date.month, date.year }),
    }
}

/// Appends the description, padded or truncated to the width of its column.
fn appendDescription(
    table: *std.ArrayList(u8),
    allocator: mem.Allocator,
    description: []const u8,
) mem.Allocator.Error!void {
    if (description.len > description_width) {
        try table.appendSlice(allocator, description[0 .. description_width - ellipsis.len]);
        try table.appendSlice(allocator, ellipsis);
    } else {
        try table.appendSlice(allocator, description);
        try table.appendNTimes(allocator, ' ', description_width - description.len);
    }
}

/// Appends the amount, right-aligned in its column.
fn appendChange(
    table: *std.ArrayList(u8),
    allocator: mem.Allocator,
    currency: Currency,
    locale: Locale,
    amount_in_cents: i64,
) mem.Allocator.Error!void {
    var buffer: [max_change_len]u8 = undefined;
    const change = formatChange(&buffer, currency, locale, amount_in_cents);
    // The euro sign is several bytes long, but takes up a single column.
    const columns = std.unicode.utf8CountCodepoints(change) catch unreachable;
    try table.appendNTimes(allocator, ' ', change_width -| columns);
    try table.appendSlice(allocator, change);
}

fn formatChange(buffer: []u8, currency: Currency, locale: Locale, amount_in_cents: i64) []const u8 {
    var change: std.ArrayList(u8) = .initBuffer(buffer);
    const negative = amount_in_cents < 0;
    // `@abs` returns a `u64`, so it is safe for the most negative `i64` too.
    const cents = @abs(amount_in_cents);
    switch (locale) {
        .en_us => {
            if (negative) change.appendAssumeCapacity('(');
            change.appendSliceAssumeCapacity(currency.symbol());
            appendGrouped(&change, cents / 100, ',');
            change.printAssumeCapacity(".{d:0>2}", .{cents % 100});
            change.appendAssumeCapacity(if (negative) ')' else ' ');
        },
        .nl_nl => {
            change.appendSliceAssumeCapacity(currency.symbol());
            change.appendAssumeCapacity(' ');
            if (negative) change.appendAssumeCapacity('-');
            appendGrouped(&change, cents / 100, '.');
            change.printAssumeCapacity(",{d:0>2} ", .{cents % 100});
        },
    }
    return change.items;
}

/// Appends the digits of `number`, with a `separator` between groups of three digits.
fn appendGrouped(text: *std.ArrayList(u8), number: u64, separator: u8) void {
    var buffer: [20]u8 = undefined;
    const digits = std.fmt.bufPrint(&buffer, "{d}", .{number}) catch unreachable;
    for (digits, 0..) |digit, i| {
        const remaining = digits.len - i;
        if (i != 0 and remaining % 3 == 0) text.appendAssumeCapacity(separator);
        text.appendAssumeCapacity(digit);
    }
}
