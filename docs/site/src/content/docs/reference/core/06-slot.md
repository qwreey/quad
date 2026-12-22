---
title: Slot
description: 자식이 들어갈 자리 — 넣고 빼는 메서드, Offset과 Length, :List와 :Single, :Lazy, q.Detach, q.KeyGone, q.dispose
---

`Slot<T>`은 원소 여럿이 들어갈 자리입니다. 숫자 키 자리에 놓으면 원소가 그 인스턴스의 자식으로 들어가고, 그 뒤로 넣고 빼는 것이 자식에 그대로 반영됩니다.

슬롯은 두 방식 중 하나로 씁니다. 한 슬롯에 둘을 섞으면 에러가 납니다.

| 방식 | 메서드 |
|---|---|
| 손으로 넣고 빼기 | [`:Add`](#slotaddelement-index), [`:Remove`](#slotremoveindex), [`:Replace`](#slotreplaceindex-newelement), [`:Extract`](#slotextractindex-newelement), [`:ExtractAll`](#slotextractall), [`:Splice`](#slotspliceindex-removecount-newelements), [`:Clear`](#slotclear), [`:Move`](#slotmoveoldindex-newindex), [`:Swap`](#slotswapindexa-indexb) |
| 데이터에 맞춰 채우기 | [`:List`](#slotlistdata-updatefn-keyfn-opts), [`:Single`](#slotsinglestate-updatefn-opts), [`:Lazy`](#slotlazyfn) |

`Length`, `Offset`, `:Get`, `:IndexOf`, `:WhenIdle`은 어느 방식에서나 씁니다.

쓰는 법은 [시작하기 11장](/getting-started/11-slot/)과 [15장](/getting-started/15-lists/)에 있습니다.

이 쪽의 항목: [`q.Slot`](#qslottinitial) · [`slot.Length`](#slotlength) · [`slot.Offset`](#slotoffset) · [`slot:Add`](#slotaddelement-index) · [`slot:Remove`](#slotremoveindex) · [`slot:Replace`](#slotreplaceindex-newelement) · [`slot:Extract`](#slotextractindex-newelement) · [`slot:ExtractAll`](#slotextractall) · [`slot:Splice`](#slotspliceindex-removecount-newelements) · [`slot:Clear`](#slotclear) · [`slot:Move`](#slotmoveoldindex-newindex) · [`slot:Swap`](#slotswapindexa-indexb) · [`slot:Get`](#slotgetindex) · [`slot:IndexOf`](#slotindexofelement) · [`slot:WhenIdle`](#slotwhenidlefn) · [`slot:List`](#slotlistdata-updatefn-keyfn-opts) · [`slot:Single`](#slotsinglestate-updatefn-opts) · [`slot:Lazy`](#slotlazyfn) · [`q.Detach`](#qdetach) · [`q.KeyGone`](#qkeygone) · [`q.dispose`](#qdisposevalue)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
-- 설정 모듈이 다시 내보내지 않는 타입(QuadTypes.SlotCtx 등)
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")
```

---

## 원소 대수 — 넣는 자리와 꺼내는 자리의 타입이 다르다

```luau skip
-- 넣는 자리: q.Slot의 initial, :Add·:Replace·:Extract의 새 원소, :Splice, :IndexOf
type SlotElement<T> = T | StateMarker<(T | None)?> | SlotMarker<T>
-- 꺼내는 자리: :Get·:Extract·:ExtractAll·:Splice가 돌려주는 것, ctx.Prev
type SlotItem<T> = T | State<T> | Slot<T>
```

넣는 자리에는 `T`보다 좁은 것도 들어갑니다. `Slot<Instance>`에 `State<Frame>`이나 `Slot<Frame>`을 넣을 수 있습니다. 꺼내는 자리에는 넣은 값이 그대로 나옵니다. `State<T>`를 넣었으면 그 `State<T>`가 나옵니다.

원소로 넣을 수 있는 것은 셋입니다.

| 넣은 것 | 되는 일 |
|---|---|
| 인스턴스 | 자식 하나가 됩니다. |
| `State<T>` | 그 값이 이 자리에 들어갑니다. 값이 바뀌면 이 자리만 바뀌고, 값이 `nil`이나 `q.None`이면 자리를 차지하지 않습니다. |
| 다른 `Slot<T>` | 그 슬롯의 원소 전부가 이 자리를 차지합니다. |

**State에 담은 원소는 파괴되지 않습니다.** `State<T>`로 넣은 원소는 `:Remove`, `:Replace`, `:Clear`, `:List`의 키 소멸, `q.dispose(slot)` 어느 쪽으로 버려도 자리에서만 내려오고 살아남습니다. 값이 바뀌어 빠진 옛 원소도 같습니다. 없애려면 그 원소를 직접 `q.dispose`하거나, 숫자 키 자리의 `Source<T>`라면 [`:SetAndDispose`](/reference/core/02-source/#sourcesetanddisposev)를 씁니다.

**하면 안 되는 것**

- `q.NewModule()`로 따로 만든 quad 모듈의 값을 섞어 넣지 않습니다.

**`--!strict`에서**

- `Slot<Instance>?`처럼 슬롯을 옵셔널로 적은 변수나 필드에서는 `T`가 검사되지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0238`](/reference/errors/03-slot/#quad0238) | `Ref`, `PreRef`, `PostRef`, `Observer`, `Effect`, `Modifier`를 넣을 때. 이것들은 인스턴스의 숫자 키 자리에 놓습니다. |
| [`Quad0239`](/reference/errors/03-slot/#quad0239) | `nil`이나 `q.None`을 넣을 때 |
| [`Quad0240`](/reference/errors/03-slot/#quad0240) | 인스턴스도 `State<T>`도 슬롯도 아닌 값을 넣을 때 |
| [`Quad0219`](/reference/errors/07-roblox/#quad0219) | quad가 만들지 않은 인스턴스를 넣을 때. `q.Elem`으로 만들거나 [`Claim`](/reference/roblox/04-claim-mapper/)으로 넘겨받습니다. 다른 quad 모듈이 만든 것, 파괴된 것도 여기 걸립니다. |
| [`Quad0140`](/reference/errors/03-slot/#quad0140) | 파괴된 슬롯을 넣을 때 |

---

## `q.Slot<<T>>(initial?)`

새 슬롯을 만듭니다.

```luau
Slot: <T>(initial: { read [number]: SlotElement<T> }?) -> Slot<T>
```

| 인자 | 설명 |
|---|---|
| `initial` | 처음 넣을 원소의 배열. `:Add`를 차례로 부른 것과 같습니다. |

새 `Slot<T>`을 돌려줍니다. 아직 어디에도 놓이지 않았습니다.

- `initial`을 주면, 빈 테이블이라도 손으로 넣고 빼는 슬롯이 됩니다. 그 슬롯에는 `:List`를 걸 수 없습니다.
- 원소의 종류는 하나도 넣기 전에 한꺼번에 검사합니다. 여기서 에러가 나면 아무것도 들어가지 않습니다.
- 같은 원소가 두 번 있거나 이미 다른 자리에 있는 원소는, 그 원소를 넣는 순간에 에러가 납니다.
- `State<T>`로 넣은 원소는 넣을 때 값을 읽지 않습니다. 슬롯이 놓일 때나 값이 바뀔 때 검사합니다. 그래서 같은 인스턴스를 담은 `State<T>` 둘을 넣으면, 넣는 줄이 아니라 슬롯을 놓는 줄에서 `Quad0156`이 납니다.

**하면 안 되는 것**

- `initial` 배열 중간에 `nil`을 두지 않습니다. [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 그 자리에서 멈춥니다.
- 에러가 난 호출 뒤의 슬롯이나 원소를 다시 쓰지 않습니다. 새로 만듭니다. 그 원소를 넣다가 `Quad0156`, `q.dispose`하다가 `Quad0179`가 나면, 에러가 난 호출에서 이미 들어갔던 원소인지 봅니다.

**`--!strict`에서**

- 타입 인자 없이 `q.Slot()`이라 쓰면 `Slot<unknown>`이 됩니다. `q.Slot<<Instance>>()`처럼 적습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0176`](/reference/errors/03-slot/#quad0176) | `initial`이 배열이 아닐 때. 원소 하나를 중괄호 없이 넘긴 경우(`q.Slot(frame)`)입니다. |
| [`Quad0177`](/reference/errors/03-slot/#quad0177) | `initial`에 배열 번호가 아닌 키가 있을 때 |
| [`Quad0170`](/reference/errors/03-slot/#quad0170) | 같은 원소가 두 번 있을 때. `q.debug`를 켜면 넣기 전에 막습니다. |
| [`Quad0156`](/reference/errors/03-slot/#quad0156) | 원소가 이미 다른 자리에 있을 때 |
| [`Quad0270`](/reference/errors/03-slot/#quad0270) | `q.debug`를 켰고 `initial`에 `nil` 구멍이 있을 때 |

**예시**

```luau
const list = q.Slot<<Instance>>()
const fixed = q.Slot<<Instance>>({
	q.Elem "TextLabel" { Text = "A" },
	q.Elem "TextLabel" { Text = "B" },
})

const panel = q.Elem "Frame" { list, fixed }
print(#panel:GetChildren(), list.Length:Get(), fixed.Length:Get())
--> 2 0 2
```

**더 알고 싶다면** — [시작하기 11장](/getting-started/11-slot/), 슬롯이 자리를 세는 방식은 [Quadnomicon 2](/quadnomicon/02-slot-prefix-sum-tree/)와 [9](/quadnomicon/09-fragment-breakthrough-and-domless-slot/)

---

## `slot.Length`

이 슬롯이 차지한 자식의 수입니다.

```luau
read Length: State<number>
```

안쪽 슬롯은 그 슬롯의 `Length`만큼 셉니다. 그래서 원소의 수와 다를 수 있습니다.

`State<number>`이므로 `:Compute`나 `:Observer`로 지켜볼 수 있습니다. 읽기만 하는 값이라 `:Set`은 없습니다.

**값이 맞춰지는 때**

- 슬롯이 놓이기 전에는 0입니다. 놓이기 전에 `:Add`해도 0입니다.
- 놓인 뒤로는 넣고 뺄 때마다 바뀝니다.
- 놓인 자리에서 내려온 동안의 값에는 기대지 않습니다. 다시 놓이면 맞춰집니다. 원소 수와 `Length`가 맞지 않으면, 그 슬롯이 자리에서 내려와 있지 않은지 봅니다.

**예시**

```luau
const slot = q.Slot<<Instance>>()
const empty = slot.Length:Compute(function(self)
	return self:Get() == 0
end)
const view = q.Elem "Frame" { slot }
print(empty:Get())
--> true

slot:Add(q.Elem "TextLabel" { Text = "하나" })
print(slot.Length:Get(), empty:Get())
--> 1 false
```

---

## `slot.Offset`

부모 인스턴스의 숫자 키 자리에서 이 슬롯 앞에 놓인 자식의 수입니다.

```luau
read Offset: State<number>
```

앞에 아무것도 없으면 0이고, 이 슬롯의 첫 원소는 `Offset + 1`번째 자리입니다. 슬롯 안의 슬롯도 깊이와 상관없이 부모 인스턴스를 기준으로 셉니다.

- 문자 키로 만든 자식(`UICorner = 8`의 `UICorner`)은 세지 않습니다.
- 앞의 형제가 길이를 바꾸면 이 값이 따라 바뀝니다.
- 앞의 형제가 `State<T>` 자리에서 다른 슬롯으로 갈아 끼워지면, 길이가 같아도 알림이 두 번 옵니다. 자리가 비는 순간에 한 번, 새 슬롯이 앉은 뒤 한 번입니다.
- `:List`와 `:Single`의 `updateFn`이 받는 `ctx.Offset`이 이 값입니다.

Roblox에서 화면에 보이는 순서는 자식의 순서가 아니라 `LayoutOrder`가 정합니다. 이 값으로 `LayoutOrder`를 계산합니다([시작하기 11장 5절](/getting-started/11-slot/#5-부모-인스턴스에서-몇째-자식인지-구하기)).

**값을 지켜보는 콜백에서 하는 일**

`Offset`이나 `Length`를 지켜보는 콜백이 슬롯을 넣고 빼어 그 값이 다시 바뀌는 고리는 됩니다. 옆 슬롯의 길이에 따라 칸을 넣고 빼는 것이 그 예입니다.

**하면 안 되는 것**

- `Offset`을 지켜보는 콜백(`:Observer`, `Effect`, `:Compute`)에서 에러를 내지 않습니다. 그 뒤로 에러 없이 형제 슬롯의 자식이 옛 자리에 앉습니다. 에러가 날 수 있는 일은 콜백 밖에서 합니다.
- 값마다 넣고 빼기를 뒤집는 것처럼 끝나지 않는 고리를 만들지 않습니다.
- `Offset` 콜백 안에서, 그 `Offset`을 계산하는 중인 조상 슬롯을 떼었다 다시 붙이지 않습니다. 보는 슬롯 안을 넣고 빼거나, 형제 슬롯을 고치거나, 조상을 떼기만 하는 것은 됩니다. 다시 붙이는 줄에서 `Quad0087`가 나면 이것을 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0267`](/reference/errors/02-dispatch-bookkeeping/#quad0267) | `Offset`을 지켜보는 고리가 1만 번 넘게 되풀이될 때. 그 계산을 시작한 줄(넣고 빼기나 `:Set`)에서 납니다. |
| 번호 없음 | `Length`를 지켜보는 고리가 끝나지 않을 때. 스택 오버플로로 납니다. |

**예시**

```luau
const slotA = q.Slot<<Instance>>({ q.Elem "TextLabel" { Text = "A1" }, q.Elem "TextLabel" { Text = "A2" } })
const slotB = q.Slot<<Instance>>({ q.Elem "TextLabel" { Text = "B1" } })
const panel = q.Elem "Frame" {
	q.Elem "TextLabel" { Text = "머리" },
	slotA,
	slotB,
}
print(slotA.Offset:Get(), slotB.Offset:Get())
--> 1 3

slotA:Add(q.Elem "TextLabel" { Text = "A3" })
print(slotB.Offset:Get())
--> 4
```

**더 알고 싶다면** — [Quadnomicon 2](/quadnomicon/02-slot-prefix-sum-tree/)

---

## `slot:Add(element, index?)`

원소를 넣습니다.

```luau
Add: (self: Slot<T>, element: SlotElement<T>, index: number?) -> number
```

| 인자 | 설명 |
|---|---|
| `element` | 넣을 원소 |
| `index` | 넣을 자리. 1부터 `n + 1`까지이고, 생략하면 끝에 넣습니다. |

원소가 들어간 번호를 돌려줍니다. 이 슬롯은 손으로 넣고 빼는 슬롯이 됩니다.

놓인 슬롯은 한 번 바꿀 때마다 길이에 비례하는 시간이 듭니다. `:Remove`, `:Replace`, `:Move`, `:Swap`, `:Extract`도 같습니다. 여럿을 넣고 뺄 때는 [`:Splice`](#slotspliceindex-removecount-newelements)로 한 번에 합니다.

**하면 안 되는 것**

- 슬롯을 자기 자신이나 자기 안의 슬롯에 넣지 않습니다. [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켰을 때만 넣는 줄에서 막습니다. 그 뒤의 넣고 빼기나 파괴에서 까닭 모를 스택 오버플로나 quad 안쪽의 에러가 나면, `q.debug`를 켜고 다시 돌려 봅니다.
- 이 슬롯이 놓인 인스턴스나 그 조상을 원소로 넣지 않습니다. 막지 않으며, Roblox에서는 엔진 에러가 나고 그 슬롯은 더 쓸 수 없습니다.
- `State<T>`를 거쳐 순환을 만들지 않습니다. 슬롯을 넣어 둔 `State<T>`에 그 슬롯이나 조상을 `:Set`하는 것, 값이 `nil`인 같은 `State<T>`를 두 자리에 넣는 것이 그 예입니다. 슬롯을 놓는 줄이나 `:Set` 줄에서 `Quad0156`이나 `Quad0173`이 나면 이것을 봅니다.
- `State<T>`가 자기 자신을 담는 사슬(`st:Set(st)`)을 만들지 않습니다. `q.debug`를 켜면 막습니다. 꺼 둔 채 까닭 모를 스택 오버플로가 나면 이것을 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0236`](/reference/errors/03-slot/#quad0236) | `index`가 1부터 `n + 1` 밖일 때 |
| [`Quad0168`](/reference/errors/03-slot/#quad0168) | `index`가 양의 정수가 아닐 때 |
| [`Quad0170`](/reference/errors/03-slot/#quad0170) | 이미 이 슬롯에 있는 원소일 때. 순서를 바꾸려면 `:Move`나 `:Swap`을 씁니다. |
| [`Quad0156`](/reference/errors/03-slot/#quad0156) | 이미 다른 자리에 있는 원소일 때 |
| [`Quad0219`](/reference/errors/07-roblox/#quad0219) | quad가 만들지 않은 인스턴스일 때 |
| [`Quad0173`](/reference/errors/03-slot/#quad0173) | `q.debug`를 켰고, 자기 자신이나 자기 안의 슬롯에 넣을 때 |
| [`Quad0070`](/reference/errors/02-dispatch-bookkeeping/#quad0070) | `q.debug`를 켰고, 자기 자신을 담는 `State<T>`를 넣을 때 |

**예시**

```luau
const slot = q.Slot<<Instance>>()
const root = q.Elem "Frame" { slot }
slot:Add(q.Elem "TextLabel" { Text = "끝에" })
print(slot:Add(q.Elem "TextLabel" { Text = "앞에" }, 1), #root:GetChildren())
--> 1 2
```

---

## `slot:Remove(index)`

그 번호의 원소를 빼고 파괴합니다.

```luau
Remove: (self: Slot<T>, index: number) -> ()
```

`index`는 1부터 `n`까지입니다. 살린 채 꺼내려면 [`:Extract`](#slotextractindex-newelement)를 씁니다. `State<T>`로 넣은 원소는 파괴하지 않고 자리에서만 내립니다.

---

## `slot:Replace(index, newElement)`

그 번호의 원소를 새 원소로 바꾸고, 옛 원소를 파괴합니다.

```luau
Replace: (self: Slot<T>, index: number, newElement: SlotElement<T>) -> ()
```

옛 원소를 살려 받으려면 `:Extract(index, newElement)`를 씁니다. `:Replace(i, slot:Get(i))`처럼 같은 원소로 바꾸면 [`Quad0170`](/reference/errors/03-slot/#quad0170)입니다.

---

## `slot:Extract(index, newElement?)`

그 번호의 원소를 파괴하지 않고 꺼냅니다.

```luau
Extract: (self: Slot<T>, index: number, newElement: SlotElement<T>?) -> SlotItem<T>
```

| 인자 | 설명 |
|---|---|
| `index` | 꺼낼 자리. 1부터 `n`까지입니다. |
| `newElement` | 주면 그 자리를 이 원소로 채웁니다. 생략하면 그 자리가 없어집니다. |

꺼낸 원소를 돌려줍니다. `State<T>`로 넣었으면 그 `State<T>`가 나옵니다. 꺼낸 원소는 다른 슬롯에 넣거나 `q.dispose`로 파괴할 수 있습니다.

**예시**

```luau
const slot = q.Slot<<Instance>>({ q.Elem "Frame" {}, q.Elem "Frame" {} })
const taken = slot:Extract(1)
const other = q.Slot<<Instance>>()
other:Add(taken)
print(other:IndexOf(taken), slot:IndexOf(taken))
--> 1 nil
```

**더 알고 싶다면** — [Quadnomicon 5](/quadnomicon/05-non-destructive-portal-and-ownership/)

---

## `slot:ExtractAll()`

원소를 모두 파괴하지 않고 꺼내 비웁니다.

```luau
ExtractAll: (self: Slot<T>) -> { SlotItem<T> }
```

꺼낸 원소를 순서대로 담은 배열을 돌려줍니다. 원소마다 `:Extract`를 부르는 것보다 쌉니다.

---

## `slot:Splice(index, removeCount, ...newElements)`

한 구간을 꺼내고 그 자리에 원소를 넣는 일을 한 번에 합니다.

```luau
Splice: (self: Slot<T>, index: number, removeCount: number, ...SlotElement<T>) -> { SlotItem<T> }
```

| 인자 | 설명 |
|---|---|
| `index` | 시작 자리. 1부터 `n + 1`까지입니다. |
| `removeCount` | 꺼낼 개수. 실제로 있는 만큼까지입니다. |
| `...newElements` | 그 자리에 넣을 원소 |

꺼낸 원소의 배열을 돌려줍니다. 꺼낸 원소는 파괴되지 않습니다.

여럿을 넣고 뺄 때 쓰는 길입니다. 같은 호출에서 꺼내는 원소를 다시 넣어도 됩니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0174`](/reference/errors/03-slot/#quad0174) | `removeCount`가 남은 개수보다 클 때 |

**예시**

```luau
const slot = q.Slot<<Instance>>({ q.Elem "Frame" {}, q.Elem "Frame" {}, q.Elem "Frame" {} })
const host = q.Elem "Frame" { slot }
const removed = slot:Splice(2, 1, q.Elem "Frame" {}, q.Elem "Frame" {})
print(#removed, slot.Length:Get())
--> 1 4
```

---

## `slot:Clear()`

원소를 모두 파괴하고 비웁니다.

```luau
Clear: (self: Slot<T>) -> ()
```

파괴하지 않고 비우려면 [`:ExtractAll()`](#slotextractall)을 씁니다.

**하면 안 되는 것**

- 원소의 뒤처리(`Effect`의 뒤처리, `q.OnDestroyed`)에서 에러를 내지 않습니다. 에러가 나면 그 슬롯의 `Length`가 더 바뀌지 않습니다.

---

## `slot:Move(oldIndex, newIndex)`

원소의 자리를 옮깁니다.

```luau
Move: (self: Slot<T>, oldIndex: number, newIndex: number) -> ()
```

두 번호 모두 1부터 `n`까지입니다. 파괴하지 않습니다.

Roblox에서는 이것으로 화면에 보이는 순서가 바뀌지 않습니다. 바뀌는 것은 슬롯 안의 번호(`:Get`, `:IndexOf`, 이후 넣을 자리)와 안쪽 슬롯의 `Offset`입니다. 보이는 순서는 `LayoutOrder`를 같이 바꿉니다.

---

## `slot:Swap(indexA, indexB)`

두 원소의 자리를 맞바꿉니다.

```luau
Swap: (self: Slot<T>, indexA: number, indexB: number) -> ()
```

같은 번호를 두 번 주면 아무 일도 하지 않습니다. Roblox에서 보이는 순서는 `:Move`처럼 `LayoutOrder`가 정합니다.

---

## `slot:Get(index)`

그 번호의 원소를 돌려줍니다.

```luau
Get: (self: Slot<T>, index: number) -> SlotItem<T>?
```

번호가 범위 밖이면 `nil`입니다. 읽기만 하므로 슬롯의 방식을 정하지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0175`](/reference/errors/03-slot/#quad0175) | `index`가 숫자가 아닐 때 |

---

## `slot:IndexOf(element)`

원소의 번호를 돌려줍니다.

```luau
IndexOf: (self: Slot<T>, element: SlotElement<T>) -> number?
```

없으면 `nil`입니다. `State<T>`로 넣은 원소는 그 `State<T>`로 찾습니다. `:Extract`나 `:Remove`에 넘길 번호를 구할 때 씁니다.

---

## `slot:WhenIdle(fn)`

슬롯이 하던 일이 끝나면 `fn`을 부릅니다. 하던 일이 없으면 바로 부릅니다.

```luau
WhenIdle: (self: Slot<T>, fn: (slot: Slot<T>) -> ()) -> ()
```

| 인자 | 설명 |
|---|---|
| `fn` | 이 슬롯을 받는 함수 |

하던 일은 이 슬롯이나 그 안의 슬롯이 놓이는 중, 원소를 붙이거나 떼는 중, 파괴되는 중을 말합니다. 그 사이에 이 슬롯을 넣고 빼면 [`Quad0167`](/reference/errors/03-slot/#quad0167)이 납니다. 그 사이에 불린 콜백(`q.OnDestroyed`, `q.OnChange "Frame" "Parent"`, 놓이는 중에 불린 `Observer`)이 이 슬롯을 고쳐야 할 때 씁니다.

**`fn`이 불리는 때**

- 하던 일이 없으면 `:WhenIdle`이 돌아오기 전에 불립니다.
- 하던 일이 있으면 그 일이 끝난 직후에 불립니다. 안쪽 슬롯이 하던 일이면 그 일이 끝나고 `Length`가 바뀐 뒤입니다.
- `task.defer`를 쓰지 않습니다. 바깥의 넣고 빼기가 돌아올 때는 `fn`이 이미 불렸습니다. 신호 설정(Deferred, Immediate)에 상관없이 같은 코드로 됩니다.
- 건 순서대로 불립니다. `fn` 안에서 다시 `:WhenIdle`을 부르면 바로 불립니다.
- 파괴된 슬롯은 하던 일이 없는 것으로 칩니다. 파괴되는 중에 걸면 파괴가 끝난 뒤에, 이미 파괴됐으면 바로 불립니다. 그 안에서 넣고 빼면 `Quad0140`입니다.
- `:List`나 `:Single`을 건 슬롯에도 씁니다. 그때 `fn`이 할 일은 데이터 `State<T>`를 바꾸는 것입니다.

**하면 안 되는 것**

- 번호를 미리 구해 두지 않습니다. 하던 일이 끝나면 번호가 달라져 있을 수 있습니다. `fn` 안에서 `slot:IndexOf(element)`로 구합니다.

**에러**

`fn`이 에러를 내면, 그 `fn`을 부른 넣고 빼기를 부른 쪽에서 납니다. 남은 요청은 다음 일이 끝날 때 불립니다. `Quad0167`로 막힌 슬롯에 건 요청은 그 슬롯이 파괴될 때까지 불리지 않습니다.

| 코드 | 때 |
|---|---|
| [`Quad0268`](/reference/errors/03-slot/#quad0268) | `fn`이 함수가 아닐 때 |

**예시**

```luau
const overlay = q.Slot<<Instance>>()
const child = q.Elem "Frame" {}
const popup = q.Elem "Frame" {
	q.OnDestroyed(function()
		overlay:WhenIdle(function(slot)
			const index = slot:IndexOf(child)
			if index then
				slot:Remove(index)
			end
		end)
	end),
}
overlay:Add(popup)
overlay:Add(child)
const host = q.Elem "Frame" { overlay }

overlay:Remove(1)
print(overlay.Length:Get())
--> 0
```

---

## `slot:List(data, updateFn, keyFn?, opts?)`

데이터 배열에 맞춰 원소를 만들고, 남은 항목은 그대로 두고, 빠진 항목은 버립니다.

```luau
List: <Item, UD>(
    self: Slot<T>,
    data: { Item } | StateMarker<{ Item }>,
    updateFn: (ctx: { Item: Item | KeyGone, Index: number, Offset: State<number>, Prev: SlotItem<T>?, UserData: UD? }) -> (any, UD?),
    keyFn: ((item: Item, index: number) -> any)?,
    opts: SlotListOpts?
) -> Slot<T>

type SlotListOpts = { read OwnsElements: boolean? }
```

| 인자 | 설명 |
|---|---|
| `data` | 항목의 배열이나 그것을 담은 `State<T>`. `State<T>`면 값이 바뀔 때마다 다시 맞춥니다. |
| `updateFn` | 항목 하나를 받아 그 자리에 둘 원소를 돌려주는 함수 |
| `keyFn` | 항목의 키를 돌려주는 함수. 생략하면 배열 번호가 키입니다. |
| `opts` | `OwnsElements = false`면 버리는 원소를 파괴하지 않습니다. 아래 절을 봅니다. |

자기 자신을 돌려줍니다. 한 슬롯에 한 번만 걸 수 있고, 손으로 넣고 뺀 슬롯(빈 `q.Slot {}` 포함)에는 걸 수 없습니다.

`opts`의 모르는 키는 무시합니다. [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 한 줄로 알려 줍니다.

**`ctx`의 필드**

`ctx`는 부를 때마다 새로 만듭니다. `updateFn` 안의 클로저가 붙잡아 두어도 다음 호출의 값으로 바뀌지 않습니다.

| 필드 | 뜻 |
|---|---|
| `ctx.Item` | 이번 항목. 지난번에 있다가 이번에 빠진 키에는 [`q.KeyGone`](#qkeygone)이 옵니다. |
| `ctx.Index` | 이 슬롯 안에서의 자리. 1부터 셉니다. 안쪽 슬롯이 섞이면 데이터의 번호와 다릅니다. `KeyGone`이면 0입니다. |
| `ctx.Offset` | 이 슬롯의 [`Offset`](#slotoffset). 값이 아니라 `State<number>`입니다. |
| `ctx.Prev` | 이 키로 지난번에 만든 원소. 처음이면 `nil`입니다. |
| `ctx.UserData` | 이 키의 지난 호출이 둘째로 돌려준 값 |

`ctx.Offset`에 `:Observer`를 만들었다면 원소의 숫자 키 자리에 놓거나 구독해야 계속 불립니다([지켜보기를 시작하는 두 방법](/reference/core/05-observer-effect/#지켜보기를-시작하는-두-방법)).

**`updateFn`이 돌려주는 것**

| 첫째 값 | 일어나는 일 |
|---|---|
| `ctx.Prev` | 그 원소를 그대로 둡니다. |
| 새 원소 | 그 자리에 놓습니다. `ctx.Prev`가 있었으면 그것을 파괴하고 바꿉니다. |
| `nil` 또는 `q.None` | 그 키를 버리고 원소를 파괴합니다. |
| [`q.Detach`](#qdetach) | 원소를 트리에서 떼되 파괴하지 않고 슬롯이 들고 있습니다. |

둘째 값은 그 키의 다음 `ctx.UserData`가 됩니다. `KeyGone` 호출에서 돌려준 둘째 값도 남습니다. 같은 키가 다시 오면 `ctx.Prev`는 `nil`, `ctx.UserData`는 그 값으로 옵니다.

**`updateFn`이 불리는 때**

- 슬롯이 놓일 때와, 그 뒤 `data`가 바뀔 때마다 불립니다. 화면에는 한 번 맞춘 뒤의 모습만 나옵니다.
- 먼저 모든 항목의 키를 구해 검사합니다. `nil` 키나 겹치는 키가 있으면 `updateFn`은 하나도 불리지 않습니다.
- 그 뒤 항목마다 한 번, 빠진 키마다 `q.KeyGone`으로 한 번 불립니다.
- 이 호출들의 순서는 정해져 있지 않습니다.
- 한 번 맞출 때마다 바뀐 항목 수와 상관없이 전체 항목 수에 비례하는 시간이 듭니다.

**키**

- 키는 원소의 신원입니다. 키가 바뀐 항목은 원소를 새로 만듭니다. 원소를 다른 키로 옮기는 길은 없습니다.
- 키는 Luau 테이블의 키처럼 비교합니다. `0`과 `-0`은 같고, `1`과 `"1"`은 다릅니다.
- 같은 항목에는 매번 같은 키를 돌려줍니다. 매번 새 테이블이나 난수를 돌려주면 에러는 없지만, 매번 모든 원소를 새로 만들고 옛 원소를 버립니다.

**하면 안 되는 것**

- `updateFn`에서 다른 키의 호출이 먼저 불렸는지에 기대지 않습니다. 자기 항목만 보고 원소를 돌려줍니다.
- 한 번 맞추는 중에 다른 키의 원소나 그 원소를 담은 `State<T>`를 돌려주지 않습니다. `updateFn`이 돌려준 원소에서 `Quad0156`이 나면, 다른 키의 원소를 돌려주고 있지 않은지 봅니다.
- 버리는 키에서 둘째 값을 돌려주지 않습니다. 그 키가 다시 오지 않으면 `:List`가 사는 동안 붙잡혀 있습니다.
- `data` 배열 중간에 `nil`을 두지 않습니다. 구멍 뒤의 항목은 빠진 것으로 쳐서 원소가 파괴될 수 있습니다. 항목을 빼려면 `table.remove`로 배열을 다시 채웁니다. `q.debug`를 켜면 파괴하기 전에 멈춥니다.
- `updateFn`에서 이 슬롯의 `data`를 `:Set`하지 않습니다. 만든 원소의 `OnChange`가 바로 불려 `data`를 바꾸는 것도 같습니다.
- `updateFn`에서 이 슬롯의 조상 슬롯을 넣고 빼지 않습니다. 자기가 만드는 원소 안의 슬롯은 됩니다. 조상은 놓이는 일이 끝난 뒤 `updateFn` 밖에서 바꾸거나 [`:WhenIdle`](#slotwhenidlefn)에 넘깁니다.
- 놓이는 중에 바로 불리는 `Observer`(그 안에서 만든 `Observer`의 첫 호출, 놓이며 바뀐 `Length`나 `Offset`을 보는 `Observer`)에서도 같습니다.
- 한 슬롯의 `Length`가 자기 앞 자리의 길이를 다시 바꾸는 고리를 만들지 않습니다. 까닭 모를 스택 오버플로가 나면, 길이를 정하는 계산이 뒤쪽 슬롯의 `Length`나 `Offset`을 읽고 있지 않은지 봅니다.

**신호 콜백 안에서**

Roblox의 `SignalBehavior`가 Immediate이면, 원소의 `Parent`가 바뀌는 신호(`q.OnChange "Frame" "Parent" (fn)`)가 넣고 빼는 도중에 불립니다. 그 콜백이 넣고 빼는 중인 슬롯이나 그 조상을 고치면 `Quad0167`입니다. Deferred에서는 콜백이 일이 끝난 뒤에 불려 해당하지 않습니다. 두 설정에서 같은 코드가 되게 하려면 [`:WhenIdle`](#slotwhenidlefn)에 넘깁니다. 형제 슬롯이나 상관없는 슬롯을 고치는 것은 됩니다.

**에러를 낸 뒤**

`updateFn`, `keyFn`, 그리고 위에서 말한 콜백이 에러를 내면 quad는 감싸 고치지 않습니다.

- 에러를 낸 슬롯부터 맨 위 조상 슬롯까지, 그 뒤의 넣고 빼기가 `Quad0167`로 막힙니다. 호스트 인스턴스를 `q.dispose`하고 다시 만듭니다.
- `updateFn`이 에러를 내면, 그 뒤로 그 슬롯의 `Length`가 바뀌지 않고 형제 슬롯이 옛 자리에 자식을 넣습니다.
- 처음 맞출 때 에러가 났으면, 그 뒤의 `data:Set`이 모두 무시됩니다. `:List`를 다시 걸 수도 없으니 그 슬롯은 버립니다. 아래 `Quad0142`부터 `Quad0146`까지도 처음이면 같습니다.

에러가 날 수 있는 일은 `updateFn` 밖에서 끝냅니다.

**`OwnsElements = false`**

기본은 `true`입니다. 슬롯이 버리는 원소를 파괴합니다. `false`면 버릴 때 소유만 풀고 원소를 살려 둡니다. 원소를 밖에서 관리하는 가상화 목록이나 포털이 이 옵션을 씁니다.

- 버린 원소는 다른 슬롯에 넣거나 `q.dispose`로 파괴할 수 있습니다.
- `q.Detach`는 보관이 아니라 해제입니다. 같은 키가 다시 와도 `ctx.Prev`는 `nil`입니다. 떼어 둔 원소를 다른 키가 돌려주면 그 키로 옮겨집니다.
- 슬롯 자체를 `q.dispose`하거나 부모 슬롯이 `:Remove`나 `:Clear`로 파괴하면, 슬롯은 원소를 놓고 빈 채로 살아남습니다. 다시 놓으면 `data`로 처음부터 채웁니다.
- 부모 슬롯에서 `:Extract`로 빼면 원소를 쥔 채 떨어집니다. 다른 슬롯에 넣으면 원소째 옮겨 갑니다.
- 슬롯이 놓인 채 부모 인스턴스가 파괴되면, 엔진이 자손을 지우므로 원소도 같이 파괴됩니다. 살릴 원소는 먼저 `:Extract`하거나 `data`에서 키를 뺍니다.
- 원소는 여전히 quad가 만든 것이어야 합니다([`Quad0219`](/reference/errors/07-roblox/#quad0219)).

**`--!strict`에서**

- `updateFn`의 `ctx` 인자와 돌려주는 값 둘에 타입을 적습니다. 적지 않으면 첫 `return`에서 타입이 굳어 다른 갈래가 거부됩니다.
- `ctx`의 타입은 `QuadTypes.SlotCtx<Item, UD, T>`(항목, 둘째 값, 원소의 타입)로 적습니다. 둘째 값을 쓰면 `UD`와 돌려주는 값의 둘째 자리(`: (any, RowUD?)`)에 그 타입을 적습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0148`](/reference/errors/03-slot/#quad0148) | 이미 `:List`, `:Single`, `:Lazy`를 건 슬롯일 때 |
| [`Quad0149`](/reference/errors/03-slot/#quad0149) | 손으로 넣고 뺀 슬롯일 때. 빈 `q.Slot {}`도 여기 듭니다. |
| [`Quad0166`](/reference/errors/03-slot/#quad0166) | 건 뒤에 손으로 넣고 뺄 때 |
| [`Quad0150`](/reference/errors/03-slot/#quad0150) | `updateFn`이 함수가 아닐 때 |
| [`Quad0152`](/reference/errors/03-slot/#quad0152) | `keyFn`이 함수가 아닐 때 |
| [`Quad0153`](/reference/errors/03-slot/#quad0153) | `opts`가 테이블이 아닐 때 |
| [`Quad0259`](/reference/errors/03-slot/#quad0259) | `OwnsElements`가 불리언이 아닐 때(`"false"`, `0`) |
| [`Quad0142`](/reference/errors/03-slot/#quad0142) | `data`나 그 `State<T>`의 값이 배열이 아닐 때 |
| [`Quad0143`](/reference/errors/03-slot/#quad0143) | `data`에 배열 번호가 아닌 키만 있을 때. 배열에 덧붙은 키는 `q.debug`를 켰을 때만 막습니다. |
| [`Quad0144`](/reference/errors/03-slot/#quad0144) | `keyFn`이 `nil`이나 NaN을 돌려줄 때 |
| [`Quad0145`](/reference/errors/03-slot/#quad0145) | 두 항목의 키가 같을 때 |
| [`Quad0260`](/reference/errors/03-slot/#quad0260) | `data`의 항목이 `q.KeyGone`일 때 |
| [`Quad0147`](/reference/errors/03-slot/#quad0147) | `KeyGone` 호출에서 `nil`, `q.None`, `q.Detach` 말고 다른 것을 돌려줄 때 |
| [`Quad0269`](/reference/errors/03-slot/#quad0269) | `q.debug`를 켰고 `data`에 `nil` 구멍이 있을 때 |
| [`Quad0167`](/reference/errors/03-slot/#quad0167) | `updateFn`이나 놓이는 중의 콜백에서 이 슬롯이나 조상을 넣고 뺄 때, 에러가 난 뒤 넣고 뺄 때 |

**예시**

```luau
type Row = { Id: string, Title: string }
type RowCtx = QuadTypes.SlotCtx<Row, nil, Instance>

const rows = q.Source<<{ Row }>>({ { Id = "a", Title = "첫째" } })
const slot = q.Slot<<Instance>>()

slot:List(rows, function(ctx: RowCtx): (any, nil)
	if ctx.Item == q.KeyGone then
		return nil
	end
	if ctx.Prev then
		return ctx.Prev
	end
	return q.Elem "TextLabel" { Text = (ctx.Item :: Row).Title }
end, function(item: Row)
	return item.Id
end)

const view = q.Elem "Frame" { slot }
const first = slot:Get(1)
rows:Set({ { Id = "b", Title = "둘째" }, { Id = "a", Title = "첫째" } })
print(slot.Length:Get(), slot:Get(2) == first)
--> 2 true
```

**더 알고 싶다면** — [시작하기 15장](/getting-started/15-lists/), 긴 목록은 [`Slot:List`로 긴 목록 다루기](/how-to/03-long-lists-and-windowing/)

---

## `slot:Single(state, updateFn?, opts?)`

값 하나에 맞춰 원소를 많아야 하나 둡니다.

```luau
Single: <Item, UD>(
    self: Slot<T>,
    state: Item? | StateMarker<Item?>,
    updateFn: ((ctx: { Item: Item | KeyGone, Index: number, Offset: State<number>, Prev: SlotItem<T>?, UserData: UD? }) -> (any, UD?))?,
    opts: SlotListOpts?
) -> Slot<T>
```

| 인자 | 설명 |
|---|---|
| `state` | 이 슬롯에 둘 데이터 하나나 그것을 담은 `State<T>` |
| `updateFn` | 데이터를 원소로 바꾸는 함수. 생략하면 값을 그대로 원소로 씁니다. |
| `opts` | [`:List`](#slotlistdata-updatefn-keyfn-opts)와 같습니다. |

자기 자신을 돌려줍니다. 타입 인자 `<Item, UD>`는 `:List`와 같습니다. `Item`은 데이터의 타입이고, 원소의 타입 `T`와 따로입니다.

원소가 많아야 하나인 `:List`입니다. 거는 규칙, 손으로 넣고 빼기와 섞지 못하는 것, `OwnsElements`의 뜻, `updateFn`이 받는 `ctx`와 돌려주는 것이 모두 `:List`와 같습니다. 그래서 같은 `updateFn`을 둘에 나눠 쓸 수 있습니다.

**`updateFn`이 불리는 때**

- `state`가 `State<T>`면 값이 바뀔 때마다 불립니다. `ctx.Prev`를 돌려주면 원소가 그대로 있고, 새 원소를 돌려주면 바뀝니다.
- 값이 `nil`이나 `q.None`이면 원소가 없습니다. 값이 있다가 없어지면 `ctx.Item`으로 `q.KeyGone`이 옵니다.
- 처음부터 비어 있으면 불리지 않습니다.
- 슬롯이 놓인 자리에서 내려와 있는 동안 값을 바꾸면, 옛 원소는 다시 놓일 때까지 풀리지 않습니다. 그 사이 다른 슬롯에 넣으면 `Quad0156`, `q.dispose`하면 `Quad0179`입니다.

`slot:Add(someState)`처럼 `State<T>`를 원소로 넣는 것은 `OwnsElements = false`로 `:Single`을 건 슬롯을 넣는 것과 같습니다. 그래서 값이 바뀌어 빠진 옛 원소는 파괴되지 않습니다.

**하면 안 되는 것**

- 이미 다른 자리에 있는 원소를 `:Set`하지 않습니다. 그 줄에서 `Quad0156`이 나고, 그 뒤로 그 슬롯의 `Length`가 맞지 않습니다. 그 슬롯은 버립니다.

**`--!strict`에서**

`Source<string?>` 같은 `State<T>`를 `updateFn`과 함께 넘기면, 신 솔버가 `Item`을 스스로 추론하지 못합니다(luau-lsp 1.70.1). 통과하는 꼴은 하나이고, 넷이 함께 필요합니다.

- 타입 인자를 적습니다(`:Single<<string, nil>>`).
- `ctx`에는 타입을 적지 않습니다. `QuadTypes.SlotCtx`를 적으면 실패합니다.
- 돌려주는 값 둘에 타입을 적습니다.
- `ctx.Item`을 캐스트합니다. `KeyGone`과 비교해도 타입이 좁혀지지 않습니다.

`ctx.Offset`을 쓰려면 타입을 적은 지역 변수로 먼저 받습니다. 적은 타입 인자가 `state`의 값 타입과 맞는지는 검사되지 않습니다. `updateFn`을 생략할 때는 해당하지 않습니다. 그때 `Item`은 원소의 타입이고, 다른 값을 넘기면 런타임에 `Quad0240`이 납니다.

```luau
const cur = q.Source<<string?>>(nil)
const label = q.Slot<<Instance>>()
label:Single<<string, nil>>(cur, function(ctx): (TextLabel?, nil)
	if ctx.Item == q.KeyGone then
		return nil, nil
	end
	const offset: q.State<number> = ctx.Offset
	return q.Elem "TextLabel" {
		Text = ctx.Item :: string,
		LayoutOrder = offset:Compute(function(o: q.StateData<number>)
			return o:Get() + 1
		end),
	}, nil
end)
```

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0154`](/reference/errors/03-slot/#quad0154) | `updateFn`이 함수가 아닐 때 |
| [`Quad0156`](/reference/errors/03-slot/#quad0156) | 이미 다른 자리에 있는 원소를 `:Set`할 때 |

나머지는 [`:List`](#slotlistdata-updatefn-keyfn-opts)와 같습니다.

**예시**

```luau
const current = q.Source<<Instance?>>(nil)
const slot = q.Slot<<Instance>>():Single(current)
const host = q.Elem "Frame" { slot }

const a = q.Elem "TextLabel" { Text = "화면 A" }
current:Set(a)
print(#host:GetChildren())
--> 1
current:Set(q.Elem "TextLabel" { Text = "화면 B" })
print(#host:GetChildren(), a.Parent)
--> 1 nil
current:Set(nil)
print(#host:GetChildren())
--> 0
```

**더 알고 싶다면** — [시작하기 15장 5절](/getting-started/15-lists/#5-원소가-하나뿐일-때--single), [Quadnomicon 5](/quadnomicon/05-non-destructive-portal-and-ownership/)

---

## `slot:Lazy(fn)`

슬롯이 처음 놓일 때 한 번 내용을 짓는 함수를 겁니다.

```luau
Lazy: (self: Slot<T>, fn: () -> (SlotElement<T> | None)?) -> Slot<T>
```

| 인자 | 설명 |
|---|---|
| `fn` | 이 슬롯의 내용을 하나 돌려주는 함수. 원소, `State<T>`, 원소 여럿을 담은 슬롯, `nil`이나 `q.None`을 돌려줄 수 있습니다. |

자기 자신을 돌려줍니다. `fn`이 돌려준 것은 [`:Add`](#slotaddelement-index)로 넣은 것과 같이 다룹니다.

Luau는 인자를 먼저 계산하므로, 컴포넌트에 넘긴 자식은 그 컴포넌트의 본문보다 먼저 지어집니다. 컴포넌트가 본문에서 무언가(예: [`q.Context`](/reference/sugar/01-context/)에 넣는 값)를 채운 뒤에 내용을 지어야 하면, 내용을 `q.Slot():Lazy(fn)`으로 넘깁니다. 받는 컴포넌트는 평범한 슬롯으로 받아 자리에 놓기만 합니다.

**`fn`이 불리는 때**

- 거는 순간이 아니라, 슬롯이 처음 놓일 때 한 번 불립니다. 이미 놓인 빈 슬롯에 걸면 바로 불립니다.
- 같은 부모의 `PreRef`는 배열의 어디에 있든 먼저 채워집니다. `fn`은 그 뒤, 부모가 이 슬롯의 자리를 처리할 때 불립니다.
- 다시 불리지 않습니다. 떼었다 다시 놓아도 처음 지은 것이 그대로 붙습니다. 다시 지으려면 새 슬롯을 만듭니다.
- `fn` 안에서 읽은 `State<T>`가 바뀌어도 다시 짓지 않습니다. 바뀌는 내용은 `State<T>`를 돌려주거나 [`:Single`](#slotsinglestate-updatefn-opts)을 씁니다.

지은 원소는 이 슬롯이 소유합니다. 슬롯이 파괴되면 같이 파괴됩니다. 놓이기 전에 지은 것을 꺼내는 길은 없습니다.

**하면 안 되는 것**

- `fn`에서 이 슬롯의 조상 슬롯을 넣고 빼지 않습니다. `:List`의 `updateFn`과 같은 규칙입니다. 자기가 돌려줄 원소와 그 안의 슬롯은 지어도 됩니다.
- `fn`에서 에러를 내지 않습니다. 에러는 슬롯을 놓은 쪽으로 그대로 나가고, 다음에 놓일 때 `fn`을 다시 부르지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0271`](/reference/errors/03-slot/#quad0271) | `fn`이 함수가 아닐 때 |
| [`Quad0272`](/reference/errors/03-slot/#quad0272) | `fn`이 값을 둘 이상 돌려줄 때. 여럿은 `q.Slot { … }`에 담아 하나로 돌려줍니다. `fn`이 만든 원소는 치워지지 않고 남습니다. |
| [`Quad0148`](/reference/errors/03-slot/#quad0148), [`Quad0149`](/reference/errors/03-slot/#quad0149), [`Quad0166`](/reference/errors/03-slot/#quad0166) | [`:List`](#slotlistdata-updatefn-keyfn-opts)와 같습니다. |
| [`Quad0167`](/reference/errors/03-slot/#quad0167) | `fn`에서 조상 슬롯을 넣고 뺄 때 |

**예시**

```luau
local built = false
const content = q.Slot<<Instance>>():Lazy(function()
	built = true
	return q.Elem "TextLabel" { Text = "내용" }
end)
print(built)
--> false

const host = q.Elem "Frame" { content }
print(built, #host:GetChildren())
--> true 1
```

**더 알고 싶다면** — 미뤄 두었다 필요할 때 계산하는 것은 [시작하기 20장](/getting-started/20-laziness/)

---

## `q.Detach`

`updateFn`이 돌려주는 값입니다. 원소를 트리에서 떼되, 파괴하지 않고 슬롯이 들고 있게 합니다.

```luau
Detach: Detach -- { read __quadDetach: true }
```

- 같은 키가 다시 오면 떼어 둔 원소가 `ctx.Prev`로 옵니다. 그것을 돌려주면 그대로 다시 붙습니다.
- 뗄 때 원소의 뒤처리는 불리지 않습니다.
- 떼어 둔 원소의 주인은 슬롯입니다. 슬롯이 파괴될 때, 그리고 슬롯이 놓인 인스턴스가 파괴될 때 같이 파괴됩니다.
- `OwnsElements = false`인 슬롯에서는 보관이 아니라 해제입니다. 원소는 파괴되지 않고 쓰는 쪽의 손에 남으며, 같은 키가 다시 와도 `ctx.Prev`는 `nil`입니다.

`updateFn`이 돌려준 값이 `q.Detach`와 같은 값인지로 가립니다. 정의는 [생명주기와 센티널](/reference/core/10-lifetime-sentinels/)에도 있습니다.

**예시**

```luau
type Tab = { Id: string }
type TabCtx = QuadTypes.SlotCtx<Tab, nil, Instance>

const tabs = q.Source<<{ Tab }>>({ { Id = "a" }, { Id = "b" } })
const slot = q.Slot<<Instance>>()
slot:List(tabs, function(ctx: TabCtx): (any, nil)
	if ctx.Item == q.KeyGone then
		return q.Detach
	end
	return ctx.Prev or q.Elem "Frame" {}
end, function(item: Tab)
	return item.Id
end)

const box = q.Elem "Frame" { slot }
const b = box:GetChildren()[2]
tabs:Set({ { Id = "a" } })
print(#box:GetChildren(), b.Parent)
--> 1 nil
tabs:Set({ { Id = "a" }, { Id = "b" } })
print(box:GetChildren()[2] == b)
--> true
```

**더 알고 싶다면** — [시작하기 15장 4절](/getting-started/15-lists/#4-잠시-떼어-두기--qdetach), [`Slot:List`로 긴 목록 다루기](/how-to/03-long-lists-and-windowing/)

---

## `q.KeyGone`

지난번에 있다가 이번 데이터에서 빠진 키마다, `updateFn`의 `ctx.Item`으로 오는 값입니다.

```luau
KeyGone: KeyGone -- { read __quadKeyGone: true }
```

그 키의 원소를 어떻게 할지 정하라는 뜻입니다. 이때 `ctx.Index`는 0입니다.

- 돌려줄 수 있는 것은 `nil`이나 `q.None`(파괴), `q.Detach`(보관) 둘뿐입니다.
- `updateFn`의 첫 줄에서 `ctx.Item == q.KeyGone`으로 가르는 것이 보통입니다. 예시는 [`:List`](#slotlistdata-updatefn-keyfn-opts)에 있습니다.
- `data`의 항목으로 넣지 않습니다.

정의는 [생명주기와 센티널](/reference/core/10-lifetime-sentinels/)에도 있습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0147`](/reference/errors/03-slot/#quad0147) | 이 호출에서 다른 것을 돌려줄 때 |
| [`Quad0260`](/reference/errors/03-slot/#quad0260) | `data`의 항목이 `q.KeyGone`일 때 |

---

## `q.dispose(value)`

슬롯이나 인스턴스를 파괴합니다. quad가 다루는 값을 안전하게 파괴하는 길은 이것 하나입니다.

```luau
dispose: (value: any) -> ()
```

| 인자 | 설명 |
|---|---|
| `value` | 파괴할 슬롯이나 인스턴스 |

돌려주는 것은 없습니다. 슬롯을 주면 안쪽 슬롯과 원소까지 통째로 파괴합니다.

- 아직 자리에 들어 있는 값은 파괴하지 않고 에러를 냅니다. 먼저 꺼냅니다.
- 숫자 키 자리의 `Source<T>`가 쥔 값이면 [`:SetAndDispose(v)`](/reference/core/02-source/#sourcesetanddisposev)가 꺼내기와 파괴를 한 번에 합니다.
- quad가 만든 값인지는 보지 않습니다. `Instance.new`나 `:Clone()`으로 만들어 어느 자리에도 놓지 않은 인스턴스도 파괴합니다.

생명주기 쪽에서 본 설명은 [생명주기와 센티널](/reference/core/10-lifetime-sentinels/)에 있습니다.

**하면 안 되는 것**

- 자리에 들어 있는 인스턴스를 `Destroy()`로 직접 파괴하지 않습니다. 자식 수와 `Length`가 맞지 않으면, 어딘가에서 `Destroy()`를 직접 부르고 있지 않은지 봅니다.
- 다른 quad 모듈이 자리에 놓은 인스턴스를 이쪽 `q.dispose`로 파괴하지 않습니다. 막지 못합니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0178`](/reference/errors/03-slot/#quad0178) | `value`가 `nil`일 때 |
| [`Quad0179`](/reference/errors/03-slot/#quad0179) | 아직 자리에 들어 있을 때. 손으로 넣은 슬롯이면 `:Remove`나 `:Extract`, `:List`면 `data`에서 키를 빼고, 숫자 키 자리의 `State<T>`면 `:Set(nil)`합니다. |
| [`Quad0180`](/reference/errors/03-slot/#quad0180) | 슬롯도 인스턴스도 아닐 때 |
| [`Quad0106`](/reference/errors/06-module-backend/#quad0106) | 다른 quad 모듈이 만든 슬롯이나 `State<T>`일 때 |

**예시**

```luau
const slot = q.Slot<<Instance>>({ q.Elem "Frame" {} })
const host = q.Elem "Frame" { slot }
const taken = slot:Extract(1)
q.dispose(taken)
print(#host:GetChildren(), slot.Length:Get())
--> 0 0

const spare = q.Slot<<Instance>>({ q.Elem "Frame" {}, q.Elem "Frame" {} })
q.dispose(spare)
```

**더 알고 싶다면** — [시작하기 11장 6절](/getting-started/11-slot/#6-안전하게-파괴하기--qdispose), [Quadnomicon 7](/quadnomicon/07-instance-identity-and-gc-philosophy/), [디버깅과 문제 해결](/how-to/10-debugging-and-troubleshooting/)

---

## 죽은 Slot과 마운트 규칙

**한 원소는 한 자리에만**

원소 하나는 한 번에 한 자리에만 들어갑니다. 슬롯의 원소, 인스턴스의 숫자 키에 적은 자식, 문자 키로 만든 자식이 모두 같은 규칙입니다. 그래서 숫자 키에 적은 자식을 `slot:Add`하거나, 슬롯의 원소를 다른 인스턴스의 숫자 키에 적으면 `Quad0156`입니다.

`q.Elem "Class" { … }`이 중간에 에러를 내면, 그 전에 놓인 자식은 반쯤 지어진 인스턴스에 앉은 채 남습니다. 같은 자식으로 다시 시도하면 `Quad0156`입니다. 자식도 새로 만들거나, `q.dispose(child.Parent)`로 그 인스턴스를 먼저 파괴합니다.

**파괴된 슬롯**

파괴된 슬롯은 되살아나지 않습니다. 다시 쓰거나, 원소로 넣거나, 자리에 놓으면 `Quad0140`입니다.

**quad 밖에서 파괴된 부모의 슬롯**

슬롯이 놓인 부모 인스턴스가 파괴되면, `Destroy()`로 했든 `q.dispose`로 했든 슬롯은 그 사실을 모릅니다. `q.Detach`로 떼어 둔 원소만 부모와 함께 파괴됩니다.

- 그 뒤에 넣은 원소는 파괴된 인스턴스에 붙고, `:List`는 데이터가 바뀌어도 다시 맞추지 않습니다. 에러는 나지 않습니다.
- 알아챌 수 있는 곳은 그 슬롯이나 원소를 `q.dispose`하거나 다른 자리에 다시 놓을 때의 에러뿐입니다.
- 화면을 지웠다면 그 슬롯도 버리고 새로 만듭니다.

**하면 안 되는 것**

- 파괴되는 중인 호스트의 슬롯을, 그 호스트의 뒤처리나 `q.OnDestroyed` 안에서 넣고 빼지 않습니다. 이미 파괴된 슬롯은 `:WhenIdle`이 바로 `fn`을 부르고, 그 안에서 넣고 빼면 `Quad0140`입니다.
- 슬롯의 순환을 만들지 않습니다([`:Add`](#slotaddelement-index)).

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0156`](/reference/errors/03-slot/#quad0156) | 이미 다른 자리에 있는 원소를 넣거나 놓을 때. 부모가 quad 밖에서 파괴된 원소를 다시 쓸 때도 납니다. |
| [`Quad0170`](/reference/errors/03-slot/#quad0170) | 이미 이 슬롯에 있는 원소를 다시 넣을 때 |
| [`Quad0140`](/reference/errors/03-slot/#quad0140) | 파괴된 슬롯을 쓸 때 |
