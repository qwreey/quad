## 결론

문서 스니펫 검사 장치 시제품을 worktree 안에서 만들어 끝까지 돌렸습니다. 커밋하지 않았고, 게이트에 넣지 않았고, 문서는 고치지 않았습니다.

- **타입 검사는 상시 게이트로 만들 만합니다.** 560개 블록을 뽑아 strict로 검사하는 데 34초 걸립니다. 음성 대조가 매번 진단을 내서 거짓 클린이 아님을 확인했습니다. 다만 마커 없이 휴리스틱만으로는 게이트가 되지 못합니다. 앞 블록 의존을 판정하지 못한 블록이 37개 남고, 블록을 이어 붙이다 생기는 오탐이 있고, 표시 없는 오류 예시가 섞여 있습니다. 블록 표기 규약이 먼저 정해져야 합니다.
- **nonstrict로는 검사가 사실상 아무것도 하지 않습니다.** 튜토리얼 화면 코드는 문서 자신이 nonstrict를 가정합니다. 그런데 luau-lsp 1.70.1 신 솔버를 nonstrict로 돌리면 `local n = 5; n()`, `q.Elem "TextLabel" { Text = 42 }`, `q.Source(1):NoSuchMethod()`도 진단 0입니다. 문서에 이미 있는 "`-- 타입 에러`" 줄 넷도 전부 진단 없이 지나갑니다. 실질적인 검사는 strict뿐입니다. 그래서 `docs/README.md:5`의 "신 솔버 strict로 타입 검사한다"와 01장의 "화면 코드는 nonstrict 가정" 사이를 어떻게 맞출지가 사용자 결정 거리입니다.
- **실행은 mock 위에서 300블록 중 285블록이 통과했습니다**(20초, 기대 오류 일치 2 포함). 실패 15는 모두 장치 쪽 원인(shim 부족, 이어 붙인 문맥, 표시 없는 오류 예시)이고 문서 결함으로 확정된 것은 없습니다. `print(x) --> 값` 주석 대조 63줄 가운데 어긋난 3건도 모두 장치·문맥 쪽 원인입니다.
- **브리프의 알려진 결함 셋 가운데 블록 안에 있는 것만 잡힙니다.** `:Single` strict 처방이 모자라다는 것은 잡혔고, 실측으로 다시 확인했습니다. `07-ref.md`의 `q.RefOut`는 블록이 아니라 산문 속 인라인 코드라 추출 범위 밖입니다. 같은 줄을 블록에 넣으면 `Unknown type 'q.RefOut'`로 잡히는 것은 확인했습니다. how-to 05의 `token()` 반환 주석 누락은 "검사가 사라진" 종류라 타입 검사기가 원리적으로 못 잡습니다. `-- 타입 에러` 같은 음성 줄이 문서에 있어야 잡힙니다.

## 블록 분류

분류는 휴리스틱입니다. engine은 실행 축의 겹침 표시라 종류 합계에는 들어가지 않습니다.

| 범위 | 블록 | complete | continued | orphan | typedecl | signature | pseudo | negative | setup | engine |
|---|---|---|---|---|---|---|---|---|---|---|
| getting-started | 129 | 57 | 44 | 6 | 0 | 0 | 20 | 1 | 1 | 13 |
| how-to | 99 | 50 | 24 | 20 | 0 | 0 | 2 | 3 | 0 | 24 |
| reference/core | 192 | 68 | 10 | 4 | 8 | 101 | 1 | 0 | 0 | 13 |
| reference/extend | 25 | 3 | 2 | 2 | 1 | 17 | 0 | 0 | 0 | 2 |
| reference/roblox | 58 | 12 | 19 | 4 | 2 | 19 | 2 | 0 | 0 | 8 |
| reference/sugar | 57 | 13 | 11 | 1 | 3 | 29 | 0 | 0 | 0 | 6 |
| 합계 | 560 | 203 | 110 | 37 | 14 | 166 | 25 | 4 | 1 | 66 |

장별 표는 `.docsnip/table.out`에 있습니다. 각 종류의 뜻은 다음과 같습니다.

- **complete**: 그대로 검사되는 블록입니다(`q` 프렐류드만 붙입니다).
- **continued**: 같은 파일의 앞 블록을 이어 붙여야 이름이 풀리는 블록입니다. 튜토리얼은 `Main.client.luau`가 장을 넘어 이어지므로 트랙 전체를 이어 붙이는 2단계까지 시도합니다. `-- 새 파일:` 블록은 모듈로 등록해 require가 풀리게 했습니다.
- **orphan**: 이어 붙여도 이름이 안 풀리는 블록입니다. 산문에만 있는 `props`·`store`·`host`, 정의되지 않은 가상 모듈 등입니다.
- **typedecl**: `type` 선언만 있는 타입 스케치입니다.
- **signature**: 파싱되지 않는 `Name: (...) -> ...`나 `read X: T` 꼴입니다.
- **pseudo**: `…` 생략이나 잘린 함수 몸통입니다.
- **negative**: `❌`가 있는 블록인데, 넷 모두 pseudo이기도 해서 검사가 무의미합니다.
- **engine**: game·script·task·서비스를 씁니다.

## 타입 검사 결과 (strict)

**문서 결함 후보**

1. **`docs/getting-started/14-lists.md:292-317`(`:Single` 예제) — 처방이 모자랍니다.** 322행 본문은 타입 인자 `:Single<<string, nil>>`만 처방하고, 레퍼런스 `06-slot.md:499`는 반환 팩 주석 `(TextLabel?, nil)`과 `ctx.Item :: string`까지 처방합니다. 셋을 모두 넣고 반환을 두 값으로 고쳐도 진단이 남습니다. `Single(...)` 인자 자리에서 updateFn의 `ctx`가 `{ read Item: unknown, … }`로 굳어 불일치가 하나 나고, `single:Get(1).LayoutOrder` 세 줄(311/314/317행)에서도 납니다. `Get`의 반환이 `(Instance | Slot<Instance> | State)?`라 nil 검사와 캐스트 없이는 `.LayoutOrder`를 읽을 수 없습니다. 재현 파일은 `.docsnip/strict/x_single_full2.luau`입니다.
2. **`docs/how-to/07-studio-ui-binding-and-claim.md:25` — strict 기준으로 결함입니다.** `script.Parent:WaitForChild("ItemCard")`에서 `script.Parent`가 `Instance?`라 "could be nil"이 납니다. quad 문제가 아니라 Roblox 관용구 문제지만, README가 strict라고 하니 그 기준으로는 결함입니다.
3. **`docs/reference/core/07-ref.md:82`(산문 인라인) — 블록 밖이라 장치 범위 밖입니다.** `local o: q.RefOut<GuiObject?> = frameRef`를 블록으로 넣으면 `Unknown type 'q.RefOut'`가 납니다. 설정 모듈의 재수출 아홉에 `RefOut`이 없습니다. 같은 장치로 잡으려면 이런 주장을 블록으로 옮기는 수밖에 없습니다.

**튜토리얼 strict 진단(문서가 nonstrict를 가정하므로 계약 위반은 아님)**

- 02장 125행은 의도된 구멍 예시인데 표시가 없습니다.
- 07장 38·138행은 `buttonRef.Value.ClassName`에서 `Value`가 nil일 수 있다는 진단입니다.
- 08장 204행은 `return nil` 갈래 때문에 Effect 반환 타입이 굳은 경우입니다.
- 11장 178행은 중첩 Slot이 `Slot<Slot<…>>`로 추론된 경우이고, 247·251행은 `GetChildren()[2].Text`가 `Instance`라 생긴 진단입니다.
- 12장 57·134행은 무주석 props 때문에 `props.Start or 0`이 `number | ~(false?)`가 된 경우입니다.
- 13장 71·145·151·244행은 무주석 파라미터와 반환 때문입니다.
- 14장은 `:List`/`:Single` 진단 16줄이 납니다.
- 14장 92행과 15장 43행은 `CounterBoard { Rows = rows }`의 props 추론 불일치입니다.

01장은 "05·08·09·11·13·14장은 우회가 더 필요하다"고 적어 두었습니다. 그 목록 밖인 02·07·12·15장에서도 진단이 납니다. 다만 그 "21장 중 15장 클린" 실측이 Main.client 블록이 아니라 "컴포넌트 파일들"을 잰 것이라 모순으로 단정하지 않았습니다.

**오탐과 원인**

- **`docs/reference/core/09-tag-attr.md:392`**: 바로 위 caution 상자가 "strict에선 타입 에러, 런타임 전용"이라고 밝힌 꼴입니다. 문서가 옳고, 블록에 skip 표시가 있어야 합니다.
- **`docs/reference/core/06-slot.md:634`**: updateFn 몸통 조각인데, 이어 붙이자 앞 블록의 `ctx`(Context)에 걸렸습니다. 이름 충돌로 생긴 장치 오탐입니다.
- **`docs/how-to/11-library-on-quad.md:23`·`148`**: `Devui(q)`에서 `'Quad & RobloxExtension'`끼리 불일치가 납니다. 킷이 자기 `luau_packages/quad_types` 사본을 써서 타입 신원이 갈린 것으로 추정합니다. 실제 게임 설치(사본 하나)에서는 안 날 가능성이 높지만 확정하지는 못했습니다.
- **판정 과정에서 고친 오탐 셋**: `settings`가 Roblox 전역 `settings()`를 가리켜 진짜 맥락이 가려지던 것, 앞 블록의 `--!strict`가 이어 붙인 파일 전체로 새던 것, 타입 스케치의 `Tween<T>`가 Roblox 전역 `Tween`에 걸리던 것입니다.
- **음성 줄 확인**: 문서의 비공식 음성 줄 `-- 타입 에러` 넷 중 셋(`02-elem.md:290`·`292`, `03-modifier-spread.md:382`)은 실제로 진단이 났습니다. 문서 주장이 맞다는 뜻입니다. 나머지 `how-to/01-component-conventions.md:438`은 줄 전체가 주석이라 검사할 수 없습니다.

## 실행 결과 (mock + 실제 quad-roblox 프로바이더)

300블록을 돌렸습니다. complete와 continued 블록 가운데 따로 모듈로 등록된 13개는 require로만 실행됩니다. 285블록이 통과했고 15블록이 실패했습니다. engine 표시 블록은 건너뛰지 않고 shim으로 돌렸는데, 59개 중 53개가 통과했습니다.

- **기대 오류 일치 2**: `05-tag-attr.md:213`과 `06-flowing-back.md:181`은 블록 안의 `-- QuadNNNN …` 주석과 같은 id로 던졌습니다. 이 표기는 이미 문서에 있고 그대로 동작합니다.
- **실패 15의 내역**
  - 표시 없는 오류 예시 2: 02장 121행(nil 구멍, Quad0023)과 11장 97행(빈 Slot에 Extract — 산문이 미리 경고하는 오류).
  - shim 부족 7: CollectionService `GetTagged`·`QueryDescendants`, `script`, Color3 속성값, devui 킷 require.
  - 이어 붙인 문맥 문제 6: 08장 180행 Ref 이중 바인딩 — 튜토리얼은 코드를 "갈아 끼우는데" 장치는 "덧붙여서" 생깁니다. 12장 251행, 13장 188·241행, 15장 125행은 정의 블록이 실패하거나 orphan이라 이름이 nil이 되었습니다. 나머지 하나는 06-slot 조각입니다.
- **출력 불일치 3**
  - 11장 73행: `<details>` 안의 strict 대안 블록이 `items`를 다시 정의해서 생겼습니다.
  - 18장 142행: 버튼을 누르는 사용자 동작이 전제된 출력입니다.
  - 20장 106행: 기대값 안의 `--` 꼬리를 비교기가 다루지 못했습니다.

## 상시 게이트 설계안

표기 규약은 새 규약이라 아래 갈래가 전부 사용자 결정 거리입니다.

**결정 1 — 블록 표기 방식**

- **(가) 펜스 정보 문자열**: ` ```luau check `, `continue`, `skip`, `nonstrict`, `error=Quad0002` 같은 꼴입니다.
  - GitHub는 첫 단어만 언어로 씁니다.
  - Starlight의 Expressive Code는 나머지를 메타 옵션으로 파싱하고, 모르는 키는 아무 데서도 소비되지 않습니다. 근거는 메인 체크아웃 `docs/site/node_modules/@expressive-code/core/dist/index.js`의 `MetaOptions`이고, 지금 코퍼스의 펜스 555개는 전부 맨 `luau`라 충돌이 없습니다.
  - `sync-docs.py`는 ```로 시작하는 줄이면 정보 문자열과 상관없이 펜스로 셉니다.
  - 블록과 표시가 한 줄이라 떨어질 수 없고, `doc-check.py`가 닫힌 어휘를 정규식 한 줄로 검사할 수 있습니다.
- **(나) 펜스 바로 앞의 HTML 주석 줄**: `<!-- snippet: continue -->` 꼴입니다. `sync-docs.py`가 펜스 밖의 한 줄짜리 주석을 사이트 사본에서 이미 지우고, GitHub도 숨깁니다. 대신 블록을 옮기거나 사이에 끼워 넣으면 표시와 블록이 어긋날 수 있습니다.
- **(다) 무표기 휴리스틱(이 시제품)**: 문서를 고칠 필요가 없지만 orphan 37과 이어 붙이기 오탐이 남아 게이트가 될 수 없습니다. 쓰려면 허용 목록이 필요합니다.

**결정 2 — 표시가 없을 때의 기본값**

- 기본 check(빼는 쪽만 표시): 범위가 넓은 대신 처음 편입할 때 표시할 블록이 많습니다(orphan 37, pseudo·signature는 파서가 자동으로 거름).
- 기본 skip(넣는 쪽만 표시): 조금씩 들일 수 있지만 범위가 좁습니다.

**결정 3 — 튜토리얼의 검사 모드**

- (i) getting-started도 strict로 검사하고 진단 자리에 주석이나 skip을 단다.
- (ii) getting-started는 파싱과 이름 해석, 실행만 본다. nonstrict는 실질 검사가 0이기 때문입니다.
- (iii) README 5행 문구를 실제에 맞게 고친다.

**오탐을 줄이는 규칙(시제품에서 검증한 것)**

- 이어 붙이는 것은 표시된 블록만 하고, 실패한 블록과 오류 예시 블록은 제외합니다.
- 앞 블록의 hot comment는 제거하고, 다시 선언하는 type 별칭은 앞 블록에서 걸러냅니다.
- top-level `return`이 있는 블록은 모듈로 등록하고 이어 붙이지 않습니다.
- `Unknown type 'q.X'`는 문맥 부족으로 보지 않고 결함으로 셉니다.
- 문서들이 "QuadTypes = quad_types 패키지"처럼 쪽 단위로 쓰는 별칭(`QuadTypes`·`RobloxModule`)은 프렐류드로 줍니다.
- 이어 붙인 파일 어디에든 SyntaxError가 있으면 그 판정은 무효로 합니다.
- 음성 표기는 둘을 정식화하는 안입니다. 실행에는 `-- QuadNNNN`(그 id로 던져야 함), 타입에는 `-- 타입 에러` 줄(그 줄에 진단이 있어야 함)입니다. 이것이 how-to 05 `token()` 같은 "검사 실종" 결함을 막는 유일한 수단이고, `surface-gate.py`의 NEG 고정물과 같은 구조입니다.

**test.sh 편입 비용**

- 검사: 약 34초, 최대 RSS 971 MiB(luau-lsp 한 프로세스, 3 GiB 예산 안).
- 실행: 약 20초, 29 MiB.
- 둘을 합치면 지금 test.sh에 약 55초가 더해집니다. 이어 붙이기를 표시된 블록에만 하면 분석 호출이 세 번에서 한 번으로 줄어 더 짧아질 것으로 봅니다(실측은 안 했습니다).
- 따로 드는 비용: 실행 shim은 데이터 타입을 의미 없는 값 객체로 흉내 내므로, 엔진 서비스를 쓰는 블록에는 `skip-run` 같은 표시가 필요합니다. 엔진 서비스를 하나 더 흉내 낼 때마다 shim 유지 비용도 생깁니다.

## 시제품 경로와 실행법

worktree는 `/code/Projects/quad/.claude/worktrees/agent-af53f6133847979c9`이고, 아래 파일은 전부 그 안에 있으며 커밋되지 않았습니다.

- `scripts/doc-snippets.py` — 추출·분류·검사(`check`)와 실행(`run`)을 맡습니다.
- `scripts/doc-snippets-runshim.luau` — 실행용 전역 shim입니다. mock과 실제 quad-roblox 위에 getfenv로 주입하고, 리플렉션 표는 핀 고정된 defs에서 만듭니다.
- 산출물은 `.docsnip/`에 있습니다(git 밖, 지워도 됩니다).
  - `strict/`·`nonstrict/`·`run/`: 생성된 파일
  - `strict.out`·`run.out`·`*.json`: 결과
  - `table.out`: 장별 분류 표
  - `table.py`·`measure.py`: 보조 스크립트

```
rm -f .relink-manifest; mise exec -- pesde install; ./scripts/relink.sh
choom -n 1000 -p $$; ulimit -c 0
python3 scripts/doc-snippets.py check --mode strict --json .docsnip/strict.json -v --table   # 약 34초
python3 scripts/doc-snippets.py run --json .docsnip/run.json                                 # 약 20초, check 결과 필요
```

판정은 exit code입니다. 지금은 음성 대조가 실패할 때만 exit 2이고, 진단이 있어도 0입니다. 게이트가 아니라 리포트이기 때문입니다.

## 미완

- 11-library 타입 불일치가 정말 환경 탓인지는 확정하지 않았습니다.
- 이어 붙이기를 표시된 블록에만 했을 때의 시간 단축은 재지 않았습니다.
- 산문 속 인라인 코드 검사는 범위 밖으로 두었습니다.
