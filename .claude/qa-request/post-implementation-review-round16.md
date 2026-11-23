# post-implementation review — round16 (2026-11-08~09 전체 감사)

**[2026-11-08 신설 — 사용자 요청]** Ref 마커 정리(`64b3d306`) 뒤 사용자가 *"이 정도 왔으면 전체 범위에 대해서 감사를 한번 돌아봐야하지 않을까"*라고 해서 돌린 전체 감사의 원장이다. 감사자는 둘 — base/roblox(quad-base·quad-roblox·quad-types·quad-roblox-types·문서) 하나, 킷(devui·material) 하나. 각자 fable이고 자식은 opus만 띄웠으며 둘 다 보고만 했다(수정은 메인). 킷은 이번이 첫 감사였다.

**⚠️ 읽는 법 — 사용자 경고 그대로**: *"서브에이전트는 내가 한 말을 하는게 아니라서, 그쪽 서브에이전트가 하는 말을 과신하지 않게 조심하면 좋겠어. quad가 이전에 서브에이전트가 제안한 것을 사용자 말로 알고 적용하여 나중에 전부 문제가 생겨 걷어낸 적 있거든."* 그래서 이 원장은 **감사자가 주장한 것**, **메인이 직접 재현·대조한 것**, **사용자가 결정한 것**을 칸으로 가른다. 감사자 제안 중 새 이름·필드·번호·메커니즘은 §4 문항으로만 올라가 있고 결정이 아니다.

발견 번호는 `H-940`부터, 문항은 `Q195`부터. **[2026-11-10]** 세 감사자의 원 보고서는 `session/2026-11-08-01-full-audit-reports/`에 그대로 있다(base·roblox, 킷, 문서 스니펫 시제품) — 아래 표의 근거 원문.

## §0 요약

- base 쪽 런타임 결함 둘은 메인이 재현한 뒤 고쳐 커밋했다(`3ed2eb49`).
- 문서·주석 쪽 "문서가 이미 답을 가진" 정정은 이번 묶음 커밋에서 닫았다(§1 표).
- 이번 묶음에서 메인이 새로 발견한 타입 문제가 둘 있고, 둘 다 시그니처를 바꿔야 하므로 사용자 문항이다(§4 Q197·Q198).
- 킷 쪽은 사용자 지시대로 base 정리가 끝난 뒤에 착수한다(§2).

## §1 base/roblox

| 번호 | 무엇 | 확인 | 처리 |
|---|---|---|---|
| `H-940` | `Slot:Replace`가 옛 원소의 관찰자를 풀지 않아, 다음 발행 때 VM 에러가 난다 | 메인 재현 | 고침 `3ed2eb49`(`rawReplace`에 `unbindObserverAt`, 스펙 `spec.slot` 회귀 절) |
| `H-941` | quad-base 사본 둘에 quad-roblox 하나를 설치하면 `q.Out`이 첫 사본의 Source만 받는다 — 모듈 수준 `errNS`·술어·단계 캐시 | 메인 재현 | 사용자 결정으로 그 구성을 지원 → 고침 `3ed2eb49`(사본별 `ctx`·`stagesByCopy`, 스펙 `spec.robloxfactory` 사본 둘 절) |
| `H-942` | 설계 문서 경로와 서술이 낡았다 — `architecture.md` 소스 트리(quad-roblox-types 파일·`Superclass.luau`·`ModuleIdentity.luau`), `surface-plan.md`·`gen-d.py`(Superclass가 Data에 있다는 서술), tween·modifier·attribute 계획의 `types.luau` 자리, claim-plan `Quad0064`, dispatch-core 브랜드 프로브, brand-plan `brandNameOf` 자리, debounce `DebounceHandle`, 8.26 Q86 포인터와 문서 자리 | 메인 대조 | 이번 묶음에서 고침 |
| `H-943` | 사용자 문서가 1.70.1에서 더 나지 않는 "인라인 무주석 콜백 파라미터가 `unknown`으로 굳는다"를 서술한다(시작하기 05·08, how-to 01·02) | 메인 실측(1.70.1: 매개변수 추론됨, 남는 구멍은 인라인 `:Compute`의 반환 타입이 프로퍼티와 대조되지 않는 것) | 고침, 8.13·8.30 재측정 배너 |
| `H-944` | how-to 레시피가 입력 자리에 전체형을 쓴다(02 `Checkbox`, 09 `Modal`·`ErrorModal`, 01 §4 `Children`) — 옵셔널 자리의 전체형은 타입 인자가 검사되지 않는다 | 메인 실측(마커로 바꾸면 양성 통과, 음성 잡힘) | 고침. 시작하기 11은 입문이라 전체형을 두고 캐비엇에서 마커를 가리킨다. how-to 07의 위치 인자 `q.Source<string>`·시작하기 13의 `q.State<number>` 팩토리 인자는 옵셔널이 아니라 그대로 |
| `H-945` | 레퍼런스 자잘한 것 — 07-ref `q.RefOut`(그런 이름 없음), 05-onchange `Source<T?>` 서술과 3.3 배너 꼴, errors/00 예시 번호, 02-elem 문자 키 거부 번호(`Quad0068`/`Quad0076` 갈림), 00-index 마커 목록·`RobloxExtension` 자리, how-to 06 mock 주석, 번호 빠진 메시지 블록 셋(`Quad0228`·`Quad0213`·`Quad0218`), `Quad0278`의 Modifier 꼬리, roblox/03 프롤로그의 `RobloxModule`, docs/README의 `New` | 메인 대조 | 고침 |
| `H-946` | 옛 `D` 표기 잔여(InstanceChild 주석, 백엔드 계약 예제, 06-tween 링크 라벨, spec 출력 줄) | 메인 대조 | 고침 |
| `H-947` | 소스 주석 — `Dispatch/init`·`Bookkeeping`이 함수들이 Dispatch 표에 있다고 서술, `Observer`가 `level 2`로 던진다고 서술, `Tween.luau`가 브랜드 스캔 자리를 옛 파일로 서술, quad-types `Marker` 주석의 `toTween` 예(없는 항목) | 메인 대조 | 고침(`d1f16ace`). **[2026-11-10 정정]** 원 보고서(C9)를 되찾아 보니 메인이 "맞아 그대로"라 판정한 자리 몇은 감사자가 다른 것을 지적했었다 — `Bookkeeping` 429 "public six"(지금 다섯), `Effect` 18(가드가 `_assertBindable`로 이동), `Observer` 29-31(게이트는 Subscribe 둘에만), `RefPrePass`·`PreRef`·`PostRef` 머리(Modifier 필드의 PreRef는 지금 생성 시점 `Quad0057`), `Slot/init` 14(`_recompute`), `Tween.luau` 15·25(설치 반환 여섯, `Wrapped`는 같은 셋이면 self), Handler 290(밴드 상수 원천). 소스 주석이라 진행 중인 opus 코드 감사 뒤에 메인이 대조해 고친다 |
| `H-948` | `ui-shorthand-plan.md`가 관리 자식 이름을 `_quad_corner`로 서술 — 실제는 `_quad_round` | 메인 대조 | 고침. **[2026-11-10 정정]** 같은 항목(C12)의 slot-plan 902(`Insert`는 Slot에 없다)·architecture 494(`0123`은 4.0.0에서 `Quad0018`로 합쳐짐)도 감사자 지적이 맞았다 — 아래 `H-956` |
| `H-949` | 타입 게이트 고정물에 Ref 마커·뷰와 옵셔널 자리 마커의 음성 줄이 없다 | — | `quad-roblox-types/test/surface/cases.luau`에 일곱 NEG·다섯 OK 추가(NEG 34/34) |
| `H-950` | docs/README의 "스니펫은 실제로 실행하고 타입 검사한다"는 상시 게이트가 없는데 현재형 | 메인 대조 | 문장을 사실대로("쓸 때 해 본다, 상시 검사는 아직 없다"); 게이트 시제품은 사용자 지시로 서브에이전트가 만드는 중 |
| `H-951` | `luau-test/done/23`이 버전 리터럴에 묶여 있었다 | 메인 실측 | 사용자 동의로 버전 무관하게 고침(`3ed2eb49` 앞 묶음) |
| `H-952` | `q.Marker.toSource`에 전체형 `Source<T>` 변수를 넘기면 T 추론이 실패한다(`toState`·`toRef*`는 통과) | 메인 실측(1.70.1) | 레퍼런스 core/03 캐비엇과 8.41 근처 메모만. 타입 모양을 바꾸는 처방은 §4 Q198 |
| `H-953` | 시작하기 14의 `:Single` 예제와 "`<<string, nil>>`을 적으면 된다" 서술이 1.70.1에서 통과하지 않는다 — `state: Item? \| StateMarker<Item?>`의 `Item?` 팔이 전체형 Source 자체를 `Item`으로 잡는다. `:Get(1).LayoutOrder`도 원소 유니언이라 막힌다 | 메인 실측(명시 인스턴스화·반환 주석 모두 실패) | 문서는 아직 그대로 — 시그니처 결정(§4 Q197)에 따라 함께 고친다 |
| `H-954` | `Quad0055` 메시지 꼬리가 `:As(name)`을 우회로로 안내하지만 그것도 같은 등록을 요구한다(Q195) | 메인 대조 | 사용자 결정(2026-11-09 *"문구 고치는것 동의. 합칠 필요는 없는것 같아"*) — 꼬리만 고침 |
| `H-955` | `q.Elem`·`Modifier`·`Spread`·`Mapper` 클래스 단계가 둘째 인자를 조용히 버린다(Q196) | 메인 대조 | 사용자 결정(2026-11-09 *"Elem 쪽은 공유하여 사용 동의"*) — `Quad0281` 공유(`-- error-code: shared`), 넷 모두에 같은 검사 |

| `H-956` | 남은 정리 — slot-plan 902 `Insert`, architecture 494 `0123`, 레퍼런스 00-index에 `q.BrandPredicates`·`q.Protocols.DispatchHint` 행 없음, roblox/01-install이 `quad_roblox_types`를 언급하지 않음 | 감사자 보고(C8·C12), 메인 대조 | 고침(2026-11-10) |
| `H-957` | 테스트 공백 — 살아 있는 에러 번호 208개 중 스펙에 번호로 나오는 것 70개(4.0.0부터 번호 대응이 계약이라 가장 큰 공백), mock으로 밟을 수 있는데 안 밟는 번호 열(0012·0024·0045·0134·0157·0159·0161·0190·0213·0229), 동작 규칙 공백(`effect:Rerun` 바깥 호출, `RunInit` 전 표시, `UseProvider` 재시도, `slot:Lazy`의 State 반환, OnEvent 디스크립터의 State 교체·None, `q.debug` 진단 줄 다섯 — `expectLog`로 단언 가능) | 감사자 보고(원 보고서 "테스트 공백" 절), 메인은 셈 방법만 확인 | 미착수 — 범위가 커서 사용자와 순서를 정한다 |

`CHANGELOG`의 `__quadRefAccepts` 이름 변경 줄은 사용자 결정으로 뺐다(아래 §3).

## §1′ opus 코드 감사 (2026-11-10, 4.0.0 `0ce59408` ~ `42a1408a`)

사용자 요청(*"지금 변경이 꽤나 되어서, 한번 opus 로 코드 감사를 돌리고"*)으로 opus 하나가 코드 변경만 봤다. 런타임 결함은 찾지 못했고(사본별 단계·`rawReplace` 순서·타입 표면·킷의 마커 호출 122곳 확인), 발견 넷은 모두 낮은 심각도 — 메인이 각각 대조했다.

| 번호 | 무엇 | 확인 | 처리 |
|---|---|---|---|
| `H-958` | `SourceMarker`의 불변성(f88acf90의 핵심)을 지키는 음성 줄이 없다 — 팬텀을 `read`로 되돌려도 어떤 게이트도 안 깨진다 | 감사자 재현 | 게이트 고정물에 NEG 둘·OK 둘(더 좁은 Source, 옵셔널 자리; NEG 36/36) |
| `H-959` | `q.Marker.*` 다섯의 blame 줄을 보는 스펙이 없다(전부 `pcall(f, bad)` 꼴) | 감사자 재현 | `spec.state`에 다섯 모두 `assertBlamesUser` 절 |
| `H-960` | `scripts/release-assets.py`의 `CLOSURE`에 `quad_roblox_types`가 없어 모델 누락 검사가 그 패키지를 안 본다 | 메인 대조 | `CLOSURE`에 더함 → **[2026-11-10 사용자 결정]** 최상위 노출도(*"roblox_types도 노출해줘"*) — `DIRECT`에 더하고 CHANGELOG Added. 실제 모델 확인은 4.1.0 게시 뒤 `release-assets.py --check` 때. 독스트링의 킷 파일 조건은 그대로 |
| `H-961` | `rawReplace` 수정의 스펙이 공개 `Replace` 한 경로만 덮는다(`Extract(i, new)`·`:List` 재조정 교체·마운트 전 분기) | 메인 실측 | `Extract` 경로 회귀를 써 봤으나 수정 줄을 지운 사본에서도 통과해 판별력이 없어 넣지 않았다 — 그 경로에선 남은 관찰자가 관측 가능한 해를 내지 않았다. 나머지 둘은 미착수 |

같은 묶음에서 `H-947`의 남은 소스 주석(원 보고서 C9)을 고쳤다 — `Bookkeeping` 공개 다섯, `Effect` 가드 위치, `Observer` 게이트, `RefPrePass`·`PreRef`·`PostRef`의 거부 자리(`Quad0057`/`Quad0068`), `Dispatch/Handler` 밴드 상수 원천, `Slot/init` `_recompute`, `Tween.luau` 설치 반환·`:Wrapped`.

## §2 킷(devui·material)

원 보고서는 `session/2026-11-08-01-full-audit-reports/kits-report.md`. 사용자: *"킷은 베이스 정리 완료 이후에 작업에 들어가는게 좋겠음"*. 감사자 보고 가운데 메인이 직접 확인한 것은 다섯이다 — MenuButton이 소유자 감시를 하지 않음, Switch 취소가 값을 써 버림, `MaxLength`가 OnChange에서 다시 씀, `AssertProvider`가 아직 `4.0^.0^`, 테마 키 `"Dark"`와 `"dark"`의 어긋남. 나머지 "문서가 답을 가진" 정정과 사용자 문항 후보(시트 드래그, MaxLength 정책, CopyDialog 포커스, InputColor3 창 찾기, Snackbar 호스트, Tooltip 죽은 오버레이, Actions 순서, 아이콘 prop 통일, 순수 모듈의 `error()`, LayoutOrder/Visible, 두 킷 사이 모양 차이, KeyedSlot 사본, 머리 주석 Props 표기, README 데모 문구)는 킷 착수 때 이 절에 번호를 붙여 옮긴다 — 그 전까지는 감사자 주장이지 확인된 발견이 아니다.

**부수 효과 기록**: 킷 감사자의 자식이 Studio 싱크를 `--owner main`으로 돌려 quad-test 플레이스에 `ReplicatedStorage.kits`가 생기고 SPS `DevuiDemo`/`MaterialGallery`가 HEAD로 갱신됐다(사용자에게 보고함).

**[2026-11-10] 반영(메인 직접 — 감사자 주장을 코드와 대조해 확인한 뒤 고침, 행동 수정은 되돌리면 실패하는 스펙을 같이 넣음)**:

- `H-962` devui A1 — `MenuButton`이 연 메뉴가 단추·창이 숨거나 파괴돼도 남음. `Visibility.whenHidden` + `q.OnDestroyed`로 닫음(Combo와 같은 꼴). 스펙 `spec.menu`.
- `H-963` devui A2 — `OpenDialog`에 `Window`를 줬을 때 그 창이 숨지 않고 파괴되면 대화상자가 남고 `OpenConfirm`이 답하지 않음. `Destroying`에서 닫음. 스펙 `spec.dialog`.
- `H-964` devui A4 — `OpenColorPicker` 취소가 바뀐 게 없어도 `OnChange(original)`. 바뀌었을 때만. 스펙 `spec.colorpicker`.
- `H-965` devui A6 — `InputNum` ± 단추가 `Disabled`를 안 받음, `Combo`(검색형 포함)가 열린 동안 비활성이 돼도 고르기를 받음. 단추에 전달·고르기 거부. 스펙 `spec.combo`. InputColor3 스와치는 이미 `Disabled`면 열리지 않아(코드 확인) 손대지 않음.
- `H-966` devui A9·A10·A11·A12 — 마커 캐스트를 `q.Marker.toState`로(Menu·Tooltip·Decoration·VirtualTable·SearchList), `MenuButton`·`PopupPanel` 호스트 이름을 기본 Modifier로(작성 규칙 2, 스펙), `VirtualTable` `error(…, 3)` → `Util.fail`, Tooltip 에러 머리를 공개 이름 `Devui.Tooltip`으로.
- `H-967` devui A14·A16·A17·A18 문서 — README 알려진 한계에서 이미 고친 것(가장자리 보정·메뉴바 호버 전환) 지움, 옛 `require` 예제에 `/src)(q)`, 체크리스트 관측 칸을 이번 Studio 실측으로 날짜와 함께(1·2·8·9), "어디서" 칸 오기, FieldModifier 목록, 소스 주석(init "one door", "0 until the first release", setup module, 없는 `Devui.Pointer`, MenuToggle 고아 문단, 중복 줄, "the the", "starting at Min or 0").
- `H-968` 두 킷 CHANGELOG `[4.0.0]` 사실 정정(A15·B18) — `AssertProvider` 패턴, "게시 전"과 레포 상대 require, devui의 `TitleBgCollapsed` 제거 줄(게시본에 있음 — 취소선 + 정정). 줄 끝 `[2026-11-10 정정]`.
- `H-969` material B2·B3·B4·B7 — Switch 취소는 아무것도 안 씀, TextField 프로그램 값 메아리에 `OnChange` 안 부름(잘라 되쓰기 자체는 B3 정책 문항으로 남음), ColorPicker `Disabled`를 채널·스와치·모드 전환까지 + 덮개를 `TextButton`으로(클릭 싱크 규칙), Select·DatePicker Docked 같은 값 재선택에 `OnChange` 안 부름. 스펙 넷(되돌리면 다 실패 확인).
- `H-970` material B5·B6·B10·B12·B13·B14 — UIScale 아래 `AbsoluteSize`를 로컬 단위로(Tabs·Sheet·NavigationBar·NavigationRail·HueSlider; `Ripple`이 공개라 새 헬퍼는 안 만들고 자리마다 `Ripple.localScale`), Menu `rbxthumb://`, Variant/Size/Color `Util.fail`, `Modal.open` 인자 생략 + `read`, 마커 캐스트, IconButton TouchTarget·Tooltip.Plain Size를 기본 Modifier로. LayoutOrder·Visible prop을 Modifier로 옮기는 것은 공개 표면이라 문항.
- `H-971` material B18·B19 — 헤더·README(SetScheme 소문자, Ripple 인스턴스 셋, 아이콘 열셋, M2 예제 `(q)`, 장치 미검증 날짜, 체크리스트 행 3 순서, CHANGELOG `[Unreleased]`의 devui 복사 문구, init Contents·폼/핸들 목록, gallery `OverlayType`, Divider·List Hooks, Split·Color·Elevation·Text·Range 주석), 쓰지 않는 빌드 바인딩 53개와 `_proto`·`local _` 제거. Overlay 헤더의 "Parent 상실" 항목은 이미 맞게 고쳐져 있었음. Snackbar Destroy 시점·BottomSheet `settleToDismiss`·NavigationRail 등 B19의 "읽기 의심"은 손대지 않음.

남은 것(사용자 문항 — 대화로 올림): A3·A5·A7·A18 데모 범위, B1·B3 정책·B8·B9·B11·B14 prop·B15·B16·B17, C1~C4, DatePicker Status에서 Selected가 Disabled보다 앞서는 것.

## §2′ 문서 스니펫 검사 시제품 (2026-11-09)

원 보고서는 `session/2026-11-08-01-full-audit-reports/doc-snippet-prototype-report.md`, 시제품은 그 에이전트의 worktree(`.claude/worktrees/agent-af53f6133847979c9`, 커밋 안 함). 메인이 직접 확인한 것은 하나 — luau-lsp 1.70.1 신 솔버를 nonstrict로 돌리면 `local n = 5; n()`·`q.Elem "TextLabel" { Text = 42 }`·없는 메소드 호출 모두 진단 0이고 strict는 넷 다 잡는다. 튜토리얼(시작하기 01장)이 화면 코드를 nonstrict로 가정하므로 그 모드 그대로는 검사가 아무것도 하지 않는다. 결정 셋(표기 방식 — 펜스 정보 문자열 / 앞 줄 HTML 주석 / 무표기, 표시가 없을 때 기본 check / skip, 튜토리얼 검사 모드 — strict / 파싱·이름·실행만 / 문구만). **[2026-11-10 사용자 결정 — *"세 결정 다 의견대로 가자"*]** 펜스 정보 문자열(닫힌 어휘, doc-check 검사), 기본 check + 시그니처 꼴만 정해진 패턴으로 자동 제외(그 밖에 파싱 안 되는 무표시 블록은 실패), 튜토리얼은 파싱 + mock 실행만·how-to/레퍼런스는 strict, 음성 표기 정식화(`error=QuadNNNN`, `-- 타입 에러`), test.sh 편입, 01장 nonstrict 안내에 한 줄. 구현은 시제품 에이전트가 이어서(메인이 검토·커밋). 편입 비용은 test.sh +약 55초(보고).

**[2026-11-10] 본구현 병합**(위임 에이전트 브랜치 `50ba185e`, 병합 `57cb7471`): 블록 561개 — 검사+실행 293(전부 통과), 검사만 30, 시그니처 자동 제외 165, skip 72; test.sh 23초 중 게이트 12.6초. 규약은 `rules/doc-snippets.md`의 "문서 luau 블록은 test.sh 게이트가 검사한다" 항목. 에이전트가 낸 quad 이상 동작 후보 둘(메인 판정):

- `H-972` Quad0023(props의 nil 구멍)이 사용자 줄이 아니라 `Bookkeeping.luau:253`을 위치로 단다 — 메인이 재현해 확인(`error(…, 1)`). 같은 검사가 "핸들러가 bookkeeping을 깨뜨림"도 잡는 두 뜻이라 어디를 짚을지는 문항. **[2026-11-10 사용자 결정: 사용자 줄]** `Err.errorBefore(…, SURFACE)`로(같은 경로의 Quad0022와 같은 꼴), `spec.elem` 4절 — 되돌리면 실패 확인.
- `H-973` 게임 `q`를 devui 팩토리에 넘기면 신 솔버 strict에서 `Quad & RobloxExtension` 불일치 — 이 레포 배치(킷과 quad-roblox가 `quad_types` 사본을 따로 가짐)에서만 재현, 실제 pesde 설치(사본 하나)에서 나는지는 미확인. how-to 11의 세 블록이 그 때문에 임시 skip. **[2026-11-10 메인 실측]** 같은 사본(quad-roblox의 `quad_types`·`quad_roblox_types`)으로 만든 `Quad & RobloxExtension` 매개변수엔 게임 q가 진단 없이 들어가고(대조군 `kit(5)`는 에러), 킷 사본으로 만든 같은 타입엔 *"Expected property `Fallback` of the 1st parameter of property `AssertProvider` to be exactly `<Ok, Err, A...>…` but got"* 같은 글자의 타입 — `AssertProvider`의 `self: Quad`가 `Quad`를 자기 자신에 대해 불변으로 만들어 정확한 같음을 요구하고, 서로 다른 선언에서 온 제네릭 함수는 글자가 같아도 같다고 판정되지 않는다. 사용자 진단(*"제네릭 … 공변/불변성으로 하한 상한 찾다가 터지는거거든"*, 최소 재현 `const t: <S>(S&S)->S = (nil :: any) :: (<S>(S&S)->S)`)과 맞는다; 사본이 하나면 같은 선언이라 안 터진다. 사용자 제안: *"타입은 무검사에 런타임 검사가 더 맞을수도"* → 이어서 *"q자체를 마커로 두는식으로 가는건 어때?"* — **[2026-11-10 결정·반영]** `QuadTypes.QuadMarker`(`read __quadModule: true`, 모듈 런타임 필드도), 킷 둘 진입을 마커 + 브랜드 런타임 검사로, how-to 11 임시 skip 해제(:20은 실행 심이 킷 모듈의 엔진 전역을 못 줘 `no-run`), 게이트 고정물 OK 1·NEG 2, 킷 스펙(비 q 거부·호출 줄). 정본 `research/kit-packaging-plan.md` 4.5절 끝 문단.

어휘 제안 둘(파일 넘는 이어 붙이기·대안 블록 건너뛰기)은 **[2026-11-10 사용자: 보류]**.

에이전트 미완(그대로 남김): no-run 25개 중 시작하기 18개는 장 사이 상태 때문(어휘 제안 1), `reference/roblox/02-elem.md` 넷의 `index nil with 'Parent'` 원인 미확인, 자동 skip의 줄 단위 검토 안 함, how-to 07:24 `script.Parent` strict 꼴은 문서 판단.

## §3 사용자 결정 (2026-11-08)

- **quad-base 사본 둘 + quad-roblox 하나 구성을 지원한다** — 사용자: *"원래 구조 자체가 그런 식으로 구현하도록 만드니까"*. → `H-941`.
- **`__quad*` 필드는 외부 계약이 아니다** — 사용자: *"__ 부분은 애초에 우리가 문서에 실어두지도 않았음. 내부 계약이고 변경될 수 있는거라 바꾸세요 할 이유도 없다고 생각해. 외부 계약이 아니야"*. → CHANGELOG에서 이름 변경 안내 줄을 뺐고, 레퍼런스 00-index 안정성 절에 "`__quad`로 시작하는 필드는 공개 표면이 아니다" 한 줄.
- **`q.Elem` 둘째 인자 오용도 막는다** — 사용자: *"새 번호로 막기 동의"*. 다만 번호를 새로 받을지 기존 `Quad0281`을 공유할지는 2026-11-04 "번호는 실수 단위" 규칙과 걸려 §4 Q196으로 다시 묻는다.
- **docs/README의 스니펫 검사 주장** — 사용자: *"서브에이전트로 시켜봐도 될것 같음"*. 시제품을 서브에이전트에 맡겼고, 표기 규약은 결과를 보고 사용자가 정한다.
- **`luau-test/done/23`은 버전 무관하게** — 동의, `H-951`.

## §4 문항

**Q195 — `Quad0055`의 꼬리 문구.** **[2026-11-09 닫힘 — 꼬리만 고침, 합치지 않음, `H-954`]** `mod:As<Class>()`(검사형 캐스트) 클로저는 대상 클래스가 이 모듈에 등록돼 있지 않으면 `Quad0055 … (or use :As(name) for an unchecked cast)`를 던진다. 그런데 꼬리가 권하는 `:As(name)`도 같은 등록을 확인해서, 등록이 없으면 `Quad0052`로 같은 문장(꼬리만 없는)을 던진다. 그러니 꼬리의 안내는 지금 사용자를 다른 막다른 길로 보낸다. 이건 문서 쪽엔 이미 적혀 있다(round13 Q90). 갈래는 둘이다. 하나는 메시지 꼬리만 고치는 것이다 — 4.0.0 계약은 "실수 → 번호" 대응이지 메시지 문장이 아니므로 호환이 깨지지 않는다. 다른 하나는 "등록되지 않은 클래스로 캐스트"를 같은 실수로 보고 0055를 0052로 합치는 것이다 — 11-04 규칙에 더 맞는 모양이지만, 4.0.0 뒤의 번호 대응 변경이라 BREAKING이다. 메인 의견은 꼬리만 고치는 쪽이다(두 경로가 실제로 다른 진입점이고, 번호를 옮길 이득이 BREAKING 비용보다 작다).

**Q196 — `q.Elem` 둘째 인자 검사의 번호.** **[2026-11-09 닫힘 — `Quad0281` 공유, `H-955`]** 사용자는 새 번호로 막는 데 동의했다. 그런데 `Surface/Runtime.luau`에는 이미 `Quad0281 {fn}: each stage takes one argument`가 있고, 이건 디스크립터 단계(OnChange·OnEvent·Out의 이름 단계)가 인자를 둘 받을 때 던진다. `q.Elem "Frame" (props, extra)`처럼 클래스 단계 뒤 호출에 둘째 인자를 주는 것도 "단계 하나에 인자를 둘 넘겼다"는 같은 실수로 볼 수 있다. 11-04 규칙("이미 있는 규칙을 다른 경로에서 어기면 그 번호를 쓰고 `-- error-code: shared`")을 따르면 새 번호가 아니라 `Quad0281` 공유가 맞는 모양이다. 갈래는 셋이다 — `Quad0281`을 공유한다(메시지는 그 자리에 맞게), 새 번호를 받는다(사용자 원래 동의대로 — 두 자리를 다른 실수로 보는 것), 또는 Elem·Modifier·Spread·Mapper 넷을 같이 묶어 한 번호로 두되 0281과 가른다. 메인 의견은 `Quad0281` 공유다.

**Q197 — `slot:Single`의 `state` 시그니처.** **[2026-11-10 사용자 결정 — `StateMarker<Item?>`만 받게 좁히되 4.x 계약은 지키고 5.0.0에서]** 사용자: *"state를 StateMarker<Item?>만 받게 좁히는 쪽 -> 동의함. 만일 일반 값을 넣고싶다 함은 Source(Item) 을 물리는데에도 문제가 없는것 같음. 다만 4.0.0 에서 계약을 깨는건 애매한것 같기도 하고, 약속을 했던 부분이라서. 나중에 변경이 쌓이면 5.0.0 으로 배포하는게 나을 수도 있겠긴함."* → 루트 `ROADMAP.md` 백로그의 "다음 메이저(5.0.0)로 미룬 변경" 항목. 4.x 동안은 문서의 우회 꼴로 쓴다. `H-953`. 지금 `state: Item? | StateMarker<Item?>`라 전체형 `Source<string?>`을 넘기면 첫 팔 `Item?`이 Source 자체를 `Item`으로 잡고, 콜백의 `ctx.Item`과 맞지 않아 추론이 무너진다. 명시 인스턴스화(`:Single<<string, nil>>`)로도 안 풀린다(1.70.1). `:List`의 `data: { Item } | StateMarker<{ Item }>`는 Source가 배열 모양이 아니어서 이 문제가 없다. `Alternative`·`asState<T>`와 같은 "T가 Source에 묶이는" 부류다. 갈래는, 맨 값 팔을 빼고 `StateMarker<Item?>`만 받는 것(런타임 `Slot_mt.Single`은 맨 값도 받으므로 동작은 그대로이고, 타입에서만 맨 값 호출이 막힌다 — 타입 쪽 BREAKING), 오버로드로 가르는 것(8.19가 신 솔버에서 제네릭 팔을 못 고른다고 실측했다), 또는 시그니처는 두고 문서만 "`state` 인자를 `q.Marker`… 꼴로" 우회를 싣는 것이다. 메인은 아직 의견을 정하지 않았다 — 맨 값 팔을 쓰는 호출이 킷·문서에 얼마나 있는지부터 세어 보고 다시 올리겠다.

**[2026-11-10 메인 실측 — luau-lsp 1.70.1, 프로브는 시그니처를 함수 값으로 흉내 낸 것]** 세 겹이 섞여 있었다.
첫째, **`:List`·`:Single` 공통** — 주석 없는 인라인 `updateFn`은 기대 타입으로 `ctx`가 정해지지 않고 몸통 쓰임새에서 추론되며, 첫 `return nil`이 반환 팩을 `nil`로 굳힌다. 실제 `:List`도 무주석 꼴은 전부 실패했다(조기 `return nil`, `if` 식 한 번 반환, `Prev` 먼저, nil 없는 꼴 모두). 킷은 처음부터 `function(ctx: XCtx): (any, UD?)`로 주석해서 이 문제를 안 밟는다.
둘째, **공통** — `ctx.Item == q.KeyGone` 비교는 `KeyGone`(테이블 브랜드)을 좁혀 주지 않아, 비교 뒤에도 `ctx.Item`이 `KeyGone | string`이다. 읽으려면 `ctx.Item :: string` 캐스트가 필요하다(레퍼런스 core/06의 처방이 이것).
셋째, **`:Single`만** — 위 둘을 다 지켜도(`ctx: SlotCtx<string, nil, Instance>`, 반환 `(any, nil)`, 캐스트) 지금 시그니처는 전체형 `Source<string?>`에서 `Item` 추론이 실패하고 명시 인스턴스화(`:Single<<string, nil>>`)로도 안 풀린다 — 맨 값 팔 `Item?`이 Source 자체를 잡는다. 같은 레시피에서 `state: StateMarker<Item?>`만 받는 시그니처는 통과하고, 음성(숫자 Source에 문자열 ctx)은 잡히며, 항등 꼴(`updateFn` 생략)도 통과한다. ~~그래서 지금 시그니처로는 매핑 `:Single`을 strict에서 쓸 방법이 state 캐스트 말고는 없다.~~ **[같은 날 정정 — 메인 실측]** 통과하는 꼴이 하나 있다: 타입 인자 명시 + **주석 없는** `ctx` + 반환 팩 주석 + `ctx.Item` 캐스트(+ `ctx.Offset`은 주석 단 지역으로). 스킬 문서(`docs/skills/quad-ui-dev/SKILL.md`)가 이미 이렇게 적고 있었고, 위 "명시 인스턴스화로도 안 풀린다"는 `ctx`에 주석을 단 조합에서만 맞다. 이 꼴은 타입 인자와 `state`의 값 타입이 맞는지는 검사하지 않는다. 레퍼런스 core/06·시작하기 14를 이 꼴로 고쳤다.
맨 값 사용: 킷 0곳, 소스는 내부 래퍼 한 곳(`Slot/Elements.luau` — State를 넘김), 스펙 몇 줄(`nil`·`q.None`·Instance 하나), 문서 0곳. 맨 값 `:Single`은 사실상 `:Add` 한 번과 같아 쓸 이유가 드물다.

**Q198 — `q.Marker.toSource`에 전체형 Source.** `H-952`. 마커 타입 prop에서 꺼낼 때는 문제없고, 이미 Source를 쥐고 있으면 변환할 이유가 없어 실사용 영향은 작다. 문서 캐비엇만 두고 닫을지, `toSource`의 타입 모양을 손볼지를 묻는다. 메인 의견은 캐비엇만이다(실제로 관측된 피해가 없고 원인을 좁히지도 않았다).
