{ Added for Arti Studio on 2026-12-24.

  Calls between scripts and compiled code for 64-bit Unix (macOS and Linux) with
  Free Pascal, on processors of ARM (aarch64) and Intel (x86_64). It takes the place of
  x64.inc, arm64.inc and InvokeCall.inc there, and of the empty MyAllMethodsHandler that
  Pascal Script has for all 64-bit targets of Free Pascal, with which events of scripts did
  nothing.

  Both directions put every value in the same places, which Locate decides. The rules are
  those of compiler/aarch64/cpupara.pas and compiler/x86_64/cpupara.pas of Free Pascal 3.2.

  Scripts do not tell whether a record or static array is const or by value. For those that
  the two pass differently (static arrays on ARM, and records of more than 16 bytes on
  Intel) const is assumed, except that functions with cdecl get records by value. }

const
  EmptyPChar: array[0..0] of tbtChar = #0;
  {$IFDEF CPUAARCH64}
  IntRegCount = 8;
  {$ELSE}
  IntRegCount = 6;
  {$ENDIF}
  MMRegCount = 8;

type
  { The assembler code below knows the offsets of these fields. }
  TPSCallFrame = packed record
    IntRegs: array[0..7] of Int64;      {   0: X0-X7, or RDI, RSI, RDX, RCX, R8, R9 }
    MMRegs: array[0..7] of Int64;       {  64: D0-D7, or XMM0-XMM7 }
    IndirectResult: Pointer;            { 128: X8 }
    Stack: Pointer;                     { 136: the other parameters }
    StackSize: Int64;                   { 144: a multiple of 16 }
    IntResults: array[0..1] of Int64;   { 152: X0 and X1, or RAX and RDX }
    MMResults: array[0..3] of Int64;    { 168: D0-D3, or XMM0 and XMM1 }
    UsesFPU: Int64;                     { 200: 1 when the result is in ST0, 2 for Currency }
    FPUResult: array[0..1] of Int64;    { 208: ST0 }
  end;                                  { 224 }
  PPSCallFrame = ^TPSCallFrame;

  { The pieces of a value, and where each of them is }
  TPSPlace = record
    Count: Integer;
    Data: array[0..3] of Pointer;
    Size: array[0..3] of Integer;
    IsRegister: Boolean;
  end;

  TPSValueKind = (vkInt, vkMM, vkMemory, vkAddress);
  { vkAddress: the address of the value is passed instead of the value }
  TPSValueClass = record
    Kind: TPSValueKind;                   { vkInt also stands for a mixture }
    Count: Integer;
    IsMM: array[0..3] of Boolean;
    Size: array[0..3] of Integer;
    Total, Align: Integer;
  end;

  TPSPlaces = record
    Frame: PPSCallFrame;
    IntUsed, MMUsed: Integer;
    StackUsed: Integer;
  end;

{ The simple fields of a record or static array. False when there are too many. }

type
  TPSField = record
    Offset, Size: Integer;
    IsFloat, IsExtended: Boolean;
  end;
  TPSFields = record
    Count: Integer;
    Items: array[0..31] of TPSField;
  end;

function AddFields(aType: TPSTypeRec; Offset: Integer; var Fields: TPSFields): Boolean;
var
  I: Integer;
  Item: TPSTypeRec;
begin
  Result := False;
  case aType.BaseType of
    btRecord:
      for I := 0 to TPSTypeRec_Record(aType).FieldTypes.Count - 1 do
        if not AddFields(TPSTypeRec_Record(aType).FieldTypes[I], Offset +
          Integer(IPointer(TPSTypeRec_Record(aType).RealFieldOffsets[I])), Fields) then Exit;
    btStaticArray:
      begin
        Item := TPSTypeRec_StaticArray(aType).ArrayType;
        for I := 0 to TPSTypeRec_StaticArray(aType).Size - 1 do
          if not AddFields(Item, Offset + I * Integer(Item.RealSize), Fields) then Exit;
      end;
  else
    if Fields.Count > High(Fields.Items) then Exit;
    Fields.Items[Fields.Count].Offset := Offset;
    Fields.Items[Fields.Count].Size := aType.RealSize;
    Fields.Items[Fields.Count].IsFloat := aType.BaseType in [btSingle, btDouble, btExtended];
    Fields.Items[Fields.Count].IsExtended := (aType.BaseType = btExtended) and
      (SizeOf(tbtExtended) > 8);
    Inc(Fields.Count);
  end;
  Result := True;
end;

{ Integer pieces of 8 bytes }
procedure ClassifyAsInt(Size: Integer; var C: TPSValueClass);
begin
  C.Kind := vkInt;
  C.Count := 0;
  C.Total := Size;
  C.Align := 8;
  while Size > 0 do
  begin
    C.IsMM[C.Count] := False;
    C.Size[C.Count] := Size;
    if Size > 8 then
      C.Size[C.Count] := 8;
    Dec(Size, 8);
    Inc(C.Count);
  end;
end;

procedure ClassifyRecord(aType: TPSTypeRec; IsResult, IsCdecl: Boolean; var C: TPSValueClass);
var
  Fields: TPSFields;
  Size, I: Integer;
begin
  Size := aType.RealSize;
  Fields.Count := 0;
  C.Kind := vkAddress;
  C.Total := Size;
  if (Size = 0) or (Size > 32) or not AddFields(aType, 0, Fields) then
    Fields.Count := 0;
  {$IFDEF CPUAARCH64}
  { Up to four floating point numbers of one size have a register each. }
  if (Fields.Count >= 1) and (Fields.Count <= 4) and
    (Fields.Count * Fields.Items[0].Size = Size) then
  begin
    C.Kind := vkMM;
    C.Count := Fields.Count;
    C.Align := Fields.Items[0].Size;
    for I := 0 to Fields.Count - 1 do
    begin
      if not Fields.Items[I].IsFloat or (Fields.Items[I].Size <> Fields.Items[0].Size) then
        C.Kind := vkAddress;
      C.IsMM[I] := True;
      C.Size[I] := Fields.Items[I].Size;
    end;
  end;
  if (C.Kind = vkAddress) and (Size <= 16) then
  begin
    ClassifyAsInt(Size, C);
    C.Align := 1;
    for I := 0 to Fields.Count - 1 do
      if Fields.Items[I].Size > C.Align then
        C.Align := Fields.Items[I].Size;
  end;
  {$ELSE}
  if (Size <= 16) and (Fields.Count > 0) then
  begin
    { Eight bytes go to an SSE register when they are only floating point numbers. }
    ClassifyAsInt(Size, C);
    for I := 0 to C.Count - 1 do
      C.IsMM[I] := True;
    for I := 0 to Fields.Count - 1 do
      if Fields.Items[I].IsExtended or (Fields.Items[I].Offset mod Fields.Items[I].Size <> 0) then
        C.Kind := vkAddress
      else if not Fields.Items[I].IsFloat then
        C.IsMM[Fields.Items[I].Offset div 8] := False;
  end;
  if (C.Kind = vkAddress) and IsCdecl and not IsResult then
  begin
    C.Kind := vkMemory;
    C.Align := 8;
  end;
  {$ENDIF}
end;

{ How a parameter that is not var, or a result, is passed. }
procedure ClassifyValue(aType: TPSTypeRec; IsResult, IsCdecl: Boolean; var C: TPSValueClass);
begin
  case aType.BaseType of
    btSingle, btDouble, btExtended:
      begin
        C.Kind := vkMM;
        C.Count := 1;
        C.IsMM[0] := True;
        C.Size[0] := aType.RealSize;
        C.Total := aType.RealSize;
        C.Align := aType.RealSize;
        if aType.RealSize > 8 then
        begin
          C.Kind := vkMemory;
          C.Align := 8;
          if IsCdecl then
            C.Align := 16;
        end;
      end;
    {$IFDEF CPUX86_64}
    btCurrency:
      begin
        ClassifyAsInt(aType.RealSize, C);
        if IsResult then
          C.Kind := vkMemory;
      end;
    {$ENDIF}
    btRecord:
      ClassifyRecord(aType, IsResult, IsCdecl, C);
    btStaticArray:
      begin
        C.Kind := vkAddress;
        {$IFDEF CPUAARCH64}
        if IsResult then
          ClassifyRecord(aType, IsResult, IsCdecl, C);
        {$ENDIF}
      end;
    btSet:
      if aType.RealSize <= {$IFDEF CPUAARCH64}16{$ELSE}4{$ENDIF} then
      begin
        ClassifyAsInt(aType.RealSize, C);
        C.Align := 1;
      end
      else
        C.Kind := vkAddress;
    btVariant:
      C.Kind := vkAddress;
    btProcPtr:
      ClassifyAsInt(SizeOf(TMethod), C);
    btArray, btString, {$IFNDEF PS_NOWIDESTRING}btWideString, btUnicodeString,{$ENDIF}
    btPChar, btClass, btInterface:
      ClassifyAsInt(SizeOf(Pointer), C);
  else
    ClassifyAsInt(aType.RealSize, C);
    C.Align := aType.RealSize;
  end;
end;

procedure InitPlaces(Frame: PPSCallFrame; var Places: TPSPlaces);
begin
  Places.Frame := Frame;
  Places.IntUsed := 0;
  Places.MMUsed := 0;
  Places.StackUsed := 0;
end;

{ Finds the next place for a value: registers, or the stack when they do not suffice. }
procedure Locate(var Places: TPSPlaces; const C: TPSValueClass; var Place: TPSPlace);
var
  I, IntCount, MMCount, Size: Integer;
begin
  Place.Count := C.Count;
  IntCount := 0;
  MMCount := 0;
  if C.Kind <> vkMemory then
    for I := 0 to C.Count - 1 do
      if C.IsMM[I] then
        Inc(MMCount)
      else
        Inc(IntCount);
  Place.IsRegister := (C.Kind <> vkMemory) and (Places.IntUsed + IntCount <= IntRegCount) and
    (Places.MMUsed + MMCount <= MMRegCount);
  if Place.IsRegister then
  begin
    for I := 0 to C.Count - 1 do
    begin
      Place.Size[I] := C.Size[I];
      if C.IsMM[I] then
      begin
        Place.Data[I] := @Places.Frame^.MMRegs[Places.MMUsed];
        Inc(Places.MMUsed);
      end
      else
      begin
        Place.Data[I] := @Places.Frame^.IntRegs[Places.IntUsed];
        Inc(Places.IntUsed);
      end;
    end;
    Exit;
  end;
  {$IFDEF CPUAARCH64}
  { Later parameters do not get the registers that are left. }
  if IntCount > 0 then
    Places.IntUsed := IntRegCount;
  if MMCount > 0 then
    Places.MMUsed := MMRegCount;
  {$ENDIF}
  I := {$IF defined(CPUAARCH64) and defined(DARWIN)}C.Align{$ELSE}8{$IFEND};
  if C.Align > I then
    I := C.Align;
  Places.StackUsed := (Places.StackUsed + I - 1) div I * I;
  Place.Count := 1;
  Place.Data[0] := Pointer(IPointer(Places.Frame^.Stack) + IPointer(Places.StackUsed));
  Place.Size[0] := C.Total;
  Size := C.Total;
  { macOS on ARM packs them. Elsewhere each one has a multiple of 8 bytes. }
  {$IF not (defined(CPUAARCH64) and defined(DARWIN))}
  Size := (Size + 7) and not 7;
  {$IFEND}
  Inc(Places.StackUsed, Size);
end;

procedure LocateInt(var Places: TPSPlaces; var Place: TPSPlace);
var
  C: TPSValueClass;
begin
  ClassifyAsInt(8, C);
  Locate(Places, C, Place);
end;

procedure PutPointer(var Places: TPSPlaces; Value: Pointer);
var
  Place: TPSPlace;
begin
  LocateInt(Places, Place);
  PPointer(Place.Data[0])^ := Value;
end;

function TakePointer(var Places: TPSPlaces): Pointer;
var
  Place: TPSPlace;
begin
  LocateInt(Places, Place);
  Result := PPointer(Place.Data[0])^;
end;

procedure PutValue(const Place: TPSPlace; Source: Pointer);
var
  I: Integer;
begin
  for I := 0 to Place.Count - 1 do
  begin
    Move(Source^, Place.Data[I]^, Place.Size[I]);
    Source := Pointer(IPointer(Source) + IPointer(Place.Size[I]));
  end;
end;

procedure TakeValue(const Place: TPSPlace; Dest: Pointer);
var
  I: Integer;
begin
  for I := 0 to Place.Count - 1 do
  begin
    Move(Place.Data[I]^, Dest^, Place.Size[I]);
    Dest := Pointer(IPointer(Dest) + IPointer(Place.Size[I]));
  end;
end;

{ How a result in the register of the FPU is stored }
function FPUUse(aType: TPSTypeRec; const C: TPSValueClass): Integer;
begin
  Result := 0;
  if C.Kind = vkMemory then
    if aType.BaseType = btCurrency then
      Result := 2
    else
      Result := 1;
end;

{ The places of a result that is returned in registers }
procedure LocateResult(var Frame: TPSCallFrame; const C: TPSValueClass; var Place: TPSPlace);
var
  I, IntUsed, MMUsed: Integer;
begin
  Place.Count := C.Count;
  IntUsed := 0;
  MMUsed := 0;
  for I := 0 to C.Count - 1 do
  begin
    Place.Size[I] := C.Size[I];
    if C.Kind = vkMemory then
      Place.Data[I] := @Frame.FPUResult
    else if C.IsMM[I] then
    begin
      Place.Data[I] := @Frame.MMResults[MMUsed];
      Inc(MMUsed);
    end
    else
    begin
      Place.Data[I] := @Frame.IntResults[IntUsed];
      Inc(IntUsed);
    end;
  end;
end;

type
  TPSResultKind = (rkRegister, rkParameter, rkIndirect);
  { rkIndirect: in the memory that X8 points to }

function ResultKind(aType: TPSTypeRec; IsCdecl: Boolean): TPSResultKind;
var
  C: TPSValueClass;
begin
  Result := rkParameter;
  if (aType.BaseType in [btString, {$IFNDEF PS_NOWIDESTRING}btWideString, btUnicodeString,{$ENDIF}
    btInterface, btArray, btVariant]) or IsManagedType(aType) then Exit;
  ClassifyValue(aType, True, IsCdecl, C);
  if C.Kind <> vkAddress then
    Result := rkRegister
  {$IFDEF CPUAARCH64}
  else
    Result := rkIndirect;
  {$ENDIF}
end;

function ResultAsRegister(b: TPSTypeRec): Boolean;
begin
  Result := ResultKind(b, False) = rkRegister;
end;

{ Calls Address with the registers and the stack of Frame, and puts the results there. }
{$IFDEF CPUAARCH64}
procedure CallWithFrame(Address: Pointer; Frame: PPSCallFrame); assembler; nostackframe;
asm
  stp x29, x30, [sp, #-32]!
  mov x29, sp
  stp x19, x20, [sp, #16]
  mov x20, x0
  mov x19, x1
  ldr x9, [x19, #144]
  ldr x10, [x19, #136]
  sub sp, sp, x9
  mov x11, sp
.LCopy:
  cbz x9, .LCopied
  ldr x12, [x10], #8
  str x12, [x11], #8
  sub x9, x9, #8
  b .LCopy
.LCopied:
  ldp d0, d1, [x19, #64]
  ldp d2, d3, [x19, #80]
  ldp d4, d5, [x19, #96]
  ldp d6, d7, [x19, #112]
  ldr x8, [x19, #128]
  ldp x0, x1, [x19]
  ldp x2, x3, [x19, #16]
  ldp x4, x5, [x19, #32]
  ldp x6, x7, [x19, #48]
  blr x20
  stp x0, x1, [x19, #152]
  stp d0, d1, [x19, #168]
  stp d2, d3, [x19, #184]
  mov sp, x29
  ldp x19, x20, [sp, #16]
  ldp x29, x30, [sp], #32
  ret
end;
{$ELSE}
{$ASMMODE INTEL}
procedure CallWithFrame(Address: Pointer; Frame: PPSCallFrame); assembler; nostackframe;
asm
  push rbp
  mov rbp, rsp
  push rbx
  push r12
  mov r12, rdi
  mov rbx, rsi
  mov rcx, [rbx + 144]
  sub rsp, rcx
  mov rsi, [rbx + 136]
  mov rdi, rsp
  shr rcx, 3
  cld
  rep movsq
  movq xmm0, qword ptr [rbx + 64]
  movq xmm1, qword ptr [rbx + 72]
  movq xmm2, qword ptr [rbx + 80]
  movq xmm3, qword ptr [rbx + 88]
  movq xmm4, qword ptr [rbx + 96]
  movq xmm5, qword ptr [rbx + 104]
  movq xmm6, qword ptr [rbx + 112]
  movq xmm7, qword ptr [rbx + 120]
  mov rdi, [rbx]
  mov rsi, [rbx + 8]
  mov rdx, [rbx + 16]
  mov rcx, [rbx + 24]
  mov r8, [rbx + 32]
  mov r9, [rbx + 40]
  mov eax, 8
  call r12
  mov [rbx + 152], rax
  mov [rbx + 160], rdx
  movq qword ptr [rbx + 168], xmm0
  movq qword ptr [rbx + 176], xmm1
  cmp qword ptr [rbx + 200], 0
  je @@Done
  cmp qword ptr [rbx + 200], 2
  je @@Currency
  fstp tbyte ptr [rbx + 208]
  jmp @@Done
@@Currency:
  fistp qword ptr [rbx + 208]
@@Done:
  lea rsp, [rbp - 16]
  pop r12
  pop rbx
  pop rbp
end;
{$ENDIF}

function TPSExec.InnerfuseCall(_Self, Address: Pointer; CallingConv: TPSCallingConvention;
  Params: TPSList; res: PPSVariantIFC): Boolean;
var
  Frame: TPSCallFrame;
  Places: TPSPlaces;
  Stack: array of Int64;
  OpenArrays: TPSList;
  IsConstructor, IsCdecl: Boolean;
  Kind: TPSResultKind;
  C: TPSValueClass;
  Place: TPSPlace;
  Size: Int64;
  I: Integer;
  Sets: array of Int64;

  function Dereference(P: PPSVariantIFC): PPSVariantIFC;
  begin
    if (P <> nil) and (P^.aType.BaseType = btPointer) then
    begin
      P^.aType := Pointer(Pointer(IPointer(P^.Dta) + PointerSize)^);
      P^.Dta := Pointer(P^.Dta^);
    end;
    Result := P;
  end;

  function PutParam(P: PPSVariantIFC; Index: Integer): Boolean;
  var
    C: TPSValueClass;
    Place: TPSPlace;
    OpenArray: POpenArray;
    Method: TMethod;
    Value: Int64;
  begin
    Result := False;
    if P = nil then Exit;
    if (P^.aType.BaseType = btArray) and
      (Copy(P^.aType.ExportName, 1, 10) = '!OPENARRAY') then
    begin
      OpenArray := CreateOpenArray(P^.VarParam, Self, P);
      if OpenArray = nil then Exit;
      OpenArrays.Add(OpenArray);
      PutPointer(Places, OpenArray^.Data);
      PutPointer(Places, Pointer(IPointer(OpenArray^.ItemCount - 1)));
      Exit(True);
    end;
    if P^.VarParam then
    begin
      { A set can take fewer bytes in a script than in the program. }
      if (P^.aType.BaseType = btSet) and (P^.aType.RealSize < SizeOf(Int64)) then
      begin
        Sets[Index] := 0;
        Move(P^.Dta^, Sets[Index], P^.aType.RealSize);
        PutPointer(Places, @Sets[Index]);
      end
      else
        PutPointer(Places, P^.Dta);
      Exit(True);
    end;
    ClassifyValue(P^.aType, False, IsCdecl, C);
    if C.Kind = vkAddress then
    begin
      PutPointer(Places, P^.Dta);
      Exit(True);
    end;
    Locate(Places, C, Place);
    case P^.aType.BaseType of
      btProcPtr:
        begin
          Method := MkMethod(Self, tbtU32(P^.Dta^));
          PutValue(Place, @Method);
        end;
      btPChar:
        if Pointer(P^.Dta^) = nil then
          PPointer(Place.Data[0])^ := @EmptyPChar
        else
          PutValue(Place, P^.Dta);
      btS8, btS16, btS32:
        begin
          { macOS wants the caller to extend them. }
          case P^.aType.BaseType of
            btS8: Value := tbtS8(P^.Dta^);
            btS16: Value := tbtS16(P^.Dta^);
          else
            Value := tbtS32(P^.Dta^);
          end;
          if Place.IsRegister then
            PInt64(Place.Data[0])^ := Value
          else
            PutValue(Place, @Value);
        end;
    else
      PutValue(Place, P^.Dta);
    end;
    Result := True;
  end;

begin
  Result := False;
  { Constructors have 64 or 128 added. }
  IsConstructor := Integer(CallingConv) and 64 <> 0;
  CallingConv := TPSCallingConvention(Integer(CallingConv) and not (64 or 128));
  IsCdecl := CallingConv = cdCdecl;
  if Address = nil then Exit;

  FillChar(Frame, SizeOf(Frame), 0);
  Size := 64;
  for I := 0 to Params.Count - 1 do
  begin
    Dereference(Params[I]);
    if Params[I] <> nil then
      Inc(Size, 32 + Int64(PPSVariantIFC(Params[I])^.aType.RealSize));
  end;
  SetLength(Stack, Size div 8 + 1);
  SetLength(Sets, Params.Count);
  Frame.Stack := @Stack[0];
  InitPlaces(@Frame, Places);
  OpenArrays := TPSList.Create;
  try
    if IsConstructor then
    begin
      { The class comes before the flag that makes it create an object. }
      if not PutParam(Params[0], 0) then Exit;
      DisposePPSVariantIFC(Params[0]);
      Params.Delete(0);
    end;
    if _Self <> nil then
      PutPointer(Places, _Self);

    Kind := rkRegister;
    res := Dereference(res);
    if res <> nil then
    begin
      Kind := ResultKind(res^.aType, IsCdecl);
      if Kind = rkParameter then
        PutPointer(Places, res^.Dta)
      else if Kind = rkIndirect then
        Frame.IndirectResult := res^.Dta
      else
      begin
        ClassifyValue(res^.aType, True, IsCdecl, C);
        Frame.UsesFPU := FPUUse(res^.aType, C);
      end;
    end;
    for I := 0 to Params.Count - 1 do
      if not PutParam(Params[I], I) then Exit;

    Frame.StackSize := (Places.StackUsed + 15) and not 15;
    CallWithFrame(Address, @Frame);

    for I := 0 to Params.Count - 1 do
      with PPSVariantIFC(Params[I])^ do
        if VarParam and (aType.BaseType = btSet) and (aType.RealSize < SizeOf(Int64)) then
          Move(Sets[I], Dta^, aType.RealSize);
    if (res <> nil) and (Kind = rkRegister) then
    begin
      LocateResult(Frame, C, Place);
      TakeValue(Place, res^.Dta);
    end;
    Result := True;
  finally
    for I := OpenArrays.Count - 1 downto 0 do
      DestroyOpenArray(Self, OpenArrays[I]);
    OpenArrays.Free;
  end;
end;

{ Reads a property with a procedure whose first parameter is var. An enumeration or a set can take
  four bytes in the program and one in the script, so a small value goes through a larger place. }
function CallReadHelper(Caller: TPSExec; Instance, Address: Pointer; Params: TPSList): Boolean;
var
  Item: PPSVariantIFC;
  Target: Pointer;
  Value: Int64;
begin
  Item := Params[0];
  Target := nil;
  if Item^.aType.BaseType in [btU8, btS8, btU16, btS16, btSet] then
    if Item^.aType.RealSize < SizeOf(Value) then
    begin
      Value := 0;
      Target := Item^.Dta;
      Item^.Dta := @Value;
    end;
  Result := Caller.InnerfuseCall(Instance, Address, cdRegister, Params, nil);
  if Target <> nil then
    Move(Value, Target^, Item^.aType.RealSize);
end;
