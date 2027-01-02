const std = @import("std");
const mem = std.mem;

pub const Family = struct {
    parent: []const u8,
    children: []const []const u8,
};

/// An undirected graph of people, in which parents are connected to their
/// children, and siblings are connected to each other.
const Graph = struct {
    ids: std.StringHashMapUnmanaged(usize) = .empty,
    /// The ids of the people that are connected to each person.
    relatives: std.ArrayList(std.ArrayList(usize)) = .empty,

    /// Returns the id of the person called `name`, who is added if necessary.
    fn person(self: *Graph, allocator: mem.Allocator, name: []const u8) mem.Allocator.Error!usize {
        const entry = try self.ids.getOrPut(allocator, name);
        if (!entry.found_existing) {
            entry.value_ptr.* = self.relatives.items.len;
            try self.relatives.append(allocator, .empty);
        }
        return entry.value_ptr.*;
    }

    fn connect(self: *Graph, allocator: mem.Allocator, a: usize, b: usize) mem.Allocator.Error!void {
        try self.relatives.items[a].append(allocator, b);
        try self.relatives.items[b].append(allocator, a);
    }

    /// Returns the length of the shortest path from `start` to `goal`, which
    /// a breadth-first search is the first to find.
    fn distance(self: *const Graph, allocator: mem.Allocator, start: usize, goal: usize) mem.Allocator.Error!?usize {
        const distances = try allocator.alloc(?usize, self.relatives.items.len);
        @memset(distances, null);
        distances[start] = 0;

        // Everyone joins the queue at most once, so it never needs to grow.
        var queue: std.ArrayList(usize) = try .initCapacity(allocator, distances.len);
        queue.appendAssumeCapacity(start);

        var next: usize = 0;
        while (next < queue.items.len) : (next += 1) {
            const current = queue.items[next];
            const steps = distances[current].?;
            if (current == goal) return steps;

            for (self.relatives.items[current].items) |relative| {
                if (distances[relative] != null) continue;
                distances[relative] = steps + 1;
                queue.appendAssumeCapacity(relative);
            }
        }
        return null;
    }
};

/// Returns the degree of separation between `person_a` and `person_b`, or
/// null when there is no known relationship between them.
pub fn degreeOfSeparation(
    allocator: mem.Allocator,
    family_tree: []const Family,
    person_a: []const u8,
    person_b: []const u8,
) mem.Allocator.Error!?usize {
    // Everything that is allocated here is temporary, so free it all at once.
    var arena_state: std.heap.ArenaAllocator = .init(allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    var graph: Graph = .{};
    for (family_tree) |family| {
        const parent = try graph.person(arena, family.parent);
        for (family.children, 0..) |name, i| {
            const child = try graph.person(arena, name);
            try graph.connect(arena, parent, child);
            for (family.children[0..i]) |sibling_name| {
                const sibling = try graph.person(arena, sibling_name);
                try graph.connect(arena, sibling, child);
            }
        }
    }

    const start = graph.ids.get(person_a) orelse return null;
    const goal = graph.ids.get(person_b) orelse return null;
    return graph.distance(arena, start, goal);
}
