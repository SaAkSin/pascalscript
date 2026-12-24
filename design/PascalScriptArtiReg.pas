{ Puts the components of Pascal Script on the palette of Arti Studio. Programs do not use this unit.
  It takes the place of PascalScript_Core_Reg, without the plugin for COM, which only Windows has.

  This file is part of the package of Pascal Script for Arti Studio, and has the same license as
  Pascal Script. See LICENSE.md. }
unit PascalScriptArtiReg;

interface

procedure Register;

implementation

{$R PascalScript_Core_Glyphs.res}

uses
  Classes, uPSComponent, uPSDebugger, uPSComponent_Default, uPSComponent_DB, uPSComponent_Forms,
  uPSComponent_Controls, uPSComponent_StdCtrls;

procedure Register;
begin
  RegisterComponents('Pascal Script', [TPSScript, TPSScriptDebugger, TPSDllPlugin,
    TPSImport_Classes, TPSImport_DateUtils, TPSImport_DB, TPSImport_Forms, TPSImport_Controls,
    TPSImport_StdCtrls, TPSCustomPlugin]);
end;

end.
