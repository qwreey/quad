--[[
	LifetimeHandle 계약 - lifecycle-pattern 문서의 `bindLifetime`/`canBound`/
	`canExecute`/`unbindLifetime` 절 + mock 백엔드(`mock.luau` installLifetime).
	Observer/Effect의 `.Subscribed` 경로는 단위 3(Observer/Effect)에서 합류.
	Ref: H-97 lifecycle-pattern
]]

local Quad = require("../src")
local mock = require("./mock")

-- strict 모드에서 `collectgarbage`는 선언 안 된 전역 - 표준 luau CLI엔 있다(Roblox엔 없음)
local collectgarbage = (_G :: any).collectgarbage :: () -> ()
print(
	"=== 1. 미주입 스텁 — hold op 넷(holdLifetime/releaseLifetime/isHeld/isHeldBy, round11 Q59) + 조합 불가 엔진 op 다섯(onDestroying/isInst/nativeClaim/isClaimed/nativeFindChild, 2순회 H-373 + 2026-09-16) 전부 영어 메시지로 error, 호출부를 가리킴 ==="
)
do
	local fresh = Quad.NewModule()
	for _, name in
		{
			"holdLifetime",
			"releaseLifetime",
			"isHeld",
			"isHeldBy",
			"onDestroying",
			"isInst",
			"nativeClaim",
			"isClaimed",
			"nativeFindChild",
		}
	do
		local ok, err = pcall(function()
			return (fresh :: any).Backend[name]({}, {})
		end)
		assert(not ok, name .. " must error before a backend is installed")
		assert(string.find(tostring(err), name, 1, true) ~= nil, name .. ": message names the slot: " .. tostring(err))
		assert(
			string.find(tostring(err), "not available", 1, true) ~= nil,
			name .. ": message is English: " .. tostring(err)
		)
		-- level 2 = 이 파일(호출부)을 가리킨다, LifetimeHandle.luau가 아니라
		assert(
			string.find(tostring(err), "spec.lifetime.luau", 1, true) ~= nil,
			name .. ": error level must point at the caller: " .. tostring(err)
		)
	end
	print("PASS")
end

print()
print(
	"=== 1a. 생명주기 넷은 quad-base 것(round11 Q59, 2026-09-18) — 백엔드 없이도 함수이고, 부르면 hold op 스텁에 닿아 그 op 이름으로 error, blame은 호출부 ==="
)
do
	local fresh = Quad.NewModule()
	for _, pair in
		{
			{ "bindLifetime", "isHeld" },
			{ "unbindLifetime", "releaseLifetime" },
			{ "canBound", "isHeld" },
			{ "canExecute", "isHeld" },
		}
	do
		local name, stub = pair[1], pair[2]
		assert(type((fresh :: any).Backend[name]) == "function", name .. " is installed by quad-base itself")
		local ok, err = pcall(function()
			return (fresh :: any).Backend[name]({}, {})
		end)
		assert(
			not ok and string.find(tostring(err), stub .. " is not available", 1, true) ~= nil,
			name .. " reaches the " .. stub .. " stub: " .. tostring(err)
		)
		assert(
			string.find(tostring(err), "spec.lifetime.luau", 1, true) ~= nil,
			name .. ": blame is the caller: " .. tostring(err)
		)
	end
	print("PASS")
end

print()
print(
	"=== 1b. 스텁의 에러 깊이 — 아홉 전부 errorBefore(최외곽): 태그된 래퍼(핸들러 프레임 상당)를 타넘어 그 호출자를 blame (H-348, 3순회 H-378로 복원) ==="
)
do
	local fresh = Quad.NewModule()
	local QuadTypes = require("../luau_packages/quad_types")
	-- a SURFACE-tagged wrapper stands in for a public method / handler frame
	local lineUser = 0
	local function viaSurface(name: string)
		return (fresh :: any).Backend[name]({}, {})
	end
	fresh.errorNamespace.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, viaSurface)
	local function user(name: string)
		lineUser = (debug.info(1, "l") :: number) + 1
		return viaSurface(name)
	end
	for _, name in
		{
			"holdLifetime",
			"releaseLifetime",
			"isHeld",
			"isHeldBy",
			"onDestroying",
			"isInst",
			"nativeClaim",
			"isClaimed",
			"nativeFindChild",
		}
	do
		local ok, err = pcall(user, name)
		assert(not ok, name .. " stub errors")
		assert(
			string.find(tostring(err), `spec.lifetime.luau:{lineUser}:`, 1, true) ~= nil,
			name .. ": outermost — blames past the surface frame: " .. tostring(err)
		)
	end
	-- The in-tree pattern: quad internals call `canBound`/`isInst`
	-- from inside public methods - the blame must be the user's line, not
	-- Observer.luau / Slot/Elements.luau (a stub tagged SURFACE would make "nearest" = that internal line)
	-- Ref: H-378
	local errOLine = 0
	local okO, errO = pcall(function()
		errOLine = (debug.info(1, "l") :: any) + 1
		fresh.Source(1):Observer(function() end):Subscribe()
	end)
	assert(
		not okO and string.find(tostring(errO), "isHeld is not available", 1, true) ~= nil,
		"Subscribe reaches the isHeld stub through base's canBound: " .. tostring(errO)
	)
	mock.assertBlamesUser(errO, "spec.lifetime.luau", "isHeld via Observer:Subscribe blames the user", errOLine)
	local errSLine = 0
	local okS, errS = pcall(function()
		errSLine = (debug.info(1, "l") :: any) + 1
		fresh.Slot():Add(mock.Instance.new("Frame"))
	end)
	assert(
		not okS and string.find(tostring(errS), "isInst is not available", 1, true) ~= nil,
		"Slot:Add reaches the isInst stub: " .. tostring(errS)
	)
	-- The six native* ops carry the same loud stub, not plain nil
	-- Ref: 2026-09-08 H-501 Q6
	for _, name in { "nativeInsert", "nativeExtract", "nativeRemove", "nativeMove", "nativeSwap", "nativeDispose" } do
		local okN, errN = pcall(function()
			(fresh :: any).Backend[name](nil, 0, {})
		end)
		assert(
			not okN and string.find(tostring(errN), name .. " is not available", 1, true) ~= nil,
			name .. " stub: " .. tostring(errN)
		)
	end
	mock.assertBlamesUser(errS, "spec.lifetime.luau", "isInst via Slot:Add blames the user", errSLine)
	print("PASS")
end

local quad = Quad.NewModule()
mock.installLifetime(quad)
local Instance = mock.Instance

print()
print("=== 2. 주입 후 — bind 전엔 canBound/‖canExecute, bind 후엔 반대 ===")
do
	local inst = Instance.new("Frame")
	local value = {}
	assert(
		quad.Backend.canBound(value) == true and quad.Backend.canExecute(value) == false,
		"unbound value: may bind, may not execute"
	)
	quad.Backend.bindLifetime(inst, value)
	assert(
		quad.Backend.canBound(value) == false and quad.Backend.canExecute(value) == true,
		"bound value: may not bind again, may execute"
	)
	print("PASS")
end

print()
print("=== 3. Destroy → canExecute false / canBound true (gcconn.Connected 전환) ===")
do
	local inst = Instance.new("Frame")
	local value = {}
	quad.Backend.bindLifetime(inst, value)
	inst:Destroy()
	assert(quad.Backend.canExecute(value) == false, "after Destroy the value may not execute")
	assert(quad.Backend.canBound(value) == true, "after Destroy the value may be bound again")
	print("PASS")
end

print()
print("=== 4. 이중 바인딩 게이트 — `if not canBound(v) then error(...)` 모양, level 2 ===")
do
	local a, b = Instance.new("Frame"), Instance.new("Frame")
	local value = {}
	quad.Backend.bindLifetime(a, value)
	local ok, err = pcall(function()
		quad.Backend.bindLifetime(b, value)
	end)
	assert(not ok, "binding an already-bound value must error")
	assert(string.find(tostring(err), "already bound", 1, true) ~= nil, "message: " .. tostring(err))
	assert(
		string.find(tostring(err), "spec.lifetime.luau", 1, true) ~= nil,
		"blames the caller (errorBefore, H-272): " .. tostring(err)
	)
	assert(
		string.find(tostring(err), "another Instance", 1, true) ~= nil,
		"bound to a: b is another Instance: " .. tostring(err)
	)
	-- 같은 inst에 다시 묶는 것도 이중 바인딩 - 메시지는 "this Instance"
	-- Ref: H-395
	local okSame, errSame = pcall(function()
		quad.Backend.bindLifetime(a, value)
	end)
	assert(
		not okSame and string.find(tostring(errSame), "this Instance", 1, true) ~= nil,
		"same inst twice names THIS Instance, not another: " .. tostring(errSame)
	)
	local ok2 = pcall(function()
		quad.Backend.bindLifetime(a, value)
	end)
	assert(not ok2, "rebinding to the same inst is also a double bind")
	print("PASS")
end

print()
print("=== 5. unbindLifetime — 특정 값 하나만 조기 해제, inst는 그대로 ===")
do
	local inst = Instance.new("Frame")
	local x, y = {}, {}
	quad.Backend.bindLifetime(inst, x)
	quad.Backend.bindLifetime(inst, y)
	quad.Backend.unbindLifetime(x)
	assert(quad.Backend.canExecute(x) == false and quad.Backend.canBound(x) == true, "x is released")
	assert(quad.Backend.canExecute(y) == true, "y is untouched")
	quad.Backend.unbindLifetime(x) -- 안 걸려있던 값에 불러도 안전한 no-op
	quad.Backend.unbindLifetime({})
	quad.Backend.bindLifetime(inst, x) -- 해제됐으니 다시 묶을 수 있음
	assert(quad.Backend.canExecute(x) == true, "x can be rebound after release")
	print("PASS")
end

print()
print(
	"=== 6. gchold — inst가 사는 동안 value 생존 보장(계약 1), inst가 죽고 놓이면 같이 회수 ==="
)
do
	local inst = Instance.new("Frame")
	local weak = setmetatable({}, { __mode = "v" })
	do
		local value = {}
		quad.Backend.bindLifetime(inst, value)
		weak[1] = value
	end
	collectgarbage()
	collectgarbage()
	assert(weak[1] ~= nil, "bound value must survive while inst lives (gchold strong ref)")

	inst:Destroy()
	inst = nil :: any
	collectgarbage()
	collectgarbage()
	assert(weak[1] == nil, "after Destroy + dropping inst, the value is collectable")
	print("PASS")
end

print()
print("=== 6b. 이미 Destroy된 inst에 bind — GC 여부와 무관하게 죽은 상태로 시작 (H-171) ===")
do
	local inst = Instance.new("Frame")
	quad.Backend.bindLifetime(inst, {})
	inst:Destroy()
	local a = {}
	quad.Backend.bindLifetime(inst, a)
	assert(quad.Backend.canExecute(a) == false, "bound onto a destroyed inst: dead immediately (no GC yet)")
	collectgarbage()
	collectgarbage()
	local b = {}
	quad.Backend.bindLifetime(inst, b)
	assert(quad.Backend.canExecute(b) == false, "bound onto a destroyed inst after GC: still dead")
	print("PASS")
end

print()
print("=== 6c. 조상 Destroy — 자손에 묶인 값도 같이 죽는다 (H-172) ===")
do
	local root = Instance.new("Frame")
	local child = Instance.new("Frame")
	child.Parent = root
	local v = {}
	quad.Backend.bindLifetime(child, v)
	local parentChanges = 0
	child:GetPropertyChangedSignal("Parent"):Connect(function()
		parentChanges += 1
	end)
	root:Destroy()
	assert(child.Parent == nil, "descendant is detached")
	assert(quad.Backend.canExecute(v) == false, "value bound to a descendant dies with the ancestor")
	assert(parentChanges == 1, "Parent change is observable before connections are cut")
	root:Destroy() -- 두 번째는 no-op
	print("PASS")
end

print()
print("=== 7. 첫 인자는 mock Instance여야 함 ===")
do
	local ok, err = pcall(function()
		quad.Backend.bindLifetime({}, {})
	end)
	assert(
		not ok and string.find(tostring(err), "not a mock instance", 1, true) ~= nil,
		"non-instance first arg: " .. tostring(err)
	)
	print("PASS")
end

print()
print("=== 8. installLifetime은 quad 인스턴스별 — 다른 New()엔 안 퍼짐, 두 번 불러도 무시 ===")
do
	local other = Quad.NewModule()
	local ok = pcall(function()
		other.Backend.canBound({})
	end)
	assert(not ok, "another Quad instance still has the stubs")
	local before = quad.Backend.bindLifetime
	mock.installLifetime(quad)
	assert(quad.Backend.bindLifetime == before, "second install is ignored")
	print("PASS")
end

print()
print(
	"=== 9. mock 프로바이더도 nativeClaim/nativeFindChild를 심는다 — 실 프로바이더와 같은 형태 (2순회 H-374, H-305 (d′)) ==="
)
do
	-- `Instance.new` is born claimed in the mock (stands in for a Declaration-made one) -
	-- what `nativeClaim`/`Claim` adopt is `Instance.foreign`
	-- Ref: Q64 round11
	local root = Instance.foreign("Frame")
	local child = Instance.foreign("TextLabel")
	child.Name = "Title"
	child.Parent = root
	assert(
		quad.Backend.nativeFindChild(root, "Title") == child and quad.Backend.nativeFindChild(root, "Nope") == nil,
		"nativeFindChild = FindFirstChild"
	)
	quad.Backend.nativeClaim(root)
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		quad.Backend.nativeClaim(root)
	end)
	assert(
		not ok and string.find(tostring(err), "already claimed", 1, true) ~= nil,
		"double claim is the real provider's contract (§7-10): " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.lifetime.luau", "nativeClaim blame", errLine)
	-- Claim itself runs under the mock backend - resolve -> nativeClaim -> nativeFindChild -> drive
	-- (a fresh tree: `root` above is already claimed, and Claim claims first)
	local root2 = Instance.foreign("Frame")
	local child2 = Instance.foreign("TextLabel")
	child2.Name = "Title"
	child2.Parent = root2
	-- (mock has no Property/InstanceChild handlers, so a root-only descriptor:
	-- the claim itself is the observation - child resolution is `spec.claim`'s)
	local M = quad.Raw.Mapper
	local out = quad.Claim(root2, M("Frame")(quad.MapperRoot)({}))
	assert(out == root2, "Claim returns the root")
	local okC = pcall(function()
		quad.Backend.nativeClaim(root2)
	end)
	assert(not okC, "Claim claimed the root through the mock's nativeClaim")
	-- A non-Instance first argument is refused at the surface
	-- Ref: H-418 G-06 external review
	local errNLine = 0
	local okN, errN = pcall(function()
		errNLine = (debug.info(1, "l") :: any) + 1
		quad.Claim(nil, M("Frame")(quad.MapperRoot)({}))
	end)
	assert(
		not okN and string.find(tostring(errN), "first argument must be an Instance", 1, true) ~= nil,
		"Claim(nil) is a surface error: " .. tostring(errN)
	)
	mock.assertBlamesUser(errN, "spec.lifetime.luau", "Claim(nil) blame", errNLine)
	-- Non-table props are refused BEFORE nativeClaim - a fixed retry still works
	-- Ref: H-425
	local root3 = Instance.foreign("Frame")
	local okP, errP = pcall(function()
		quad.Claim(root3, M("Frame")(quad.MapperRoot)("oops" :: any))
	end)
	assert(
		not okP and string.find(tostring(errP), "props must be a table", 1, true) ~= nil,
		"string props refused: " .. tostring(errP)
	)
	assert(
		quad.Claim(root3, M("Frame")(quad.MapperRoot)({})) == root3,
		"the root was not claimed by the failed call — retry succeeds"
	)
	-- The descriptor is consumed AFTER nativeClaim - a nativeClaim raise
	-- (already claimed) leaves the same descriptor reusable, so the retry shows the real cause
	-- Ref: H-471 explore A
	local root4 = Instance.new("Frame")
	quad.Backend.bindLifetime(root4, {}) -- Instance.new is claimed at birth; this only sets up gchold
	local desc4 = M("Frame")(quad.MapperRoot)({})
	local okR, errR = pcall(function()
		quad.Claim(root4, desc4)
	end)
	assert(
		not okR and string.find(tostring(errR), "already claimed", 1, true) ~= nil,
		"first: real cause: " .. tostring(errR)
	)
	local okR2, errR2 = pcall(function()
		quad.Claim(root4, desc4)
	end)
	assert(
		not okR2
			and string.find(tostring(errR2), "already claimed", 1, true) ~= nil
			and string.find(tostring(errR2), "already used", 1, true) == nil,
		"retry: same real cause, not 'already used': " .. tostring(errR2)
	)
	-- Ref: Q89
	-- Checks inside a `q.Claim` call made from a callback blame THAT line (nearest),
	-- not the `:Set` that woke the callback - an argument check and a pass-1 check
	for _, which in { "arg", "pass1" } do
		local trigger = quad.Source(0)
		local lineClaim = 0
		local o = trigger:Observer(function()
			if trigger:Get() == 0 then
				return
			end
			if which == "arg" then
				lineClaim = (debug.info(1, "l") :: number) + 1
				quad.Claim(nil, M("Frame")(quad.MapperRoot)({}))
			else
				lineClaim = (debug.info(1, "l") :: number) + 1
				quad.Claim(Instance.foreign("Frame"), M("Frame")(quad.MapperRoot)("oops" :: any))
			end
		end)
		o:Subscribe()
		local okQ, errQ = pcall(function()
			trigger:Set(1)
		end)
		assert(
			not okQ and string.find(tostring(errQ), if which == "arg" then "Quad0033" else "Quad0030", 1, true) ~= nil,
			which .. " gate fired: " .. tostring(errQ)
		)
		assert(
			string.find(tostring(errQ), `spec.lifetime.luau:{lineClaim}:`, 1, true) ~= nil,
			which .. ": Claim inside a callback blames its own line, not the :Set: " .. tostring(errQ)
		)
	end
	print("PASS")
end

print(
	"=== 10. round3 H-444 (외부 리뷰 G-14) — nil 인자: unbindLifetime(nil)은 표면 에러(H-474, Q31 — H-444의 no-op 역전), canExecute(nil) false, canBound(nil) true, bindLifetime(nil, v)는 표면 에러 ==="
)
do
	local q = mock.newQuad()
	local errULine = (debug.info(1, "l") :: any) + 2
	local okU, errU = pcall(function()
		q.Backend.unbindLifetime(nil)
	end)
	assert(
		not okU and string.find(tostring(errU), "unbindLifetime: value must not be nil", 1, true) ~= nil,
		"unbind(nil) errors: " .. tostring(errU)
	)
	mock.assertBlamesUser(errU, "spec.lifetime.luau", "unbind(nil) blame", errULine)
	local okD, errD = pcall(function()
		q.dispose(nil)
	end)
	assert(
		not okD and string.find(tostring(errD), "dispose: value must not be nil", 1, true) ~= nil,
		"dispose(nil) errors: " .. tostring(errD)
	)
	assert(q.Backend.canExecute(nil) == false and q.Backend.canBound(nil) == true, "nil is simply unbound")
	local ok, err = pcall(function()
		q.Backend.bindLifetime(nil, q.Source(1))
	end)
	assert(
		not ok and string.find(tostring(err), "inst must not be nil", 1, true) ~= nil,
		"surface error, not a VM one: " .. tostring(err)
	)
	-- The fourth nil door - pins bindLifetime(inst, nil) dying at `gchold[nil]`
	-- Ref: H-447 round3
	local frame = mock.Instance.new("Frame")
	q.Dispatch.drive(frame, {})
	local okV, errV = pcall(function()
		q.Backend.bindLifetime(frame, nil)
	end)
	assert(
		not okV and string.find(tostring(errV), "value must not be nil", 1, true) ~= nil,
		"nil value: " .. tostring(errV)
	)
	print("PASS")
end

print(
	"=== round13 Q94 (a) (2026-10-01) — bindLifetime/unbindLifetime는 원시값(숫자·문자열·불리언·NaN·buffer·thread)을 거부(Quad0265, 사용자 줄 blame); 테이블·함수는 그대로 ==="
)
do
	local q = mock.newQuad()
	local inst = mock.Instance.new("Frame")
	local prims: { [string]: any } =
		{ one = 1, str = "label", bool = false, nan = 0 / 0, thread = coroutine.create(function() end) }
	for label, v in prims do
		local errLine = 0
		local ok, err = pcall(function()
			errLine = (debug.info(1, "l") :: any) + 1
			q.Backend.bindLifetime(inst, v)
		end)
		assert(
			not ok
				and string.find(
						tostring(err),
						"Quad0265 bindLifetime: value must be a table, function or userdata",
						1,
						true
					)
					~= nil,
			label .. " bind: " .. tostring(err)
		)
		mock.assertBlamesUser(err, "spec.lifetime.luau", label .. " bind blame", errLine)
		local err2Line = 0
		local ok2, err2 = pcall(function()
			err2Line = (debug.info(1, "l") :: any) + 1
			q.Backend.unbindLifetime(v)
		end)
		assert(
			not ok2 and string.find(tostring(err2), "Quad0265 unbindLifetime:", 1, true) ~= nil,
			label .. " unbind: " .. tostring(err2)
		)
		mock.assertBlamesUser(err2, "spec.lifetime.luau", label .. " unbind blame", err2Line)
	end
	-- nothing was held: the two unrelated "label" binds no longer collide, isHeld stays false
	assert(not q.Backend.isHeld(1) and not q.Backend.isHeld("label"), "no primitive held")
	-- identity values still bind and release
	local t, f = {}, function() end
	q.Backend.bindLifetime(inst, t)
	q.Backend.bindLifetime(inst, f)
	assert(q.Backend.isHeld(t) and q.Backend.isHeld(f), "table/function bound")
	q.Backend.unbindLifetime(t)
	q.Backend.unbindLifetime(f)
	assert(not q.Backend.isHeld(t) and not q.Backend.isHeld(f), "and released")
	print("PASS")
end

print()
print(
	"=== 2026-10-01 BindableBrand — bindLifetime/unbindLifetime know no type: the hooks come through the internal brand (backlog/bindable-brand-publication.md) ==="
)
do
	-- (a) unbindLifetime runs Effect's `_beforeUnbind`: the Destroying connection goes, so the OLD host's
	--     death consumes nothing (no other spec pinned this arm - dropping it left every spec green)
	local inst = Instance.new("Frame")
	local s = quad.Source(0)
	local log: { string } = {}
	local e = quad.Effect(function()
		table.insert(log, "run")
		return function()
			table.insert(log, "clean")
		end
	end, s)
	quad.Backend.bindLifetime(inst, e)
	assert((e :: any)._destroyConn ~= nil, "bind hooked Destroying (_afterBind)")
	quad.Backend.unbindLifetime(e)
	assert((e :: any)._destroyConn == nil, "unbind dropped the connection (_beforeUnbind)")
	inst:Destroy()
	assert(table.concat(log, ",") == "run", "the old host's death consumed nothing: " .. table.concat(log, ","))
	-- (b) a brandless table carrying the hook names is NOT asked (no duck typing on the private
	--     `_assertBindable` name): pure GC relation
	-- Ref: H-229
	local inst2 = Instance.new("Frame")
	local called = 0
	local plain = {
		_assertBindable = function()
			called += 1
			error("must not be asked")
		end,
		_afterBind = function()
			called += 1
		end,
		_beforeUnbind = function()
			called += 1
		end,
	}
	quad.Backend.bindLifetime(inst2, plain)
	assert(quad.Backend.isHeld(plain), "bound as a plain value")
	quad.Backend.unbindLifetime(plain)
	assert(called == 0 and not quad.Backend.isHeld(plain), "no hook ran: " .. called)
	-- (c) the `Subscribed` data arm is brand-gated: a brandless table with the field is not alive
	local fake = { Subscribed = true }
	assert(
		quad.Backend.canBound(fake) and not quad.Backend.canExecute(fake),
		"a brandless `Subscribed` is not the global path"
	)
	print("PASS")
end

print()
print("=== ALL PASS ===")
