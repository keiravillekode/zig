const std = @import("std");
const testing = std.testing;

const swift_scheduling = @import("swift_scheduling.zig");
const DateTime = swift_scheduling.DateTime;

test "NOW translates to two hours later" {
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 11, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "NOW"));
}

test "ASAP before one in the afternoon translates to today at five in the afternoon" {
    const meeting_start: DateTime = .{ .year = 1999, .month = 6, .day = 3, .hour = 9, .minute = 45, .second = 0 };
    const expected: DateTime = .{ .year = 1999, .month = 6, .day = 3, .hour = 17, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "ASAP"));
}

test "ASAP at one in the afternoon translates to tomorrow at one in the afternoon" {
    const meeting_start: DateTime = .{ .year = 2008, .month = 12, .day = 21, .hour = 13, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2008, .month = 12, .day = 22, .hour = 13, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "ASAP"));
}

test "ASAP after one in the afternoon translates to tomorrow at one in the afternoon" {
    const meeting_start: DateTime = .{ .year = 2008, .month = 12, .day = 21, .hour = 14, .minute = 50, .second = 0 };
    const expected: DateTime = .{ .year = 2008, .month = 12, .day = 22, .hour = 13, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "ASAP"));
}

test "EOW on Monday translates to Friday at five in the afternoon" {
    const meeting_start: DateTime = .{ .year = 2025, .month = 2, .day = 3, .hour = 16, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2025, .month = 2, .day = 7, .hour = 17, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW on Tuesday translates to Friday at five in the afternoon" {
    const meeting_start: DateTime = .{ .year = 1997, .month = 4, .day = 29, .hour = 10, .minute = 50, .second = 0 };
    const expected: DateTime = .{ .year = 1997, .month = 5, .day = 2, .hour = 17, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW on Wednesday translates to Friday at five in the afternoon" {
    const meeting_start: DateTime = .{ .year = 2005, .month = 9, .day = 14, .hour = 11, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2005, .month = 9, .day = 16, .hour = 17, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW on Thursday translates to Sunday at eight in the evening" {
    const meeting_start: DateTime = .{ .year = 2011, .month = 5, .day = 19, .hour = 8, .minute = 30, .second = 0 };
    const expected: DateTime = .{ .year = 2011, .month = 5, .day = 22, .hour = 20, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW on Friday translates to Sunday at eight in the evening" {
    const meeting_start: DateTime = .{ .year = 2022, .month = 8, .day = 5, .hour = 14, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2022, .month = 8, .day = 7, .hour = 20, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW translates to leap day" {
    const meeting_start: DateTime = .{ .year = 2008, .month = 2, .day = 25, .hour = 10, .minute = 30, .second = 0 };
    const expected: DateTime = .{ .year = 2008, .month = 2, .day = 29, .hour = 17, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "2M before the second month of this year translates to the first workday of the second month of this year" {
    const meeting_start: DateTime = .{ .year = 2007, .month = 1, .day = 2, .hour = 14, .minute = 15, .second = 0 };
    const expected: DateTime = .{ .year = 2007, .month = 2, .day = 1, .hour = 8, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "2M"));
}

test "11M in the eleventh month translates to the first workday of the eleventh month of next year" {
    const meeting_start: DateTime = .{ .year = 2013, .month = 11, .day = 21, .hour = 15, .minute = 30, .second = 0 };
    const expected: DateTime = .{ .year = 2014, .month = 11, .day = 3, .hour = 8, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "11M"));
}

test "4M in the eleventh month translates to the first workday of the fourth month of next year" {
    const meeting_start: DateTime = .{ .year = 2019, .month = 11, .day = 18, .hour = 15, .minute = 15, .second = 0 };
    const expected: DateTime = .{ .year = 2020, .month = 4, .day = 1, .hour = 8, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "4M"));
}

test "Q1 in the first quarter translates to the last workday of the first quarter of this year" {
    const meeting_start: DateTime = .{ .year = 2003, .month = 1, .day = 1, .hour = 10, .minute = 45, .second = 0 };
    const expected: DateTime = .{ .year = 2003, .month = 3, .day = 31, .hour = 8, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "Q1"));
}

test "Q4 in the second quarter translates to the last workday of the fourth quarter of this year" {
    const meeting_start: DateTime = .{ .year = 2001, .month = 4, .day = 9, .hour = 9, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2001, .month = 12, .day = 31, .hour = 8, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "Q4"));
}

test "Q3 in the fourth quarter translates to the last workday of the third quarter of next year" {
    const meeting_start: DateTime = .{ .year = 2022, .month = 10, .day = 6, .hour = 11, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2023, .month = 9, .day = 29, .hour = 8, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "Q3"));
}

test "Q2 starting in the last month of the second quarter translates to the last workday of the second quarter of this year" {
    const meeting_start: DateTime = .{ .year = 2019, .month = 6, .day = 15, .hour = 9, .minute = 50, .second = 0 };
    const expected: DateTime = .{ .year = 2019, .month = 6, .day = 28, .hour = 8, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "Q2"));
}

test "NOW keeps the minutes and seconds" {
    // Every canonical time is on a whole minute: catches a result that is rebuilt from the date and hour only.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 41, .second = 27 };
    const expected: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 11, .minute = 41, .second = 27 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "NOW"));
}

test "NOW late in the evening translates to early the next day" {
    // Catches an hour of 24 (or an overflowing u5) where the day has to roll over.
    const meeting_start: DateTime = .{ .year = 2015, .month = 7, .day = 14, .hour = 22, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2015, .month = 7, .day = 15, .hour = 0, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "NOW"));
}

test "NOW on the last evening of a year translates to the next year" {
    // Catches day and month rollover that do not carry into the month and the year.
    const meeting_start: DateTime = .{ .year = 2021, .month = 12, .day = 31, .hour = 23, .minute = 15, .second = 30 };
    const expected: DateTime = .{ .year = 2022, .month = 1, .day = 1, .hour = 1, .minute = 15, .second = 30 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "NOW"));
}

test "NOW on the 28th of February in a leap year translates to the leap day" {
    // 2000 is a leap year: catches a rule that treats every century year as a common year.
    const meeting_start: DateTime = .{ .year = 2000, .month = 2, .day = 28, .hour = 23, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2000, .month = 2, .day = 29, .hour = 1, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "NOW"));
}

test "NOW on the 28th of February in a common year translates to the first of March" {
    // 2100 is not a leap year: catches a rule that only tests divisibility by 4.
    const meeting_start: DateTime = .{ .year = 2100, .month = 2, .day = 28, .hour = 23, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2100, .month = 3, .day = 1, .hour = 1, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "NOW"));
}

test "ASAP one second before one in the afternoon translates to today at five in the afternoon" {
    // The canonical morning meeting starts before noon: catches a cut-off at 12:00 instead of 13:00.
    const meeting_start: DateTime = .{ .year = 1999, .month = 6, .day = 3, .hour = 12, .minute = 59, .second = 59 };
    const expected: DateTime = .{ .year = 1999, .month = 6, .day = 3, .hour = 17, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "ASAP"));
}

test "ASAP in the afternoon of the last day of a thirty day month translates to the next month" {
    // Catches 'tomorrow' computed as day + 1 without month rollover, or with 31 days for every month.
    const meeting_start: DateTime = .{ .year = 2008, .month = 4, .day = 30, .hour = 15, .minute = 20, .second = 0 };
    const expected: DateTime = .{ .year = 2008, .month = 5, .day = 1, .hour = 13, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "ASAP"));
}

test "ASAP in the afternoon of the last day of a year translates to the next year" {
    // Catches month rollover that does not carry into the year.
    const meeting_start: DateTime = .{ .year = 2008, .month = 12, .day = 31, .hour = 13, .minute = 0, .second = 1 };
    const expected: DateTime = .{ .year = 2009, .month = 1, .day = 1, .hour = 13, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "ASAP"));
}

test "EOW on Thursday at the end of a year translates to Sunday in the next year" {
    // Catches adding days to the day of the month without carrying into the month and the year.
    const meeting_start: DateTime = .{ .year = 2026, .month = 12, .day = 31, .hour = 9, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2027, .month = 1, .day = 3, .hour = 20, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW on Wednesday before 1970" {
    // Every canonical meeting is after 1970: catches a weekday found with truncating remainder (@rem, or % on a negative day count), or through unsigned seconds since 1970.
    const meeting_start: DateTime = .{ .year = 1969, .month = 7, .day = 16, .hour = 13, .minute = 32, .second = 0 };
    const expected: DateTime = .{ .year = 1969, .month = 7, .day = 18, .hour = 17, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW on Thursday before 1970" {
    // As above, on the other side of the Wednesday/Thursday boundary, so that a weekday that is one day out in either direction is caught.
    const meeting_start: DateTime = .{ .year = 1969, .month = 7, .day = 17, .hour = 10, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 1969, .month = 7, .day = 20, .hour = 20, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW on Thursday just after the missing leap day of 1900" {
    // 1900 is not a leap year: a weekday calculation that only tests divisibility by 4 sees a Wednesday.
    const meeting_start: DateTime = .{ .year = 1900, .month = 3, .day = 1, .hour = 8, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 1900, .month = 3, .day = 4, .hour = 20, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "EOW on Wednesday just after the missing leap day of 2100" {
    // 2100 is not a leap year: a weekday calculation that only tests divisibility by 4 sees a Thursday.
    const meeting_start: DateTime = .{ .year = 2100, .month = 3, .day = 3, .hour = 8, .minute = 0, .second = 0 };
    const expected: DateTime = .{ .year = 2100, .month = 3, .day = 5, .hour = 17, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "EOW"));
}

test "12M in the eleventh month translates to the first workday of the twelfth month of this year" {
    // The first of December 2024 is a Sunday, which no canonical case has: catches skipping a Sunday by two days, as for a Saturday, or not at all.
    const meeting_start: DateTime = .{ .year = 2024, .month = 11, .day = 30, .hour = 23, .minute = 59, .second = 59 };
    const expected: DateTime = .{ .year = 2024, .month = 12, .day = 2, .hour = 8, .minute = 0, .second = 0 };
    try testing.expectEqual(expected, try swift_scheduling.deliveryDate(meeting_start, "12M"));
}

test "invalid description-unknown description" {
    // Catches a final else branch that treats any other text as one of the known descriptions.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    try testing.expectError(error.InvalidDescription, swift_scheduling.deliveryDate(meeting_start, "SOON"));
}

test "invalid description-month zero" {
    // Catches a month number that is only checked against its upper bound.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    try testing.expectError(error.InvalidDescription, swift_scheduling.deliveryDate(meeting_start, "0M"));
}

test "invalid description-month thirteen" {
    // Catches a month number that is not range checked: as a u4 it is accepted, and gives a 13th month.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    try testing.expectError(error.InvalidDescription, swift_scheduling.deliveryDate(meeting_start, "13M"));
}

test "invalid description-month without a number" {
    // Catches slicing off the final letter and parsing, where the empty text is not handled.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    try testing.expectError(error.InvalidDescription, swift_scheduling.deliveryDate(meeting_start, "M"));
}

test "invalid description-month with a sign" {
    // std.fmt.parseInt accepts a sign and underscores: catches passing it whatever precedes the M.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    try testing.expectError(error.InvalidDescription, swift_scheduling.deliveryDate(meeting_start, "+3M"));
}

test "invalid description-quarter zero" {
    // Catches a quarter number that is only checked against its upper bound.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    try testing.expectError(error.InvalidDescription, swift_scheduling.deliveryDate(meeting_start, "Q0"));
}

test "invalid description-quarter five" {
    // Catches a quarter number that is not range checked, and gives a 15th month.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    try testing.expectError(error.InvalidDescription, swift_scheduling.deliveryDate(meeting_start, "Q5"));
}

test "invalid description-empty description" {
    // Catches indexing the first or last character before checking the length.
    const meeting_start: DateTime = .{ .year = 2012, .month = 2, .day = 13, .hour = 9, .minute = 0, .second = 0 };
    try testing.expectError(error.InvalidDescription, swift_scheduling.deliveryDate(meeting_start, ""));
}
