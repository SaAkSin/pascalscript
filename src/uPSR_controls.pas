{ Changed for Arti Studio on 2026-12-24. README.md tells how. }

unit uPSR_controls;

{$I PascalScript.inc}
interface
uses
  uPSRuntime, uPSUtils;

procedure RIRegisterTControl(Cl: TPSRuntimeClassImporter);
procedure RIRegisterTWinControl(Cl: TPSRuntimeClassImporter);
procedure RIRegisterTGraphicControl(cl: TPSRuntimeClassImporter);
procedure RIRegisterTCustomControl(cl: TPSRuntimeClassImporter);
{$IFDEF DELPHI4UP}
procedure RIRegisterTSizeConstraints(cl: TPSRuntimeClassImporter);
{$ENDIF}

procedure RIRegister_Controls(Cl: TPSRuntimeClassImporter);

implementation
{$IFNDEF FPC}
uses
  Classes{$IFDEF CLX}, QControls, QGraphics{$ELSE}, Controls, Graphics, Windows{$ENDIF};
{$ELSE}
uses
  Classes, Vcl.Controls, Vcl.Graphics;
{$ENDIF}

{$IFDEF DELPHI10UP}{$REGION 'TControl'}{$ENDIF}
{$IFDEF class_helper_present}
type
  TControl_PSHelper = class helper for TControl
  public
    procedure AlignR( var T: Byte);
    procedure AlignW( T: Byte);
    procedure ClientHeightR( var T: Longint);
    procedure ClientHeightW( T: Longint);
    procedure ClientWidthR( var T: Longint);
    procedure ClientWidthW( T: Longint);
    procedure ShowHintR( var T: Boolean);
    procedure ShowHintW( T: Boolean);
    procedure VisibleR( var T: Boolean);
    procedure VisibleW( T: Boolean);
    procedure ParentR( var T: TWinControl);
    procedure ParentW( T: TWinControl);
    procedure ENABLED_W( T: BOOLEAN);
    procedure ENABLED_R( var T: BOOLEAN);
    {$IFDEF DELPHI23UP}
    procedure StyleElementsR(  var T: TStyleElements);
    procedure StyleElementsW( T: TStyleElements);
    {$ENDIF}
    {$IFDEF DELPHI26UP}
    procedure StyleNameR( var T: string);
    procedure StyleNameW( T: string);
    {$ENDIF}
  end;

procedure TControl_PSHelper.AlignR( var T: Byte); begin T := Byte(Self.Align); end;
procedure TControl_PSHelper.AlignW( T: Byte); begin Self.Align:= TAlign(T); end;

procedure TControl_PSHelper.ClientHeightR( var T: Longint); begin T := Self.ClientHeight; end;
procedure TControl_PSHelper.ClientHeightW( T: Longint); begin Self.ClientHeight := T; end;

procedure TControl_PSHelper.ClientWidthR( var T: Longint); begin T := Self.ClientWidth; end;
procedure TControl_PSHelper.ClientWidthW( T: Longint); begin Self.ClientWidth:= T; end;

procedure TControl_PSHelper.ShowHintR( var T: Boolean); begin T := Self.ShowHint; end;
procedure TControl_PSHelper.ShowHintW( T: Boolean); begin Self.ShowHint:= T; end;

procedure TControl_PSHelper.VisibleR( var T: Boolean); begin T := Self.Visible; end;
procedure TControl_PSHelper.VisibleW( T: Boolean); begin Self.Visible:= T; end;

procedure TControl_PSHelper.ParentR( var T: TWinControl); begin T := Self.Parent; end;
procedure TControl_PSHelper.ParentW( T: TWinControl); begin Self.Parent:= T; end;

procedure TControl_PSHelper.ENABLED_W( T: BOOLEAN); begin Self.ENABLED := T; end;
procedure TControl_PSHelper.ENABLED_R( var T: BOOLEAN); begin T := Self.ENABLED; end;

{$IFDEF DELPHI23UP}
procedure TControl_PSHelper.StyleElementsR( var T: TStyleElements); begin T := Self.StyleElements; end;
procedure TControl_PSHelper.StyleElementsW( T: TStyleElements); begin Self.StyleElements:= T; end;
{$ENDIF}

{$IFDEF DELPHI26UP}
procedure TControl_PSHelper.StyleNameR( var T: string); begin T := Self.StyleName; end;
procedure TControl_PSHelper.StyleNameW( T: string); begin Self.StyleName:= T; end;
{$ENDIF}

procedure RIRegisterTControl(Cl: TPSRuntimeClassImporter);
begin
  with Cl.Add(TControl) do
  begin
    RegisterVirtualConstructor(@TControl.Create, 'Create');
    RegisterMethod(@TControl.BRingToFront, 'BringToFront');
    RegisterMethod(@TControl.Hide, 'Hide');
    RegisterVirtualMethod(@TControl.Invalidate, 'Invalidate');
    RegisterMethod(@TControl.Refresh, 'Refresh');
    RegisterVirtualMethod(@TControl.Repaint, 'Repaint');
    RegisterMethod(@TControl.SendToBack, 'SendToBack');
    RegisterMethod(@TControl.Show, 'Show');
    RegisterVirtualMethod(@TControl.Update, 'Update');
    RegisterVirtualMethod(@TControl.SetBounds, 'SetBounds');

    RegisterPropertyHelper(@TControl.ShowHintR, @TControl.ShowHintW, 'ShowHint');
    RegisterPropertyHelper(@TControl.AlignR, @TControl.AlignW, 'Align');
    RegisterPropertyHelper(@TControl.ClientHeightR, @TControl.ClientHeightW, 'ClientHeight');
    RegisterPropertyHelper(@TControl.ClientWidthR, @TControl.ClientWidthW, 'ClientWidth');
    RegisterPropertyHelper(@TControl.VisibleR, @TControl.VisibleW, 'Visible');
    RegisterPropertyHelper(@TControl.ENABLED_R, @TControl.ENABLED_W, 'Enabled');
    
    {$IFDEF DELPHI23UP}
    RegisterPropertyHelper(@TControl.StyleElementsR, @TControl.StyleElementsW, 'StyleElements');
    {$ENDIF}
    {$IFDEF DELPHI26UP}
    RegisterPropertyHelper(@TControl.StyleNameR, @TControl.StyleNameW, 'StyleName');
    {$ENDIF}

    RegisterPropertyHelper(@TControl.ParentR, @TControl.ParentW, 'Parent');

    {$IFNDEF PS_MINIVCL}
    RegisterMethod(@TControl.HasParent, 'HasParent');
    RegisterMethod(@TCONTROL.CLIENTTOSCREEN, 'ClientToScreen');
   {$IFNDEF FPC}
    RegisterMethod(@TCONTROL.BEGINDRAG, 'BeginDrag');
    RegisterMethod(@TCONTROL.ENDDRAG, 'EndDrag');
   {$ENDIF}
    {$IFNDEF CLX}
    {$ENDIF}
    RegisterMethod(@TCONTROL.SCREENTOCLIENT, 'ScreenToClient');
    {$ENDIF}
  end;
end;

{$ELSE}
procedure TControlAlignR(Self: TControl; var T: Byte); begin T := Byte(Self.Align); end;
procedure TControlAlignW(Self: TControl; T: Byte); begin Self.Align:= TAlign(T); end;

procedure TControlClientHeightR(Self: TControl; var T: Longint); begin T := Self.ClientHeight; end;
procedure TControlClientHeightW(Self: TControl; T: Longint); begin Self.ClientHeight := T; end;

procedure TControlClientWidthR(Self: TControl; var T: Longint); begin T := Self.ClientWidth; end;
procedure TControlClientWidthW(Self: TControl; T: Longint); begin Self.ClientWidth:= T; end;

procedure TControlShowHintR(Self: TControl; var T: Boolean); begin T := Self.ShowHint; end;
procedure TControlShowHintW(Self: TControl; T: Boolean); begin Self.ShowHint:= T; end;

procedure TControlVisibleR(Self: TControl; var T: Boolean); begin T := Self.Visible; end;
procedure TControlVisibleW(Self: TControl; T: Boolean); begin Self.Visible:= T; end;

procedure TControlParentR(Self: TControl; var T: TWinControl); begin T := Self.Parent; end;
procedure TControlParentW(Self: TControl; T: TWinControl); begin Self.Parent:= T; end;

procedure TCONTROLENABLED_W(Self: TCONTROL; T: BOOLEAN); begin Self.ENABLED := T; end;
procedure TCONTROLENABLED_R(Self: TCONTROL; var T: BOOLEAN); begin T := Self.ENABLED; end;

{$IFDEF DELPHI23UP}
procedure TControlStyleElementsR(Self: TControl; var T: TStyleElements); begin T := Self.StyleElements; end;
procedure TControlStyleElementsW(Self: TControl; T: TStyleElements); begin Self.StyleElements:= T; end;
{$ENDIF}

{$IFDEF DELPHI26UP}
procedure TControlStyleNameR(Self: TControl; var T: string); begin T := Self.StyleName; end;
procedure TControlStyleNameW(Self: TControl; T: string); begin Self.StyleName:= T; end;
{$ENDIF}

procedure RIRegisterTControl(Cl: TPSRuntimeClassImporter);
begin
  with Cl.Add(TControl) do
  begin
    RegisterVirtualConstructor(@TControl.Create, 'Create');
    RegisterMethod(@TControl.BRingToFront, 'BringToFront');
    RegisterMethod(@TControl.Hide, 'Hide');
    RegisterVirtualMethod(@TControl.Invalidate, 'Invalidate');
    RegisterMethod(@TControl.Refresh, 'Refresh');
    RegisterVirtualMethod(@TControl.Repaint, 'Repaint');
    RegisterMethod(@TControl.SendToBack, 'SendToBack');
    RegisterMethod(@TControl.Show, 'Show');
    RegisterVirtualMethod(@TControl.Update, 'Update');
    RegisterVirtualMethod(@TControl.SetBounds, 'SetBounds');

    RegisterPropertyHelper(@TControlShowHintR, @TControlShowHintW, 'ShowHint');
    RegisterPropertyHelper(@TControlAlignR, @TControlAlignW, 'Align');
    RegisterPropertyHelper(@TControlClientHeightR, @TControlClientHeightW, 'ClientHeight');
    RegisterPropertyHelper(@TControlClientWidthR, @TControlClientWidthW, 'ClientWidth');
    RegisterPropertyHelper(@TControlVisibleR, @TControlVisibleW, 'Visible');
    RegisterPropertyHelper(@TCONTROLENABLED_R, @TCONTROLENABLED_W, 'Enabled');

    {$IFDEF DELPHI23UP}
    RegisterPropertyHelper(@TControlStyleElementsR, @TControlStyleElementsW, 'StyleElements');
    {$ENDIF}
    {$IFDEF DELPHI26UP}
    RegisterPropertyHelper(@TControlStyleNameR, @TControlStyleNameW, 'StyleName');
    {$ENDIF}

    RegisterPropertyHelper(@TControlParentR, @TControlParentW, 'Parent');

    {$IFNDEF PS_MINIVCL}
    RegisterMethod(@TControl.Dragging, 'Dragging');
    RegisterMethod(@TControl.HasParent, 'HasParent');
    RegisterMethod(@TCONTROL.CLIENTTOSCREEN, 'ClientToScreen');
   {$IFNDEF FPC}
    RegisterMethod(@TCONTROL.BEGINDRAG, 'BeginDrag');
    RegisterMethod(@TCONTROL.ENDDRAG, 'EndDrag');
   {$ENDIF}
    {$IFNDEF CLX}
    RegisterMethod(@TCONTROL.GETTEXTBUF, 'GetTextBuf');
    RegisterMethod(@TCONTROL.GETTEXTLEN, 'GetTextLen');
    RegisterMethod(@TCONTROL.PERFORM, 'Perform');
    RegisterMethod(@TCONTROL.SETTEXTBUF, 'SetTextBuf');
    {$ENDIF}
    RegisterMethod(@TCONTROL.SCREENTOCLIENT, 'ScreenToClient');
    {$ENDIF}
  end;
end;

{$ENDIF}
{$IFDEF DELPHI10UP}{$ENDREGION}{$ENDIF}

{$IFDEF DELPHI10UP}{$REGION 'TWinControl'}{$ENDIF}
{$IFDEF class_helper_present}
type
  TWinControl_PSHelper = class helper for TWinControl
  public
    {$IFNDEF CLX}
    {$ENDIF}
    procedure TabOrderR(var T: Longint);
    procedure TabOrderW(T: Longint);
    procedure TabStopR(var T: Boolean);
    procedure TabStopW(T: Boolean);
    procedure CONTROLS_R(var T: TCONTROL; t1: INTEGER);
    procedure CONTROLCOUNT_R(var T: INTEGER);
  end;

{$IFNDEF CLX}
{$ENDIF}


procedure TWinControl_PSHelper.TabOrderR(var T: Longint); begin T := Self.TabOrder; end;
procedure TWinControl_PSHelper.TabOrderW(T: Longint); begin Self.TabOrder:= T; end;

procedure TWinControl_PSHelper.TabStopR(var T: Boolean); begin T := Self.TabStop; end;
procedure TWinControl_PSHelper.TabStopW(T: Boolean); begin Self.TabStop:= T; end;
procedure TWinControl_PSHelper.CONTROLS_R(var T: TCONTROL; t1: INTEGER); begin t := Self.CONTROLS[t1]; end;
procedure TWinControl_PSHelper.CONTROLCOUNT_R(var T: INTEGER); begin t := Self.CONTROLCOUNT; end;

procedure RIRegisterTWinControl(Cl: TPSRuntimeClassImporter); // requires TControl
begin
  with Cl.Add(TWinControl) do
  begin
    {$IFNDEF CLX}
    {$ENDIF}
    RegisterPropertyHelper(@TWinControl.TabOrderR, @TWinControl.TabOrderW, 'TabOrder');
    RegisterPropertyHelper(@TWinControl.TabStopR, @TWinControl.TabStopW, 'TabStop');
    RegisterMethod(@TWinControl.CANFOCUS, 'CanFocus');
    RegisterMethod(@TWinControl.FOCUSED, 'Focused');
    RegisterPropertyHelper(@TWinControl.CONTROLS_R, nil, 'Controls');
    RegisterPropertyHelper(@TWinControl.CONTROLCOUNT_R, nil, 'ControlCount');
    {$IFNDEF PS_MINIVCL}
    RegisterMethod(@TWinControl.HandleAllocated, 'HandleAllocated');
    RegisterMethod(@TWinControl.HandleNeeded, 'HandleNeeded');
    RegisterMethod(@TWinControl.EnableAlign, 'EnableAlign');
		{$IFNDEF FPC}
		RegisterMethod(@TWinControl.InsertControl, 'InsertControl');
		RegisterMethod(@TWinControl.ScaleBy, 'ScaleBy');
		RegisterMethod(@TWinControl.ScrollBy, 'ScrollBy');
		{$IFNDEF CLX}
		 RegisterMethod(@TWinControl.PAINTTO, 'PaintTo');
		{$ENDIF}
		{$ENDIF}{FPC}
		RegisterMethod(@TWinControl.Realign, 'Realign');
		RegisterVirtualMethod(@TWinControl.SetFocus, 'SetFocus');
		RegisterMethod(@TWinControl.CONTAINSCONTROL, 'ContainsControl');
		RegisterMethod(@TWinControl.DISABLEALIGN, 'DisableAlign');
    {$ENDIF}
  end;
end;

{$ELSE}
{$IFNDEF CLX}
procedure TWinControlHandleR(Self: TWinControl; var T: HWND); begin T := Self.Handle; end;
{$ENDIF}
procedure TWinControlShowingR(Self: TWinControl; var T: Boolean); begin T := Self.Showing; end;


procedure TWinControlTabOrderR(Self: TWinControl; var T: Longint); begin T := Self.TabOrder; end;
procedure TWinControlTabOrderW(Self: TWinControl; T: Longint); begin Self.TabOrder:= T; end;

procedure TWinControlTabStopR(Self: TWinControl; var T: Boolean); begin T := Self.TabStop; end;
procedure TWinControlTabStopW(Self: TWinControl; T: Boolean); begin Self.TabStop:= T; end;
procedure TWINCONTROLBRUSH_R(Self: TWINCONTROL; var T: TBRUSH); begin T := Self.BRUSH; end;
procedure TWINCONTROLCONTROLS_R(Self: TWINCONTROL; var T: TCONTROL; t1: INTEGER); begin t := Self.CONTROLS[t1]; end;
procedure TWINCONTROLCONTROLCOUNT_R(Self: TWINCONTROL; var T: INTEGER); begin t := Self.CONTROLCOUNT; end;

procedure RIRegisterTWinControl(Cl: TPSRuntimeClassImporter); // requires TControl
begin
  with Cl.Add(TWinControl) do
  begin
    {$IFNDEF CLX}
    RegisterPropertyHelper(@TWinControlHandleR, nil, 'Handle');
    {$ENDIF}
    RegisterPropertyHelper(@TWinControlShowingR, nil, 'Showing');
    RegisterPropertyHelper(@TWinControlTabOrderR, @TWinControlTabOrderW, 'TabOrder');
    RegisterPropertyHelper(@TWinControlTabStopR, @TWinControlTabStopW, 'TabStop');
    RegisterMethod(@TWINCONTROL.CANFOCUS, 'CanFocus');
    RegisterMethod(@TWINCONTROL.FOCUSED, 'Focused');
    RegisterPropertyHelper(@TWINCONTROLCONTROLS_R, nil, 'Controls');
    RegisterPropertyHelper(@TWINCONTROLCONTROLCOUNT_R, nil, 'ControlCount');
    {$IFNDEF PS_MINIVCL}
    RegisterMethod(@TWinControl.HandleAllocated, 'HandleAllocated');
    RegisterMethod(@TWinControl.HandleNeeded, 'HandleNeeded');
    RegisterMethod(@TWinControl.EnableAlign, 'EnableAlign');
		{$IFNDEF FPC}
		RegisterMethod(@TWinControl.InsertControl, 'InsertControl');
		RegisterMethod(@TWinControl.ScaleBy, 'ScaleBy');
		RegisterMethod(@TWinControl.ScrollBy, 'ScrollBy');
		{$IFNDEF CLX}
		 RegisterMethod(@TWINCONTROL.PAINTTO, 'PaintTo');
		{$ENDIF}
		{$ENDIF}{FPC}
		RegisterMethod(@TWinControl.Realign, 'Realign');
		RegisterVirtualMethod(@TWinControl.SetFocus, 'SetFocus');
		RegisterMethod(@TWINCONTROL.CONTAINSCONTROL, 'ContainsControl');
		RegisterMethod(@TWINCONTROL.DISABLEALIGN, 'DisableAlign');
		RegisterMethod(@TWINCONTROL.UPDATECONTROLSTATE, 'UpdateControlState');
    RegisterPropertyHelper(@TWINCONTROLBRUSH_R, nil, 'Brush');
    {$ENDIF}
  end;
end;

{$ENDIF}
{$IFDEF DELPHI10UP}{$ENDREGION}{$ENDIF}

{$IFDEF DELPHI10UP}{$REGION 'TGraphicControl'}{$ENDIF}
procedure RIRegisterTGraphicControl(cl: TPSRuntimeClassImporter); // requires TControl
begin
  Cl.Add(TGraphicControl);
end;
{$IFDEF DELPHI10UP}{$ENDREGION}{$ENDIF}

{$IFDEF DELPHI10UP}{$REGION 'TCustomControl'}{$ENDIF}
procedure RIRegisterTCustomControl(cl: TPSRuntimeClassImporter); // requires TControl
begin
  Cl.Add(TCustomControl);
end;
{$IFDEF DELPHI10UP}{$ENDREGION}{$ENDIF}

{$IFDEF DELPHI4UP}
{$IFDEF DELPHI10UP}{$REGION 'TSizeConstraints'}{$ENDIF}
procedure RIRegisterTSizeConstraints(cl: TPSRuntimeClassImporter);
begin
  Cl.Add(TSizeConstraints);
end;
{$IFDEF DELPHI10UP}{$ENDREGION}{$ENDIF}
{$ENDIF}

{$IFDEF DELPHI10UP}{$REGION 'Controls'}{$ENDIF}
procedure RIRegister_Controls(Cl: TPSRuntimeClassImporter);
begin
  RIRegisterTControl(Cl);
  RIRegisterTWinControl(Cl);
  RIRegisterTGraphicControl(cl);
  RIRegisterTCustomControl(cl);
  {$IFDEF DELPHI4UP}
  RIRegisterTSizeConstraints(cl);
  {$ENDIF}
end;
{$IFDEF DELPHI10UP}{$ENDREGION}{$ENDIF}

// PS_MINIVCL changes by Martijn Laan


end.
