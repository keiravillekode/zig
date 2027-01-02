const std = @import("std");
const mem = std.mem;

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

pub const DescriptionError = error{InvalidDescription};

const Description = union(enum) {
    now,
    asap,
    end_of_week,
    /// 1 (January) to 12 (December)
    month: u4,
    /// 1 to 4
    quarter: u4,

    fn parse(text: []const u8) DescriptionError!Description {
        if (mem.eql(u8, text, "NOW")) return .now;
        if (mem.eql(u8, text, "ASAP")) return .asap;
        if (mem.eql(u8, text, "EOW")) return .end_of_week;
        if (mem.endsWith(u8, text, "M")) {
            return .{ .month = try parseNumber(text[0 .. text.len - 1], 12) };
        }
        if (mem.startsWith(u8, text, "Q")) {
            return .{ .quarter = try parseNumber(text[1..], 4) };
        }
        return error.InvalidDescription;
    }

    /// Parses a number from 1 to `max` that is written with decimal digits only.
    fn parseNumber(digits: []const u8, max: u4) DescriptionError!u4 {
        for (digits) |digit| {
            if (!std.ascii.isDigit(digit)) return error.InvalidDescription;
        }
        const number = std.fmt.parseInt(u4, digits, 10) catch return error.InvalidDescription;
        if (number < 1 or number > max) return error.InvalidDescription;
        return number;
    }
};

const Weekday = enum(u3) { monday, tuesday, wednesday, thursday, friday, saturday, sunday };

fn isLeapYear(year: i32) bool {
    return @mod(year, 4) == 0 and (@mod(year, 100) != 0 or @mod(year, 400) == 0);
}

fn daysInMonth(year: i32, month: u4) u5 {
    return switch (month) {
        2 => if (isLeapYear(year)) 29 else 28,
        4, 6, 9, 11 => 30,
        else => 31,
    };
}

fn weekday(year: i32, month: u4, day: u5) Weekday {
    // Count the days since 0000-03-01, a Wednesday, in years that start on the
    // 1st of March, so that a leap day is the final day of its year. In such a
    // year, with months numbered from 0 (March), 153 days elapse every 5 months.
    const y: i64 = if (month < 3) year - 1 else year;
    const m: i64 = if (month < 3) @as(i64, month) + 9 else @as(i64, month) - 3;
    const leap_days = @divFloor(y, 4) - @divFloor(y, 100) + @divFloor(y, 400);
    const days = 365 * y + leap_days + @divFloor(153 * m + 2, 5) + (day - 1);
    return @enumFromInt(@mod(days + @intFromEnum(Weekday.wednesday), 7));
}

/// Returns the same time of day on the following day.
fn nextDay(moment: DateTime) DateTime {
    var next = moment;
    if (moment.day < daysInMonth(moment.year, moment.month)) {
        next.day += 1;
    } else if (moment.month < 12) {
        next.day = 1;
        next.month += 1;
    } else {
        next.day = 1;
        next.month = 1;
        next.year += 1;
    }
    return next;
}

fn firstWorkday(year: i32, month: u4) u5 {
    return switch (weekday(year, month, 1)) {
        .saturday => 3,
        .sunday => 2,
        else => 1,
    };
}

fn lastWorkday(year: i32, month: u4) u5 {
    const last = daysInMonth(year, month);
    return switch (weekday(year, month, last)) {
        .saturday => last - 1,
        .sunday => last - 2,
        else => last,
    };
}

fn twoHoursAfter(moment: DateTime) DateTime {
    var later = moment;
    if (moment.hour < 22) {
        later.hour += 2;
    } else {
        later = nextDay(moment);
        later.hour -= 22;
    }
    return later;
}

fn asSoonAsPossible(meeting_start: DateTime) DateTime {
    var delivery = meeting_start;
    if (meeting_start.hour < 13) {
        delivery.hour = 17;
    } else {
        delivery = nextDay(meeting_start);
        delivery.hour = 13;
    }
    delivery.minute = 0;
    delivery.second = 0;
    return delivery;
}

fn endOfWeek(meeting_start: DateTime) DateTime {
    const today = weekday(meeting_start.year, meeting_start.month, meeting_start.day);
    // A meeting at the weekend is treated like one on Thursday or Friday.
    const target: Weekday, const hour: u5 = switch (today) {
        .monday, .tuesday, .wednesday => .{ .friday, 17 },
        else => .{ .sunday, 20 },
    };
    var delivery = meeting_start;
    for (@intFromEnum(today)..@intFromEnum(target)) |_| {
        delivery = nextDay(delivery);
    }
    delivery.hour = hour;
    delivery.minute = 0;
    delivery.second = 0;
    return delivery;
}

fn startOfMonth(meeting_start: DateTime, month: u4) DateTime {
    const year = if (meeting_start.month < month) meeting_start.year else meeting_start.year + 1;
    return .{ .year = year, .month = month, .day = firstWorkday(year, month), .hour = 8 };
}

fn endOfQuarter(meeting_start: DateTime, quarter: u4) DateTime {
    const current_quarter = (meeting_start.month + 2) / 3;
    const year = if (current_quarter <= quarter) meeting_start.year else meeting_start.year + 1;
    const month = 3 * quarter;
    return .{ .year = year, .month = month, .day = lastWorkday(year, month), .hour = 8 };
}

/// Returns the moment by which work that is described by `description`
/// ("NOW", "ASAP", "EOW", "<N>M" or "Q<N>") is due, for a meeting that
/// started at `meeting_start`.
pub fn deliveryDate(meeting_start: DateTime, description: []const u8) DescriptionError!DateTime {
    return switch (try Description.parse(description)) {
        .now => twoHoursAfter(meeting_start),
        .asap => asSoonAsPossible(meeting_start),
        .end_of_week => endOfWeek(meeting_start),
        .month => |month| startOfMonth(meeting_start, month),
        .quarter => |quarter| endOfQuarter(meeting_start, quarter),
    };
}
