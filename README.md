# SimpleJSON-FP

Read, edit and write JSON in Free Pascal. The `SimpleJSON` unit gives you
reference-counted objects and arrays. The `System.JSON` unit provides a
class-based API for porting Delphi code.

[Release 1.2.0](https://github.com/ikelaiah/simplejson-fp/releases/tag/v1.2.0) · [User guide](docs/SimpleJSON.md) · [Cheat sheet](docs/cheat-sheet.md) · [Delphi migration](docs/System.JSON-Compatibility.md) · [FAQ](docs/FAQ.md) · [Changelog](CHANGELOG.md)

## Edit your first document

A project has one task. Add another, count the tasks and print the result.
This is the complete [basic example](examples/Basic/BasicExample.lpr).

```pascal
program BasicExample;

{$mode objfpc}{$H+}

uses
  SimpleJSON;

var
  Project: IJSONObject;
  Tasks: IJSONArray;
begin
  Project := TJSON.Parse('{"name":"Atlas","tasks":["parse"]}').AsObject;
  Tasks := Project['tasks'].AsArray;
  Tasks.Add('format');
  Project.Add('count', Tasks.Count);
  WriteLn(Project.ToString(True));
end.
```

```json
{
  "name": "Atlas",
  "tasks": [
    "parse",
    "format"
  ],
  "count": 2
}
```

`Tasks` refers to the array inside `Project`. Editing it updates the same
document. Both variables are interfaces, so Pascal releases them automatically.
Use `Project.ToString` for one line of JSON.

## Run it

Use Free Pascal 3.2.2 with the RTL and Free Component Library (FCL).
If your installation splits the units into packages, include `fcl-stl`
for the `ghashmap` unit. Run these commands from the directory where
you want to clone the repository.

```sh
git clone https://github.com/ikelaiah/simplejson-fp.git
cd simplejson-fp
fpc -Fusrc -FEexamples/Basic examples/Basic/BasicExample.lpr
```

| Environment | Run the example |
| --- | --- |
| Windows PowerShell | `.\examples\Basic\BasicExample.exe` |
| Linux or macOS | `./examples/Basic/BasicExample` |
| Lazarus | Open [BasicExample.lpi](examples/Basic/BasicExample.lpi) and press **F9**. Run the executable in a terminal to keep the output visible. |

**In your project** add the path to `src` with `-Fu` and put `SimpleJSON` in
your `uses` clause. In Lazarus you can also open
[simplejson_fp.lpk](packages/lazarus/simplejson_fp.lpk) via **Package → Open
Package File**, select **Compile**, then **Use → Add to Project**.

## Read input you don't control

`TryParse` checks syntax. Check the root type and each optional field separately.
A missing key returns `nil`. An explicit JSON `null` gives you a value with
`IsNull = True`.

```pascal
program ReadProject;

{$mode objfpc}{$H+}

uses
  SimpleJSON;

var
  Document, Name: IJSONValue;
  Diagnostic: string;
begin
  if not TJSON.TryParse('{"name":"Atlas"}', Document, Diagnostic) then
    WriteLn(StdErr, Diagnostic)
  else if Document.IsObject then
  begin
    Name := Document.AsObject['name'];
    if Assigned(Name) and Name.IsString then
      WriteLn(Name.AsString);
  end;
end.
```

Try replacing the input with `[1,]`. The diagnostic points to the closing
bracket, where the parser expected another value.

```text
Expected a JSON value at position 4
```

## Choose a starting point

| I want to… | Read | Run |
| --- | --- | --- |
| Understand how a document fits together | [Objects, arrays and values](docs/SimpleJSON.md#follow-a-value) | [Basic](examples/Basic/BasicExample.lpr) |
| Build, edit or format JSON | [Cheat sheet](docs/cheat-sheet.md) | [Create and edit](examples/JSONExample/json_example.pas) |
| Handle files, missing fields and Unicode | [User guide](docs/SimpleJSON.md) | [Seven examples](examples/Advanced/AdvancedExample.lpr) |
| Port Delphi code and manage ownership | [Migration guide](docs/System.JSON-Compatibility.md) | [System.JSON](examples/SystemJSON/SystemJSONExample.lpr) |
| Learn how the parser works | [Source map](docs/FAQ.md#how-does-the-parser-work) | [Parser tests](tests/SimpleJSON.Test.pas) |

## Run the tests

With FPCUnit installed, compile the [test runner](tests/TestRunner.lpr)
from the repository root. The `-B` flag rebuilds the units from source.

```sh
fpc -B -Fusrc -FEtests tests/TestRunner.lpr
```

Run `.\tests\TestRunner.exe -a --format=plain` in PowerShell or
`./tests/TestRunner -a --format=plain` on Unix. In Lazarus open
[TestRunner.lpi](tests/TestRunner.lpi) and pass the same arguments.

## Project

SimpleJSON-FP grew out of [TidyKit-FP](https://github.com/ikelaiah/tidykit-fp)
and is part of [FP Toolkit](https://ikelaiah.github.io/fp-toolkit/).
See the [contribution guide](CONTRIBUTING.md) and [MIT license](LICENSE.md).
