---
format: 1
title: Tag — array-part 값 객체, 참조 카운트는 base / 엔진 호출은 주입 op
description: Tag는 children 배열 자리의 immutable 값(Added/Removed clone 체이닝, for-in 순회)이고 TagHandler가 이름별 참조 카운트로 주입 op addTag/removeTag를 부른다; 밖에서 붙인 태그는 세지 않는다.
keywords: [CollectionService, reference counting, tag toggle, 상호배타 스타일 상태]
status: active
---
# Tag — array-part 값 객체, 참조 카운트는 base / 엔진 호출은 주입 op

> **[2026-09-27 표기 배너 — round13 E39 발견 `H-776`]** 이름 순회 `tag:Names()`는 **[2026-09-15 공개 표면 (26) 사용자 결정]**으로 제거되고 `__iter`(`for name in tag do`)가 대신한다(`quad-base/src/Tag.luau` 182~185, 헤더 주석 "was `tag:Names()`"). 이 문서 본문의 `tag:Names()`(52행 등)는 그 전 이름이다 — 배너가 없어 현재형으로 읽혔던 유일한 개명.

> **✅ [2026-08-13 열네 번째 세션] 하강 diff 재디스패치 반영 + 패키지
> 재배치 완료.** 이전 ⚠️ 배너가 예고하던 교체가 끝났음: (1) 클로저가 받는
> 값의 **타입이 계약으로 보장**되어 `isTag(hintValue)` 방어 가드가
> 불필요해졌고 깜빡임 방지가 **깊은 체인에서도 유지**됨
> (`base/dispatch-core-plan.md` "Dispatch 체인" 절), (2) **참조 카운트
> 알고리즘 전체가 quad-base 소속**이 되고 `addTag`/`removeTag` op만
> 백엔드가 주입(아래 "패키지 배치" 절). 옛 모델 원문은
> `archive/dispatch-hintvalue-model-reversed.md`.

**상태**: base — 값 모양/이름은 확정. 2026-08-08 세 번째 세션에서 값
모양을 전면 재설계(구 모델은 `archive/tag-hash-key-model-reversed.md`에
원문·역전 이유 보존). 2026-08-12 열한 번째 세션에 `TagHandler`의
`process`/`retract` 메커니즘을 참조 카운트 기반으로 전면 정정(옛 버전은
`archive/retract-always-fires-reversed.md`). 2026-08-12 열다섯 번째
세션에 `Added`/`Removed`를 단일 이름에서 `string | {string}`으로
정정(아래 값 모양 절). **[2026-08-13 열네 번째 세션] 재디스패치 모델
(0-A)과 패키지 배치까지 반영 완료 — 이 문서에 남은 열린 질문은 이름
자체(용어 정리 대기열)뿐.**

## 왜 재설계됐나

구 모델(`[Tag "Name"] = boolean`, 태그 하나당 해시 파트 키 하나)은 상호
배타적인 스타일 상태(`btn1`/`btn2`/`btn3`류, 실사용에서 20개까지도 가능)를
표현하려면 태그 이름 개수만큼 키를 각각 갱신해야 해서 끔찍함, 스타일
조합(여러 태그를 합쳐 쓰는 것)도 구조적으로 안 됨 — 상세 경위는
`archive/tag-hash-key-model-reversed.md`.

## 값 모양 — `Modifier`와 같은 immutable clone 체이닝

**⭐ [2026-09-07 사용자 결정 — 이름 자리 통일] 생성자·`Added`·`Removed`의 이름 자리는 전부
`names = string | Tag | { names }`다** — 문자열, 다른 Tag(그 집합 전부), 그 둘의 plain 리스트(중첩
허용). `Tag(a, "x", { "y", b })`처럼 처음부터 다른 Tag에서 가져와 잡을 수 있다. 사용자 원문(회신,
`archive/surveys/2026-09-07-source-layout-plan.md` 3절 (b) 권고 채택): *"권고대로, flattenInto 와 타입을 고치면
되므로, 비용도 크지 않은편"*, 발단은 *"Tag() 로 초기 부터 잡는게 유리한데 … flattenInto 를 약간
건들고 타입이 변경되어야하는것 아닌지?"*. 이로써 `H-389`(생성자는 `...string`)와 `H-380`의 "Tag는
리스트가 아니다" 거부는 **되돌려졌고**, 나머지(`Source`/`AttrKey`/해시 테이블/nil 구멍 거부,
모양을 이름 짓는 메시지)는 그대로다. `Tag.Merged`는 Tag만 받는 엄격형으로 남는다(`Tag(a, b)`와
결과 같음 — 공개 이름 제거는 결정 대상이라 두지 않았다). **UB(round3 §9 Q28, 사용자 결정 2026-09-07 (a)):** 이름
리스트가 자기 자신을 품으면(`t[1] = t`) 재귀가 스택을 넘칠 때까지 내려가 VM 에러가 나고 blame은 quad 내부다 —
가드를 두지 않는다. 사용자: *"스택 오버는 다른 곳에서도 방어 안 했음. 정직히 UB 로 두고 안 고쳐도 되는 부분"*.
**[2026-10-06 round14 Q176 (a) — 사용자 *"권고대로"*]** 2026-09-16 hunt F가 이 결정을 대조하지 않고 넣었던
깊이 64 가드(`Quad0201`)는 걷혔고 `Quad0201`은 퇴역했다(번호 재사용 금지) — 재귀 고리엔 한도를 두지 않는다는
Q172 원칙과 같은 선.
정직한 중첩은 1만 단까지 정상. 타입은 quad-types `TagNames = string |
{ read [number]: TagNames } | TagMarker`(리스트 인덱서가 `read`인 이유와 해시 테이블이 타입을
통과하는 한계는 그 선언의 주석). 아래 블록의 `string | {string}`은 옛 표기다.

```
Tag(...names)                           -- 생성자, 가변인자. Tag() 빈 값도 유효
tag:Added(names): Tag                   -- clone 후 이름(들) 추가, 원본 안 건드림
tag:Removed(names): Tag                 -- clone 후 이름(들) 제거 — 검증은 Added와 동일(H-344)
tag:Contains(...names): boolean -- 멤버십 확인 — 전부 있으면 true(가변인자, nil은 에러; 0개는 true — `H-468`, 사용자 Q32)
tag:Names(): iterator<string> -- 담고 있는 이름 순회(아래 "메커니즘" 절이 쓰는 것)
tag:Apply(factory): U        -- factory(self) 체이닝 설탕(Modifier와 동일 패턴). [2026-09-08 `H-497`] factory가 함수가 아니면 표면 에러(State:Apply와 대칭)
Tag.Merged(tag1, tag2, ...): Tag  -- 여러 Tag의 합집합(무손실). Modifier의
                                     Overridden(필드 단위 덮어쓰기, 손실 있음)와
                                     다른 연산이라 이름도 다름 — Overridden은
                                     "이미 계산된 걸 합침", Merged는 "집합을
                                     합침"
```

`Added`/`Removed`가 `-ed` 어미인 이유는 **`Add`/`Remove`로 쓰면 뮤테이션
API처럼 보이기 때문** — 실제로는 항상 `table.clone` 후 반환(Modifier
3번 절과 동일한 immutable 확정 이유: 형제 서브트리 오염 방지).

**[정정, 2026-08-12 열다섯 번째 세션, 같은 세션 후속 재정정] `Added`/
`Removed`는 vararg가 아니라 `string | {string}` — 단일 이름 또는
이름 배열을 받고 내부에서 `type(v) == "table"`이면 순회(flatten)해서
처리.** 처음엔 이름 여러 개를 한 clone으로 처리하려고 vararg
(`Added(name, ...)`)로 정정했으나, 사용자가 실사용 패턴을 지적하며
재검토됨 — 단순히 "번거로움" 정도가 아니라 **Lua 문법상 실제로 못 하는
경우가 생김**: `table.unpack(t)`는 그 호출식이 인자 목록의 **맨 끝(tail)
위치일 때만** 여러 값으로 펼쳐지고, 그 뒤에 다른 인자가 오면(또는 다른
`table.unpack` 호출이 뒤따르면) 첫 값 하나로 잘림 — 그래서 조건절로 여러
개의 독립된 동적 이름 테이블을 만든 뒤(`namesA`, `namesB`, ...) 그걸 한
`Added` 호출로 합쳐 넘기는 건 vararg로는 애초에 표현이 안 됨(마지막
테이블만 완전히 펼쳐지고 나머지는 각각 첫 이름만 반영됨) — 결국 호출부가
먼저 테이블 하나로 합친 뒤 `table.unpack`을 딱 한 번만 쓰거나, 아예
테이블을 그대로 넘기게 해야 함. 반면 `string | {string}`은 그 테이블을
그대로 넘기면 끝(여러 동적 테이블도 `table.move`/`table.insert`로 먼저
합치기만 하면 그대로 통과) — 호출부가
단일 이름이든 이미 조립해둔 배열이든 분기 없이 통일해서 부를 수 있고,
구현도 `table.unpack` 없이 단순 `type(v) == "table"` 분기 후 `for`
순회만 있으면 됨. **부작용 걱정 없음** — 받는 값이 전부 이미 확정된
plain string이라(핸들러 계층 값처럼 identity/생명주기가 얽힌 값이
아님) 테이블로 감싸 넘기든 아니든 의미가 완전히 동일, 오버로드가
모호해질 여지가 없음. `Tag(name1, name2, ...)` 생성자는 그대로 vararg
유지(정적 리터럴 호출 자리라 동적 조립 문제가 없음) — ~~내부적으로
`{...}`로 한 번 패킹해 `self:Added(packed)`(단일 clone, 테이블 인자
경로 재사용)를 호출하는 것으로 구현~~ **[2026-09-07 실물 정정]** 구현은 vararg 슬롯을
`select`로 하나씩 같은 `flattenInto` 문에 넣는다(`{...}` 패킹은 nil 구멍 뒤를 조용히
버려서 — 통합 리뷰 발견). 이 절 머리 배너대로 각 슬롯은 `names` 유니언 전부를 받는다.

**children 배열 슬롯(array-part)에 직접 놓임** — `Frame { Tag("selected") }`.
정적으로 여러 개 놓아도(`Frame { Tag("a"), Tag("b") }`) 각자 독립적으로
자기 태그만 추가하면 되므로 `Merged` 없이도 됨(`Merged`/`Added`/`Removed`는
"하나의 Tag 값을 프로그래밍적으로 조립"하는 용도).

**동적 토글은 `Source`/`State`로, `None` 불필요** — 상호배타 상태 전환은
`store.activeTag:Compute(function(name) return (if name:Get() == "btn1"
then Tag("selected") else nil) end)`처럼 그냥 `nil`을 리턴하면 됨. `None`
센티널은 "정적 테이블 리터럴에서 `키 = nil`이 키 없음과 구별 안 되는"
문제의 해법이지(`dispatch-core-plan.md` "`None` 센티널" 절), 이건 함수
리턴값이 동적으로 흘러가는 경우라 그 문제 자체가 없음 — `nil`을 인자로
넘기는 건 아무 문제 없음. (단, `Frame { (if cond then Tag("a") else
nil), sibling }`처럼 **정적 리터럴**에서 조건부로 Tag를 넣거나 빼고
싶은 경우엔 다른 array-part 값들과 마찬가지로 `(if cond then Tag("a")
else None)` 관용구가 여전히 유효 — 이건 nil-hole 문제라 Tag만의 특수
규칙이 아니라 `props.Modifier`/`props.Ref`와 같은 일반 array-part
관용구. **[2026-08-12 세션 후속]** 예전엔 `cond and Tag("a") or
nil`/`or None`(and/or 삼항)으로 적었으나, `Tag(...)`가 항상-truthy라
당장은 안전해도 `if-then-else` 전면 금지 규칙(`base/architecture.md`
"코드 스타일" 절)에 예외를 안 두기로 하며 여기도 통일.)

## 메커니즘 — `TagHandler`, `retract`가 이제 의미 있어짐

구 모델과 달리 **핸들러 타입이 사이클마다 바뀔 수 있음**(`Tag(...)` ↔
`nil`, 값이 `Tag`가 아니게 되면 `TagHandler.isHandlable`이 더 이상 안
맞음) — 그래서 `retract`가 실제로 필요해짐(`dispatch-core-plan.md` "확정된
디스패치 모델" 절의 일반 원칙 그대로).

**[전면 정정, 2026-08-12 열한 번째 세션] 아래는 이전 버전(단일 `relate`,
`assert(v==nil)`, "Tag(A)→Tag(B)는 retract 안 불림")을 대체함 — 그 버전은
두 가지를 놓쳤음:**

1. **반환하는 클로저는 store 재발행마다(핸들러 타입이 안 바뀌어도) 항상
   불림** — "Tag(A)→Tag(B)는 retract 안 불림"이라는 옛 서술은 틀렸음
   (`archive/retract-always-fires-reversed.md`). **[갱신, 2026-08-13
   열네 번째 세션]** 부르는 주체는 이제 `StoreBind`(지금 `StateHandler`)의 선행 `retractFrom`이
   아니라 `Dispatch.process` 자신임 — 같은 핸들러면 그 자리 클로저에 새
   값을 넘기고 곧바로 `process`를 다시 부름(`dispatch-core-plan.md`
   "Dispatch 체인" 절 (A) 분기). 호출 빈도는 그대로.
2. **서로 다른 배열 위치의 두 `Tag(...)`가 같은 이름을 겹쳐 가질 수
   있음**(`Frame { Tag("a"), Tag("a","b") }`류, 웹 `className="a a a"`와
   같은 합집합 시맨틱) — 한 위치의 diff만 보고 `RemoveTag`를 부르면 다른
   위치가 아직 그 이름을 쓰고 있어도 지워버리는 참조 카운트 버그가
   생김(사용자 지적, 2026-08-12 열한 번째 세션).

**둘 다 같은 해법으로 풀림**: `Tag`는 **immutable**이고(모든 연산이
clone을 반환) 내부에 State 같은 걸 담지도 않는 **항상 확정 상태인 말단
값**(Tween과 같은 결) — 그래서 `State<Tag>`가 진짜로 다른 내용을 내놓을
때마다 **항상 물리적으로 다른 `Tag` 객체**가 나옴. 이 사실 덕분에, 이름별로
**"지금 이 이름을 걸고 있는 위치(`k`)가 몇 개인가"를 집합으로 추적**하면
`retract`(이전 위치가 이 이름을 놓음)/`process`(그 위치가 새 이름을 걺)가
겹치는 이름/겹치는 위치 양쪽 다 자동으로 올바르게 처리됨:

**[정정, 2026-08-13 네 번째 세션] holders는 `Tag` 객체가 아니라 위치(`k`)로
키잉함.** 최초안은 `holders[Tag객체] = true`(객체 identity 기준)이었으나,
`Tag`는 immutable이라 **재사용이 자연스러운 관례**(예: `local SELECTED =
Tag("selected")`를 모듈 상수로 만들어 여러 위치에서 재사용)인데, 객체
identity로 홀더를 추적하면 같은 객체를 두 위치(`k1`, `k2`)에 걸었을 때
`tagNameMap`엔 **단일 엔트리**만 생겨 두 위치가 구분이 안 됨 — `k1`만
`retract`돼도 그 하나뿐인 엔트리가 지워져 `holders`가 비고, `k2`가 여전히
그 이름을 쓰고 있는데도 `RemoveTag`가 불려버리는 실제 참조 카운트 버그로
손 트레이싱에서 재현됨(하단 "여러 위치가 같은 이름을 겹쳐 가지는 경우"
절이 암묵적으로 "서로 다른 객체"만 가정하고 있었던 게 원인). "여러 위치가
같은 이름을 겹칠 수 있다"는 이 절의 원래 취지 자체가 **위치 기준
집합**이어야 성립하므로, 홀더를 `k`로 바꾸는 게 원 의도와도 더 맞음:

### [정정, 2026-08-13 다섯 번째 세션] `process`가 자기 retract 클로저를 반환하는 계약으로 전환되며 `kTagMap`(위치별 마지막 Tag)이 완전히 불필요해짐
— `retract`가 필요로 했던 "이 위치에 걸려 있던 Tag가
뭐였는가"는 이제 그 `process` 호출이 반환하는 클로저가 `v`를 upvalue로
직접 캡처하므로, 별도 저장소에서 다시 조회할 이유가 없음(위
`base/dispatch-core-plan.md` "핸들러 내부 상태 저장" 절 — 단발성 handoff는
클로저로 충분). **`tagNameMap`(이름별 현재 걸고 있는 위치 집합)은 여전히
필요** — 이건 서로 다른 여러 위치를 가로지르는, `process`/클로저 하나의
호출 수명을 넘어서는 누적 상태라 `Relate`가 맞는 경우:

```lua
local tagNameMap = Relate()   -- {[inst(weak)] = {[tagName]: {[k]: true}}} — 이름별 현재 걸고 있는 위치들

-- TagHandler 자신은 `.priority` 없음(직접 등록 안 됨) — 아래 "패키지 배치" 절의
-- `TagFallbackHandler = { priority = HANDLER_PRIORITY_FALLBACK, isHandlable = TagHandler.isHandlable,
-- process = TagHandler.process }`가 실제로 등록되는 얇은 래퍼(2026-08-14 열두 번째 세션 정정)
-- [정정, 2026-08-24 6라운드 손 트레이싱 `H-52`] **`type(k) == "number"` 가드 추가.**
-- 주석은 "array-part 전용"이라 말하면서 실제 판정은 값만 봤다. `RefLeafHandler`가
-- 2026-08-18에 정확히 같은 버그를 고친 전례가 있다 — 빠지면 이 FALLBACK 핸들러
-- 자신이 named 자리로 흘러온 Tag까지 오매치한다([2026-09-06 감사 정정] named
-- 자리의 Tag를 잡는 별도 가드는 없다 — 일반 no-match error가 답, ref-plan과 동형).
TagHandler.isHandlable(inst, k, v) = (type(k) == "number" and isTag(v))

function TagHandler.process(inst, k, v, index)
    -- [2026-08-24 6라운드 `H-39`] **말단 핸들러의 배열 자리 부기** — 빠져 있었다.
    -- `Tag`는 물리 리프를 하나도 기여하지 않으므로 짝을 맞춰 `0`. 없으면
    -- `Frame { Tag("card"), TextLabel { … } }`처럼 Tag를 자식보다 앞에 두는
    -- **아주 흔한 배치**가 첫 `recompute`에서 `sourceList[k]가 nil`로 죽는다
    -- (`base/dispatch-core-plan.md`의 등록 책임 절). 그룹 `Attr`와 함께
    -- "Length/Offset 비참여 카테고리"로 재정의하는 갈래도 있었으나 `bk.N`의
    -- 의미가 바뀌어 파급이 커서 기각(사용자 확정 2026-08-24).
    Dispatch.setOffsetSource(inst, k, None)
    Dispatch.setLength(inst, k, 0, inst)

    local added = {}
    for name in v:Names() do
        local holders = tagNameMap:GetStrong(inst, name)
        if not holders then
            holders = {}  -- strong map — 이 이름을 거는 위치가 하나라도 있는 동안 소유 목록도 살아있어야 함
            tagNameMap:SetStrong(inst, name, holders)
        end
        if next(holders) == nil then
            table.insert(added, name)  -- 이 이름을 처음 거는 위치일 때만 실제 호출 대상
        end
        holders[k] = true  -- 이 "위치"가 이 이름을 걺(Tag 객체가 다른 위치와 같아도 무관)
    end
    if #added > 0 then
        addTag(inst, added)   -- 한 번에 — 웹 className 일괄 갱신을 위한 배치 계약
    end
    return function(nextValue)
        -- nextValue는 nil(단순 철거)이거나 같은 핸들러가 곧 처리할 새 Tag —
        -- 타입이 계약으로 보장되므로 isTag 가드가 필요 없음(2026-08-13 열네 번째 세션).
        if v == nextValue then return end  -- Tag는 immutable이라 객체가 안 바뀌면
                                           -- 이름 집합도 절대 안 바뀜 — holders 순회 자체가 불필요한 순수 최적화
        local removed = {}
        for name in v:Names() do
            -- [정정, 2026-08-14 리뷰] 생존 이름은 **홀더 등록 자체를 유지**한다.
            -- 예전엔 홀더를 일단 빼고 removeTag 호출만 skip했는데, 그러면 곧
            -- 이어지는 process가 빈 holders를 보고 `addTag`를 **다시** 부름
            -- (엔진이 멱등이라 안 보였을 뿐, "진짜 바뀐 이름에만 호출"이라는
            -- 이 절의 설계 목표와 어긋났고 아래 서술과도 모순이었음).
            if nextValue ~= nil and nextValue:Contains(name) then continue end
            local holders = tagNameMap:GetStrong(inst, name)  -- 이미 등록됐으므로 항상 있음
            holders[k] = nil  -- 이 "위치"가 이 이름을 놓음(같은 Tag 객체를 다른 위치도 쓰고 있어도 무관)
            if next(holders) == nil then
                table.insert(removed, name)
            end
        end
        if #removed > 0 then
            removeTag(inst, removed)   -- 한 번에
        end
    end
end
```

- **`addTag`는 온전히 `process`, `removeTag`는 온전히 반환하는 클로저**
  — 서로 겹치는 diff 계산이 없음. 클로저는 이전 `Tag`(`v`, 자기 자신이
  캡처)가 걸었던 이름 중 **새 값이 더 이상 안 거는 것만** 소유 목록에서
  빼고, 그 결과 목록이 빈 이름들을 모아 `removeTag`를 **한 번** 호출함.
  생존 이름은 소유 목록을 그대로 두므로(**[정정, 2026-08-14 리뷰]** 예전엔
  일단 뺐다가 호출만 skip했는데 그러면 곧이은 `process`가 빈 목록을 보고
  `addTag`를 다시 불렀음) 뒤이은 `process`에서 `addTag` 자체가 안 불림 —
  "실제 엔진 호출은 진짜 바뀐 이름에만"이 코드 수준에서도 성립.
  `process`는 `v`가 새로 거는 이름 전부를 무조건 등록(소유 목록이
  비어있던 경우에만 실제 `addTag`) — 자기 나름의 old-vs-new diff가 전혀
  필요 없음(그 일을 클로저가 매번 정확히 해줌).
- **`Tag(A)→Tag(B)`(같은 위치, 내용만 바뀜)**: `A`를 처리했던 `process`가
  반환한 클로저가 `nextValue=B`로 먼저 불려 `A`가 걸었던 이름 중 `B`에
  없는 것만 실제로 `removeTag`, 남은 건 skip — 그 다음
  `process(inst,k,B,index)`가 `B`의 이름 전부를 등록(이미 걸려있던
  이름은 소유 목록이 안 비어 있어 `addTag` 자체가 안 불림, 소유 목록엔
  `B`의 위치가 그대로 유지).
  결과적으로 실제 `removeTag`/`addTag` 호출은 진짜 변경된 이름에만
  일어남 — 스타일 깜빡임 방지라는 원래 목적은 그대로 달성.
  **[범위 확대, 2026-08-13 열네 번째 세션] 이 깜빡임 방지는 이제 깊은
  체인에서도 성립함** — 옛 모델에선 힌트가 `retractFrom`이 지목한 한
  자리에만 전달돼서 `State<State<Tag>>`의 바깥이 재발행하면 TagHandler가
  `nil`을 받아 전량 `RemoveTag` 후 재`AddTag`했으나, 하강 diff에선 **각
  레벨이 자기 재프로세스에서 자기 값을 받으므로** 인덱스가 얼마나 깊든
  TagHandler는 진짜 `Tag` 객체를 받음(`dispatch-core-plan.md` "Dispatch
  체인" 절의 "깊은 체인에서도 힌트가 안 사라짐").
- **`Tag(A)→nil`**: `A`의 클로저가 `nextValue=nil`로만 불림(값이 `Tag`가
  아니게 돼 핸들러가 바뀌므로 `Dispatch.retractFrom` 경로) — `Contains`
  검사가 항상 거짓이 되어 `A`가 걸었던 이름 전부가 무조건 실제로 `removeTag`됨
  (다른 위치가 그 이름을 계속 쓰고 있지 않다면).
- **여러 위치가 같은 이름을 겹쳐 가지는 경우**(`Frame { Tag("a"), Tag("a","b") }`):
  두 위치가 서로 다른 `k`로 각자 독립적으로 `process`/자기 클로저를
  타지만, `tagNameMap["a"]`는 **양쪽 위치(`k`)를 모두 담는 하나의 공유
  집합** — 한쪽이 "a"를 잃어도 다른 쪽 위치가 집합에 남아있으면 실제
  `removeTag`가 안 불림. 웹 `className`처럼 손실 없는 합집합이 정확히
  나옴. **위치 기준이므로 두 위치가 물리적으로 같은 `Tag` 객체를
  재사용해도(흔한 관례) 정확히 같은 방식으로 안전 — 이게 바로 위 "정정"
  절에서 객체 identity 기준을 버린 이유.**
- **클로저가 자기 위임 대상까지 수동으로 안 쫓아가도 됨** —
  `Dispatch.retractFrom`이 체인 전체를 알아서 훑어주므로 TagHandler는
  자기 자원(위 `tagNameMap` 하나)만 정리하면 됨. 상세 메커니즘은
  `dispatch-core-plan.md` "Dispatch 체인" 절.

## 패키지 배치 — 값도 알고리즘도 quad-base, 주입되는 건 `addTag`/`removeTag` (2026-08-13 열네 번째 세션 재배치)

**[2026-09-06 fable 탐사 `H-331`]** retractor는 이름의 마지막 홀더가 빠지면 `removeTag`뿐 아니라 **빈 holders 집합도 지운다** — 동적 이름(`Tag("item-" .. id)`)이 인스턴스 수명 동안 이름당 테이블 하나씩 누적되던 것을 닫음(아래 의사코드엔 없던 한 줄).

**[2026-09-03 구현 배치 — round15/16 `H10-1`, `H-278` 관용구]** 아래 의사코드의
`TagHandler`/`TagFallbackHandler` 분리와 ROADMAP 옛 `Dispatch/Tag.luau`+`TagFallback.luau`
분할은 구현에서 **`Tag.luau`의 `Init(module)` 안에 핸들러 리터럴 하나로 인라인**됐다
(등록 소유는 값을 선언한 모듈 — `H-278`). 공개 API·계약은 이 절 그대로다.

**Tag의 값 타입/clone 체이닝 API(`Tag(...)`/`:Added`/`:Removed`/
`:Contains`/`:Apply`/`Merged`/`:Names`)가 quad-base인 건 처음부터 그대로**
(`Modifier`와 같은 층위 — 엔진 무관, 순수 데이터+연산). **[재배치,
2026-08-13 열네 번째 세션] 여기에 더해 `TagHandler`(위 참조 카운트
알고리즘 전체)도 quad-base로 옮김** — 예전엔 `CollectionService` 실제
호출이 있다는 이유로 핸들러 통째로 quad-roblox였으나, 엔진에 종속된 건
`AddTag`/`RemoveTag` 두 줄뿐이고 `tagNameMap` 참조 카운트는 순수 부기임.
웹에도 대응물이 있으므로(`className` 합집합) 그 배치대로면 **같은 참조
카운트 알고리즘을 백엔드마다 재구현**하게 됨.

```lua
addTag(inst: any, names: {string}): ()      -- 백엔드가 주입
removeTag(inst: any, names: {string}): ()
```

- **`{string}`을 받는 이유**: 호출자는 항상 quad 자신이고 넘기는 것도
  "이번 사이클에 실제로 추가/제거된 이름 집합"이라 테이블이 자연 단위임.
  vararg면 `table.unpack(t)`가 **인자 목록 tail 위치일 때만** 완전히
  펼쳐진다는 Lua 문법 제약에 걸리는데, 이건 이미 `Tag:Added`가
  vararg → `string | {string}`으로 되돌아갔던 것과 **같은 이유**(위 "값
  모양" 절). 배치 호출 자체는 테이블로도 되므로 웹 `className` 일괄
  갱신 요구도 그대로 충족됨.
- **등록 우선순위는 `HANDLER_PRIORITY_FALLBACK` — 단 여기 꽂히는 건
  `TagHandler` 자신이 아니라 그걸 감싸는 `TagFallbackHandler`(2026-08-14
  열두 번째 세션 정정 — `TagHandler`는 참조 카운트 알고리즘 구현일
  뿐, 스스로 등록되는 주체가 아님).** **[재역전, 2026-08-18 구현 전 QA]
  등록 주체는 백엔드 팩토리가 아니라 quad-base 자신**(모듈이 자기
  레지스트리를 구성하는 시점) — 백엔드를 아직 로드하지 않은 상태에서도
  "provider가 초기화됐는지 확인하라"는 안내 에러 경로가 돌아야 하기
  때문이고, 이건 `InitNamespace` 거부 원칙과 충돌하지 않는다(근거는
  `base/dispatch-core-plan.md`의 "base가 소유하는 핸들러와 주입되는
  엔진 op" 절이 소스). 경위는
  `archive/tag-attribute-load-time-registration-reversed.md`.
  `addTag`/`removeTag`만 백엔드 팩토리가 채우는 타입 계약, 안 채운
  슬롯의 base 기본값은 명시적으로 에러내는 스텁. 더 명확한 메시지나
  진짜 원자적 실패를 원하는 백엔드는 opt-in으로
  `HANDLER_PRIORITY_FALLBACK + 1`짜리 가로채기 Handler를 추가로 등록
  가능. 태그 처리 자체를 통째로 다른 알고리즘으로 바꾸고 싶은 백엔드는
  `HANDLER_PRIORITY_FALLBACK`보다 확실히 높은 우선순위로 자기 Handler를
  등록하면 base `TagFallbackHandler`를 완전히 대체함(같은 override 원리).
  상세는 `base/dispatch-core-plan.md`의 "base가 소유하는 핸들러와
  주입되는 엔진 op" 절 — `Attr`도 정확히 같은 구조
  (`base/attribute-plan.md`). 래퍼는 필드 셋뿐인 얇은 재노출:

  ```lua
  TagFallbackHandler = {
      priority = HANDLER_PRIORITY_FALLBACK,
      isHandlable = TagHandler.isHandlable,
      process = TagHandler.process,
  }
  ```
- 이건 새 아키텍처 개념이 아니라 이미 확정된 "base는 인터페이스/값,
  backend는 구현"(`LifetimeHandle`의 hold op 넷 `holdLifetime`/`isHeld` — **[2026-09-18 Q59]** 한때
  `bindLifetime`/`canExecute`가 예시였으나 그 넷은 이제 quad-base가 구현, `Dispatch.addHandler`
  자체가 그 패턴)을 핸들러 층까지 밀어붙인 것.

## [2026-09-18 round11 Q69 — 사용자 결정] 밖에서 붙인 태그는 세지 않는다 — 이름으로 피한다

참조 계수는 **quad의 자리만** 센다. `Claim`으로 입양한 트리나 `:Clone()` 사본(태그를 물려받음 — round11 H′ Studio 실측)에 Studio에서 붙여 둔 같은 이름의 태그는 계수에 없으므로, 앱의 마지막 자리가 물러나면 `removeTag`가 나가 그 태그도 떨어진다(StyleSheet 셀렉터면 스타일이 빠짐). 갈래 셋 — (a) 캐비엇 / (b) 첫 자리가 붙을 때 엔진에 이미 있던 이름을 "밖의 것"으로 기억(인스턴스별 집합 + `HasTag` 한 번) / (c) `Claim` 때 기존 태그를 계수 1로 흡수 — 중 **(a)**. 사용자: *"권고대로. 이의 없음"*. 근거: (b)는 누가 붙였나를 quad가 영원히 기억해야 하고 밖에서 나중에 붙인 것과 구분도 못 한다; Tag의 계약은 "quad가 관리하는 이름은 quad 것"으로 단순하게 두고 충돌은 이름으로 피한다 — 어트리뷰트가 이미 같은 자세(물러나도 값을 안 건드려 앱 값이 남음, GS 05). 사용자 표면은 레퍼런스 core/09 "참조 계수" 문단의 캐비엇. 원문 `session/2026-09-18-01-round11-batch-reply.md`.

## 열린 질문

값 모양/메커니즘/패키지 배치엔 **[2026-08-13 열네 번째 세션 기준] 없음** —
재디스패치 모델(`question.md` 0-A)과 패키지 재배치까지 전부 반영 완료.
이름(`Tag`/`Added`/`Removed`/`Merged`)도 **[2026-09-16 해소 — 유지, 사용자 "문제가 없는 부분"]**(원문은 `archive/question-resolved.md`의 "question.md 1절 용어 정리 절 전체 원문" 절).

## [2026-09-21 사용자 결정 — GS 05장 `:Added` 관용구] 인자 자리의 `nil`은 "없음", 리스트 안 `nil` 구멍은 여전히 에러

**모양**: `q.Tag("Card"):Added(if even then "Even" else nil)` — 생성자 vararg 슬롯·`Added`/`Removed` 인자·`Merged` 슬롯 전부 `nil`이면
건너뛴다(타입 `TagNames?`). `H-380`의 리스트 구멍 거부와 `H-468`의 `Contains(nil)` 에러는 그대로. 갈라지는 선은 이 문서가 Compute 리턴 nil을
두고 이미 그어 둔 것 — 테이블은 nil을 못 담아 구멍 뒤가 조용히 잘리지만, 인자는 `select("#")`로 개수가 정확하다.

**근거(사용자)**: 조용한 무시(오타 변수)보다 더 심각한 실수를 막는다 — *"tag:Added(if...., if...) 또는 tag:Added(if....):Removed(if...)....
식 체이닝을 안 넣는다 할 때, immutable 함을 잘 알고, base 자체가 바뀌는게 아닌 새로 생성되므로 = 으로 대입해야한다를 강하게 알려야해 …
처음 가르칠 때 if ... then ... end 형태 안에 들도록 하면 실수 가능성이 더 높아진다고 봐. 이것 또한 조용하고 예는 심지어 타입 에러로 잡기
불가한 부분이라, 오타보다 조금 더 심각해. 따라서 권장 동작 자체를 immutable 패턴에 맞게 줘야하고, nil변경은 이롭다고 보여"*. 즉 문장 꼴
`if even then tag:Added("Even") end`는 돌려준 Tag를 버리고 타입 검사도 못 잡으므로, 조건을 **인자 안**에 두는 표현식 꼴을 권장 동작으로
삼는다. 반영: `Tag.luau`(네 자리), `quad-types` 시그니처, `spec.tag`(옛 `Removed(nil)` 에러 케이스 → no-op·체이닝·리스트 구멍 유지 케이스),
레퍼런스 core/09, CHANGELOG Changed. 옛 `H-344`의 "`Removed(nil)`은 VM 에러가 아니라 검증 에러" 목표는 유지된다(VM 에러가 아니라 무시).

