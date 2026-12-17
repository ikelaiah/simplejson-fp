# SimpleJSON-FP FAQ

[User guide](SimpleJSON.md) · [Cheat sheet](cheat-sheet.md) · [Delphi migration](System.JSON-Compatibility.md)

## Why did a lookup return nil?

A key may be missing, spelled with different capitalization, or an array
index may be out of range. Check `Assigned(Value)` before calling a method.
A field containing JSON `null` is present and has `Value.IsNull = True`.

## Why does my string have extra quotes?

`TJSON.Str('Atlas').ToString` produces `"Atlas"`, including JSON quotes.
Use `AsString` to display the original text. When constructing JSON, pass
plain text to `Add` and let the writer escape it once.

## Why did changing one array change another?

An interface assignment shares the same value. The last reference keeps the
value alive, even after its parent goes out of scope. Pascal releases the
object when that last reference disappears. This is automatic reference
counting. Keep links from parents to children only, since a cycle can keep
both alive.

For an independent copy of a serializable document, use
`CopyOfProject := TJSON.Parse(Project.ToString).AsObject;`. This creates a
string and parses it again, so it costs time and memory for large documents.
The [class API](System.JSON-Compatibility.md) has a separate `Clone` method.

## Why use a factory?

`TJSON.Obj` is a factory method. It constructs an object and hands back
an `IJSONObject`. The interface tells you what you can do with the result.
The concrete class decides how to store it. Most programs only need
`SimpleJSON` in their `uses` clause.

## Why did a large ID change?

`AsNumber` uses floating point. Two adjacent large integers can map to the
same `Double`. To forward a parsed number unchanged, keep its `IJSONValue`
and serialize it directly. For example, `TJSON.Parse('9007199254740993').ToString`
keeps every digit. Prefer a JSON string if you control the ID format.

## How does the parser work?

Follow `{"tasks":["parse"]}` through the code. The scanner identifies a
left brace, a quoted name, a colon and a left bracket. The reader checks
where each token is legal. The selected API builds the containers.

```mermaid
flowchart TD
    text["UTF-8 JSON"] --> scanner["Scanner · tokens and byte positions"]
    scanner --> reader["Reader · grammar and depth"]
    reader --> interfaces["SimpleJSON · interfaces"]
    reader --> classes["System.JSON · classes"]
    interfaces --> writer["ToString"]
    classes --> format["ToJSON or Format"]
    writer --> output["JSON text"]
    format --> output
    classDef common fill:#e1ecff,stroke:#3266a8,color:#17385e
    classDef api fill:#d6f5ed,stroke:#087965,color:#073f35
    class scanner,reader common
    class interfaces,classes api
```

| To understand… | Start here |
| --- | --- |
| Public types, factories and `TryParse` | [SimpleJSON.pas](../src/SimpleJSON.pas) |
| Escapes, surrogate pairs and number syntax | [SimpleJSON.Scanner.pas](../src/SimpleJSON.Scanner.pas) |
| Delimiters, recursion limits and interface construction | [SimpleJSON.Parser.pas](../src/SimpleJSON.Parser.pas) |
| Ordered object keys and conversions | [SimpleJSON.Types.pas](../src/SimpleJSON.Types.pas) |
| Quoting, numeric output and indentation | [SimpleJSON.Writer.pas](../src/SimpleJSON.Writer.pas) |
| Class construction, ownership and paths | [System.JSON.pas](../src/System.JSON.pas) |

The two APIs share the scanner, grammar and routines for quoting strings and
formatting doubles. Each builds its own tree so that class-based callers keep
their pair order, duplicate names and ownership rules. `SimpleJSON.Factory`
remains available as an alias for the public factory.

## Where should a regression test go?

Use [SimpleJSON.Test.pas](../tests/SimpleJSON.Test.pas) for interfaces and
[System.JSON.Test.pas](../tests/System.JSON.Test.pas) for classes. If you
change the grammar, exercise both entry points. For writing changes, check
the exact JSON and parse it again to verify the value.
[Run the suite](../README.md#run-the-tests).
