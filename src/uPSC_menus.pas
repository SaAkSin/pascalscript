{ Changed for Arti Studio on 2026-12-24. README.md tells how. }
{ Menus Import Unit }
Unit uPSC_menus;
{$I PascalScript.inc}
Interface
Uses uPSCompiler;

procedure SIRegisterTPOPUPMENU(CL: TPSPascalCompiler);
procedure SIRegisterTMAINMENU(CL: TPSPascalCompiler);
procedure SIRegisterTMENU(CL: TPSPascalCompiler);
procedure SIRegisterTMENUITEM(CL: TPSPascalCompiler);
procedure SIRegister_Menus(Cl: TPSPascalCompiler);

implementation

procedure SIRegisterTPOPUPMENU(CL: TPSPascalCompiler);
var
	cc: TPSCompileTimeClass;
begin
	With cl.AddClassN(Cl.FindClass('TMenu'),'TPopupMenu') do
	begin
		{ TControl publishes it in the VCL of Arti Studio, so every control has it. }
		cc := Cl.FindClass('TControl');
		if cc <> nil then
			cc.RegisterProperty('PopupMenu', 'TPopupMenu', iptRW);
	RegisterMethod('constructor Create(AOwner: TComponent)');
	RegisterMethod('procedure Popup(X, Y: Integer)');
	RegisterProperty('PopupComponent', 'TComponent', iptrw);
	RegisterProperty('AutoPopup', 'Boolean', iptrw);
    RegisterProperty('OnPopup', 'TNotifyEvent', iptrw);
  end;
end;

procedure SIRegisterTMAINMENU(CL: TPSPascalCompiler);
var
  cc: TPSCompileTimeClass;
begin
  cl.AddClassN(Cl.FindClass('TMenu'),'TMainMenu');
  { The unit of the forms cannot register it, because it comes before this one. }
  cc := Cl.FindClass('TForm');
  if cc <> nil then
    cc.RegisterProperty('Menu', 'TMainMenu', iptRW);
end;

procedure SIRegisterTMENU(CL: TPSPascalCompiler);
begin
  With cl.AddClassN(Cl.FindClass('TComponent'),'TMenu') do
  begin
    RegisterMethod('constructor Create(AOwner: TComponent)');
    RegisterProperty('Images', 'TCustomImageList', iptrw);
    RegisterMethod('procedure ProcessMenuChar(var Message: TWMMenuChar)');
    RegisterProperty('BiDiMode', 'TBiDiMode', iptrw);
    RegisterProperty('Items', 'TMenuItem', iptr);
  end;
end;

procedure SIRegisterTMENUITEM(CL: TPSPascalCompiler);
begin
  With cl.AddClassN(Cl.FindClass('TComponent'),'TMenuItem') do
  begin
    RegisterMethod('constructor Create(AOwner: TComponent)');
    RegisterMethod('procedure InitiateAction');
    RegisterMethod('procedure Insert(Index: Integer; Item: TMenuItem)');
    RegisterMethod('procedure Delete(Index: Integer)');
    RegisterMethod('procedure Clear');
    RegisterMethod('procedure Click');
    RegisterMethod('function Find(ACaption: string): TMenuItem');
    RegisterMethod('function IndexOf(Item: TMenuItem): Integer');
    RegisterMethod('function IsLine: Boolean');
    RegisterMethod('function GetImageList: TCustomImageList');
    RegisterMethod('function GetParentComponent: TComponent');
    RegisterMethod('function GetParentMenu: TMenu');
    RegisterMethod('function HasParent: Boolean');
    RegisterMethod('procedure Add(Item: TMenuItem)');
    RegisterMethod('procedure Remove(Item: TMenuItem)');
    RegisterProperty('Count', 'Integer', iptr);
    RegisterProperty('Items', 'TMenuItem Integer', iptr);
    RegisterProperty('Parent', 'TMenuItem', iptr);
    {$IFDEF DELPHI5UP}
    RegisterProperty('Action', 'TBasicAction', iptrw);
    {$ENDIF}
    RegisterProperty('Caption', 'string', iptrw);
    RegisterProperty('Checked', 'Boolean', iptrw);
    RegisterProperty('SubMenuImages', 'TCustomImageList', iptrw);
    RegisterProperty('Default', 'Boolean', iptrw);
    RegisterProperty('Enabled', 'Boolean', iptrw);
    RegisterProperty('GroupIndex', 'Byte', iptrw);
    RegisterProperty('Hint', 'string', iptrw);
    RegisterProperty('ImageIndex', 'TImageIndex', iptrw);
    RegisterProperty('RadioItem', 'Boolean', iptrw);
    RegisterProperty('ShortCut', 'TShortCut', iptrw);
    RegisterProperty('Visible', 'Boolean', iptrw);
    RegisterProperty('OnClick', 'TNotifyEvent', iptrw);
   {$IFNDEF FPC} RegisterProperty('OnDrawItem', 'TMenuDrawItemEvent', iptrw);
    RegisterProperty('OnAdvancedDrawItem', 'TAdvancedMenuDrawItemEvent', iptrw);
    RegisterProperty('OnMeasureItem', 'TMenuMeasureItemEvent', iptrw);{$ENDIF}
  end;
end;

procedure SIRegister_Menus(Cl: TPSPascalCompiler);
begin
  Cl.AddTypeS('HMENU', 'NativeUInt');
  Cl.AddTypeS('HACCEL', 'NativeUInt');

  cl.addClassN(cl.FindClass('Exception'),'EMenuError');
  Cl.addTypeS('TMenuBreak', '(mbNone, mbBreak, mbBarBreak)');
{$IFNDEF FPC}
  Cl.addTypeS('TMenuDrawItemEvent', 'procedure (Sender: TObject; ACanvas: TCanvas; ARect: TRect; Selected: Boolean)');

  Cl.addTypeS('TAdvancedMenuDrawItemEvent', 'procedure (Sender: TObject; ACanvas: TCanvas; ARect: TRect; State: TOwnerDrawState)');

  Cl.addTypeS('TMenuMeasureItemEvent', 'procedure (Sender: TObject; ACanvas: TCanvas; var Width, Height: Integer)');

{$ENDIF}
  Cl.addTypeS('TMenuItemAutoFlag', '(maAutomatic, maManual, maParent)');
  Cl.AddTypeS('TMenuAutoFlag', 'TMenuItemAutoFlag');
  Cl.addTypeS('TShortCut', 'Word');
  cl.addClassN(cl.FindClass('TActionLink'),'TMenuActionLink');
  SIRegisterTMENUITEM(Cl);
  Cl.addTypeS('TMenuChangeEvent', 'procedure (Sender: TObject; Source: TMenuItem; Rebuild: Boolean)');

  Cl.addTypeS('TFindItemKind', '(fkCommand, fkHandle, fkShortCut)');
  SIRegisterTMENU(Cl);
  SIRegisterTMAINMENU(Cl);
  Cl.addTypeS('TPopupAlignment', '(paLeft, paRight, paCenter)');
  Cl.addTypeS('TTrackButton', '(tbRightButton, tbLeftButton)');
  Cl.addTypeS('TMenuAnimations', '(maLeftToRight, maRightToLeft, maTopToBottom, maBottomToTop, maNone)');

  Cl.addTypeS('TMenuAnimation', 'set of TMenuAnimations');
  SIRegisterTPOPUPMENU(Cl);
  Cl.addTypeS('TCMenuItem', 'TMenuItem');
  if Cl.FindType('TShiftState') <> nil then
  begin
    Cl.AddDelphiFunction('function ShortCut(Key: Word; Shift: TShiftState): TShortCut');
    Cl.AddDelphiFunction('procedure ShortCutToKey(ShortCut: TShortCut; var Key: Word; var Shift: TShiftState)');
  end;
  Cl.AddDelphiFunction('function ShortCutToText(ShortCut: TShortCut): string');
  Cl.AddDelphiFunction('function TextToShortCut(Text: string): TShortCut');
  Cl.AddDelphiFunction('function NewItem(const ACaption: string; AShortCut: TShortCut; AOnClick: TNotifyEvent; AOwner: TComponent): TMenuItem');
  Cl.AddDelphiFunction('function NewLine(AOwner: TComponent): TMenuItem');
end;

end.
