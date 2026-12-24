{ Runs the tests of Pascal Script itself, which are in the upstream folder. }
program UpstreamTests;

uses
  {$IFDEF UNIX}cwstring,{$ENDIF} Classes, consoletestrunner, CompileTestExtended,
  CompilerTestFunctions, CompilerTestSimple;

var
  Runner: TTestRunner;

begin
  DefaultRunAllTests := True;
  DefaultFormat := fPlain;
  Runner := TTestRunner.Create(nil);
  Runner.Initialize;
  Runner.Run;
  Runner.Free;
end.
