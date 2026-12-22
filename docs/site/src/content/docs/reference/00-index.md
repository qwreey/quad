---
title: 심볼 색인
description: quad 공개 표면 전체를 심볼 이름으로 찾아가는 색인
---
공개 표면의 심볼을 이름으로 찾는 곳입니다. 각 줄의 링크는 그 심볼을 자세히 설명하는 쪽을 가리킵니다. 같은 심볼이 두 쪽에 나오면 둘 다 적었습니다. 예를 들어 `Slot`의 센티널이 그렇습니다.

읽는 순서가 필요하면 색인 대신 [시작하기](/getting-started/00-installation/), [실전 레시피](/how-to/01-component-conventions/), 이 색인의 순서로 따라갑니다.

표기는 이렇습니다.

- 모듈 인스턴스는 `q`입니다.
- 백엔드 표면은 `q.Elem "Frame"`처럼 클래스 이름을 먼저 받는 꼴로 씁니다.
- `q.X`는 모듈 표면의 값, `x:Method()`는 그 값의 메서드, `x.Field`는 필드입니다.
- `<<T>>`는 명시 타입 인자입니다.

## 관측과 계약

레퍼런스는 정의되지 않은 동작이 어떻게 고장 나는지 적지 않습니다. "하지 않습니다"와 대신 할 것을 적고, 증상에서 원인을 찾을 단서가 있으면 "…이면 …을 봅니다"로 한 줄 적습니다. 단서는 그 증상이 늘 난다는 약속이 아닙니다.

콜백이 던진 뒤의 상태도 약속하지 않습니다. 던진 뒤에 대해 quad가 약속하는 것은 둘뿐입니다.

- 던진 [`Observer`](/reference/core/05-observer-effect/#stateobserverfn)의 콜백은 다음 변경에 다시 불립니다.
- `fn`이 던진 [`Effect`](/reference/core/05-observer-effect/#qeffectfn-deps)는 더 불리지 않습니다.

둘이 왜 다른지는 [Quadnomicon 12](/quadnomicon/12-two-ways-to-receive-a-wave/)에서 풀어 봅니다.

## 안정성

quad는 [SemVer](https://semver.org/lang/ko/)를 따릅니다. 호환이 깨지는 변경은 메이저 버전에만 싣습니다. 바꿀 때는 새 표면을 먼저 내고, 옛 것을 Deprecated로 두었다가 다음 메이저에서 지웁니다.

어떤 실수가 어느 [에러 번호](/reference/errors/00-index/)로 보고되는지도 이 약속에 듭니다. 메시지의 문구는 들지 않습니다.

타입을 실제 계약에 맞게 좁히는 변경은 마이너 버전에 실을 수 있습니다. 문서가 허용한 적 없는 쓰임을 타입 에러로 막는 변경이고, 예를 들어 메서드 필드에 함수를 대입하는 것이 그렇습니다. 이런 변경은 [CHANGELOG](/changelog/)의 Changed에 적습니다.

아래 unstable 표면은 이 약속 밖입니다. 마이너 버전에서도 바뀔 수 있고, 바뀌면 [CHANGELOG](/changelog/)의 Changed에 `(unstable)`을 달아 알립니다.

- [`Tween`의 콜백 셋](/reference/roblox/06-tween-animate/#프로퍼티에서의-동작): `Started`, `Completed`, `Cancelled`가 언제, 몇 번, 어떤 순서로 불리는지
- [`tween:Wrapped(wrap)`](/reference/roblox/06-tween-animate/#tweenwrappedwrap)와 [`tween:Mapped(fn)`](/reference/roblox/06-tween-animate/#tweenmappedfn)의 둘째 인자 `wrap`
- [`q.ForClasses<<Map>>()`](/reference/roblox/02-elem/#qforclassesmap)와, 타입 함수가 클래스 타입에서 계산하는 표면의 세부. 런타임 동작이 아니라 타입 쪽 이야기입니다.

`__quad`로 시작하는 필드는 안쪽 표기라 공개 표면이 아니고, 언제든 바뀔 수 있습니다. 타입 정의에 보이는 팬텀 필드와 값의 브랜드 필드가 그렇습니다. 타입을 직접 쓸 때는 그 필드를 적지 말고 `StateMarker<T>`, `RefInMarker<T>` 같은 공개 이름을 씁니다.

## 에러 코드

quad가 던지는 모든 에러는 `QuadNNNN`으로 시작합니다. 번호로 찾는 설명은 [에러 코드 색인](/reference/errors/00-index/)에 있습니다.

## 모듈과 설치

quad 모듈 인스턴스를 만들고, 초기화 함수와 플러그인과 백엔드 프로바이더를 붙이는 심볼입니다.

| 심볼 | 페이지 |
|---|---|
| `q.NewModule()`(3.3까지 `q.New()`) | [core/01 — Quad 모듈](/reference/core/01-quad-module/#qnewmodule) |
| `q.Raw` | [core/01](/reference/core/01-quad-module/#qraw) |
| `q:RunInit(initFn)` | [core/01](/reference/core/01-quad-module/#qruninitinitfn) |
| `q:AddPlugin(pluginFn)` | [core/01](/reference/core/01-quad-module/#qaddpluginpluginfn) |
| `q:UseProvider(providerFn)` | [core/01](/reference/core/01-quad-module/#quseproviderproviderfn) · [roblox/01 — 설치](/reference/roblox/01-install/) |
| `q.Version` | [core/01](/reference/core/01-quad-module/#qversion) |
| `q:GetOrCreate(key, build)` | [core/01](/reference/core/01-quad-module/#qgetorcreatekey-build) |
| `q:AssertProvider(name, versionPattern)` | [core/01](/reference/core/01-quad-module/#qassertprovidername-versionpattern) |
| `q.debug` | [core/01](/reference/core/01-quad-module/#qdebug) |
| `q.errorNamespace` | [core/01](/reference/core/01-quad-module/#qerrornamespace) · [extend/01](/reference/extend/01-backend-provider-contract/) |
| `q.Relate()` | [core/01](/reference/core/01-quad-module/#qrelate) |
| `q.moduleIdentity` | [core/01](/reference/core/01-quad-module/#qmoduleidentity) |
| `QuadRoblox` | [roblox/01 — 설치](/reference/roblox/01-install/) |
| `RobloxExtension` | [roblox/01](/reference/roblox/01-install/) |

## 반응형 코어

값이 흐르는 그래프를 만드는 심볼입니다. 값을 쓰는 원천, 거기서 파생되는 노드, 이름 붙은 원천 묶음이 있습니다.

| 심볼 | 페이지 |
|---|---|
| `q.Source(value)` | [core/02 — Source](/reference/core/02-source/) |
| `source:Set(v)` | [core/02](/reference/core/02-source/) |
| `source:SetIfChanged(v)` | [core/02](/reference/core/02-source/) |
| `source:SetAndDispose(v)` | [core/02](/reference/core/02-source/) |
| `source:Emit()` | [core/02](/reference/core/02-source/) |
| `source.Revision` | [core/02](/reference/core/02-source/) |
| `state:Get()` | [core/03 — State](/reference/core/03-state/) |
| `state:Compute(fn, ...deps)` | [core/03](/reference/core/03-state/) |
| `state:Depend(...)` | [core/03](/reference/core/03-state/) |
| `state:Apply(factory)` | [core/03](/reference/core/03-state/) · [sugar/06](/reference/sugar/06-blocker/) |
| `state:Observer(fn)` | [core/05 — Observer·Effect](/reference/core/05-observer-effect/) · [core/03](/reference/core/03-state/) |
| `state:Gate(setup)` | [core/03](/reference/core/03-state/) |
| `q.Marker.toState(m)` | [core/03](/reference/core/03-state/) |
| `q.Marker.toSource(m)` | [core/03](/reference/core/03-state/) |
| `q.Marker.toRef(m)` · `toRefOut(m)` · `toRefIn(m)` | [core/07](/reference/core/07-ref/) |
| `q.Store(defaults)` | [core/04 — Store](/reference/core/04-store/) |
| `store.key`(선언된 필드) | [core/04](/reference/core/04-store/) |
| `store:Of<<U>>(name)` | [core/04](/reference/core/04-store/) |
| `store:Names()` | [core/04](/reference/core/04-store/) |

## 구독 핸들

값이 바뀔 때 부를 콜백을 그래프의 잎에 다는 핸들 둘과, 그 구독을 켜고 끄는 메서드입니다.

| 심볼 | 페이지 |
|---|---|
| `q.Effect(fn, ...deps)` | [core/05 — Observer·Effect](/reference/core/05-observer-effect/) |
| `observer.Subscribed` | [core/05](/reference/core/05-observer-effect/) |
| `observer:Subscribe()` | [core/05](/reference/core/05-observer-effect/) |
| `observer:WeakSubscribe()` | [core/05](/reference/core/05-observer-effect/) |
| `observer:Unsubscribe()` | [core/05](/reference/core/05-observer-effect/) |
| `observer:WeakUnsubscribe()` | [core/05](/reference/core/05-observer-effect/) |
| `effect:Rerun()` | [core/05](/reference/core/05-observer-effect/) |
| `effect:Subscribe()` | [core/05](/reference/core/05-observer-effect/) |
| `effect:WeakSubscribe()` | [core/05](/reference/core/05-observer-effect/) |
| `effect:Unsubscribe()` | [core/05](/reference/core/05-observer-effect/) |
| `effect:WeakUnsubscribe()` | [core/05](/reference/core/05-observer-effect/) |

## 전파 게이트

값은 늘 최신으로 두고, 아래로의 알림만 묶었다가 한 번에 내보내는 심볼입니다.

| 심볼 | 페이지 |
|---|---|
| `q.Blocker()` | [sugar/06 — Blocker](/reference/sugar/06-blocker/) |
| `blocker.Blocking` | [sugar/06](/reference/sugar/06-blocker/) |
| `blocker:On()` | [sugar/06](/reference/sugar/06-blocker/) |
| `blocker:Off()` | [sugar/06](/reference/sugar/06-blocker/) |
| `blocker:OffWithoutEmit()` | [sugar/06](/reference/sugar/06-blocker/) |
| `blocker:Policy(emit)` | [sugar/06](/reference/sugar/06-blocker/) |

## Slot

자식이 들어갈 자리를 잡고, 손으로 넣고 빼거나 데이터로 목록을 만들어 그 안을 채우는 심볼입니다.

| 심볼 | 페이지 |
|---|---|
| `q.Slot<<T>>(initial?)` | [core/06 — Slot](/reference/core/06-slot/) |
| `slot.Length` | [core/06](/reference/core/06-slot/) |
| `slot.Offset` | [core/06](/reference/core/06-slot/) |
| `slot:Add(element, index?)` | [core/06](/reference/core/06-slot/) |
| `slot:Remove(index)` | [core/06](/reference/core/06-slot/) |
| `slot:Replace(index, newElement)` | [core/06](/reference/core/06-slot/) |
| `slot:Extract(index, newElement?)` | [core/06](/reference/core/06-slot/) |
| `slot:ExtractAll()` | [core/06](/reference/core/06-slot/) |
| `slot:Splice(index, removeCount, ...)` | [core/06](/reference/core/06-slot/) |
| `slot:Clear()` | [core/06](/reference/core/06-slot/) |
| `slot:Move(oldIndex, newIndex)` | [core/06](/reference/core/06-slot/) |
| `slot:Swap(indexA, indexB)` | [core/06](/reference/core/06-slot/) |
| `slot:Get(index)` | [core/06](/reference/core/06-slot/) |
| `slot:IndexOf(element)` | [core/06](/reference/core/06-slot/) |
| `slot:WhenIdle(fn)` | [core/06](/reference/core/06-slot/) |
| `slot:List(data, updateFn, keyFn?, opts?)` | [core/06](/reference/core/06-slot/) |
| `slot:Single(state, updateFn?, opts?)` | [core/06](/reference/core/06-slot/) |

## Ref

quad가 만든 인스턴스를 손에 쥐는 세 종류의 참조와, 채워질 때를 기다리거나 받아 보는 방법입니다.

| 심볼 | 페이지 |
|---|---|
| `q.Ref<<T>>(default)` | [core/07 — Ref](/reference/core/07-ref/) |
| `q.PreRef<<T>>(default)` | [core/07](/reference/core/07-ref/) |
| `q.PostRef<<T>>(default)` | [core/07](/reference/core/07-ref/) |
| `ref.Value` | [core/07](/reference/core/07-ref/) |
| `ref.Revision` | [core/07](/reference/core/07-ref/) |
| `ref.Callbacks` | [core/07](/reference/core/07-ref/) |
| `ref.WeakCallbacks` | [core/07](/reference/core/07-ref/) |
| `ref:Set(value)` | [core/07](/reference/core/07-ref/) |
| `ref:Callback(fn)` | [core/07](/reference/core/07-ref/) |
| `ref:WeakCallback(fn)` | [core/07](/reference/core/07-ref/) |
| `ref:Uncallback(fn)` | [core/07](/reference/core/07-ref/) |
| `ref:Wait(thread?)` | [core/07](/reference/core/07-ref/) |
| `ref:Unwrap()` | [core/07](/reference/core/07-ref/) |
| `ref:UnwrapWait()` | [core/07](/reference/core/07-ref/) |

## Modifier

프로퍼티 묶음을 불변 값으로 들고 다니며 합치고, 덮어쓰고, 다운캐스트하는 심볼입니다.

| 심볼 | 페이지 |
|---|---|
| `q.Raw.Modifier(...)`(3.3까지 `q.Modifier(...)`) | [core/08 — Modifier](/reference/core/08-modifier/) |
| `mod:<Field>(value)` | [core/08](/reference/core/08-modifier/) · [roblox/03](/reference/roblox/03-modifier-spread/#modfieldvalue) |
| `mod:Peek<<T>>(key)` | [core/08](/reference/core/08-modifier/) |
| `mod:Apply(factory)` | [core/08](/reference/core/08-modifier/) |
| `mod:Overridden(...)` | [core/08](/reference/core/08-modifier/) |
| `mod:As(name)` | [core/08](/reference/core/08-modifier/) |
| `mod:As<Class>()` | [core/08](/reference/core/08-modifier/) · [roblox/03](/reference/roblox/03-modifier-spread/#modasclass) |
| `q.Raw.Modifier.Overridden(...)` | [core/08](/reference/core/08-modifier/) |
| `q.Raw.Modifier.TypedFactory<<T>>(name)` | [core/08](/reference/core/08-modifier/) |
| `q.Raw.Modifier.DefineSubtype(parent, subtype)` | [core/08](/reference/core/08-modifier/) |
| `q.Modifier "Class" (...)`(3.3까지 `D.Modifier.<Class>(...)`) | [roblox/03 — Modifier와 Spread](/reference/roblox/03-modifier-spread/#qmodifier-class-) |
| `mod:As()` / `mod:As<<T>>()` | [roblox/03](/reference/roblox/03-modifier-spread/#modas--modasname--modast) · [core/08](/reference/core/08-modifier/) |
| `Modifier<C>` / `ModifierInto<C>`(3.3까지 `<Class>Modifier` / `Into<Class>`) | [roblox/03](/reference/roblox/03-modifier-spread/#modifierc--modifierintoc--spreadc--spreadintoc) |
| `q.Spread "Class" (props)` / `spread:Append(other)` | [roblox/03](/reference/roblox/03-modifier-spread/#qspread-class-props) |
| `Spread<C>` / `SpreadInto<C>` | [roblox/03](/reference/roblox/03-modifier-spread/#modifierc--modifierintoc--spreadc--spreadintoc) |
| `q.Raw.Spread(t)` | [core/01](/reference/core/01-quad-module/#qraw) |

## Tag / Attr

인스턴스에 `CollectionService` 태그와 어트리뷰트를 선언으로 붙이는, 숫자 키 자리에 놓는 값 둘입니다.

| 심볼 | 페이지 |
|---|---|
| `q.Tag(...names)` | [core/09 — Tag·Attr](/reference/core/09-tag-attr/) |
| `tag:Added(names)` | [core/09](/reference/core/09-tag-attr/) |
| `tag:Removed(names)` | [core/09](/reference/core/09-tag-attr/) |
| `tag:Contains(...names)` | [core/09](/reference/core/09-tag-attr/) |
| `for name in tag` | [core/09](/reference/core/09-tag-attr/) |
| `tag:Apply(factory)` | [core/09](/reference/core/09-tag-attr/) |
| `q.Tag.Merged(...tags)` | [core/09](/reference/core/09-tag-attr/) |
| `q.Attr(...)` | [core/09](/reference/core/09-tag-attr/) |
| `attr:NameMap()` | [core/09](/reference/core/09-tag-attr/) |
| `q.Attr.Merged(...)` | [core/09](/reference/core/09-tag-attr/) |
| `q.Attr.Overridden(...)` | [core/09](/reference/core/09-tag-attr/) |
| `q.AttrKey(name)` | [core/09](/reference/core/09-tag-attr/) |
| `q.StringAttr(name, value)` | [core/09](/reference/core/09-tag-attr/) |
| `q.NumberAttr(name, value)` | [core/09](/reference/core/09-tag-attr/) |
| `q.BooleanAttr(name, value)` | [core/09](/reference/core/09-tag-attr/) |

## 센티널과 생명주기

자리를 비우거나 원소를 떼어 두는 특수 값과, 값의 수명을 인스턴스에 묶는 백엔드 표면입니다.

| 심볼 | 페이지 |
|---|---|
| `q.None` | [core/10 — 생명주기와 센티널](/reference/core/10-lifetime-sentinels/#qnone) |
| `q.Detach` | [core/10](/reference/core/10-lifetime-sentinels/#qdetach) · [core/06](/reference/core/06-slot/) |
| `q.KeyGone` | [core/10](/reference/core/10-lifetime-sentinels/#qkeygone) · [core/06](/reference/core/06-slot/) |
| `q.Void` | [core/10](/reference/core/10-lifetime-sentinels/#qvoid) |
| `q.dispose(value)` | [core/10](/reference/core/10-lifetime-sentinels/#qdisposevalue) · [core/06](/reference/core/06-slot/) |
| `q.MapperRoot` | [core/10](/reference/core/10-lifetime-sentinels/#qmapperroot) · [roblox/04](/reference/roblox/04-claim-mapper/) |
| `q.Raw.Mapper(className)`(3.3까지 `q.newMapperClass`) | [core/01](/reference/core/01-quad-module/#qraw) |
| `q.Backend.bindLifetime(inst, value)` | [core/10](/reference/core/10-lifetime-sentinels/#qbackendbindlifetimeinst-value) · [extend/01](/reference/extend/01-backend-provider-contract/) |
| `q.Backend.unbindLifetime(value)` | [core/10](/reference/core/10-lifetime-sentinels/#qbackendunbindlifetimevalue) · [extend/01](/reference/extend/01-backend-provider-contract/) |
| `q.Backend.canBound(value)` | [core/10](/reference/core/10-lifetime-sentinels/#qbackendcanboundvalue) · [extend/01](/reference/extend/01-backend-provider-contract/) |
| `q.Backend.canExecute(value)` | [core/10](/reference/core/10-lifetime-sentinels/#qbackendcanexecutevalue) · [extend/01](/reference/extend/01-backend-provider-contract/) |
| `q.Backend.isClaimed(inst)` | [core/10](/reference/core/10-lifetime-sentinels/#qbackendisclaimedinst) · [extend/01](/reference/extend/01-backend-provider-contract/#3-판정훅조회-op) |

## 브랜드 술어

받은 값이 quad의 어떤 종류인지 되묻는 술어 묶음입니다.

아래 술어는 모두 [core/11 브랜드 술어](/reference/core/11-predicates/)의 한 표에 있습니다.

`q.isEpoch` · `q.isSource` · `q.isState` · `q.isStore` · `q.isObserver` · `q.isEffect` · `q.isBlocker` · `q.isContext` · `q.isProvider` · `q.isModifier` · `q.isRef` · `q.isPreRef` · `q.isPostRef` · `q.isMapperDescriptor` · `q.isSlot` · `q.isTag` · `q.isAttr` · `q.isAttrKey`

| 심볼 | 페이지 |
|---|---|
| `q.Backend.isInst(value)` | [core/11](/reference/core/11-predicates/) · [extend/01](/reference/extend/01-backend-provider-contract/) |
| `q.Backend.provider` | [extend/01](/reference/extend/01-backend-provider-contract/#qbackendprovider) · [core/01](/reference/core/01-quad-module/#qassertprovidername-versionpattern) |
| `q.isTween(x)` | [core/11](/reference/core/11-predicates/) · [roblox/06](/reference/roblox/06-tween-animate/) |
| `q.BrandPredicates` | [core/11](/reference/core/11-predicates/#qbrandpredicates) |
| `q.Protocols.DispatchHint` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qprotocolsdispatchhint) |

## 슈거

코어 위에 얹힌 것입니다. 값 가방, 연산 콤비네이터, 시간 게이트, 생명주기 훅, 에러 격리가 있습니다.

| 심볼 | 페이지 |
|---|---|
| `q.Context()` | [sugar/01 — Context](/reference/sugar/01-context/) |
| `q.Context.Provider(name?)` | [sugar/01](/reference/sugar/01-context/) |
| `ctx:Set(provider, value)` | [sugar/01](/reference/sugar/01-context/) |
| `ctx:Get(provider)` | [sugar/01](/reference/sugar/01-context/) |
| `ctx:Peek(provider)` | [sugar/01](/reference/sugar/01-context/) |
| `provider.Name` | [sugar/01](/reference/sugar/01-context/) |
| `q.Operator.Not` | [sugar/02 — Operator](/reference/sugar/02-operator/) |
| `q.Operator.Sum(...)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Product(...)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Min(...)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Max(...)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Clamp(lo, hi)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Band(...)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Bor(...)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Bxor(...)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Bnot` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Shl(n)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Shr(n)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Alternative(default)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Operator.Indexed<<V>>(key)` | [sugar/02](/reference/sugar/02-operator/) |
| `q.Debounce{...}` | [sugar/03 — Debounce·Throttle](/reference/sugar/03-debounce-throttle/) |
| `q.Throttle{...}` | [sugar/03](/reference/sugar/03-debounce-throttle/) |
| `handle:Flush()` / `handle:Cancel()` | [sugar/03](/reference/sugar/03-debounce-throttle/) |
| `factory:Flush()` / `factory:Cancel()`(`TimedGate` 브로드캐스트) | [sugar/03](/reference/sugar/03-debounce-throttle/) |
| `q.OnCreated<<I>>(fn)` | [sugar/04 — 생명주기 훅](/reference/sugar/04-lifecycle-hooks/) |
| `q.OnRendered<<I>>(fn)` | [sugar/04](/reference/sugar/04-lifecycle-hooks/) |
| `q.OnDestroyed(fn)` | [sugar/04](/reference/sugar/04-lifecycle-hooks/) |
| `q.Fallback(base, onError)` | [sugar/05 — Fallback·Traceback](/reference/sugar/05-fallback-traceback/) |
| `q.Traceback(base, onError)` | [sugar/05](/reference/sugar/05-fallback-traceback/) |

## Roblox 백엔드

`quad-roblox`가 얹는 표면입니다. 인스턴스 선언, 이미 있는 트리를 맡기는 `Claim`, 프로퍼티 지켜보기, 트윈이 있습니다.

| 심볼 | 페이지 |
|---|---|
| `q.Elem "Class" (props)`(3.3까지 `q.Declaration` — `D.<Class>(props)`·`D.New`) | [roblox/02 — Elem](/reference/roblox/02-elem/#qelem-class-props) |
| 숏핸드 키 `UICorner` / `UIPadding` / `UIPaddingOffset` / `UIScale` | [roblox/02](/reference/roblox/02-elem/#숏핸드-키-넷) |
| `q.ForClasses<<Map>>()` | [roblox/02](/reference/roblox/02-elem/#qforclassesmap) |
| `Props<C>` / `PropsHashPart<C>` / `PropsArrayItem<C>` / `MapperProps<C>` / `ElemCtor<C>` / `PropertyMap<C>` | [roblox/02](/reference/roblox/02-elem/#타입-이름--propsc--elemctorc--propertymapc) |
| `Modifier<C>` / `ModifierInto<C>` / `Spread<C>` / `SpreadInto<C>` / `ModifierField<T>` / `ModifierFieldOut<T>` | [roblox/03](/reference/roblox/03-modifier-spread/#modifierc--modifierintoc--spreadc--spreadintoc) |
| `OnChangeDescriptor<K>` / `OnEventDescriptor<K>` | [roblox/05](/reference/roblox/05-onchange/#qonchange-class-name-fn) |
| `q.Claim(inst, descriptor)` | [roblox/04 — Claim·Mapper](/reference/roblox/04-claim-mapper/) |
| `q.Mapper "Class" (key)(props)`(3.3까지 `D.Mapper.<Class>`) | [roblox/04](/reference/roblox/04-claim-mapper/#qmapper-class-keyprops) |
| `q.MapperRoot`(3.3까지 `D.Mapper.Root`도) | [roblox/04](/reference/roblox/04-claim-mapper/#qmapperroot) |
| `q.OnChange "Class" "Name" (fn)` | [roblox/05 — OnChange·OnEvent·Out](/reference/roblox/05-onchange/#qonchange-class-name-fn) |
| `q.OnEvent "Class" "Name" (fn)` | [roblox/05](/reference/roblox/05-onchange/#qonevent-class-name-fn) |
| `q.Out "Class" "Name" (src)` | [roblox/05](/reference/roblox/05-onchange/#qout-class-name-src) |
| `q.Tween(opts)` | [roblox/06 — Tween·Animate](/reference/roblox/06-tween-animate/) |
| `tween:Mapped(fn)` | [roblox/06](/reference/roblox/06-tween-animate/) |
| `q.Animate(info)` | [roblox/06](/reference/roblox/06-tween-animate/) |

## 확장 계약

자기 백엔드나 핸들러를 직접 붙일 때 쓰는 계약입니다. 주입 op, 핸들러 레코드, 디스패치와 부기의 표면이 있습니다.

| 심볼 | 페이지 |
|---|---|
| 주입 슬롯 전체(`holdLifetime`/`releaseLifetime`/`isHeld`/`isHeldBy`, `native*`, `onDestroying`, `nativeClaim`, `isClaimed`, `nativeFindChild`, `addTag`, `removeTag`, `setAttr`, `setTimeout`, `clearTimeout`) | [extend/01 — 백엔드 프로바이더 규약](/reference/extend/01-backend-provider-contract/) |
| `Brand()`(`quad_types` 런타임 값) · `brand:Register(v)` · `brand:Is(v)` | [extend/01 §3.1](/reference/extend/01-backend-provider-contract/#31-자기-값-타입에-브랜드-붙이기--brand) |
| `Handler` 레코드(`isHandlable`/`priority`/`process`/`name`/`keyType`/`debugOnly`) | [extend/02 — 디스패치 핸들러 계약](/reference/extend/02-dispatch-handler-contract/#handler-레코드) |
| retractor `(nextValue, retracting)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#retractor) |
| `q.Dispatch.HANDLER_PRIORITY_HIGH` / `_NORMAL` / `_LOW` / `_FALLBACK` | [extend/02](/reference/extend/02-dispatch-handler-contract/#우선순위-밴드) |
| `q.Dispatch.addHandler(handler)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qdispatchaddhandlerhandler) |
| `q.Dispatch.listHandlers()` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qdispatchlisthandlers) |
| `q.Dispatch.getHandler(inst, key, value)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qdispatchgethandlerinst-key-value) |
| `q.Dispatch.process(inst, key, value, index)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qdispatchprocessinst-key-value-index) |
| `q.Dispatch.retractFrom(inst, key, index)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qdispatchretractfrominst-key-index) |
| `q.Dispatch.drive(inst, flattened)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qdispatchdriveinst-flattened) |
| `q.Bookkeeping.setLength(ownerKey, i, len, anchor?, element?)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qbookkeepingsetlengthownerkey-i-len-anchor-element) |
| `q.Bookkeeping.setOffsetSource(ownerKey, i, source)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qbookkeepingsetoffsetsourceownerkey-i-source) |
| `q.Bookkeeping.setEmpty(ownerKey, i, anchor?)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qbookkeepingsetemptyownerkey-i-anchor) |
| `q.Bookkeeping.getOffsetAt(ownerKey, at)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qbookkeepinggetoffsetatownerkey-at) |
| `q.Bookkeeping.getBookkeeping(ownerKey)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qbookkeepinggetbookkeepingownerkey) |
| `q.Bookkeeping.claimOwnerAt(element, inst, k)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qbookkeepingclaimowneratelement-inst-k) |
| `q.Bookkeeping.releaseOwner(element, ownerKey)` | [extend/02](/reference/extend/02-dispatch-handler-contract/#qbookkeepingreleaseownerelement-ownerkey) |

## 타입

타입 계약의 정본은 `quad-types/src/init.luau` 한 파일입니다. 거기에 선언된 것은 이렇습니다.

- 값 타입: `State<T>`, `Source<T>`, `Slot<T>`, `Ref<T>`, `Store<T>`, `Handler`, `Dispatch` 등
- 입력 자리의 마커: `StateMarker<T>`, `SourceMarker<T>`, `SlotMarker<T>`, `RefMarker<T>`, `RefOutMarker<T>`, `RefInMarker<T>` 등
- 라이브러리 진입점이 게임의 `q`를 받는 `QuadMarker`, Ref 뷰 `RefOut<T>`와 `RefIn<T>`
- 출력 자리의 `ModifierFieldOut<T>`
- 센티널 타입: `None`, `Detach`, `KeyGone`, `MapperRoot`

백엔드가 가진 타입은 예외입니다. 엔진을 아는 타입은 코어가 아니라 그 백엔드에 삽니다.

| 타입 | 정본 |
|---|---|
| `Tween<T>`, `TweenData<T>`, `TweenOptions<T>`, `TweenOverride`, `TweenConstructor`, `AnimateInfo`, `AnimateFn` | `quad-roblox-types/src/types.luau` |
| 백엔드 확장의 모양 `RobloxExtension` | `quad-roblox-types/src/init.luau`. `quad-roblox/src/init.luau`가 다시 내보냅니다. |
| 클래스를 인자로 받는 표면 타입: `Props<C>`, `Modifier<C>`, `ModifierInto<C>`, `Spread<C>`, `OnChangeDescriptor<K>` 등 | 타입 함수 모듈 `quad-roblox-types/src/Surface/init.luau` |

각 타입이 왜 그 모양인지는 [Quadnomicon 4권](/quadnomicon/04-covariant-markers/)이 다룹니다.
