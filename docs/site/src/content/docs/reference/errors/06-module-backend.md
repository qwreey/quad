---
title: "에러 코드 — 모듈·백엔드 계약"
description: "UseProvider/플러그인/Brand/ModuleIdentity/미설치 op 스텁/Relate/Claim(base)이 던지는 에러"
---
항목마다 메시지 원문과 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`는 실제 값이 들어갈 자리입니다. 번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0026

```
Raw.Mapper: className must be a non-empty string (got {typeof(className)})
```

`q.Raw.Mapper`에 비어 있지 않은 클래스 이름 문자열을 넘기지 않았습니다.

**이럴 때 납니다**

- `q.Raw.Mapper(className)`의 `className`이 문자열이 아닐 때
- `className`이 빈 문자열일 때

백엔드의 `q.Mapper "Frame"`에서는 클래스 단계가 먼저 [`Quad0278`](/reference/errors/07-roblox/#quad0278)을 냅니다.

**고치려면**

- 클래스 이름을 비어 있지 않은 문자열로 넘깁니다.

관련 항목: [`q.Raw`](/reference/core/01-quad-module/#qraw) · [`q.Mapper`](/reference/roblox/04-claim-mapper/#qmapper-class-keyprops)

### Quad0027

```
Claim: mapper descriptor was already used (descriptors are one-shot)
```

한 번 쓴 매퍼를 다시 썼습니다.

**이럴 때 납니다**

- 이미 `q.Claim`에 쓴 매퍼를 또 쓸 때
- 한 `q.Claim` 트리의 두 자리에 같은 매퍼 값을 놓을 때. `M(q.MapperRoot)({ d, d })`가 그렇습니다.

매퍼는 한 번만 쓸 수 있습니다.

**고치려면**

- 매퍼 값을 저장해 다시 쓰지 않습니다.
- 여러 번 필요하면 매퍼를 만드는 호출을 함수로 감싸 매번 새로 만듭니다.

관련 항목: [`q.Claim(inst, desc)`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)

### Quad0028

```
Claim: two mapper descriptors resolved to the same Instance {tostring(inst)} - each child needs exactly one descriptor
```

서로 다른 두 매퍼가 같은 자식 Instance를 가리킵니다.

**이럴 때 납니다**

- 한 자식에 매퍼를 두 번 걸었을 때

**고치려면**

- 자식마다 매퍼를 하나씩만 둡니다.

관련 항목: [`q.Claim(inst, desc)`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)

### Quad0029

```
Claim: {tostring(inst)} is already claimed by quad - an Instance quad made (q.Elem) or already Claimed cannot be claimed again (leave it out of the descriptor and drive it separately, or dispose it and rebuild)
```

이미 quad가 맡은 Instance를 `q.Claim`으로 다시 맡겼습니다.

**이럴 때 납니다**

- 매퍼가 가리킨 Instance를 같은 quad 모듈 인스턴스가 `q.Elem`으로 만들었을 때
- 그 Instance를 먼저 `q.Claim`으로 맡겼을 때
- 루트에도 자식에도 해당합니다.

**고치려면**

- 그 자식을 매퍼에서 빼고 따로 다룹니다.
- 또는 `q.dispose`한 뒤 새로 만듭니다.

다른 quad 모듈 인스턴스가 맡은 Instance는 이 에러로 막히지 않습니다. 그런 Instance를 `q.Claim`에 넘기지 않습니다. 자세한 것은 [Claim 계약 셋](/reference/roblox/04-claim-mapper/)에 있습니다.

관련 항목: [`q.Claim(inst, desc)`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)

### Quad0030

```
Claim: mapper props must be a table (got {typeof(desc._props)})
```

매퍼의 props에 테이블이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- 매퍼의 props가 테이블이 아닐 때

**고치려면**

- props에 테이블을 넘깁니다.

관련 항목: [`q.Claim(inst, desc)`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)

### Quad0032

```
Claim: no child matched key {tostring(v._key)} under {tostring(inst)} (mapper {tostring(v._className)}) - a child with that name must also be a {tostring(v._className)}
```

매퍼가 가리킨 자식을 찾지 못했습니다.

**이럴 때 납니다**

- 그 이름의 자식이 없을 때
- 이름은 맞는데 그 자식이 그 클래스가 아닐 때. 클래스는 `IsA`로 확인합니다.

**고치려면**

- 맡길 Instance에 그 이름과 클래스의 자식이 실제로 있는지 확인합니다.

관련 항목: [`q.Claim(inst, desc)`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)

### Quad0033

```
Claim: first argument must be an Instance of the installed backend (got {typeof(inst)})
```

`q.Claim`의 첫 인자로 Instance가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Claim(inst, desc)`의 `inst`가 설치된 백엔드의 Instance가 아닐 때

**고치려면**

- 실제 Instance를 넘깁니다.

관련 항목: [`q.Claim(inst, desc)`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)

### Quad0034

```
Claim: second argument must be a mapper descriptor (q.Mapper "Frame" (key) {…})
```

`q.Claim`의 둘째 인자로 매퍼가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Claim(inst, desc)`의 `desc`가 매퍼가 아닐 때

**고치려면**

- `q.Mapper "Class" (key)(props)`나 `q.Raw.Mapper`로 만든 매퍼를 넘깁니다.

관련 항목: [`q.Claim(inst, desc)`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)

### Quad0102

```
bindLifetime: inst must not be nil
```

`bindLifetime`의 원소 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Backend.bindLifetime(inst, value)`의 `inst`가 `nil`일 때

값을 묶으려면 살아 있는 원소가 있어야 합니다.

**고치려면**

- Instance 같은 실제 원소를 넘깁니다.

관련 항목: [`q.Backend.bindLifetime(inst, value)`](/reference/core/10-lifetime-sentinels/#qbackendbindlifetimeinst-value)

### Quad0103

```
bindLifetime: value must not be nil
```

`bindLifetime`의 값 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Backend.bindLifetime(inst, value)`의 `value`가 `nil`일 때

**고치려면**

- `Observer`, `Effect`, `Ref`, `Slot`처럼 실제로 묶을 값을 넘깁니다.

관련 항목: [`q.Backend.bindLifetime(inst, value)`](/reference/core/10-lifetime-sentinels/#qbackendbindlifetimeinst-value)

### Quad0104

```
bindLifetime: value is already subscribed
```

구독된 `Observer`나 `Effect`를 숫자 키 자리에 놓았습니다.

**이럴 때 납니다**

- `:Subscribe()`나 `:WeakSubscribe()`로 구독한 것을 어떤 원소의 자리에 놓을 때

구독과 자리에 놓기는 한 핸들에 함께 쓸 수 없습니다.

**고치려면**

- 구독 중인 핸들은 그대로 둡니다.
- 자리에 놓으려면 새 핸들을 만들어 놓습니다.

관련 항목: [`q.Backend.bindLifetime(inst, value)`](/reference/core/10-lifetime-sentinels/#qbackendbindlifetimeinst-value)

### Quad0105

```
unbindLifetime: value must not be nil
```

`unbindLifetime`에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Backend.unbindLifetime(value)`의 `value`가 `nil`일 때

`nil`은 인자를 빠뜨린 것으로 봅니다.

**고치려면**

- 실제로 풀려는 값을 넘깁니다.

묶여 있지 않은 값을 넘기는 것은 됩니다. 아무 일도 하지 않습니다.

관련 항목: [`q.Backend.unbindLifetime(value)`](/reference/core/10-lifetime-sentinels/#qbackendunbindlifetimevalue)

### Quad0106

```
{what}: this value was made by another quad module instance (one made with q.NewModule()) - values cannot cross instances
```

한 quad 모듈 인스턴스가 만든 값을 다른 모듈 인스턴스의 트리에 놓았습니다.

**이럴 때 납니다**

- 한 모듈 인스턴스가 만든 `Observer`, `Effect`, `Slot`, `State`를 다른 모듈 인스턴스의 자리에 놓을 때
- 그 자리는 숫자 키, 프로퍼티 값, `:List`의 데이터, `Slot`의 원소 자리 등입니다.

메시지의 `{what}`에는 `"Observer"`, `"Slot"`처럼 그 값이 놓인 자리의 이름이 들어갑니다.

**고치려면**

- 값을 만든 모듈 인스턴스와 놓는 모듈 인스턴스를 같게 맞춥니다.

quad-base 사본이 둘 섞인 경우는 이 에러로 오지 않습니다. 그때는 `Quad0076`, `Quad0240`, `Quad0142` 같은 에러가 납니다.

관련 항목: [`q.NewModule()`](/reference/core/01-quad-module/#qnewmodule)

### Quad0108

```
quad: {name} is not available - no backend has installed {what} (install a provider with quad:UseProvider - a bare Quad.NewModule() has none{hint or ""})
```

백엔드가 설치되지 않은 quad 모듈에서 백엔드의 기능을 불렀습니다.

**이럴 때 납니다**

- 프로바이더를 설치하지 않은 `Quad.NewModule()`에서, 백엔드가 채워야 할 op를 부를 때. 수명 op, 엔진 op, 시간 op 등이 그렇습니다.
- 같은 모듈에서 `q.Elem`, `q.Modifier`, `q.Spread`, `q.Mapper`, `q.OnChange`, `q.OnEvent`, `q.Out`, `q.ForClasses`를 부를 때

메시지의 `{name}`에는 그 op나 함수의 이름이 들어갑니다.

**고치려면**

- `quad:UseProvider(...)`로 백엔드를 설치합니다.
- 헤드리스 테스트라면 필요한 op를 채운 자기 프로바이더를 `quad:UseProvider`로 설치합니다. 이 저장소의 테스트용 mock은 배포되지 않습니다. [프로바이더를 붙여 헤드리스로 테스트하기](/extend/03-testing-with-a-provider/)를 봅니다.

관련 항목: [`q.Backend.bindLifetime(inst, value)`](/reference/core/10-lifetime-sentinels/#qbackendbindlifetimeinst-value)

### Quad0138

```
Relate:{method}: inst must not be nil
```

릴레이션 메서드의 원소 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Relate()`가 돌려준 릴레이션의 `SetStrong`, `GetStrong`, `SetWeak`, `GetWeak` 중 하나에서 `inst`가 `nil`일 때

메시지의 `{method}`에는 실제로 부른 메서드 이름이 들어갑니다.

**고치려면**

- 실제 원소를 `inst` 자리에 넘깁니다.

관련 항목: [`q.Relate()`](/reference/core/01-quad-module/#qrelate)

### Quad0139

```
Relate:{method}: key must not be nil
```

릴레이션 메서드의 키 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- 같은 네 메서드 중 하나에서 `key`가 `nil`일 때

**고치려면**

- 실제 키 값을 넘깁니다.

관련 항목: [`q.Relate()`](/reference/core/01-quad-module/#qrelate)

### Quad0232

```
bindLifetime: value is already bound to this Instance (the same handle at two positions?)
bindLifetime: value is already bound to another Instance
```

이미 한 자리에 놓인 값을 다른 자리에 또 놓았습니다.

**이럴 때 납니다**

- 같은 핸들을 한 인스턴스의 두 자리에 놓을 때. `q.Elem "Frame" { eff, eff }`가 그렇습니다. 첫째 줄의 메시지가 납니다.
- 한 원소의 자리에 놓인 값을 다른 원소의 자리에 또 놓을 때. 둘째 줄의 메시지가 납니다.

핸들 하나는 한 원소의 한 자리에만 놓입니다.

**고치려면**

- 두 번째 자리에는 새 핸들을 만들어 놓습니다.

관련 항목: [`q.Backend.bindLifetime(inst, value)`](/reference/core/10-lifetime-sentinels/#qbackendbindlifetimeinst-value)

### Quad0208

```
RunInit: initFn must be a function (got {typeof(initFn)})
```

`q:RunInit`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q:RunInit(initFn)`의 `initFn`이 함수가 아닐 때

**고치려면**

- `(module) -> any` 모양의 함수를 넘깁니다.

관련 항목: [`q:RunInit(initFn)`](/reference/core/01-quad-module/#qruninitinitfn)

### Quad0209

```
{who}: the function must return its extension table (got {typeof(extension)} - return an empty table if it adds nothing)
AddPlugin: the function must return its extension table (got {typeof(extension)} - return an empty table if it adds nothing)
```

프로바이더나 플러그인 함수가 확장 테이블을 돌려주지 않았습니다.

**이럴 때 납니다**

- `q:UseProvider(providerFn)`의 `providerFn(self)`가 테이블을 돌려주지 않을 때
- `q:AddPlugin(pluginFn)`의 `pluginFn(self)`가 테이블을 돌려주지 않을 때
- 흔한 실수는 모듈을 고치기만 하고 아무것도 돌려주지 않는 플러그인입니다.

메시지의 `{who}`에는 부른 자리의 이름이 들어갑니다.

**고치려면**

- 확장 테이블을 돌려줍니다.
- 더하는 것이 없으면 빈 테이블 `{}`을 돌려줍니다.

관련 항목: [`q:UseProvider(providerFn)`](/reference/core/01-quad-module/#quseproviderproviderfn) · [`q:AddPlugin(pluginFn)`](/reference/core/01-quad-module/#qaddpluginpluginfn)

### Quad0210

```
AddPlugin: plugin must be a function (got {typeof(pluginFn)})
```

`q:AddPlugin`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q:AddPlugin(pluginFn)`의 `pluginFn`이 함수가 아닐 때

**고치려면**

- `(module) -> extension` 모양의 함수를 넘깁니다.

관련 항목: [`q:AddPlugin(pluginFn)`](/reference/core/01-quad-module/#qaddpluginpluginfn)

### Quad0212

```
UseProvider: provider must be a function (got {typeof(providerFn)})
```

`q:UseProvider`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q:UseProvider(providerFn)`의 `providerFn`이 함수가 아닐 때
- `UseProvider(nil)`로 부를 때

**고치려면**

- `(module) -> extension` 모양의 함수를 넘깁니다.

관련 항목: [`q:UseProvider(providerFn)`](/reference/core/01-quad-module/#quseproviderproviderfn)

### Quad0213

```
UseProvider: this Quad module already has a provider - a module cannot serve two backends
```

프로바이더가 이미 설치된 모듈에 다른 프로바이더를 설치하려 했습니다.

**이럴 때 납니다**

- `UseProvider`를 이미 부른 모듈에, 다른 `providerFn`으로 `UseProvider`를 또 부를 때

같은 함수인지는 함수 값 자체로 가립니다.

**고치려면**

- 프로바이더는 모듈마다 하나입니다. 다른 백엔드가 필요하면 `q.NewModule()`로 새 모듈 인스턴스를 만들어 설치합니다.

같은 `providerFn`을 다시 넘기는 것은 됩니다. 아무 일도 하지 않습니다.

관련 항목: [`q:UseProvider(providerFn)`](/reference/core/01-quad-module/#quseproviderproviderfn)

### Quad0282

```
GetOrCreate: key must not be nil
```

`q:GetOrCreate`의 키 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q:GetOrCreate(key, build)`의 `key`가 `nil`일 때

**고치려면**

- 캐시 항목을 가를 값을 넘깁니다.
- 모듈 팩토리라면 자기 `build` 함수를 키로 씁니다.
- 사본끼리 나눠 쓸 킷 루트라면 이름 문자열을 키로 씁니다.

관련 항목: [`q:GetOrCreate(key, build)`](/reference/core/01-quad-module/#qgetorcreatekey-build)

### Quad0283

```
GetOrCreate: build must be a function (got {typeof(build)})
```

`q:GetOrCreate`의 `build` 자리에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `build`가 함수가 아닐 때

**고치려면**

- `(q) -> 값` 모양의 함수를 넘깁니다.

관련 항목: [`q:GetOrCreate(key, build)`](/reference/core/01-quad-module/#qgetorcreatekey-build)

### Quad0284

```
GetOrCreate: "{tostring(key)}" is still being built - its build asked for itself (directly or through a sibling); move the late use into a function that runs after the build
```

`build`가 도는 도중에 같은 키로 `GetOrCreate`를 다시 불렀습니다.

**이럴 때 납니다**

- `build` 안에서 같은 키로 직접 `GetOrCreate`를 부를 때
- 형제 모듈을 거쳐 같은 키의 `GetOrCreate`로 돌아올 때

그 때에는 돌려줄 값이 아직 없습니다.

**고치려면**

- 순환을 끊습니다.
- 서로를 쓰는 두 모듈이라면, 한쪽은 `build` 도중에 상대를 부르지 않습니다.
- 상대는 `build`가 끝난 뒤 도는 곳에서 부릅니다. 이벤트 처리 함수 안이 그런 곳입니다.

관련 항목: [`q:GetOrCreate(key, build)`](/reference/core/01-quad-module/#qgetorcreatekey-build)

### Quad0285

```
GetOrCreate: the build for "{tostring(key)}" returned nil - return the value to cache (nil cannot be told apart from "not built yet")
```

`build`가 아무것도 돌려주지 않았습니다.

**이럴 때 납니다**

- `build`가 `nil`을 돌려줄 때
- 흔히 `return`을 빠뜨렸을 때

**고치려면**

- 캐시할 값을 돌려줍니다.
- 만들 것이 없다면 `q:GetOrCreate` 대신 `q:RunInit`을 씁니다.

관련 항목: [`q:GetOrCreate(key, build)`](/reference/core/01-quad-module/#qgetorcreatekey-build)

### Quad0286

```
AssertProvider: name and versionPattern must be strings (got {typeof(name)}, {typeof(versionPattern)})
```

`q:AssertProvider`에 문자열이 아닌 인자를 넘겼습니다.

**이럴 때 납니다**

- `q:AssertProvider(name, versionPattern)`의 두 인자 중 하나가 문자열이 아닐 때

**고치려면**

- 프로바이더 이름과 버전 패턴을 문자열로 넘깁니다. `"quad-roblox"`, `"4.0^.0^"`처럼 씁니다.

관련 항목: [`q:AssertProvider(name, versionPattern)`](/reference/core/01-quad-module/#qassertprovidername-versionpattern)

### Quad0287

```
AssertProvider: no provider is installed on this quad module (expected "{name}") - call q:UseProvider(...) in the game's setup module before handing q over
```

넘겨받은 `q`에 프로바이더가 설치되어 있지 않습니다.

**이럴 때 납니다**

- 게임의 설정 모듈이 `UseProvider`를 부르기 전의 `q`를 킷에 넘길 때
- 맨 `Quad.NewModule()`을 킷에 넘길 때
- 설치된 프로바이더가 [`q.Backend.provider`](/reference/extend/01-backend-provider-contract/#qbackendprovider)를 적지 않을 때

**고치려면**

- 게임의 설정 모듈에서 `q:UseProvider(...)`로 백엔드를 설치한 뒤 그 `q`를 넘깁니다.
- 직접 만든 프로바이더라면 `Backend.provider`를 적게 합니다.

관련 항목: [`q:AssertProvider(name, versionPattern)`](/reference/core/01-quad-module/#qassertprovidername-versionpattern)

### Quad0288

```
AssertProvider: the installed provider is "{tostring(info.name)}", expected "{name}"
```

`q`에 설치된 프로바이더가 요구한 백엔드가 아닙니다.

**이럴 때 납니다**

- `q`에 설치된 프로바이더의 이름이 `name`과 다를 때

**고치려면**

- `q:AssertProvider`를 부른 쪽이 요구하는 백엔드를 설치한 `q`를 넘깁니다.
- 백엔드는 모듈 인스턴스마다 하나입니다.

관련 항목: [`q:AssertProvider(name, versionPattern)`](/reference/core/01-quad-module/#qassertprovidername-versionpattern)

### Quad0289

```
AssertProvider: provider "{name}" is version '{tostring(info.version)}', which does not match '{versionPattern}'
```

설치된 프로바이더의 버전이 요구한 패턴에 맞지 않습니다.

**이럴 때 납니다**

- 설치된 프로바이더의 버전이 `versionPattern`에 맞지 않을 때

**고치려면**

- `q:AssertProvider`를 부른 쪽이 요구하는 버전 범위의 프로바이더를 설치합니다.
- 또는 `q:AssertProvider`를 부른 쪽을, 지금 프로바이더 버전을 받는 버전으로 바꿉니다.

관련 항목: [`q:AssertProvider(name, versionPattern)`](/reference/core/01-quad-module/#qassertprovidername-versionpattern)

### Quad0265

```
{fnName}: value must be a table, function or userdata (got {typeof(value)}) - a primitive has no identity to bind
```

수명을 묶거나 풀 값으로 원시 값을 넘겼습니다.

**이럴 때 납니다**

- `q.Backend.bindLifetime(inst, value)`의 `value`가 숫자, 문자열, 불리언, buffer, thread일 때
- `q.Backend.unbindLifetime(value)`에 같은 값을 넘길 때

원시 값은 같은 값이 프로그램 어디에나 있어서, 한 원소에 묶는다는 뜻이 서지 않습니다. 묶을 수 없는 값이므로 푸는 것도 같은 에러입니다.

메시지의 `{fnName}`에는 `bindLifetime`이나 `unbindLifetime`이 들어갑니다.

**고치려면**

- `Observer`, `Effect`, `Ref`, `Slot` 같은 quad 값이나 인스턴스, 클로저, 테이블을 넘깁니다.
- 원시 값의 수명을 따로 다룰 일은 없습니다. 그 값을 쥔 테이블이나 클로저를 묶습니다.

관련 항목: [`q.Backend.bindLifetime(inst, value)`](/reference/core/10-lifetime-sentinels/#qbackendbindlifetimeinst-value)

### 폐기된 번호

업데이트로 폐기되어 더는 나오지 않는 에러 번호입니다. 옛 번호를 만났다면 아래 목록에서 지금 쓰는 번호를 찾습니다.

<details>
<summary>폐기된 번호 목록</summary>

- <a id="quad0031"></a>**Quad0031** — 이제 던지지 않습니다. 매퍼 props의 숫자 키 중 양의 정수가 아닌 것(`[0]`, `[2.5]`, 음수)은, 그 자리 값이 매퍼든 아니든 [`Quad0085`](/reference/errors/02-dispatch-bookkeeping/#quad0085)가 props를 적용할 때 막습니다. 그때는 트리를 이미 맡은 뒤입니다. 이 번호는 다른 에러에 다시 쓰지 않습니다. 참고: [`q.Claim(inst, desc)`](/reference/roblox/04-claim-mapper/#qclaiminst-desc). 옛 문구: `Claim: array keys must be positive integers (got {i})`
- <a id="quad0211"></a>**Quad0211** — 4.0.0부터 같은 실수는 [`Quad0209`](#quad0209)입니다. 옛 문구: `AddPlugin: the function must return its extension table (got {typeof(extension)} - return an empty table if it adds nothing)`
- <a id="quad0233"></a>**Quad0233** — 4.0.0부터 같은 실수는 [`Quad0232`](#quad0232)입니다. 옛 문구: `bindLifetime: value is already bound to another Instance`

</details>
