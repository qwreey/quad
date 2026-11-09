# post-implementation review — round16 (2026-11-08~09 전체 감사)

**[2026-11-08 신설 — 사용자 요청]** Ref 마커 정리(`64b3d306`) 뒤 사용자가 *"이 정도 왔으면 전체 범위에 대해서 감사를 한번 돌아봐야하지 않을까"*라고 해서 돌린 전체 감사의 원장이다. 감사자는 둘 — base/roblox(quad-base·quad-roblox·quad-types·quad-roblox-types·문서) 하나, 킷(devui·material) 하나. 각자 fable이고 자식은 opus만 띄웠으며 둘 다 보고만 했다(수정은 메인). 킷은 이번이 첫 감사였다.

**⚠️ 읽는 법 — 사용자 경고 그대로**: *"서브에이전트는 내가 한 말을 하는게 아니라서, 그쪽 서브에이전트가 하는 말을 과신하지 않게 조심하면 좋겠어. quad가 이전에 서브에이전트가 제안한 것을 사용자 말로 알고 적용하여 나중에 전부 문제가 생겨 걷어낸 적 있거든."* 그래서 이 원장은 **감사자가 주장한 것**, **메인이 직접 재현·대조한 것**, **사용자가 결정한 것**을 칸으로 가른다. 감사자 제안 중 새 이름·필드·번호·메커니즘은 §4 문항으로만 올라가 있고 결정이 아니다.

발견 번호는 `H-940`부터, 문항은 `Q195`부터.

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
| `H-947` | 소스 주석 — `Dispatch/init`·`Bookkeeping`이 함수들이 Dispatch 표에 있다고 서술, `Observer`가 `level 2`로 던진다고 서술, `Tween.luau`가 브랜드 스캔 자리를 옛 파일로 서술, quad-types `Marker` 주석의 `toTween` 예(없는 항목) | 메인 대조(감사자가 함께 든 Effect·RefPrePass/PreRef/PostRef 머리·`Slot/init` 14는 지금 코드와 맞아 그대로) | 고침 |
| `H-948` | `ui-shorthand-plan.md`가 관리 자식 이름을 `_quad_corner`로 서술 — 실제는 `_quad_round` | 메인 대조(감사자가 같이 든 slot-plan 902·architecture 494는 맞아 그대로) | 고침 |
| `H-949` | 타입 게이트 고정물에 Ref 마커·뷰와 옵셔널 자리 마커의 음성 줄이 없다 | — | `quad-roblox-types/test/surface/cases.luau`에 일곱 NEG·다섯 OK 추가(NEG 34/34) |
| `H-950` | docs/README의 "스니펫은 실제로 실행하고 타입 검사한다"는 상시 게이트가 없는데 현재형 | 메인 대조 | 문장을 사실대로("쓸 때 해 본다, 상시 검사는 아직 없다"); 게이트 시제품은 사용자 지시로 서브에이전트가 만드는 중 |
| `H-951` | `luau-test/done/23`이 버전 리터럴에 묶여 있었다 | 메인 실측 | 사용자 동의로 버전 무관하게 고침(`3ed2eb49` 앞 묶음) |
| `H-952` | `q.Marker.toSource`에 전체형 `Source<T>` 변수를 넘기면 T 추론이 실패한다(`toState`·`toRef*`는 통과) | 메인 실측(1.70.1) | 레퍼런스 core/03 캐비엇과 8.41 근처 메모만. 타입 모양을 바꾸는 처방은 §4 Q198 |
| `H-953` | 시작하기 14의 `:Single` 예제와 "`<<string, nil>>`을 적으면 된다" 서술이 1.70.1에서 통과하지 않는다 — `state: Item? \| StateMarker<Item?>`의 `Item?` 팔이 전체형 Source 자체를 `Item`으로 잡는다. `:Get(1).LayoutOrder`도 원소 유니언이라 막힌다 | 메인 실측(명시 인스턴스화·반환 주석 모두 실패) | 문서는 아직 그대로 — 시그니처 결정(§4 Q197)에 따라 함께 고친다 |
| `H-954` | `Quad0055` 메시지 꼬리가 `:As(name)`을 우회로로 안내하지만 그것도 같은 등록을 요구한다(Q195) | 메인 대조 | 사용자 결정(2026-11-09 *"문구 고치는것 동의. 합칠 필요는 없는것 같아"*) — 꼬리만 고침 |
| `H-955` | `q.Elem`·`Modifier`·`Spread`·`Mapper` 클래스 단계가 둘째 인자를 조용히 버린다(Q196) | 메인 대조 | 사용자 결정(2026-11-09 *"Elem 쪽은 공유하여 사용 동의"*) — `Quad0281` 공유(`-- error-code: shared`), 넷 모두에 같은 검사 |

`CHANGELOG`의 `__quadRefAccepts` 이름 변경 줄은 사용자 결정으로 뺐다(아래 §3).

## §2 킷(devui·material)

사용자: *"킷은 베이스 정리 완료 이후에 작업에 들어가는게 좋겠음"*. 감사자 보고 가운데 메인이 직접 확인한 것은 다섯이다 — MenuButton이 소유자 감시를 하지 않음, Switch 취소가 값을 써 버림, `MaxLength`가 OnChange에서 다시 씀, `AssertProvider`가 아직 `4.0^.0^`, 테마 키 `"Dark"`와 `"dark"`의 어긋남. 나머지 "문서가 답을 가진" 정정과 사용자 문항 후보(시트 드래그, MaxLength 정책, CopyDialog 포커스, InputColor3 창 찾기, Snackbar 호스트, Tooltip 죽은 오버레이, Actions 순서, 아이콘 prop 통일, 순수 모듈의 `error()`, LayoutOrder/Visible, 두 킷 사이 모양 차이, KeyedSlot 사본, 머리 주석 Props 표기, README 데모 문구)는 킷 착수 때 이 절에 번호를 붙여 옮긴다 — 그 전까지는 감사자 주장이지 확인된 발견이 아니다.

**부수 효과 기록**: 킷 감사자의 자식이 Studio 싱크를 `--owner main`으로 돌려 quad-test 플레이스에 `ReplicatedStorage.kits`가 생기고 SPS `DevuiDemo`/`MaterialGallery`가 HEAD로 갱신됐다(사용자에게 보고함).

## §3 사용자 결정 (2026-11-08)

- **quad-base 사본 둘 + quad-roblox 하나 구성을 지원한다** — 사용자: *"원래 구조 자체가 그런 식으로 구현하도록 만드니까"*. → `H-941`.
- **`__quad*` 필드는 외부 계약이 아니다** — 사용자: *"__ 부분은 애초에 우리가 문서에 실어두지도 않았음. 내부 계약이고 변경될 수 있는거라 바꾸세요 할 이유도 없다고 생각해. 외부 계약이 아니야"*. → CHANGELOG에서 이름 변경 안내 줄을 뺐고, 레퍼런스 00-index 안정성 절에 "`__quad`로 시작하는 필드는 공개 표면이 아니다" 한 줄.
- **`q.Elem` 둘째 인자 오용도 막는다** — 사용자: *"새 번호로 막기 동의"*. 다만 번호를 새로 받을지 기존 `Quad0281`을 공유할지는 2026-11-04 "번호는 실수 단위" 규칙과 걸려 §4 Q196으로 다시 묻는다.
- **docs/README의 스니펫 검사 주장** — 사용자: *"서브에이전트로 시켜봐도 될것 같음"*. 시제품을 서브에이전트에 맡겼고, 표기 규약은 결과를 보고 사용자가 정한다.
- **`luau-test/done/23`은 버전 무관하게** — 동의, `H-951`.

## §4 문항

**Q195 — `Quad0055`의 꼬리 문구.** **[2026-11-09 닫힘 — 꼬리만 고침, 합치지 않음, `H-954`]** `mod:As<Class>()`(검사형 캐스트) 클로저는 대상 클래스가 이 모듈에 등록돼 있지 않으면 `Quad0055 … (or use :As(name) for an unchecked cast)`를 던진다. 그런데 꼬리가 권하는 `:As(name)`도 같은 등록을 확인해서, 등록이 없으면 `Quad0052`로 같은 문장(꼬리만 없는)을 던진다. 그러니 꼬리의 안내는 지금 사용자를 다른 막다른 길로 보낸다. 이건 문서 쪽엔 이미 적혀 있다(round13 Q90). 갈래는 둘이다. 하나는 메시지 꼬리만 고치는 것이다 — 4.0.0 계약은 "실수 → 번호" 대응이지 메시지 문장이 아니므로 호환이 깨지지 않는다. 다른 하나는 "등록되지 않은 클래스로 캐스트"를 같은 실수로 보고 0055를 0052로 합치는 것이다 — 11-04 규칙에 더 맞는 모양이지만, 4.0.0 뒤의 번호 대응 변경이라 BREAKING이다. 메인 의견은 꼬리만 고치는 쪽이다(두 경로가 실제로 다른 진입점이고, 번호를 옮길 이득이 BREAKING 비용보다 작다).

**Q196 — `q.Elem` 둘째 인자 검사의 번호.** **[2026-11-09 닫힘 — `Quad0281` 공유, `H-955`]** 사용자는 새 번호로 막는 데 동의했다. 그런데 `Surface/Runtime.luau`에는 이미 `Quad0281 {fn}: each stage takes one argument`가 있고, 이건 디스크립터 단계(OnChange·OnEvent·Out의 이름 단계)가 인자를 둘 받을 때 던진다. `q.Elem "Frame" (props, extra)`처럼 클래스 단계 뒤 호출에 둘째 인자를 주는 것도 "단계 하나에 인자를 둘 넘겼다"는 같은 실수로 볼 수 있다. 11-04 규칙("이미 있는 규칙을 다른 경로에서 어기면 그 번호를 쓰고 `-- error-code: shared`")을 따르면 새 번호가 아니라 `Quad0281` 공유가 맞는 모양이다. 갈래는 셋이다 — `Quad0281`을 공유한다(메시지는 그 자리에 맞게), 새 번호를 받는다(사용자 원래 동의대로 — 두 자리를 다른 실수로 보는 것), 또는 Elem·Modifier·Spread·Mapper 넷을 같이 묶어 한 번호로 두되 0281과 가른다. 메인 의견은 `Quad0281` 공유다.

**Q197 — `slot:Single`의 `state` 시그니처.** **[2026-11-09 사용자 검토 중]** `H-953`. 지금 `state: Item? | StateMarker<Item?>`라 전체형 `Source<string?>`을 넘기면 첫 팔 `Item?`이 Source 자체를 `Item`으로 잡고, 콜백의 `ctx.Item`과 맞지 않아 추론이 무너진다. 명시 인스턴스화(`:Single<<string, nil>>`)로도 안 풀린다(1.70.1). `:List`의 `data: { Item } | StateMarker<{ Item }>`는 Source가 배열 모양이 아니어서 이 문제가 없다. `Alternative`·`asState<T>`와 같은 "T가 Source에 묶이는" 부류다. 갈래는, 맨 값 팔을 빼고 `StateMarker<Item?>`만 받는 것(런타임 `Slot_mt.Single`은 맨 값도 받으므로 동작은 그대로이고, 타입에서만 맨 값 호출이 막힌다 — 타입 쪽 BREAKING), 오버로드로 가르는 것(8.19가 신 솔버에서 제네릭 팔을 못 고른다고 실측했다), 또는 시그니처는 두고 문서만 "`state` 인자를 `q.Marker`… 꼴로" 우회를 싣는 것이다. 메인은 아직 의견을 정하지 않았다 — 맨 값 팔을 쓰는 호출이 킷·문서에 얼마나 있는지부터 세어 보고 다시 올리겠다.

**Q198 — `q.Marker.toSource`에 전체형 Source.** `H-952`. 마커 타입 prop에서 꺼낼 때는 문제없고, 이미 Source를 쥐고 있으면 변환할 이유가 없어 실사용 영향은 작다. 문서 캐비엇만 두고 닫을지, `toSource`의 타입 모양을 손볼지를 묻는다. 메인 의견은 캐비엇만이다(실제로 관측된 피해가 없고 원인을 좁히지도 않았다).
