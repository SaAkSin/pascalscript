program ComponentTests;

{ TPSScript and its plugins: scripts that use forms, controls, menus, pictures, data sets and
  functions of shared libraries.

  The first part goes through everything that the uPSC units tell the compiler, and asks the runtime
  for each of it. What the runtime does not know would only show up when a script that uses it is
  loaded. }

uses
  SysUtils, Classes, TypInfo, Vcl.Graphics, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Buttons,
  Vcl.Menus, Vcl.Forms, uPSUtils, uPSCompiler, uPSRuntime, uPSComponent, uPSComponent_Default,
  uPSComponent_Controls, uPSComponent_StdCtrls, uPSComponent_Forms, uPSComponent_DB, DB, BufDataset;

type
  TExecAccess = class(TPSExec);

  THost = class
  public
    procedure Compile(Sender: TPSScript);
    procedure Execute(Sender: TPSScript);
    procedure CompileImport(Sender: TObject; Comp: TPSPascalCompiler);
  end;

var
  Checks, Failures: Integer;
  Log: string;
  Host: THost;
  Script: TPSScript;
  Members: TStringList;
  Data: TBufDataset;

procedure Check(const Name, Got, Expected: string);
begin
  Inc(Checks);
  if Got = Expected then
    Exit;
  Inc(Failures);
  WriteLn('FAILED: ', Name);
  WriteLn('  got      ', Got);
  WriteLn('  expected ', Expected);
end;

procedure ScriptLog(const S: string);
begin
  if Log <> '' then
    Log := Log + '|';
  Log := Log + S;
end;

procedure ScriptClick(Control: TControl);
begin
  Control.Click;
end;

procedure ScriptCheckOrd(const Name: string; Got, Expected: Integer);
begin
  Check('value of ' + Name, IntToStr(Got), IntToStr(Expected));
end;

procedure ScriptMouseDown(Panel: TPanel; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  Panel.OnMouseDown(Panel, Button, Shift, X, Y);
end;

function ScriptKeyPress(Edit: TEdit; Key: Char): string;
begin
  Edit.OnKeyPress(Edit, Key);
  Result := Key;
end;

function ScriptCloseQuery(Form: TForm): Boolean;
begin
  Result := Form.CloseQuery;
end;

procedure THost.Compile(Sender: TPSScript);
begin
  Sender.AddFunction(@ScriptLog, 'procedure Log(const S: string)');
  Sender.AddFunction(@ScriptClick, 'procedure DoClick(Control: TControl)');
  Sender.AddFunction(@ScriptCheckOrd, 'procedure CheckOrd(const Name: string; Got, Expected: Integer)');
  Sender.AddFunction(@ScriptMouseDown,
    'procedure DoMouseDown(Panel: TPanel; Button: TMouseButton; Shift: TShiftState; X, Y: Integer)');
  Sender.AddFunction(@ScriptKeyPress, 'function DoKeyPress(Edit: TEdit; Key: Char): string');
  Sender.AddFunction(@ScriptCloseQuery, 'function DoCloseQuery(Form: TForm): Boolean');
  if Data <> nil then
    Sender.AddRegisteredPTRVariable('Data', 'TDataSet');
end;

procedure THost.Execute(Sender: TPSScript);
begin
  if Data <> nil then
    Sender.SetPointerToData('Data', @Data, Sender.FindNamedType('TDataSet'));
end;

{ Writes down every member of every class that scripts know }
procedure THost.CompileImport(Sender: TObject; Comp: TPSPascalCompiler);
var
  I, J: Integer;
  ClassOf_: TPSCompileTimeClass;
  Item: TPSDelphiClassItem;
  Access: TPSPropType;
begin
  Members.Clear;
  for I := 0 to Comp.GetTypeCount - 1 do
    if Comp.GetType(I) is TPSClassType then
    begin
      ClassOf_ := TPSClassType(Comp.GetType(I)).Cl;
      for J := 0 to ClassOf_.Count - 1 do
      begin
        Item := ClassOf_.Items[J];
        if Item is TPSDelphiClassItemProperty then
        begin
          Access := TPSDelphiClassItemProperty(Item).AccessType;
          if Access <> iptW then
            Members.Add(Comp.GetType(I).Name + '|' + Item.Name + '|');
          if Access <> iptR then
            Members.Add(Comp.GetType(I).Name + '|' + Item.Name + '@|');
        end
        else
          Members.Add(Comp.GetType(I).Name + '|' + Item.Name + '|');
      end;
    end;
end;

function Compiled(const Source: string): Boolean;
var
  I: Integer;
begin
  Log := '';
  Script.Script.Text := Source;
  Result := Script.Compile;
  for I := 0 to Script.CompilerMessageCount - 1 do
    if not Result then
      ScriptLog(Script.CompilerErrorToStr(I));
end;

procedure RunScript(const Name, Source, Expected: string);
begin
  if Compiled(Source) and not Script.Execute then
    ScriptLog(Script.ExecErrorToString);
  Check(Name, Log, Expected);
end;

procedure AddNames(Names: TStrings; Info: PTypeInfo);
var
  Data: PTypeData;
  I: Integer;
  Line: string;
begin
  if Info^.Kind = tkSet then
    Info := GetTypeData(Info)^.CompType;
  if Info^.Kind <> tkEnumeration then
    Exit;
  Data := GetTypeData(Info);
  for I := Data^.MinValue to Data^.MaxValue do
  begin
    { In scripts this is only the one of TScrollStyle. }
    if (Info = TypeInfo(TShiftStateEnum)) and (I = Ord(High(TShiftStateEnum))) then
      Continue;
    Line := Format('  CheckOrd(''%0:s'', Ord(%0:s), %1:d);', [GetEnumName(Info, I), I]);
    if Names.IndexOf(Line) < 0 then
      Names.Add(Line);
  end;
end;

procedure TestMembers;
var
  I, Missing: Integer;
  Proc: TPSExternalProcRec;
  Found: Boolean;
  Names: TStringList;
  Prop: PPropInfo;
begin
  Members := TStringList.Create;
  Names := TStringList.Create;
  try
    Script.OnCompImport := Host.CompileImport;
    Check('compile an empty script', BoolToStr(Compiled('begin end.'), True) + Log, 'True');
    Check('run an empty script', BoolToStr(Script.Execute, True), 'True');
    Missing := 0;
    for I := 0 to Members.Count - 1 do
    begin
      Proc := TPSExternalProcRec.Create(nil);
      try
        Proc.Decl := 'class:' + Members[I] + #0#0#0#0;
        Found := TExecAccess(Script.Exec).ImportProc('', Proc);
        { A published property that upstream imports by its type information }
        if Found and (Proc.Ext1 <> nil) and (Pos('|', Members[I]) > 0) then
        begin
          Prop := nil;
          if (GetClass(Copy(Members[I], 1, Pos('|', Members[I]) - 1)) <> nil) then
            Prop := GetPropInfo(GetClass(Copy(Members[I], 1, Pos('|', Members[I]) - 1)),
              StringReplace(StringReplace(Copy(Members[I], Pos('|', Members[I]) + 1, 200), '|', '', []), '@', '', []));
          if (Prop <> nil) and (Proc.Ext1 = Pointer(Prop)) then
          begin
            if (Pos('@', Members[I]) > 0) and (Prop^.SetProc = nil) then
              Found := False;
            AddNames(Names, Prop^.PropType);
          end;
        end;
        if not Found then
        begin
          Inc(Missing);
          WriteLn('FAILED: the runtime does not have ', Members[I]);
        end;
      finally
        Proc.Free;
      end;
    end;
    Check('members that the runtime does not have', IntToStr(Missing), '0');
    WriteLn(Members.Count, ' members of classes');
    Script.OnCompImport := nil;

    { The names of enumerations must stand for the same numbers in scripts and in the VCL. }
    AddNames(Names, TypeInfo(TAlign));
    AddNames(Names, TypeInfo(TAnchors));
    AddNames(Names, TypeInfo(TFontStyles));
    AddNames(Names, TypeInfo(TPenStyle));
    AddNames(Names, TypeInfo(TBrushStyle));
    AddNames(Names, TypeInfo(TShiftState));
    AddNames(Names, TypeInfo(TMouseButton));
    AddNames(Names, TypeInfo(TScrollBarKind));
    AddNames(Names, TypeInfo(TCloseAction));
    AddNames(Names, TypeInfo(TAlignment));
    AddNames(Names, TypeInfo(TDuplicates));
    AddNames(Names, TypeInfo(TOperation));
    AddNames(Names, TypeInfo(TFieldType));
    AddNames(Names, TypeInfo(TDataSetState));
    AddNames(Names, TypeInfo(TLocateOptions));
    AddNames(Names, TypeInfo(TUpdateStatus));
    AddNames(Names, TypeInfo(TDataAction));
    AddNames(Names, TypeInfo(TBlobStreamMode));
    Check('enough names', BoolToStr(Names.Count > 100, True), 'True');
    WriteLn(Names.Count, ' names of enumerations');
    Names.Insert(0, 'begin');
    Names.Add('end.');
    RunScript('names of enumerations', Names.Text, '');
  finally
    Names.Free;
    FreeAndNil(Members);
  end;
end;

procedure TestScripts;
const
  {$IFDEF DARWIN}
  CLibrary = '/usr/lib/libSystem.B.dylib';
  MathLibrary = CLibrary;
  {$ELSE}
  CLibrary = 'libc.so.6';
  MathLibrary = 'libm.so.6';
  {$ENDIF}
begin
  RunScript('a form with a button',
    'var F: TForm; B: TButton; N: Integer;'#10 +
    'procedure Clicked(Sender: TObject);'#10 +
    'begin'#10 +
    '  N := N + 1;'#10 +
    '  TButton(Sender).Caption := ''눌림 '' + IntToStr(N);'#10 +
    'end;'#10 +
    'begin'#10 +
    '  F := TForm.CreateNew(nil, 0);'#10 +
    '  try'#10 +
    '    F.Caption := ''스크립트 창'';'#10 +
    '    F.SetBounds(10, 20, 300, 200);'#10 +
    '    B := TButton.Create(F);'#10 +
    '    B.Parent := F;'#10 +
    '    B.Align := alBottom;'#10 +
    '    B.Anchors := [akLeft, akBottom];'#10 +
    '    B.Font.Style := [fsBold, fsItalic];'#10 +
    '    B.OnClick := @Clicked;'#10 +
    '    DoClick(B); DoClick(B);'#10 +
    '    Log(F.Caption); Log(B.Caption); Log(IntToStr(Ord(B.Align)));'#10 +
    '    Log(IntToStr(F.Left) + '','' + IntToStr(F.Width));'#10 +
    '    if B.Font.Style = [fsBold, fsItalic] then Log(''style'');'#10 +
    '    if F.Controls[0] = B then Log(IntToStr(F.ControlCount));'#10 +
    '    F.Show;'#10 +
    '    if F.Visible then Log(''shown'');'#10 +
    '    F.Hide;'#10 +
    '  finally'#10 +
    '    F.Free;'#10 +
    '  end;'#10 +
    'end.',
    '스크립트 창|눌림 2|2|10,300|style|1|shown');

  RunScript('events with parameters',
    'var F: TForm; P: TPanel; E: TEdit;'#10 +
    'procedure Down(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);'#10 +
    'begin'#10 +
    '  if (Button = mbRight) and (Shift = [ssShift, ssDouble, ssPen]) then Log(IntToStr(X) + '','' + IntToStr(Y));'#10 +
    'end;'#10 +
    'procedure Press(Sender: TObject; var Key: Char); begin if Key = ''a'' then Key := ''z''; end;'#10 +
    'procedure Query(Sender: TObject; var CanClose: Boolean); begin CanClose := False; end;'#10 +
    'procedure Changed(Sender: TObject); begin Log(''changed'') end;'#10 +
    'begin'#10 +
    '  F := TForm.CreateNew(nil, 0);'#10 +
    '  P := TPanel.Create(F); P.Parent := F; P.OnMouseDown := @Down;'#10 +
    '  DoMouseDown(P, mbRight, [ssShift, ssDouble, ssPen], -5, 70000);'#10 +
    '  E := TEdit.Create(F); E.Parent := F; E.OnKeyPress := @Press;'#10 +
    '  Log(DoKeyPress(E, ''a'') + DoKeyPress(E, ''b''));'#10 +
    '  if DoCloseQuery(F) then Log(''closes'');'#10 +
    '  F.OnCloseQuery := @Query;'#10 +
    '  if not DoCloseQuery(F) then Log(''stays'');'#10 +
    '  E.OnChange := @Changed; E.Text := ''한글''; Log(E.Text);'#10 +
    '  E.SelStart := 1; E.SelLength := 1; Log(E.SelText);'#10 +
    '  F.Free;'#10 +
    'end.',
    '-5,70000|zb|closes|stays|changed|한글|글');

  RunScript('lists, memos and boxes',
    'var F: TForm; L: TListBox; M: TMemo; C: TComboBox; K: TCheckBox; R: TRadioGroup; T: TTimer; S: TScrollBar;'#10 +
    'begin'#10 +
    '  F := TForm.CreateNew(nil, 0);'#10 +
    '  L := TListBox.Create(F); L.Parent := F; L.Items.Add(''하나''); L.Items.Add(''둘'');'#10 +
    '  L.ItemIndex := 1; if L.Selected[1] then Log(L.Items[L.ItemIndex]);'#10 +
    '  M := TMemo.Create(F); M.Parent := F; M.Lines.Text := ''a''#10''b''; Log(IntToStr(M.Lines.Count));'#10 +
    '  M.ScrollBars := ssVertical;'#10 +
    '  C := TComboBox.Create(F); C.Parent := F; C.Style := csDropDownList; C.Items.CommaText := ''x,y'';'#10 +
    '  C.ItemIndex := 1; Log(C.Text);'#10 +
    '  K := TCheckBox.Create(F); K.Parent := F; K.State := cbGrayed; if K.State = cbGrayed then Log(''grayed'');'#10 +
    '  R := TRadioGroup.Create(F); R.Parent := F; R.Items.Add(''r''); R.ItemIndex := 0; Log(IntToStr(R.ItemIndex));'#10 +
    '  T := TTimer.Create(F); T.Enabled := False; T.Interval := 5; Log(IntToStr(T.Interval));'#10 +
    '  S := TScrollBar.Create(F); S.Parent := F; S.SetParams(3, 1, 9); Log(IntToStr(S.Position + S.Max));'#10 +
    '  F.VertScrollBar.Range := 5000; Log(IntToStr(F.VertScrollBar.Range));'#10 +
    '  F.Free;'#10 +
    'end.',
    '둘|2|y|grayed|0|5|12|5000');

  RunScript('menus',
    'var F: TForm; M: TMainMenu; I, J: TMenuItem; P: TPopupMenu; K: Word; S: TShiftState;'#10 +
    'procedure Clicked(Sender: TObject); begin Log(TMenuItem(Sender).Caption); end;'#10 +
    'begin'#10 +
    '  F := TForm.CreateNew(nil, 0);'#10 +
    '  M := TMainMenu.Create(F); F.Menu := M;'#10 +
    '  I := TMenuItem.Create(F); I.Caption := ''파일''; M.Items.Add(I);'#10 +
    '  J := NewItem(''열기'', ShortCut(Ord(''O''), [ssCtrl]), @Clicked, F); I.Add(J); I.Add(NewLine(F));'#10 +
    '  J.Click; Log(IntToStr(I.Count)); if I.Items[1].IsLine then Log(''line'');'#10 +
    '  ShortCutToKey(J.ShortCut, K, S); if S = [ssCtrl] then Log(IntToStr(K));'#10 +
    '  if TextToShortCut(ShortCutToText(J.ShortCut)) = J.ShortCut then Log(''same'');'#10 +
    '  P := TPopupMenu.Create(F); F.PopupMenu := P; if F.PopupMenu = P then Log(''popup'');'#10 +
    '  F.Free;'#10 +
    'end.',
    '열기|2|line|79|same|popup');

  RunScript('pictures',
    'var B: TBitmap; S: TMemoryStream; C: TBitmap; R: TRect; F: TFont;'#10 +
    'procedure Changed(Sender: TObject); begin Log(''font''); end;'#10 +
    'begin'#10 +
    '  B := TBitmap.Create; B.Width := 20; B.Height := 10;'#10 +
    '  B.Canvas.Brush.Color := clRed;'#10 +
    '  R.Left := 0; R.Top := 0; R.Right := 20; R.Bottom := 10;'#10 +
    '  B.Canvas.FillRect(R);'#10 +
    '  B.Canvas.Pixels[3, 4] := clBlue;'#10 +
    '  B.Canvas.Pen.Style := psClear; B.Canvas.Rectangle(1, 1, 3, 3); B.Canvas.Ellipse(5, 5, 9, 9);'#10 +
    '  B.Canvas.MoveTo(1, 1); B.Canvas.LineTo(2, 2); B.Canvas.TextOut(0, 0, '''');'#10 +
    '  if B.Canvas.TextWidth(''가나'') > 0 then Log(''text'');'#10 +
    '  S := TMemoryStream.Create; B.SaveToStream(S); S.Position := 0;'#10 +
    '  C := TBitmap.Create; C.LoadFromStream(S); C.Canvas.Draw(0, 0, B);'#10 +
    '  Log(IntToStr(C.Width) + ''x'' + IntToStr(C.Height));'#10 +
    '  S.Free; C.Free; B.Free;'#10 +
    '  F := TFont.Create; F.OnChange := @Changed; F.Size := 20; F.OnChange := nil; F.Free;'#10 +
    'end.',
    'text|20x10|font');

  RunScript('streams and lists',
    'var S: TStringStream; L: TStringList; M: TMemoryStream; F: TFileStream; P: string;'#10 +
    'begin'#10 +
    '  S := TStringStream.Create(''가나다''); Log(IntToStr(S.Size));'#10 +
    '  L := TStringList.Create; L.LoadFromStream(S); Log(L[0]); L.Clear; S.Free; L.Add(''b''); L.Add(''a''); L.Sorted := True; Log(L.CommaText);'#10 +
    '  Log(IntToStr(Length(L.Text)));'#10 +
    '  M := TMemoryStream.Create; L.SaveToStream(M); Log(IntToStr(M.Size)); M.Free;'#10 +
    '  P := ''' + GetTempDir + 'pascalscript-test-' + IntToStr(GetProcessID) + ''';'#10 +
    '  L.SaveToFile(P); L.Clear; F := TFileStream.Create(P, fmOpenRead); L.LoadFromStream(F); F.Free;'#10 +
    '  Log(L.CommaText); L.Free;'#10 +
    'end.',
    '9|가나다|a,b|4|4|a,b');
  DeleteFile(GetTempDir + 'pascalscript-test-' + IntToStr(GetProcessID));

  { Rows of a data set of the program }
  Data := TBufDataset.Create(nil);
  try
    Data.FieldDefs.Add('id', ftInteger);
    Data.FieldDefs.Add('name', ftString, 60);
    Data.FieldDefs.Add('price', ftFloat);
    Data.CreateDataset;
    RunScript('data sets',
      'var Sum: Double; begin'#10 +
      '  Data.Append; Data.FieldByName(''id'').AsInteger := 1;'#10 +
      '  Data.FieldByName(''name'').AsString := ''사과''; Data.FieldByName(''price'').AsFloat := 1.5; Data.Post;'#10 +
      '  Data.AppendRecord([2, ''배'', 2.25]);'#10 +
      '  Data.First;'#10 +
      '  while not Data.Eof do begin'#10 +
      '    Log(Data.Fields.Fields[1].AsString); Sum := Sum + Data.FieldByName(''price'').AsFloat; Data.Next;'#10 +
      '  end;'#10 +
      '  Log(FloatToStr(Sum));'#10 +
      '  if Data.State = dsBrowse then Log(''browse'');'#10 +
      '  if Data.FieldByName(''name'').DataType = ftString then Log(''string'');'#10 +
      '  if Data.Locate(''name'', ''사과'', [loCaseInsensitive]) then Log(Data.FieldByName(''id'').AsString);'#10 +
      'end.',
      '사과|배|3.75|browse|string|1');
  finally
    FreeAndNil(Data);
  end;

  RunScript('functions of a shared library',
    'function labs(I: Int64): Int64; external ''labs@' + CLibrary + ' cdecl'';'#10 +
    'function pow(A, B: Double): Double; external ''pow@' + MathLibrary + ' cdecl'';'#10 +
    'function strlen(S: PChar): Int64; external ''strlen@' + CLibrary + ' cdecl'';'#10 +
    'begin Log(IntToStr(labs(-5000000000))); Log(FloatToStr(pow(2, 0.5) * pow(2, 0.5)));'#10 +
    '  Log(IntToStr(strlen(''가나'')));'#10 +
    'end.',
    '5000000000|2|6');

  Check('a member that the VCL lacks is an error of the compiler',
    BoolToStr(Compiled('var F: TForm; begin F.Handle; end.'), True), 'False');
end;

var
  Owner: TComponent;

begin
  RegisterClasses([TForm, TScrollBox, TLabel, TEdit, TMemo, TButton, TCheckBox, TRadioButton, TListBox,
    TComboBox, TGroupBox, TScrollBar, TPanel, TShape, TBevel, TImage, TPaintBox, TTimer, TRadioGroup,
    TSpeedButton, TBitBtn, TPopupMenu, TMainMenu, TFont, TPen, TBrush]);
  Owner := TComponent.Create(nil);
  Script := TPSScript.Create(Owner);
  TPSPluginItem(Script.Plugins.Add).Plugin := TPSImport_Classes.Create(Owner);
  TPSPluginItem(Script.Plugins.Add).Plugin := TPSImport_Controls.Create(Owner);
  TPSPluginItem(Script.Plugins.Add).Plugin := TPSImport_StdCtrls.Create(Owner);
  TPSPluginItem(Script.Plugins.Add).Plugin := TPSImport_Forms.Create(Owner);
  TPSPluginItem(Script.Plugins.Add).Plugin := TPSImport_DB.Create(Owner);
  TPSPluginItem(Script.Plugins.Add).Plugin := TPSDllPlugin.Create(Owner);
  Host := THost.Create;
  Script.OnCompile := Host.Compile;
  Script.OnExecute := Host.Execute;
  TestMembers;
  TestScripts;
  Host.Free;
  Owner.Free;
  WriteLn(Checks, ' checks, ', Failures, ' failed');
  if Failures > 0 then
    Halt(1);
end.
