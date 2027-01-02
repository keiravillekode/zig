# Instructions append

## An external DSL

In this track the DSL is an external one: `parse` reads the text of a graph and returns a `Graph`.

## Syntax

A graph is the word `graph` followed by statements between braces.
Every statement ends with a semicolon.

```text
graph {
    [title="My graph", dpi=96];  // attributes of the graph
    a [color=red];               // a node, with an attribute
    b;                           # a node
    a -- b -- c [style=dotted];  // edges, each with the same attribute
}
```

- A node name is one or more ASCII letters or digits.
- An edge statement links two or more nodes with `--`, and creates the nodes that do not exist yet.
- An attribute list is optional after a node or after edges, and is a statement of its own for the graph.
  It holds one or more `name=value` pairs between square brackets, separated by commas.
- An attribute name is one or more ASCII letters or digits.
- An attribute value is either one or more ASCII letters or digits, or any characters other than `"` between double quotes.
- A comment runs from `//` or `#` to the end of the line, unless the `//` or `#` is inside double quotes.
- Whitespace, including newlines, may appear between any of the above, and is only needed to separate two adjacent words.

## The graph

Edges have no direction: `a -- b` and `b -- a` are the same edge, and a graph holds it only once.
Likewise a graph holds each node once, however often it is mentioned.

When a statement gives attributes to a node, to an edge or to the graph that already has attributes, the new attributes are added to them.
An attribute that is given again keeps only its latest value.

A `Value` is

- a `boolean` for the unquoted words `true` and `false`;
- an `integer` for an unquoted value that consists of digits only, which always fits in an `i64`;
- a `string` otherwise, and always when the value is quoted.
  The string does not include the quotes.

The nodes, the edges and the attributes of the returned `Graph` may be in any order.

## Errors

The doc comments on `ParseError` say which error to return.
When the text is invalid or an allocation fails, `parse` must free everything it has allocated.

## Memory

`parse` allocates with the given allocator, and `deinit` frees the graph.
The names and the strings of the graph may be slices of `text`: the tests keep `text` alive for as long as they use the graph.
