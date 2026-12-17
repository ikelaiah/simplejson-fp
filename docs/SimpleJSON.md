# SimpleJSON user guide

[Run the first example](../README.md#run-it) · [Cheat sheet](cheat-sheet.md) · [System.JSON](System.JSON-Compatibility.md) · [FAQ](FAQ.md)

This guide uses `{$mode objfpc}{$H+}` and `uses SimpleJSON;`. Start with the
[17-line program](../examples/Basic/BasicExample.lpr) and keep it open as you read.

## Follow a value

Suppose you want the second task in this document.

```json
{"name":"Atlas","tasks":["parse","format"],"count":2}
```

```mermaid
flowchart TD
    root["Project · IJSONObject"]
    root -->|name| name["Atlas · string"]
    root -->|tasks| tasks["Tasks · IJSONArray"]
    root -->|count| count["2 · number"]
    tasks -->|0| first["parse · string"]
    tasks -->|1| second["format · string"]
    classDef selected fill:#d6f5ed,stroke:#087965,color:#073f35,stroke-width:2px
    class root,tasks,second selected
```

Read the expression from left to right. Each pair of brackets takes you one
step down the tree.

| Expression | What you have |
| --- | --- |
| `Project` | The root object |
| `Project['tasks']` | An `IJSONValue` for the entire array |
| `Project['tasks'].AsArray` | An `IJSONArray` with two elements |
| `Project['tasks'].AsArray[1]` | The second element, still an `IJSONValue` |
| `Project['tasks'].AsArray[1].AsString` | The Pascal string `format` |

`AsString` gives you the contents of a JSON string. `ToString` gives you
JSON text. For the second task, those results are `format` and `"format"`.

## Read an unfamiliar document

A parser can tell you whether the syntax is valid. Your application decides
what a valid project looks like. This complete program checks both.

```pascal
program FirstTask;

{$mode objfpc}{$H+}

uses
  SimpleJSON;

procedure ShowFirstTask(const Text: string);
var
  Root, Field: IJSONValue;
  Tasks: IJSONArray;
  Diagnostic: string;
begin
  if not TJSON.TryParse(Text, Root, Diagnostic) then
  begin
    WriteLn(Diagnostic);
    Exit;
  end;
  if not Root.IsObject then
  begin
    WriteLn('Expected a project object');
    Exit;
  end;

  Field := Root.AsObject['tasks'];
  if Field = nil then
    WriteLn('No task list supplied')
  else if Field.IsNull then
    WriteLn('Tasks disabled')
  else if not Field.IsArray then
    WriteLn('Expected an array of tasks')
  else
  begin
    Tasks := Field.AsArray;
    if Tasks.Count = 0 then
      WriteLn('Nothing scheduled')
    else if Tasks[0].IsString then
      WriteLn('First task = ', Tasks[0].AsString)
    else
      WriteLn('Expected a task name');
  end;
end;

begin
  ShowFirstTask('{"tasks":["parse","format"]}');
  ShowFirstTask('{}');
  ShowFirstTask('{"tasks":null}');
  ShowFirstTask('{"tasks":[]}');
  ShowFirstTask('{"tasks":42}');
  ShowFirstTask('[1,]');
end.
```

```text
First task = parse
No task list supplied
Tasks disabled
Nothing scheduled
Expected an array of tasks
Expected a JSON value at position 4
```

### Pick an error-handling style

| Call | Success | Invalid input |
| --- | --- | --- |
| `TJSON.Parse(Text)` | Returns an `IJSONValue` | Raises `EJSONException` |
| `TJSON.TryParse(Text, Root)` | `True` and a value | `False` and `Root = nil` |
| `TJSON.TryParse(Text, Root, Diagnostic)` | Also clears `Diagnostic` | Also returns the error message |

Positions start at **1** and count **bytes**. For `[1,]` the fourth byte is
`]`. The comma tells the reader to expect another value. Remove the comma
or supply the next value. With UTF-8 text a displayed character can occupy
several bytes.

### Check the value before converting

Check `Assigned(Value)` first if the key or index might be absent. Calling
a method on `nil` can cause an access violation.

| JSON | Check | Read as |
| --- | --- | --- |
| `"Atlas"` | `IsString` | `AsString` |
| `2` or `2.5` | `IsNumber` | `AsNumber` returns a `Double` |
| `true` or `false` | `IsBoolean` | `AsBoolean` |
| `{"name":"Atlas"}` | `IsObject` | `AsObject` |
| `["parse"]` | `IsArray` | `AsArray` |
| `null` | `IsNull` | Handle explicitly |

`AsInteger` checks that the stored number is whole and in the Pascal
`Integer` range. Fractional or out-of-range values raise `EJSONException`.
The same exception signals a mismatched accessor such as `AsString` on a
boolean. `TryParse` covers parsing only.

## Build and edit

Here is the same project built from scratch. The program prints one compact
document, moves the task list into another object and prints that object.

```pascal
program MoveTasks;

{$mode objfpc}{$H+}

uses
  SimpleJSON;

var
  Project, Queue: IJSONObject;
  Tasks: IJSONArray;
  Pending: IJSONValue;
begin
  Project := TJSON.Obj;
  Project.Add('name', 'Atlas');
  Tasks := TJSON.Arr;
  Tasks.Add('parse');
  Tasks.Add('format');
  Project.Add('tasks', Tasks);
  Project.Add('count', Tasks.Count);
  WriteLn(Project.ToString);

  Queue := TJSON.Obj;
  Pending := ExtractValue(Project, 'tasks');
  if Assigned(Pending) then
    Queue.Add('pending', Pending);
  Project.Remove('count');
  WriteLn(Queue.ToString);
end.
```

```json
{"name":"Atlas","tasks":["parse","format"],"count":2}
```

```json
{"pending":["parse","format"]}
```

**Object keys** are case-sensitive. `Add` replaces an existing value in
place. When parsing duplicate names the last value wins and the first
position is retained. `Names` gives a snapshot in insertion order.

**Arrays** start at zero. `Add` appends, indexed assignment replaces,
`Delete` shifts later items down and `Clear` empties the array. Out-of-range
reads return `nil`. Out-of-range writes and deletions have no effect.

**Removal** drops the container's reference. `ExtractValue` also returns the
removed value, or `nil` if absent. A retained interface keeps a child alive.
Assigning `nil` to an existing slot stores JSON `null`. Use `Remove` or
`Delete` to remove it.

## Choose an output format

| Starting point | Compact | Indented |
| --- | --- | --- |
| A value in memory | `Value.ToString` | `Value.ToString(True)` |
| A JSON string | `TJSON.Compact(Text)` | `TJSON.PrettyPrint(Text)` |

Indented output uses two spaces per level and the platform line ending.
Empty objects and arrays stay on one line. The text helpers parse the
document first, so duplicate names collapse and string escapes may change.
For file I/O, see `WorkWithFiles` in the [advanced example](../examples/Advanced/AdvancedExample.lpr).

## Know the limits

- **Input** must contain one JSON value. Remove any byte order mark first.
  Comments, trailing commas and unquoted keys are rejected.
- **Encoding** uses UTF-8 bytes. The scanner decodes `\uXXXX` escapes and
  surrogate pairs and rejects unpaired surrogates. It does not validate
  every byte of unescaped input as UTF-8.
- **Numbers** use a decimal point regardless of the machine's locale.
  Parsed numbers keep their original spelling for output, including `1.2300`
  and `9007199254740993`. Arithmetic through `AsNumber` uses `Double` and
  can round. Use strings for identifiers that must remain exact. Non-finite
  values and overflowing input are rejected.
- **Size** depends on available memory. Parsing builds the entire tree and
  accepts up to 256 nested arrays or objects, counting the root container.
- **Lifetime** depends on reference counting. Keep the tree acyclic.
  Adding an object to itself can leak memory and cause infinite recursion
  during serialization.

[Back to the README](../README.md) · [Look up an operation](cheat-sheet.md) · [Follow the implementation](FAQ.md#how-does-the-parser-work)
