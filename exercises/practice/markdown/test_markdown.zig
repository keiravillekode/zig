const std = @import("std");
const testing = std.testing;

const markdown = @import("markdown.zig");

test "parses normal text as a paragraph" {
    const expected = "<p>This will be a paragraph</p>";
    const actual = try markdown.parse(testing.allocator, "This will be a paragraph");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "parsing italics" {
    const expected = "<p><em>This will be italic</em></p>";
    const actual = try markdown.parse(testing.allocator, "_This will be italic_");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "parsing bold text" {
    const expected = "<p><strong>This will be bold</strong></p>";
    const actual = try markdown.parse(testing.allocator, "__This will be bold__");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "mixed normal, italics and bold text" {
    const expected = "<p>This will <em>be</em> <strong>mixed</strong></p>";
    const actual = try markdown.parse(testing.allocator, "This will _be_ __mixed__");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with h1 header level" {
    const expected = "<h1>This will be an h1</h1>";
    const actual = try markdown.parse(testing.allocator, "# This will be an h1");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with h2 header level" {
    const expected = "<h2>This will be an h2</h2>";
    const actual = try markdown.parse(testing.allocator, "## This will be an h2");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with h3 header level" {
    const expected = "<h3>This will be an h3</h3>";
    const actual = try markdown.parse(testing.allocator, "### This will be an h3");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with h4 header level" {
    const expected = "<h4>This will be an h4</h4>";
    const actual = try markdown.parse(testing.allocator, "#### This will be an h4");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with h5 header level" {
    const expected = "<h5>This will be an h5</h5>";
    const actual = try markdown.parse(testing.allocator, "##### This will be an h5");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with h6 header level" {
    const expected = "<h6>This will be an h6</h6>";
    const actual = try markdown.parse(testing.allocator, "###### This will be an h6");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "h7 header level is a paragraph" {
    const expected = "<p>####### This will not be an h7</p>";
    const actual = try markdown.parse(testing.allocator, "####### This will not be an h7");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "unordered lists" {
    const expected = "<ul><li>Item 1</li><li>Item 2</li></ul>";
    const actual = try markdown.parse(testing.allocator, "* Item 1\n* Item 2");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "With a little bit of everything" {
    const expected = "<h1>Header!</h1><ul><li><strong>Bold Item</strong></li><li><em>Italic Item</em></li></ul>";
    const actual = try markdown.parse(testing.allocator, "# Header!\n* __Bold Item__\n* _Italic Item_");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with markdown symbols in the header text that should not be interpreted" {
    const expected = "<h1>This is a header with # and * in the text</h1>";
    const actual = try markdown.parse(testing.allocator, "# This is a header with # and * in the text");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with markdown symbols in the list item text that should not be interpreted" {
    const expected = "<ul><li>Item 1 with a # in the text</li><li>Item 2 with * in the text</li></ul>";
    const actual = try markdown.parse(testing.allocator, "* Item 1 with a # in the text\n* Item 2 with * in the text");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "with markdown symbols in the paragraph text that should not be interpreted" {
    const expected = "<p>This is a paragraph with # and * in the text</p>";
    const actual = try markdown.parse(testing.allocator, "This is a paragraph with # and * in the text");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "unordered lists close properly with preceding and following lines" {
    const expected = "<h1>Start a list</h1><ul><li>Item 1</li><li>Item 2</li></ul><p>End a list</p>";
    const actual = try markdown.parse(testing.allocator, "# Start a list\n* Item 1\n* Item 2\nEnd a list");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "emphasis-several italic spans in one line" {
    // Canonical data has at most one span of each kind per line. This catches greedy matching,
    // from the first delimiter to the last one.
    const expected = "<p><em>one</em> and <em>two</em> and <em>three</em></p>";
    const actual = try markdown.parse(testing.allocator, "_one_ and _two_ and _three_");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "emphasis-several bold spans in one line" {
    // As above, for the two-character delimiter.
    const expected = "<p><strong>one</strong> and <strong>two</strong></p>";
    const actual = try markdown.parse(testing.allocator, "__one__ and __two__");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "emphasis-italic text inside bold text" {
    // Catches handling the contents of a bold span as plain text.
    const expected = "<p><strong>bold and <em>italic</em> text</strong></p>";
    const actual = try markdown.parse(testing.allocator, "__bold and _italic_ text__");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "emphasis-an underscore without a partner is ordinary text" {
    // Catches toggling emphasis on at every underscore, which opens an element that is never
    // closed.
    const expected = "<p>Use snake_case here</p>";
    const actual = try markdown.parse(testing.allocator, "Use snake_case here");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "emphasis-a double underscore without a partner is ordinary text" {
    // Catches reading an unmatched `__` as an empty italic span, or opening a bold element that
    // is never closed.
    const expected = "<p>Call __init first</p>";
    const actual = try markdown.parse(testing.allocator, "Call __init first");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "emphasis-in a header" {
    // Canonical data only has emphasis in paragraphs and list items. This catches converting it
    // for some kinds of line but not for others.
    const expected = "<h2>A <em>very</em> <strong>important</strong> header</h2>";
    const actual = try markdown.parse(testing.allocator, "## A _very_ __important__ header");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "line kinds-a header needs a space after the hashes" {
    // Catches counting the hashes and then skipping one character without looking at it.
    const expected = "<p>#hashtag</p>";
    const actual = try markdown.parse(testing.allocator, "#hashtag");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "line kinds-a list item needs a space after the asterisk" {
    // Catches testing only the first character of the line.
    const expected = "<p>*starred*</p>";
    const actual = try markdown.parse(testing.allocator, "*starred*");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "line kinds-a line of only hashes is a paragraph" {
    // Catches indexing past the end of the line when looking for the space after the hashes.
    const expected = "<p>###</p>";
    const actual = try markdown.parse(testing.allocator, "###");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "lists-a list is closed before a header" {
    // Canonical data only follows a list with a paragraph. This catches closing the list in the
    // paragraph branch but not in the header branch.
    const expected = "<ul><li>Item 1</li><li>Item 2</li></ul><h2>Next section</h2>";
    const actual = try markdown.parse(testing.allocator, "* Item 1\n* Item 2\n## Next section");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "lists-two lists separated by a paragraph" {
    // Catches state that is not reset when a list ends, so that the second list is not opened or
    // not closed.
    const expected = "<ul><li>One</li></ul><p>Between</p><ul><li>Two</li><li>Three</li></ul>";
    const actual = try markdown.parse(testing.allocator, "* One\nBetween\n* Two\n* Three");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "empty lines-empty input gives empty output" {
    // Catches emitting an empty paragraph for the single empty line that splitting an empty
    // string yields, and indexing into an empty line.
    const expected = "";
    const actual = try markdown.parse(testing.allocator, "");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "empty lines-a newline at the end of the input is ignored" {
    // Text files end with a newline, and canonical inputs do not. This catches an empty
    // paragraph after the last line.
    const expected = "<h1>Title</h1><p>Some text</p>";
    const actual = try markdown.parse(testing.allocator, "# Title\nSome text\n");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}

test "empty lines-empty lines between paragraphs are ignored" {
    // As above, in the middle of the input.
    const expected = "<p>First</p><p>Second</p>";
    const actual = try markdown.parse(testing.allocator, "First\n\nSecond");
    defer testing.allocator.free(actual);
    try testing.expectEqualStrings(expected, actual);
}
