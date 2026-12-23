---
title: "22. 정리 — 여기서부터 어디로"
description: "시작하기에서 만든 것을 장마다 한 줄로 되짚고, 화면을 내리는 법과 다음에 읽을 문서를 고릅니다"
---
> **대상 독자**: [21. 자리에 놓인 값은 누가 처리하나](/getting-started/21-handlers/)까지 읽은 개발자  
> **목표**: 만든 것을 되짚고, 다음에 읽을 곳 고르기

---

## 여기까지 만든 것

- [00](/getting-started/00-installation/) pesde와 Rojo로 패키지를 깔고, 편집기와 CI에 타입 검사 플래그를 넣었습니다.
- [01](/getting-started/01-setup/) 설정 모듈에서 `q`를 만들고, 진입점에서 ScreenGui에 첫 글씨를 띄웠습니다.
- [02](/getting-started/02-first-screen/) 생성자를 파일 머리에 꺼내 두고 카드를 만들었습니다. 문자 키는 프로퍼티, 숫자 키는 자식입니다.
- [03](/getting-started/03-flowing-values/) `Source<T>`를 프로퍼티에 꽂고, `:Compute`로 가공한 `State<T>`를 만들었습니다. `:Set`·`:SetIfChanged`·`:Emit`이 언제 다시 계산하게 하는지도 봤습니다.
- [04](/getting-started/04-reacting/) 버튼의 이벤트를 문자 키에 적어, 누를 때마다 카운트를 올렸습니다. 같은 이벤트를 여럿이 받을 때는 `q.OnEvent`를 숫자 키 자리에 놓았습니다.
- [05](/getting-started/05-tag-attr/) `q.Tag`와 `q.Attr`를 숫자 키 자리에 놓아 태그와 Attribute를 달고, 값을 따라 바뀌게 했습니다.
- [06](/getting-started/06-flowing-back/) 입력창처럼 엔진이 바꾼 프로퍼티를 `q.OnChange`로 받아 소스에 넣고, 그대로 넣을 때는 줄임 `q.Out`을 썼습니다.
- [07](/getting-started/07-ref/) 만들어진 인스턴스를 `Ref<T>`로 받고, 채워질 때를 `:Callback`·`:Wait`로 알았습니다.
- [08](/getting-started/08-observer-effect/) 값이 바뀔 때 화면 밖의 일을 `:Observer`와 `q.Effect`로 했습니다. 화면 안쪽은 03장처럼 `:Compute`로 적습니다.
- [09](/getting-started/09-lifecycle-hooks/) 만들어질 때, 다 만들어졌을 때, 없어질 때를 `q.PreRef`·`q.PostRef`·이펙트의 뒤처리로 잡고, 같은 일을 `q.OnCreated`·`q.OnRendered`·`q.OnDestroyed` 한 줄로 줄였습니다.
- [10](/getting-started/10-modifier/) 프로퍼티 묶음을 `Modifier`로 빼서 숫자 키 자리에 놓고, setter로 조금 바꾼 묶음을 만들었습니다. 이벤트와 태그, 자식까지 적을 때는 `q.Spread`를 썼습니다.
- [11](/getting-started/11-slot/) `Slot<T>`로 자식이 들어갈 자리를 잡아 넣고 뺐습니다. 자식 하나만 갈아 끼울 때는 그 자리에 `State<T>`를 놓았습니다.
- [12](/getting-started/12-components/) 카운터를 props를 받는 함수, 곧 컴포넌트로 묶고, 소스와 자식을 밖에서 받았습니다. 안쪽 버튼에 적을 것은 Spread로 받았습니다.
- [13](/getting-started/13-component-types/) `--!strict`에서 컴포넌트에 타입을 붙이고, 넘겨받는 자리는 마커로 받았습니다.
- [14](/getting-started/14-functions/) `:Apply`로 `q.Operator` 계산을 값 뒤에 붙이고, 같은 모양의 함수를 직접 만들어 색 규칙과 스타일을 여러 곳에 붙였습니다. 컴포넌트에 함수를 넘겨 안에서 만든 값도 받아 썼습니다.
- [15](/getting-started/15-lists/) `Slot:List`로 데이터 배열에 맞춰 카운터를 만들고 지웠습니다. 원소가 하나뿐이면 `:Single`입니다.
- [16](/getting-started/16-context/) `Context`에 값을 담아, 중간 컴포넌트가 몰라도 아래까지 넘겼습니다.
- [17](/getting-started/17-store/) `q.Store`로 소스 여럿을 묶어 Context에 싣고, 이미 뜬 카운터까지 보폭이 바뀌게 했습니다.
- [18](/getting-started/18-animation/) `q.Tween`과 `q.Animate`로 색이 부드럽게 넘어가게 하고, 끝났을 때를 콜백으로 알았습니다.
- [19](/getting-started/19-blocker/) `q.Blocker`로 값 여럿을 바꾸는 동안 알림을 붙잡아 두었다가 한 번에 보냈습니다.
- [20](/getting-started/20-laziness/) 계산은 누군가 값을 읽을 때 일어난다는 것과, 앞 장의 자리들이 언제 도는지를 봤습니다.
- [21](/getting-started/21-handlers/) 자리마다 핸들러 하나가 값을 맡고, `State<T>`는 담긴 값을 꺼내 같은 자리에 다시 놓는다는 것을 봤습니다.

---

## 한 파일로 보면

위에서 배운 것을 카운터 하나에 모았습니다. 줄 끝 주석의 숫자는 그것을 배운 장입니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"  -- 02 생성자는 꺼내 둔다
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"
const TextBox = q.Elem "TextBox"

const Settings = q.Context.Provider("Settings")  -- 16 Context에 담고 꺼낼 때 쓰는 것
const CardStyle = q.Modifier "Frame" {  -- 10 프로퍼티 묶음
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
}

local function Counter(props)  -- 12 컴포넌트는 props를 받는 함수
    const settings = props.Ctx:Get(Settings)  -- 16 Context에서 꺼낸다
    const count = q.Source(props.Start or 0)  -- 03 바뀌는 값
    const name = q.Source(props.Label)
    const buttonRef = q.Ref<<TextButton?>>(nil)  -- 07 만들어진 인스턴스를 받는다
    const blocker = q.Blocker()  -- 19 알림을 붙잡아 둔다

    const text = count:Compute(function(c, _, n)  -- 03 값을 가공한 State
        return `{n:Get()}: {c:Get()}`
    end, name):Apply(blocker)  -- 14 함수를 값 뒤에 붙인다

    return Frame {
        CardStyle,  -- 10 숫자 키 자리에 놓는다
        UICorner = 12,  -- 02 문자 키는 프로퍼티
        q.Tag("Counter"),  -- 05 태그
        q.Attr { Count = count },  -- 05 값을 따라가는 Attribute
        q.OnCreated(function(card)  -- 09 만들어질 때
            print("만들어짐:", card.ClassName)
        end),
        count:Observer(function(c)  -- 08 값이 바뀔 때 화면 밖의 일
            print("카운트:", c:Get())
        end),
        q.Effect(function()  -- 08 뒤처리가 필요한 일
            return function(dying)
                print("뒤처리, 파괴 중:", dying)
            end
        end, count),

        TextLabel {  -- 02 숫자 키는 자식
            Text = text,  -- 03 값을 꽂는다
            TextColor3 = count:Compute(function(c)  -- 18 부드럽게 넘어가는 색
                return if c:Get() >= 10
                    then Color3.fromRGB(255, 190, 0)
                    else Color3.new(1, 1, 1)
            end):Apply(q.Animate { Time = 0.2 }),
        },
        TextBox {
            Text = name,
            q.Out "TextBox" "Text" (name),  -- 06 엔진이 바꾼 값을 소스로
        },
        TextButton {
            buttonRef,  -- 07
            Text = "+",
            Activated = function()  -- 04 이벤트는 문자 키에
                count:Set(count:Get() + settings.Step:Get())  -- 17 Store에 든 소스
            end,
            props.Button or q.None,  -- 12 부르는 쪽이 넘긴 Spread
        },
        props.Children or q.None,  -- 12 밖에서 받은 자식
    }
end

local function Board(props)
    const list = q.Slot():List(props.Rows, function(ctx)  -- 15 데이터에 맞춰 만들고 지운다
        if ctx.Item == q.KeyGone then
            return nil
        end
        if ctx.Prev then
            return ctx.Prev
        end
        const item = ctx.Item
        return Counter { Label = item.Label, Start = item.Start, Ctx = props.Ctx }
    end, function(item)
        return item.Id
    end)

    return Frame { list }  -- 11 슬롯도 숫자 키 자리에
end

const settings = q.Store({ Step = q.Source(1) })  -- 17 이름 붙은 소스 묶음
const rows = q.Source({ { Id = "a", Label = "왼쪽", Start = 0 } })
const board = Board {
    Rows = rows,
    Ctx = q.Context():Set(Settings, settings),  -- 16 값을 담아 넘긴다
}
--> 카운트: 0
--> 만들어짐: Frame

settings.Step:Set(5)  -- 17 이미 뜬 카운터까지 닿는다
q.dispose(board)  -- 22 화면을 내린다
--> 뒤처리, 파괴 중: true
```

**실행하면** 카운터 하나가 만들어지며 `카운트: 0`과 `만들어짐: Frame`이 찍히고, 내릴 때 `뒤처리, 파괴 중: true`가 찍힙니다.

---

## 값을 넘기는 네 가지

배운 것 가운데 넷은 모두 값을 어딘가로 넘깁니다. 넘기려는 것에 따라 고릅니다.

| 넘기려는 것 | 쓰는 것 | 배운 곳 |
|---|---|---|
| 바꿀 수 있는 상태 여럿을 한 묶음으로 | `q.Store` | [17장](/getting-started/17-store/) |
| 트리 깊은 곳의 컴포넌트까지 보낼 값 | `q.Context` | [16장](/getting-started/16-context/) |
| 원소 하나에 적을 프로퍼티 묶음. 만들어 두고 여러 곳에 놓습니다. | `q.Modifier` | [10장 1절](/getting-started/10-modifier/) |
| 프로퍼티에 더해 이벤트, `Ref`, 자식까지 | `q.Spread` | [10장 2절](/getting-started/10-modifier/) |

색이나 간격 같은 디자인 값을 한곳에 모아 두고 테마를 바꾸는 법은 [실전 레시피 05장](/how-to/05-theme-and-dynamic-styling/)에 있습니다.

---

## 화면을 내릴 때

지금까지 화면을 띄우기만 했습니다. 내릴 때는 `q.dispose`에 맨 위 인스턴스를 넘깁니다.

```luau no-run
-- 새 예시: 별도 스크립트(01장 진입점의 screen을 내린다)
q.dispose(screen)
```

**실행하면** 그 아래 인스턴스가 모두 파괴되고, 거기 놓여 있던 옵저버는 멈추고 이펙트의 뒤처리와 `q.OnDestroyed`는 한 번 돈 뒤 끝납니다. 08·09장에서 카드 하나로 본 일이 트리 전체에 일어납니다.

따로 끊어야 하는 것은 하나뿐입니다. `:Subscribe()`로 직접 건 구독은 인스턴스가 파괴되어도 끊기지 않으므로 `:Unsubscribe()`를 부릅니다.

내린 화면은 다시 살릴 수 없습니다. 잠깐 감출 거라면 `Enabled = false`나 `Visible = false`로 둡니다.

<details>
<summary><strong><code>inst:Destroy()</code>와 뭐가 다른가요?</strong></summary>

파괴되는 것은 같습니다. 다른 점은 `q.dispose`가 아직 쓰이는 원소를 막아 준다는 것입니다. 슬롯에 들어 있거나 숫자 키 자리에 놓여 있는 원소를 넘기면, 파괴하지 않고 [`Quad0179`](/reference/errors/03-slot/#quad0179) 에러를 냅니다. 먼저 그 자리에서 빼고 넘깁니다(11장 7절의 `:SetAndDispose`가 그 두 단계를 한 번에 합니다). Destroy()는 이 확인 없이 파괴합니다.

어디에도 놓이지 않은 맨 위 인스턴스는 둘 중 무엇을 써도 같지만, q.dispose로 통일해 두면 나중에 실수를 에러로 잡습니다.

</details>

---

## 다음에 읽을 곳

- **[실전 레시피](/how-to/01-component-conventions/)** — 첫 장은 여러 화면에서 쓸 컴포넌트를 만듭니다. 폼 검증, 긴 목록, 외부 신호 연결, 테마, 헤드리스 테스트, Studio 템플릿 Claim, 2.x 이관, 부록 [에러 읽는 법](/how-to/10-debugging-and-troubleshooting/)이 이어집니다.
- **[API 레퍼런스](/reference/00-index/)** — 타입당 한 페이지입니다. 시그니처·인자·에러 문구를 찾을 때 봅니다. 시작하기에 나오지 않은 것으로는, 컴포넌트 하나의 에러가 화면 조립을 멈추지 않게 하는 [Fallback / Traceback](/reference/sugar/05-fallback-traceback/)이 있습니다.
- **[The Quadnomicon](/quadnomicon/01-revision-and-epochmap/)** — 위의 동작이 안에서 어떻게 구현돼 있는지. 라이브러리의 내부적 깊은 이야기를 다룹니다.
- **[왜 Quad인가](/overview/01-why-quad/)** — 이 설계가 무엇을 포기하고 무엇을 얻었는지, 다른 도구와 무엇이 다른지.
- **[quad 2.x에서 오는 분께](/overview/02-from-v1/)** — `Quad.Init(id)`와 `Class "Frame"`으로 쓰던 분이 걸리는 자리와 옮기는 길. 바꿔 쓰는 법은 [08. 옮기기](/how-to/08-migrating-from-v1/)에 표로 있습니다.
