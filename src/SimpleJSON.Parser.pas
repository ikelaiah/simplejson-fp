unit SimpleJSON.Parser;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, SimpleJSON, SimpleJSON.Scanner;

const
  MaxJSONDepth = 256;

type
  { Both APIs read the same grammar. Each builds its own tree so that ownership,
    duplicate keys and numeric conversions follow the chosen API. }
  TJSONReader = class
  private
    FScanner: TJSONScanner;
    FCurrent: TJSONToken;
    FDepth: Integer;
    procedure Advance;
    procedure Fail(const Message: string);
  protected
    procedure Start(const JSON: string);
    function ReadValue: TJSONToken;
    function ReadKey: string;
    function HasNext(Closing: TJSONTokenType; First: Boolean): Boolean;
    procedure Finish;
    property Scanner: TJSONScanner read FScanner;
  public
    destructor Destroy; override;
  end;

  TJSONParser = class(TJSONReader)
  private
    function ParseValue: IJSONValue;
  public
    function Parse(const JSON: string): IJSONValue;
  end;

implementation

uses
  SimpleJSON.Types;

destructor TJSONReader.Destroy;
begin
  FScanner.Free;
  inherited Destroy;
end;

procedure TJSONReader.Start(const JSON: string);
begin
  FreeAndNil(FScanner);
  FScanner := TJSONScanner.Create(JSON);
  FDepth := 0;
  Advance;
end;

procedure TJSONReader.Advance;
begin
  FCurrent := FScanner.GetNextToken;
end;

procedure TJSONReader.Fail(const Message: string);
begin
  raise EJSONException.CreateFmt('%s at position %d', [Message, FScanner.TokenStart]);
end;

function TJSONReader.ReadValue: TJSONToken;
begin
  case FCurrent.TokenType of
    ttCurlyOpen, ttSquareOpen:
      begin
        Inc(FDepth);
        if FDepth > MaxJSONDepth then
          Fail(Format('Nesting exceeds %d levels', [MaxJSONDepth]));
      end;
    ttString, ttNumber, ttTrue, ttFalse, ttNull: ;
  else
    Fail('Expected a JSON value');
  end;
  Result := FCurrent;
  Advance;
end;

function TJSONReader.ReadKey: string;
begin
  if FCurrent.TokenType <> ttString then
    Fail('Expected a quoted property name');
  Result := FCurrent.Value;
  Advance;
  if FCurrent.TokenType <> ttColon then
    Fail('Expected ":" after the property name');
  Advance;
end;

function TJSONReader.HasNext(Closing: TJSONTokenType; First: Boolean): Boolean;
begin
  if FCurrent.TokenType = Closing then
  begin
    Dec(FDepth);
    Advance;
    Exit(False);
  end;
  if not First then
  begin
    if FCurrent.TokenType <> ttComma then
    begin
      if Closing = ttCurlyClose then
        Fail('Expected "," or "}"')
      else
        Fail('Expected "," or "]"');
    end;
    Advance;
  end;
  Result := True;
end;

procedure TJSONReader.Finish;
begin
  if FCurrent.TokenType <> ttNone then
    Fail('Unexpected data after JSON value');
end;

function TJSONParser.ParseValue: IJSONValue;
var
  Token: TJSONToken;
  Position: SizeInt;
  Obj: IJSONObject;
  Arr: IJSONArray;
  Key: string;
begin
  Result := nil;
  Position := Scanner.TokenStart;
  Token := ReadValue;
  case Token.TokenType of
    ttCurlyOpen:
      begin
        Obj := TJSONObject.Create;
        while HasNext(ttCurlyClose, Obj.Count = 0) do
        begin
          Key := ReadKey;
          Obj.Add(Key, ParseValue());
        end;
        Result := Obj;
      end;
    ttSquareOpen:
      begin
        Arr := TJSONArray.Create;
        while HasNext(ttSquareClose, Arr.Count = 0) do
          Arr.Add(ParseValue());
        Result := Arr;
      end;
    ttString: Result := TJSONString.Create(Token.Value);
    ttNumber: Result := TJSONNumber.FromToken(Token.Value, Position);
    ttTrue, ttFalse: Result := TJSONBoolean.Create(Token.TokenType = ttTrue);
    ttNull: Result := TJSONNull.Instance;
  end;
end;

function TJSONParser.Parse(const JSON: string): IJSONValue;
begin
  Start(JSON);
  Result := ParseValue;
  Finish;
end;

end.
