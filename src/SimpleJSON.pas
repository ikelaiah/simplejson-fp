unit SimpleJSON;

{$mode objfpc}{$H+}{$J-}
{ Public API. Values are reference counted. Keep the document acyclic and
  check for nil before reading an optional member or array element. }

interface

uses
  Classes, SysUtils;

type
  // Forward declarations
  IJSONValue = interface;
  IJSONObject = interface;
  IJSONArray = interface;

  // Core JSON value interface
  IJSONValue = interface
    ['{A0D8C764-395B-4A32-8C34-FB4957157241}']
    function GetAsString: string;
    function GetAsNumber: Double;
    function GetAsInteger: Integer;
    function GetAsBoolean: Boolean;
    function GetAsObject: IJSONObject;
    function GetAsArray: IJSONArray;

    function IsString: Boolean;
    function IsNumber: Boolean;
    function IsBoolean: Boolean;
    function IsObject: Boolean;
    function IsArray: Boolean;
    function IsNull: Boolean;

    function ToString(Pretty: Boolean = False): string;

    property AsString: string read GetAsString;
    property AsNumber: Double read GetAsNumber;
    property AsInteger: Integer read GetAsInteger;
    property AsBoolean: Boolean read GetAsBoolean;
    property AsObject: IJSONObject read GetAsObject;
    property AsArray: IJSONArray read GetAsArray;
  end;

  { A missing key returns nil. A JSON null is assigned and reports IsNull.
    Replacing a key preserves its original position in Names. }
  IJSONObject = interface(IJSONValue)
    ['{B2C7F915-0D47-4A8E-B652-D0F9E4D23179}']
    function GetValue(const Name: string): IJSONValue;
    procedure SetValue(const Name: string; Value: IJSONValue);
    function GetCount: Integer;
    function GetNames: TStringArray;

    procedure Add(const Name: string; Value: IJSONValue); overload;
    procedure Add(const Name: string; const Value: string); overload;
    procedure Add(const Name: string; Value: Integer); overload;
    procedure Add(const Name: string; Value: Double); overload;
    procedure Add(const Name: string; Value: Boolean); overload;

    procedure Remove(const Name: string);
    function Contains(const Name: string): Boolean;

    property Values[const Name: string]: IJSONValue read GetValue write SetValue; default;
    property Count: Integer read GetCount;
    property Names: TStringArray read GetNames;
  end;

  { Zero-based. Out-of-range reads return nil. Add appends a new element. }
  IJSONArray = interface(IJSONValue)
    ['{C9E0D732-C2B1-4E6F-9F8A-8E8D5F54B3E7}']
    function GetItem(Index: Integer): IJSONValue;
    procedure SetItem(Index: Integer; Value: IJSONValue);
    function GetCount: Integer;

    procedure Add(Value: IJSONValue); overload;
    procedure Add(const Value: string); overload;
    procedure Add(Value: Integer); overload;
    procedure Add(Value: Double); overload;
    procedure Add(Value: Boolean); overload;

    procedure Delete(Index: Integer);
    procedure Clear;

    property Items[Index: Integer]: IJSONValue read GetItem write SetItem; default;
    property Count: Integer read GetCount;
  end;

  // JSON exception class
  EJSONException = class(Exception);

  // JSON token types
  TJSONTokenType = (
    ttNone,
    ttCurlyOpen,
    ttCurlyClose,
    ttSquareOpen,
    ttSquareClose,
    ttColon,
    ttComma,
    ttString,
    ttNumber,
    ttTrue,
    ttFalse,
    ttNull
  );

  // JSON token record
  TJSONToken = record
    TokenType: TJSONTokenType;
    Value: string;
  end;

  // JSON static helper class
  TJSON = class
  public
    // Factory methods
    class function Obj: IJSONObject; static;
    class function Arr: IJSONArray; static;
    class function Str(const Value: string): IJSONValue; static;
    class function Num(Value: Double): IJSONValue; static;
    class function Int(Value: Integer): IJSONValue; static;
    class function Bool(Value: Boolean): IJSONValue; static;
    class function Null: IJSONValue; static;

    // Parsing methods
    class function Parse(const JSON: string): IJSONValue; static;
    { On failure Value is nil and Diagnostic contains the parse error.
      A successful parse clears Diagnostic, even when the value is JSON null. }
    class function TryParse(const JSON: string; out Value: IJSONValue): Boolean; overload; static;
    class function TryParse(const JSON: string; out Value: IJSONValue;
      out Diagnostic: string): Boolean; overload; static;

    // Formatting methods
    class function PrettyPrint(const JSON: string): string; static;
    class function Compact(const JSON: string): string; static;
  end;

{ Remove a key and return its former value. A missing key or nil object returns nil. }
function ExtractValue(Obj: IJSONObject; const Name: string): IJSONValue;

implementation

uses
  SimpleJSON.Types, SimpleJSON.Parser;

class function TJSON.Obj: IJSONObject;
begin
  Result := TJSONObject.Create;
end;

class function TJSON.Arr: IJSONArray;
begin
  Result := TJSONArray.Create;
end;

class function TJSON.Str(const Value: string): IJSONValue;
begin
  Result := TJSONString.Create(Value);
end;

class function TJSON.Num(Value: Double): IJSONValue;
begin
  Result := TJSONNumber.Create(Value);
end;

class function TJSON.Int(Value: Integer): IJSONValue;
begin
  Result := TJSONNumber.Create(Value);
end;

class function TJSON.Bool(Value: Boolean): IJSONValue;
begin
  Result := TJSONBoolean.Create(Value);
end;

class function TJSON.Null: IJSONValue;
begin
  Result := TJSONNull.Instance;
end;

class function TJSON.Parse(const JSON: string): IJSONValue;
var
  Parser: TJSONParser;
begin
  Parser := TJSONParser.Create;
  try
    Result := Parser.Parse(JSON);
  finally
    Parser.Free;
  end;
end;

class function TJSON.TryParse(const JSON: string; out Value: IJSONValue): Boolean;
var
  Diagnostic: string;
begin
  Result := TryParse(JSON, Value, Diagnostic);
end;

class function TJSON.TryParse(const JSON: string; out Value: IJSONValue;
  out Diagnostic: string): Boolean;
begin
  Diagnostic := '';
  try
    Value := Parse(JSON);
    Result := True;
  except
    on E: EJSONException do
    begin
      Diagnostic := E.Message;
      Value := nil;
      Result := False;
    end;
  end;
end;

class function TJSON.PrettyPrint(const JSON: string): string;
var
  Value: IJSONValue;
begin
  Value := Parse(JSON);
  Result := Value.ToString(True);
end;

class function TJSON.Compact(const JSON: string): string;
var
  Value: IJSONValue;
begin
  Value := Parse(JSON);
  Result := Value.ToString(False);
end;

function ExtractValue(Obj: IJSONObject; const Name: string): IJSONValue;
begin
  if Obj = nil then
    Exit(nil);
  Result := Obj.GetValue(Name);
  Obj.Remove(Name);
end;

end.
