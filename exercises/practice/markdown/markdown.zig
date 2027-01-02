const std = @import("std");

// This code passes the tests, but it is hard to read and hard to change.
// Refactor it, keeping the tests passing.

/// Converts Markdown to HTML. Caller owns the returned memory.
pub fn parse(allocator: std.mem.Allocator, markdown: []const u8) std.mem.Allocator.Error![]u8 {
    var a = std.heap.ArenaAllocator.init(allocator);
    defer a.deinit();
    var res: []const u8 = "";
    var l = false;
    var i: usize = 0;
    while (i <= markdown.len) {
        var j = i;
        while (j < markdown.len and markdown[j] != '\n') {
            j += 1;
        }
        const ln = markdown[i..j];
        i = j + 1;
        if (ln.len != 0) {
            var c: usize = 0;
            while (c < ln.len and ln[c] == '#') {
                c += 1;
            }
            if (c == 1 and ln.len > 1 and ln[1] == ' ') {
                if (l) {
                    res = try std.fmt.allocPrint(a.allocator(), "{s}</ul>", .{res});
                    l = false;
                }
                res = try std.fmt.allocPrint(a.allocator(), "{s}<h1>{s}</h1>", .{ res, try p(a.allocator(), ln[2..]) });
            } else if (c == 2 and ln.len > 2 and ln[2] == ' ') {
                if (l) {
                    res = try std.fmt.allocPrint(a.allocator(), "{s}</ul>", .{res});
                    l = false;
                }
                res = try std.fmt.allocPrint(a.allocator(), "{s}<h2>{s}</h2>", .{ res, try p(a.allocator(), ln[3..]) });
            } else if (c == 3 and ln.len > 3 and ln[3] == ' ') {
                if (l) {
                    res = try std.fmt.allocPrint(a.allocator(), "{s}</ul>", .{res});
                    l = false;
                }
                res = try std.fmt.allocPrint(a.allocator(), "{s}<h3>{s}</h3>", .{ res, try p(a.allocator(), ln[4..]) });
            } else if (c == 4 and ln.len > 4 and ln[4] == ' ') {
                if (l) {
                    res = try std.fmt.allocPrint(a.allocator(), "{s}</ul>", .{res});
                    l = false;
                }
                res = try std.fmt.allocPrint(a.allocator(), "{s}<h4>{s}</h4>", .{ res, try p(a.allocator(), ln[5..]) });
            } else if (c == 5 and ln.len > 5 and ln[5] == ' ') {
                if (l) {
                    res = try std.fmt.allocPrint(a.allocator(), "{s}</ul>", .{res});
                    l = false;
                }
                res = try std.fmt.allocPrint(a.allocator(), "{s}<h5>{s}</h5>", .{ res, try p(a.allocator(), ln[6..]) });
            } else if (c == 6 and ln.len > 6 and ln[6] == ' ') {
                if (l) {
                    res = try std.fmt.allocPrint(a.allocator(), "{s}</ul>", .{res});
                    l = false;
                }
                res = try std.fmt.allocPrint(a.allocator(), "{s}<h6>{s}</h6>", .{ res, try p(a.allocator(), ln[7..]) });
            } else if (ln[0] == '*' and ln.len > 1 and ln[1] == ' ') {
                if (!l) {
                    res = try std.fmt.allocPrint(a.allocator(), "{s}<ul>", .{res});
                    l = true;
                }
                res = try std.fmt.allocPrint(a.allocator(), "{s}<li>{s}</li>", .{ res, try p(a.allocator(), ln[2..]) });
            } else {
                if (l) {
                    res = try std.fmt.allocPrint(a.allocator(), "{s}</ul>", .{res});
                    l = false;
                }
                res = try std.fmt.allocPrint(a.allocator(), "{s}<p>{s}</p>", .{ res, try p(a.allocator(), ln) });
            }
        }
    }
    if (l) {
        res = try std.fmt.allocPrint(a.allocator(), "{s}</ul>", .{res});
    }
    return try allocator.dupe(u8, res);
}

fn p(a: std.mem.Allocator, t: []const u8) std.mem.Allocator.Error![]const u8 {
    var r: []const u8 = "";
    var k: usize = 0;
    while (k < t.len) {
        var done = false;
        if (t[k] == '_') {
            if (k + 1 < t.len and t[k + 1] == '_') {
                var m = k + 3;
                while (m + 1 < t.len) {
                    if (t[m] == '_' and t[m + 1] == '_') {
                        r = try std.fmt.allocPrint(a, "{s}<strong>{s}</strong>", .{ r, try p(a, t[k + 2 .. m]) });
                        k = m + 2;
                        done = true;
                        break;
                    }
                    m += 1;
                }
            }
            if (!done) {
                var m = k + 2;
                while (m < t.len) {
                    if (t[m] == '_') {
                        r = try std.fmt.allocPrint(a, "{s}<em>{s}</em>", .{ r, try p(a, t[k + 1 .. m]) });
                        k = m + 1;
                        done = true;
                        break;
                    }
                    m += 1;
                }
            }
        }
        if (!done) {
            r = try std.fmt.allocPrint(a, "{s}{c}", .{ r, t[k] });
            k += 1;
        }
    }
    return r;
}
