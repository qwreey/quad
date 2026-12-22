---
title: "12. 검색창 만들기 — 입력을 멈추면 한 번만"
description: "글자마다 찾던 검색창을 q.Debounce로 입력이 멈춘 뒤 한 번만 찾게 하고, 엔터에는 바로 찾고, 닫을 때는 기다리던 검색을 버립니다. 버튼 연타와 임시 저장에 쓰는 q.Throttle과 MaxTime도 다룹니다"
---
# [실전 레시피] 12. 검색창 만들기 — 입력을 멈추면 한 번만

> **대상 독자**: 검색창, 자동 저장, 연타 방지처럼 너무 자주 바뀌는 값을 걸러 받아야 하는 개발자  
> **다루는 개념**: `q.Debounce`, `q.Throttle`, 제어 핸들의 `Flush`와 `Cancel`, `MaxTime`

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
-- 설정 모듈이 다시 내보내지 않는 타입(QuadTypes.GateHandle)을 쓸 때
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")
```

이 장의 코드는 타이핑을 `query:Set(...)`으로, 시간이 흐르는 것을 `task.delay`로 흉내 냅니다.

---

## 1. 글자마다 찾는 검색창

아이템 검색창을 만듭니다. 입력한 글자는 [`q.Out`](../getting-started/06-flowing-back.md)으로 `query`에 받고, `query`가 바뀌면 찾습니다.

```luau
const TextBox = q.Elem "TextBox"

const function search(word: string)
	if word == "" then
		return
	end
	print(`찾기: "{word}"`) -- 실제로는 서버에 묻거나 긴 목록을 훑는다
end

const query = q.Source("")

const box = TextBox {
	PlaceholderText = "아이템 검색",
	q.Out "TextBox" "Text" (query),

	query:Observer(function(target)
		search(target:Get())
	end),
}

query:Set("q")
query:Set("qu")
query:Set("qua")
query:Set("quad")
--> 찾기: "q"
--> 찾기: "qu"
--> 찾기: "qua"
--> 찾기: "quad"
```

"quad"를 치는 동안 네 번 찾았습니다. 앞의 세 번은 결과를 보기도 전에 버려집니다. 찾는 일이 서버 요청이라면 요청 세 번을 헛되이 보낸 것입니다.

---

## 2. 멈추면 한 번만 — `q.Debounce`

`query`에 `q.Debounce`를 `:Apply`로 붙이면, 값이 바뀌어도 바로 알리지 않고 기다립니다. 기다리는 동안 값이 또 바뀌면 처음부터 다시 기다립니다. 0.3초 동안 조용하면 그때 한 번 알립니다.

```luau
const TextBox = q.Elem "TextBox"

const function search(word: string)
	if word == "" then
		return
	end
	print(`찾기: "{word}"`)
end

const query = q.Source("")
const settled: q.State<string> = query:Apply(q.Debounce { Time = 0.3 })

const box = TextBox {
	PlaceholderText = "아이템 검색",
	q.Out "TextBox" "Text" (query),

	settled:Observer(function(target) -- query가 아니라 settled를 지켜본다
		search(target:Get())
	end),
}

-- 0.1초마다 한 글자씩 친다
query:Set("q")
task.delay(0.1, function() query:Set("qu") end)
task.delay(0.2, function() query:Set("qua") end)
task.delay(0.3, function() query:Set("quad") end)
--> 찾기: "quad"
```

바뀐 곳은 두 줄입니다. `settled`를 만들었고, `Observer`가 `query` 대신 `settled`를 지켜봅니다.

- 입력창은 여전히 `query`에 씁니다. 화면의 글자는 치는 대로 바로 보입니다.
- 늦어지는 것은 알림뿐입니다. `settled:Get()`은 기다리는 중에도 가장 최근 값을 돌려줍니다.
- `settled`의 타입은 직접 적습니다. `:Apply`의 결과 타입은 `--!strict`에서 추론되지 않습니다.

`Time`은 사람이 타이핑을 멈췄다고 느끼는 시간에 맞춥니다. 검색에는 0.2초에서 0.4초가 흔합니다.

---

## 3. 엔터를 치면 바로 — `Flush`

다 치고 엔터를 눌렀는데 0.3초를 더 기다리게 할 까닭은 없습니다. 기다리는 알림을 손으로 내보내려면 **제어 핸들**이 필요합니다. `Handle` 옵션에 빈 `Ref`를 넘기면 거기에 담깁니다.

```luau
const TextBox = q.Elem "TextBox"

const function search(word: string)
	if word == "" then
		return
	end
	print(`찾기: "{word}"`)
end

const query = q.Source("")
const gate = q.Ref<<QuadTypes.GateHandle?>>(nil)
const settled: q.State<string> = query:Apply(q.Debounce { Time = 0.3, Handle = gate })

const box = TextBox {
	PlaceholderText = "아이템 검색",
	q.Out "TextBox" "Text" (query),

	FocusLost = function(enterPressed: boolean)
		if enterPressed then
			gate:Unwrap():Flush() -- 기다리던 알림을 지금 내보낸다
		end
	end,

	settled:Observer(function(target)
		search(target:Get())
	end),
}

query:Set("quad")
gate:Unwrap():Flush() -- 엔터를 친 것을 흉내 낸다
--> 찾기: "quad"
```

- `Flush`는 기다리던 알림이 있을 때만 내보냅니다. 없으면 아무 일도 하지 않습니다. 그래서 엔터를 두 번 쳐도 두 번 찾지 않습니다.
- `Flush`한 알림은 0.3초 뒤에 다시 오지 않습니다.

---

## 4. 닫을 때는 버리기 — `Cancel`

검색 패널을 닫는 순간에 기다리던 검색이 남아 있을 수 있습니다. 그대로 두면 패널이 닫힌 뒤에 검색이 한 번 나갑니다. 닫을 때 `Cancel`로 버립니다.

```luau
const function search(word: string)
	if word == "" then
		return
	end
	print(`찾기: "{word}"`)
end

const query = q.Source("")
const gate = q.Ref<<QuadTypes.GateHandle?>>(nil)
const settled: q.State<string> = query:Apply(q.Debounce { Time = 0.3, Handle = gate })
settled:Observer(function(target)
	search(target:Get())
end):Subscribe()

const function closePanel()
	gate:Unwrap():Cancel() -- 기다리던 검색을 버린다
	print("패널 닫음")
end

query:Set("qu")
closePanel()
--> 패널 닫음
-- 0.3초가 지나도 "qu"는 찾지 않는다
```

버리는 것은 알림입니다. 값은 그대로라서 `settled:Get()`은 `"qu"`를 돌려줍니다. 패널을 다시 열어 글자를 더 치면 처음처럼 0.3초를 기다린 뒤 찾습니다.

---

## 5. 연타와 스크롤에는 `q.Throttle`

디바운스는 **멈출 때까지** 기다립니다. 그래서 멈추지 않는 값에는 맞지 않습니다. 스크롤하는 내내 아무것도 갱신되지 않다가 손을 떼야 한 번 갱신됩니다.

`q.Throttle`은 기다리는 시간을 다시 세지 않습니다. 첫 값은 바로 내보내고, 그 뒤로는 값이 계속 바뀌어도 `Time`마다 한 번씩 내보냅니다.

| | 값이 계속 바뀌는 동안 | 맞는 자리 |
|---|---|---|
| `q.Debounce` | 아무것도 내보내지 않음 | 검색, 입력 검증처럼 끝난 뒤의 값만 필요할 때 |
| `q.Throttle` | `Time`마다 한 번 | 스크롤, 드래그처럼 도중에도 따라가야 할 때 |

스크롤에 붙이는 예는 [03장 5절](./03-long-lists-and-windowing.md#5-스크롤-이벤트-폭주-누그러뜨리기--throttle)에 있습니다. 여기서는 버튼 연타를 막아 봅니다. `Trailing = false`를 주면 첫 번만 받고, `Time`이 지날 때까지 나머지는 버립니다.

```luau
const clicks = q.Source(0)
const accepted: q.State<number> = clicks:Apply(q.Throttle { Time = 1, Trailing = false })

accepted:Observer(function()
	print("구매 요청을 보냄")
end):Subscribe()
--> 구매 요청을 보냄

-- 빠르게 세 번 누른다
clicks:Set(1)
clicks:Set(2)
clicks:Set(3)
--> 구매 요청을 보냄
```

위 출력의 첫 줄은 `:Subscribe()`가 처음 값을 알린 것입니다. 세 번 누른 것에는 한 번만 나갔습니다.

---

## 6. 멈추지 않아도 가끔은 — `MaxTime`

메모장의 임시 저장을 생각합니다. 치는 도중에 글자마다 저장할 필요는 없으니 디바운스가 맞습니다. 그런데 사용자가 5분 동안 쉬지 않고 친다면, 그 5분 동안 한 번도 저장되지 않습니다.

`MaxTime`을 주면 멈추지 않아도 그 시간 안에는 한 번 내보냅니다.

```luau
const note = q.Source("")
const toSave: q.State<string> = note:Apply(q.Debounce { Time = 0.3, MaxTime = 1 })

toSave:Observer(function(target)
	print(`저장: {#target:Get()}글자`)
end):Subscribe()
--> 저장: 0글자

-- 0.1초마다 한 글자씩, 2초 동안 쉬지 않고 친다
for i = 1, 20 do
	task.delay(i * 0.1, function()
		note:Set(string.rep("a", i))
	end)
end
--> 저장: 11글자
--> 저장: 20글자
```

`MaxTime`이 없으면 다 치고 0.3초 뒤에 한 번만 저장합니다. `MaxTime = 1`이 있어서 치는 도중에 한 번 저장했고, 멈춘 뒤에 마지막으로 한 번 더 저장했습니다.

---

## 고를 때

| 원하는 것 | 쓰는 것 |
|---|---|
| 입력이 멈춘 뒤 한 번 | `q.Debounce { Time = 0.3 }` |
| 멈춘 뒤 한 번, 길어지면 도중에도 | `q.Debounce { Time = 0.3, MaxTime = 1 }` |
| 도중에도 일정한 간격으로 | `q.Throttle { Time = 0.1 }` |
| 첫 번만 받고 한동안 무시 | `q.Throttle { Time = 1, Trailing = false }` |

옵션 전부와 정확한 동작은 [레퍼런스: Debounce / Throttle](../reference/sugar/03-debounce-throttle.md)에 있습니다. 시간이 아니라 코드로 직접 막았다 풀려면 [시작하기 19장의 `Blocker`](../getting-started/19-blocker.md)를 씁니다.
