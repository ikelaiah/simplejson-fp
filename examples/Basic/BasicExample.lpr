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
