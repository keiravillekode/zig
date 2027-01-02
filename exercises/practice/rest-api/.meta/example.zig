const std = @import("std");
const json = std.json;
const mem = std.mem;

pub const Error = error{
    /// The URL is not part of the API.
    NotFound,
    /// A request names a user that has not been added.
    UnknownUser,
    /// The user to add exists already.
    DuplicateUser,
} || json.ParseError(json.Scanner);

/// Amounts are kept as a whole number of cents, so that adding and subtracting them is exact.
const Cents = i64;

fn toCents(amount: f64) Cents {
    return @intFromFloat(@round(amount * 100));
}

fn fromCents(cents: Cents) f64 {
    return @as(f64, @floatFromInt(cents)) / 100;
}

/// The JSON representation of a user.
const User = struct {
    name: []const u8,
    owes: json.ArrayHashMap(f64) = .{},
    owed_by: json.ArrayHashMap(f64) = .{},
    balance: f64 = 0,
};

/// What each of the other users owes to one user.
/// An amount is negative when it is the user who owes the other one, and it is never zero.
const Ledger = std.StringArrayHashMapUnmanaged(Cents);

pub const RestApi = struct {
    allocator: mem.Allocator,
    /// Owns the names and the ledgers of the users.
    arena: std.heap.ArenaAllocator,
    /// The ledger of each user, by name.
    ledgers: std.StringArrayHashMapUnmanaged(Ledger) = .empty,

    /// Creates an API whose initial state is the JSON `database`.
    /// Responses are allocated with `allocator`.
    pub fn init(allocator: mem.Allocator, database: []const u8) Error!RestApi {
        var api: RestApi = .{ .allocator = allocator, .arena = .init(allocator) };
        errdefer api.deinit();

        const parsed = try json.parseFromSlice(struct { users: []const User }, allocator, database, .{});
        defer parsed.deinit();

        for (parsed.value.users) |user| try api.addUser(user.name);
        // Every debt appears twice, in `owes` and in `owed_by`: reading one of them is enough.
        for (parsed.value.users) |user| {
            var debts = user.owes.map.iterator();
            while (debts.next()) |debt| {
                try api.lend(debt.key_ptr.*, user.name, toCents(debt.value_ptr.*));
            }
        }
        return api;
    }

    pub fn deinit(self: *RestApi) void {
        self.arena.deinit();
        self.* = undefined;
    }

    /// Handles a GET request, and returns the response.
    /// Caller owns the returned memory.
    pub fn get(self: *const RestApi, url: []const u8, payload: ?[]const u8) Error![]u8 {
        if (!mem.eql(u8, url, "/users")) return error.NotFound;

        var scratch: std.heap.ArenaAllocator = .init(self.allocator);
        defer scratch.deinit();

        const body = payload orelse return self.usersResponse(scratch.allocator(), self.ledgers.keys());
        const request = try json.parseFromSliceLeaky(
            struct { users: []const []const u8 },
            scratch.allocator(),
            body,
            .{},
        );
        return self.usersResponse(scratch.allocator(), request.users);
    }

    /// Handles a POST request, and returns the response.
    /// Caller owns the returned memory.
    pub fn post(self: *RestApi, url: []const u8, payload: []const u8) Error![]u8 {
        var scratch: std.heap.ArenaAllocator = .init(self.allocator);
        defer scratch.deinit();

        if (mem.eql(u8, url, "/add")) {
            const request = try json.parseFromSliceLeaky(
                struct { user: []const u8 },
                scratch.allocator(),
                payload,
                .{},
            );
            try self.addUser(request.user);
            const user = try self.describe(scratch.allocator(), request.user);
            return json.Stringify.valueAlloc(self.allocator, user, .{});
        }
        if (mem.eql(u8, url, "/iou")) {
            const request = try json.parseFromSliceLeaky(
                struct { lender: []const u8, borrower: []const u8, amount: f64 },
                scratch.allocator(),
                payload,
                .{},
            );
            try self.lend(request.lender, request.borrower, toCents(request.amount));
            return self.usersResponse(scratch.allocator(), &.{ request.lender, request.borrower });
        }
        return error.NotFound;
    }

    fn addUser(self: *RestApi, name: []const u8) Error!void {
        const arena = self.arena.allocator();
        const entry = try self.ledgers.getOrPut(arena, name);
        if (entry.found_existing) return error.DuplicateUser;
        errdefer self.ledgers.swapRemoveAt(entry.index);
        // `name` belongs to the caller, so keep a copy.
        entry.key_ptr.* = try arena.dupe(u8, name);
        entry.value_ptr.* = .empty;
    }

    fn lend(self: *RestApi, lender: []const u8, borrower: []const u8, cents: Cents) Error!void {
        const lent = self.ledgers.getEntry(lender) orelse return error.UnknownUser;
        const borrowed = self.ledgers.getEntry(borrower) orelse return error.UnknownUser;

        // Reserve the memory first, so that a failure cannot leave one ledger updated without the other.
        const arena = self.arena.allocator();
        try lent.value_ptr.ensureUnusedCapacity(arena, 1);
        try borrowed.value_ptr.ensureUnusedCapacity(arena, 1);

        adjust(lent.value_ptr, borrowed.key_ptr.*, cents);
        adjust(borrowed.value_ptr, lent.key_ptr.*, -cents);
    }

    /// Adds `cents` to what `other` owes to the owner of `ledger`.
    fn adjust(ledger: *Ledger, other: []const u8, cents: Cents) void {
        const entry = ledger.getOrPutAssumeCapacity(other);
        if (!entry.found_existing) entry.value_ptr.* = 0;
        entry.value_ptr.* += cents;
        if (entry.value_ptr.* == 0) ledger.swapRemoveAt(entry.index);
    }

    /// Returns the JSON representation of the user `name`, allocated in `arena`.
    fn describe(self: *const RestApi, arena: mem.Allocator, name: []const u8) Error!User {
        const ledger = self.ledgers.getPtr(name) orelse return error.UnknownUser;

        var user: User = .{ .name = name };
        var balance: Cents = 0;
        var debts = ledger.iterator();
        while (debts.next()) |debt| {
            const other = debt.key_ptr.*;
            const cents = debt.value_ptr.*;
            balance += cents;
            if (cents > 0) {
                try user.owed_by.map.put(arena, other, fromCents(cents));
            } else {
                try user.owes.map.put(arena, other, fromCents(-cents));
            }
        }
        user.balance = fromCents(balance);
        return user;
    }

    /// Returns a response that lists the users `names`, sorted by name.
    fn usersResponse(self: *const RestApi, arena: mem.Allocator, names: []const []const u8) Error![]u8 {
        const sorted = try arena.dupe([]const u8, names);
        mem.sort([]const u8, sorted, {}, struct {
            fn lessThan(_: void, a: []const u8, b: []const u8) bool {
                return mem.lessThan(u8, a, b);
            }
        }.lessThan);

        const users = try arena.alloc(User, sorted.len);
        for (users, sorted) |*user, name| user.* = try self.describe(arena, name);
        return json.Stringify.valueAlloc(self.allocator, .{ .users = users }, .{});
    }
};
