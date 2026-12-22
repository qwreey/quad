---
title: "13. 컴포넌트에 타입 붙이기"
description: "--!strict에서 컴포넌트의 props와 돌려주는 값에 타입을 붙이고, 넘겨받는 자리는 마커 타입으로 받습니다"
---
# [시작하기] 13. 컴포넌트에 타입 붙이기

> **대상 독자**: [12. 컴포넌트로 쪼개기](./12-components.md)를 끝낸 개발자  
> **목표**: `--!strict`에서 Counter와 Checkbox에 타입 붙이기

지금까지 예제는 타입을 적지 않았습니다. 타입을 적지 않으면 props를 잘못 넘겨도 타입 검사로 잡히지 않습니다. 이번에는 타입을 붙여 그런 실수를 잡을 수 있게 만듭니다.

---

## 1. 설정 모듈에서 타입 꺼내기

```luau skip
export type StateMarker<T> = QuadTypes.StateMarker<T>
export type SourceMarker<T> = QuadTypes.SourceMarker<T>
export type SlotMarker<T> = QuadTypes.SlotMarker<T>
export type SlotElement<T> = QuadTypes.SlotElement<T>
export type RefInMarker<T> = QuadTypes.RefInMarker<T>
export type RefOutMarker<T> = QuadTypes.RefOutMarker<T>
export type RefMarker<T> = QuadTypes.RefMarker<T>
export type ModifierInto<C> = QuadRobloxModule.ModifierInto<C>
```

01장의 설정 모듈이 `State<T>`를 다시 내보내 `q.State<number>`처럼 적게 했듯이, 컴포넌트에 쓸 마커 타입 여덟을 더합니다. 하나하나는 아래에서 봅니다.

`ModifierInto<C>`는 quad_roblox 패키지가 내보내므로, 그 패키지를 통째로 받아 둡니다.

```luau collapse={5-16}
--!strict
-- 새 파일: ReplicatedStorage/Client/UI/Quad — 01장의 설정 모듈에 마커 타입 여덟을 더한 것
const Quad = require("@game/ReplicatedStorage/roblox_packages/quad_base")
const QuadRobloxModule = require("@game/ReplicatedStorage/roblox_packages/quad_roblox")
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")

export type State<T> = QuadTypes.State<T>
export type Source<T> = QuadTypes.Source<T>
export type Slot<T> = QuadTypes.Slot<T>
export type StateData<T> = QuadTypes.StateData<T>
export type Provider<T> = QuadTypes.Provider<T>
export type Context = QuadTypes.Context
export type Ref<T> = QuadTypes.Ref<T>
export type Observer = QuadTypes.Observer
export type Effect = QuadTypes.Effect

-- 컴포넌트가 넘겨받는 자리의 타입
export type StateMarker<T> = QuadTypes.StateMarker<T>
export type SourceMarker<T> = QuadTypes.SourceMarker<T>
export type SlotMarker<T> = QuadTypes.SlotMarker<T>
export type SlotElement<T> = QuadTypes.SlotElement<T>
export type RefInMarker<T> = QuadTypes.RefInMarker<T>
export type RefOutMarker<T> = QuadTypes.RefOutMarker<T>
export type RefMarker<T> = QuadTypes.RefMarker<T>
export type ModifierInto<C> = QuadRobloxModule.ModifierInto<C>

return Quad:UseProvider(QuadRobloxModule.QuadRoblox)
```

---

## 2. props에 타입 붙이기

```luau skip
type CounterProps = {
    read Label: string,
    read Start: number?,
    read Children: q.SlotElement<Instance>?,
}

return function(props: CounterProps): Frame
```

props는 테이블 타입으로 적고, 돌려주는 값의 타입도 적습니다.

Children은 원소를 받는 자리라 `q.SlotElement<Instance>`로 적었습니다. 인스턴스, 슬롯, 그 둘을 담은 `State<T>` 원소 셋을 모두 받습니다.

`--!strict`에서는 `:Compute`에 넘기는 함수의 인자에도 타입을 적습니다. 이 자리의 타입은 `q.StateData<T>`입니다. `:Get()`만 있는 타입이라, 함수 안에서는 값을 꺼내 읽기만 합니다.

```luau collapse={3-8,21-48}
--!strict
-- 새 파일: ReplicatedStorage/Client/UI/Counter
const q = require("./Quad")

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

type CounterProps = {
    read Label: string,
    read Start: number?,
    read Children: q.SlotElement<Instance>?,
}

return function(props: CounterProps): Frame
    const count = q.Source(props.Start or 0)

    const countText = count:Compute(function(c: q.StateData<number>): string
        return `{props.Label}: {c:Get()}`
    end)

    return Frame {
        Size = UDim2.fromOffset(200, 120),
        BackgroundColor3 = Color3.fromRGB(35, 35, 42),
        UICorner = 12,

        TextLabel {
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -24, 0, 48),
            BackgroundTransparency = 1,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextScaled = true,
            Text = countText,
        },

        TextButton {
            Size = UDim2.new(1, -24, 0, 40),
            Position = UDim2.new(0, 12, 1, -52),
            BackgroundColor3 = Color3.fromRGB(0, 162, 255),
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Text = "+ 1",
            UICorner = 8,

            Activated = function()
                count:Set(count:Get() + 1)
            end,
        },

        props.Children or q.None,
    }
end
```

### 2-1. 전체형과 마커

quad의 타입은 둘로 나뉩니다. 메서드가 있는 전체형과, 메서드 없이 자리에 놓기만 하는 마커입니다. 둘은 T가 다른 값을 받는 규칙이 다릅니다.

- **불변**: T가 정확히 같아야 합니다. `Slot<Instance>` 자리에 `Slot<TextLabel>`은 들어가지 않습니다.
- **공변**: T가 더 좁은 것도 받습니다. `SlotMarker<Instance>` 자리에 `Slot<TextLabel>`이 들어갑니다.
- **반공변**: T가 더 넓은 것도 받습니다. `RefInMarker<Frame?>` 자리에 `Ref<GuiObject?>`가 들어갑니다.

| 전체형 | 마커 | 마커를 쓰는 자리 |
|---|---|---|
| `State<T>` - 불변 | `StateMarker<T>` - 공변 | 읽기만 하는 State |
| `Source<T>` - 불변 | `SourceMarker<T>` - 불변 | `:Set`까지 하는 소스(파생 State는 받지 않습니다) |
| `Slot<T>` - 불변 | `SlotMarker<T>` - 공변 | 슬롯만 받는 자리 |
|  | `SlotElement<T>` - 공변 | 원소를 받는 자리 |
| `Ref<T>` - 불변 | `RefInMarker<T>` - 반공변 | 받은 Ref를 숫자 키 자리에 놓아, quad가 인스턴스를 넣어 주는 자리 |
|  | `RefOutMarker<T>` - 공변 | Ref를 읽기만 하는 자리 |
|  | `RefMarker<T>` - 불변 | 읽고 `:Set`도 하는 자리 |
| `Modifier<C>` - 불변 | `ModifierInto<C>` - 반공변 | 받은 Modifier를 놓는 자리(C나 그 조상 클래스의 Modifier를 받습니다) |

전체형도 T가 정확히 맞으면 그대로 props 타입으로 씁니다. 마커로 받으면 더 넓게 받는 대신 메서드가 없어서, 메서드가 필요하면 3절의 `q.Marker`로 돌려받습니다.

---

## 3. 넘겨받은 값에 메서드 쓰기 — `q.Marker`

```luau skip
    const checked = q.Marker.toSource(props.Value)
```

마커에는 `:Get`이나 `:Set` 같은 메서드가 없습니다. 프로퍼티에 꽂거나 자리에 놓을 때는 그대로 쓰고, 메서드가 필요하면 `q.Marker.toSource`나 `q.Marker.toState`로 돌려받습니다. Ref 마커는 `q.Marker.toRefIn`, `toRefOut`, `toRef`입니다. 같은 값이 돌아오고, 타입만 메서드가 있는 쪽으로 바뀝니다.

```luau collapse={3-6,14-19}
--!strict
-- 새 파일: ReplicatedStorage/Client/UI/Checkbox
const q = require("./Quad")

const TextButton = q.Elem "TextButton"

type CheckboxProps = {
    read Label: string,
    read Value: q.SourceMarker<boolean>,
}

return function(props: CheckboxProps): TextButton
    const checked = q.Marker.toSource(props.Value)

    return TextButton {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = checked:Compute(function(c: q.StateData<boolean>): string
            return `{if c:Get() then "☑" else "☐"} {props.Label}`
        end),

        Activated = function()
            checked:Set(not checked:Get())
        end,
    }
end
```

부르는 쪽은 12장과 같습니다. `q.Source(false)`를 그대로 넘기면 됩니다.

---

## 4. 마커로 받는 이유

넓게 받는다는 것 말고도 마커로 받는 이유가 있습니다. 타입 검사 비용입니다.

전체형은 메서드를 여럿 가진 큰 타입입니다. props를 전체형으로 적으면, 컴포넌트를 부를 때마다 넘긴 값을 그 메서드 시그니처까지 맞춰 봅니다. 마커는 필드 한두 개뿐이라 맞춰 볼 것이 적습니다.

Luau의 타입 검사에는 한도가 있고, 그 한도는 프로젝트의 다른 코드와 함께 씁니다. 전체형으로 받는 자리가 늘면 검사가 느려지고, 한도를 넘으면 `Code is too complex to typecheck!`가 납니다.

이 한도는 [00장 3단계](./00-installation.md#3단계-타입-검사-플래그)의 플래그로 늘립니다. Studio의 스크립트 분석은 플래그를 바꿀 수 없어서, 거기서는 마커로 받는 것이 더 중요합니다.

quad도 같은 규칙을 따릅니다. 값을 받는 자리는 마커이고, 돌려주는 값은 전체형입니다.

---

## 이해 점검

```quiz
# 넓게 받는 State prop

읽기만 하는 prop을 `read Value: q.State<number | string>`으로 적었습니다. 부르는 쪽이 `q.Source(0)`을 넘기면 어떻게 되나요?

- [ ] 그대로 들어갑니다
- [x] 타입 에러가 납니다
- [ ] 실행할 때 에러가 납니다

`q.Source(0)`은 `Source<number>`이고, 전체형은 T가 정확히 같아야 해서 `number | string` 자리에 들어가지 않습니다. 넓게 받으려면 T에 공변인 `q.StateMarker<number | string>`으로 적습니다.
```

---

## 더 알고 싶다면

- 리터럴과 State를 둘 다 받는 prop, 옵셔널 자리에서 전체형 타입이 검사되지 않는 한계 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md)
- 제네릭 컴포넌트의 타입 — [확장 02. 제네릭 컴포넌트의 타입](../extend/02-generic-component-types.md)
- `q.Marker.toState` / `q.Marker.toSource` — [레퍼런스: State](../reference/core/03-state.md#qmarkertostatem)
- 원소 타입 `SlotElement<T>` — [레퍼런스: Slot](../reference/core/06-slot.md)
