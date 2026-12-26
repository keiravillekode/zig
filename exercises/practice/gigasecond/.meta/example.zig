const std = @import("std");

pub const DateTime = struct {
    year: i32,
    /// 1 (January) to 12 (December)
    month: u4,
    /// 1 to 31
    day: u5,
    /// 0 to 23
    hour: u5 = 0,
    /// 0 to 59
    minute: u6 = 0,
    /// 0 to 59
    second: u6 = 0,
};

const gigasecond = 1_000_000_000;
const seconds_per_day = std.time.s_per_day;

// The Gregorian calendar repeats every 400 years.
const years_per_cycle = 400;
const days_per_cycle = 400 * 365 + 97;

// The calculations below use years that start on the 1st of March, so that a
// leap day is the final day of its year, and months that are numbered from
// 0 (March) to 11 (February). In such a year, 153 days elapse every 5 months.

/// Returns the number of days from 0000-03-01 to the given date.
fn daysFromDate(year: i32, month: u4, day: u5) i64 {
    const y: i64 = if (month < 3) year - 1 else year;
    const m: i64 = if (month < 3) @as(i64, month) + 9 else @as(i64, month) - 3;
    const leap_days = @divFloor(y, 4) - @divFloor(y, 100) + @divFloor(y, 400);
    return 365 * y + leap_days + @divFloor(153 * m + 2, 5) + (day - 1);
}

/// Returns the number of seconds from 0000-03-01T00:00:00 to `moment`.
fn toSeconds(moment: DateTime) i64 {
    const days = daysFromDate(moment.year, moment.month, moment.day);
    const seconds = @as(i64, moment.hour) * 3600 + @as(i64, moment.minute) * 60 + moment.second;
    return days * seconds_per_day + seconds;
}

/// Returns the moment that is `total` seconds after 0000-03-01T00:00:00.
fn fromSeconds(total: i64) DateTime {
    const days = @divFloor(total, seconds_per_day);
    const seconds = @mod(total, seconds_per_day);

    const cycle = @divFloor(days, days_per_cycle);
    const day_of_cycle = @mod(days, days_per_cycle);
    // The cycle's leap days fall on days 1460, 2921, ..., except for those on
    // days 36_524, 73_048 and 109_572, and the cycle ends with one on day 146_096.
    const year_of_cycle = @divFloor(
        day_of_cycle - @divFloor(day_of_cycle, 1460) + @divFloor(day_of_cycle, 36_524) - @divFloor(day_of_cycle, 146_096),
        365,
    );
    const day_of_year = day_of_cycle -
        (365 * year_of_cycle + @divFloor(year_of_cycle, 4) - @divFloor(year_of_cycle, 100));
    const m = @divFloor(5 * day_of_year + 2, 153);
    const day = day_of_year - @divFloor(153 * m + 2, 5) + 1;
    const month = if (m < 10) m + 3 else m - 9;
    const y = cycle * years_per_cycle + year_of_cycle;

    return .{
        .year = @intCast(if (month < 3) y + 1 else y),
        .month = @intCast(month),
        .day = @intCast(day),
        .hour = @intCast(@divFloor(seconds, 3600)),
        .minute = @intCast(@mod(@divFloor(seconds, 60), 60)),
        .second = @intCast(@mod(seconds, 60)),
    };
}

/// Returns the moment that is one gigasecond after `moment`.
pub fn add(moment: DateTime) DateTime {
    return fromSeconds(toSeconds(moment) + gigasecond);
}
