---
title: "Operator"
description: "이름 붙은 콤비네이터 열넷 — state:Apply로 붙이는 :Compute 슈거의 시그니처와 게이트"
---
`:Apply`로 `State`에 붙이는 계산 함수 열넷입니다. `count:Compute(function(c) return c:Get() + 10 end)`를 `count:Apply(q.Operator.Sum(10))`으로 적습니다.

| 종류 | 연산 |
|---|---|
| 논리 | [`Not`](#qoperatornot) |
| 산술 | [`Sum`](#qoperatorsum), [`Product`](#qoperatorproduct), [`Min`](#qoperatormin), [`Max`](#qoperatormax), [`Clamp`](#qoperatorclamplo-hi) |
| 비트 | [`Band`](#qoperatorband), [`Bor`](#qoperatorbor), [`Bxor`](#qoperatorbxor), [`Bnot`](#qoperatorbnot), [`Shl`](#qoperatorshln), [`Shr`](#qoperatorshrn) |
| 값이 없을 때 | [`Alternative`](#qoperatoralternativedefault) |
| 필드 읽기 | [`Indexed`](#qoperatorindexedvkey) |

쓰는 법은 [시작하기 14장](/getting-started/14-functions/)에 있습니다.

quad-base에 있어 백엔드 없이도 씁니다.

이 쪽의 항목: [공통 계약](#공통-계약) · [전체 목록](#전체-목록) · [`q.Operator.Not`](#qoperatornot) · [`q.Operator.Sum(...)`](#qoperatorsum) · [`q.Operator.Product(...)`](#qoperatorproduct) · [`q.Operator.Min(...)`](#qoperatormin) · [`q.Operator.Max(...)`](#qoperatormax) · [`q.Operator.Clamp(lo, hi)`](#qoperatorclamplo-hi) · [`q.Operator.Band(...)`](#qoperatorband) · [`q.Operator.Bor(...)`](#qoperatorbor) · [`q.Operator.Bxor(...)`](#qoperatorbxor) · [`q.Operator.Bnot`](#qoperatorbnot) · [`q.Operator.Shl(n)`](#qoperatorshln) · [`q.Operator.Shr(n)`](#qoperatorshrn) · [`q.Operator.Alternative(default)`](#qoperatoralternativedefault) · [`q.Operator.Indexed<<V>>(key)`](#qoperatorindexedvkey) · [의도적으로 없는 것](#의도적으로-없는-것)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 공통 계약

**부르는 모양**

| 연산 | 넘기는 법 |
|---|---|
| `Not`, `Bnot` | 부르지 않고 그대로 넘깁니다. `flag:Apply(q.Operator.Not)` |
| 나머지 | 인자를 주어 부른 결과를 넘깁니다. `price:Apply(q.Operator.Sum(tax, 500))` |

**인자**

- 숫자 인자 자리에는 숫자나 `State<number>`를 넘깁니다.
- 숫자는 그 값으로 고정됩니다. `State<number>`는 바뀌면 결과도 다시 계산됩니다.
- 부른 결과는 이름을 붙여 여러 `State`에 붙일 수 있습니다. 인자로 넘긴 `State`도 함께 따라갑니다.

```luau skip
export type NumArg = number | StateMarker<number>
export type NumOp = (self: StateData<number>) -> State<number>
```

**`:Apply`를 받는 `State`의 값**

- 산술과 비트 연산은 `:Apply`를 받는 `State`의 값도 숫자여야 합니다.
- 값의 타입을 가리지 않는 것은 `Not`, `Alternative`, `Indexed` 셋입니다.
- `UDim2`나 `Color3`의 계산은 `state:Compute`로 직접 씁니다.

**하면 안 되는 것**

- `Not`, `Bnot` 말고는 부르지 않고 넘기지 않습니다. `price:Apply(q.Operator.Sum)`은 에러 없이 `State` 대신 함수를 돌려줍니다.
- 그래서 받는 줄에 `const total: q.State<number> = price:Apply(q.Operator.Sum(tax))`처럼 결과 타입을 적습니다. 그러면 위 실수가 타입 에러로 드러납니다.

**`--!strict`에서**

- 결과 타입은 받는 줄에 적습니다.
- 숫자가 아닌 `State`에 산술이나 비트 연산을 붙이면 `None of the overloads for function that accept 2 arguments are compatible.`가 납니다.

**에러가 나는 때**

| 코드 | 무엇 | 나는 줄 |
|---|---|---|
| [`Quad0118`](/reference/errors/01-core-reactive/#quad0118) | 인자가 nil | 연산을 부른 줄 |
| [`Quad0119`](/reference/errors/01-core-reactive/#quad0119) | 인자가 숫자도 `State`도 아님 | 연산을 부른 줄 |
| [`Quad0018`](/reference/errors/01-core-reactive/#quad0018) | `:Apply`를 부른 것이 `State`가 아님 | `:Apply`한 줄 |
| [`Quad0120`](/reference/errors/01-core-reactive/#quad0120) | 인자로 넘긴 `State`의 지금 값이 nil | 값을 읽는 줄 |
| [`Quad0121`](/reference/errors/01-core-reactive/#quad0121) | 인자로 넘긴 `State`의 지금 값이 숫자가 아님 | 값을 읽는 줄 |
| [`Quad0122`](/reference/errors/01-core-reactive/#quad0122) | `:Apply`를 받는 `State`의 값이 숫자가 아님 | 값을 읽는 줄 |

- 인자가 nil이어도 건너뛰고 계산하지 않습니다. 자리마다 검사해 에러를 냅니다.
- 갓 만든 `store:Of(...)`처럼 값이 아직 nil인 `State`를 넘기면, 값을 읽을 때 `Quad0120`이 납니다.
- 한 번에 둘 이상이 틀렸을 때 어느 에러가 먼저 나는지는 연산마다 다릅니다. 에러 하나를 고쳤더니 다른 에러가 나면 이것을 의심합니다.
- 연산을 이어 붙인 줄에서 [`Quad0184`](/reference/errors/01-core-reactive/#quad0184)가 나면, 안쪽 연산이 먼저 낸 에러를 찾습니다. 바깥 연산의 인자만 바꿔서는 풀리지 않습니다.

**예시**

```luau
const tax = q.Source(2)
const shipping = q.Source(3)
const addTaxAndShipping = q.Operator.Sum(tax, shipping)

const a: q.State<number> = q.Source(10):Apply(addTaxAndShipping)
const b: q.State<number> = q.Source(100):Apply(addTaxAndShipping)
print(a:Get(), b:Get()) --> 15 105

tax:Set(5)
print(a:Get(), b:Get()) --> 18 108
```

---

## 전체 목록

| 연산 | 모양 | 결과 |
|---|---|---|
| `Not` | `state:Apply(q.Operator.Not)` | `not` 값 |
| `Sum` | `q.Operator.Sum(...)` | 값에 인자들을 더한 것 |
| `Product` | `q.Operator.Product(...)` | 값에 인자들을 곱한 것 |
| `Min` | `q.Operator.Min(...)` | 값과 인자들 가운데 가장 작은 것 |
| `Max` | `q.Operator.Max(...)` | 값과 인자들 가운데 가장 큰 것 |
| `Clamp` | `q.Operator.Clamp(lo, hi)` | `math.clamp(값, lo, hi)` |
| `Band` | `q.Operator.Band(...)` | `bit32.band(값, ...)` |
| `Bor` | `q.Operator.Bor(...)` | `bit32.bor(값, ...)` |
| `Bxor` | `q.Operator.Bxor(...)` | `bit32.bxor(값, ...)` |
| `Bnot` | `state:Apply(q.Operator.Bnot)` | `bit32.bnot(값)` |
| `Shl` | `q.Operator.Shl(n)` | `bit32.lshift(값, n)` |
| `Shr` | `q.Operator.Shr(n)` | `bit32.rshift(값, n)` |
| `Alternative` | `q.Operator.Alternative(default)` | 값이 nil이면 `default`, 아니면 값 |
| `Indexed` | `q.Operator.Indexed<<V>>(key)` | `값[key]` |

---

## `q.Operator.Not`

값에 `not`을 붙인 `State<boolean>`을 만듭니다.

```luau
Not: (self: any) -> State<boolean>
```

부르지 않고 그대로 넘깁니다. 값의 타입을 가리지 않습니다.

**예시**

```luau
const isVisible = q.Source(true)
const isHidden: q.State<boolean> = isVisible:Apply(q.Operator.Not)
print(isHidden:Get()) --> false
```

---

## `q.Operator.Sum(...)`

값에 인자들을 차례로 더합니다.

```luau
Sum: (...NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `...` | 더할 숫자나 `State<number>`. 개수 제한이 없습니다. |

**하면 안 되는 것**

- 결과가 NaN이 되는 덧셈을 막지 않습니다. `inf`와 `-inf`를 함께 더하지 않습니다.

**예시**

```luau
const basePrice = q.Source(1000)
const tax = q.Source(100)
const total: q.State<number> = basePrice:Apply(q.Operator.Sum(tax, 50, 500))
print(total:Get()) --> 1650

tax:Set(200)
print(total:Get()) --> 1750
```

---

## `q.Operator.Product(...)`

값에 인자들을 차례로 곱합니다.

```luau
Product: (...NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `...` | 곱할 숫자나 `State<number>` |

결과가 NaN이 되는 곱셈(`0`과 `inf`)을 막지 않습니다.

**예시**

```luau
const price = q.Source(300)
const count = q.Source(2)
const cost: q.State<number> = price:Apply(q.Operator.Product(count))
print(cost:Get()) --> 600
```

---

## `q.Operator.Min(...)`

값과 인자들 가운데 가장 작은 것입니다.

```luau
Min: (...NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `...` | 견줄 숫자나 `State<number>` |

**동작**

- `0`과 `-0`처럼 같은 값끼리는 `:Apply`를 받은 쪽의 값이 남습니다.
- NaN은 검사하지 않습니다. NaN을 넘기지 않습니다.

**예시**

```luau
const hp = q.Source(120)
const shown: q.State<number> = hp:Apply(q.Operator.Min(100))
print(shown:Get()) --> 100
```

---

## `q.Operator.Max(...)`

값과 인자들 가운데 가장 큰 것입니다.

```luau
Max: (...NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `...` | 견줄 숫자나 `State<number>` |

`0`과 `-0`, NaN은 [`Min`](#qoperatormin)과 같습니다.

**예시**

```luau
const hp = q.Source(-5)
const shown: q.State<number> = hp:Apply(q.Operator.Max(0))
print(shown:Get()) --> 0
```

---

## `q.Operator.Clamp(lo, hi)`

값을 `lo`와 `hi` 사이로 자릅니다.

```luau
Clamp: (lo: NumArg, hi: NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `lo` | 아래 경계. 숫자나 `State<number>` |
| `hi` | 위 경계. 숫자나 `State<number>` |

**동작**

- 인자는 정확히 둘입니다. 셋째부터는 쓰지 않고, `--!strict`가 넘친 인자를 잡습니다.
- 경계의 NaN은 에러를 냅니다. 값이 NaN이면 NaN을 돌려줍니다.
- `-0`에 `Clamp(0, 1)`을 붙이면 `-0`입니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0118`](/reference/errors/01-core-reactive/#quad0118) | 인자를 하나만 줄 때 |
| [`Quad0124`](/reference/errors/01-core-reactive/#quad0124) | 값을 읽을 때 `lo > hi`이거나 경계가 NaN일 때. 경계가 `State`라 잠깐 엇갈려도 납니다. |

경계가 NaN이면 `0/0` 같은 나눗셈을 먼저 확인합니다. 경계 검사가 값 검사보다 먼저라, 값이 nil이고 경계도 엇갈렸으면 `Quad0124`가 납니다.

**예시**

```luau
const posX = q.Source(150)
const maxX = q.Source(100)
const boundX: q.State<number> = posX:Apply(q.Operator.Clamp(0, maxX))
print(boundX:Get()) --> 100
```

**더 알고 싶다면** — 에러가 난 뒤 다시 읽을 때의 규칙은 [`state:Compute`](/reference/core/03-state/#statecomputefn-deps)의 에러 절

---

## `q.Operator.Band(...)`

`bit32.band(값, ...)`입니다.

```luau
Band: (...NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `...` | 숫자나 `State<number>`. 없어도 됩니다. |

**비트 연산 여섯의 동작**

`Band`, `Bor`, `Bxor`, `Bnot`, `Shl`, `Shr`는 `bit32`의 규칙을 그대로 따릅니다.

| 넘긴 값 | 결과 |
|---|---|
| 소수 | 잘립니다. `1.5`는 `1`입니다. |
| 음수 | 2^32로 나눈 나머지입니다. `-1`은 `4294967295`입니다. |
| 2^32 이상, 2^63 미만 | 2^32로 나눈 나머지입니다. |
| 인자 없이 `Band()`, `Bor()`, `Bxor()` | 값을 위 규칙으로만 바꿉니다. |
| 이동량 32 이상 | `0` |
| 음수 이동량 | 반대 방향으로 옮깁니다. |

**하면 안 되는 것**

- 절댓값 2^63 이상, NaN, `inf`를 넘기지 않습니다. 결과가 플랫폼마다 다릅니다.

**예시**

```luau
const flags = q.Source(0b1100)
const masked: q.State<number> = flags:Apply(q.Operator.Band(0b1010))
print(masked:Get()) --> 8

const normalized: q.State<number> = q.Source(-1):Apply(q.Operator.Band())
print(normalized:Get()) --> 4294967295
```

---

## `q.Operator.Bor(...)`

`bit32.bor(값, ...)`입니다.

```luau
Bor: (...NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `...` | 숫자나 `State<number>`. 없어도 됩니다. |

규칙은 [`Band`](#qoperatorband)와 같습니다.

**예시**

```luau
const flags = q.Source(0b0100)
const withBit: q.State<number> = flags:Apply(q.Operator.Bor(0b0001))
print(withBit:Get()) --> 5
```

---

## `q.Operator.Bxor(...)`

`bit32.bxor(값, ...)`입니다.

```luau
Bxor: (...NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `...` | 숫자나 `State<number>`. 없어도 됩니다. |

규칙은 [`Band`](#qoperatorband)와 같습니다.

**예시**

```luau
const flags = q.Source(0b0110)
const toggled: q.State<number> = flags:Apply(q.Operator.Bxor(0b0011))
print(toggled:Get()) --> 5
```

---

## `q.Operator.Bnot`

`bit32.bnot(값)`입니다.

```luau
Bnot: NumOp
```

부르지 않고 그대로 넘깁니다. 규칙은 [`Band`](#qoperatorband)와 같습니다.

**예시**

```luau
const flags = q.Source(0)
const inverted: q.State<number> = flags:Apply(q.Operator.Bnot)
print(inverted:Get()) --> 4294967295
```

---

## `q.Operator.Shl(n)`

`bit32.lshift(값, n)`입니다.

```luau
Shl: (n: NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `n` | 옮길 자리 수. 숫자나 `State<number>` |

둘째 인자부터는 쓰지 않습니다. 규칙은 [`Band`](#qoperatorband)와 같습니다.

**예시**

```luau
const flags = q.Source(0b1100)
const shifted: q.State<number> = flags:Apply(q.Operator.Shl(2))
print(shifted:Get()) --> 48
```

---

## `q.Operator.Shr(n)`

`bit32.rshift(값, n)`입니다.

```luau
Shr: (n: NumArg) -> NumOp
```

| 인자 | 설명 |
|---|---|
| `n` | 옮길 자리 수. 숫자나 `State<number>` |

둘째 인자부터는 쓰지 않습니다. 규칙은 [`Band`](#qoperatorband)와 같습니다.

**예시**

```luau
const flags = q.Source(0b1100)
const shifted: q.State<number> = flags:Apply(q.Operator.Shr(2))
print(shifted:Get()) --> 3
```

---

## `q.Operator.Alternative(default)`

값이 nil이면 `default`를, 아니면 값을 돌려주는 `State<T>`를 만듭니다. `State<T?>`를 `State<T>`로 바꿉니다.

```luau
Alternative: <T>(default: T | StateData<T>) -> (self: StateData<T?>) -> State<T>
```

| 인자 | 설명 |
|---|---|
| `default` | 값이 nil일 때 쓸 것. 값이나 `State<T>`. `State<T>`면 바뀔 때 결과도 따라갑니다. |

값의 타입을 가리지 않습니다.

**`q.None`일 때**

`q.None`은 nil이 아닙니다. 값이 `q.None`이면 `default`로 바뀌지 않고 `q.None`이 그대로 나갑니다.

- 프로퍼티 자리에 꽂으면 그 프로퍼티에 nil이 들어갑니다. `Text`처럼 nil을 받지 않는 프로퍼티면 엔진이 에러를 냅니다([`q.Elem`](/reference/roblox/02-elem/)).
- 산술과 비트 연산에 넘기면 숫자가 아니라는 에러가 납니다.
- `Indexed`에 넘기면 nil이 나옵니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0128`](/reference/errors/01-core-reactive/#quad0128) | `default`가 nil일 때. 연산을 부른 줄에서 납니다. |
| [`Quad0129`](/reference/errors/01-core-reactive/#quad0129) | `default`로 넘긴 `State`의 지금 값이 nil일 때. 값을 읽는 줄에서 납니다. |

**예시**

```luau
const optionalName = q.Source<<string?>>(nil)
const safeName: q.State<string> = optionalName:Apply(q.Operator.Alternative("Guest"))
print(safeName:Get()) --> Guest

optionalName:Set("q")
print(safeName:Get()) --> q
```

---

## `q.Operator.Indexed<<V>>(key)`

값에서 `key` 필드를 읽는 `State<V>`를 만듭니다.

```luau
Indexed: <V>(key: any) -> (self: any) -> State<V>
```

| 인자 | 설명 |
|---|---|
| `key` | 읽을 필드. 값으로 줍니다. `State`는 받지 않습니다. |

`State<V>`를 돌려줍니다. `V`는 키에서 추론되지 않으니 `q.Operator.Indexed<<string>>("Primary")`처럼 타입 인자로 적습니다.

**동작**

- 값 전체가 바뀔 때 다시 읽습니다.
- 없는 키를 읽으면 nil입니다. 적은 타입이 맞는지는 검사하지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0125`](/reference/errors/01-core-reactive/#quad0125) | `key`가 nil일 때. 연산을 부른 줄에서 납니다. |
| [`Quad0126`](/reference/errors/01-core-reactive/#quad0126) | `key`가 `State`일 때. 연산을 부른 줄에서 납니다. |
| [`Quad0127`](/reference/errors/01-core-reactive/#quad0127) | 값이 테이블이 아닐 때. 값을 읽는 줄에서 납니다. |

`Indexed`를 부르지 않고 `:Apply`에 넘기면, `:Apply`를 받은 `State`가 `key` 자리로 가서 `Quad0126`이 납니다. 키를 `State`로 넘긴 적이 없는데 이 에러가 나면 이것을 확인합니다.

**예시**

```luau
type Palette = { Primary: string, Size: number }
const palette = q.Source<<Palette>>({ Primary = "red", Size = 10 })

const primary: q.State<string> = palette:Apply(q.Operator.Indexed<<string>>("Primary"))
const missing: q.State<string?> = palette:Apply(q.Operator.Indexed<<string?>>("Nope"))
print(primary:Get(), missing:Get()) --> red nil

palette:Set({ Primary = "blue", Size = 12 })
print(primary:Get()) --> blue
```

---

## 의도적으로 없는 것

아래 연산은 없습니다. `state:Compute`로 직접 씁니다.

- `And`, `Or`
- 비교 연산(`Eq`, `Lt` 등)
- `Sub`, `Div`

---

## 관련

- [컴포넌트 경계 규약](/how-to/01-component-conventions/): `:Apply` 자리와 컴포넌트 경계
- [2.x에서 옮겨오기](/how-to/08-migrating-from-v1/): 2.x의 연산 헬퍼가 옮겨 간 곳
