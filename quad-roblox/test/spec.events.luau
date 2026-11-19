--!nocheck
--[[
	M10 엔진 축 둘째 단위(2026-09-03) -`Handlers/Event.luau`(문자열 키 +
	`GetEventsOfClass` 리플렉션, self 미전달, `None`/`nil`이면 Connect 안 함)와
	`Handlers/OnChange.luau`(`q.OnChange "C" "name" (fn)` 배열부 디스크립터 -
	2026-09-03 역전 - + `GetPropertyChangedSignal` 바인딩, 초기값 발화 계약).
	정본: `base/event-plan.md` 두 절, `base/onchange-plan.md` "확정" 절,
	`bind-system-plan.md` "인스턴스 생성 / 이벤트 네이밍 인체공학" 절.

	CLI 실주행 심(spec.handlers 관용구): `getfenv(install).game`에 mock의
	`gameShim` - Property 심(디스크립터 배열)과 이벤트 심(`mock.declareEvents`
	한 레지스트리에서 `inst[name]` 시그널과 `GetEventsOfClass` 둘 다). 실물
	RBXScriptSignal/Reflection 회귀는 Studio 실측(`audit/m10-events-studio-*`).
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local installProperty = require("../src/Handlers/Property")
local installEvent = require("../src/Handlers/Event")
local mock = require("../../quad-base/test/mock")

local SPEC_FILE = "spec.events.luau"

local W = { Write = "" }
local REFLECTED = {
	TextButton = {
		{ Name = "Name", Permits = W },
		{ Name = "Text", Permits = W },
		{ Name = "Visible", Permits = W },
	},
	Frame = {
		{ Name = "Name", Permits = W },
		{ Name = "Visible", Permits = W },
	},
}
mock.declareEvents("TextButton", { "MouseButton1Click", "Activated" })
mock.declareEvents("Frame", { "MouseEnter" })
local gameShim = mock.gameShim(REFLECTED)

local q = Quad.NewModule():UseProvider(QuadRoblox)
;(getfenv(installProperty)).game = gameShim
;(getfenv(installEvent)).game = gameShim
;(getfenv(q.Elem)).Instance = { new = mock.Instance.new }
q.Backend.isInst = mock.isMockInstance
q.errorNamespace.setFuncLevel(require("../luau_packages/quad_types").ERROR_LEVEL_SURFACE, q.Backend.isInst)

-- 살아있는 연결 수(mock Signal 내부 - 관측 전용). mock의 Disconnect/
-- DisconnectAll이 끊긴 항목을 배열에서 바로 빼므로 길이가 곧 생존 수다.
local function liveConnections(sig)
	return #sig.connections
end

print("=== 1. Event — 리플렉션 매치로 Connect, 엔진 인자만 그대로(self 없음) ===")
do
	local got = nil
	local b = q.Elem "TextButton"({
		Name = "Btn",
		Activated = function(...)
			got = { n = select("#", ...), ... }
		end,
	})
	assert(b.Name == "Btn", "sibling property still assigned (Property/Event sets disjoint)")
	b.Activated:Fire("inputObject", 2)
	assert(got and got.n == 2 and got[1] == "inputObject" and got[2] == 2, "callback received exactly the engine args — no self prepended")
	print("PASS")
end

print()
print("=== 2. 클래스별 판별 — 다른 클래스의 이벤트 이름은 매치 안 됨(no-match error, 사용자 blame) ===")
do
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Elem "Frame"({ MouseButton1Click = function() end })
	end)
	assert(not ok, "MouseButton1Click is not a Frame event")
	mock.assertBlamesUser(err, SPEC_FILE, "foreign event key", errLine)
	print("PASS")
end

print()
print("=== 3. Event store-bind — None으로 끄면 Connect 안 함(nil 매치), 다시 켜면 재연결 ===")
do
	local calls = 0
	local src = q.Source(function()
		calls += 1
	end)
	local b = q.Elem "TextButton"({ MouseButton1Click = src })
	local sig = b.MouseButton1Click
	assert(liveConnections(sig) == 1, "reactive callback connected once")
	sig:Fire()
	assert(calls == 1, "reactive callback fired")

	src:Set(q.None) -- NoneHandler -> nil 재귀 -> EventHandler(v == nil)
	assert(liveConnections(sig) == 0, "None disconnected and did NOT plant a new connection")
	sig:Fire()
	assert(calls == 1, "nothing runs while off (and no nil-call crash)")

	src:Set(function()
		calls += 10
	end)
	assert(liveConnections(sig) == 1, "re-enabled: exactly one live connection")
	sig:Fire()
	assert(calls == 11, "the NEW callback runs, the old one is gone")

	-- 평문 교체(디스패치 직접) - 옛 연결은 끊기고 하나만 남는다
	q.Dispatch.process(b, "MouseButton1Click", function()
		calls += 100
	end, 1)
	assert(liveConnections(sig) == 1, "plain replacement keeps a single connection")
	sig:Fire()
	assert(calls == 111, "replacement callback runs alone")
	-- 철거
	q.Dispatch.retractFrom(b, "MouseButton1Click", 1)
	assert(liveConnections(sig) == 0, "retraction disconnects")
	print("PASS")
end

print()
print("=== 4. OnChange — 배열부 디스크립터, 초기값 발화 계약(배열→해시 순서), 같은 이름 둘 ===")
do
	local OnChange = q.OnChange "TextButton"
	local seen = {}
	local seen2 = {}
	local b = q.Elem "TextButton"({
		Text = "a", -- 해시 파트 - 배열부의 Connect 뒤에 대입되므로 초기값도 콜백에 닿는다(계약)
		OnChange "Text" (function(v)
			table.insert(seen, v)
		end),
		OnChange "Text" (function(v)
			table.insert(seen2, v)
		end),
	})
	assert(#seen == 1 and seen[1] == "a", "initial-value firing: the same props' property write reaches the callback (array before hash)")
	assert(#seen2 == 1 and seen2[1] == "a", "same name twice — both bound (no silent last-wins)")
	b.Text = "b"
	assert(#seen == 2 and seen[2] == "b" and #seen2 == 2, "later changes reach both")
	b.Name = "x"
	assert(#seen == 2, "other properties do not trigger it")
	-- 길이 0 말단: 형제 자식 오프셋에 기여하지 않는다(H-39)
	assert(q.Bookkeeping.getOffsetAt(b, 3) == 0, "descriptors contribute length 0")

	local d = OnChange "Text" (function() end)
	assert(d.Name == "Text" and type(d.Callback) == "function", "descriptor shape { Name, Callback }")
	assert(OnChange "Text" (function() end) ~= d, "no cache — every call is a fresh value")
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		return OnChange (42)(function() end)
	end)
	assert(not ok, "non-string name rejected")
	mock.assertBlamesUser(err, SPEC_FILE, "OnChange(42)", errLine)
	local err2Line = 0
	local ok2, err2 = pcall(function()
		err2Line = (debug.info(1, "l") :: any) + 1
		return OnChange "Text" ("nope")
	end)
	assert(not ok2, "non-function callback rejected")
	mock.assertBlamesUser(err2, SPEC_FILE, "OnChange (name)(non-fn)", err2Line)
	print("PASS")
end

print()
print("=== 4b. Out — Source에 되쓰는 슈거(OnChange 위): 초기 echo·같은 값 건너뜀, Source만 받음 ===")
do
	local src = q.Source("a")
	local emits = 0 -- Observer fires once at registration, then once per emit (`Revision` is an unsigned countdown, so count emits instead)
	src:Observer(function()
		emits += 1
	end):Subscribe()
	assert(emits == 1, "observer baseline")
	local b = q.Elem "TextButton"({
		Text = src, -- in
		q.Out "TextButton" "Text" (src), -- out
	})
	assert(b.Text == "a" and emits == 1, "initial write echoes back the value src already holds — skipped, no extra emit")
	b.Text = "typed" -- the engine side changes the property
	assert(src:Get() == "typed" and emits == 2, "engine change lands in the Source once")
	b.Text = "typed" -- the mock fires on a same-value write (the engine does not) - the sugar skips either way
	assert(emits == 2, "same value again: skipped")
	src:Set("ext") -- Source -> property -> signal -> callback sees its own value -> skipped
	assert(b.Text == "ext" and emits == 3, "no echo emit on the way back")
	local d = q.Out "TextButton" "Text" (src)
	assert(d.Name == "Text" and type(d.Callback) == "function", "an OnChange descriptor — no new brand")
	local errNLine = (debug.info(1, "l") :: any) + 1
	local okN, errN = pcall(function() return q.Out "TextButton" (42)(src) end)
	assert(not okN, "non-string name rejected")
	mock.assertBlamesUser(errN, SPEC_FILE, "Out(42)", errNLine)
	local errVLine = (debug.info(1, "l") :: any) + 1
	local okV, errV = pcall(function() return q.Out "TextButton" "Text" (5) end)
	assert(not okV and string.find(errV, "needs a Source", 1, true) ~= nil, "non-Source rejected: " .. tostring(errV))
	mock.assertBlamesUser(errV, SPEC_FILE, "Out(name, 5)", errVLine)
	local okS, errS = pcall(function() return q.Out "TextButton" "Text" (src:Compute(function(s) return s:Get() end)) end)
	assert(not okS and string.find(errS, "read-only State", 1, true) ~= nil, "a :Compute State is named as read-only: " .. tostring(errS))
	-- 2026-10-01: the write is `src:SetIfChanged(v)` now (was a hand-written `if v ~= src:Get() then src:Set(v) end`).
	-- An error raised deep in the wave that write starts still blames that write line inside the Out callback -
	-- the same frame the old `src:Set(v)` line was (both are tagged surfaces; probe-compared against the old body).
	local slot = q.Slot({ q.Elem "Frame"({}) })
	q.Elem "Frame"({ slot })
	local seat = q.Source(nil :: any)
	q.Elem "Frame"({ seat })
	local dOut = q.Out "TextButton" "Text" (seat :: any)
	local okW, errW = pcall(function()
		dOut.Callback(slot) -- as the engine would call it; the Slot is already mounted -> Quad0156 inside the wave
	end)
	assert(not okW and string.find(tostring(errW), "Quad0156", 1, true) ~= nil, "wave error surfaces: " .. tostring(errW))
	assert(string.find(tostring(errW), "OnChange.luau:", 1, true) ~= nil, "blames the Out callback's write line: " .. tostring(errW))
	print("PASS")
end

print()
print("=== 5. OnChange store-bind — State<디스크립터> 교체·None으로 끄기·재연결·철거 ===")
do
	local calls = 0
	local src = q.Source(q.OnChange "TextButton" "Text" (function()
		calls += 1
	end))
	local b = q.Elem "TextButton"({ src })
	local sig = b:GetPropertyChangedSignal("Text")
	assert(liveConnections(sig) == 1, "connected once through StateHandler unwrap")
	b.Text = "b"
	assert(calls == 1, "reactive descriptor fired")

	src:Set(q.None) -- NoneHandler -> nil -> NilHandler(길이 0) - OnChange 핸들러엔 안 닿는다
	assert(liveConnections(sig) == 0, "None disconnects, nothing new connected")
	b.Text = "c"
	assert(calls == 1, "off: nothing runs, nothing crashes")

	src:Set(q.OnChange "TextButton" "Text" (function()
		calls += 10
	end))
	b.Text = "d"
	assert(calls == 11 and liveConnections(sig) == 1, "re-enabled with a single connection")

	q.Dispatch.retractFrom(b, 1, 1)
	assert(liveConnections(sig) == 0, "retraction disconnects")
	print("PASS")
end

print()
print("=== 6. 교대 — 같은 이벤트 자리의 평문/State 교체가 연결을 하나로 유지, OnChange 팩토리는 quad 간 공유 ===")
do
	local b = q.Elem "TextButton"({ MouseButton1Click = function() end })
	local sig = b.MouseButton1Click
	local src = q.Source(function() end)
	q.Dispatch.process(b, "MouseButton1Click", src, 1) -- 평문 -> State
	assert(liveConnections(sig) == 1, "plain → reactive keeps one connection")
	src:Set(function() end) -- 같은 자리 재발행: Disconnect+Connect 1회(churn 허용, dedup 없음)
	assert(liveConnections(sig) == 1, "re-emission keeps one connection")

	local q2 = Quad.NewModule():UseProvider(QuadRoblox)
	assert(q2.OnChange == q.OnChange, "module-level factory shared across quad instances")
	print("PASS")
end

print("=== 7. round3 H-440 (외부 리뷰 G-10, H-417 짝) — OnChange (\"\")(fn)은 생성자에서 거부(엔진 GetPropertyChangedSignal에 디스패치 깊이로 닿던 것) ===")
do
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		return q.OnChange "TextButton" "" (function() end)
	end)
	assert(not ok and string.find(tostring(err), "must be a non-empty string", 1, true) ~= nil, "empty name rejected: " .. tostring(err))
	mock.assertBlamesUser(err, "spec.events.luau", "OnChange empty-name blame", errLine)
	print("PASS")
end

print()
print()
print("=== 8. round8 H-507 (Studio 실측 2026-09-08) — 비함수 핸들러는 quad가 거부(엔진은 던지지 않고 콘솔에만 남긴다) ===")
do
	for label, v in { number = 5, str = "str", tbl = {} } :: { [string]: any } do
		local errLine = (debug.info(1, "l") :: any) + 1
		local ok, err = pcall(function() return q.Elem "TextButton"({ MouseButton1Click = v }) end)
		assert(not ok and string.find(tostring(err), 'Event: handler for "MouseButton1Click" must be a function (got', 1, true) ~= nil, label .. ": " .. tostring(err))
		mock.assertBlamesUser(err, SPEC_FILE, "Event value gate (" .. label .. ")", errLine)
	end
	-- a State that later carries a non-function: the gate fires at that Set (StateHandler re-dispatch)
	local st = q.Source(function() end)
	local b = q.Elem "TextButton"({ MouseButton1Click = st })
	assert(liveConnections(b.MouseButton1Click) == 1, "function via State connects")
	local ok2, err2 = pcall(function() st:Set(5) end)
	assert(not ok2 and string.find(tostring(err2), "must be a function (got number)", 1, true) ~= nil, "State-carried non-function rejected: " .. tostring(err2))
	print("PASS")
end

print()
print("=== 9. round13 3′ (2026-09-30) — :List updateFn이 만든 원소의 OnChange가 마운트 창 안에서 동기 발화해 data를 Set해도 유실되지 않는다(목록 Observer의 설치 발화 창 — Immediate 시그널과 같은 동기 전달; 2026-10-01: 관측 고정 — 계약 아님, updateFn 재진입은 UB) ===")
do
	local data = q.Source({ "a" })
	local outer = q.Slot()
	local fired = false
	outer:List(data, function(ctx)
		if ctx.Item == q.KeyGone then
			return nil
		end
		if ctx.Prev ~= nil then
			return ctx.Prev
		end
		return q.Elem "TextButton"({
			Text = ctx.Item,
			q.OnChange "TextButton" "Text" (function(v)
				if v == "a" and not fired then
					fired = true
					data:Set({ "a", "b" }) -- inside the mount (initial-value firing, synchronous)
				end
			end),
		})
	end, function(item)
		return item
	end)
	local host = q.Elem "Frame"({ outer })
	assert(fired, "the OnChange fired during the mount")
	assert(outer.Length:Get() == 2 and #host:GetChildren() == 2, `the Set made inside the mount window is applied (Length {outer.Length:Get()}, children {#host:GetChildren()})`)
	print("PASS")
end

print()
print("=== 10. round14 Q174 보강 2 (2026-10-06) — q.debug 되먹임 감지기: OnChange·Out 엔진 왕복(속성 쓰기 → 동기 Changed → 콜백이 상류를 되씀)은 core/05가 정의한 정상 경로 — 0줄; 같은 State를 Ref 콜백이 되쓰는 진짜 되먹임은 1줄(음성 대조) ===")
do
	local LINE = "Observer: a change reached this Observer while its own fn was running"
	-- every quad-base `q.debug` line leaves through DebugPrint.luau - capture that module's env
	local env = getfenv((q :: any)._debugPrint)
	local lines = {}
	local function capture(f)
		table.clear(lines)
		local old = rawget(env, "print")
		env.print = function(...)
			table.insert(lines, table.concat({ ... }, " "))
		end
		local ok, err = pcall(f)
		env.print = old
		assert(ok, tostring(err))
	end
	local function count()
		local n = 0
		for _, l in lines do
			if string.find(l, LINE, 1, true) ~= nil then
				n += 1
			end
		end
		return n
	end
	q.debug = true
	-- (a) OnChange: the callback normalizes what the property shows and writes it back upstream with
	-- SetIfChanged (a TextBox filter - the kits' `EditRow`/`Fields` shape). The mock fires `Changed`
	-- synchronously, so the write lands inside the StateHandler Observer's fn (its dispatch of `src`)
	local src = q.Source("a")
	local b
	capture(function()
		b = q.Elem "TextButton"({
			Text = src,
			q.OnChange "TextButton" "Text" (function(v)
				src:SetIfChanged(string.lower(v))
			end),
		})
		src:Set("B")
	end)
	assert(src:Get() == "b" and b.Text == "b", `the round trip settled: src {src:Get()}, Text {b.Text}`)
	assert(count() == 0, "OnChange round trip: no line: " .. table.concat(lines, " | "))
	-- (b) Out: the property shows a mapped view of the Source; the engine-side value goes back through Out
	local raw = q.Source("x")
	local b2
	capture(function()
		b2 = q.Elem "TextButton"({
			Text = raw:Compute(function(s)
				return string.upper(s:Get())
			end),
			q.Out "TextButton" "Text" (raw),
		})
		raw:Set("y")
	end)
	assert(raw:Get() == "Y" and b2.Text == "Y", `the Out round trip settled: raw {raw:Get()}, Text {b2.Text}`)
	assert(count() == 0, "Out round trip: no line: " .. table.concat(lines, " | "))
	-- (c) negative control: outside the signal frame - a Ref callback the same dispatch sets off writes the
	-- placed State back (undefined): one line
	capture(function()
		local r = q.Ref(nil)
		local s3 = q.Source(r)
		local once = true
		r:Callback(function(v)
			if v ~= nil and once then
				once = false
				s3:Set(r)
			end
		end)
		q.Elem "Frame"({ s3 })
	end)
	assert(count() == 1, "Ref callback feedback: one line: " .. table.concat(lines, " | "))
	q.debug = false
	print("PASS")
end

print()
print("=== ALL PASS ===")
