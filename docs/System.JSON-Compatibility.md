# Porting Delphi code with System.JSON

[SimpleJSON guide](SimpleJSON.md) · [Class declarations](../src/System.JSON.pas) · [Runnable examples](../examples/SystemJSON/SystemJSONExample.lpr)

Use this unit when you want `TJSONObject`, `TJSONArray` and explicit
ownership. It implements a subset of the Delphi-style API. For new code
that benefits from reference counting, start with [SimpleJSON](../README.md).

## Parse a response

Keep the parsed root in a `TJSONValue` until you know its type. The
`finally` block covers every successful parse, even an unexpected root.

```pascal
program ReadResponse;

{$mode objfpc}{$H+}

uses
  System.JSON;

var
  Root: TJSONValue;
  Name: string;
begin
  Root := TJSONValue.ParseJSONValue('{"users":[{"name":"Ada"}]}');
  try
    if Root.TryGetValueString('users[0].name', Name) then
      WriteLn('First user = ', Name);
  finally
    Root.Free;
  end;
end.
```

```text
First user = Ada
```

`ParseJSONValue(Text)` raises `EJSONParseException` on invalid syntax. For
a `nil` result on failure use `TJSONValue.ParseJSONValue(Text, True, False)`.
The boolean arguments are `UseBool` and `RaiseExc` in that order.

- With `UseBool = True` the parser constructs `TJSONTrue` and `TJSONFalse`.
  With `False` it constructs `TJSONBool`. Both support `AsBoolean`.
- `TJSONValue.ParseJSONValue(Bytes, Offset, IsUTF8)` reads from a zero-based
  byte offset. The default input encoding is UTF-8. Pass `False` for
  `TEncoding.Unicode`.
- Both APIs share the [syntax and nesting limits](SimpleJSON.md#know-the-limits).
  Class-based numbers retain their text and convert on access.

## Translate common calls

| Delphi-style operation | Free Pascal equivalent |
| --- | --- |
| `GetValue<string>('name')` | `Obj.GetValueString('name', 'guest')` |
| `GetValue<Integer>('count')` | `Obj.GetValueInt('count', 0)` |
| `GetValue<Int64>('id')` | `Obj.GetValueInt64('id')` |
| `GetValue<Double>('score')` | `Obj.GetValueDouble('score')` |
| `GetValue<Boolean>('active')` | `Obj.GetValueBool('active', False)` |
| `TryGetValue<string>('name', S)` | `Obj.TryGetValueString('name', S)` |
| Read a child | `Obj.GetValue('user')` or `Arr[0]` |
| Read a path | `Root.FindValue('users[0].name')` |
| Copy a tree | `CopyOfRoot := Root.Clone;` |
| Send UTF-8 bytes | `Bytes := Root.ToBytes;` |

Typed getters return their default for a missing or mismatched type.
`TryGetValueString`, `TryGetValueInt`, `TryGetValueInt64`, `TryGetValueDouble`,
`TryGetValueBool` and `TryGetValueObj` return a success flag. Read the output
only on success. `TryGetValueObj` can return any `TJSONValue`, including a
scalar. Numeric conversions can round or raise on overflow. For plain integer
text `AsInt64` converts directly to preserve all 64 bits.

### Keys and paths

- `Obj.Get('user')` returns a pair. `Obj.GetValue('user')` returns its
  value. Both look up a literal key and return `nil` when absent.
- `FindValue` and `TryGetValue…` walk dot-separated names and zero-based
  indexes. Examples include `users[0].name`, `[1].id` and `rows[0][2]`.
  An empty path returns the starting value. Missing steps return `nil`.
  Wildcards and filters are unsupported.
- The typed `TJSONObject.GetValue…` methods first try the exact key. If
  `a.b` exists as a literal key, `Obj.GetValueInt('a.b')` reads it.
  `Obj.FindValue('a.b')` always traverses the nested object.
- `AddPair` appends. Duplicate keys stay in order and lookup returns the
  first matching pair. The interface API replaces duplicate values.

## Build a document and transfer ownership

```pascal
program BuildResponse;

{$mode objfpc}{$H+}

uses
  System.JSON;

var
  Project: TJSONObject;
  Tasks: TJSONArray;
  Removed: TJSONPair;
begin
  Project := TJSONObject.Create;
  try
    Project.AddPair('name', 'Atlas').AddPair('draft', True);
    Tasks := TJSONArray.Create;
    Project.AddPair('tasks', Tasks);
    Tasks.Add('parse').Add('format');

    Removed := Project.RemovePair('draft');
    Removed.Free;
    WriteLn(Project.Format(2));
  finally
    Project.Free;
  end;
end.
```

```json
{
  "name": "Atlas",
  "tasks": [
    "parse",
    "format"
  ]
}
```

Before removal, the project owns all three pairs. After removal, the caller
owns the detached `draft` pair and frees it separately.

```mermaid
flowchart TD
    caller["Caller"] --> project["Project · TJSONObject"]
    caller --> removed["Removed · draft pair"]
    project --> name["name pair"]
    project --> tasks["tasks pair"]
    tasks --> array["Tasks · TJSONArray"]
    array --> first["parse"]
    array --> second["format"]
    classDef release fill:#ffedd6,stroke:#ad570b,color:#66360f,stroke-width:2px
    class project,removed release
```

| Operation | Who frees the result? |
| --- | --- |
| `Create`, `ParseJSONValue`, `Clone` | You, unless you transfer it to a container |
| `AddPair`, `Add`, `AddElement` | The container owns the inserted child |
| `Get`, `GetValue`, `FindValue`, `Pairs[I]`, `Arr[I]` | The parent retains ownership. Use the result while it is attached and the parent is alive. |
| `RemovePair`, `Arr.Remove(I)`, `Arr.Pop` | You own the detached result. Free it or transfer it elsewhere. |
| `Arr.Delete(I)` | The array frees the element immediately |

Freeing a pair also frees its key and value. To attach a child to two parents,
give the second parent a `Clone`. For JSON null use `TJSONNull.Create`.

## Inspect and export

Iterate with `for Pair in Obj do` or `for Item in Arr do`. Read
`Pair.JsonString.Value` for the key and `Pair.JsonValue.ToJSON` for its
serialized value. `ToJSON` and `ToString` produce compact JSON. `Format(4)`
uses four spaces per level. `EstimatedByteSize` estimates the compact output
size. For the exact size after encoding, use `Length(Root.ToBytes)`.

[Run the compatibility demo](../examples/SystemJSON/SystemJSONExample.lpr) · [See the tests](../tests/System.JSON.Test.pas)
