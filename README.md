# Pascal Script
> 아띠 스튜디오 패키지로 만든 RemObjects Pascal Script

프로그램 안에서 파스칼 스크립트를 컴파일하고 실행하는 컴포넌트입니다. 사용자가 적은 계산식이나 규칙, 매크로를 프로그램을 다시 빌드하지 않고 실행할 수 있습니다.

소스는 [RemObjects Pascal Script](https://github.com/remobjects/pascalscript)의 2026년 10월 28일 커밋 `20c4c18`에서 가져와, 아띠 스튜디오의 VCL과 64비트 맥, 리눅스에 맞게 고친 것입니다. 고친 곳은 [원본과 다른 점](#원본과-다른-점)에 적었습니다. RemObjects가 만든 공식 패키지는 아닙니다.

## 설치

아띠 스튜디오에서 프로젝트를 열고 **Project > Add Package...**에 `saaksin/pascalscript`를 적습니다. 터미널에서는 이렇게 합니다.

```sh
arti add saaksin/pascalscript
```

팔레트에 **Pascal Script** 페이지가 생깁니다.

| 컴포넌트 | 하는 일 |
| --- | --- |
| `TPSScript` | 스크립트를 컴파일하고 실행 |
| `TPSScriptDebugger` | 중단점과 한 줄씩 실행 |
| `TPSDllPlugin` | 스크립트에서 공유 라이브러리의 함수 부르기 |
| `TPSImport_Classes` | `TStringList`, `TStream` 같은 클래스 |
| `TPSImport_DateUtils` | 날짜와 시간 |
| `TPSImport_DB` | 데이터셋과 필드 |
| `TPSImport_Controls`, `TPSImport_StdCtrls`, `TPSImport_Forms` | 폼과 버튼 같은 화면 |
| `TPSCustomPlugin` | 직접 만드는 플러그인 |

화면을 쓰지 않는 유닛(`uPSComponent`, `uPSComponent_Default`, `uPSComponent_DB`)은 콘솔 프로그램과 리눅스 서버에서도 쓸 수 있습니다.

## 사용 예

```pascal
uses
  SysUtils, Classes, uPSComponent, uPSComponent_Default;

procedure Print(const Text: string);
begin
  WriteLn(Text);
end;

procedure TRunner.Compile(Sender: TPSScript);
begin
  // 스크립트가 부를 수 있는 함수
  Sender.AddFunction(@Print, 'procedure Print(const Text: string)');
end;

Script := TPSScript.Create(nil);
TPSPluginItem(Script.Plugins.Add).Plugin := TPSImport_Classes.Create(Script);
Script.OnCompile := Runner.Compile;
Script.Script.Text := 'var L: TStringList; begin L := TStringList.Create; ' +
  'L.Add(''아띠''); L.Add(''스튜디오''); Print(L.CommaText); L.Free; end.';
if not Script.Compile then
  WriteLn(Script.CompilerMessages[0].MessageToString)
else if not Script.Execute then
  WriteLn(Script.ExecErrorToString);
```

스크립트는 프로그램과 같은 권한으로 실행됩니다. 다른 사람이 적은 스크립트를 실행할 때는 필요한 함수와 플러그인만 넣으세요. `TPSDllPlugin`을 넣으면 스크립트가 운영체제의 함수를 부를 수 있습니다.

## 원본과 다른 점

고친 파일에는 첫머리에 그 사실을 적었습니다. 바꾼 내용 전체는 [scripts/arti.patch](scripts/arti.patch)에 있습니다.

**64비트 맥과 리눅스에서 부르기.** 스크립트가 프로그램의 함수를 부르는 부분(`uPSUnixCall64.inc`)과 스크립트를 이벤트에 연결하는 부분(`uPSUnixEvents64.inc`)을 arm64와 x86_64용으로 새로 썼습니다. 레코드, 실수, 집합, 문자열, 배열을 주고받을 수 있습니다. 32비트와 Windows에서는 원본의 방식을 씁니다. 이 패키지는 그쪽에서 시험하지 않았습니다.

**원본의 오류.**

- `TPSDllPlugin`이 64비트 유닉스에서 라이브러리의 핸들을 잘라서 프로그램이 멈추던 것을 고쳤습니다.
- 스크립트의 `TStringList.Create`와 `TStringStream.Create`가 Free Pascal에서 다른 생성자를 부르던 것을 고쳤습니다.
- Variant에 `Inc`와 `Dec`를 쓸 수 있습니다.

**화면.** 아띠 스튜디오의 VCL에 없는 멤버는 뺐고, 값의 목록(`TAlign`, `TShiftState` 등)은 아띠 스튜디오와 같게 했습니다. 없는 멤버를 쓰는 스크립트는 컴파일할 때 오류가 납니다. `TScrollingWinControl`과 메뉴 함수 몇 개를 더했습니다.

**데이터베이스.** Free Pascal 3.2.4에 있는 멤버를 더 많이 쓸 수 있게 했고, 없는 클래스(`TDatasetField` 등)는 뺐습니다.

**뺀 것.** COM은 Windows에만 있어서 `uPSComponent_COM`, `uPSC_comobj`, `uPSR_comobj`를 뺐습니다. Delphi와 Lazarus의 프로젝트 파일과 예제도 넣지 않았습니다. `uPSComponentExt`는 컴파일되지만 시험하지 않았고 팔레트에도 없습니다.

## 버전

원본에는 버전 태그가 없어서 이 패키지의 버전은 따로 매깁니다.

| 패키지 | 원본 커밋 |
| --- | --- |
| 1.0.0 | `20c4c18` (2026-10-28) |

원본의 새 커밋을 가져올 때는 이렇게 합니다. `arti.patch`가 맞지 않으면 바뀐 곳을 하나씩 다시 봐야 합니다.

```sh
scripts/update.sh 20c4c18
git diff
tests/run.sh
```

## 시험

Free Pascal 3.2.4가 필요합니다. 유닛을 아띠 스튜디오와 같은 옵션으로 컴파일하고, 함수 부르기와 이벤트 시험 59개와 원본의 시험 30개를 실행합니다.

```sh
tests/run.sh
```

`ARTI_STUDIO`에 아띠 스튜디오의 소스 폴더를 적으면 화면 컴포넌트, 스크립트에 등록된 멤버 1,445개, 팔레트 등록까지 시험합니다.

```sh
ARTI_STUDIO=../arti-studio tests/run.sh
```

## 라이선스

원본의 [라이선스](LICENSE.md)를 그대로 따릅니다. 상업용 프로그램에도 쓸 수 있고 소스를 공개하지 않아도 됩니다. 대신 **프로그램의 정보 창이나 문서에 RemObjects Pascal Script로 만들었다는 것과 그 주소를 눈에 보이게 적어야 합니다.** 예를 들면 이렇습니다.

> 이 프로그램은 RemObjects Pascal Script를 사용합니다. https://github.com/remobjects/pascalscript

저작권은 Carlo Kok과 RemObjects Software에 있습니다. 이 저장소에서 더한 파일도 같은 라이선스입니다.
