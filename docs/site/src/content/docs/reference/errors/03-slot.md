---
title: "에러 코드 — Slot"
description: "Slot CRUD·:List·:Single·dispose가 던지는 에러"
---
항목마다 메시지 원문과 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`는 실제 값이 들어갈 자리입니다. 번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0140

```
Slot: destroyed Slot cannot be mounted
Slot: destroyed Slot cannot be an element
Slot: destroyed Slot cannot be reused
```

파괴된 `Slot`을 다시 썼습니다.

**이럴 때 납니다**

| 메시지 | 때 |
|---|---|
| `… cannot be mounted` | 파괴된 `Slot`을 부모의 숫자 키 자리에 놓을 때 |
| `… cannot be an element` | 파괴된 `Slot`을 다른 `Slot`의 원소로 넣을 때 |
| `… cannot be reused` | 파괴된 `Slot`에 `Add`, `Remove` 같은 CRUD를 쓰거나 `:List`, `:Single`을 걸 때 |

다른 `Slot`의 원소로 직접 넣으면 넣는 그 줄에서 납니다. `State`에 담아 넣었으면, 그 `Slot`이 마운트될 때나 그 뒤 값이 바뀔 때 납니다.

**고치려면**

- 파괴된 `Slot`은 되살릴 수 없습니다. 새 `Slot`을 만듭니다.

관련 항목: [죽은 Slot과 마운트 규칙](/reference/core/06-slot/#죽은-slot과-마운트-규칙)

### Quad0142

```
Slot:List: data must be a plain array (got {typeof(items)}) - a data State must hold one too
Slot:List: data must be a plain array or a State of one (got {typeof(data)})
```

`:List`나 `:Single`의 `data`로 평범한 배열이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `:List`의 첫 인자 `data`가 평범한 배열도, 배열을 담은 `State`도 아닐 때. 둘째 줄의 메시지가 납니다.
- 목록을 맞출 때 `data`나 그 `State`가 담은 값이 테이블이 아닐 때. 첫째 줄의 메시지가 납니다.
- 같은 때에 그 값에 메타테이블이 있을 때
- `Store`, `Tween`, `Modifier` 같은 quad 값도 메타테이블이 있어서 배열로 치지 않습니다.

목록은 처음 마운트될 때 맞추고, `data`가 `State`면 그 값이 바뀔 때마다 다시 맞춥니다.

**고치려면**

- `data`를 평범한 `{ ... }` 배열이나, 그런 배열을 담은 `State`로 넘깁니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0143

```
Slot:List: data must be a plain array - key "{tostring(k)}" is not an array position
```

`:List`의 `data`에 배열 자리가 아닌 키가 있습니다.

**이럴 때 납니다**

- 목록을 맞출 때 `data` 테이블에 정수가 아니거나 1보다 작은 키가 있을 때
- 대표적으로 아이디 맵이나 디코딩한 JSON 오브젝트 같은 딕셔너리를 통째로 넘길 때

평소에는 배열 부분이 비어 있고 다른 키만 있는 테이블만 이 에러를 냅니다. 키를 모두 검사하는 것은 [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있을 때뿐입니다.

그래서 `{ a, b, extra = 1 }`처럼 배열에 문자 키가 덧붙은 데이터는, `q.debug`를 끄면 덧붙은 키가 무시되고 배열 부분만 맞춥니다.

**고치려면**

- `data`를 1부터 시작하는 배열로 넘깁니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0144

```
Slot:List: keyFn returned {if key == nil then "nil" else "NaN"} for item #{i}
```

`keyFn`이 `nil`이나 NaN을 돌려줬습니다.

**이럴 때 납니다**

- `keyFn(item, i)`이 `nil`을 돌려줄 때
- `keyFn(item, i)`이 NaN을 돌려줄 때

목록은 이 키로 항목을 가리므로, 둘 다 키로 쓸 수 없습니다.

**고치려면**

- `keyFn`이 항목마다 겹치지 않고 바뀌지 않는 값을 돌려주게 합니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0145

```
Slot:List: duplicate key {tostring(key)}
```

`keyFn`이 두 항목에 같은 키를 돌려줬습니다.

**이럴 때 납니다**

- `keyFn`이 서로 다른 두 항목에 같은 키를 돌려줄 때

키가 겹치면 어느 항목이 그 자리인지 정할 수 없습니다.

**고치려면**

- `keyFn`이 항목마다 겹치지 않는 값을 돌려주게 합니다. id 필드 같은 값을 씁니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0146

```
Slot:List: updateFn returned q.KeyGone - it is the marker updateFn RECEIVES when a key disappears; return nil/q.None to drop the element or q.Detach to hold it
```

`updateFn`이 `q.KeyGone`을 돌려줬습니다.

**이럴 때 납니다**

- `updateFn`이 결과로 `q.KeyGone`을 그대로 돌려줄 때

`q.KeyGone`은 키가 사라졌음을 알리려고 `updateFn`이 받는 표시입니다. 돌려주는 값이 아닙니다.

**고치려면**

- 그 항목을 버리려면 `nil`이나 `q.None`을 돌려줍니다.
- 파괴하지 않고 보관하려면 `q.Detach`를 돌려줍니다.

관련 항목: [`q.KeyGone`](/reference/core/10-lifetime-sentinels/#qkeygone)

### Quad0147

```
Slot:List: KeyGone accepts only nil/None (destroy) or Detach (hold)
```

사라진 키를 알리는 호출에서 `updateFn`이 새 원소를 돌려줬습니다.

**이럴 때 납니다**

- `ctx.Item == q.KeyGone`인 호출에서 `updateFn`이 새 원소를 돌려줄 때

**고치려면**

- 그 호출에서는 파괴하려면 `nil`이나 `q.None`을, 보관하려면 `q.Detach`만 돌려줍니다.

관련 항목: [`q.KeyGone`](/reference/core/10-lifetime-sentinels/#qkeygone)

### Quad0148

```
Slot: already has :List/:Single/:Lazy installed
```

`:List`, `:Single`, `:Lazy`를 이미 건 `Slot`에 또 걸었습니다.

**이럴 때 납니다**

- `:List`나 `:Single`, `:Lazy`를 건 `Slot`에 다시 그중 하나를 걸 때

한 `Slot`에는 한 번만 걸 수 있습니다.

**고치려면**

- 다른 데이터를 보여 주려면 그 `:List`가 쓰는 `data` `State`를 바꿉니다. 다시 걸지 않습니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0149

```
Slot: cannot install :List/:Single/:Lazy on a manual Slot (one that used CRUD or was built as Slot{ ... }, even empty)
```

손으로 다루는 `Slot`에 `:List`, `:Single`, `:Lazy`를 걸었습니다.

**이럴 때 납니다**

- `Add`, `Remove` 같은 CRUD를 이미 쓴 `Slot`에 걸 때
- 생성자에 `initial` 테이블을 준 `Slot`에 걸 때. 빈 `q.Slot({})`도 그렇습니다.

두 방식은 한 `Slot`에 함께 쓸 수 없습니다.

**고치려면**

- `:List`나 `:Single`을 쓸 `Slot`은 인자 없는 `q.Slot()`으로 만들고, CRUD를 쓰지 않습니다.

CRUD 호출이 자기 인자 검사에서 에러를 냈다면, 그 호출은 쓴 것으로 치지 않습니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0150

```
Slot:List: updateFn must be a function (got {typeof(updateFn)})
```

`:List`의 `updateFn`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `:List`의 두 번째 인자 `updateFn`이 함수가 아닐 때

**고치려면**

- 항목 하나를 원소로 바꾸는 함수를 넘깁니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0152

```
Slot:List: keyFn must be a function (got {typeof(keyFn)})
```

`:List`의 `keyFn`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `keyFn`을 줬는데 함수가 아닐 때

**고치려면**

- `(item, index) -> any` 모양의 함수를 넘깁니다.
- 또는 생략합니다. 생략하면 인덱스가 키가 됩니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0153

```
Slot:List: opts must be a table (got {typeof(opts)})
```

`:List`의 `opts`에 테이블이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `opts`를 줬는데 테이블이 아닐 때

**고치려면**

- `{ OwnsElements = false }`처럼 테이블로 넘기거나 생략합니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0154

```
Slot:Single: updateFn must be a function (got {typeof(updateFn)})
```

`:Single`의 `updateFn`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `updateFn`을 줬는데 함수가 아닐 때

**고치려면**

- 함수를 넘기거나 생략합니다. 생략하면 값을 그대로 원소로 씁니다.

관련 항목: [`slot:Single(state, updateFn?, opts?)`](/reference/core/06-slot/#slotsinglestate-updatefn-opts)

### Quad0155

```
Slot:Single: opts must be a table (got {typeof(opts)})
```

`:Single`의 `opts`에 테이블이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `opts`를 줬는데 테이블이 아닐 때

**고치려면**

- 테이블로 넘기거나 생략합니다.

관련 항목: [`slot:Single(state, updateFn?, opts?)`](/reference/core/06-slot/#slotsinglestate-updatefn-opts)

### Quad0156

```
Slot: this element is already mounted - multiple mounts are not allowed (a State or :List element is settled when its Slot mounts or the value changes, so two elements that became the same Instance - two States holding one value, an updateFn returning the same Instance twice, a :Lazy fn returning an element already mounted elsewhere - collide here, not at Add)
Slot: this element is already mounted - multiple mounts are not allowed
Bookkeeping.claimOwnerAt: this element is already mounted elsewhere - one value takes one seat, so the same element cannot sit in two parent tables, twice in one table, or in two Slots
```

세 메시지 끝에는 모두 다음 꼬리가 붙습니다.

```
 (if its owner was destroyed outside quad - `inst:Destroy()` - the value went with it and cannot be reused after its parent is destroyed; extract it before destroying, as with an Instance)
```

이미 다른 자리에 마운트된 값을 또 다른 자리에 놓았습니다.

**이럴 때 납니다**

| 메시지 | 때 |
|---|---|
| 첫째 줄 | `:List`, `:Single`, `:Lazy`나 `State` 원소가 자리를 잡을 때, 그 값이 이미 다른 자리에 마운트돼 있을 때 |
| 둘째 줄 | 손으로 다루는 `Slot`에, 이미 다른 곳에 마운트된 값을 원소로 넣을 때 |
| 셋째 줄 | `q.Bookkeeping.claimOwnerAt`으로 등록하려는 값이 이미 다른 자리에 등록돼 있을 때 |

첫째 줄의 흔한 원인은 이렇습니다.

- 마운트 전 `Slot`에 같은 Instance를 쥔 `State` 둘을 넣을 때. 넣을 때는 `State`의 값을 읽지 않으므로, 넣는 줄은 지나가고 마운트하는 줄에서 납니다.
- 같은 때에 Instance 하나와 그것을 쥔 `State`를 함께 넣을 때
- `updateFn`이 같은 원소를 두 키에 돌려줄 때
- `updateFn`이 자기 `Slot`을 돌려줄 때
- `:Lazy`의 `fn`이 이미 다른 자리에 마운트된 원소를 돌려줄 때

`State` 원소와 `:List`의 원소는 `Slot`이 마운트될 때와 그 뒤 값이 바뀔 때 자리를 잡습니다.

둘째 줄의 다른 곳은 다른 `Slot`의 원소, 정적 자식, 줄임 키가 만든 자식 같은 자리입니다. 원소를 넣는 그 순간에 납니다.

여러 원소를 받는 `Splice`나 생성자가 중간에서 이 에러를 내면, 앞의 원소가 이미 들어가 있지 않은지 봅니다.

같은 `Slot`이 이미 든 원소를 다시 넣은 것은 이 번호가 아니라 [`Quad0170`](#quad0170)입니다.

**고치려면**

- Instance 하나는 한 자리에만 둡니다. `State`마다 다른 값을 쥐게 하고, `updateFn`이 키마다 다른 원소를 돌려주게 합니다.
- 다른 곳에 있던 값이면 먼저 옛 자리에서 뺍니다. `Slot`의 원소는 `Extract`로, `:List`의 원소는 `data`에서 그 키를 지워서, `State` 자리는 `:Set(nil)`로 뺍니다.
- `q.Elem "Frame" { el }`처럼 정적 자식으로 직접 적은 값은 뺄 공개 방법이 없습니다. `el.Parent = nil`로도 풀리지 않습니다. 옮겨 다닐 값은 처음부터 `State` 자리나 `Slot`에 둡니다.
- `updateFn`이 같은 원소를 두 키에 돌려줬다면 `updateFn`을 고칩니다. 그 원소에 `Extract`를 부르면 [`Quad0166`](#quad0166)이 납니다.
- `updateFn`이 자기 `Slot`을 돌려줬다면 뺄 옛 자리가 없으니 돌려주는 값을 고칩니다.
- 그 값의 원래 주인이 quad 밖에서 `inst:Destroy()`로 파괴됐다면 되살릴 수 없습니다.
- 마운트할 때 이 에러가 난 `Slot`은 계속 쓰지 않고 버립니다.

같은 자리를 다시 등록하는 것은 됩니다. `claimOwnerAt`이 에러 없이 `false`를 돌려줍니다.

그 `Slot`에서 뒤이어 [`Quad0167`](#quad0167)이 나면, 마운트할 때 이 에러가 먼저 나지 않았는지 봅니다.

관련 항목: [죽은 Slot과 마운트 규칙](/reference/core/06-slot/#죽은-slot과-마운트-규칙) · [`q.Bookkeeping.claimOwnerAt(element, inst, k)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepingclaimowneratelement-inst-k)

### Quad0157

```
Bookkeeping.claimOwnerAt: element must not be nil
```

`claimOwnerAt`의 원소 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Bookkeeping.claimOwnerAt(element, inst, k)`의 `element`가 `nil`일 때

**고치려면**

- 실제 값을 넘깁니다.

관련 항목: [`q.Bookkeeping.claimOwnerAt(element, inst, k)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepingclaimowneratelement-inst-k)

### Quad0159

```
Bookkeeping.claimOwnerAt: k (seat key - a position or a shorthand child name) must not be nil
```

`claimOwnerAt`의 자리 키에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `claimOwnerAt`의 `k`가 `nil`일 때. `k`는 위치 숫자나 줄임 키 자식 이름입니다.

`nil` 위치로 등록하면 나중에 되짚거나 풀 수 없는 자리가 생깁니다.

**고치려면**

- 실제 위치 숫자나 자식 이름을 넘깁니다.

관련 항목: [`q.Bookkeeping.claimOwnerAt(element, inst, k)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepingclaimowneratelement-inst-k)

### Quad0161

```
Bookkeeping.releaseOwner: element must not be nil
```

`releaseOwner`의 원소 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Bookkeeping.releaseOwner(element, ownerKey)`의 `element`가 `nil`일 때

**고치려면**

- 실제 값을 넘깁니다.

관련 항목: [`q.Bookkeeping.releaseOwner(element, ownerKey)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepingreleaseownerelement-ownerkey)

### Quad0163

```
Bookkeeping.releaseOwner: this element is not owned by this ownerKey - ownership tracking is broken
```

자기가 잡지 않은 자리를 `releaseOwner`로 풀려 했습니다.

**이럴 때 납니다**

- `releaseOwner`에 넘긴 `ownerKey`가 그 값을 실제로 쥔 주인과 다를 때

**고치려면**

- 자기가 `claimOwnerAt`으로 잡은 자리만 `releaseOwner`로 풉니다.

관련 항목: [`q.Bookkeeping.releaseOwner(element, ownerKey)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepingreleaseownerelement-ownerkey)

### Quad0166

```
Slot: manual CRUD is not allowed after :List/:Single/:Lazy
```

`:List`, `:Single`, `:Lazy`를 건 `Slot`에 CRUD를 썼습니다.

**이럴 때 납니다**

- `:List`나 `:Single`, `:Lazy`를 건 `Slot`에 `Add`, `Remove`, `Replace` 같은 CRUD를 부를 때

**고치려면**

- `:List`나 `:Single`을 건 `Slot`은 그 `data` `State`로만 바꿉니다.
- CRUD가 필요하면 아무것도 걸지 않은 새 `Slot`을 만듭니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0167

```
Slot: cannot mutate a Slot while it is being mounted or while one of its elements is being inserted/removed (it, or a Slot inside it, is mid-operation) - a :List/:Single updateFn, an Observer that fires during that mount, or a backend signal callback that runs synchronously inside the insert/remove (an element's parent changed) must not CRUD this Slot or an ancestor Slot; run it through slot:WhenIdle(fn) - fn runs as soon as the operation has finished (or an earlier operation on this Slot or a Slot inside it threw mid-way - then this Slot stays unusable: dispose its host Instance)
```

마운트하거나 원소를 넣고 빼는 도중인 `Slot`, 또는 그 조상 `Slot`을 바꾸려 했습니다.

**이럴 때 납니다**

- 이 `Slot`이나 그 안의 `Slot`이 마운트되는 동안, 이 `Slot`에 CRUD를 쓰거나 `:List`, `:Single`을 걸 때
- 중첩된 `:List`의 첫 `updateFn`이 조상 `Slot`을 바꿀 때
- 마운트 도중에 불리는 `Observer`가 조상 `Slot`을 바꿀 때. 첫 호출도 같습니다.
- 이미 마운트된 트리에 `Add`, `Splice`, `Replace`로 `:List` `Slot`을 넣는 동안. 이때는 바로 위 부모만이 아니라 맨 위까지의 조상 `Slot`이 모두 막힙니다.
- 원소를 붙이거나 떼는 엔진 호출 안에서 바로 불리는 신호 콜백이, 그 연산 중인 `Slot`이나 그 조상 `Slot`을 바꿀 때
- 앞서 이 `Slot`이나 그 안의 `Slot`의 연산이 도중에 에러를 낸 뒤

신호 콜백의 예는 Roblox의 `SignalBehavior`가 Immediate일 때 `q.OnChange "Frame" "Parent" (fn)`의 `fn`입니다. Deferred일 때는 콜백이 연산이 끝난 뒤에 불리므로 이 에러가 나지 않습니다.

엔진 호출 안의 콜백에서 막히는 `Slot`은 이렇습니다.

- 원소를 받거나 내보내는 `Slot`과 맨 위까지의 조상
- 통째로 붙고 있는 `Slot`과 그 안의 `Slot`
- 파괴되고 있는 `Slot`

막히는 것은 콜백의 CRUD뿐이고, 붙이거나 떼던 연산은 끝까지 마칩니다.

**고치려면**

- 그 일을 [`slot:WhenIdle(fn)`](/reference/core/06-slot/#slotwhenidlefn)에 넘깁니다. `fn(slot)`은 `Slot`이 한가하면 바로, 연산 중이면 그 연산이 끝난 직후에 불립니다. 신호 설정과 상관없이 같은 코드로 됩니다.
- 인덱스는 `fn` 안에서 `slot:IndexOf(element)`로 다시 구합니다.
- `updateFn` 안에서 조상을 바꾸려 했다면, 그 일이 `updateFn`의 몫인지 먼저 봅니다. `updateFn`은 항목 하나를 원소로 바꾸는 함수입니다.
- 앞선 연산이 도중에 에러를 낸 뒤라면, 그 에러의 원인을 고칩니다. 그 `Slot`은 다시 쓸 수 없으니 호스트 Instance를 `q.dispose`합니다.

같은 부모 아래의 형제 `Slot`이나 상관없는 `Slot`을 바꾸는 것은 됩니다. 떼어 내는 도중에 불린 콜백도 막히지 않습니다.

까닭 없이 이 에러로 CRUD가 계속 막히면, 앞서 그 `Slot`의 마운트나 엔진 호출이 에러를 내지 않았는지 봅니다. 인스턴스를 자기 자손에 넣어 엔진이 순환을 거부한 경우가 그런 예입니다.

`q.Elem "Frame" { outer }`처럼 호스트를 만드는 호출 자체가 에러를 내면, 호스트는 돌아오지 않습니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0269

```
Slot:List: data has a nil hole at index {hole} (the array goes on to index {highest}) - the list would end there and every item behind it would be treated as gone, its element destroyed; remove the nil or put a placeholder value there
```

`:List`의 `data` 배열 중간에 `nil`이 있습니다.

**이럴 때 납니다**

- [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있고, `data`가 `{ "a", nil, "c" }`처럼 중간에 `nil`을 가질 때

목록을 맞추기 전에, 아무것도 파괴하지 않고 멈춥니다.

**고치려면**

- 배열에 `nil`을 넣지 않습니다.
- 빈 칸이 필요한 데이터면 `false`나 전용 표시 같은 자리 값을 넣고, `updateFn`에서 그 값을 다룹니다.

끝자리의 `nil`은 구멍이 아닙니다. 배열이 거기서 끝날 뿐입니다.

`q.debug`를 끈 채 목록 뒤쪽 원소가 까닭 없이 사라지면, `data`에 `nil` 구멍이 없는지 봅니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0270

```
Slot: initial elements have a nil hole at index {hole} (the array goes on to index {highest}) - the elements behind it would be ignored; build the array without the nil (a Slot element cannot be nil or None)
```

`q.Slot`의 `initial` 배열 중간에 `nil`이 있습니다.

**이럴 때 납니다**

- [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있고, `q.Slot({ a, nil, c })`처럼 `initial` 중간에 `nil`이 있을 때
- 흔히 조건부 원소를 `cond and x or nil`로 넣었을 때

**고치려면**

- 구멍 없이 배열을 만듭니다.
- 조건부 원소는 배열을 만든 뒤 `table.insert`로 넣거나, `Slot`을 만든 뒤 `slot:Add`로 넣습니다.
- `Slot`의 원소 자리에는 `nil`도 `q.None`도 둘 수 없습니다.

`q.debug`를 끈 채 `Slot`의 뒤쪽 원소가 나타나지 않으면, `initial`에 `nil` 구멍이 없는지 봅니다.

관련 항목: [`q.Slot<<T>>(initial?)`](/reference/core/06-slot/#qslottinitial)

### Quad0268

```
Slot:WhenIdle: fn must be a function (got {typeof(fn)})
```

`slot:WhenIdle`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `slot:WhenIdle(fn)`의 `fn`이 함수가 아닐 때
- `fn`이 `nil`일 때

**고치려면**

- `function(slot) … end`를 넘깁니다.

관련 항목: [`slot:WhenIdle(fn)`](/reference/core/06-slot/#slotwhenidlefn)

### Quad0168

```
{surface}: index must be a positive integer (got {tostring(index)})
```

CRUD의 인덱스로 1 이상의 정수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `Add`, `Remove`, `Replace`, `Extract`, `Splice`, `Move`, `Swap`의 `index`가 숫자가 아닐 때
- `index`가 정수가 아닐 때. NaN도 그렇습니다.
- `index`가 1보다 작을 때. `Remove(0)`, `Remove(-1)`이 그렇습니다.

메시지의 `{surface}`에는 `Slot:Add`처럼 실제로 부른 메서드 이름이 들어갑니다.

**고치려면**

- 1 이상의 정수 인덱스를 넘깁니다.

관련 항목: [`slot:Add(element, index?)`](/reference/core/06-slot/#slotaddelement-index)

### Quad0236

```
{surface}: index out of range (got {index}, limit {limit})
```

CRUD의 인덱스가 범위를 벗어났습니다.

**이럴 때 납니다**

- [`Quad0168`](#quad0168)과 같은 CRUD의 `index`가 정수이지만 1부터 길이까지를 벗어날 때
- `Add`와 `Splice`는 길이 더하기 1까지 받습니다.

**고치려면**

- 지금 길이에 맞는 인덱스를 넘깁니다. 범위 밖의 값을 가장 가까운 값으로 바꿔 주지 않습니다.

관련 항목: [`slot:Add(element, index?)`](/reference/core/06-slot/#slotaddelement-index)

### Quad0170

```
Slot: this element is already in this Slot (a second mount) - reorder with Move/Swap instead of adding it again
{surface}: the same element appears twice
```

`Slot`이 이미 든 원소를 다시 넣었습니다.

**이럴 때 납니다**

- `slot:Add(a); slot:Add(a)`처럼 같은 원소를 두 번 넣을 때
- `Replace(i, slot:Get(i))`처럼 같은 자리에 같은 원소를 다시 넣을 때
- `q.Slot({ a, a })`나 `Splice(i, 0, a, a)`처럼 한 호출 안에 같은 원소가 두 번 있을 때

원소를 넣는 그 순간에 나므로, 마운트 전 `Slot`에서도 같습니다.

한 호출 안의 중복은 [`q.debug`](/reference/core/01-quad-module/#qdebug)에 따라 메시지가 다릅니다. 번호는 같습니다.

| `q.debug` | 언제 | 메시지 |
|---|---|---|
| 켬 | 원소를 하나도 넣기 전에, 받은 값 그대로 비교해서 | 둘째 줄 |
| 끔 | 두 번째 값이 자리에 들어가는 순간 | 첫째 줄 |

`q.debug`를 켜면 같은 `State`를 두 번 넣은 것도 잡습니다. 같은 Instance를 쥔 서로 다른 `State` 둘은 값을 읽지 않으므로 여기서 잡히지 않고, 마운트할 때 [`Quad0156`](#quad0156)이 납니다.

여러 원소를 받는 호출이 중간에서 이 에러를 내면, 앞 원소가 이미 들어가 있지 않은지 봅니다.

**고치려면**

- 순서만 바꾸려면 `Move`나 `Swap`을 씁니다. 다시 넣는 것은 두 번째 마운트로 막힙니다.
- 한 호출 안에서는 원소를 한 번씩만 넘깁니다.

`Splice`가 같은 호출에서 빼는 원소를 다시 넣는 것은 됩니다. 빼는 쪽이 먼저 풀립니다.

관련 항목: [`slot:Splice(index, removeCount, ...newElements)`](/reference/core/06-slot/#slotspliceindex-removecount-newelements) · [`q.Slot<<T>>(initial?)`](/reference/core/06-slot/)

### Quad0173

```
{surface}: cannot add a Slot to itself or to one of its own descendants (that would be a cycle)
```

`Slot`을 자기 자신이나 자기 조상 `Slot`의 원소로 넣었습니다.

**이럴 때 납니다**

- [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있고, `Slot`을 자기 자신에 넣을 때
- 같은 때에 원소 관계로 이어진 자기 조상 `Slot`에 넣을 때

이 검사는 `q.debug`가 켜져 있을 때만 합니다. 끄면 넣는 줄은 그대로 지나갑니다. 개발 중에는 `q.debug`를 켜 둡니다.

**고치려면**

- 순환이 생기지 않게 구조를 바꿉니다.
- 인스턴스를 거친 순환은 이 검사가 잡지 않습니다. 그런 순환도 만들지 않습니다.

`q.debug`를 끈 채 `Slot`의 CRUD나 파괴에서 까닭 모를 스택 오버플로나 quad 안쪽 에러가 나면, `Slot`이 자기 조상에 들어가 있지 않은지 봅니다.

관련 항목: [`slot:Add(element, index?)`](/reference/core/06-slot/#slotaddelement-index)

### Quad0174

```
Slot:Splice: removeCount out of range
```

`:Splice`의 지울 개수가 범위를 벗어났습니다.

**이럴 때 납니다**

- `removeCount`가 숫자가 아닐 때
- `removeCount`가 음수이거나 소수일 때
- `index + removeCount - 1`이 지금 길이를 넘을 때

**고치려면**

- 실제로 남아 있는 만큼만 지웁니다. 넘치는 값을 줄여 주지 않습니다.

관련 항목: [`slot:Splice(index, removeCount, ...newElements)`](/reference/core/06-slot/#slotspliceindex-removecount-newelements)

### Quad0175

```
Slot:Get: index must be a number (got {typeof(index)})
```

`:Get`에 숫자가 아닌 인덱스를 넘겼습니다.

**이럴 때 납니다**

- `:Get`의 `index`가 숫자가 아닐 때

빈 자리처럼 `nil`을 돌려주지 않고 에러를 냅니다.

**고치려면**

- 숫자 인덱스를 넘깁니다.

범위 밖의 숫자는 됩니다. 에러 없이 `nil`을 돌려줍니다.

관련 항목: [`slot:Get(index)`](/reference/core/06-slot/#slotgetindex)

### Quad0176

```
Slot: initial elements must be a plain { element, ... } array (got {typeof(initial)} - a bare element or quad value needs the braces)
```

`q.Slot`의 `initial`로 평범한 배열이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Slot(initial)`의 `initial`이 테이블이 아닐 때
- `initial`에 메타테이블이 있을 때. quad 값이 그렇습니다.
- `Slot(frame)`처럼 중괄호 없이 값 하나만 넘길 때

**고치려면**

- `{ element, ... }` 모양의 평범한 배열로 감싸서 넘깁니다.

관련 항목: [`q.Slot<<T>>(initial?)`](/reference/core/06-slot/)

### Quad0177

```
Slot: initial elements must be an array - key "{tostring(k)}" is not an array position
```

`q.Slot`의 `initial`에 배열 자리가 아닌 키가 있습니다.

**이럴 때 납니다**

- `initial`의 키 중에 정수가 아니거나 1보다 작은 것이 있을 때

**고치려면**

- 1부터 시작하는 배열로 넘깁니다.

관련 항목: [`q.Slot<<T>>(initial?)`](/reference/core/06-slot/)

### Quad0178

```
dispose: value must not be nil
```

`q.dispose`에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.dispose(value)`의 `value`가 `nil`일 때

**고치려면**

- 파괴할 실제 값을 넘깁니다.

관련 항목: [`q.dispose(value)`](/reference/core/10-lifetime-sentinels/#qdisposevalue)

### Quad0179

```
dispose: this value is still held by a Slot or a mounted position - Remove/Extract it from a manual Slot, drop its key from a :List Slot's data, destroy the owner Slot (a detached element goes with its owner), or take it off its numeric-key seat first (Set(nil) the State holding it; a shorthand-managed child goes with its key) (if its owner was destroyed outside quad - `inst:Destroy()` - the value went with it and cannot be reused after its parent is destroyed; extract it before destroying, as with an Instance)
```

아직 어떤 자리에 놓인 값을 `q.dispose`했습니다.

**이럴 때 납니다**

- 아직 어떤 `Slot`의 원소인 값을 `dispose`할 때
- 마운트된 자리를 차지한 값을 `dispose`할 때. 정적 자식과 줄임 키가 만든 자식도 그렇습니다.
- [`source:SetAndDispose(v)`](/reference/core/02-source/#sourcesetanddisposev)가 옛 값을 파괴하려는데, 그 `Source` 말고 다른 자리가 옛 값을 쥐고 있을 때
- 같은 때에 그 사이의 `Debounce`나 `Blocker`가 전파를 늦춰, 옛 값이 아직 자리에 있을 때
- 숫자 키 자리에 직접 적은 `Slot`에 `q.dispose(slot)`을 부를 때

`SetAndDispose`에서 난 경우, 새 값은 이미 들어간 뒤입니다.

**고치려면**

| 값이 있는 곳 | 먼저 할 일 |
|---|---|
| 손으로 다루는 `Slot` | `Remove`나 `Extract`로 뺍니다 |
| `:List` `Slot` | `data`에서 그 키를 지웁니다 |
| 숫자 키 자리 | 그 자리를 쥔 `State`를 `:Set(nil)`합니다 |
| 줄임 키가 만든 자식 | 그 키를 `nil`로 합니다 |

- 주인 `Slot`째 파괴하려면, 그 `Slot`이 `State` 자리에 있을 때 `:Set(nil)`한 뒤 `dispose`하거나 호스트를 `dispose`합니다.
- 숫자 키 자리에 직접 적은 정적 자식은 뺄 공개 방법이 없습니다. [`Quad0156`](#quad0156)을 봅니다.

관련 항목: [`q.dispose(value)`](/reference/core/10-lifetime-sentinels/#qdisposevalue)

### Quad0180

```
dispose: this backend cannot dispose this value
```

`q.dispose`할 수 없는 값을 넘겼습니다.

**이럴 때 납니다**

- `dispose`에 준 값이 `Slot`도 아니고, 백엔드가 원소로 인정하는 값도 아닐 때. 백엔드가 인정하는 값은 `q.Backend.isInst`가 참인 값입니다.
- [`source:SetAndDispose(v)`](/reference/core/02-source/#sourcesetanddisposev)의 옛 값이 숫자, 문자열, 평범한 테이블 같은 값일 때. 새 값은 이미 들어간 뒤입니다.

백엔드가 설치되지 않은 모듈에서는 그 전에 `q.Backend.isInst`가 [`Quad0108`](/reference/errors/06-module-backend/#quad0108)을 냅니다.

**고치려면**

- `Slot`이나 `q.Backend.isInst`가 참인 값을 넘깁니다.
- 파괴할 것이 없는 `Source`에는 `SetAndDispose` 대신 `:Set`을 씁니다.

관련 항목: [`q.dispose(value)`](/reference/core/10-lifetime-sentinels/#qdisposevalue)

### Quad0238

```
Slot: handler-layer values (Ref/PreRef/PostRef/Observer/Effect/Modifier) cannot be elements
```

`Slot`의 원소로 다른 값에 붙이는 값을 넣었습니다.

**이럴 때 납니다**

- `Ref`, `PreRef`, `PostRef`, `Observer`, `Effect`, `Modifier`를 `Slot`의 원소로 넣을 때
- 생성자의 `initial`, `:Add`, `:Replace`, `:Splice`, `:List`, `:Single`의 새 원소 모두 같습니다.

이런 값은 마운트할 원소가 아니라 다른 원소에 붙이는 것입니다.

**고치려면**

- 그 값은 붙어야 할 실제 원소의 자리에 붙입니다.
- `Slot`에는 마운트할 수 있는 값만 넣습니다.

관련 항목: [원소 대수](/reference/core/06-slot/#원소-대수--넣는-자리와-꺼내는-자리의-타입이-다르다)

### Quad0239

```
Slot: nil/None cannot be an element - only actually mountable values
```

`Slot`의 원소로 `nil`이나 `q.None`을 넣었습니다.

**이럴 때 납니다**

- `nil`이나 `q.None`을 `Slot`의 원소로 넣을 때

`Slot`에서 빈 자리는 배열에 그 항목이 아예 없는 것입니다. 그래서 `nil`과 `q.None`은 원소가 될 수 없습니다.

**고치려면**

- 그 자리를 비우려면 `:Remove`, `:Extract`, `:Splice`로 배열에서 뺍니다.

관련 항목: [원소 대수](/reference/core/06-slot/#원소-대수--넣는-자리와-꺼내는-자리의-타입이-다르다)

### Quad0240

```
Slot: this backend cannot mount this value
```

백엔드가 마운트할 수 없는 값을 `Slot`의 원소로 넣었습니다.

**이럴 때 납니다**

- 백엔드의 `isInst`가 거짓인 값을 `Slot`의 원소로 넣을 때. Roblox 백엔드라면 `Instance`가 아닌 값입니다.

**고치려면**

- 백엔드가 마운트할 수 있는 값을 넣습니다. Roblox라면 `Instance`입니다.
- 또는 `State`, `Source`, 다른 `Slot`을 넣습니다.

관련 항목: [원소 대수](/reference/core/06-slot/#원소-대수--넣는-자리와-꺼내는-자리의-타입이-다르다)

### Quad0259

```
{surface}: opts.OwnsElements must be a boolean (got {typeof(opts.OwnsElements)})
```

`opts.OwnsElements`에 불리언이 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- `:List`나 `:Single`의 `opts.OwnsElements`가 `"false"`나 `0`처럼 불리언이 아닐 때

메시지의 `{surface}`에는 `Slot:List`나 `Slot:Single`이 들어갑니다.

**고치려면**

- `true`나 `false`를 넘깁니다.
- 또는 생략합니다. 생략하면 원소를 가집니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0260

```
Slot:List: data item #{i} is q.KeyGone - it is the marker updateFn receives when a key disappears, not a data value
```

`:List`의 `data` 항목으로 `q.KeyGone`을 넣었습니다.

**이럴 때 납니다**

- `data` 배열의 항목 자체가 `q.KeyGone`일 때

**고치려면**

- `data`에는 실제 값만 둡니다.
- 항목을 없애려면 배열에서 뺍니다.

`q.KeyGone`은 키가 사라질 때 `updateFn`이 받는 표시입니다.

관련 항목: [`slot:List(data, updateFn, keyFn?, opts?)`](/reference/core/06-slot/#slotlistdata-updatefn-keyfn-opts)

### Quad0271

```
Slot:Lazy: fn must be a function (got {typeof(fn)})
```

`slot:Lazy`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `slot:Lazy(fn)`의 `fn`이 함수가 아닐 때

**고치려면**

- 이 `Slot`의 내용을 만들어 돌려주는 함수를 넘깁니다.
- 이미 만든 원소라면 `Lazy` 없이 `q.Slot { element }`로 넣습니다.

관련 항목: [`slot:Lazy(fn)`](/reference/core/06-slot/#slotlazyfn)

### Quad0272

```
Slot:Lazy: fn must return one value (got {out.n}) - put several elements in a Slot and return that (what fn returned is not cleaned up; the Slot stays empty)
```

`slot:Lazy`의 `fn`이 값을 둘 이상 돌려줬습니다.

**이럴 때 납니다**

- `fn`이 값을 둘 이상 돌려줄 때. 그 `Slot`이 처음 마운트되는 자리에서 납니다.

`fn`이 돌려준 원소들은 quad가 정리하지 않습니다. 그 `Slot`은 빈 채로 남고, `fn`은 다시 불리지 않습니다.

**고치려면**

- 여러 원소는 `q.Slot { a, b, c }`에 담아 그 `Slot` 하나를 돌려줍니다.

관련 항목: [`slot:Lazy(fn)`](/reference/core/06-slot/#slotlazyfn)

### 폐기된 번호

업데이트로 폐기되어 더는 나오지 않는 에러 번호입니다. 옛 번호를 만났다면 아래 목록에서 지금 쓰는 번호를 찾습니다.

<details>
<summary>폐기된 번호 목록</summary>

- <a id="quad0141"></a>**Quad0141** — 이제 던지지 않습니다. `Slot`을 props의 문자 키 값 자리에 두면, 직접이든 `State`나 `Store`에 담아서든 [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076)이 같은 안내를 합니다. 그 메시지에는 `brand: Slot`과 ` - a quad value at a string key: it belongs in a numeric (array) slot` 꼬리가 붙습니다. 문자 키가 클래스의 프로퍼티 이름이면 프로퍼티로 먼저 처리되니, [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜 경고 한 줄로 찾습니다. 이 번호는 다른 에러에 다시 쓰지 않습니다. 옛 문구: `Slot: must be an array item, not the value of a {typeof(k)} key`
- <a id="quad0151"></a>**Quad0151** — 4.0.0부터 같은 실수는 [`Quad0142`](#quad0142)입니다. 옛 문구: `Slot:List: data must be a plain array or a State of one (got {typeof(data)})`
- <a id="quad0158"></a>**Quad0158** — 4.0.0부터 같은 실수는 [`Quad0020`](/reference/errors/02-dispatch-bookkeeping/#quad0020)입니다. 옛 문구: `Bookkeeping.claimOwnerAt: inst (ownerKey) must not be nil`
- <a id="quad0160"></a>**Quad0160** — 4.0.0부터 같은 실수는 [`Quad0156`](#quad0156)입니다. 옛 문구: `Bookkeeping.claimOwnerAt: this element is already mounted elsewhere - one value takes one seat, so the same element cannot sit in two parent tables, twice in one table, or in two Slots` (+ 런타임엔 "if its owner was destroyed outside quad …" 꼬리)
- <a id="quad0162"></a>**Quad0162** — 4.0.0부터 같은 실수는 [`Quad0020`](/reference/errors/02-dispatch-bookkeeping/#quad0020)입니다. 옛 문구: `Bookkeeping.releaseOwner: ownerKey must not be nil`
- <a id="quad0164"></a>**Quad0164** — 4.0.0부터 같은 실수는 [`Quad0140`](#quad0140)입니다. 옛 문구: `Slot: destroyed Slot cannot be mounted`
- <a id="quad0165"></a>**Quad0165** — 4.0.0부터 같은 실수는 [`Quad0140`](#quad0140)입니다. 옛 문구: `Slot: destroyed Slot cannot be reused`
- <a id="quad0169"></a>**Quad0169** — 이제 던지지 않습니다. `Slot` CRUD는 원소로 넣는 `State`의 값을 넣을 때 읽지 않습니다. 그 값이 파괴된 `Slot`이면, 그 `Slot`이 마운트될 때나 그 뒤 값이 바뀔 때 [`Quad0140`](#quad0140)이 같은 뜻으로 납니다. 이 번호는 다른 에러에 다시 쓰지 않습니다. 참고: [죽은 Slot과 마운트 규칙](/reference/core/06-slot/#죽은-slot과-마운트-규칙). 옛 문구: `{surface}: destroyed Slot cannot be an element`
- <a id="quad0171"></a>**Quad0171** — 4.0.0부터 같은 실수는 [`Quad0170`](#quad0170)입니다. 옛 문구: `{surface}: the same element appears twice`
- <a id="quad0172"></a>**Quad0172** — 4.0.0부터 같은 실수는 [`Quad0156`](#quad0156)입니다. 옛 문구: `Slot: this element is already mounted - multiple mounts are not allowed` (+ 같은 꼬리)
- <a id="quad0241"></a>**Quad0241** — 4.0.0부터 같은 실수는 [`Quad0219`](/reference/errors/07-roblox/#quad0219)입니다. 옛 문구: `Slot: this element is not claimed by quad - build it with q.Elem or take it over with Claim first (an Instance made by another quad module instance also counts as not claimed here, and so does a destroyed one - a destroyed Instance cannot be reused)`
- <a id="quad0242"></a>**Quad0242** — 4.0.0부터 같은 실수는 [`Quad0140`](#quad0140)입니다. 옛 문구: `Slot: destroyed Slot cannot be an element`

</details>
