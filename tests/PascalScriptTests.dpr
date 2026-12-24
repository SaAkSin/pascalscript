{ Runs scripts that call compiled code in every way, and compiled code that calls scripts.
  The program ends with 1 when a check fails. }
program PascalScriptTests;

{$APPTYPE CONSOLE}

uses
  {$IFDEF UNIX}cwstring,{$ENDIF}
  SysUtils, Classes, Types, Variants, uPSComponent, uPSComponent_Default, uPSCompiler, uPSRuntime,
  uPSUtils;

type
  TBig = packed record
    A, B, C: Int64;
  end;
  TFloats = record
    X, Y: Single;
  end;
  TDoubles = record
    X, Y, Z: Double;
  end;
  TMixed = record
    N: Int64;
    D: Double;
  end;
  TNamed = record
    Id: Integer;
    Pad: Integer;
    Name: string;
  end;
  TBytes3 = packed record
    A, B, C: Byte;
  end;
  TColor3 = (cRed, cGreen, cBlue);
  TColors = set of TColor3;
  TBigSet = set of 0..39;
  TFour = array[0..3] of Integer;
  TIntegers = array of Integer;

  TNumberEvent = procedure(Sender: TObject; Value: Integer; var Total: Integer) of object;
  TTextEvent = procedure(Sender: TObject; const Text: string; var Reply: string) of object;
  TFloatEvent = function(Sender: TObject; A: Single; B: Double; N: Integer): Double of object;
  TSingleEvent = function(A, B: Single): Single of object;
  TStringEvent = function(Sender: TObject; const Text: string): string of object;
  TManyEvent = function(A: Byte; B: SmallInt; C: ShortInt; D: Integer; E: Int64; F: Boolean;
    G: Word; H: Integer; I: Byte; J: SmallInt; K: Int64; L: Boolean): Int64 of object;
  TManyFloats = function(A, B, C, D, E, F, G, H, I: Single; J: Double; K: Integer): Double of object;
  TPointEvent = procedure(Sender: TObject; Shift: TColors; const P: TPoint; const R: TRect;
    var Handled: Boolean) of object;
  TPointResult = function(const P: TPoint): TPoint of object;
  TRectResult = function(const R: TRect): TRect of object;
  TFloatsEvent = function(const F: TFloats; const D: TDoubles; const M: TMixed): TFloats of object;
  TBigEvent = function(const B: TBig): TBig of object;
  TArrayEvent = function(const Items: TIntegers): Integer of object;
  TVariantEvent = function(const V: Variant): Variant of object;
  TSmallEvent = function(N: Integer): SmallInt of object;
  TExtendedEvent = function(A: Extended; B: Integer): Extended of object;
  TCurrencyEvent = function(A: Currency): Currency of object;
  TNamedEvent = function(const N: TNamed): TNamed of object;

  TTester = class(TPersistent)
  private
    FOwn: Integer;
  public
    OnNumber: TNumberEvent;
    OnText: TTextEvent;
    OnFloat: TFloatEvent;
    OnSingle: TSingleEvent;
    OnString: TStringEvent;
    OnMany: TManyEvent;
    OnManyFloats: TManyFloats;
    OnPoint: TPointEvent;
    OnPointResult: TPointResult;
    OnRectResult: TRectResult;
    OnFloats: TFloatsEvent;
    OnBig: TBigEvent;
    OnArray: TArrayEvent;
    OnVariant: TVariantEvent;
    OnSmall: TSmallEvent;
    OnExtended: TExtendedEvent;
    OnCurrency: TCurrencyEvent;
    OnNamed: TNamedEvent;
    constructor Create(AOwn: Integer);
    destructor Destroy; override;
    function Add(N: Integer): Integer;
    function Describe(const Text: string; N: Integer): string; virtual;
    function Fire(N: Integer): Integer;
  end;

  THost = class
    procedure Compile(Sender: TPSScript);
    procedure CompImport(Sender: TObject; X: TPSPascalCompiler);
    procedure ExecImport(Sender: TObject; Se: TPSExec; X: TPSRuntimeClassImporter);
    procedure Execute(Sender: TPSScript);
  end;

var
  Checks, Failures, Living: Integer;
  Tester: TTester;
  Host: THost;
  Output: TStringList;

procedure Check(const Name: string; OK: Boolean; const Got: string = '');
begin
  Inc(Checks);
  if OK then Exit;
  Inc(Failures);
  WriteLn('FAILED: ', Name, '   ', Got);
end;

procedure CheckText(const Name, Got, Expected: string);
begin
  Check(Name, Got = Expected, 'got "' + Got + '", expected "' + Expected + '"');
end;

{ TTester }

constructor TTester.Create(AOwn: Integer);
begin
  inherited Create;
  Inc(Living);
  FOwn := AOwn;
end;

destructor TTester.Destroy;
begin
  Dec(Living);
  inherited Destroy;
end;

function TTester.Add(N: Integer): Integer;
begin
  FOwn := FOwn + N;
  Result := FOwn;
end;

function TTester.Describe(const Text: string; N: Integer): string;
begin
  Result := Text + ':' + IntToStr(N) + ':' + IntToStr(FOwn);
end;

function TTester.Fire(N: Integer): Integer;
begin
  Result := 100;
  if Assigned(OnNumber) then
    OnNumber(Self, N, Result);
end;

{ Called by scripts }

procedure Print(const S: string);
begin
  Output.Add(S);
end;

function F(const Value: Extended): string;
var
  Settings: TFormatSettings;
begin
  Settings := DefaultFormatSettings;
  Settings.DecimalSeparator := '.';
  Result := FormatFloat('0.####', Value, Settings);
end;

function Many(A: Byte; B: SmallInt; C: ShortInt; D: Integer; E: Int64; G: Boolean; H: Word;
  I: Integer; J: Byte; K: SmallInt; L: Int64; M: Boolean; N: ShortInt; O: Integer): string;
begin
  Result := Format('%d %d %d %d %d %d %d %d %d %d %d %d %d %d',
    [A, B, C, D, E, Ord(G), H, I, J, K, L, Ord(M), N, O]);
end;

function ManyFloats(A: Single; B: Double; C, D, E, G, H, I, J: Single; K: Double; L: Integer;
  M: Extended): string;
begin
  Result := F(A) + ' ' + F(B) + ' ' + F(C) + ' ' + F(D) + ' ' + F(E) + ' ' + F(G) + ' ' + F(H) +
    ' ' + F(I) + ' ' + F(J) + ' ' + F(K) + ' ' + IntToStr(L) + ' ' + F(M);
end;

function HalfSingle(A: Single): Single;
begin
  Result := A / 2;
end;

function HalfDouble(A: Double): Double;
begin
  Result := A / 2;
end;

function HalfExtended(A: Extended): Extended;
begin
  Result := A / 2;
end;

function HalfCurrency(A: Currency): Currency;
begin
  Result := A / 2;
end;

function Negative(N: Integer): ShortInt;
begin
  Result := -N;
end;

function MovePoint(const P: TPoint; N: Integer): TPoint;
begin
  Result.X := P.X + N;
  Result.Y := P.Y - N;
end;

function GrowRect(R: TRect; N: Integer): TRect;
begin
  Result := Rect(R.Left - N, R.Top - N, R.Right + N, R.Bottom + N);
end;

function SwapFloats(const V: TFloats): TFloats;
begin
  Result.X := V.Y;
  Result.Y := V.X;
end;

function TurnDoubles(const V: TDoubles): TDoubles;
begin
  Result.X := V.Y;
  Result.Y := V.Z;
  Result.Z := V.X;
end;

function DoubleMixed(const V: TMixed): TMixed;
begin
  Result.N := V.N * 2;
  Result.D := V.D * 2;
end;

function NextBig(const V: TBig): TBig;
begin
  Result.A := V.A + 1;
  Result.B := V.B + 1;
  Result.C := V.C + 1;
end;

function NextNamed(const V: TNamed): TNamed;
begin
  Result.Id := V.Id + 1;
  Result.Pad := 0;
  Result.Name := V.Name + '!';
end;

function Turn3(V: TBytes3): TBytes3;
begin
  Result.A := V.B;
  Result.B := V.C;
  Result.C := V.A;
end;

function Others(C: TColors): TColors;
begin
  Result := [cRed..cBlue] - C;
end;

function PlusLast(const C: TBigSet): TBigSet;
begin
  Result := C + [39];
end;

function SumFour(const V: TFour): Integer;
begin
  Result := V[0] + V[1] + V[2] + V[3];
end;

function MakeFour(N: Integer): TFour;
begin
  Result[0] := N;
  Result[1] := N + 1;
  Result[2] := N + 2;
  Result[3] := N + 3;
end;

function SumOpen(const V: array of Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(V) do
    Inc(Result, V[I]);
end;

function SumDynamic(const V: TIntegers): Integer;
begin
  Result := SumOpen(V) * 10 + Length(V);
end;

function MakeDynamic(N: Integer): TIntegers;
var
  I: Integer;
begin
  SetLength(Result, N);
  for I := 0 to N - 1 do
    Result[I] := I * I;
end;

function FormatText(const S: string; const Args: array of const): string;
begin
  Result := Format(S, Args);
end;

function Wide(const S: WideString; C: WideChar): WideString;
begin
  Result := S + C;
end;

function Twice(const V: Variant): Variant;
begin
  Result := V + V;
end;

procedure Change(var N: Integer; var S: string; var D: Double; var P: TPoint; out B: Boolean);
begin
  N := N + 1;
  S := S + '+';
  D := D * 2;
  P.X := P.Y;
  B := True;
end;

function CAdd(A: Integer; B: Double; C: SmallInt): Double; cdecl;
begin
  Result := A + B + C;
end;

function CBig(V: TBig; N: Integer): Int64; cdecl;
begin
  Result := V.A + V.B + V.C + N;
end;

procedure Fail(const S: string);
begin
  raise EConvertError.Create(S);
end;

type
  TNotify = function(const S: string): string of object;

function CallBack(P: TNotify; const S: string): string;
begin
  Result := '[' + P(S) + ']';
end;

{ The events of TTester }

procedure GetNumber(Self: TTester; var E: TNumberEvent); begin E := Self.OnNumber; end;
procedure SetNumber(Self: TTester; const E: TNumberEvent); begin Self.OnNumber := E; end;

{ Any other event, by its name. All are methods. }
function EventOf(T: TTester; const Name: string): PMethod;
begin
  Result := nil;
  if Name = 'TEXT' then Result := @TMethod(T.OnText)
  else if Name = 'FLOAT' then Result := @TMethod(T.OnFloat)
  else if Name = 'SINGLE' then Result := @TMethod(T.OnSingle)
  else if Name = 'STRING' then Result := @TMethod(T.OnString)
  else if Name = 'MANY' then Result := @TMethod(T.OnMany)
  else if Name = 'MANYFLOATS' then Result := @TMethod(T.OnManyFloats)
  else if Name = 'POINT' then Result := @TMethod(T.OnPoint)
  else if Name = 'POINTRESULT' then Result := @TMethod(T.OnPointResult)
  else if Name = 'RECTRESULT' then Result := @TMethod(T.OnRectResult)
  else if Name = 'FLOATS' then Result := @TMethod(T.OnFloats)
  else if Name = 'BIG' then Result := @TMethod(T.OnBig)
  else if Name = 'ARRAY' then Result := @TMethod(T.OnArray)
  else if Name = 'VARIANT' then Result := @TMethod(T.OnVariant)
  else if Name = 'SMALL' then Result := @TMethod(T.OnSmall)
  else if Name = 'EXTENDED' then Result := @TMethod(T.OnExtended)
  else if Name = 'CURRENCY' then Result := @TMethod(T.OnCurrency)
  else if Name = 'NAMED' then Result := @TMethod(T.OnNamed);
end;

{ THost }

procedure THost.Compile(Sender: TPSScript);
begin
  Sender.Comp.AddTypeS('TPoint', 'record X, Y: Integer; end');
  Sender.Comp.AddTypeS('TBig', 'record A, B, C: Int64; end');
  Sender.Comp.AddTypeS('TFloats', 'record X, Y: Single; end');
  Sender.Comp.AddTypeS('TDoubles', 'record X, Y, Z: Double; end');
  Sender.Comp.AddTypeS('TMixed', 'record N: Int64; D: Double; end');
  Sender.Comp.AddTypeS('TNamed', 'record Id, Pad: Integer; Name: string; end');
  Sender.Comp.AddTypeS('TBytes3', 'record A, B, C: Byte; end');
  Sender.Comp.AddTypeS('TColor3', '(cRed, cGreen, cBlue)');
  Sender.Comp.AddTypeS('TColors', 'set of TColor3');
  Sender.Comp.AddTypeS('TForty', '(e0, e1, e2, e3, e4, e5, e6, e7, e8, e9, e10, e11, e12, e13, ' +
    'e14, e15, e16, e17, e18, e19, e20, e21, e22, e23, e24, e25, e26, e27, e28, e29, e30, e31, ' +
    'e32, e33, e34, e35, e36, e37, e38, e39)');
  Sender.Comp.AddTypeS('TBigSet', 'set of TForty');
  Sender.Comp.AddTypeS('TFour', 'array[0..3] of Integer');
  Sender.Comp.AddTypeS('TIntegers', 'array of Integer');
  Sender.Comp.AddTypeS('TNotify', 'function(const S: string): string');
  Sender.AddFunction(@Print, 'procedure Print(const S: string)');
  Sender.AddFunction(@Many, 'function Many(A: Byte; B: SmallInt; C: ShortInt; D: Integer; ' +
    'E: Int64; G: Boolean; H: Word; I: Integer; J: Byte; K: SmallInt; L: Int64; M: Boolean; ' +
    'N: ShortInt; O: Integer): string');
  Sender.AddFunction(@ManyFloats, 'function ManyFloats(A: Single; B: Double; ' +
    'C, D, E, G, H, I, J: Single; K: Double; L: Integer; M: Extended): string');
  Sender.AddFunction(@HalfSingle, 'function HalfSingle(A: Single): Single');
  Sender.AddFunction(@HalfDouble, 'function HalfDouble(A: Double): Double');
  Sender.AddFunction(@HalfExtended, 'function HalfExtended(A: Extended): Extended');
  Sender.AddFunction(@HalfCurrency, 'function HalfCurrency(A: Currency): Currency');
  Sender.AddFunction(@Negative, 'function Negative(N: Integer): ShortInt');
  Sender.AddFunction(@MovePoint, 'function MovePoint(const P: TPoint; N: Integer): TPoint');
  Sender.AddFunction(@GrowRect, 'function GrowRect(R: TRect; N: Integer): TRect');
  Sender.AddFunction(@SwapFloats, 'function SwapFloats(const V: TFloats): TFloats');
  Sender.AddFunction(@TurnDoubles, 'function TurnDoubles(const V: TDoubles): TDoubles');
  Sender.AddFunction(@DoubleMixed, 'function DoubleMixed(const V: TMixed): TMixed');
  Sender.AddFunction(@NextBig, 'function NextBig(const V: TBig): TBig');
  Sender.AddFunction(@NextNamed, 'function NextNamed(const V: TNamed): TNamed');
  Sender.AddFunction(@Turn3, 'function Turn3(V: TBytes3): TBytes3');
  Sender.AddFunction(@Others, 'function Others(C: TColors): TColors');
  Sender.AddFunction(@PlusLast, 'function PlusLast(const C: TBigSet): TBigSet');
  Sender.AddFunction(@SumFour, 'function SumFour(const V: TFour): Integer');
  Sender.AddFunction(@MakeFour, 'function MakeFour(N: Integer): TFour');
  Sender.AddFunction(@SumOpen, 'function SumOpen(const V: array of Integer): Integer');
  Sender.AddFunction(@SumDynamic, 'function SumDynamic(const V: TIntegers): Integer');
  Sender.AddFunction(@MakeDynamic, 'function MakeDynamic(N: Integer): TIntegers');
  Sender.AddFunction(@FormatText, 'function FormatText(const S: string; const Args: array of const): string');
  Sender.AddFunction(@Wide, 'function Wide(const S: WideString; C: WideChar): WideString');
  Sender.AddFunction(@Twice, 'function Twice(const V: Variant): Variant');
  Sender.AddFunction(@Change, 'procedure Change(var N: Integer; var S: string; var D: Double; ' +
    'var P: TPoint; out B: Boolean)');
  Sender.AddFunctionEx(@CAdd, 'function CAdd(A: Integer; B: Double; C: SmallInt): Double', cdCdecl);
  Sender.AddFunctionEx(@CBig, 'function CBig(V: TBig; N: Integer): Int64', cdCdecl);
  Sender.AddFunction(@Fail, 'procedure Fail(const S: string)');
  Sender.AddFunction(@CallBack, 'function CallBack(P: TNotify; const S: string): string');
  Sender.AddRegisteredVariable('Tester', 'TTester');
end;

procedure THost.CompImport(Sender: TObject; X: TPSPascalCompiler);
begin
  X.AddTypeS('TNumberEvent', 'procedure(Sender: TObject; Value: Integer; var Total: Integer)');
  with X.AddClassN(X.FindClass('TPersistent'), 'TTester') do
  begin
    RegisterMethod('constructor Create(AOwn: Integer)');
    RegisterMethod('function Add(N: Integer): Integer');
    RegisterMethod('function Describe(const Text: string; N: Integer): string');
    RegisterMethod('function Fire(N: Integer): Integer');
    RegisterProperty('OnNumber', 'TNumberEvent', iptRW);
  end;
end;

procedure THost.ExecImport(Sender: TObject; Se: TPSExec; X: TPSRuntimeClassImporter);
begin
  with X.Add(TTester) do
  begin
    RegisterConstructor(@TTester.Create, 'Create');
    RegisterMethod(@TTester.Add, 'Add');
    RegisterVirtualMethod(@TTester.Describe, 'Describe');
    RegisterMethod(@TTester.Fire, 'Fire');
    RegisterEventPropertyHelper(@GetNumber, @SetNumber, 'OnNumber');
  end;
end;

procedure THost.Execute(Sender: TPSScript);
begin
  Sender.SetVarToInstance('Tester', Tester);
end;

function NewScript(const Source: string): TPSScript;
var
  I: Integer;
  Plugin: TPSPluginItem;
begin
  Result := TPSScript.Create(nil);
  Result.OnCompile := Host.Compile;
  Result.OnCompImport := Host.CompImport;
  Result.OnExecImport := Host.ExecImport;
  Result.OnExecute := Host.Execute;
  Plugin := TPSPluginItem(Result.Plugins.Add);
  Plugin.Plugin := TPSImport_Classes.Create(Result);
  Result.Script.Text := Source;
  if not Result.Compile then
    for I := 0 to Result.CompilerMessageCount - 1 do
      WriteLn(string(Result.CompilerMessages[I].MessageToString));
end;

{ Runs a script, and compares what it prints. }
procedure Run(const Name, Source, Expected: string);
var
  Script: TPSScript;
  Got: string;
begin
  Output.Clear;
  Script := NewScript(Source);
  try
    if not Script.Execute then
      Output.Add('error: ' + string(Script.ExecErrorToString));
  finally
    Script.Free;
  end;
  Got := StringReplace(Trim(Output.Text), LineEnding, '|', [rfReplaceAll]);
  CheckText(Name, Got, Expected);
end;

procedure TestCalls;
begin
  Run('text', 'begin Print(''한글 '' + IntToStr(Length(''한글''))); end.', '한글 6');
  Run('many', 'begin Print(Many(200, -300, -5, -70000, 5000000000, True, 60000, -1, 255, -2, ' +
    '-5000000000, True, -7, -8)); end.',
    '200 -300 -5 -70000 5000000000 1 60000 -1 255 -2 -5000000000 1 -7 -8');
  Run('floats', 'begin Print(ManyFloats(1.5, 2.25, 3.5, 4.5, 5.5, 6.5, 7.5, 8.5, 9.5, 10.25, 11, 12.125)); end.',
    '1.5 2.25 3.5 4.5 5.5 6.5 7.5 8.5 9.5 10.25 11 12.125');
  Run('float results', 'begin Print(FloatToStr(HalfSingle(3))); Print(FloatToStr(HalfDouble(5))); ' +
    'Print(FloatToStr(HalfExtended(7))); if HalfCurrency(9.5) = 4.75 then Print(''money''); ' +
    'Print(IntToStr(Negative(9))); end.', '1.5|2.5|3.5|money|-9');
  Run('small records', 'var P: TPoint; R: TRect; B: TBytes3; begin P.X := 1; P.Y := 2; ' +
    'P := MovePoint(P, 10); Print(IntToStr(P.X) + '','' + IntToStr(P.Y)); ' +
    'R.Left := 1; R.Top := 2; R.Right := 3; R.Bottom := 4; R := GrowRect(R, 5); ' +
    'Print(IntToStr(R.Left) + '','' + IntToStr(R.Top) + '','' + IntToStr(R.Right) + '','' + IntToStr(R.Bottom)); ' +
    'B.A := 1; B.B := 2; B.C := 3; B := Turn3(B); Print(IntToStr(B.A * 100 + B.B * 10 + B.C)); end.',
    '11,-8|-4,-3,8,9|231');
  Run('float records', 'var V: TFloats; D: TDoubles; M: TMixed; begin V.X := 1.5; V.Y := 2.5; ' +
    'V := SwapFloats(V); Print(FloatToStr(V.X) + '','' + FloatToStr(V.Y)); ' +
    'D.X := 1.5; D.Y := 2.5; D.Z := 3.5; D := TurnDoubles(D); ' +
    'Print(FloatToStr(D.X) + '','' + FloatToStr(D.Y) + '','' + FloatToStr(D.Z)); ' +
    'M.N := 5; M.D := 1.25; M := DoubleMixed(M); Print(IntToStr(M.N) + '','' + FloatToStr(M.D)); end.',
    '2.5,1.5|2.5,3.5,1.5|10,2.5');
  Run('large records', 'var B: TBig; N: TNamed; begin B.A := 1; B.B := 2; B.C := 3; B := NextBig(B); ' +
    'Print(IntToStr(B.A * 100 + B.B * 10 + B.C)); N.Id := 7; N.Name := ''이름''; N := NextNamed(N); ' +
    'Print(IntToStr(N.Id) + N.Name); end.', '234|8이름!');
  Run('sets', 'var C: TColors; B: TBigSet; begin C := Others([cGreen]); ' +
    'if C = [cRed, cBlue] then Print(''set''); B := PlusLast([e1, e33]); ' +
    'if (e1 in B) and (e33 in B) and (e39 in B) and not (e2 in B) then Print(''large set''); end.',
    'set|large set');
  Run('arrays', 'var V: TFour; D: TIntegers; I: Integer; begin V := MakeFour(5); ' +
    'Print(IntToStr(SumFour(V))); Print(IntToStr(SumOpen([1, 2, 3]))); SetArrayLength(D, 3); ' +
    'for I := 0 to 2 do D[I] := I + 1; Print(IntToStr(SumDynamic(D))); D := MakeDynamic(5); ' +
    'Print(IntToStr(GetArrayLength(D)) + '','' + IntToStr(D[4])); Print(IntToStr(SumOpen(D))); end.',
    '26|6|63|5,16|30');
  Run('array of const', 'begin Print(FormatText(''%s %d %.2f'', [''가'', 5, 1.5])); end.', '가 5 1.50');
  Run('wide text', 'var W: WideString; begin W := Wide(''가나'', ''x''); Print(IntToStr(Length(W))); Print(W); end.',
    '3|가나x');
  Run('variants', 'var V: Variant; begin V := Twice(4); Print(V); V := Twice(''ab''); Print(V); ' +
    'end.', '8|abab');
  Run('var parameters', 'var N: Integer; S: string; D: Double; P: TPoint; B: Boolean; begin ' +
    'N := 1; S := ''a''; D := 1.25; P.X := 1; P.Y := 9; Change(N, S, D, P, B); ' +
    'Print(IntToStr(N) + S + FloatToStr(D) + IntToStr(P.X)); if B then Print(''yes''); end.', '2a+2.59|yes');
  Run('cdecl', 'var B: TBig; begin Print(FloatToStr(CAdd(1, 2.5, -3))); B.A := 1; B.B := 2; B.C := 3; ' +
    'Print(IntToStr(CBig(B, 4))); end.', '0.5|10');
  Run('exceptions', 'begin try Fail(''나쁨''); except Print(ExceptionToString(ExceptionType, ExceptionParam)); end; ' +
    'Print(''after''); Fail(''둘''); end.', 'Exception: 나쁨|after|error: Exception: 둘');
  Run('objects', 'var T: TTester; L: TStringList; begin T := TTester.Create(40); try ' +
    'Print(IntToStr(T.Add(2))); Print(T.Describe(''설명'', 7)); finally T.Free; end; ' +
    'L := TStringList.Create; L.Add(''b''); L.Add(''a''); L.Sort; Print(L[0] + IntToStr(L.Count)); L.Free; ' +
    'Print(IntToStr(Tester.Add(1))); end.', '42|설명:7:42|a2|2');
  CheckText('objects are freed', IntToStr(Living), '1');
end;

procedure TestEvents;
var
  Script: TPSScript;
  Total: Integer;
  Reply: string;
  Handled: Boolean;
  P: TPoint;
  R: TRect;
  Fl: TFloats;
  D: TDoubles;
  M: TMixed;
  B: TBig;
  N: TNamed;
  Items: TIntegers;

  procedure Hook(const Name: string);
  begin
    EventOf(Tester, UpperCase(Name))^ := Script.GetProcMethod('On' + Name);
    Check('script has On' + Name, EventOf(Tester, UpperCase(Name))^.Code <> nil);
  end;

begin
  Run('events', 'procedure Number(Sender: TObject; Value: Integer; var Total: Integer); ' +
    'begin Total := Total + Value; if Sender = Tester then Print(''event''); end; ' +
    'begin Tester.OnNumber := @Number; Print(IntToStr(Tester.Fire(-30))); ' +
    'Tester.OnNumber := nil; Print(IntToStr(Tester.Fire(5))); end.', 'event|70|100');
  Run('events with exceptions', 'procedure Number(Sender: TObject; Value: Integer; var Total: Integer); ' +
    'begin Fail(''안에서''); end; begin Tester.OnNumber := @Number; ' +
    'try Tester.Fire(1); except Print(ExceptionToString(ExceptionType, ExceptionParam)); end; ' +
    'Tester.OnNumber := nil; Print(''after''); end.', 'Exception: 안에서|after');
  Run('methods as parameters', 'function Shout(const S: string): string; begin Result := S + ''!''; end; ' +
    'begin Print(CallBack(@Shout, ''야'')); end.', '[야!]');

  Script := NewScript(
    'procedure OnText(Sender: TObject; const Text: string; var Reply: string); ' +
    'begin Reply := Reply + Text; end; ' +
    'function OnFloat(Sender: TObject; A: Single; B: Double; N: Integer): Double; begin Result := A * B + N; end; ' +
    'function OnSingle(A, B: Single): Single; begin Result := A - B; end; ' +
    'function OnString(Sender: TObject; const Text: string): string; begin Result := Text + Text; end; ' +
    'function OnMany(A: Byte; B: SmallInt; C: ShortInt; D: Integer; E: Int64; F: Boolean; G: Word; ' +
    'H: Integer; I: Byte; J: SmallInt; K: Int64; L: Boolean): Int64; begin ' +
    'Print(IntToStr(A) + '' '' + IntToStr(B) + '' '' + IntToStr(C) + '' '' + IntToStr(D) + '' '' + IntToStr(E) + '' '' + ' +
    'IntToStr(G) + '' '' + IntToStr(H) + '' '' + IntToStr(I) + '' '' + IntToStr(J) + '' '' + IntToStr(K)); ' +
    'if F and L then Result := E + K; end; ' +
    'function OnManyFloats(A, B, C, D, E, F, G, H, I: Single; J: Double; K: Integer): Double; ' +
    'begin Result := A + B * 2 + C * 3 + D * 4 + E * 5 + F * 6 + G * 7 + H * 8 + I * 9 + J * 10 + K; end; ' +
    'procedure OnPoint(Sender: TObject; Shift: TColors; const P: TPoint; const R: TRect; var Handled: Boolean); ' +
    'begin Handled := (cBlue in Shift) and not (cRed in Shift) and (P.X = 3) and (P.Y = -4) and ' +
    '(R.Left = 1) and (R.Top = 2) and (R.Right = 3) and (R.Bottom = 4); end; ' +
    'function OnPointResult(const P: TPoint): TPoint; begin Result.X := P.Y; Result.Y := P.X; end; ' +
    'function OnRectResult(const R: TRect): TRect; begin Result := R; Result.Bottom := R.Left; end; ' +
    'function OnFloats(const F: TFloats; const D: TDoubles; const M: TMixed): TFloats; ' +
    'begin Result.X := F.Y + D.Z; Result.Y := M.N + M.D; end; ' +
    'function OnBig(const B: TBig): TBig; begin Result.A := B.C; Result.B := B.B; Result.C := B.A; end; ' +
    'function OnArray(const Items: TIntegers): Integer; var I: Integer; ' +
    'begin Result := 0; for I := 0 to GetArrayLength(Items) - 1 do Result := Result * 10 + Items[I]; end; ' +
    'function OnVariant(const V: Variant): Variant; begin Result := V + 1; end; ' +
    'function OnSmall(N: Integer): SmallInt; begin Result := -N; end; ' +
    'function OnExtended(A: Extended; B: Integer): Extended; begin Result := A * B; end; ' +
    'function OnCurrency(A: Currency): Currency; begin Result := A + 0.25; end; ' +
    'function OnNamed(const N: TNamed): TNamed; begin Result.Id := N.Id + 1; Result.Name := N.Name + ''님''; end; ' +
    'begin end.');
  try
    Check('script of events runs', Script.Execute, string(Script.ExecErrorToString));
    Hook('Text');
    Reply := '안';
    Tester.OnText(Tester, '녕', Reply);
    CheckText('event with text', Reply, '안녕');
    Hook('Float');
    CheckText('event with floats', F(Tester.OnFloat(Tester, 1.5, 2.5, -1)), '2.75');
    Hook('Single');
    CheckText('event with Single', F(Tester.OnSingle(5.5, 2.25)), '3.25');
    Hook('String');
    CheckText('event that returns text', Tester.OnString(Tester, '하나'), '하나하나');
    Hook('Many');
    Output.Clear;
    CheckText('event with many numbers, result', IntToStr(Tester.OnMany(200, -300, -5, -70000,
      5000000000, True, 60000, -1, 255, -2, -4000000000, True)), '1000000000');
    CheckText('event with many numbers', Trim(Output.Text),
      '200 -300 -5 -70000 5000000000 60000 -1 255 -2 -4000000000');
    Hook('ManyFloats');
    CheckText('event with many floats', F(Tester.OnManyFloats(1, 2, 3, 4, 5, 6, 7, 8, 9, 10.5, 1)), '391');
    Hook('Point');
    Handled := False;
    P.X := 3;
    P.Y := -4;
    R := Rect(1, 2, 3, 4);
    Tester.OnPoint(Tester, [cBlue], P, R, Handled);
    Check('event with records', Handled);
    Hook('PointResult');
    P := Tester.OnPointResult(P);
    Check('event that returns TPoint', (P.X = -4) and (P.Y = 3));
    Hook('RectResult');
    R := Tester.OnRectResult(R);
    Check('event that returns TRect', (R.Left = 1) and (R.Top = 2) and (R.Right = 3) and (R.Bottom = 1));
    Hook('Floats');
    Fl.X := 1;
    Fl.Y := 2.5;
    D.X := 0;
    D.Y := 0;
    D.Z := 4.25;
    M.N := 7;
    M.D := 0.5;
    Fl := Tester.OnFloats(Fl, D, M);
    CheckText('event with records of floats', F(Fl.X) + ' ' + F(Fl.Y), '6.75 7.5');
    Hook('Big');
    B.A := 1;
    B.B := 2;
    B.C := 3;
    B := Tester.OnBig(B);
    Check('event with a large record', (B.A = 3) and (B.B = 2) and (B.C = 1));
    Hook('Array');
    SetLength(Items, 3);
    Items[0] := 4;
    Items[1] := 5;
    Items[2] := 6;
    CheckText('event with an array', IntToStr(Tester.OnArray(Items)), '456');
    CheckText('event with an empty array', IntToStr(Tester.OnArray(nil)), '0');
    Check('the array is still there', (Length(Items) = 3) and (Items[2] = 6));
    Hook('Variant');
    CheckText('event with a variant', VarToStr(Tester.OnVariant(41)), '42');
    Hook('Small');
    CheckText('event that returns SmallInt', IntToStr(Tester.OnSmall(12)), '-12');
    Hook('Extended');
    CheckText('event with Extended', F(Tester.OnExtended(1.25, 3)), '3.75');
    Hook('Currency');
    CheckText('event with Currency', F(Tester.OnCurrency(1.5)), '1.75');
    Hook('Named');
    N.Id := 1;
    N.Name := '홍';
    N := Tester.OnNamed(N);
    CheckText('event with text in a record', IntToStr(N.Id) + N.Name, '2홍님');
    for Total := 1 to 1000 do
      Reply := Tester.OnString(Tester, 'x');
    CheckText('event a thousand times', Reply, 'xx');
  finally
    Script.Free;
  end;
end;

begin
  SetMultiByteConversionCodePage(CP_UTF8);
  Output := TStringList.Create;
  Host := THost.Create;
  Tester := TTester.Create(1);
  Living := 1;
  TestCalls;
  TestEvents;
  Tester.Free;
  Host.Free;
  Output.Free;
  WriteLn(Checks, ' checks, ', Failures, ' failed');
  if Failures > 0 then
    Halt(1);
end.
