---
title: Store
description: 이름 붙은 Source<T>를 한 테이블에 묶는 q.Store — 점으로 읽는 필드, :Of, :Names, 쓰지 못하는 이름
---
이미 만든 [`Source<T>`](/reference/core/02-source/) 여럿을 한 테이블에 묶습니다. `store.hp`처럼 점으로 읽고, 타입도 그대로 붙습니다. 값을 담는 새로운 것이 아니라 `Source<T>`들을 담은 테이블입니다.

| 꼴 | 없는 이름이면 | 결과 타입 |
|---|---|---|
| `store.hp` | `nil` | 넘긴 테이블의 타입 그대로 |
| `store:Of<<U>>("hp")` | 그 자리에서 만듭니다 | 부르는 쪽이 적은 `Source<U>` |

쓰는 법은 [시작하기 17장](/getting-started/17-store/)에 있습니다.

이 쪽의 항목: [`q.Store(defaults)`](#qstoredefaults) · [`store.key`](#storekey-선언된-필드) · [`store:Of<<U>>(name)`](#storeofuname) · [`store:Names()`](#storenames) · [예약 키](#예약-키)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## `q.Store(defaults)`

이름 붙은 `Source<T>`들을 담은 `Store<T>`를 만듭니다.

```luau
Store: (() -> Store<{}>) & (<T>(defaults: T) -> Store<T>)
```

| 인자 | 설명 |
|---|---|
| `defaults` | 이름마다 `Source<T>`를 하나씩 적은 테이블. 메타테이블이 없는 평범한 테이블이어야 합니다. 생략하면 빈 `Store<{}>`를 만듭니다. |

`Store<T>`를 돌려줍니다. `T`는 넘긴 테이블의 타입 그대로이고, 거기에 [`:Of`](#storeofuname)와 [`:Names`](#storenames)가 더해집니다.

**동작**

- `defaults`를 얕게 복사해 만듭니다. 만든 뒤에 `defaults`에 넣은 키는 나타나지 않고, 얼린 테이블을 넘겨도 `Store<T>`는 얼지 않습니다.
- `store.hp`는 넣은 `Source<T>` 그 자체입니다. 그래서 `:Of`로 만든 필드를 포함해 모든 필드에 Modifier를 넣을 수 없습니다([`Quad0181`](/reference/errors/01-core-reactive/#quad0181)).
- `print(store)`는 키를 정렬해 `Store{hp, mp}` 꼴로 찍습니다.

**하면 안 되는 것**

- `table.clone(store)`로 사본을 만들지 않습니다. 사본은 `Store<T>`가 아니라서 `q.isStore`가 거짓이고 `q.Attr`이 받지 않습니다. 같은 모양이 하나 더 필요하면 `q.Store`로 새로 만듭니다.

**에러**

틀린 항목이 여럿이어도 에러는 하나만 납니다. 어느 항목의 에러가 날지는 정해져 있지 않으니, 하나를 고친 뒤 다른 에러가 나면 남은 항목도 봅니다.

| 코드 | 때 |
|---|---|
| [`Quad0195`](/reference/errors/01-core-reactive/#quad0195) | `defaults`가 테이블이 아닐 때 |
| [`Quad0196`](/reference/errors/01-core-reactive/#quad0196) | `defaults`에 메타테이블이 있을 때. `Source<T>` 하나를 그대로 넘겼을 때가 흔합니다. |
| [`Quad0197`](/reference/errors/01-core-reactive/#quad0197) | `defaults`가 AttrKey나 Mapper처럼 quad가 만든 값일 때 |
| [`Quad0198`](/reference/errors/01-core-reactive/#quad0198) | 값이 `Source<T>`가 아닐 때 |
| [`Quad0193`](/reference/errors/01-core-reactive/#quad0193) | 키가 문자열이 아니거나 빈 문자열일 때 |
| [`Quad0194`](/reference/errors/01-core-reactive/#quad0194) | 키가 [예약 키](#예약-키)일 때 |

**예시**

```luau
const store = q.Store({
	hp = q.Source(100),
	name = q.Source("player"),
})

print(store.hp:Get()) --> 100
store.hp:Set(80)
print(store.hp:Get()) --> 80
print(store) --> Store{hp, name}
```

**더 알고 싶다면** — [How-To 02 폼 검증](/how-to/02-form-validation-pattern/), [Source](/reference/core/02-source/)

---

## store.key (선언된 필드)

`q.Store`에 넘긴 키는 점으로 읽는 평범한 필드입니다. `store.hp`는 넣은 `Source<number>` 그대로이고 감싼 것이 아닙니다.

- 선언하지 않은 키를 점으로 읽으면 `nil`입니다. 없는 이름을 만들어 주는 것은 [`:Of`](#storeofuname)뿐입니다.
- `__`로 시작하는 이름을 점으로 읽으면 quad가 안에서 쓰는 값이 나옵니다. 그 값을 읽거나 고치는 코드에 기대지 않습니다.

**하면 안 되는 것**

- 필드에 직접 대입하지 않습니다. 값을 바꿀 때는 `store.hp:Set(v)`를 씁니다. 자세한 것은 [예약 키](#예약-키)에 있습니다.

**예시**

```luau
const store = q.Store({ hp = q.Source(100) })
print(store.hp:Get()) --> 100
print((store :: any).mp) --> nil
```

---

## `store:Of<<U>>(name)`

이름으로 필드를 찾고, 없으면 그 자리에서 만듭니다. 이름을 계산해 써야 할 때 씁니다.

```luau
Of: <U>(self: any, name: string) -> Source<U>
```

| 인자 | 설명 |
|---|---|
| `name` | 필드 이름. 빈 문자열이 아닌 문자열이고, [예약 키](#예약-키)가 아니어야 합니다. |

그 이름의 `Source<U>`를 돌려줍니다. 같은 이름으로 다시 부르면 같은 `Source<U>`가 옵니다.

**동작**

- 새로 만든 `Source<U>`의 값은 `nil`입니다. `U`가 `number`여도 처음 `:Get()`은 `nil`이니, 필요하면 바로 `:Set`합니다.
- `U`는 검사하지 않습니다. 이미 있는 필드의 실제 타입과 맞춰 보지 않고 `Source<U>`로 돌려줍니다. 이름과 타입이 맞는지는 부르는 쪽이 챙깁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0193`](/reference/errors/01-core-reactive/#quad0193) | `name`이 문자열이 아니거나 빈 문자열일 때 |
| [`Quad0194`](/reference/errors/01-core-reactive/#quad0194) | `name`이 예약 키일 때 |

**예시**

```luau
const store = q.Store({ hp = q.Source(100) })

const mp = store:Of<<number>>("mp")
print(mp:Get()) --> nil
mp:Set(50)
print(store:Of<<number>>("mp") == mp) --> true
```

---

## `store:Names()`

지금 있는 필드 이름을 배열로 돌려줍니다.

```luau
Names: (self: any) -> { string }
```

- `q.Store`에 넘긴 키와 `:Of`가 만든 키가 둘 다 들어갑니다.
- `Of`와 `Names`는 들어가지 않습니다.
- 순서는 정해져 있지 않습니다. 필요하면 직접 정렬합니다.

**예시**

```luau
const store = q.Store({ hp = q.Source(100) })
store:Of("mp")

const names = store:Names()
table.sort(names)
print(table.concat(names, ",")) --> hp,mp
```

---

## 예약 키

필드 이름으로 쓸 수 없는 이름입니다.

| 이름 | 까닭 |
|---|---|
| `Of`, `Names` | 메서드 이름입니다. |
| `__`로 시작하는 모든 이름 | 타입 검사에 쓰는 자리입니다. |

Store의 메서드는 `Of`와 `Names`에서 늘어나지 않습니다. 그래서 위 이름만 피하면 앞으로도 어떤 필드 이름이든 씁니다. Store에 기능이 더 필요해지면 store를 인자로 받는 함수로 나옵니다.

**어디서 걸리나**

| 때 | 걸리는 것 |
|---|---|
| 타입 검사 | `Store<T>`에 적은 자리에서 `quad.Store: "{v}" is a reserved key`가 출력됩니다. |
| 실행 | `q.Store`와 `:Of`가 [`Quad0194`](/reference/errors/01-core-reactive/#quad0194)를 냅니다. |

**하면 안 되는 것**

- `store.x = v`처럼 필드에 직접 대입하지 않습니다. quad가 막지는 않지만, 그 뒤의 결과는 정해져 있지 않습니다. 값을 바꾸려면 `store.hp:Set(v)`를 씁니다.
- `store:Of(…)`가 `Source<T>`가 아닌 값을 돌려주거나, `store:Of`를 부르는 줄에서 에러가 나거나, 값을 바꿔도 `:Compute`가 따라오지 않으면, 어딘가에서 필드에 직접 대입하고 있지 않은지 봅니다.
- 같은 타입의 다른 `Source`로 바꿔 넣는 `store.hp = q.Source(7)`은 `--!strict`도 통과하니 더 조심합니다. 앞서 `store.hp`를 지켜보던 `:Compute`와 먼저 만든 `q.Attr(store)`는 옛 `Source`에 남습니다.

`tostring(store)`는 어떤 키가 섞여도 에러를 내지 않습니다.

**더 알고 싶다면** — [Source](/reference/core/02-source/), [State](/reference/core/03-state/)
