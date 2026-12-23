---
title: "07. Studio에서 만든 UI에 동작 붙이기"
description: "디자이너가 Studio에서 만들어 둔 카드와 창을 q.Claim으로 quad에 맡기고, 글자와 이벤트를 붙이고, 카드를 여러 장 찍어 목록으로 넣습니다"
---
# [실전 레시피] 07. Studio에서 만든 UI에 동작 붙이기

> **대상 독자**: 디자이너가 Studio에서 만들어 둔 UI에 quad로 동작을 붙이려는 개발자  
> **다루는 개념**: `q.Claim`, `q.Mapper`, `template:Clone()`, `Slot:List`

```luau
-- 시작하기 13장의 설정 모듈
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 1. 카드 하나에 붙이기

디자이너가 Studio에서 아이템 카드를 만들어 두었습니다. 글꼴과 여백은 이미 맞춰져 있습니다.

```
ItemCard (Frame)
├─ ItemName (TextLabel)
├─ ItemIcon (ImageLabel)
└─ ActionButton (TextButton)
```

이것을 코드로 다시 만들 필요는 없습니다. [`q.Claim`](../reference/roblox/04-claim-mapper.md)으로 이미 있는 Instance를 quad에 맡기고, 바뀌어야 할 곳만 적습니다.

```luau skip
const template = script.Parent:WaitForChild("ItemCard")
const clicks = q.Source(0)
const clickText: q.State<string> = clicks:Compute(function(c)
    return `클릭 횟수: {c:Get()}`
end)

q.Claim(template, q.Mapper "Frame" (q.MapperRoot)({
    q.Mapper "TextLabel" ("ItemName")({ Text = "검" }),
    q.Mapper "ImageLabel" ("ItemIcon")({ Image = "rbxassetid://1" }),
    q.Mapper "TextButton" ("ActionButton")({
        Text = clickText,
        Activated = function()
            clicks:Set(clicks:Get() + 1)
        end,
    }),
    Visible = true,
}))
```

`q.Claim`의 두 번째 인자는 `q.Mapper`로 적습니다. 괄호가 세 번 이어집니다.

```
q.Mapper "클래스 이름" (찾을 이름) ({ 적을 것 })
```

- 맨 바깥은 `q.Claim`에 넘긴 Instance 자신이라 이름 자리에 `q.MapperRoot`를 적습니다.
- 자식은 `Name`으로 찾습니다. 그 이름의 자식이 없거나 클래스가 다르면 [`Quad0032`](../reference/errors/06-module-backend.md#quad0032) 에러가 납니다.
- 마지막 테이블은 `q.Elem`의 중괄호와 같습니다. 문자 키에 프로퍼티와 이벤트를, 숫자 키 자리에 자식의 `q.Mapper`나 슬롯을 적습니다.

적지 않은 프로퍼티는 Studio에서 맞춰 둔 그대로입니다. `q.Claim`은 넘겨받은 Instance를 그대로 돌려줍니다.

---

## 2. 카드를 여러 장 찍어 목록으로

인벤토리에는 카드가 아이템 수만큼 필요합니다. 템플릿을 `:Clone()`으로 복사하고, 사본마다 `q.Claim`을 겁니다.

```luau no-run
const ReplicatedStorage = game:GetService("ReplicatedStorage")
const ItemTemplate = ReplicatedStorage:WaitForChild("Templates"):WaitForChild("ItemCard")

local function ItemCard(item: { id: string, label: string }, label: q.Source<string>)
    const card = ItemTemplate:Clone()
    return q.Claim(card, q.Mapper "Frame" (q.MapperRoot)({
        q.Mapper "TextLabel" ("ItemName")({ Text = label }),
        q.Mapper "ImageLabel" ("ItemIcon")({ Image = "rbxassetid://2" }),
        q.Mapper "TextButton" ("ActionButton")({
            Text = "사용",
            Activated = function()
                print("Selected:", item.id)
            end,
        }),
    }))
end

const itemsState = q.Source({ { id = "sword", label = "검" }, { id = "shield", label = "방패" } })
const rows = q.Slot<<Instance>>():List(itemsState, function(ctx: any): (any, any)
    const item, prev, ud = ctx.Item, ctx.Prev, ctx.UserData
    if item == q.KeyGone then
        return nil, ud
    end
    if prev then
        ud.label:Set(item.label) -- 이미 있는 카드는 글자만 바꾼다
        return prev, ud
    end
    const label = q.Source(item.label)
    return ItemCard(item, label), { label = label }
end, function(item)
    return item.id
end)
```

`ItemCard`가 사본을 떠서 맡기고 돌려줍니다. 그 결과를 [`Slot:List`](./03-long-lists-and-windowing.md)에 넘겨 아이템마다 한 장씩 둡니다.

`q.Mapper`로 만든 값은 한 번만 쓸 수 있습니다. 그래서 `ItemCard` 안에서 사본마다 새로 적습니다. 변수에 담아 두고 다시 쓰면 [`Quad0027`](../reference/errors/06-module-backend.md#quad0027) 에러가 납니다.

---

## 3. 창 안에 목록 넣기

상점 창도 Studio에서 만들어 두었습니다. 카드가 들어갈 `ContentArea`는 비어 있습니다. 2절의 `rows`를 거기에 넣습니다.

```
ShopWindow (Frame)
├─ CloseButton (TextButton)
├─ TitleText (TextLabel)
└─ ContentArea (Frame)
```

```luau continue no-run
local function ShopWindow(isOpen: q.Source<boolean>, rows: q.Slot<Instance>)
    const window = ReplicatedStorage:WaitForChild("Templates"):WaitForChild("ShopWindow"):Clone()

    q.Claim(window, q.Mapper "Frame" (q.MapperRoot)({
        q.Mapper "TextButton" ("CloseButton")({
            Activated = function()
                isOpen:Set(false)
            end,
        }),
        -- 손댈 것이 없는 자식도 빈 테이블로 적는다
        q.Mapper "TextLabel" ("TitleText")({}),
        q.Mapper "Frame" ("ContentArea")({ rows }),
        Visible = isOpen,
    }))

    return window
end
```

`ContentArea`의 숫자 키 자리에 `rows`를 놓았습니다. 닫기 버튼은 `isOpen`을 끄고, 창의 `Visible`은 `isOpen`을 따라갑니다.

### 자식은 빠짐없이 적습니다

`TitleText`에는 붙일 것이 없는데도 빈 테이블로 적었습니다. 슬롯이나 자식을 적은 Instance에서는, 그 바로 아래의 그려지는 자식을 전부 적어야 합니다. 빠진 자식이 있으면 quad가 세는 자식 자리와 실제가 어긋나서, 그 아래에 넣은 슬롯의 위치가 틀어집니다.

바로 아래 자식만 적으면 됩니다. 붙일 것이 없는 자식은 빈 테이블로 적고 거기서 멈춥니다. 빈 테이블로 적은 자식의 안쪽은 적지 않아도 됩니다. 나중에 그 안에 슬롯을 넣게 되면, 그때 그 자식의 바로 아래도 전부 적습니다.

```luau continue
q.Mapper "Frame" ("Footer")({})
```

`UIListLayout`이나 `UICorner`처럼 화면에 그려지지 않는 `UI*` 자식은 적지 않아도 됩니다.

### 창을 닫은 뒤의 `rows`

슬롯은 처음 놓인 자리에 묶입니다. 창을 `q.dispose`나 `:Destroy()`로 없앤 뒤에는 같은 `rows`를 다른 창에 넣을 수 없습니다([`Quad0156`](../reference/errors/03-slot.md#quad0156)). 창을 다시 만들 때는 `rows`도 새로 만들어 넘깁니다.

---

## 4. 템플릿을 코드로 만들기

템플릿이 꼭 Studio에서 와야 하는 것은 아닙니다. 바뀌지 않는 프로퍼티만 적은 원소를 `q.Elem`으로 한 번 만들어 두고, 그것을 복사해 써도 됩니다.

```luau continue
-- 바뀌지 않는 것만 적는다. 자식의 Name은 나중에 q.Mapper가 찾을 이름이다
const ItemTemplate = q.Elem "Frame" {
    Name = "ItemCard",
    Size = UDim2.fromOffset(240, 64),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    BorderSizePixel = 0,
    UICorner = UDim.new(0, 8),

    q.Elem "TextLabel" { Name = "ItemName", Text = "-", TextSize = 14 },
    q.Elem "TextButton" { Name = "ActionButton", Text = "사용" },
}
```

2절의 `ItemCard`에서 템플릿을 가져오는 곳이 바뀝니다. 이 템플릿에는 아이콘이 없어 `ItemIcon`은 적지 않습니다. 버튼 글자는 템플릿에 이미 있습니다. `Slot:List` 쪽은 그대로입니다.

```luau continue
local function ItemCard(item: { id: string, label: string }, label: q.Source<string>)
    const card = ItemTemplate:Clone()
    return q.Claim(card, q.Mapper "Frame" (q.MapperRoot)({
        q.Mapper "TextLabel" ("ItemName")({ Text = label }),
        q.Mapper "TextButton" ("ActionButton")({
            Activated = function()
                print("Selected:", item.id)
            end,
        }),
    }))
end
```

카드가 아주 많을 때는 하나씩 `q.Elem`으로 만드는 것보다 사본을 뜨는 쪽이 유리합니다. 템플릿이 코드에 있으니 바뀐 곳을 리뷰에서 볼 수도 있습니다.

세 가지를 지킵니다.

- `:Clone()`은 그 순간의 프로퍼티 값과 자식만 복사합니다. `State`와 이벤트는 따라오지 않습니다. 바뀌는 값과 이벤트는 사본에 거는 `q.Claim` 쪽에 적습니다.
- 원본 템플릿에는 `q.Claim`을 걸지 않습니다. `q.Elem`이 만든 것은 이미 quad가 맡고 있어서 [`Quad0029`](../reference/errors/06-module-backend.md#quad0029) 에러가 납니다.
- 찾을 자식에는 `Name`을 줍니다. `q.Elem`으로 만든 원소의 이름은 따로 적지 않으면 클래스 이름입니다.

템플릿에 `UICorner = …`로 만든 모서리는 사본에도 있습니다. `q.Claim` 쪽 테이블에 `UICorner = …`를 또 적으면 둘이 됩니다.

---

## 5. 맡길 수 없는 것

- **이미 맡긴 Instance.** 한 Instance는 한 번만 맡길 수 있습니다. 부모를 맡기면 `q.Mapper`로 적은 자식도 함께 맡겨집니다. 3절의 `ContentArea`를 따로 `q.Claim`하면 `Quad0029`입니다.
- **`PlayerGui`와 `CoreGui`.** 엔진과 다른 스크립트가 자식을 넣고 빼는 곳이라 quad가 자식 자리를 셀 수 없습니다. quad는 이것을 막아 주지 않습니다. `ScreenGui`를 맡기고, 그것을 `PlayerGui` 아래에 붙입니다. 여러 스크립트가 한 목록에 자식을 넣어야 한다면, `ScreenGui`를 맡는 모듈 하나를 두고 그 모듈이 안쪽의 슬롯을 내어 줍니다.

```luau skip
const screen = q.Claim(existingScreenGui, q.Mapper "ScreenGui" (q.MapperRoot)({ rows }))
screen.Parent = player:WaitForChild("PlayerGui")
```

`Parent`는 `q.Claim`에서도 테이블 안에 적지 않습니다. 맡긴 뒤 바깥에서 한 줄로 붙입니다.

같은 이름의 자식이 둘이면 어느 쪽이 잡힐지 정해져 있지 않습니다. 템플릿에서 이름을 겹치지 않게 둡니다.

계약 전체는 [레퍼런스: `Claim`과 `q.Mapper`](../reference/roblox/04-claim-mapper.md)에, 계약이 왜 이런 모양인지는 [Quadnomicon 7권](../quadnomicon/07-instance-identity-and-gc-philosophy.md)에 있습니다.

---

## 이해 점검

```quiz
# 붙일 것이 없는 자식

Studio에서 만든 창을 `q.Claim`으로 맡깁니다. 창 바로 아래에 `TitleText`가 있는데 코드에서 손댈 것이 없습니다. 어떻게 적나요?

- [x] `q.Mapper "TextLabel" ("TitleText")({})`처럼 빈 테이블로 적습니다
- [ ] 손댈 것이 없으니 적지 않습니다
- [ ] `TitleText` 아래의 자식까지 끝까지 모두 적습니다

창에는 슬롯을 넣은 `ContentArea`가 있으니, 창 바로 아래의 그려지는 자식은 전부 적어야 슬롯의 위치가 맞습니다. 붙일 것이 없는 자식은 빈 테이블로 적고, 그 자식의 안쪽은 적지 않아도 됩니다.
```

```quiz
# 카드를 여러 장 만들 때

템플릿 하나로 카드 스무 장을 만듭니다. 옳은 것은 무엇인가요?

- [x] 템플릿을 `:Clone()`하고, 사본마다 `q.Mapper`를 새로 적어 `q.Claim`합니다
- [ ] `q.Mapper`를 변수에 한 번 만들어 두고 사본 스무 장에 같이 씁니다
- [ ] 템플릿에 `q.Claim`을 한 번 걸어 두면 사본에도 글자와 이벤트가 따라옵니다

`q.Mapper`로 만든 값은 한 번만 쓸 수 있습니다. `:Clone()`은 프로퍼티 값과 자식만 복사하므로, 바뀌는 값과 이벤트는 사본마다 `q.Claim`으로 붙입니다.
```
