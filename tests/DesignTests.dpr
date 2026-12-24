{ What the IDE of Arti Studio makes of the package. It is given the .dpk. }
program DesignTests;

{$APPTYPE CONSOLE}

uses
  SysUtils, Classes, Ide.Components, Ide.Packages, uPSComponent, uPSComponent_Forms,
  PascalScriptArtiReg;

var
  Failed: Integer;

procedure Check(const Name: string; Good: Boolean);
begin
  if Good then
    WriteLn('ok   ', Name)
  else
  begin
    WriteLn('FAIL ', Name);
    Inc(Failed);
  end;
end;

procedure TestPackage(const FileName: string);
var
  List: TPackageList;
  Item: TPackage;
begin
  List := TPackageList.Create;
  try
    Item := List.Add(FileName);
    Check('no error: ' + Item.Error, Item.Error = '');
    Check('nothing missing: ' + Item.Missing.CommaText, Item.Missing.Count = 0);
    Check('unit with Register: ' + Item.RegisterUnits.CommaText,
      SameText(Item.RegisterUnits.CommaText, 'PascalScriptArtiReg'));
    Check('pictures: ' + Item.Icons.CommaText, Item.Icons.Count = 1);
  finally
    List.Free;
  end;
end;

procedure TestPalette;
var
  I, Count: Integer;
begin
  RegisterUnit('PascalScriptArtiReg', Register);
  Check('no errors: ' + RegisterErrors, RegisterErrors = '');
  Count := 0;
  for I := 0 to High(PaletteItems) do
    if PaletteItems[I].Page = 'Pascal Script' then
      Inc(Count);
  Check('components: ' + IntToStr(Count), Count = 10);
  Check('unit of TPSScript', UnitOfClass(TPSScript) = 'uPSComponent');
  Check('unit of TPSImport_Forms', UnitOfClass(TPSImport_Forms) = 'uPSComponent_Forms');
end;

{ A form file with a script and its plugins, read as a program does }
procedure TestStreaming;
var
  Module, Copy: TDataModule;
  Script: TPSScript;
  Stream: TMemoryStream;
begin
  Module := TDataModule.CreateNew(nil);
  Copy := TDataModule.CreateNew(nil);
  Stream := TMemoryStream.Create;
  try
    Script := TPSScript.Create(Module);
    Script.Name := 'Script';
    Script.Script.Text := 'begin'#10'  { 한글 }'#10'end.';
    TPSPluginItem(Script.Plugins.Add).Plugin := TPSImport_Forms.Create(Module);
    TPSPluginItem(Script.Plugins.Items[0]).Plugin.Name := 'Forms';
    Stream.WriteComponent(Module);
    Stream.Position := 0;
    Stream.ReadComponent(Copy);
    Script := Copy.FindComponent('Script') as TPSScript;
    Check('script in a form file', Trim(Script.Script.Text) = 'begin'#10'  { 한글 }'#10'end.');
    Check('plugin in a form file', (Script.Plugins.Count = 1) and
      (TPSPluginItem(Script.Plugins.Items[0]).Plugin = Copy.FindComponent('Forms')));
  finally
    Stream.Free;
    Copy.Free;
    Module.Free;
  end;
end;

begin
  TestPackage(ParamStr(1));
  TestPalette;
  TestStreaming;
  if Failed > 0 then
  begin
    WriteLn(Failed, ' failed');
    Halt(1);
  end;
  WriteLn('All tests of the package for the IDE passed');
end.
