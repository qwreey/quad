--[[
	quad-roblox M5 단위 1) 계약 -`QuadRoblox` 프로바이더 진입점
	(`quad:UseProvider(QuadRoblox)`, 1슬롯 fn identity 락 -`H-305` (d′)로
	옛 `_initializedBy` 문자열 가드 대체) + LifetimeHandle 실구현
	(nativeClaim eager, 미claim bind 거부 `H-290`) + EngineOps M5 몫
	(native* 여섯, isInst/onDestroying/nativeFindChild).
	정본: `.claude/base/module-lifecycle-plan.md` "New()의 내부 구성" 절의 UseProvider 항목,
	`lifecycle-pattern.md` (0)/(1), `architecture.md` EngineOps 줄,
	round14 brief 1 단위 1) + `H-305` 회신.

	⚠️ quad 사본 혼입 주의: 이 spec의 quad-base는 **dev-dep 사본**
	(`../luau_packages/quad_base`, round14 Q3 (a)) 하나뿐이다. mock에서는
	quad를 만들지 않는 헬퍼(`Instance`/`assertBlamesUser`)만 빌린다 -
	`mock.newQuad`/`addSpecLeaf`는 mock 자신의 `../src`(원본 사본)로 quad를
	만들어 브랜드가 갈리므로 여기서 쓰면 안 된다.

	실기기 몫(진짜 Instance의 typeof, userdata 고정, Destroy 동기 전환)은
	Studio MCP 스모크가 따로 본다 - 여기 mock instance는 구조적 대역이다.
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local mock = require("../../quad-base/test/mock")
local Instance = mock.Instance

local SPEC_FILE = "spec.robloxfactory.luau"

print("=== 1. 진입점 — UseProvider identity 락: 같은 fn no-op·다른 identity error (H-305 d′) ===")
do
	local q = Quad.NewModule():UseProvider(QuadRoblox)
	assert(type((q :: any).Elem) == "function", "extension merge lands the surface (q.Elem) on the module")
	local before = (q :: any).bindLifetime
	local again = (q :: any):UseProvider(QuadRoblox)
	assert(again == q and (q :: any).bindLifetime == before, "same provider fn again is a no-op (functions untouched)")

	-- 다른 identity의 프로바이더(다른 백엔드든, 같은 백엔드의 다른 사본이든 -
	-- 옛 `_initializedBy` 문자열은 후자를 묵인했다, 사용자 진단)는 error
	local foreignProvider = function(_quad: any)
		return {}
	end
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		;(q :: any):UseProvider(foreignProvider)
	end)
	assert(not ok, "a second, different-identity provider must be rejected")
	assert(string.find(tostring(err), "already has a provider", 1, true) ~= nil, "message states the one-slot contract: " .. tostring(err))
	mock.assertBlamesUser(err, SPEC_FILE, "foreign provider", errLine)

	-- `H-294` (a): mock도 백엔드다 - 양방향 점유가 전부 시끄럽게 거부된다
	-- (q :: any - 교집합 타입을 mock의 any 파라미터로 흘리면 새 솔버가
	-- 클로저 추론 중 전개 한도를 넘는다: "too complex", 실측)
	local okMockOver = pcall(function()
		mock.installLifetime(q :: any)
	end)
	assert(not okMockOver, "mock must not silently overwrite the roblox backend")
	local mocked = Quad.NewModule()
	mock.installLifetime(mocked)
	mock.installLifetime(mocked) -- 같은 identity 재설치 - no-op이어야 함
	local okRobloxOver, err2 = pcall(function()
		(mocked :: any):UseProvider(QuadRoblox)
	end)
	assert(not okRobloxOver, "roblox must not silently take over mock-bound handles")
	assert(string.find(tostring(err2), "already has a provider", 1, true) ~= nil, "one-slot contract both ways: " .. tostring(err2))

	-- `H-307`: 도중 던지는 프로바이더가 슬롯을 점유하면 안 된다 - 마킹은
	-- 성공 후라서, 실패한 설치 뒤 정상 재시도가 no-op로 삼켜지지 않는다
	-- (4순회 `H-383`: 이건 슬롯 얘기다 - 부분 변경 뒤 던지는 팩토리의 재시도는
	-- 그 위에 다시 돌아 핸들러가 중복된다, mutate-then-throw는 UB - module-lifecycle-plan)
	local fresh = Quad.NewModule()
	local function throwingProvider(_quad: any): any
		error("install exploded midway", 0)
	end
	local okThrow = pcall(function()
		(fresh :: any):UseProvider(throwingProvider)
	end)
	assert(not okThrow, "the throwing provider propagates its error")
	local recovered = (fresh :: any):UseProvider(QuadRoblox)
	assert(type(recovered.Elem) == "function", "H-307: a failed install must not poison the slot — retry installs fully")

	-- `H-306` (a): 런타임 버전 게이트 - 컴파일 타임 배선은 UseProvider
	-- 간접 흐름에서 불활성임이 실측돼(탐사자) 런타임 검사로 전환됐다.
	-- 이 음성 대조군이 spike 29의 커버리지 구멍(버전 음성 부재)을 메운다.
	local wrongVersion = Quad.NewModule()
	;(wrongVersion :: any).Version = "9.9.9"
	local errVerLine = 0
	local okVer, errVer = pcall(function()
		errVerLine = (debug.info(1, "l") :: any) + 1
		;(wrongVersion :: any):UseProvider(QuadRoblox)
	end)
	assert(not okVer, "a version-mismatched quad must be rejected at install")
	assert(string.find(tostring(errVer), "version pattern '4.0^.0^'", 1, true) ~= nil, "message names the pattern: " .. tostring(errVer))
	assert(string.find(tostring(errVer), "got '9.9.9'", 1, true) ~= nil, "message names the actual version")
	mock.assertBlamesUser(errVer, SPEC_FILE, "version mismatch", errVerLine)
	-- H-307과의 합류 확인 - 실패한 설치가 슬롯을 안 잡았으니 정정 후 재시도 완주
	;(wrongVersion :: any).Version = "4.0.0"
	local fixed = (wrongVersion :: any):UseProvider(QuadRoblox)
	assert(type(fixed.Elem) == "function", "corrected version installs fully on retry")
	print("PASS")
end

-- [단위 5) `H-25` 반영] native*/isInst 등 op 필드는 이제 `Quad` 공개 타입에
-- 있다(H-80 규약) - 여기 any는 mock instance를 넘기는 단언들 편의.
local q: any = Quad.NewModule():UseProvider(QuadRoblox)

print()
print("=== 2. nativeClaim — 1회 셋업, 이중 claim은 셋업 유무만으로 error ===")
do
	local inst = Instance.new("Folder")
	q.Backend.nativeClaim(inst)
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Backend.nativeClaim(inst)
	end)
	assert(not ok, "double claim must error (claim-plan §7-10)")
	assert(string.find(tostring(err), "already claimed", 1, true) ~= nil, "message: " .. tostring(err))
	mock.assertBlamesUser(err, SPEC_FILE, "double claim", errLine)
	inst:Destroy()
	print("PASS")
end

print()
print("=== 3. bindLifetime — 미claim inst는 error(H-290), claim 후 정상 경로 ===")
do
	local unclaimed = Instance.new("Folder")
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Backend.bindLifetime(unclaimed, {})
	end)
	assert(not ok, "binding to an unclaimed inst must error")
	assert(string.find(tostring(err), "must be an Instance claimed by quad", 1, true) ~= nil, "message: " .. tostring(err))
	mock.assertBlamesUser(err, SPEC_FILE, "unclaimed bind", errLine)

	local inst = Instance.new("Folder")
	q.Backend.nativeClaim(inst)
	local value = {}
	assert(q.Backend.canBound(value) == true and q.Backend.canExecute(value) == false, "unbound: may bind, may not execute")
	q.Backend.bindLifetime(inst, value)
	assert(q.Backend.canBound(value) == false and q.Backend.canExecute(value) == true, "bound: may not bind again, may execute")

	local ok2 = pcall(function()
		q.Backend.bindLifetime(inst, value)
	end)
	assert(not ok2, "double binding must error")

	inst:Destroy()
	assert(q.Backend.canExecute(value) == false, "after Destroy the value may not execute (gcconn.Connected)")
	assert(q.Backend.canBound(value) == true, "after Destroy the value may be bound again")
	local inst2 = Instance.new("Folder")
	q.Backend.nativeClaim(inst2)
	q.Backend.bindLifetime(inst2, value) -- 죽은 바인딩의 값 재사용 허용(lifecycle-pattern (3))
	assert(q.Backend.canExecute(value) == true, "rebound to a new claimed inst")
	inst2:Destroy()
	print("PASS")
end

print()
print("=== 4. unbindLifetime — O(1) 개별 해제, 같은 inst 다른 값 무영향, no-op 관대 ===")
do
	local inst = Instance.new("Folder")
	q.Backend.nativeClaim(inst)
	local a, b = {}, {}
	q.Backend.bindLifetime(inst, a)
	q.Backend.bindLifetime(inst, b)
	q.Backend.unbindLifetime(b)
	assert(q.Backend.canExecute(b) == false and q.Backend.canExecute(a) == true, "only the unbound value is released")
	q.Backend.bindLifetime(inst, b) -- unbind 후 재바인드 통과
	assert(q.Backend.canExecute(b) == true, "rebind after unbind")
	q.Backend.unbindLifetime({ never = "bound" }) -- 안 걸린 값에 불러도 안전한 no-op
	inst:Destroy()
	print("PASS")
end

print()
print("=== 5. EngineOps — native* 여섯 + 판정/훅/조회 셋 (mock instance 구조 대역) ===")
do
	local target = Instance.new("Frame")
	local a, b = Instance.new("Frame"), Instance.new("Frame")
	a.Name, b.Name = "A", "B"

	q.Backend.nativeInsert(target, 0, { a, b })
	assert(a.Parent == target and b.Parent == target, "nativeInsert parents the elements")

	q.Backend.nativeExtract(target, 0, { a })
	assert(a.Parent == nil, "nativeExtract detaches but keeps alive")
	local c = Instance.new("Frame")
	c.Name = "C"
	q.Backend.nativeExtract(target, 0, { b }, { c })
	assert(b.Parent == nil and c.Parent == target, "nativeExtract with replacement inserts newElements")

	local destroyed = false
	c.Destroying:Connect(function()
		destroyed = true
	end)
	q.Backend.nativeRemove(target, 0, { c }, { a })
	assert(destroyed and a.Parent == target, "nativeRemove destroys and inserts the replacement")

	-- Roblox 백엔드의 순서 이동은 의도된 no-op 덮어쓰기(ROADMAP M5 배너)
	q.Backend.nativeMove(target, 0, { a }, 1)
	q.Backend.nativeSwap(target, 0, { a }, 1, { b })
	assert(a.Parent == target and b.Parent == nil, "nativeMove/nativeSwap change nothing physical")

	assert(q.Backend.nativeFindChild(target, "A") == a, "nativeFindChild finds a direct child by key")
	assert(q.Backend.nativeFindChild(target, "nope") == nil, "nativeFindChild misses cleanly")

	local fired = 0
	q.Backend.onDestroying(target, function()
		fired += 1
	end)
	q.Backend.nativeDispose(target)
	assert(fired == 1, "onDestroying fires exactly once via nativeDispose(Destroy)")

	-- mock instance는 typeof상 table - 진짜 Instance의 true 판정은 Studio 스모크 몫
	assert(q.Backend.isInst(target) == false, "isInst is a real-engine typeof check (false on mocks)")
	print("PASS")
end

print()
print("=== 6. 주입 op 스코프 — Tag/Attr 셋은 M10 엔진 축에서 채워짐, 시간 op 둘은 백로그(미설치) ===")
do
	-- [round16 스파이크 정정 -> 2026-09-03 M10 엔진 축] M5 시점엔 이 셋이
	-- quad-base 안내 스텁이었다(Q4 (a) - quad-roblox가 M5에서 안 채움). 이제
	-- EngineOps가 실물 op을 심으므로 "스텁이 아님"을 단언한다(동작은
	-- spec.tagattribute가 본다). [2026-09-08] 시간 op 둘도 EngineOps가 심는다
	-- (`task.delay`/`task.cancel` - 동작은 spec.timers가 본다); 맨 quad-base는 안내 스텁.
	local bare = Quad.NewModule()
	for _, name in { "addTag", "removeTag", "setAttr", "setTimeout", "clearTimeout" } do
		local fn: any = (q :: any).Backend[name]
		assert(type(fn) == "function", name .. " installed")
		assert(fn ~= (bare :: any).Backend[name], name .. " is the backend op, not the quad-base stub")
	end
	print("PASS")
end

print()
print("=== 7. 반응형 통합 — Observer가 roblox 생명주기로 게이팅됨 ===")
do
	local inst = Instance.new("Folder")
	q.Backend.nativeClaim(inst)
	local src = q.Source(1)
	local seen: { number } = {}
	local observer = src:Observer(function(state: any)
		table.insert(seen, state:Get() :: number)
	end)
	q.Backend.bindLifetime(inst, observer)
	src:Set(2)
	assert(#seen == 2 and seen[1] == 1 and seen[2] == 2, "install fire + one re-emission")
	inst:Destroy()
	src:Set(3)
	assert(#seen == 2, "after Destroy the observer is gated (canExecute via roblox gcconn)")
	print("PASS")
end

print()
print("=== 8. 탐사자 보강(🟡-5) — Effect 배선·훅 가드·재바인드 캐치업이 roblox 전사본 경유로 ===")
do
	-- (a) Effect의 `_afterBind` 훅(BindableBrand, 2026-10-01): _bindDestroying이 EngineOps.onDestroying과 실배선돼
	--     leaf 사망 시 cleanup이 정확히 1회 소진되는가
	local inst = Instance.new("Folder")
	q.Backend.nativeClaim(inst)
	local src = q.Source(1)
	local cleanups = 0
	local eff = q.Effect(function(_self: any)
		local _ = src:Get()
		return function()
			cleanups += 1
		end
	end, src)
	q.Backend.bindLifetime(inst, eff)
	inst:Destroy() -- mock Destroying은 동기 발화 - 실기기는 지연 배달(`H-291`)
	assert(cleanups == 1, "leaf death consumes the cleanup exactly once (onDestroying wiring)")

	-- (b) _assertBindable 훅 경로: fn 실행 중(_running) bind 시도는 커밋 전에 거부되고
	--     반쯤 묶인 핸들이 남지 않는다(`H-183`/`H-184`)
	local inst2 = Instance.new("Folder")
	q.Backend.nativeClaim(inst2)
	local src2 = q.Source(1)
	local sawGuard = false
	local obs2 = src2:Observer(function(_state: any, self: any)
		local ok = pcall(function()
			q.Backend.bindLifetime(inst2, self)
		end)
		if not ok then
			sawGuard = true
		end
	end)
	assert(sawGuard, "binding from inside fn is rejected by the pre-commit hook guard")
	assert(q.Backend.canExecute(obs2) == false, "the rejected bind left no half-bound state")
	q.Backend.bindLifetime(inst2, obs2) -- 정상 문맥에서는 그대로 묶인다
	assert(q.Backend.canExecute(obs2) == true, "clean bind after the rejected attempt")

	-- (c) 재바인드 캐치업: 묶이기 전 홀드된 emit이 bind 시 1회만 따라잡힌다(`H-159`)
	local inst3 = Instance.new("Folder")
	q.Backend.nativeClaim(inst3)
	local src3 = q.Source(1)
	local seen = 0
	local obs3 = src3:Observer(function()
		seen += 1
	end)
	assert(seen == 1, "install fire at creation")
	src3:Set(2)
	assert(seen == 1, "unbound emit is held, not delivered")
	q.Backend.bindLifetime(inst3, obs3)
	assert(seen == 2, "bind catches up the held change exactly once")
	src3:Set(3)
	assert(seen == 3, "bound emits flow normally")
	inst3:Destroy()
	print("PASS")
end

print()
print("=== 9. round14 Q154 — hold op 술어는 순수 술어: isClaimed·isHeld는 nil에 거짓(던지지 않음), isHeldBy는 아무도 쥐지 않은 값에 거짓(claim되지 않은 인스턴스·nil 포함) ===")
-- Contract: core/10 `q.Backend.isClaimed` ("순수 술어입니다 - 던지지 않고, 인스턴스가 아닌 값에도 거짓"),
-- extend/01 4 `isHeld` ("순수 술어입니다: 던지지 말고, `nil`에는 거짓") and `isHeldBy` ("`value`를 쥔 것이
-- 바로 이 `inst`인가 ... 순수 술어"). Mutants (E73): LR03 (isClaimed's nil gate -> a raise from Relate),
-- LR06 (isHeld's nil gate -> the same), LR08 (isHeldBy without `held ~= nil` - nil == nil read as "held by").
do
	local okClaimed, claimed = pcall(function()
		return q.Backend.isClaimed(nil)
	end)
	assert(okClaimed and claimed == false, "isClaimed(nil) is false, not a raise: " .. tostring(claimed))
	assert(q.Backend.isClaimed(5) == false and q.Backend.isClaimed({}) == false, "isClaimed of a non-Instance is false")
	local okHeld, held = pcall(function()
		return q.Backend.isHeld(nil)
	end)
	assert(okHeld and held == false, "isHeld(nil) is false, not a raise: " .. tostring(held))
	assert(q.Backend.isHeld({}) == false, "a value nobody holds is not held")

	local unclaimed = Instance.new("Folder") -- never nativeClaim'd under this provider
	local inst, other = Instance.new("Folder"), Instance.new("Folder")
	q.Backend.nativeClaim(inst)
	q.Backend.nativeClaim(other)
	local value = {}
	assert(q.Backend.isHeldBy(value, unclaimed) == false, "a value nobody holds vs an unclaimed Instance: false")
	assert(q.Backend.isHeldBy(value, inst) == false, "a value nobody holds vs a claimed Instance: false")
	local okBy, by = pcall(function()
		return q.Backend.isHeldBy(nil, inst) or q.Backend.isHeldBy(value, nil)
	end)
	assert(okBy and by == false, "isHeldBy with a nil on either side is false, not a raise: " .. tostring(by))
	q.Backend.bindLifetime(inst, value)
	assert(q.Backend.isHeld(value) and q.Backend.isHeldBy(value, inst), "bound: held, and by this Instance")
	assert(q.Backend.isHeldBy(value, other) == false and q.Backend.isHeldBy(value, unclaimed) == false, "…and by no other Instance")
	inst:Destroy()
	other:Destroy()
	print("PASS")
end

print()
print("=== 10. round14 Q154 — bindLifetime은 값을 인스턴스가 사는 동안 살린다(참조를 놓고 GC가 돌아도 발화); unbindLifetime은 그 자리에서 놓는다(isHeld·isHeldBy 거짓, 인스턴스가 살아 있어도 수거 가능) ===")
-- Contract: extend/01 4 `holdLifetime` ("`inst`가 사는 동안 `value`가 GC되지 않게") and `releaseLifetime`
-- ("홀더에서 `value`를 빼고 남긴 근거를 지웁니다"); core/10 `bindLifetime`/`unbindLifetime`. Mutants (E73):
-- LR10 (the holder never takes the value -> a bound Observer is collected and stops firing), LR12 (the
-- holder keeps it after unbind -> held until the Instance dies), LR13 (the value keeps its evidence
-- after unbind -> isHeldBy still true).
do
	local gcFull = (_G :: any).collectgarbage :: (string) -> ()
	local inst = Instance.new("Folder")
	q.Backend.nativeClaim(inst)
	local src = q.Source(0)
	local fired = 0
	do
		local observer = src:Observer(function()
			fired += 1
		end)
		q.Backend.bindLifetime(inst, observer)
	end -- the only reference left is the Instance's holder
	gcFull("collect")
	gcFull("collect")
	local before = fired
	src:Set(1)
	assert(fired == before + 1, "the bound Observer outlived its last reference and still runs: " .. (fired - before))

	local weak: { any } = setmetatable({}, { __mode = "v" }) :: any
	do
		local released = src:Observer(function() end)
		q.Backend.bindLifetime(inst, released)
		assert(q.Backend.isHeld(released) and q.Backend.isHeldBy(released, inst), "held by this Instance after the bind")
		q.Backend.unbindLifetime(released)
		assert(not q.Backend.isHeld(released) and not q.Backend.isHeldBy(released, inst), "neither held nor held-by after the unbind")
		assert(q.Backend.canBound(released), "free to be bound again")
		weak[1] = released
	end
	gcFull("collect")
	gcFull("collect")
	assert(weak[1] == nil, "an unbound value is collectible while the Instance lives")
	src:Set(2)
	assert(fired == before + 2, "the value still bound to the same Instance is untouched by the other's release")
	inst:Destroy()
	print("PASS")
end

print()
print("=== Backend.provider — QuadRoblox records its name and version for q:AssertProvider (2026-10-22) ===")
do
	local q = Quad.NewModule()
	assert(q.Backend.provider == nil, "a bare module has no provider record")
	q:UseProvider(QuadRoblox)
	local info = q.Backend.provider :: any
	assert(info and info.name == "quad-roblox" and info.version == q.Version, "name + this package's version")
	assert(table.isfrozen(info), "frozen")
	q:AssertProvider("quad-roblox", `{string.match(q.Version, "^%d+")}.*.*`) -- this major, whatever it is
	local ok, err = pcall(function()
		q:AssertProvider("quad-roblox", "9.*.*")
	end)
	assert(not ok and string.find(tostring(err), "Quad0289", 1, true), tostring(err))
	print("PASS")
end

print()
print("=== 2026-11-08 — one quad-roblox copy on two quad-base COPIES: each copy's q.Out takes its own Sources, refuses the other's, and blames the user's line ===")
do
	local QuadB = require("../../quad-base/src") -- a second quad-base copy (this spec's `Quad` is the installed one)
	assert(QuadB ~= Quad, "two distinct quad-base copies")
	local qa = Quad.NewModule():UseProvider(QuadRoblox)
	local qb = (QuadB :: any).NewModule():UseProvider(QuadRoblox)
	assert(not qa.isSource(qb.Source("x")), "brands are per copy")
	local okA = pcall(function() return qa.Out "TextBox" "Text" (qa.Source("x")) end)
	local okB, errB = pcall(function() return qb.Out "TextBox" "Text" (qb.Source("x")) end)
	assert(okA and okB, "each copy's Out takes its own Source: " .. tostring(errB))
	local errXLine = (debug.info(1, "l") :: any) + 1
	local okX, errX = pcall(function() return qb.Out "TextBox" "Text" (qa.Source("x")) end)
	assert(not okX and string.find(tostring(errX), "Quad0224", 1, true), "the other copy's Source is not a Source here")
	mock.assertBlamesUser(errX, SPEC_FILE, "second copy Out blame", errXLine)
	local errNLine = (debug.info(1, "l") :: any) + 1
	local okN, errN = pcall(function() return qb.OnChange "TextBox" "" (function() end) end)
	assert(not okN and string.find(tostring(errN), "Quad0221", 1, true), "second copy's OnChange checks too")
	mock.assertBlamesUser(errN, SPEC_FILE, "second copy OnChange blame", errNLine)
	assert(qb.Out == (QuadB :: any).NewModule():UseProvider(QuadRoblox).Out, "stages shared within a copy")
	print("PASS")
end

print("=== ALL PASS ===")
