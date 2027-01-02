const std = @import("std");

// This code passes the tests, but it is hard to read and hard to change.
// Refactor it, keeping the tests passing.

pub const Currency = enum { usd, eur };

pub const Locale = enum { en_us, nl_nl };

pub const Date = struct { year: u16, month: u8, day: u8 };

pub const Entry = struct { date: Date, description: []const u8, amount_in_cents: i64 };

/// Returns the ledger as a table. Caller owns the returned memory.
pub fn formatEntries(allocator: std.mem.Allocator, currency: Currency, locale: Locale, entries: []const Entry) std.mem.Allocator.Error![]u8 {
    var ar = std.heap.ArenaAllocator.init(allocator);
    defer ar.deinit();
    const a = ar.allocator();
    var s: []const u8 = "";
    if (locale == .en_us) {
        s = try std.fmt.allocPrint(a, "{s}Date       | Description               | Change       \n", .{s});
    } else if (locale == .nl_nl) {
        s = try std.fmt.allocPrint(a, "{s}Datum      | Omschrijving              | Verandering  \n", .{s});
    }
    var es = try a.alloc(Entry, entries.len);
    var i: usize = 0;
    while (i < entries.len) {
        es[i] = entries[i];
        i += 1;
    }
    i = 0;
    while (i < es.len) {
        var j: usize = 0;
        while (j + 1 < es.len) {
            var sw = false;
            if (es[j].date.year > es[j + 1].date.year) {
                sw = true;
            } else if (es[j].date.year == es[j + 1].date.year) {
                if (es[j].date.month > es[j + 1].date.month) {
                    sw = true;
                } else if (es[j].date.month == es[j + 1].date.month) {
                    if (es[j].date.day > es[j + 1].date.day) {
                        sw = true;
                    } else if (es[j].date.day == es[j + 1].date.day) {
                        var k: usize = 0;
                        var c: i8 = 0;
                        while (k < es[j].description.len and k < es[j + 1].description.len) {
                            if (es[j].description[k] > es[j + 1].description[k]) {
                                c = 1;
                                break;
                            }
                            if (es[j].description[k] < es[j + 1].description[k]) {
                                c = -1;
                                break;
                            }
                            k += 1;
                        }
                        if (c == 0) {
                            if (es[j].description.len > es[j + 1].description.len) {
                                c = 1;
                            }
                            if (es[j].description.len < es[j + 1].description.len) {
                                c = -1;
                            }
                        }
                        if (c == 1) {
                            sw = true;
                        } else if (c == 0) {
                            if (es[j].amount_in_cents > es[j + 1].amount_in_cents) {
                                sw = true;
                            }
                        }
                    }
                }
            }
            if (sw) {
                const tmp = es[j];
                es[j] = es[j + 1];
                es[j + 1] = tmp;
            }
            j += 1;
        }
        i += 1;
    }
    i = 0;
    while (i < es.len) {
        const e = es[i];
        if (locale == .en_us) {
            if (e.date.month < 10) {
                s = try std.fmt.allocPrint(a, "{s}0{d}/", .{ s, e.date.month });
            } else {
                s = try std.fmt.allocPrint(a, "{s}{d}/", .{ s, e.date.month });
            }
            if (e.date.day < 10) {
                s = try std.fmt.allocPrint(a, "{s}0{d}/", .{ s, e.date.day });
            } else {
                s = try std.fmt.allocPrint(a, "{s}{d}/", .{ s, e.date.day });
            }
            if (e.date.year < 10) {
                s = try std.fmt.allocPrint(a, "{s}000{d}", .{ s, e.date.year });
            } else if (e.date.year < 100) {
                s = try std.fmt.allocPrint(a, "{s}00{d}", .{ s, e.date.year });
            } else if (e.date.year < 1000) {
                s = try std.fmt.allocPrint(a, "{s}0{d}", .{ s, e.date.year });
            } else {
                s = try std.fmt.allocPrint(a, "{s}{d}", .{ s, e.date.year });
            }
        } else if (locale == .nl_nl) {
            if (e.date.day < 10) {
                s = try std.fmt.allocPrint(a, "{s}0{d}-", .{ s, e.date.day });
            } else {
                s = try std.fmt.allocPrint(a, "{s}{d}-", .{ s, e.date.day });
            }
            if (e.date.month < 10) {
                s = try std.fmt.allocPrint(a, "{s}0{d}-", .{ s, e.date.month });
            } else {
                s = try std.fmt.allocPrint(a, "{s}{d}-", .{ s, e.date.month });
            }
            if (e.date.year < 10) {
                s = try std.fmt.allocPrint(a, "{s}000{d}", .{ s, e.date.year });
            } else if (e.date.year < 100) {
                s = try std.fmt.allocPrint(a, "{s}00{d}", .{ s, e.date.year });
            } else if (e.date.year < 1000) {
                s = try std.fmt.allocPrint(a, "{s}0{d}", .{ s, e.date.year });
            } else {
                s = try std.fmt.allocPrint(a, "{s}{d}", .{ s, e.date.year });
            }
        }
        s = try std.fmt.allocPrint(a, "{s} | ", .{s});
        if (e.description.len > 25) {
            var k: usize = 0;
            while (k < 22) {
                s = try std.fmt.allocPrint(a, "{s}{c}", .{ s, e.description[k] });
                k += 1;
            }
            s = try std.fmt.allocPrint(a, "{s}...", .{s});
        } else {
            s = try std.fmt.allocPrint(a, "{s}{s}", .{ s, e.description });
            var k: usize = e.description.len;
            while (k < 25) {
                s = try std.fmt.allocPrint(a, "{s} ", .{s});
                k += 1;
            }
        }
        s = try std.fmt.allocPrint(a, "{s} | ", .{s});
        var t: []const u8 = "";
        var n: usize = 0;
        if (locale == .en_us) {
            var x: i128 = e.amount_in_cents;
            var neg = false;
            if (x < 0) {
                x = -x;
                neg = true;
            }
            const d = try std.fmt.allocPrint(a, "{d}", .{@divTrunc(x, 100)});
            var m: usize = 0;
            while (m < d.len) {
                if (m > 0 and (d.len - m) % 3 == 0) {
                    t = try std.fmt.allocPrint(a, "{s},", .{t});
                }
                t = try std.fmt.allocPrint(a, "{s}{c}", .{ t, d[m] });
                m += 1;
            }
            if (@rem(x, 100) < 10) {
                t = try std.fmt.allocPrint(a, "{s}.0{d}", .{ t, @rem(x, 100) });
            } else {
                t = try std.fmt.allocPrint(a, "{s}.{d}", .{ t, @rem(x, 100) });
            }
            if (neg) {
                if (currency == .usd) {
                    t = try std.fmt.allocPrint(a, "(${s})", .{t});
                    n = t.len;
                } else if (currency == .eur) {
                    t = try std.fmt.allocPrint(a, "(€{s})", .{t});
                    n = t.len - 2;
                }
            } else {
                if (currency == .usd) {
                    t = try std.fmt.allocPrint(a, "${s} ", .{t});
                    n = t.len;
                } else if (currency == .eur) {
                    t = try std.fmt.allocPrint(a, "€{s} ", .{t});
                    n = t.len - 2;
                }
            }
        } else if (locale == .nl_nl) {
            var x: i128 = e.amount_in_cents;
            var neg = false;
            if (x < 0) {
                x = -x;
                neg = true;
            }
            const d = try std.fmt.allocPrint(a, "{d}", .{@divTrunc(x, 100)});
            var m: usize = 0;
            while (m < d.len) {
                if (m > 0 and (d.len - m) % 3 == 0) {
                    t = try std.fmt.allocPrint(a, "{s}.", .{t});
                }
                t = try std.fmt.allocPrint(a, "{s}{c}", .{ t, d[m] });
                m += 1;
            }
            if (@rem(x, 100) < 10) {
                t = try std.fmt.allocPrint(a, "{s},0{d}", .{ t, @rem(x, 100) });
            } else {
                t = try std.fmt.allocPrint(a, "{s},{d}", .{ t, @rem(x, 100) });
            }
            if (neg) {
                if (currency == .usd) {
                    t = try std.fmt.allocPrint(a, "$ -{s} ", .{t});
                    n = t.len;
                } else if (currency == .eur) {
                    t = try std.fmt.allocPrint(a, "€ -{s} ", .{t});
                    n = t.len - 2;
                }
            } else {
                if (currency == .usd) {
                    t = try std.fmt.allocPrint(a, "$ {s} ", .{t});
                    n = t.len;
                } else if (currency == .eur) {
                    t = try std.fmt.allocPrint(a, "€ {s} ", .{t});
                    n = t.len - 2;
                }
            }
        }
        while (n < 13) {
            t = try std.fmt.allocPrint(a, " {s}", .{t});
            n += 1;
        }
        s = try std.fmt.allocPrint(a, "{s}{s}\n", .{ s, t });
        i += 1;
    }
    return try allocator.dupe(u8, s);
}
