# SimpleJSON cheat sheet

[User guide](SimpleJSON.md) · [Class-based API](System.JSON-Compatibility.md) · [Public declarations](../src/SimpleJSON.pas)

Use `{$mode objfpc}{$H+}` and `uses SimpleJSON;`. The examples below use
`Obj: IJSONObject`, `Arr: IJSONArray`, `V: IJSONValue` and `Text, Error: string`.

## Read and write

| Task | Pascal |
| --- | --- |
| Parse or raise `EJSONException` | `V := TJSON.Parse(Text);` |
| Skip invalid input | `if not TJSON.TryParse(Text, V) then Exit;` |
| Report invalid input | `if not TJSON.TryParse(Text, V, Error) then WriteLn(Error);` |
| Write compact JSON | `Text := V.ToString;` |
| Indent an existing value | `Text := V.ToString(True);` |
| Reformat text | `Text := TJSON.PrettyPrint(Text);` or `Text := TJSON.Compact(Text);` |

## Build

| Result | Pascal |
| --- | --- |
| `{}` | `Obj := TJSON.Obj;` |
| `[]` | `Arr := TJSON.Arr;` |
| `"text"` | `V := TJSON.Str('text');` |
| `42` | `V := TJSON.Int(42);` |
| `0.25` | `V := TJSON.Num(0.25);` |
| `true` | `V := TJSON.Bool(True);` |
| `null` | `V := TJSON.Null;` |

`Add` accepts Pascal strings, integers, doubles, booleans or JSON interfaces.
Indexed assignment takes an `IJSONValue`.

## Edit

| Task | Object | Array |
| --- | --- | --- |
| Add | `Obj.Add('tasks', Arr);` | `Arr.Add('parse');` |
| Read | `V := Obj['tasks'];` | `V := Arr[0];` |
| Replace | `Obj['name'] := TJSON.Str('Atlas');` | `Arr[0] := TJSON.Str('format');` |
| Store JSON null | `Obj['name'] := TJSON.Null;` | `Arr[0] := TJSON.Null;` |
| Remove | `Obj.Remove('tasks');` | `Arr.Delete(0);` |
| Count | `Obj.Count` | `Arr.Count` |
| Iterate | `for Key in Obj.Names do WriteLn(Key);` | `for I := 0 to Arr.Count - 1 do WriteLn(Arr[I].ToString);` |

`V := ExtractValue(Obj, 'tasks');` removes the field and keeps the value.
`Arr.Clear;` removes every element. Use `Obj.Contains('tasks')` to test
membership even when the field contains `null`.

## Read an optional field

| Condition, in order | Meaning |
| --- | --- |
| `V = nil` | Missing key or out-of-range index. Stop here. |
| `V.IsNull` | Explicit JSON null |
| `V.IsString` | Read `V.AsString` for text or `V.ToString` for quoted JSON |
| `V.IsNumber` | Read `V.AsNumber` or `V.AsInteger` for a whole, in-range number |
| `V.IsBoolean` | Read `V.AsBoolean` |
| `V.IsObject` | Read `V.AsObject` |
| `V.IsArray` | Read `V.AsArray` |

See the [complete input checks](SimpleJSON.md#read-an-unfamiliar-document).
