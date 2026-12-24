{ Added for Arti Studio on 2026-12-24.

  Compiled code calls a procedure of a script, as with an event of a component. See
  uPSUnixCall64.inc. }

{ Called by MyAllMethodsHandler. Frame has the registers and the stack of the caller. }
procedure HandleMethodCall(Frame: PPSCallFrame);
var
  Info: PScriptMethodInfo;
  Se: TPSExec;
  Places: TPSPlaces;
  Decl, Item: tbtString;
  Params: TPSList;
  Res, Param: PIFVariant;
  aType: TPSTypeRec;
  C: TPSValueClass;
  Place: TPSPlace;
  Value: array[0..31] of Byte;
  Source: Pointer;
  Handler: TPSExceptionHandler;
  Kind: TPSResultKind;
  Raised: TObject;
  I: Integer;
  Number: Int64;

  { A script gets the variable itself. }
  function NewReference(aType: TPSTypeRec; Data: Pointer): PIFVariant;
  begin
    Result := CreateHeapVariant(Se.FindType2(btPointer));
    PPSVariantPointer(Result)^.DestType := aType;
    PPSVariantPointer(Result)^.DataDest := Data;
  end;

begin
  Info := PScriptMethodInfo(Frame^.IntRegs[0]);
  Se := Info^.Se;
  InitPlaces(Frame, Places);
  { That was Self. }
  TakePointer(Places);

  Res := nil;
  Kind := rkRegister;
  Params := TPSList.Create;
  try
    { The type of the result, or -1, and the parameters: ! for var, or @, and the type }
    Decl := TPSInternalProcRec(Se.FProcs[Info^.ProcNo]).ExportDecl;
    Item := GRFW(Decl);
    if Item <> '-1' then
    begin
      aType := Se.GetTypeNo(StrToInt(string(Item)));
      Kind := ResultKind(aType, False);
      case Kind of
        rkRegister: Res := CreateHeapVariant(aType);
        rkParameter: Res := NewReference(aType, TakePointer(Places));
        rkIndirect: Res := NewReference(aType, Frame^.IndirectResult);
      end;
    end;

    { The stack of a script has the first parameter at the end. }
    while Decl <> '' do
    begin
      Item := GRFW(Decl);
      aType := Se.GetTypeNo(StrToInt(string(Copy(Item, 2, MaxInt))));
      { An open array looks the same here as a dynamic one, but is passed differently. Only
        types that the program has registered are certain to be dynamic arrays. }
      if (aType.BaseType = btArray) and (aType.ExportName = '') then
        raise EPSException.Create('An event with an open array cannot call a script.', Se,
          Info^.ProcNo, 0);
      if Item[1] in ['!', '%'] then
        Param := NewReference(aType, TakePointer(Places))
      else if aType.BaseType = btProcPtr then
        raise EPSException.Create('An event with a method as parameter cannot call a script.',
          Se, Info^.ProcNo, 0)
      else
      begin
        ClassifyValue(aType, False, False, C);
        if C.Kind = vkAddress then
          Source := TakePointer(Places)
        else
        begin
          Locate(Places, C, Place);
          TakeValue(Place, @Value);
          Source := @Value;
        end;
        Param := CreateHeapVariant(aType);
        CopyArrayContents(@PPSVariantData(Param)^.Data, Source, 1, aType);
      end;
      if Params.Count = 0 then
        Params.Add(Param)
      else
      begin
        Params.Add(nil);
        for I := Params.Count - 1 downto 1 do
          Params[I] := Params[I - 1];
        Params[0] := Param;
      end;
    end;
    if Res <> nil then
      Params.Add(Res);

    Handler := TPSExceptionHandler.Create;
    Handler.FinallyOffset := InvalidVal;
    Handler.ExceptOffset := InvalidVal;
    Handler.Finally2Offset := InvalidVal;
    Handler.EndOfBlock := InvalidVal;
    Handler.CurrProc := nil;
    Handler.BasePtr := Se.FCurrStackBase;
    Handler.StackSize := Se.FStack.Count;
    I := Se.FExceptionStack.Add(Handler);
    Se.RunProc(Params, Info^.ProcNo);
    if (I < Se.FExceptionStack.Count) and (Se.FExceptionStack[I] = Handler) then
    begin
      Se.FExceptionStack.Remove(Handler);
      Handler.Free;
    end;

    if (Res <> nil) and (Kind = rkRegister) then
    begin
      ClassifyValue(Res^.FType, True, False, C);
      Frame^.UsesFPU := FPUUse(Res^.FType, C);
      LocateResult(Frame^, C, Place);
      Source := @PPSVariantData(Res)^.Data;
      case Res^.FType.BaseType of
        btS8: Number := tbtS8(Source^);
        btS16: Number := tbtS16(Source^);
        btS32: Number := tbtS32(Source^);
      else
        Number := 0;
        PutValue(Place, Source);
      end;
      if Res^.FType.BaseType in [btS8, btS16, btS32] then
        Frame^.IntResults[0] := Number;
    end;
  finally
    { The result is the last one. }
    for I := 0 to Params.Count - 1 do
      DestroyHeapVariant(Params[I]);
    Params.Free;
  end;
  if Se.ExEx <> erNoError then
  begin
    if Se.ExObject <> nil then
    begin
      Raised := Se.ExObject;
      Se.ExObject := nil;
      raise Raised;
    end;
    raise EPSException.Create(PSErrorToString(Se.ExceptionCode, Se.ExceptionString), Se,
      Se.ExProc, Se.ExPos);
  end;
end;

{ The code of every method that MkMethod makes. Its first parameter is a PScriptMethodInfo. }
{$IFDEF CPUAARCH64}
procedure MyAllMethodsHandler; assembler; nostackframe;
asm
  stp x29, x30, [sp, #-16]!
  mov x29, sp
  sub sp, sp, #224
  stp x0, x1, [sp]
  stp x2, x3, [sp, #16]
  stp x4, x5, [sp, #32]
  stp x6, x7, [sp, #48]
  stp d0, d1, [sp, #64]
  stp d2, d3, [sp, #80]
  stp d4, d5, [sp, #96]
  stp d6, d7, [sp, #112]
  add x9, x29, #16
  stp x8, x9, [sp, #128]
  stp xzr, xzr, [sp, #152]
  stp xzr, xzr, [sp, #168]
  stp xzr, xzr, [sp, #184]
  mov x0, sp
  bl HandleMethodCall
  ldp x0, x1, [sp, #152]
  ldp d0, d1, [sp, #168]
  ldp d2, d3, [sp, #184]
  mov sp, x29
  ldp x29, x30, [sp], #16
  ret
end;
{$ELSE}
procedure MyAllMethodsHandler; assembler; nostackframe;
asm
  push rbp
  mov rbp, rsp
  sub rsp, 224
  mov [rsp], rdi
  mov [rsp + 8], rsi
  mov [rsp + 16], rdx
  mov [rsp + 24], rcx
  mov [rsp + 32], r8
  mov [rsp + 40], r9
  movq qword ptr [rsp + 64], xmm0
  movq qword ptr [rsp + 72], xmm1
  movq qword ptr [rsp + 80], xmm2
  movq qword ptr [rsp + 88], xmm3
  movq qword ptr [rsp + 96], xmm4
  movq qword ptr [rsp + 104], xmm5
  movq qword ptr [rsp + 112], xmm6
  movq qword ptr [rsp + 120], xmm7
  lea rax, [rbp + 16]
  mov [rsp + 136], rax
  xor eax, eax
  mov [rsp + 152], rax
  mov [rsp + 160], rax
  mov [rsp + 168], rax
  mov [rsp + 176], rax
  mov [rsp + 200], rax
  mov rdi, rsp
  call HandleMethodCall
  mov rax, [rsp + 152]
  mov rdx, [rsp + 160]
  movq xmm0, qword ptr [rsp + 168]
  movq xmm1, qword ptr [rsp + 176]
  cmp qword ptr [rsp + 200], 0
  je @@Done
  cmp qword ptr [rsp + 200], 2
  je @@Currency
  fld tbyte ptr [rsp + 208]
  jmp @@Done
@@Currency:
  fild qword ptr [rsp + 208]
@@Done:
  mov rsp, rbp
  pop rbp
end;
{$ENDIF}
