program TestRunner;

{$mode objfpc}{$H+}{$J-}

uses
  consoletestrunner, SimpleJSON.Test, System.JSON.Test;

var
  Application: TTestRunner;
begin
  Application := TTestRunner.Create(nil);
  try
    Application.Initialize;
    Application.Title := 'SimpleJSON-FP tests';
    Application.Run;
  finally
    Application.Free;
  end;
end.
