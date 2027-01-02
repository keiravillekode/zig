const std = @import("std");
const mem = std.mem;

const header = "Team                           | MP |  W |  D |  L |  P\n";
const row_format = "{s:<30} | {d:>2} | {d:>2} | {d:>2} | {d:>2} | {d:>2}\n";

const Outcome = enum { win, draw, loss };

const Record = struct {
    wins: u32 = 0,
    draws: u32 = 0,
    losses: u32 = 0,

    fn played(self: Record) u32 {
        return self.wins + self.draws + self.losses;
    }

    fn points(self: Record) u32 {
        return 3 * self.wins + self.draws;
    }
};

/// Maps each team's name, which is a slice of the input, to its record.
/// An array hash map keeps its entries in an order that can be sorted.
const Table = std.StringArrayHashMapUnmanaged(Record);

/// Orders the teams by points, descending, and then by name.
const ByRank = struct {
    names: []const []const u8,
    records: []const Record,

    pub fn lessThan(self: ByRank, a: usize, b: usize) bool {
        const a_points = self.records[a].points();
        const b_points = self.records[b].points();
        if (a_points != b_points) return a_points > b_points;
        return mem.lessThan(u8, self.names[a], self.names[b]);
    }
};

/// Returns the record of `team`, which is added to the table when it is new.
/// The pointer is invalidated by the next call.
fn recordOf(table: *Table, allocator: mem.Allocator, team: []const u8) mem.Allocator.Error!*Record {
    const entry = try table.getOrPut(allocator, team);
    if (!entry.found_existing) entry.value_ptr.* = .{};
    return entry.value_ptr;
}

/// Tallies the match results in `input`, which holds one match per line.
/// Returns the table, in which every line is terminated by a newline.
/// Caller owns the returned memory.
pub fn tally(allocator: mem.Allocator, input: []const u8) mem.Allocator.Error![]u8 {
    var table: Table = .empty;
    defer table.deinit(allocator);

    var lines = mem.tokenizeScalar(u8, input, '\n');
    while (lines.next()) |line| {
        var fields = mem.splitScalar(u8, line, ';');
        const first = fields.next().?;
        const second = fields.next().?;
        const outcome = std.meta.stringToEnum(Outcome, fields.next().?).?;

        switch (outcome) {
            .win => {
                (try recordOf(&table, allocator, first)).wins += 1;
                (try recordOf(&table, allocator, second)).losses += 1;
            },
            .draw => {
                (try recordOf(&table, allocator, first)).draws += 1;
                (try recordOf(&table, allocator, second)).draws += 1;
            },
            .loss => {
                (try recordOf(&table, allocator, first)).losses += 1;
                (try recordOf(&table, allocator, second)).wins += 1;
            },
        }
    }

    table.sortUnstable(ByRank{ .names = table.keys(), .records = table.values() });

    var output: std.ArrayList(u8) = .empty;
    errdefer output.deinit(allocator);
    try output.appendSlice(allocator, header);
    for (table.keys(), table.values()) |team, record| {
        try output.print(allocator, row_format, .{
            team,
            record.played(),
            record.wins,
            record.draws,
            record.losses,
            record.points(),
        });
    }
    return output.toOwnedSlice(allocator);
}
