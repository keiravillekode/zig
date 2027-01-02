const std = @import("std");
const testing = std.testing;

const word_search = @import("word_search.zig");
const Location = word_search.Location;
const search = word_search.search;

const Gem = enum { diamond, emerald, ruby, sapphire, topaz };

test "Should accept an initial game grid and a target search word" {
    const grid = [_][]const u8{
        "jefblpepre",
    };
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "clojure"));
}

test "Should locate one word written left to right" {
    const grid = [_][]const u8{
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 1, .column = 7 } }), search(u8, &grid, "clojure"));
}

test "Should locate the same word written left to right in a different position" {
    const grid = [_][]const u8{
        "mtclojurer",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 3 }, .end = .{ .row = 1, .column = 9 } }), search(u8, &grid, "clojure"));
}

test "Should locate a different left to right word" {
    const grid = [_][]const u8{
        "coffeelplx",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 1, .column = 6 } }), search(u8, &grid, "coffee"));
}

test "Should locate that different left to right word in a different position" {
    const grid = [_][]const u8{
        "xcoffeezlp",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 2 }, .end = .{ .row = 1, .column = 7 } }), search(u8, &grid, "coffee"));
}

test "Should locate a left to right word in two line grid" {
    const grid = [_][]const u8{
        "jefblpepre",
        "tclojurerm",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 2, .column = 2 }, .end = .{ .row = 2, .column = 8 } }), search(u8, &grid, "clojure"));
}

test "Should locate a left to right word in three line grid" {
    const grid = [_][]const u8{
        "camdcimgtc",
        "jefblpepre",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 3, .column = 1 }, .end = .{ .row = 3, .column = 7 } }), search(u8, &grid, "clojure"));
}

test "Should locate a left to right word in ten line grid" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
}

test "Should locate that left to right word in a different position in a ten line grid" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "clojurermt",
        "jalaycalmp",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 9, .column = 1 }, .end = .{ .row = 9, .column = 7 } }), search(u8, &grid, "clojure"));
}

test "Should locate a different left to right word in a ten line grid" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "fortranftw",
        "alxhpburyi",
        "clojurermt",
        "jalaycalmp",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 7, .column = 1 }, .end = .{ .row = 7, .column = 7 } }), search(u8, &grid, "fortran"));
}

test "Should locate multiple words" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "fortranftw",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 7, .column = 1 }, .end = .{ .row = 7, .column = 7 } }), search(u8, &grid, "fortran"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
}

test "Should locate a single word written right to left" {
    const grid = [_][]const u8{
        "rixilelhrs",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 6 }, .end = .{ .row = 1, .column = 1 } }), search(u8, &grid, "elixir"));
}

test "Should locate multiple words written in different horizontal directions" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 6 }, .end = .{ .row = 5, .column = 1 } }), search(u8, &grid, "elixir"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
}

test "Should locate words written top to bottom" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 6 }, .end = .{ .row = 5, .column = 1 } }), search(u8, &grid, "elixir"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 10 }, .end = .{ .row = 10, .column = 10 } }), search(u8, &grid, "ecmascript"));
}

test "Should locate words written bottom to top" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 6 }, .end = .{ .row = 5, .column = 1 } }), search(u8, &grid, "elixir"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 10 }, .end = .{ .row = 10, .column = 10 } }), search(u8, &grid, "ecmascript"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 9 }, .end = .{ .row = 2, .column = 9 } }), search(u8, &grid, "rust"));
}

test "Should locate words written top left to bottom right" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 6 }, .end = .{ .row = 5, .column = 1 } }), search(u8, &grid, "elixir"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 10 }, .end = .{ .row = 10, .column = 10 } }), search(u8, &grid, "ecmascript"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 9 }, .end = .{ .row = 2, .column = 9 } }), search(u8, &grid, "rust"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 4, .column = 4 } }), search(u8, &grid, "java"));
}

test "Should locate words written bottom right to top left" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 6 }, .end = .{ .row = 5, .column = 1 } }), search(u8, &grid, "elixir"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 10 }, .end = .{ .row = 10, .column = 10 } }), search(u8, &grid, "ecmascript"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 9 }, .end = .{ .row = 2, .column = 9 } }), search(u8, &grid, "rust"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 4, .column = 4 } }), search(u8, &grid, "java"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 9, .column = 8 }, .end = .{ .row = 7, .column = 6 } }), search(u8, &grid, "lua"));
}

test "Should locate words written bottom left to top right" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 6 }, .end = .{ .row = 5, .column = 1 } }), search(u8, &grid, "elixir"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 10 }, .end = .{ .row = 10, .column = 10 } }), search(u8, &grid, "ecmascript"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 9 }, .end = .{ .row = 2, .column = 9 } }), search(u8, &grid, "rust"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 4, .column = 4 } }), search(u8, &grid, "java"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 9, .column = 8 }, .end = .{ .row = 7, .column = 6 } }), search(u8, &grid, "lua"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 6, .column = 3 }, .end = .{ .row = 3, .column = 6 } }), search(u8, &grid, "lisp"));
}

test "Should locate words written top right to bottom left" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 6 }, .end = .{ .row = 5, .column = 1 } }), search(u8, &grid, "elixir"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 10 }, .end = .{ .row = 10, .column = 10 } }), search(u8, &grid, "ecmascript"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 9 }, .end = .{ .row = 2, .column = 9 } }), search(u8, &grid, "rust"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 4, .column = 4 } }), search(u8, &grid, "java"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 9, .column = 8 }, .end = .{ .row = 7, .column = 6 } }), search(u8, &grid, "lua"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 6, .column = 3 }, .end = .{ .row = 3, .column = 6 } }), search(u8, &grid, "lisp"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 6, .column = 8 }, .end = .{ .row = 9, .column = 5 } }), search(u8, &grid, "ruby"));
}

test "Should fail to locate a word that is not in the puzzle" {
    const grid = [_][]const u8{
        "jefblpepre",
        "camdcimgtc",
        "oivokprjsm",
        "pbwasqroua",
        "rixilelhrs",
        "wolcqlirpc",
        "screeaumgr",
        "alxhpburyi",
        "jalaycalmp",
        "clojurermt",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 10, .column = 1 }, .end = .{ .row = 10, .column = 7 } }), search(u8, &grid, "clojure"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 6 }, .end = .{ .row = 5, .column = 1 } }), search(u8, &grid, "elixir"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 10 }, .end = .{ .row = 10, .column = 10 } }), search(u8, &grid, "ecmascript"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 5, .column = 9 }, .end = .{ .row = 2, .column = 9 } }), search(u8, &grid, "rust"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 4, .column = 4 } }), search(u8, &grid, "java"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 9, .column = 8 }, .end = .{ .row = 7, .column = 6 } }), search(u8, &grid, "lua"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 6, .column = 3 }, .end = .{ .row = 3, .column = 6 } }), search(u8, &grid, "lisp"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 6, .column = 8 }, .end = .{ .row = 9, .column = 5 } }), search(u8, &grid, "ruby"));
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "haskell"));
}

test "Should fail to locate words that are not on horizontal, vertical, or diagonal lines" {
    const grid = [_][]const u8{
        "abc",
        "def",
    };
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "aef"));
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "ced"));
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "abf"));
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "cbd"));
}

test "Should not concatenate different lines to find a horizontal word" {
    const grid = [_][]const u8{
        "abceli",
        "xirdfg",
    };
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "elixir"));
}

test "Should not wrap around horizontally to find a word" {
    const grid = [_][]const u8{
        "silabcdefp",
    };
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "lisp"));
}

test "Should not wrap around vertically to find a word" {
    const grid = [_][]const u8{
        "s",
        "u",
        "r",
        "a",
        "b",
        "c",
        "t",
    };
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "rust"));
}

test "Should locate a word after a false start" {
    // The canonical words never begin again part-way through a failed match.
    // Catches a matcher that reads each line once and starts again from nothing
    // when a letter does not fit: here it would give up on `coco` at the third `c`
    // and miss the word that begins at column 3.
    const grid = [_][]const u8{
        "cococoa",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 3 }, .end = .{ .row = 1, .column = 7 } }), search(u8, &grid, "cocoa"));
}

test "Should locate words that span the whole grid" {
    // One word in each of the eight directions, each of which touches two opposite
    // edges. Catches an off-by-one bounds check that rejects a word that ends in
    // the last column or in the first row: the canonical words only end at the
    // left and bottom edges.
    const grid = [_][]const u8{
        "abc",
        "def",
        "ghi",
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 1, .column = 3 } }), search(u8, &grid, "abc"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 3 }, .end = .{ .row = 1, .column = 1 } }), search(u8, &grid, "cba"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 3, .column = 1 } }), search(u8, &grid, "adg"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 3, .column = 1 }, .end = .{ .row = 1, .column = 1 } }), search(u8, &grid, "gda"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 3, .column = 3 } }), search(u8, &grid, "aei"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 3, .column = 3 }, .end = .{ .row = 1, .column = 1 } }), search(u8, &grid, "iea"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 3 }, .end = .{ .row = 3, .column = 1 } }), search(u8, &grid, "ceg"));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 3, .column = 1 }, .end = .{ .row = 1, .column = 3 } }), search(u8, &grid, "gec"));
}

test "Should not wrap around diagonally to find a word" {
    // The canonical data only tests wrapping along a row or a column. Catches a
    // solution that numbers the squares 0, 1, 2... and steps by `width + 1` or
    // `width - 1` without checking that it stays on the diagonal: z, i, g are 4
    // squares apart, and a, b, d are 2 squares apart.
    const grid = [_][]const u8{
        "azb",
        "cdi",
        "efh",
        "gjk",
    };
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "zig"));
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "abd"));
}

test "Should fail to locate a word in an empty grid" {
    // Catches taking the width from `grid[0]`, which panics when there are no
    // rows.
    const grid = [_][]const u8{};
    try testing.expectEqual(@as(?Location, null), search(u8, &grid, "zig"));
}

test "Should locate words made of Unicode code points" {
    // `search` is generic: these letters are `u21` code points, each of which is
    // three bytes of UTF-8, so a solution that only handles `u8` does not compile.
    const grid = [_][]const u21{
        &.{ 'さ', 'く', 'ら' },
        &.{ 'か', 'め', 'い' },
        &.{ 'な', 'つ', 'ぬ' },
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 1, .column = 3 } }), search(u21, &grid, &.{ 'さ', 'く', 'ら' }));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 3, .column = 1 } }), search(u21, &grid, &.{ 'さ', 'か', 'な' }));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 1 }, .end = .{ .row = 2, .column = 2 } }), search(u21, &grid, &.{ 'さ', 'め' }));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 2, .column = 3 }, .end = .{ .row = 3, .column = 3 } }), search(u21, &grid, &.{ 'い', 'ぬ' }));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 3, .column = 2 }, .end = .{ .row = 2, .column = 2 } }), search(u21, &grid, &.{ 'つ', 'め' }));
    try testing.expectEqual(@as(?Location, null), search(u21, &grid, &.{ 'ね', 'こ' }));
}

test "Should locate words made of enum values" {
    // `search` is generic: an enum has no arithmetic and no character code, so a
    // solution that converts letters to integers or calls `std.mem.eql(u8, ...)`
    // does not compile.
    const grid = [_][]const Gem{
        &.{ .ruby, .diamond, .topaz, .emerald },
        &.{ .sapphire, .emerald, .ruby, .sapphire },
        &.{ .topaz, .diamond, .sapphire, .ruby },
    };
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 1, .column = 4 }, .end = .{ .row = 3, .column = 2 } }), search(Gem, &grid, &.{ .emerald, .ruby, .diamond }));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 3, .column = 4 }, .end = .{ .row = 1, .column = 4 } }), search(Gem, &grid, &.{ .ruby, .sapphire, .emerald }));
    try testing.expectEqual(@as(?Location, .{ .start = .{ .row = 3, .column = 3 }, .end = .{ .row = 3, .column = 1 } }), search(Gem, &grid, &.{ .sapphire, .diamond, .topaz }));
    try testing.expectEqual(@as(?Location, null), search(Gem, &grid, &.{ .topaz, .topaz, .topaz }));
}
