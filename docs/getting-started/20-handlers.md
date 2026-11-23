---
title: "20. 자리에 놓인 값은 누가 처리하나 — 핸들러 맛보기"
description: "props의 자리마다 핸들러 하나가 값을 맡고, State는 한 겹 벗겨 아래로 넘기며, 갈아 끼우면 앞의 것이 물러난다는 것을 밖에서 보이는 만큼 봅니다"
---
# [시작하기] 20. 자리에 놓인 값은 누가 처리하나 — 핸들러 맛보기

> **대상 독자**: [19. 값은 언제 흐르나](./19-laziness.md)를 끝낸 개발자
> **목표**: props의 자리 하나가 값을 어떻게 맡고 놓는지 알아, 남이 쓴 코드를 읽을 수 있게 되기

[05장](./05-tag-attr.md)에서는 숫자 키 자리에 `Tag`를 내놓는 `State<T>`를 놓아 이름표를 갈아 끼웠습니다. [11장](./11-slot.md)에서는 인스턴스를 담은 `State<T>`를 놓아 자식을 갈아 끼웠습니다. 이 장에서는 둘이 같은 원리라는 것을 봅니다.

만드는 데 꼭 필요한 장은 아닙니다. 이 장의 예제도 따로 돌려 보는 짧은 스크립트입니다.

---

## 1. 자리마다 맡는 핸들러가 있습니다

`Frame { … }`의 중괄호 안에서 quad는 키와 값 한 쌍, 곧 자리 하나씩 처리합니다. 자리마다 등록된 **핸들러**들에게 우선순위 순서로 "이 값을 맡겠느냐"고 묻고, 처음으로 맡겠다고 한 핸들러에게 넘깁니다.

```luau
-- 새 예시: 별도 스크립트
for _, handler in q.Dispatch.listHandlers() do
    print(handler.name)
end
```

`q.Dispatch.listHandlers()`는 등록된 핸들러를 우선순위 순으로 돌려줍니다.

**실행하면** `StateHandler`, `SlotHandler`, `Property`, `InstanceChild`, `Event` 같은 이름이 찍힙니다. 이름은 확인용이라 버전에 따라 바뀔 수 있습니다.

어떤 값을 누가 맡는지는 `q.Dispatch.getHandler(인스턴스, 키, 값)`으로 물어볼 수 있습니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const frame = Frame {}

print(q.Dispatch.getHandler(frame, "Name", "카드").name)              --> Property
print(q.Dispatch.getHandler(frame, 1, TextLabel {}).name)             --> InstanceChild
print(q.Dispatch.getHandler(frame, 1, q.Tag("Card")).name)            --> TagFallbackHandler
print(q.Dispatch.getHandler(frame, 1, q.Source(q.Tag("Card"))).name)  --> StateHandler
print(q.Dispatch.getHandler(frame, "Name", q.Source("카드")).name)    --> StateHandler
```

문자 키의 문자열은 `Property`가, 숫자 키의 인스턴스는 `InstanceChild`가 맡습니다. 자식 인스턴스도 특별한 것이 아니라 이 목록의 한 줄입니다. 맡겠다는 핸들러가 하나도 없으면 그 자리에서 `Quad0076` 에러가 납니다.

마지막 두 줄을 보면 `State<T>`는 숫자 키에서도 문자 키에서도 `StateHandler`가 맡습니다.

---

## 2. `State<T>`는 한 겹 벗겨 아래로 넘깁니다

`StateHandler`는 값을 어디에 쓰지 않습니다. 그 `State<T>`를 지켜보면서 지금 담긴 값을 같은 자리의 한 칸 아래로 넘깁니다. 아래 칸에서는 그 값을 누가 맡을지 처음부터 다시 묻습니다.

그래서 `State<X>`를 놓을 수 있는 자리는 `X`를 놓을 수 있는 자리와 같습니다.

- 숫자 키에 `Tag`를 놓을 수 있으니 `State<Tag>`도 놓을 수 있습니다(05장).
- 숫자 키에 인스턴스를 놓을 수 있으니 `State<Instance?>`도 놓을 수 있습니다(11장).
- `Text`에 문자열을 놓을 수 있으니 `State<string>`도 놓을 수 있습니다(03장).

`State<T>` 안에 `State<T>`를 담으면 칸이 하나 더 생길 뿐입니다.

```luau
-- 새 예시: 별도 스크립트
const TextLabel = q.Elem "TextLabel"

const a = q.Source("A")
const b = q.Source("B")
const which = q.Source(a)

const label = TextLabel { Text = which }
print(label.Text)  --> A

a:Set("A2")
print(label.Text)  --> A2

which:Set(b)
print(label.Text)  --> B

a:Set("A3")
print(label.Text)  --> B
```

**실행하면** `which`가 `b`로 바뀐 뒤로는 `a`를 바꿔도 라벨이 그대로입니다. `which`가 바뀔 때 `a`를 지켜보던 아래 칸이 통째로 물러났기 때문입니다.

---

## 3. 갈아 끼우면 앞의 것이 물러납니다

물러나는 것이 지켜보기 하나뿐이면 신경 쓸 일이 없습니다. 하지만 `Effect`처럼 뒤처리가 딸린 것을 자리에 놓았다면, 물러날 때 그 뒤처리가 도는지가 중요합니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"

const count = q.Source(0)

local function makeEffect(name)
    return q.Effect(function()
        print(`{name} 실행 {count:Get()}`)
        return function()
            print(`{name} 정리`)
        end
    end, count)
end

const which = q.Source(makeEffect("A"))  --> A 실행 0
const host = Frame { which }

count:Set(1)
--> A 정리
--> A 실행 1

which:Set(makeEffect("B"))
--> B 실행 1
--> A 정리

count:Set(2)
--> B 정리
--> B 실행 2
```

**실행하면** `which`를 `B`로 바꿀 때 `A 정리`가 한 번 찍히고, 그 뒤로는 `count`를 바꿔도 `A`가 돌지 않습니다. `B 실행 1`이 먼저 찍히는 것은 `B`가 만들어질 때 한 번 돌기 때문입니다(19장 3절).

다른 값도 물러날 때 저마다 할 일을 합니다.

| 물러나는 것 | 일어나는 일 |
|---|---|
| `Effect` | 뒤처리가 한 번 돕니다 |
| `Observer` | 그때부터 멈춥니다 |
| `Ref<T>` | 비워집니다 |
| 자식 인스턴스 | 트리에서 떼어지기만 하고 파괴되지 않습니다(11장 6절) |
| `Attr` | 심어 둔 값은 엔진에 그대로 남습니다. 지우려면 05장처럼 `q.None`을 보냅니다 |

인스턴스를 `Destroy()`할 때는 이렇게 자리마다 물러나지 않고 통째로 정리됩니다. `Effect`의 뒤처리가 그때도 한 번 도는 것은 08장에서 본 대로 인스턴스에 묶여 있기 때문입니다.

---

## 4. 남이 쓴 코드를 읽을 때

`Frame { someState }` 같은 줄을 만나면, `someState`가 무엇을 내놓는지만 보면 됩니다. `Tag`를 내놓으면 이름표 자리이고, 인스턴스를 내놓으면 자식 자리입니다.

처음 보는 값이 자리에 놓여 있어도 같습니다. 핸들러 목록은 고정된 것이 아니라 등록되는 것이라, 그 값은 어딘가에서 등록된 핸들러 하나가 맡고 있습니다.

---

## 이해 점검

```quiz
# 자리에 놓인 State

숫자 키 자리에 `State<Tag>`를 놓으면 무슨 일이 일어나나요?

- [ ] 숫자 키 자리는 인스턴스만 받으므로 에러가 납니다
- [ ] `Tag`를 맡는 핸들러가 `State<Tag>`를 그대로 받아 처리합니다
- [x] `StateHandler`가 맡아, 지금 담긴 `Tag`를 같은 자리의 한 칸 아래로 넘깁니다

`State<X>`를 놓을 수 있는 자리는 `X`를 놓을 수 있는 자리와 같습니다. 벗긴 `Tag`는 아래 칸에서 `Tag`를 맡는 핸들러에게 갑니다.
```

```quiz
# 자리를 떠나는 Effect

숫자 키 자리에 놓인 `State<Effect>`를 다른 `Effect`로 바꾸면, 떠나는 `Effect`는 어떻게 되나요?

- [x] 뒤처리가 한 번 돌고, 그 뒤로는 다시 돌지 않습니다
- [ ] 뒤처리 없이 조용히 버려집니다
- [ ] 계속 살아 있다가 인스턴스가 파괴될 때 뒤처리가 돕니다

자리를 떠나는 것은 그 자리에서 물러나며 할 일을 합니다. `Effect`에게는 그것이 뒤처리입니다.
```

---

## 더 알고 싶다면

- 핸들러 레코드, 물러날 때 부르는 함수의 계약, 우선순위, 핸들러를 직접 등록하는 예 — [레퍼런스: 디스패치 핸들러 계약](../reference/extend/02-dispatch-handler-contract.md)
- 자리의 칸이 어떻게 쌓이고 값이 바뀔 때 어디까지 다시 도는지 — [Quadnomicon Vol. 8](../quadnomicon/08-extensible-dispatch-engine.md)
- `Tag`와 `Attr`가 갈아 끼워질 때의 규칙, 에러 문구 — [레퍼런스: `Tag` / `Attr`](../reference/core/09-tag-attr.md)
- `Ref<T>`가 자리에서 물러날 때 — [레퍼런스: `Ref`](../reference/core/07-ref.md)
