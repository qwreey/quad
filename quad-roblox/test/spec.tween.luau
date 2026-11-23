--!strict
--[[
	Tween 값 계약 (Tween은 quad-roblox의 값, `base/tween-plan.md` "패키지 경계" 절) - "확정: `Tween{...}`
	최종 모양"(옵션 모양,`Override` 두 값), "`Tween<T>:Mapped(fn)`"(clone + Value
	교체). 검증 범위는 brief 0 Q5 (a): 테이블,`Value` 필수, 스칼라 타입,`Override` 센티널.
	엔진 타입(`Info`/`Style`/`Direction`)은 무검사(단위 2) PropertyHandler가 엔진에
	넘긴다). 소비(3-상태 슬롯, override 정책)는 단위 2) `spec.tweenproperty`.
	`q.Tween`/`q.isTween`은 프로바이더 확장(`RobloxExtension`)으로 실린다.
	Ref: 2026-09-07 M11 unit 1 round19
]]

local QuadBase = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local Types = require("../roblox_packages/quad_roblox_types")
local QuadTypes = require("../luau_packages/quad_types")
local mock = require("../../quad-base/test/mock")
local Quad = QuadBase.NewModule():UseProvider(QuadRoblox)
local Tween = Quad.Tween

-- 타입 양성(strict - 본문 실행 없음): 생성자 제네릭 추론, `Mapped`의 U 전환,
-- 센티널 타입, `TweenData<T>` 자리(Declaration 유니언 멤버)에 Tween 값이 들어간다
local function _types()
	local a: Types.Tween<number> = Tween({ Value = 1, Time = 0.3, Override = "Finish" })
	local b: Types.Tween<string> = a:Mapped(function(v: number): string
		return tostring(v)
	end)
	local c: Types.TweenData<string> = b
	local d: Types.TweenOverride = "Cancel"
	local e: number = a.Value
	return c, d, e
end

print("=== 1. 생성 — 브랜드·마커·frozen·옵션 보존·호출자 테이블 비-aliasing ===")
do
	local opts = { Value = 5, Time = 0.3, Reverses = true }
	local t = Tween(opts)
	assert(Quad.isTween(t), "brand")
	assert((t :: any).__quadTween == true, "H-300 marker readable")
	assert(t.Value == 5 and t.Time == 0.3 and t.Reverses == true, "options preserved")
	assert(t.Override == nil, "Override absent = default (Cancel is applied by the consumer)")
	assert(not pcall(function()
		(t :: any).Value = 9
	end), "frozen")
	opts.Value = 7
	assert(t.Value == 5, "caller's table is cloned, not aliased")
	assert(not Quad.isTween({ Value = 1 }), "a plain table is not a Tween")
	assert(not Quad.isTag(t) and not Quad.isModifier(t) and not Quad.isState(t), "brand is exclusive")
	print("PASS")
end

print()
print('=== 2. Override — 문자열 싱글톤 "Cancel"/"Finish"(H-343), Tween은 순수 함수 ===')
do
	assert(type(Tween) == "function", "Tween is a plain function — no namespace fields")
	local t = Tween({ Value = 1, Override = "Finish" })
	assert(t.Override == "Finish", "Override stored as the string")
	assert(Tween({ Value = 1 }).Override == nil, "absent = default (Cancel applied by the consumer)")
	print("PASS")
end

print()
print("=== 3. 검증 — 테이블·Value 필수·스칼라 타입·Override 멤버십, blame은 사용자 줄 ===")
do
	local cases: { { any } } = {
		{ 5, "Tween: options must be a table" },
		{ {}, "Value is required" },
		{ { Value = 1, Time = "0.3" }, "Time must be a number" },
		{ { Value = 1, RepeatCount = true }, "RepeatCount must be a number" },
		{ { Value = 1, DelayTime = {} }, "DelayTime must be a number" },
		{ { Value = 1, Reverses = 1 }, "Reverses must be a boolean" },
		{ { Value = 1, Override = "cancel" }, 'Override must be "Cancel" or "Finish"' },
		-- the three callback fields are validated like the other options
		-- Ref: 2026-09-21
		{ { Value = 1, Completed = true }, "Completed must be a function" },
		{ { Value = 1, Started = "x" }, "Started must be a function" },
		{ { Value = 1, Cancelled = {} }, "Cancelled must be a function" },
	}
	for _, case in cases do
		local errLine = 0
		local ok, err = pcall(function()
			errLine = (debug.info(1, "l") :: any) + 1
			return Tween(case[1])
		end)
		assert(not ok, "must reject: " .. tostring(case[2]))
		assert(string.find(tostring(err), case[2], 1, true) ~= nil, "message: " .. tostring(err))
		mock.assertBlamesUser(err, "spec.tween.luau", "validation blame", errLine)
	end
	-- 엔진 타입 자리는 무검사(Q5 (a)) - 엔진이 없는 CLI에선 아무 값이나 통과
	local t = Tween({ Value = 1, Info = "not a TweenInfo", Style = 3 } :: any)
	assert((t :: any).Info == "not a TweenInfo" and (t :: any).Style == 3, "engine-typed fields pass through unchecked")
	print("PASS")
end

print()
print("=== 4. Mapped — 원본 불변·옵션 보존·Value만 교체·재검증·재브랜드 ===")
do
	local base = Tween({ Value = 4, Time = 0.15, Override = "Finish" })
	local mapped = base:Mapped(function(v: number): string
		return "v" .. v
	end)
	assert(mapped ~= base and base.Value == 4, "original untouched")
	assert(mapped.Value == "v4" and mapped.Time == 0.15 and mapped.Override == "Finish", "only Value replaced")
	local done = function() end
	assert((Tween({ Value = 1, Completed = done }) :: any):Mapped(function(v: number): number
		return v
	end).Completed == done, "[2026-09-21] callbacks ride along Mapped")
	assert(Quad.isTween(mapped) and table.isfrozen(mapped :: any), "result is a branded frozen Tween")
	local ok, err = pcall(function()
		return base:Mapped(function(_v: number): nil
			return nil
		end)
	end)
	assert(
		not ok and string.find(tostring(err), "Value is required", 1, true) ~= nil,
		"fn returning nil re-validates: " .. tostring(err)
	)
	local err2Line = 0
	local ok2, err2 = pcall(function()
		err2Line = (debug.info(1, "l") :: any) + 1
		return (base :: any):Mapped(5)
	end)
	assert(
		not ok2 and string.find(tostring(err2), "Tween:Mapped: fn must be a function (got number)", 1, true) ~= nil,
		"non-function rejected"
	)
	mock.assertBlamesUser(err2, "spec.tween.luau", "Mapped blame", err2Line)
	-- 상수 Tween 재사용 패턴(정본 "부수 효과")
	local FAST = Tween({ Value = 0, Time = 0.15 })
	local a, b = FAST:Mapped(function()
		return 10
	end), FAST:Mapped(function()
		return 20
	end)
	assert(a.Value == 10 and b.Value == 20 and a.Time == 0.15 and b.Time == 0.15, "reusable option preset")
	print("PASS")
end

print()
print("=== 4b. __tostring (2026-09-08 권고 1) — 목표 값 + Time; Info가 있으면 Info(round14 Q179) ===")
do
	assert(tostring(Tween({ Value = 5, Time = 0.5 })) == "Tween(5, 0.5s)", tostring(Tween({ Value = 5, Time = 0.5 })))
	assert(tostring(Tween({ Value = 5 })) == "Tween(5)", tostring(Tween({ Value = 5 })))
	-- `Info` wins over the convenience fields, so the string shows it
	-- Ref: 2026-10-06 Q179 round14
	local info = mock.tweenInfoShim.new(5)
	assert(
		tostring(Tween({ Value = 1, Info = info, Time = 0.3 } :: any)) == "Tween(1, Info)",
		tostring(Tween({ Value = 1, Info = info, Time = 0.3 } :: any))
	)
	assert(tostring(Tween({ Value = 1, Info = info } :: any)) == "Tween(1, Info)", "Info alone")
end

print(
	"=== 5. 경계 — StateHandler는 Tween을 언랩하지 않는다(값 그대로 도착), Source 안의 Tween ==="
)
do
	local q = mock.newQuad()
	local src = q.Source(Tween({ Value = 1 }))
	assert(Quad.isTween(src:Get()), "a Tween inside a Source is a plain payload")
	local got: any = nil
	q.Dispatch.addHandler({
		name = "TweenProbe",
		isHandlable = function(_inst: any, k: any, v: any): boolean
			return k == "Probe"
		end,
		priority = q.Dispatch.HANDLER_PRIORITY_NORMAL,
		process = function(_inst: any, _k: any, v: any, _index: number): (any?, boolean) -> ()
			got = v
			return q.Void
		end,
	} :: QuadTypes.Handler)
	local inst = mock.Instance.new("Frame")
	q.Dispatch.drive(inst, { Probe = src })
	assert(
		got ~= nil and Quad.isTween(got) and got.Value == 1,
		"StateHandler unwrapped the Source and delivered the Tween value intact"
	)
	print("PASS")
end

print(
	"=== 6. 회신 3차 Q16 (b) — Tween{ Value = State }는 생성 시점에 거부(모든 필드는 plain — tween-plan 불변식), 사용자 줄 blame ==="
)
do
	-- the Source must come from the SAME quad-base copy the provider was installed on:
	-- `mock.newQuad()` builds on `quad-base/src`, `Quad` on the relinked `luau_packages`
	-- copy - two module files, two brand sets, so a Source from the other copy is not
	-- `isState` here (harness artifact of the relink, not a quad behaviour)
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		return Tween({ Value = Quad.Source(1) })
	end)
	assert(
		not ok and string.find(tostring(err), "Value must be a plain value, not a State", 1, true) ~= nil,
		"State value rejected: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.tween.luau", "Tween State value blame", errLine)
	assert(Quad.isTween(Tween({ Value = 1 })), "plain value untouched")
	-- The other two non-plain quad values - None and a nested Tween - same gate, same blame
	-- Ref: H-463
	local errNLine = 0
	local okN, errN = pcall(function()
		errNLine = (debug.info(1, "l") :: any) + 1
		return Tween({ Value = Quad.None })
	end)
	assert(
		not okN and string.find(tostring(errN), "not None or another Tween", 1, true) ~= nil,
		"None value rejected: " .. tostring(errN)
	)
	mock.assertBlamesUser(errN, "spec.tween.luau", "Tween None value blame", errNLine)
	local errTLine = 0
	local okT, errT = pcall(function()
		errTLine = (debug.info(1, "l") :: any) + 1
		return Tween({ Value = Tween({ Value = 5 }) })
	end)
	assert(
		not okT and string.find(tostring(errT), "not None or another Tween", 1, true) ~= nil,
		"nested Tween rejected: " .. tostring(errT)
	)
	mock.assertBlamesUser(errT, "spec.tween.luau", "Tween nested value blame", errTLine)
	print("PASS")
end

print(
	"=== 7. Q25 (2026-09-08) — `Dedup` 필드: boolean만, 값에 그대로 실림(기본은 nil = true 취급, 비교는 Property 핸들러) ==="
)
do
	local errDLine = 0
	local okD, errD = pcall(function()
		errDLine = (debug.info(1, "l") :: any) + 1
		return Tween({ Value = 1, Dedup = "yes" :: any })
	end)
	assert(
		not okD and string.find(tostring(errD), "Dedup must be a boolean", 1, true) ~= nil,
		"non-boolean Dedup rejected: " .. tostring(errD)
	)
	mock.assertBlamesUser(errD, "spec.tween.luau", "Tween Dedup blame", errDLine)
	assert(
		Tween({ Value = 1, Dedup = false }).Dedup == false and Tween({ Value = 1 }).Dedup == nil,
		"field carried as given"
	)
	assert(Tween({ Value = 1, Dedup = false }):Mapped(function(v: number): number
		return v + 1
	end).Dedup == false, "Mapped keeps Dedup")
	print("PASS")
end

print()
print(
	"=== 8. debug 층(2026-09-15 사용자 결정) — 모르는 옵션 키는 경고만, Tween은 그대로 만들어진다; Info와 편의 필드를 함께 주면 한 줄(round14 Q179) ==="
)
do
	local quadAny: any = Quad
	quadAny.debug = true
	print("(아래 Tween unknown option 경고 한 줄은 의도된 출력이다 — 육안 확인)")
	local t = Tween({ Value = 1, Duraton = 0.3 } :: any)
	quadAny.debug = false
	assert(t.Value == 1 and t.Time == nil, "typo key ignored, Tween built with defaults")
	-- `Info` plus convenience fields -> one line naming the ignored fields
	-- (captured from Tween.luau's env); no line without `Info`, or with `Info` alone
	-- Ref: 2026-10-06 Q179 round14
	local lines: { string } = {}
	local env: any = getfenv(Tween :: any)
	local function capture(f: () -> ())
		table.clear(lines)
		local old = rawget(env, "print")
		env.print = function(...: any)
			table.insert(lines, table.concat({ ... }, " "))
		end
		local ok, err = pcall(f)
		env.print = old
		assert(ok, tostring(err))
	end
	local info = mock.tweenInfoShim.new(5)
	quadAny.debug = true
	capture(function()
		Tween({ Value = 1, Info = info, Time = 0.3, Style = "Linear" } :: any)
	end)
	assert(
		#lines == 1 and string.find(lines[1], "Tween: Info is given, so Time, Style are ignored", 1, true) ~= nil,
		table.concat(lines, " | ")
	)
	capture(function()
		Tween({ Value = 1, Info = info } :: any)
		Tween({ Value = 1, Time = 0.3 })
	end)
	assert(#lines == 0, "no line without the overlap: " .. table.concat(lines, " | "))
	quadAny.debug = false
	capture(function()
		Tween({ Value = 1, Info = info, Time = 0.3 } :: any)
	end)
	assert(#lines == 0, "debug off: no line")
	print("PASS")
end

print()
print(
	"=== round13 묶음 1 (2026-09-28, research/tween-callback-structure §8-1) — tween:Mapped(fn, wrap) / tween:Wrapped(wrap): wrap는 호출마다 한 번, 돌려준 셋이 콜백 셋 전체, cb:Map은 있는 것에만; 값 검증은 Quad0246, wrap·반환·g 게이트는 사용자 줄 blame ==="
)
do
	local S0, C0 = function() end, function() end
	local base = Tween({ Value = 3, Started = S0, Completed = C0 }) :: any
	local calls = 0
	local w = base:Wrapped(function(cb: any): any
		calls += 1
		assert(cb.Started == S0 and cb.Completed == C0 and cb.Cancelled == nil, "handle carries the source callbacks")
		return { Completed = cb.Completed }
	end)
	assert(
		calls == 1
			and w.Value == 3
			and w.Started == nil
			and w.Completed == C0
			and w.Cancelled == nil
			and Quad.isTween(w)
			and table.isfrozen(w),
		"Wrapped: the returned set is the whole set"
	)
	local mapped = base:Mapped(function(v: number): number
		return v * 10
	end, function(cb: any): any
		calls += 1
		return cb:Map(function(f: any): any
			return function(...)
				f(...)
			end
		end)
	end)
	assert(
		calls == 2
			and mapped.Value == 30
			and mapped.Started ~= nil
			and mapped.Started ~= S0
			and mapped.Completed ~= nil
			and mapped.Cancelled == nil,
		"Mapped(fn, wrap): one copy, Map only on present callbacks"
	)
	assert(base:Mapped(function(v: number): number
		return v
	end).Completed == C0, "Mapped(fn) keeps the callbacks as-is")
	-- each case records its own line just before the call it expects to raise
	local errLine = 0
	local cases: { { any } } = {
		{
			function()
				errLine = debug.info(1, "l") :: any + 1
				return base:Wrapped(5)
			end,
			"Quad0256 Tween:Wrapped: wrap must be a function (got number)",
		},
		{
			function()
				errLine = debug.info(1, "l") :: any + 1
				return base:Mapped(function(v: any): any
					return v
				end, "x")
			end,
			"Quad0256 Tween:Mapped: wrap must be a function (got string)",
		},
		{
			function()
				errLine = debug.info(1, "l") :: any + 1
				return base:Wrapped(function(): any
					return nil
				end)
			end,
			"Quad0257 Tween:Wrapped: wrap must return a callback set table (got nil)",
		},
		{
			function()
				errLine = debug.info(1, "l") :: any + 1
				return base:Wrapped(function(): any
					return { Completed = 5 }
				end)
			end,
			"Quad0246 Tween: Completed must be a function (got number)",
		},
		{
			function()
				errLine = debug.info(1, "l") :: any + 2
				return base:Wrapped(function(cb: any): any
					return cb:Map(5)
				end)
			end,
			"Quad0258 Tween callbacks:Map: g must be a function (got number)",
		},
	}
	for _, c in cases do
		local ok, err = pcall(c[1])
		assert(not ok and string.find(tostring(err), c[2], 1, true) ~= nil, "rejected: " .. tostring(err))
		mock.assertBlamesUser(err, "spec.tween.luau", c[2], errLine)
	end
	-- the no-change fast path: an unchanged set returns the frozen source itself
	-- (nothing keys on a Tween's identity - the Property dedup compares the target Value), but `wrap` still
	-- runs and may ADD callbacks to a Tween that had none
	-- Ref: 2026-09-28
	local plain = Tween({ Value = 1 }) :: any
	assert(plain:Wrapped(function(cb: any): any
		return cb:Map(function(f: any): any
			return f
		end)
	end) == plain, "no callbacks, unchanged set -> the source itself")
	assert(base:Wrapped(function(cb: any): any
		return { Started = cb.Started, Completed = cb.Completed }
	end) == base, "same three functions -> the source itself")
	local added = plain:Wrapped(function(): any
		return { Completed = C0 }
	end)
	assert(added ~= plain and added.Completed == C0 and plain.Completed == nil, "wrap may add callbacks -> a copy")
	print("PASS")
end

print()
print("=== ALL PASS ===")
