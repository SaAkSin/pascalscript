{ Changed for Arti Studio on 2026-12-24. README.md tells how. }
  {.$DEFINE FPC_UNICODE}

  {$IFDEF FPC_UNICODE}
    {$MODE DELPHIUNICODE}
    {$DEFINE UNICODE}
  {$ELSE}
    {$MODE DELPHI}
  {$ENDIF}

  { Changed for Arti Studio on 2026-12-24: uPSUnixCall64.inc makes the calls on 64-bit Unix. The RTTI
    of Free Pascal 3.2 cannot, without libffi. }
  {$IF defined(UNIX) and (defined(cpuaarch64) or defined(cpux86_64))}
    {$DEFINE PS_UNIXCALL64}
  {$IFEND}
  {$IF (defined(cpuaarch64) or defined(cpuarm)) and not defined(PS_UNIXCALL64)}
    {$DEFINE USEINVOKECALL}
  {$IFEND}



  {$DEFINE PS_HAVEVARIANT}
  {$DEFINE PS_DYNARRAY}
  {$ifndef mswindows}
    {$DEFINE PS_NOIDISPATCH}
  {$endif}
  {$if (fpc_version>2) or ((fpc_version=2) and ((fpc_release=2) and (fpc_patch>=4)) or (fpc_release>2))}
    {$UNDEF FPC_OLD_FIX}
    {$DEFINE PS_STACKALIGN}
    {$UNDEF PS_FPCSTRINGWORKAROUND}
    {$DEFINE PS_RESBEFOREPARAMETERS}
    {$DEFINE x64_string_result_as_varparameter}
    {$ifdef mswindows}
      {$if (fpc_version>2) or ((fpc_version=2) and (fpc_release>5))}
       {$DEFINE PS_FPC_HAS_COM}
      {$endif}
    {$endif}
  {FreePascal 2.3.1 and above has much Delphi compatibility bugs fixed}
  {$else}
    {$DEFINE FPC_OLD_FIX}
    {$DEFINE PS_FPCSTRINGWORKAROUND}
  {$ifend}
  {$DEFINE DELPHI3UP}
  {$DEFINE DELPHI6UP}
