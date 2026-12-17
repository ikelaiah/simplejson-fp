unit SimpleJSON.Writer;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, SimpleJSON;

type
  // JSON writer class 
  TJSONWriter = class
  private
    FStringBuilder: TStringBuilder;
    FIndentLevel: Integer;
    FIndentChars: string;
    FCompact: Boolean;
    
    procedure WriteIndent;
    procedure WriteNewLine;
    procedure WriteString(const S: string);
    procedure WriteValue(Value: IJSONValue);
    procedure WriteObject(Obj: IJSONObject);
    procedure WriteArray(Arr: IJSONArray);
  public
    constructor Create(ACompact: Boolean = False; const AIndentChars: string = '  ');
    destructor Destroy; override;
    function Write(Value: IJSONValue): string;
  end;

function QuoteJSONString(const S: string): string;
function JSONFormatSettings: TFormatSettings;
function FormatJSONNumber(Value: Double): string;

implementation

function JSONFormatSettings: TFormatSettings;
begin
  Result := DefaultFormatSettings;
  Result.DecimalSeparator := '.';
  Result.ThousandSeparator := #0;
end;

function FormatJSONNumber(Value: Double): string;
var
  Settings: TFormatSettings;
  Parsed: Double;
begin
  Settings := JSONFormatSettings;
  Result := FloatToStr(Value, Settings);
  // Keep short decimals readable. Use more digits if they are needed to
  // recover the original Double. Never trim zeros from the exponent.
  if not TryStrToFloat(Result, Parsed, Settings) or (Parsed <> Value) then
  begin
    Str(Value, Result);
    Result := TrimLeft(Result);
  end;
end;

function QuoteJSONString(const S: string): string;
var
  I, Start: SizeInt;
  Escaped: string;
begin
  Result := '"';
  Start := 1;
  for I := 1 to Length(S) do
  begin
    case S[I] of
      #8:  Escaped := '\b';
      #9:  Escaped := '\t';
      #10: Escaped := '\n';
      #12: Escaped := '\f';
      #13: Escaped := '\r';
      '"': Escaped := '\"';
      '\': Escaped := '\\';
      #0..#7, #11, #14..#31: Escaped := '\u' + IntToHex(Ord(S[I]), 4);
    else
      Continue;
    end;
    Result := Result + Copy(S, Start, I - Start) + Escaped;
    Start := I + 1;
  end;
  Result := Result + Copy(S, Start, Length(S) - Start + 1) + '"';
end;

constructor TJSONWriter.Create(ACompact: Boolean; const AIndentChars: string);
begin
  inherited Create;
  FStringBuilder := TStringBuilder.Create;
  FIndentLevel := 0;
  FIndentChars := AIndentChars;
  FCompact := ACompact;
end;

destructor TJSONWriter.Destroy;
begin
  FStringBuilder.Free;
  inherited Destroy;
end;

procedure TJSONWriter.WriteIndent;
var
  I: Integer;
begin
  if not FCompact then
    for I := 1 to FIndentLevel do
      FStringBuilder.Append(FIndentChars);
end;

procedure TJSONWriter.WriteNewLine;
begin
  if not FCompact then
    FStringBuilder.Append(LineEnding);
end;

procedure TJSONWriter.WriteString(const S: string);
begin
  FStringBuilder.Append(S);
end;

procedure TJSONWriter.WriteValue(Value: IJSONValue);
begin
  if Value = nil then
    WriteString('null')
  else if Value.IsObject then
    WriteObject(Value.AsObject)
  else if Value.IsArray then
    WriteArray(Value.AsArray)
  else
    WriteString(Value.ToString(False));
end;

procedure TJSONWriter.WriteObject(Obj: IJSONObject);
var
  Names: TStringArray;
  I: Integer;
  First: Boolean;
begin
  WriteString('{');
  Inc(FIndentLevel);
  
  Names := Obj.Names;
  First := True;
  
  for I := 0 to High(Names) do
  begin
    if not First then
      WriteString(',');
    WriteNewLine;
    WriteIndent;
    
    // Write property name (with proper escaping)
    WriteString(QuoteJSONString(Names[I]) + ':');
    if not FCompact then
      WriteString(' ');
      
    // Write property value
    WriteValue(Obj.Values[Names[I]]);
    First := False;
  end;
  
  Dec(FIndentLevel);
  if not First then
  begin
    WriteNewLine;
    WriteIndent;
  end;
  WriteString('}');
end;

procedure TJSONWriter.WriteArray(Arr: IJSONArray);
var
  I: Integer;
  First: Boolean;
begin
  WriteString('[');
  Inc(FIndentLevel);
  
  First := True;
  for I := 0 to Arr.Count - 1 do
  begin
    if not First then
      WriteString(',');
    WriteNewLine;
    WriteIndent;
    
    WriteValue(Arr.Items[I]);
    First := False;
  end;
  
  Dec(FIndentLevel);
  if not First then
  begin
    WriteNewLine;
    WriteIndent;
  end;
  WriteString(']');
end;

function TJSONWriter.Write(Value: IJSONValue): string;
begin
  FStringBuilder.Clear;
  WriteValue(Value);
  Result := FStringBuilder.ToString;
end;

end.
