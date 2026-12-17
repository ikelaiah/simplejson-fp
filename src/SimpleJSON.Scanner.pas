unit SimpleJSON.Scanner;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, SimpleJSON;

type
  { Reads one token at a time. Positions are one-based byte offsets in Source. }
  TJSONScanner = class
  private
    FSource: string;
    FPosition, FTokenStart: SizeInt;
    function PeekChar: Char;
    function ReadChar: Char;
    function ReadHexQuad: Word;
    function ReadUnicodeEscape: string;
    function ReadString: string;
    function ReadNumber: string;
    procedure ReadDigits(const Expected: string);
    function ReadLiteral(const Literal: string): string;
    procedure Fail(const Message: string; Position: SizeInt);
  public
    constructor Create(const ASource: string);
    function GetNextToken: TJSONToken;
    property TokenStart: SizeInt read FTokenStart;
  end;

implementation

constructor TJSONScanner.Create(const ASource: string);
begin
  inherited Create;
  FSource := ASource;
  FPosition := 1;
end;

procedure TJSONScanner.Fail(const Message: string; Position: SizeInt);
begin
  raise EJSONException.CreateFmt('%s at position %d', [Message, Position]);
end;

function TJSONScanner.PeekChar: Char;
begin
  if FPosition > Length(FSource) then
    Exit(#0);
  Result := FSource[FPosition];
end;

function TJSONScanner.ReadChar: Char;
begin
  if FPosition > Length(FSource) then
    Fail('Unexpected end of input', FPosition);
  Result := FSource[FPosition];
  Inc(FPosition);
end;

function TJSONScanner.ReadHexQuad: Word;
var
  I: Integer;
  C: Char;
begin
  Result := 0;
  for I := 1 to 4 do
  begin
    C := ReadChar;
    Result := Result shl 4;
    case C of
      '0'..'9': Inc(Result, Ord(C) - Ord('0'));
      'a'..'f': Inc(Result, Ord(C) - Ord('a') + 10);
      'A'..'F': Inc(Result, Ord(C) - Ord('A') + 10);
    else
      Fail('Expected a hexadecimal digit', FPosition - 1);
    end;
  end;
end;

function TJSONScanner.ReadUnicodeEscape: string;
var
  First, Second: Word;
  Units: UnicodeString;
  Bytes: UTF8String;
begin
  First := ReadHexQuad;
  if (First >= $DC00) and (First <= $DFFF) then
    Fail('Unexpected low surrogate', FPosition - 4);
  Units := WideChar(First);
  if (First >= $D800) and (First <= $DBFF) then
  begin
    if Copy(FSource, FPosition, 2) <> '\u' then
      Fail('Expected \u after high surrogate', FPosition);
    Inc(FPosition, 2);
    Second := ReadHexQuad;
    if (Second < $DC00) or (Second > $DFFF) then
      Fail('Expected a low surrogate', FPosition - 4);
    Units := Units + WideChar(Second);
  end;
  // Keep the same UTF-8 bytes as a literal character, even on ANSI systems.
  Bytes := UTF8Encode(Units);
  SetString(Result, PAnsiChar(Bytes), Length(Bytes));
end;

function TJSONScanner.ReadString: string;
var
  Start: SizeInt;
  C: Char;
begin
  Inc(FPosition); // opening quote
  Result := '';
  while FPosition <= Length(FSource) do
  begin
    Start := FPosition;
    while (FPosition <= Length(FSource)) and
          not (FSource[FPosition] in [#0..#31, '"', '\']) do
      Inc(FPosition);
    Result := Result + Copy(FSource, Start, FPosition - Start);
    if FPosition > Length(FSource) then
      Break;
    case ReadChar of
      '"': Exit;
      '\':
        begin
          C := ReadChar;
          case C of
            '"', '\', '/': Result := Result + C;
            'b': Result := Result + #8;
            't': Result := Result + #9;
            'n': Result := Result + #10;
            'f': Result := Result + #12;
            'r': Result := Result + #13;
            'u': Result := Result + ReadUnicodeEscape;
          else
            Fail('Invalid escape sequence', FPosition - 1);
          end;
        end;
    else
      Fail('Unescaped control character in string', FPosition - 1);
    end;
  end;
  Fail('Unterminated string', FTokenStart);
end;

procedure TJSONScanner.ReadDigits(const Expected: string);
begin
  if not (PeekChar in ['0'..'9']) then
    Fail(Expected, FPosition);
  while PeekChar in ['0'..'9'] do
    Inc(FPosition);
end;

function TJSONScanner.ReadNumber: string;
begin
  if PeekChar = '-' then
    Inc(FPosition);
  if PeekChar = '0' then
  begin
    Inc(FPosition);
    if PeekChar in ['0'..'9'] then
      Fail('Leading zeros are not allowed', FPosition);
  end
  else
    ReadDigits('Expected a digit');

  if PeekChar = '.' then
  begin
    Inc(FPosition);
    ReadDigits('Expected a digit after the decimal point');
  end;
  if PeekChar in ['e', 'E'] then
  begin
    Inc(FPosition);
    if PeekChar in ['+', '-'] then
      Inc(FPosition);
    ReadDigits('Expected a digit in the exponent');
  end;
  Result := Copy(FSource, FTokenStart, FPosition - FTokenStart);
end;

function TJSONScanner.ReadLiteral(const Literal: string): string;
begin
  if Copy(FSource, FPosition, Length(Literal)) <> Literal then
    Fail('Expected ' + Literal, FPosition);
  Inc(FPosition, Length(Literal));
  Result := Literal;
end;

function TJSONScanner.GetNextToken: TJSONToken;
var
  C: Char;
begin
  Result := Default(TJSONToken);
  while PeekChar in [' ', #9, #10, #13] do
    Inc(FPosition);
  FTokenStart := FPosition;
  if FPosition > Length(FSource) then
    Exit;

  C := PeekChar;
  case C of
    '{': Result.TokenType := ttCurlyOpen;
    '}': Result.TokenType := ttCurlyClose;
    '[': Result.TokenType := ttSquareOpen;
    ']': Result.TokenType := ttSquareClose;
    ':': Result.TokenType := ttColon;
    ',': Result.TokenType := ttComma;
    '"': Result.TokenType := ttString;
    't': Result.TokenType := ttTrue;
    'f': Result.TokenType := ttFalse;
    'n': Result.TokenType := ttNull;
    '-', '0'..'9': Result.TokenType := ttNumber;
  else
    Fail('Invalid token', FPosition);
  end;

  case Result.TokenType of
    ttString: Result.Value := ReadString;
    ttNumber: Result.Value := ReadNumber;
    ttTrue: Result.Value := ReadLiteral('true');
    ttFalse: Result.Value := ReadLiteral('false');
    ttNull: Result.Value := ReadLiteral('null');
  else
    Result.Value := ReadChar;
  end;
end;

end.
