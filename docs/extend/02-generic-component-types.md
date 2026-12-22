---
title: "02. 제네릭 컴포넌트의 타입"
description: "값의 타입을 제네릭으로 받는 컴포넌트(RadioButton<T>, ValueLabel<T>)에서 State props를 q.StateMarker<T>와 q.SourceMarker<T>로 받아, 부르는 줄에서 T를 추론하지 못하는 타입 에러를 피합니다"
---
# [확장] 02. 제네릭 컴포넌트의 타입

> **대상 독자**: 값의 타입을 제네릭으로 받는 컴포넌트를 라이브러리로 내놓으려는 개발자  
> **다루는 개념**: 제네릭 props의 `T` 추론, `q.StateMarker<T>`와 `q.Marker.toState`, `q.SourceMarker<T>`와 `q.Marker.toSource`, `<<T>>`로 타입 인자 주기

이 쪽의 예제는 `--!strict`로 씁니다. `q`는 [시작하기 13장](../getting-started/13-component-types.md)의 설정 모듈입니다.

---

## 1. State로 받으면 `T`를 추론하지 못합니다

라디오 버튼을 라이브러리로 만든다고 합시다. 버튼 하나는 자기가 고를 값 `Option`과, 고른 값을 담을 `Value`를 받습니다. 값의 타입은 쓰는 쪽마다 다르니 `RadioButton<T>`로 둡니다.

```luau
type BadRadioButtonProps<T> = {
    Value: q.Source<T>,
    Option: T,
    Text: string,
}
local function BadRadioButton<T>(props: BadRadioButtonProps<T>): TextButton
    return q.Elem "TextButton" {
        Text = props.Text,
        Activated = function()
            props.Value:Set(props.Option)
        end,
    }
end

const page = q.Source(1)
BadRadioButton { Value = page, Option = 2, Text = "2쪽" } -- 타입 에러
```

props를 `q.State<T>`나 `q.Source<T>`로 받으면 이렇게 부르는 줄에서 타입 에러가 납니다. 검사기가 `T`를 추론하지 못합니다.

```text
No valid instantiation could be inferred for generic type parameter T … at least: number | nil, at most: number
```

`q.State<EnumItem>` 자리에 `q.Source(Enum.EasingStyle.Quad)`가 들어가지 않는 것도 같은 문제입니다. 둘 다 Luau 타입 검사기의 한계입니다.

---

## 2. 마커로 받습니다

quad가 자기 입력 자리에 쓰는 방법을 그대로 쓰면 풀립니다. State props는 `q.StateMarker<T>`로 받고, 메서드가 필요하면 본문에서 `q.Marker.toState`로 돌려받습니다. 마커 타입은 [시작하기 13장](../getting-started/13-component-types.md) 3절에서 다룹니다.

컴포넌트가 `:Set`하는 자리는 `q.SourceMarker<T>`로 받고, 본문에서 `q.Marker.toSource`로 돌려받습니다.

```luau
-- 읽기만 하는 자리: 마커로 받고, 메서드가 필요하면 본문에서 q.Marker.toState로 State를 돌려받는다
type ValueLabelProps<T> = {
    Value: q.StateMarker<T>,
    Format: (T) -> string,
}
local function ValueLabel<T>(props: ValueLabelProps<T>): TextLabel
    const value = q.Marker.toState(props.Value)
    const text: q.State<string> = value:Compute(function(v: q.StateData<T>): string
        return props.Format(v:Get())
    end)
    return q.Elem "TextLabel" { Text = text }
end

-- 쓰는 자리: SourceMarker로 받고(파생 State는 타입에서 거부) 본문에서 q.Marker.toSource로 Source를 돌려받는다
type RadioButtonProps<T> = {
    Value: q.SourceMarker<T>,
    Option: T,
    Text: string,
}
local function RadioButton<T>(props: RadioButtonProps<T>): TextButton
    const value = q.Marker.toSource(props.Value)
    return q.Elem "TextButton" {
        Text = props.Text,
        Activated = function()
            value:Set(props.Option)
        end,
    }
end

const style = q.Source(Enum.EasingStyle.Quad)
const label = ValueLabel { Value = style, Format = function(s: Enum.EasingStyle) return s.Name end }
const linear = RadioButton { Value = style, Option = Enum.EasingStyle.Linear, Text = "Linear" } -- T = Enum.EasingStyle
RadioButton { Value = style, Option = 1, Text = "x" } -- 타입 에러: Option의 타입이 Value와 다르다
```

마커가 들어가는 자리는 이렇습니다.

- 마커는 quad의 입력 자리(`Text = props.Value`)에 그대로 넘어갑니다.
- 읽는 마커는 넓은 자리에도 들어갑니다. `q.StateMarker<EnumItem>` 자리에 `q.Source(Enum.EasingStyle.Quad)`를 넘길 수 있습니다.
- `SourceMarker<T>`에는 Source만 가진 브랜드 필드가 하나 더 있습니다. 그래서 `:Compute` 결과 같은 파생 State는 타입에서 거부됩니다.
- 캐스트로 그 검사를 건너뛴 값은 `q.Marker.toSource`가 실행 중에 던집니다.

---

## 3. 쓰는 자리의 `T`는 받는 쪽이 정합니다

읽는 마커와 달리 `SourceMarker`는 `T`에 불변입니다. 쓰는 자리에 더 좁은 Source가 들어오면, 컴포넌트가 그 Source에 맞지 않는 값을 쓰게 되기 때문입니다.

그래서 `T`는 받는 쪽이 정합니다. 넓은 경계가 필요하면 부르는 쪽이 Source를 만들 때 `q.Source<<EnumItem>>(...)`처럼 타입을 적습니다.

추론이 안 되는 호출에는 `RadioButton<<T>> { ... }`처럼 타입 인자를 줍니다.

---

## 관련

- [시작하기 13. 컴포넌트에 타입 붙이기](../getting-started/13-component-types.md) — 전체형과 마커, `q.Marker`
- [레퍼런스: State](../reference/core/03-state.md#qmarkertostatem) — `q.Marker.toState`, `q.Marker.toSource`
- [확장 01. quad 위에 라이브러리 얹기](./01-library-on-quad.md) — 타입 모듈에서 `StateMarker<T>`를 내보내는 법
- [실전 레시피 01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md) — 값이든 State든 받는 prop, `--!strict`에서 더 적는 타입
