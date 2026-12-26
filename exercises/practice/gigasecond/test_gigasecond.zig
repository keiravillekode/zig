const std = @import("std");
const testing = std.testing;

const gigasecond = @import("gigasecond.zig");
const DateTime = gigasecond.DateTime;

test "date only specification of time" {
    const moment: DateTime = .{ .year = 2011, .month = 4, .day = 25 };
    const expected: DateTime = .{ .year = 2043, .month = 1, .day = 1, .hour = 1, .minute = 46, .second = 40 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "second test for date only specification of time" {
    const moment: DateTime = .{ .year = 1977, .month = 6, .day = 13 };
    const expected: DateTime = .{ .year = 2009, .month = 2, .day = 19, .hour = 1, .minute = 46, .second = 40 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "third test for date only specification of time" {
    const moment: DateTime = .{ .year = 1959, .month = 7, .day = 19 };
    const expected: DateTime = .{ .year = 1991, .month = 3, .day = 27, .hour = 1, .minute = 46, .second = 40 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "full time specified" {
    const moment: DateTime = .{ .year = 2015, .month = 1, .day = 24, .hour = 22, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2046, .month = 10, .day = 2, .hour = 23, .minute = 46, .second = 40 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "full time with day roll-over" {
    const moment: DateTime = .{ .year = 2015, .month = 1, .day = 24, .hour = 23, .minute = 59, .second = 59 };
    const expected: DateTime = .{ .year = 2046, .month = 10, .day = 3, .hour = 1, .minute = 46, .second = 39 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "starts on a leap day" {
    // No canonical moment or result is in a leap year: catches a day count that adds the leap day to the wrong months of a leap year.
    const moment: DateTime = .{ .year = 2016, .month = 2, .day = 29 };
    const expected: DateTime = .{ .year = 2047, .month = 11, .day = 7, .hour = 1, .minute = 46, .second = 40 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "arrives on a leap day" {
    // Catches a conversion from a day count back to a month and day that uses 28 days for every February.
    const moment: DateTime = .{ .year = 2016, .month = 6, .day = 22, .hour = 10, .minute = 13, .second = 20 };
    const expected: DateTime = .{ .year = 2048, .month = 2, .day = 29, .hour = 12, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "arrives in the last second of a leap year" {
    // Day 366 of a leap year: catches a loop that peels off years using 365 days as its bound (the bug that froze the Zune players on 2008-12-31).
    const moment: DateTime = .{ .year = 2017, .month = 4, .day = 24, .hour = 22, .minute = 13, .second = 19 };
    const expected: DateTime = .{ .year = 2048, .month = 12, .day = 31, .hour = 23, .minute = 59, .second = 59 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "2100 is not a leap year" {
    // Catches a leap year rule that only tests divisibility by 4, which would arrive on the 29th of February.
    const moment: DateTime = .{ .year = 2068, .month = 6, .day = 21, .hour = 22, .minute = 13, .second = 20 };
    const expected: DateTime = .{ .year = 2100, .month = 3, .day = 1, .hour = 0, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "1900 is not a leap year" {
    // The same century rule on the other side of 1970, where a year-by-year loop that only counts forwards from 1970 fails.
    const moment: DateTime = .{ .year = 1868, .month = 6, .day = 21, .hour = 22, .minute = 13, .second = 20 };
    const expected: DateTime = .{ .year = 1900, .month = 3, .day = 1, .hour = 0, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "arrives before 1970" {
    // A negative number of seconds since 1970 that is not a whole number of days: catches truncating division and remainder (@divTrunc, @rem) where flooring is needed.
    const moment: DateTime = .{ .year = 1930, .month = 12, .day = 12, .hour = 4, .minute = 28, .second = 30 };
    const expected: DateTime = .{ .year = 1962, .month = 8, .day = 20, .hour = 6, .minute = 15, .second = 10 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "arrives in the last second of 1969" {
    // One second before the epoch is -1: catches truncation towards zero, which would report 1970-01-01.
    const moment: DateTime = .{ .year = 1938, .month = 4, .day = 24, .hour = 22, .minute = 13, .second = 19 };
    const expected: DateTime = .{ .year = 1969, .month = 12, .day = 31, .hour = 23, .minute = 59, .second = 59 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "arrives after 32-bit unsigned seconds overflow" {
    // 2^32 seconds after 1970: catches seconds held in a u32 (the canonical results already exceed an i32).
    const moment: DateTime = .{ .year = 2074, .month = 5, .day = 31, .hour = 4, .minute = 41, .second = 36 };
    const expected: DateTime = .{ .year = 2106, .month = 2, .day = 7, .hour = 6, .minute = 28, .second = 16 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}

test "starts in year 1" {
    // Far before 1970: a further check on flooring division and on loops or tables that only cover years near the epoch.
    const moment: DateTime = .{ .year = 1, .month = 1, .day = 1 };
    const expected: DateTime = .{ .year = 32, .month = 9, .day = 9, .hour = 1, .minute = 46, .second = 40 };
    try testing.expectEqual(expected, gigasecond.add(moment));
}
