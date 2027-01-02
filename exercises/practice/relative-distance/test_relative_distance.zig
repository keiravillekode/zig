const std = @import("std");
const testing = std.testing;

const relative_distance = @import("relative_distance.zig");
const Family = relative_distance.Family;
const degreeOfSeparation = relative_distance.degreeOfSeparation;

fn discardDegreeOfSeparation(
    allocator: std.mem.Allocator,
    family_tree: []const Family,
    person_a: []const u8,
    person_b: []const u8,
) anyerror!void {
    _ = try degreeOfSeparation(allocator, family_tree, person_a, person_b);
}

test "Direct parent-child relation" {
    const family_tree = [_]Family{
        .{ .parent = "Vera", .children = &.{"Tomoko"} },
        .{ .parent = "Tomoko", .children = &.{"Aditi"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Vera", "Tomoko");
    try testing.expectEqual(@as(?usize, 1), actual);
}

test "Sibling relationship" {
    const family_tree = [_]Family{
        .{ .parent = "Dalia", .children = &.{ "Olga", "Yassin" } },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Olga", "Yassin");
    try testing.expectEqual(@as(?usize, 1), actual);
}

test "Two degrees of separation, grandchild" {
    const family_tree = [_]Family{
        .{ .parent = "Khadija", .children = &.{"Mateo"} },
        .{ .parent = "Mateo", .children = &.{"Rami"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Khadija", "Rami");
    try testing.expectEqual(@as(?usize, 2), actual);
}

test "Unrelated individuals" {
    const family_tree = [_]Family{
        .{ .parent = "Priya", .children = &.{"Rami"} },
        .{ .parent = "Kaito", .children = &.{"Elif"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Priya", "Kaito");
    try testing.expectEqual(@as(?usize, null), actual);
}

test "Complex graph, cousins" {
    const family_tree = [_]Family{
        .{ .parent = "Aiko", .children = &.{ "Bao", "Carlos" } },
        .{ .parent = "Bao", .children = &.{ "Dalia", "Elias" } },
        .{ .parent = "Carlos", .children = &.{ "Fatima", "Gustavo" } },
        .{ .parent = "Dalia", .children = &.{ "Hassan", "Isla" } },
        .{ .parent = "Elias", .children = &.{"Javier"} },
        .{ .parent = "Fatima", .children = &.{ "Khadija", "Liam" } },
        .{ .parent = "Gustavo", .children = &.{"Mina"} },
        .{ .parent = "Hassan", .children = &.{ "Noah", "Olga" } },
        .{ .parent = "Isla", .children = &.{"Pedro"} },
        .{ .parent = "Javier", .children = &.{ "Quynh", "Ravi" } },
        .{ .parent = "Khadija", .children = &.{"Sofia"} },
        .{ .parent = "Liam", .children = &.{ "Tariq", "Uma" } },
        .{ .parent = "Mina", .children = &.{ "Viktor", "Wang" } },
        .{ .parent = "Noah", .children = &.{"Xiomara"} },
        .{ .parent = "Olga", .children = &.{"Yuki"} },
        .{ .parent = "Pedro", .children = &.{ "Zane", "Aditi" } },
        .{ .parent = "Quynh", .children = &.{"Boris"} },
        .{ .parent = "Ravi", .children = &.{"Celine"} },
        .{ .parent = "Sofia", .children = &.{ "Diego", "Elif" } },
        .{ .parent = "Tariq", .children = &.{"Farah"} },
        .{ .parent = "Uma", .children = &.{"Giorgio"} },
        .{ .parent = "Viktor", .children = &.{ "Hana", "Ian" } },
        .{ .parent = "Wang", .children = &.{"Jing"} },
        .{ .parent = "Xiomara", .children = &.{"Kaito"} },
        .{ .parent = "Yuki", .children = &.{"Leila"} },
        .{ .parent = "Zane", .children = &.{"Mateo"} },
        .{ .parent = "Aditi", .children = &.{"Nia"} },
        .{ .parent = "Boris", .children = &.{"Oscar"} },
        .{ .parent = "Celine", .children = &.{"Priya"} },
        .{ .parent = "Diego", .children = &.{"Qi"} },
        .{ .parent = "Elif", .children = &.{"Rami"} },
        .{ .parent = "Farah", .children = &.{"Sven"} },
        .{ .parent = "Giorgio", .children = &.{"Tomoko"} },
        .{ .parent = "Hana", .children = &.{"Umar"} },
        .{ .parent = "Ian", .children = &.{"Vera"} },
        .{ .parent = "Jing", .children = &.{"Wyatt"} },
        .{ .parent = "Kaito", .children = &.{"Xia"} },
        .{ .parent = "Leila", .children = &.{"Yassin"} },
        .{ .parent = "Mateo", .children = &.{"Zara"} },
        .{ .parent = "Nia", .children = &.{"Antonio"} },
        .{ .parent = "Oscar", .children = &.{"Bianca"} },
        .{ .parent = "Priya", .children = &.{"Cai"} },
        .{ .parent = "Qi", .children = &.{"Dimitri"} },
        .{ .parent = "Rami", .children = &.{"Ewa"} },
        .{ .parent = "Sven", .children = &.{"Fabio"} },
        .{ .parent = "Tomoko", .children = &.{"Gabriela"} },
        .{ .parent = "Umar", .children = &.{"Helena"} },
        .{ .parent = "Vera", .children = &.{"Igor"} },
        .{ .parent = "Wyatt", .children = &.{"Jun"} },
        .{ .parent = "Xia", .children = &.{"Kim"} },
        .{ .parent = "Yassin", .children = &.{"Lucia"} },
        .{ .parent = "Zara", .children = &.{"Mohammed"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Dimitri", "Fabio");
    try testing.expectEqual(@as(?usize, 9), actual);
}

test "Complex graph, no shortcut, far removed nephew" {
    const family_tree = [_]Family{
        .{ .parent = "Aiko", .children = &.{ "Bao", "Carlos" } },
        .{ .parent = "Bao", .children = &.{ "Dalia", "Elias" } },
        .{ .parent = "Carlos", .children = &.{ "Fatima", "Gustavo" } },
        .{ .parent = "Dalia", .children = &.{ "Hassan", "Isla" } },
        .{ .parent = "Elias", .children = &.{"Javier"} },
        .{ .parent = "Fatima", .children = &.{ "Khadija", "Liam" } },
        .{ .parent = "Gustavo", .children = &.{"Mina"} },
        .{ .parent = "Hassan", .children = &.{ "Noah", "Olga" } },
        .{ .parent = "Isla", .children = &.{"Pedro"} },
        .{ .parent = "Javier", .children = &.{ "Quynh", "Ravi" } },
        .{ .parent = "Khadija", .children = &.{"Sofia"} },
        .{ .parent = "Liam", .children = &.{ "Tariq", "Uma" } },
        .{ .parent = "Mina", .children = &.{ "Viktor", "Wang" } },
        .{ .parent = "Noah", .children = &.{"Xiomara"} },
        .{ .parent = "Olga", .children = &.{"Yuki"} },
        .{ .parent = "Pedro", .children = &.{ "Zane", "Aditi" } },
        .{ .parent = "Quynh", .children = &.{"Boris"} },
        .{ .parent = "Ravi", .children = &.{"Celine"} },
        .{ .parent = "Sofia", .children = &.{ "Diego", "Elif" } },
        .{ .parent = "Tariq", .children = &.{"Farah"} },
        .{ .parent = "Uma", .children = &.{"Giorgio"} },
        .{ .parent = "Viktor", .children = &.{ "Hana", "Ian" } },
        .{ .parent = "Wang", .children = &.{"Jing"} },
        .{ .parent = "Xiomara", .children = &.{"Kaito"} },
        .{ .parent = "Yuki", .children = &.{"Leila"} },
        .{ .parent = "Zane", .children = &.{"Mateo"} },
        .{ .parent = "Aditi", .children = &.{"Nia"} },
        .{ .parent = "Boris", .children = &.{"Oscar"} },
        .{ .parent = "Celine", .children = &.{"Priya"} },
        .{ .parent = "Diego", .children = &.{"Qi"} },
        .{ .parent = "Elif", .children = &.{"Rami"} },
        .{ .parent = "Farah", .children = &.{"Sven"} },
        .{ .parent = "Giorgio", .children = &.{"Tomoko"} },
        .{ .parent = "Hana", .children = &.{"Umar"} },
        .{ .parent = "Ian", .children = &.{"Vera"} },
        .{ .parent = "Jing", .children = &.{"Wyatt"} },
        .{ .parent = "Kaito", .children = &.{"Xia"} },
        .{ .parent = "Leila", .children = &.{"Yassin"} },
        .{ .parent = "Mateo", .children = &.{"Zara"} },
        .{ .parent = "Nia", .children = &.{"Antonio"} },
        .{ .parent = "Oscar", .children = &.{"Bianca"} },
        .{ .parent = "Priya", .children = &.{"Cai"} },
        .{ .parent = "Qi", .children = &.{"Dimitri"} },
        .{ .parent = "Rami", .children = &.{"Ewa"} },
        .{ .parent = "Sven", .children = &.{"Fabio"} },
        .{ .parent = "Tomoko", .children = &.{"Gabriela"} },
        .{ .parent = "Umar", .children = &.{"Helena"} },
        .{ .parent = "Vera", .children = &.{"Igor"} },
        .{ .parent = "Wyatt", .children = &.{"Jun"} },
        .{ .parent = "Xia", .children = &.{"Kim"} },
        .{ .parent = "Yassin", .children = &.{"Lucia"} },
        .{ .parent = "Zara", .children = &.{"Mohammed"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Lucia", "Jun");
    try testing.expectEqual(@as(?usize, 14), actual);
}

test "Complex graph, some shortcuts, cross-down and cross-up, cousins several times removed, with unrelated family tree" {
    const family_tree = [_]Family{
        .{ .parent = "Aiko", .children = &.{ "Bao", "Carlos" } },
        .{ .parent = "Bao", .children = &.{"Dalia"} },
        .{ .parent = "Carlos", .children = &.{ "Fatima", "Gustavo" } },
        .{ .parent = "Dalia", .children = &.{ "Hassan", "Isla" } },
        .{ .parent = "Fatima", .children = &.{ "Khadija", "Liam" } },
        .{ .parent = "Gustavo", .children = &.{"Mina"} },
        .{ .parent = "Hassan", .children = &.{ "Noah", "Olga" } },
        .{ .parent = "Isla", .children = &.{"Pedro"} },
        .{ .parent = "Javier", .children = &.{ "Quynh", "Ravi" } },
        .{ .parent = "Khadija", .children = &.{"Sofia"} },
        .{ .parent = "Liam", .children = &.{ "Tariq", "Uma" } },
        .{ .parent = "Mina", .children = &.{ "Viktor", "Wang" } },
        .{ .parent = "Noah", .children = &.{"Xiomara"} },
        .{ .parent = "Olga", .children = &.{"Yuki"} },
        .{ .parent = "Pedro", .children = &.{ "Zane", "Aditi" } },
        .{ .parent = "Quynh", .children = &.{"Boris"} },
        .{ .parent = "Ravi", .children = &.{"Celine"} },
        .{ .parent = "Sofia", .children = &.{ "Diego", "Elif" } },
        .{ .parent = "Tariq", .children = &.{"Farah"} },
        .{ .parent = "Uma", .children = &.{"Giorgio"} },
        .{ .parent = "Viktor", .children = &.{ "Hana", "Ian" } },
        .{ .parent = "Wang", .children = &.{"Jing"} },
        .{ .parent = "Xiomara", .children = &.{"Kaito"} },
        .{ .parent = "Yuki", .children = &.{"Leila"} },
        .{ .parent = "Zane", .children = &.{"Mateo"} },
        .{ .parent = "Aditi", .children = &.{"Nia"} },
        .{ .parent = "Boris", .children = &.{"Oscar"} },
        .{ .parent = "Celine", .children = &.{"Priya"} },
        .{ .parent = "Diego", .children = &.{"Qi"} },
        .{ .parent = "Elif", .children = &.{"Rami"} },
        .{ .parent = "Farah", .children = &.{"Sven"} },
        .{ .parent = "Giorgio", .children = &.{"Tomoko"} },
        .{ .parent = "Hana", .children = &.{"Umar"} },
        .{ .parent = "Ian", .children = &.{"Vera"} },
        .{ .parent = "Jing", .children = &.{"Wyatt"} },
        .{ .parent = "Kaito", .children = &.{"Xia"} },
        .{ .parent = "Leila", .children = &.{"Yassin"} },
        .{ .parent = "Mateo", .children = &.{"Zara"} },
        .{ .parent = "Nia", .children = &.{"Antonio"} },
        .{ .parent = "Oscar", .children = &.{"Bianca"} },
        .{ .parent = "Priya", .children = &.{"Cai"} },
        .{ .parent = "Qi", .children = &.{"Dimitri"} },
        .{ .parent = "Rami", .children = &.{"Ewa"} },
        .{ .parent = "Sven", .children = &.{"Fabio"} },
        .{ .parent = "Tomoko", .children = &.{"Gabriela"} },
        .{ .parent = "Umar", .children = &.{"Helena"} },
        .{ .parent = "Vera", .children = &.{"Igor"} },
        .{ .parent = "Wyatt", .children = &.{"Jun"} },
        .{ .parent = "Xia", .children = &.{"Kim"} },
        .{ .parent = "Yassin", .children = &.{"Lucia"} },
        .{ .parent = "Zara", .children = &.{"Mohammed"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Wyatt", "Xia");
    try testing.expectEqual(@as(?usize, 12), actual);
}

test "Same person" {
    // Catches a search that only recognises the goal when it is reached from a
    // neighbour, and so reports 2 (there and back) or no relationship.
    const family_tree = [_]Family{
        .{ .parent = "Dalia", .children = &.{ "Olga", "Yassin" } },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Olga", "Olga");
    try testing.expectEqual(@as(?usize, 0), actual);
}

test "Person who is not in the family tree" {
    // Catches a hash map lookup that assumes that the name is present (`.?` or
    // `unreachable`).
    const family_tree = [_]Family{
        .{ .parent = "Vera", .children = &.{"Tomoko"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Aditi", "Vera");
    try testing.expectEqual(@as(?usize, null), actual);
}

test "Two parents of the same child" {
    // No canonical child has two parents: catches storing a single parent per
    // child, and a search for a common ancestor that never walks down through a
    // shared child.
    const family_tree = [_]Family{
        .{ .parent = "Helena", .children = &.{ "Isla", "Tariq" } },
        .{ .parent = "Isla", .children = &.{"Uma"} },
        .{ .parent = "Tariq", .children = &.{"Morphy"} },
        .{ .parent = "Erdős", .children = &.{"Kevin"} },
        .{ .parent = "Shusaku", .children = &.{"Kevin"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Erdős", "Shusaku");
    try testing.expectEqual(@as(?usize, 2), actual);
}

test "Large family" {
    // Sixteen siblings are all connected to each other: catches a search that
    // tries every possible route (there are more than 10^12 here) instead of
    // searching breadth-first, and one that only connects each child to the
    // sibling listed next to them (the canonical families have at most two
    // children).
    const family_tree = [_]Family{
        .{ .parent = "Aiko", .children = &.{ "Bao", "Carlos", "Dalia", "Elias", "Fatima", "Gustavo", "Hassan", "Isla", "Javier", "Khadija", "Liam", "Mina", "Noah", "Olga", "Pedro", "Quynh" } },
        .{ .parent = "Quynh", .children = &.{"Ravi"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Bao", "Ravi");
    try testing.expectEqual(@as(?usize, 2), actual);
}

test "Family tree that lists the youngest generation first" {
    // Every canonical parent is listed before their children: catches generation
    // numbers that are assigned in a single pass over the list.
    const family_tree = [_]Family{
        .{ .parent = "Yuki", .children = &.{ "Leila", "Zane" } },
        .{ .parent = "Olga", .children = &.{"Yuki"} },
        .{ .parent = "Hassan", .children = &.{ "Noah", "Olga" } },
        .{ .parent = "Noah", .children = &.{"Xiomara"} },
    };
    const actual = try degreeOfSeparation(testing.allocator, &family_tree, "Leila", "Xiomara");
    try testing.expectEqual(@as(?usize, 4), actual);
}

test "Out of memory" {
    // Makes each allocation fail in turn: catches memory that is leaked or freed
    // twice when an error is returned part-way, and a solution that hides
    // error.OutOfMemory instead of returning it.
    const family_tree = [_]Family{
        .{ .parent = "Helena", .children = &.{ "Isla", "Tariq" } },
        .{ .parent = "Isla", .children = &.{"Uma"} },
        .{ .parent = "Tariq", .children = &.{"Morphy"} },
        .{ .parent = "Erdős", .children = &.{"Kevin"} },
        .{ .parent = "Shusaku", .children = &.{"Kevin"} },
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        discardDegreeOfSeparation,
        .{ &family_tree, "Morphy", "Uma" },
    );
}
