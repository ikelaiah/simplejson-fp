unit SimpleJSON.Types;

{$mode objfpc}{$H+}{$J-}

interface

uses
  Classes, SysUtils, SimpleJSON, Generics.Collections, ghashmap, Math;
 
type
  // Base JSON value class 
  TJSONValue = class(TInterfacedObject, IJSONValue)
  protected
    function GetAsString: string; virtual;
    function GetAsNumber: Double; virtual;
    function GetAsInteger: Integer; virtual;
    function GetAsBoolean: Boolean; virtual;
    function GetAsObject: IJSONObject; virtual;
    function GetAsArray: IJSONArray; virtual;
    
    function IsString: Boolean; virtual;
    function IsNumber: Boolean; virtual;
    function IsBoolean: Boolean; virtual;
    function IsObject: Boolean; virtual;
    function IsArray: Boolean; virtual;
    function IsNull: Boolean; virtual;
    
    function ToString(Pretty: Boolean = False): string; reintroduce; virtual;
  end;

  // JSON object implementation 
  TJSONObject = class(TJSONValue, IJSONObject)
  private type
    TKeyHash = class
      class function Hash(const Key: string; BucketCount: SizeUInt): SizeUInt; static;
    end;
    TValueMap = specialize THashMap<string, IJSONValue, TKeyHash>;
  private
    FItems: TValueMap;
    FKeys: specialize TList<string>;  // To maintain insertion order
  public
    constructor Create;
    destructor Destroy; override;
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
    function IsObject: Boolean; override;
    function GetAsObject: IJSONObject; override;
    function ToString(Pretty: Boolean = False): string; override;
    function GetOrderedKeys: TStringArray;
  end;

  // JSON array implementation 
  TJSONArray = class(TJSONValue, IJSONArray)
  private
    FItems: specialize TList<IJSONValue>;
    procedure ClearItems;
  public
    constructor Create;
    destructor Destroy; override;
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
    function IsArray: Boolean; override;
    function GetAsArray: IJSONArray; override;
    function ToString(Pretty: Boolean = False): string; override;
  end;

  // JSON string value 
  TJSONString = class(TJSONValue)
  private
    FValue: string;
  public
    constructor Create(const AValue: string);
    function GetAsString: string; override;
    function IsString: Boolean; override;
    function ToString(Pretty: Boolean = False): string; override;
  end;

  // JSON number value 
  TJSONNumber = class(TJSONValue)
  private
    FValue: Double;
    FSourceText: string;
    class function IsValidJSONNumber(const Value: Double): Boolean; static;
  public
    constructor Create(AValue: Double);
    class function FromToken(const Text: string; Position: SizeInt): IJSONValue; static;
    function GetAsNumber: Double; override;
    function GetAsInteger: Integer; override;
    function IsNumber: Boolean; override;
    function ToString(Pretty: Boolean = False): string; override;
  end;

  // JSON boolean value 
  TJSONBoolean = class(TJSONValue)
  private
    FValue: Boolean;
  public
    constructor Create(AValue: Boolean);
    function GetAsBoolean: Boolean; override;
    function IsBoolean: Boolean; override;
    function ToString(Pretty: Boolean = False): string; override;
  end;

  // JSON null value - singleton 
  TJSONNull = class(TJSONValue)
  private
    class var FInstance: TJSONNull;
  public
    class function Instance: TJSONNull;
    function IsNull: Boolean; override;
    function ToString(Pretty: Boolean = False): string; override;
  end;

implementation

uses
  Generics.Hashes, SimpleJSON.Writer;

// TJSONValue implementation 

// FPC 3.2.2 expects an initialized result even when the only exit is a raise.
function TJSONValue.GetAsString: string;
begin
  Result := '';
  raise EJSONException.Create('Cannot convert this JSON value to string');
end;

function TJSONValue.GetAsNumber: Double;
begin
  Result := 0;
  raise EJSONException.Create('Cannot convert this JSON value to number');
end;

function TJSONValue.GetAsInteger: Integer;
begin
  Result := 0;
  raise EJSONException.Create('Cannot convert this JSON value to integer');
end;

function TJSONValue.GetAsBoolean: Boolean;
begin
  Result := False;
  raise EJSONException.Create('Cannot convert this JSON value to boolean');
end;

function TJSONValue.GetAsObject: IJSONObject;
begin
  Result := nil;
  raise EJSONException.Create('Cannot convert this JSON value to object');
end;

function TJSONValue.GetAsArray: IJSONArray;
begin
  Result := nil;
  raise EJSONException.Create('Cannot convert this JSON value to array');
end;

function TJSONValue.IsString: Boolean;
begin
  Result := False;
end;

function TJSONValue.IsNumber: Boolean;
begin
  Result := False;
end;

function TJSONValue.IsBoolean: Boolean;
begin
  Result := False;
end;

function TJSONValue.IsObject: Boolean;
begin
  Result := False;
end;

function TJSONValue.IsArray: Boolean;
begin
  Result := False;
end;

function TJSONValue.IsNull: Boolean;
begin
  Result := Self is TJSONNull;
end;

function TJSONValue.ToString(Pretty: Boolean): string;
begin
  Result := '';
end;

// TJSONObject implementation 

class function TJSONObject.TKeyHash.Hash(const Key: string; BucketCount: SizeUInt): SizeUInt;
begin
  // JSON keys may contain embedded zero bytes. Hash the entire string.
  Result := HashLittle(Pointer(Key), Length(Key), 0) mod BucketCount;
end;

constructor TJSONObject.Create;
begin
  inherited Create;
  FItems := TValueMap.Create;
  FKeys := specialize TList<string>.Create;
end;

destructor TJSONObject.Destroy;
begin
  FreeAndNil(FItems);
  FreeAndNil(FKeys);
  inherited Destroy;
end;

function TJSONObject.GetValue(const Name: string): IJSONValue;
begin
  Result := FItems[Name];
end;

procedure TJSONObject.SetValue(const Name: string; Value: IJSONValue);
begin
  if Value = nil then
    Value := TJSONNull.Instance;
    
  FItems[Name] := Value;
  if FItems.Size > SizeUInt(FKeys.Count) then
    FKeys.Add(Name);
end;

function TJSONObject.GetCount: Integer;
begin
  Result := FKeys.Count;
end;

function TJSONObject.GetNames: TStringArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, FKeys.Count);
  for I := 0 to FKeys.Count - 1 do
    Result[I] := FKeys[I];
end;

procedure TJSONObject.Add(const Name: string; Value: IJSONValue);
begin
  SetValue(Name, Value);
end;

procedure TJSONObject.Add(const Name: string; const Value: string);
begin
  Add(Name, TJSONString.Create(Value));
end;

procedure TJSONObject.Add(const Name: string; Value: Integer);
begin
  Add(Name, TJSONNumber.Create(Value));
end;

procedure TJSONObject.Add(const Name: string; Value: Double);
begin
  Add(Name, TJSONNumber.Create(Value));
end;

procedure TJSONObject.Add(const Name: string; Value: Boolean);
begin
  Add(Name, TJSONBoolean.Create(Value));
end;

procedure TJSONObject.Remove(const Name: string);
begin
  FItems.Delete(Name);
  if FItems.Size < SizeUInt(FKeys.Count) then
    FKeys.Remove(Name);
end;

function TJSONObject.Contains(const Name: string): Boolean;
begin
  Result := FItems.Contains(Name);
end;

function TJSONObject.IsObject: Boolean;
begin
  Result := True;
end;

function TJSONObject.GetAsObject: IJSONObject;
begin
  Result := Self;
end;

function TJSONObject.ToString(Pretty: Boolean): string;
var
  Writer: TJSONWriter;
begin
  Writer := TJSONWriter.Create(not Pretty);
  try
    Result := Writer.Write(Self);
  finally
    Writer.Free;
  end;
end;

function TJSONObject.GetOrderedKeys: TStringArray;
begin
  Result := GetNames;
end;

// TJSONArray implementation 

procedure TJSONArray.ClearItems;
begin
  if Assigned(FItems) then
    FItems.Clear;  // TList will handle interface cleanup
end;

constructor TJSONArray.Create;
begin
  inherited Create;
  FItems := specialize TList<IJSONValue>.Create;
end;

destructor TJSONArray.Destroy;
begin
  ClearItems;
  FreeAndNil(FItems);
  inherited Destroy;
end;

function TJSONArray.GetItem(Index: Integer): IJSONValue;
begin
  if (Index >= 0) and (Index < FItems.Count) then
    Result := FItems[Index]
  else
    Result := nil;
end;

procedure TJSONArray.SetItem(Index: Integer; Value: IJSONValue);
begin
  if Value = nil then
    Value := TJSONNull.Instance;

  if (Index >= 0) and (Index < FItems.Count) then
    FItems[Index] := Value;
end;

function TJSONArray.GetCount: Integer;
begin
  Result := FItems.Count;
end;

procedure TJSONArray.Add(Value: IJSONValue);
begin
  if Value = nil then
    Value := TJSONNull.Instance;
  FItems.Add(Value);
end;

procedure TJSONArray.Add(const Value: string);
begin
  Add(TJSONString.Create(Value));
end;

procedure TJSONArray.Add(Value: Integer);
begin
  Add(TJSONNumber.Create(Value));
end;

procedure TJSONArray.Add(Value: Double);
begin
  Add(TJSONNumber.Create(Value));
end;

procedure TJSONArray.Add(Value: Boolean);
begin
  Add(TJSONBoolean.Create(Value));
end;

procedure TJSONArray.Delete(Index: Integer);
begin
  if (Index >= 0) and (Index < FItems.Count) then
    FItems.Delete(Index);
end;

procedure TJSONArray.Clear;
begin
  ClearItems;
end;

function TJSONArray.IsArray: Boolean;
begin
  Result := True;
end;

function TJSONArray.GetAsArray: IJSONArray;
begin
  Result := Self;
end;

function TJSONArray.ToString(Pretty: Boolean): string;
var
  Writer: TJSONWriter;
begin
  Writer := TJSONWriter.Create(not Pretty);
  try
    Result := Writer.Write(Self);
  finally
    Writer.Free;
  end;
end;

// TJSONString 

constructor TJSONString.Create(const AValue: string);
begin
  inherited Create;
  FValue := AValue;
end;

function TJSONString.GetAsString: string;
begin
  Result := FValue;
end;

function TJSONString.IsString: Boolean;
begin
  Result := True;
end;

function TJSONString.ToString(Pretty: Boolean): string;
begin
  Result := QuoteJSONString(FValue);
end;

// TJSONNumber

class function TJSONNumber.IsValidJSONNumber(const Value: Double): Boolean;
begin
  Result := not (IsNan(Value) or IsInfinite(Value));
end;

constructor TJSONNumber.Create(AValue: Double);
begin
  inherited Create;
  if not IsValidJSONNumber(AValue) then
    raise EJSONException.Create('Invalid JSON number: must be finite (no NaN or Infinity)');
  FValue := AValue;
end;

class function TJSONNumber.FromToken(const Text: string; Position: SizeInt): IJSONValue;
var
  Number: TJSONNumber;
  Value: Double;
  Valid: Boolean;
begin
  try
    Valid := TryStrToFloat(Text, Value, JSONFormatSettings) and IsValidJSONNumber(Value);
  except
    on E: EMathError do
      Valid := False;
  end;
  if not Valid then
    raise EJSONException.CreateFmt('Number outside Double range at position %d', [Position]);

  Number := TJSONNumber.Create(Value);
  Result := Number;
  // Formatting a document must preserve digits beyond Double precision.
  Number.FSourceText := Text;
end;

function TJSONNumber.GetAsNumber: Double;
begin
  Result := FValue;
end;

function TJSONNumber.GetAsInteger: Integer;
begin
  if (FValue > High(Integer)) or (FValue < Low(Integer)) then
    raise EJSONException.Create('Number exceeds Integer range');
  if Frac(FValue) <> 0 then
    raise EJSONException.Create('Cannot convert non-integer number to integer');
  Result := Round(FValue);
end;

function TJSONNumber.IsNumber: Boolean;
begin
  Result := True;
end;

function TJSONNumber.ToString(Pretty: Boolean): string;
begin
  if FSourceText <> '' then
    Exit(FSourceText);
  Result := FormatJSONNumber(FValue);
end;

// TJSONBoolean 

constructor TJSONBoolean.Create(AValue: Boolean);
begin
  inherited Create;
  FValue := AValue;
end;

function TJSONBoolean.GetAsBoolean: Boolean;
begin
  Result := FValue;
end;

function TJSONBoolean.IsBoolean: Boolean;
begin
  Result := True;
end;

function TJSONBoolean.ToString(Pretty: Boolean): string;
begin
  if FValue then
    Result := 'true'
  else
    Result := 'false';
end;

// TJSONNull 

class function TJSONNull.Instance: TJSONNull;
begin
  Result := FInstance;
end;

function TJSONNull.IsNull: Boolean;
begin
  Result := True;
end;

function TJSONNull.ToString(Pretty: Boolean): string;
begin
  Result := 'null';
end;

initialization
  // Take one reference before any worker can request the shared null value.
  TJSONNull.FInstance := TJSONNull.Create;
  TJSONNull.FInstance._AddRef;

finalization
  TJSONNull.FInstance._Release;

end.
