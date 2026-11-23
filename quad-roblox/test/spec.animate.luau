--[[
	`Animate(info)` 계약(`base/tween-plan.md` "`Animate` 콤비네이터"
	절 의사코드 1:1 / "왜 `:Apply`로 정정됐는가" 절): `:Apply` 전용 factory,
	옵션은 `T | State<T>`를 `:Get()`으로 한 번 풀어 `Tween{...}`에 plain으로,
	`CanAnimate` 생략 = true, false면 plain 값 그대로, 옵션 State의 변경 자체는
	재계산을 트리거하지 않는다(다음 Value 변경 때 최신 옵션 반영). 엔진 전역이
	필요 없어 CLI에서 그대로 돈다(Style 등은 아무 값이나 통과 - 엔진 검증은
	PropertyHandler 몫).
	Ref: M11 unit 3
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local mock = require("../../quad-base/test/mock")

local q: any = Quad.NewModule():UseProvider(QuadRoblox)
local Animate = q.Animate

print(
	"=== 1. 기본 — :Apply(Animate{…}) → State<Tween<T>>, 옵션은 plain으로 실림, Value는 소스 값 ==="
)
do
	local src = q.Source(1)
	local styleS = q.Source("Bounce")
	local anim = src:Apply(Animate({ Time = 0.3, Style = styleS, Override = "Finish" }))
	assert(q.isState(anim), "factory returns a State")
	local t = anim:Get()
	assert(
		q.isTween(t) and t.Value == 1 and t.Time == 0.3 and t.Style == "Bounce" and t.Override == "Finish",
		"Tween built from resolved options"
	)
	src:Set(2)
	local t2 = anim:Get()
	assert(t2 ~= t and t2.Value == 2 and t2.Time == 0.3, "Value change → new Tween with the same options")
	print("PASS")
end

print()
print(
	"=== 2. CanAnimate — 생략은 true, false면 plain 값 그대로, State<boolean>로 토글(다음 Value 변경 때 반영) ==="
)
do
	local src = q.Source(1)
	local can = q.Source(false)
	local anim = src:Apply(Animate({ Time = 0.1, CanAnimate = can }))
	assert(anim:Get() == 1, "CanAnimate=false → plain value")
	can:Set(true)
	assert(anim:Get() == 1, "option State change alone does not recompute")
	src:Set(2)
	local t = anim:Get()
	assert(q.isTween(t) and t.Value == 2, "next Value change picks up CanAnimate=true")
	local plain = src:Apply(Animate({}))
	assert(q.isTween(plain:Get()), "omitted CanAnimate = always animate")
	-- CanAnimate=false WITH callbacks -> Info-less Time=0 Tween (the Property handler snaps and fires
	-- Started/Completed); without callbacks the plain value
	-- Ref: 2026-09-21 docs-review 1-5 (a)
	local done = function() end
	local off = q.Source(3):Apply(Animate({ Time = 0.5, CanAnimate = false, Completed = done, Dedup = false }))
	local t0 = off:Get()
	assert(
		q.isTween(t0)
			and t0.Time == 0
			and t0.Info == nil
			and t0.Value == 3
			and t0.Completed == done
			and t0.Dedup == false,
		"callbacks survive CanAnimate=false as a zero-time Tween"
	)
	assert(q.Source(3):Apply(Animate({ Time = 0.5, CanAnimate = false })):Get() == 3, "no callbacks → plain value")
	print("PASS")
end

print()
print(
	"=== 3. 옵션 State는 deps가 아니다 — Style State가 바뀌어도 재계산 0, Value 변경 때만 최신 반영 ==="
)
do
	local src = q.Source(1)
	local styleS = q.Source("A")
	local runs = 0
	local anim = src:Apply(Animate({ Style = styleS }))
	anim:Observer(function()
		runs += 1
	end)
	assert(anim:Get().Style == "A", "compute once so the cache holds the old Style") -- lazy: an uncomputed State would see the latest option at its first Get
	local before = runs
	styleS:Set("B")
	assert(runs == before and anim:Get().Style == "A", "Style change: no recompute, cached Tween keeps the old Style")
	src:Set(2)
	assert(anim:Get().Style == "B", "Value change: latest Style resolved")
	print("PASS")
end

print()
print(
	"=== 4. 검증 — info가 테이블이 아니면 error(blame은 사용자 줄); Tween 검증도 그대로 산다 ==="
)
do
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		return Animate(5)
	end)
	assert(
		not ok and string.find(tostring(err), "Animate: options must be a table", 1, true) ~= nil,
		"non-table info: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.animate.luau", "Animate blame", errLine)
	-- Literal options are validated at `Animate(info)` (the user's line is on the stack); validating
	-- lazily inside Compute would blame `Animate.luau`
	-- Ref: H-464
	local err2Line = 0
	local ok2, err2 = pcall(function()
		err2Line = (debug.info(1, "l") :: any) + 1
		return Animate({ Time = "x" })
	end)
	assert(
		not ok2 and string.find(tostring(err2), "Time must be a number", 1, true) ~= nil,
		"literal option validated eagerly: " .. tostring(err2)
	)
	mock.assertBlamesUser(err2, "spec.animate.luau", "Animate literal option blame", err2Line)
	local ok3, err3 = pcall(function()
		return Animate({ Override = "Nope" })
	end)
	assert(
		not ok3 and string.find(tostring(err3), "Override must be", 1, true) ~= nil,
		"Override validated eagerly: " .. tostring(err3)
	)
	-- a State-valued option is NOT checked at construction (resolved per run) - the lazy
	-- `Tween(opts)` still catches it at the first Get
	local bad = q.Source("x")
	local combinator = Animate({ Time = bad }) -- no raise here
	local src = q.Source(1)
	local err4Line = 0
	local ok4, err4 = pcall(function()
		err4Line = (debug.info(1, "l") :: any) + 1
		return src:Apply(combinator):Get()
	end)
	assert(
		not ok4 and string.find(tostring(err4), "Time must be a number", 1, true) ~= nil,
		"State option validated at run: " .. tostring(err4)
	)
	mock.assertBlamesUser(err4, "spec.animate.luau", "State option blame (H-502 — was Animate.luau:96)", err4Line)
	print("PASS")
end

print(
	"=== 5. Q25 (2026-09-08) — Dedup은 Tween 필드로 전달될 뿐(값 비교는 Property 핸들러): 리터럴은 즉시 검증, State는 실행마다 resolve ==="
)
do
	local src = q.Source(1)
	local a = src:Apply(Animate({ Time = 0.1, Dedup = false })):Get()
	assert(q.isTween(a) and a.Dedup == false, "literal Dedup forwarded")
	assert(src:Apply(Animate({ Time = 0.1 })):Get().Dedup == nil, "omitted stays nil (consumer treats nil as true)")
	local flag = q.Source(false)
	local s2 = q.Source(1)
	local st = s2:Apply(Animate({ Dedup = flag }))
	assert(st:Get().Dedup == false, "State Dedup resolved at run")
	flag:Set(true)
	s2:Set(2) -- option States are not deps - the next Value change picks the latest
	assert(st:Get().Dedup == true, "latest option value on the next run")
	local okD, errD = pcall(function()
		return Animate({ Dedup = "x" })
	end)
	assert(
		not okD and string.find(tostring(errD), "Dedup must be a boolean", 1, true) ~= nil,
		"literal Dedup validated eagerly: " .. tostring(errD)
	)
	-- Animate no longer hands back the previous object - every run is a fresh Tween value
	local s3 = q.Source(5)
	local st3 = s3:Apply(Animate({ Time = 0.1 }))
	local first = st3:Get()
	s3:Set(5)
	assert(st3:Get() ~= first and st3:Get().Value == 5, "fresh value per run; folding is the consumer's job")
	print("PASS")
end

print()
print(
	"=== 6. debug 층(2026-09-15 사용자 결정) — 모르는 옵션 키는 경고만, Animate는 그대로 돈다 ==="
)
do
	q.debug = true
	print("(아래 Animate unknown option 경고 한 줄은 의도된 출력이다 — 육안 확인)")
	local animate = q.Animate({ Duration = 0.3 })
	q.debug = false
	assert(type(animate) == "function", "typo key does not stop construction")
	local node = q.Source(1):Apply(animate)
	local out = node:Get()
	assert(type(out) == "table" and out.Value == 1 and out.Time == nil, "runs with defaults: " .. tostring(out))
	-- `Info` plus a convenience field (e.g. `Time` as a State next to `Info`, which does not follow) -> one
	-- warning line at `Animate{...}`. The line is Tween.luau's `warnInfoOverlap` (one helper serves both), so it
	-- is captured from Tween.luau's env
	-- Ref: 2026-10-06 Q179 round14
	local lines: { string } = {}
	local env: any = getfenv(q.Tween :: any)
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
	q.debug = true
	capture(function()
		q.Animate({ Info = mock.tweenInfoShim.new(5), Time = q.Source(0.3) } :: any)
		q.Animate({ Info = mock.tweenInfoShim.new(5) } :: any)
	end)
	assert(
		#lines == 1 and string.find(lines[1], "Animate: Info is given, so Time is ignored", 1, true) ~= nil,
		table.concat(lines, " | ")
	)
	-- code-review 4: an `Info` State may hold nil (the tween is then Info-less and `Time` applies) - the line says
	-- "while it holds a value", not a flat "ignored"
	capture(function()
		local infoState = q.Source(nil :: any)
		local node2 = q.Source(1):Apply(q.Animate({ Info = infoState, Time = 0.3 } :: any))
		assert(node2:Get().Time == 0.3 and node2:Get().Info == nil, "Info State holding nil: Time applies")
	end)
	assert(
		#lines == 1
			and string.find(lines[1], "Animate: Info is a State, so Time is ignored while it holds a value", 1, true) ~= nil
			and string.find(lines[1], "Info is given", 1, true) == nil,
		table.concat(lines, " | ")
	)
	q.debug = false
	print("PASS")
end

print()
print()
print(
	"=== 7. round10 G-1 — Animate가 건 State에 Tween/State를 넣으면 Tween 검증이 사용자 줄을 blame(옛: Animate.luau:115) ==="
)
do
	local s = q.Source(0 :: any)
	local g = s:Apply(Animate({ Time = 0.1 }))
	local errLine = 0
	local ok, err = pcall(function()
		s:Set(q.Tween({ Value = 5 }))
		errLine = (debug.info(1, "l") :: any) + 1
		return g:Get()
	end)
	assert(
		not ok
			and string.find(tostring(err), "Tween: Value must be a plain value, not None or another Tween", 1, true)
				~= nil,
		"nested Tween rejected: " .. tostring(err)
	)
	assert(
		string.find(tostring(err), "Animate.luau", 1, true) == nil,
		"no quad file on the blame line: " .. tostring(err)
	)
	mock.assertBlamesUser(
		err,
		"spec.animate.luau",
		"Tween validation inside Animate's Compute blames the user's line",
		errLine
	)
	print("PASS")
end

print()
print(
	"=== round13 Q104·Q115·Q116 (a) (user decision 2026-09-28) — Animate gates: non-State target, State callbacks, non-boolean CanAnimate ==="
)
do
	-- A State-only factory: a Modifier / Tag target is refused with a quad error, not a VM error inside quad
	-- Ref: Q104
	local errMLine = 0
	local okM, errM = pcall(function()
		errMLine = (debug.info(1, "l") :: any) + 1
		return q.Raw.Modifier():Apply(Animate({ Time = 0.2 }))
	end)
	assert(
		not okM
			and string.find(
					tostring(errM),
					"Quad0018 Animate: Apply target must be a State (got Modifier)",
					1,
					true
				)
				~= nil,
		"Modifier target: " .. tostring(errM)
	)
	mock.assertBlamesUser(errM, "spec.animate.luau", "Modifier:Apply(Animate) blames the user's :Apply line", errMLine)
	local okT, errT = pcall(function()
		return q.Tag("a"):Apply(Animate({ Time = 0.2 }))
	end)
	assert(not okT and string.find(tostring(errT), "(got Tag)", 1, true) ~= nil, "Tag target: " .. tostring(errT))
	-- a State target is unchanged
	assert(q.isState(q.Source(1):Apply(Animate({ Time = 0.2 }))), "State target still works")

	-- A State callback is refused on the user's Animate{} line, whatever CanAnimate says
	-- Ref: Q115
	for _, canAnimate in { true, false } do
		local errLine = 0
		local ok, err = pcall(function()
			errLine = (debug.info(1, "l") :: any) + 1
			return Animate({ Time = 0.2, CanAnimate = canAnimate, Started = q.Source(function() end) })
		end)
		assert(
			not ok
				and string.find(tostring(err), "Quad0246 Tween: Started must be a function (got table)", 1, true)
					~= nil,
			"State callback refused (CanAnimate=" .. tostring(canAnimate) .. "): " .. tostring(err)
		)
		mock.assertBlamesUser(err, "spec.animate.luau", "State callback blame", errLine)
	end

	-- CanAnimate must be a boolean or a State; a State must hold a boolean or nil
	-- Ref: Q116
	local bads: { any } = {
		"no",
		0,
		function(): boolean
			return false
		end,
	}
	for _, bad in bads do
		local errLine = 0
		local ok, err = pcall(function()
			errLine = (debug.info(1, "l") :: any) + 1
			return Animate({ Time = 0.2, CanAnimate = bad })
		end)
		assert(
			not ok
				and string.find(
						tostring(err),
						"Quad0253 Animate: CanAnimate must be a boolean or a State<boolean> (got " .. typeof(bad) .. ")",
						1,
						true
					)
					~= nil,
			"literal CanAnimate: " .. tostring(err)
		)
		mock.assertBlamesUser(err, "spec.animate.luau", "literal CanAnimate blame", errLine)
	end
	local flag = q.Source("yes")
	local src = q.Source(1)
	local anim = src:Apply(Animate({ Time = 0.2, CanAnimate = flag }))
	local okS, errS = pcall(function()
		return anim:Get()
	end)
	assert(
		not okS
			and string.find(
					tostring(errS),
					"Quad0254 Animate: CanAnimate State must hold a boolean or nil (got string)",
					1,
					true
				)
				~= nil,
		"State CanAnimate: " .. tostring(errS)
	)
	flag:Set(nil)
	src:Set(2)
	assert(q.isTween(anim:Get()), "a State holding nil = omitted = animate")
	flag:Set(false)
	src:Set(3)
	assert(anim:Get() == 3, "a State holding false = plain value")
	print("PASS")
end

print("=== ALL PASS ===")
