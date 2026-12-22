---
title: Source
description: 값을 넣을 수 있는 Source<T> — q.Source(v), :Set, :SetIfChanged, :SetAndDispose, :Emit, .Revision, 그리고 State<T>에게서 물려받는 메서드
---
값을 하나 담고, 값을 바꾸면 바뀌었다고 알립니다. quad에서 `:Set`으로 값을 넣을 수 있는 것은 `Source<T>`뿐입니다. `:Compute`로 만든 [`State<T>`](/reference/core/03-state/)는 읽기만 합니다.

| 메서드 | 같은 값을 넣으면 | 옛 값 |
|---|---|---|
| `:Set(v)` | 바뀌었다고 알립니다 | 그대로 둡니다 |
| `:SetIfChanged(v)` | 아무것도 하지 않습니다 | 그대로 둡니다 |
| `:SetAndDispose(v)` | 바뀌었다고 알립니다 | 파괴합니다 |
| `:Emit()` | 값은 그대로 두고 알리기만 합니다 | 해당 없음 |

쓰는 법은 [시작하기 03장](/getting-started/03-flowing-values/)에 있습니다.

이 쪽의 항목: [`q.Source(v)`](#qsourcev) · [`source:Set(v)`](#sourcesetv) · [`source:SetIfChanged(v)`](#sourcesetifchangedv) · [`source:SetAndDispose(v)`](#sourcesetanddisposev) · [`source:Emit()`](#sourceemit) · [`source.Revision`](#sourcerevision) · [Source가 물려받는 State 메소드](#source가-물려받는-state-메소드)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

`Source<T>`를 만들고 읽고 쓰는 것, `:Compute`로 값을 이어 만드는 것은 백엔드 없이도 됩니다. `:Observer`로 만든 것을 구독하거나 인스턴스에 놓는 데부터 백엔드가 필요합니다([Observer / Effect](/reference/core/05-observer-effect/)).

---

## `q.Source(v)`

값을 담은 `Source<T>`를 만듭니다.

```luau
Source: <T>(v: T) -> Source<T>
```

| 인자 | 설명 |
|---|---|
| `v` | 처음 값. `nil`도 됩니다. 이때는 `q.Source<<number?>>(nil)`처럼 타입을 직접 적어야 `Source<number?>`가 됩니다. |

`Source<T>`를 돌려줍니다. [`Revision`](#sourcerevision)은 `0`에서 시작합니다.

**알아 둘 것**

- `q.isSource(s)`, `q.isState(s)`, `q.isEpoch(s)`가 모두 참입니다.
- `print(s)`는 `Source(<지금 값>)` 꼴로 찍힙니다. 찍는다고 계산이 일어나지는 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0181`](/reference/errors/01-core-reactive/#quad0181) | `v`가 Modifier일 때 |

**예시**

```luau
const hp = q.Source(100)
print(hp:Get()) --> 100
```

**더 알고 싶다면** — 쓰는 법은 [시작하기 03장](/getting-started/03-flowing-values/), 왜 이렇게 도는지는 [Quadnomicon Vol. 1](/quadnomicon/01-revision-and-epochmap/)

---

## `source:Set(v)`

값을 바꾸고 바뀌었다고 알립니다.

```luau
Set: (self: Source<T>, v: T) -> Source<T>
```

| 인자 | 설명 |
|---|---|
| `v` | 새 값 |

자기 자신을 돌려주므로 `hp:Set(80):Set(60)`처럼 이어 쓸 수 있습니다.

**동작**

- 같은 값을 넣어도 바뀌었다고 알립니다. 같은 값이면 넘어가게 하려면 [`:SetIfChanged(v)`](#sourcesetifchangedv)를 씁니다.
- `:Get()`은 넣은 값을 그대로 돌려줍니다. 테이블이면 사본이 아니라 같은 테이블입니다. 그 테이블을 직접 고쳤으면 [`:Emit()`](#sourceemit)으로 알립니다.

**하면 안 되는 것**

- 이 값을 지켜보는 `:Compute`, `Observer`, `Effect`가 여럿일 때 불리는 순서에 기대지 않습니다. 만든 순서대로 불린다는 약속도 없습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0181`](/reference/errors/01-core-reactive/#quad0181) | `v`가 Modifier일 때 |

**예시**

```luau
const hp = q.Source(100)
hp:Observer(function(target)
	print("hp:", target:Get())
end):Subscribe()
--> hp: 100

hp:Set(80)
--> hp: 80
hp:Set(80)
--> hp: 80
```

---

## `source:SetIfChanged(v)`

값이 지금 값과 다를 때만 `:Set(v)`을 합니다.

```luau
SetIfChanged: (self: Source<T>, v: T) -> Source<T>
```

| 인자 | 설명 |
|---|---|
| `v` | 새 값 |

자기 자신을 돌려줍니다. 값을 실제로 넣었는지와 상관없이 같습니다. 넣었는지 알아야 하면 `if v ~= src:Get() then src:Set(v) end`로 풀어 씁니다.

**같은지 보는 법**

비교는 Luau의 `==`입니다. 같으면 값도 [`Revision`](#sourcerevision)도 그대로이고 아무것도 알리지 않습니다.

| 값 | 결과 |
|---|---|
| 테이블 | 참조로 비교합니다. 직접 고친 테이블을 다시 넣으면 같다고 보고 넘어갑니다. 이때는 [`:Emit()`](#sourceemit)을 씁니다. |
| 같은 `__eq` 메타메서드를 가진 두 값 | 그 메타메서드가 같은지 정합니다. 메타메서드가 서로 다르면 다르다고 봅니다. |
| `NaN` | 자기 자신과 같지 않으므로 늘 넣습니다. |
| [`q.Tween{…}`](/reference/roblox/06-tween-animate/#qtweenopts) | 만들 때마다 새 테이블이라 목표가 같아도 늘 넣습니다. |

**쓰는 자리**

기본은 `:Set`입니다. 이 메서드는 같은 값이 돌아와 고리를 이루는 자리에 씁니다.

- [`Effect`](/reference/core/05-observer-effect/#qeffectfn-deps)가 자기가 지켜보는 값을 다듬어 되쓸 때. `:Set`으로 쓰면 같은 값에도 다시 불려 끝나지 않고 [`Quad0263`](/reference/errors/04-ref-observer-effect/#quad0263)으로 멈춥니다. `:SetIfChanged`면 값이 자리 잡는 순간 멈춥니다.
- 엔진의 프로퍼티 변경이나 입력 이벤트가 이미 들고 있는 값을 다시 넣을 때. [`q.Out`](/reference/roblox/05-onchange/#qout-class-name-src)이 안에서 이것으로 씁니다.

`Observer`의 `fn`이 자기가 지켜보는 값을 되쓰는 것은 이 메서드로 써도 정의되지 않은 동작입니다. [`state:Observer(fn)`](/reference/core/05-observer-effect/#stateobserverfn)을 봅니다.

[`q.Store`](/reference/core/04-store/)의 필드도 `Source<T>`이므로 `store.hp:SetIfChanged(v)`처럼 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0181`](/reference/errors/01-core-reactive/#quad0181) | `v`가 Modifier일 때. 지금 값과 같아도 냅니다. |

**예시**

```luau
const hp = q.Source(100)
hp:Observer(function(target)
	print("hp:", target:Get())
end):Subscribe()
--> hp: 100

hp:SetIfChanged(100)
-- 같은 값이라 불리지 않는다
hp:SetIfChanged(80)
--> hp: 80
```

---

## `source:SetAndDispose(v)`

`:Set(v)`을 한 뒤, 바뀌기 전 값을 [`q.dispose`](/reference/core/10-lifetime-sentinels/#qdisposevalue)로 파괴합니다.

```luau
SetAndDispose: (self: Source<T>, v: T) -> Source<T>
```

| 인자 | 설명 |
|---|---|
| `v` | 새 값 |

자기 자신을 돌려줍니다.

**동작**

- 옛 값을 `:Get()`으로 미리 잡아 둘 필요가 없습니다.
- 새 값이 자리에 앉아 옛 값이 자리를 비운 뒤에 파괴합니다. 앉아 있는 값을 먼저 `q.dispose`하면 [`Quad0179`](/reference/errors/03-slot/#quad0179)가 납니다.
- 같은 값을 넣어도 `:Set`처럼 바뀌었다고 알립니다.

**옛 값을 파괴하지 않는 때**

| 옛 값 | 까닭 |
|---|---|
| `nil`이나 [`q.None`](/reference/core/10-lifetime-sentinels/#qnone) | 빈 자리라 지울 것이 없습니다. 처음 채울 때도 그대로 씁니다. |
| 방금 넣은 `v`와 같은 참조 | 지우면 방금 넣은 값을 지우게 됩니다. |

그 밖의 옛 값은 `q.dispose`가 받는 대로입니다. Slot이면 트리째, Roblox Instance면 파괴합니다.

**하면 안 되는 것**

- `:Set` 전에 옛 값을 `inst:Destroy()`로 직접 지우지 않습니다. 이 메서드에 맡깁니다.
- `Source<T>`와 값이 놓인 자리 사이에 [`Debounce`](/reference/sugar/03-debounce-throttle/)나 [`Blocker`](/reference/sugar/06-blocker/)가 있으면 쓰지 않습니다. 이 메서드가 돌아올 때 옛 값이 아직 자리에 있어 `Quad0179`가 납니다. 자리가 실제로 빈 뒤에 `q.dispose`를 직접 부릅니다.

**에러**

`Quad0179`와 `Quad0180`은 값을 넣은 뒤에 납니다. 새 값은 이미 들어가 알려졌고, 되돌리지 않습니다.

| 코드 | 때 |
|---|---|
| [`Quad0181`](/reference/errors/01-core-reactive/#quad0181) | `v`가 Modifier일 때. 값도 옛 값도 그대로입니다. |
| [`Quad0180`](/reference/errors/03-slot/#quad0180) | 옛 값이 숫자, 문자열, 평범한 테이블처럼 파괴할 수 없는 값일 때 |
| [`Quad0179`](/reference/errors/03-slot/#quad0179) | 옛 값을 아직 다른 자리가 쥐고 있을 때 |

[`q.Store`](/reference/core/04-store/)의 필드도 `Source<T>`이므로 `store.panel:SetAndDispose(v)`처럼 씁니다.

**예시**

```luau
const panel = q.Source<<Instance?>>(nil)
const screen = q.Elem "Frame" { panel } -- panel에 든 Frame이 이 자리에 앉는다

panel:SetAndDispose(q.Elem "Frame" {}) -- 옛 값이 nil이라 지울 것이 없다
panel:SetAndDispose(q.Elem "Frame" {}) -- 새 Frame이 앉은 뒤 옛 Frame을 파괴한다
panel:SetAndDispose(nil) -- 자리를 비운 뒤 마지막 Frame을 파괴한다
```

---

## `source:Emit()`

값은 그대로 두고 바뀌었다고 알립니다. 담아 둔 테이블을 직접 고친 뒤에 씁니다.

```luau
Emit: (self: Source<T>) -> Source<T>
```

자기 자신을 돌려줍니다. `:Compute`로 만든 `State<T>`에는 이 메서드가 없습니다.

**예시**

```luau
const items = q.Source({ "a" })
items:Observer(function(target)
	print("개수:", #target:Get())
end):Subscribe()
--> 개수: 1

table.insert(items:Get(), "b")
-- 직접 고친 것만으로는 불리지 않는다
items:Emit()
--> 개수: 2
```

---

## `source.Revision`

값이 바뀌었는지 가려 보는 표식입니다. 바뀌었다고 알릴 때마다 달라집니다.

```luau
read Revision: number
```

- `:Set`, `:SetAndDispose`, `:Emit`을 부를 때마다 달라집니다. `:SetIfChanged`는 값을 실제로 넣을 때만 달라집니다.
- 갓 만든 `Source<T>`에서는 `0`입니다.

**하면 안 되는 것**

- 크고 작음을 비교하지 않습니다. 커지는 쪽으로 바뀐다는 약속이 없고, 32비트 범위를 돌아 작아질 수도 있습니다. 담아 둔 값과 같은지 다른지만 봅니다.

**예시**

```luau
const hp = q.Source(100)
const seen = hp.Revision
print(seen) --> 0

hp:Set(80)
print(hp.Revision ~= seen) --> true
```

**더 알고 싶다면** — [Quadnomicon Vol. 1 — Revision과 EpochMap](/quadnomicon/01-revision-and-epochmap/)

---

## Source가 물려받는 State 메소드

`Source<T>`는 `State<T>`의 한 종류입니다. `State<T>`의 메서드를 그대로 부를 수 있고, `State<T>`를 넣는 자리에 그대로 넣을 수 있습니다.

| 메서드 | 문서 |
|---|---|
| `:Get()` | [State](/reference/core/03-state/#stateget) |
| `:Compute(fn, ...deps)` | [State](/reference/core/03-state/#statecomputefn-deps) |
| `:Depend(...)` | [State](/reference/core/03-state/#statedepend) |
| `:Apply(factory)` | [State](/reference/core/03-state/#stateapplyfactory) |
| `:Observer(fn)` | [Observer / Effect](/reference/core/05-observer-effect/#stateobserverfn) |
| `:Gate(setup)` | [State](/reference/core/03-state/#stategatesetup) |

`Source<T>`의 `:Get()`은 담긴 값을 그대로 돌려줍니다. 다시 계산하는 일이 없습니다.

```luau
const hp = q.Source(100)
const label: q.State<string> = hp:Compute(function(self)
	return `HP {self:Get()}`
end)
print(label:Get()) --> HP 100
```

**더 알고 싶다면** — [State](/reference/core/03-state/), [Store](/reference/core/04-store/), [How-To 02 폼 검증](/how-to/02-form-validation-pattern/)
