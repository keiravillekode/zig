import textwrap

from lib import zint, zstr

HEADER = """const Entry = ledger.Entry;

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
"""

CURRENCIES = {"USD": ".usd", "EUR": ".eur"}
LOCALES = {"en_US": ".en_us", "nl_NL": ".nl_nl"}


def _comment(case):
    # Supplementary cases say, in a `comment`, which mistake they are there to catch.
    lines = textwrap.wrap(case.get("comment", ""), width=90)
    return "".join(f"    // {line}\n" for line in lines)


def _entry(entry):
    year, month, day = (int(part) for part in entry["date"].split("-"))
    return (
        f".{{ .date = .{{ .year = {year}, .month = {month}, .day = {day} }}, "
        f".description = {zstr(entry['description'])}, "
        f".amount_in_cents = {zint(entry['amountInCents'])} }}"
    )


def _entries(entries):
    if not entries:
        return "[_]Entry{}"
    return "[_]Entry{\n" + "".join(f"{_entry(e)},\n" for e in entries) + "}"


def _table(lines):
    # One string per line of the table, so that the spaces at the end of a line are
    # visible. Every line, including the last one, is followed by a newline.
    return " ++\n".join(zstr(line + "\n") for line in lines)


def gen_case(case):
    inp = case["input"]
    allocator = "testing.allocator"
    arguments = f"{CURRENCIES[inp['currency']]}, {LOCALES[inp['locale']]}, &entries, expected"
    if case["property"] == "formatEntriesAllocationFailures":
        call = f"testing.checkAllAllocationFailures({allocator}, testFormatEntries, .{{ {arguments} }})"
    else:
        call = f"testFormatEntries({allocator}, {arguments})"
    return (
        f"{_comment(case)}"
        f"    const entries = {_entries(inp['entries'])};\n"
        f"    const expected =\n{_table(case['expected'])};\n"
        f"    try {call};\n"
    )
