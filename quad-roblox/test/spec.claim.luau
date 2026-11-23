--[[
	M5 단위 4) 계약 -`Claim` + `D.Mapper`(정본: `claim-plan.md` 2~7 -
	DFS 해석, bottom-up drive, 배열 슬롯 교체, 1회용 디스크립터, 이중 claim
	error, 루트 센티널, New 자식 혼입). CLI 실주행은 mock 트리 위 -
	`nativeFindChild`(실물 op, `inst:FindFirstChild`)가 mock에도 그대로
	먹는다(덕 타이핑). 주입면은 spec.handlers와 동일 셋.
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local installProperty = require("../src/Handlers/Property")
-- 문자열 키는 Event 리플렉션도 지난다
-- Ref: M10
local installEvent = require("../src/Handlers/Event")
local mock = require("../../quad-base/test/mock")
local Instance = mock.Instance

local W = { Write = "" }
local REFLECTED: { [string]: { any } } = {
	Frame = { { Name = "Name", Permits = W }, { Name = "BackgroundTransparency", Permits = W } },
	TextLabel = { { Name = "Name", Permits = W }, { Name = "Text", Permits = W } },
}
local gameShim = mock.gameShim(REFLECTED)

local q: any = Quad.NewModule():UseProvider(QuadRoblox);
(getfenv(installProperty) :: any).game = gameShim;
(getfenv(installEvent) :: any).game = gameShim;
(getfenv(q.Elem) :: any).Instance = { new = mock.Instance.new }
q.Backend.isInst = mock.isMockInstance

-- "이미 있는 트리" - Studio/Clone 사본의 mock 대역
local function makeTemplate()
	local root = Instance.new("Frame")
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Parent = root
	local list = Instance.new("Frame")
	list.Name = "List"
	list.Parent = root
	local inner = Instance.new("TextLabel")
	inner.Name = "Inner"
	inner.Parent = list
	return root, title, list, inner
end

print("=== 1. 기본 Claim — 소유 + 매핑 자식 props 적용 + 배열 슬롯 교체·부기 ===")
do
	local root, title = makeTemplate()
	local out = q.Claim(
		root,
		q.Mapper "Frame"(q.MapperRoot)({
			q.Mapper "TextLabel"("Title")({ Text = "Hello" }),
			BackgroundTransparency = 0.25,
		})
	)
	assert(out == root, "Claim returns the same inst (<T> passthrough)")
	assert(title.Text == "Hello", "mapped child got its props driven")
	assert(root.BackgroundTransparency == 0.25, "root props driven too")
	-- 소유 실증: 재claim은 nativeClaim의 셋업-유무 판정으로 error(7-10)
	local ok = pcall(function()
		q.Backend.nativeClaim(root)
	end)
	assert(not ok, "root is now quad-owned (double claim errors)")
	local ok2 = pcall(function()
		q.Backend.nativeClaim(title)
	end)
	assert(not ok2, "resolved children are claimed as well")
	-- 배기 부기: 매핑 자식이 정적 자식으로 부기됨(위치 2의 오프셋 = 자리 1 길이)
	assert(q.Bookkeeping.getOffsetAt(root, 2) == 1, "resolved child registered length 1 via InstanceChildHandler")
	print("PASS")
end

print()
print("=== 2. 중첩 매핑 — DFS bottom-up, 안쪽 먼저 drive ===")
do
	local root, _, list, inner = makeTemplate()
	q.Claim(
		root,
		q.Mapper "Frame"(q.MapperRoot)({
			q.Mapper "Frame"("List")({
				q.Mapper "TextLabel"("Inner")({ Text = "deep" }),
			}),
		})
	)
	assert(inner.Text == "deep", "nested mapped child driven")
	local ok = pcall(function()
		q.Backend.nativeClaim(list)
	end)
	assert(not ok, "intermediate mapped inst claimed")
	print("PASS")
end

print()
print("=== 3. 1회용 디스크립터 — 재사용은 error(PreRef _fired 관용구) ===")
do
	local rootA = select(1, makeTemplate())
	local rootB = select(1, makeTemplate())
	local desc = q.Mapper "Frame"(q.MapperRoot)({})
	q.Claim(rootA, desc)
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Claim(rootB, desc)
	end)
	assert(not ok and string.find(tostring(err), "one%-shot") ~= nil, "descriptor reuse must error: " .. tostring(err))
	mock.assertBlamesUser(err, "spec.claim.luau", "reuse", errLine)
	print("PASS")
end

print()
print("=== 4. 인자 검증 — 디스크립터가 아니면 즉시 error ===")
do
	local root = select(1, makeTemplate())
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Claim(root, { not_a_descriptor = true })
	end)
	assert(not ok, "non-descriptor must be rejected")
	mock.assertBlamesUser(err, "spec.claim.luau", "bad desc", errLine)
	print("PASS")
end

print()
print("=== 5. New 자식 혼입(§7-3) — 매핑과 생성이 한 배열에 ===")
do
	local root, title = makeTemplate()
	local made = q.Elem "TextLabel"({ Text = "fresh" })
	q.Claim(
		root,
		q.Mapper "Frame"(q.MapperRoot)({
			q.Mapper "TextLabel"("Title")({ Text = "mapped" }),
			made,
		})
	)
	assert(title.Text == "mapped" and made.Parent == root, "mapped + freshly-made children coexist")
	assert(q.Bookkeeping.getOffsetAt(root, 3) == 2, "both positions bookkept (lengths 1+1)")

	-- None 채움(관용구) 뒤의 디스크립터도 해석된다 - drive 동형 순회
	-- Ref: H-304
	local root2, title2 = makeTemplate()
	q.Claim(
		root2,
		q.Mapper "Frame"(q.MapperRoot)({
			q.None, -- 조건부 자리의 관용구(`or None`)
			q.Mapper "TextLabel"("Title")({ Text = "after-none" }),
		})
	)
	assert(title2.Text == "after-none", "descriptor after a None filler is still resolved (H-304)")
	print("PASS")
end

print()
print("=== 6. 반응형 — claim된 트리에서 store-bind가 그대로 돈다 ===")
do
	local root, title = makeTemplate()
	local src = q.Source("a")
	q.Claim(
		root,
		q.Mapper "Frame"(q.MapperRoot)({
			q.Mapper "TextLabel"("Title")({ Text = src }),
		})
	)
	assert(title.Text == "a", "reactive prop drove on claim")
	src:Set("b")
	assert(title.Text == "b", "re-emission reaches the claimed tree (owned like a New-made one)")
	print("PASS")
end

print()
print(
	"=== 7. 탐사자 승격 — New 배열의 디스크립터 no-match / Claim 표면 이중 claim / 깊이 2 반응형+혼입 ==="
)
do
	-- 2 load-bearing: New children엔 MapperDescriptor가 오면 안 되고, 오면 no-match
	local ok, err = pcall(function()
		q.Elem "Frame"({ q.Mapper "TextLabel"("X")({}) })
	end)
	assert(
		not ok and string.find(tostring(err), "no handler matched", 1, true) ~= nil,
		"descriptor in New children must hit no-match: " .. tostring(err)
	)
	assert(
		string.find(tostring(err), "brand: MapperDescriptor", 1, true) ~= nil,
		"`H-346`: the no-match names the brand: " .. tostring(err)
	)

	-- Claim 표면 경유의 이중 claim(New-made inst)
	local made = q.Elem "Frame"({})
	local err2Line = 0
	local ok2, err2 = pcall(function()
		err2Line = (debug.info(1, "l") :: any) + 1
		q.Claim(made, q.Mapper "Frame"(q.MapperRoot)({}))
	end)
	assert(
		not ok2 and string.find(tostring(err2), "already claimed", 1, true) ~= nil,
		"claiming a New-made inst errors through the Claim surface"
	)
	mock.assertBlamesUser(err2, "spec.claim.luau", "double claim via Claim", err2Line)

	-- 깊이 2 매핑 자식의 반응형 + New 혼입 동시(탐사 스파이크 A 승격)
	local root, _, list, inner = makeTemplate()
	local src = q.Source("d2")
	local made2 = q.Elem "TextLabel"({ Text = "mixed" })
	q.Claim(
		root,
		q.Mapper "Frame"(q.MapperRoot)({
			q.Mapper "Frame"("List")({
				q.Mapper "TextLabel"("Inner")({ Text = src }),
				made2,
			}),
		})
	)
	assert(inner.Text == "d2" and made2.Parent == list, "depth-2 reactive + New mix drove")
	src:Set("d2b")
	assert(inner.Text == "d2b", "depth-2 re-emission reaches the claimed subtree")
	assert(q.Bookkeeping.getOffsetAt(list, 3) == 2, "mapped(1) + made(1) bookkept at depth 2")
	print("PASS")
end

print()
print(
	"=== 8. Modifier 혼입(M7 단위 ②) — 루트·매핑 자식 props의 Modifier가 drive 안 flatten으로 소진된다 ==="
)
do
	local root, title = makeTemplate()
	local src = q.Source(0.75)
	q.Claim(
		root,
		q.Mapper "Frame"(q.MapperRoot)({
			q.Raw.Modifier():BackgroundTransparency(src),
			q.Mapper "TextLabel"("Title")({ q.Raw.Modifier():Text("from mod"):Name("FromMod"), Name = "Inline" }),
		})
	)
	assert(root.BackgroundTransparency == 0.75, "root modifier field driven (State unwrapped)")
	assert(title.Text == "from mod" and title.Name == "Inline", "child modifier fields driven; inline key wins")
	src:Set(0.5)
	assert(root.BackgroundTransparency == 0.5, "reactive field stays live through the Claim path")
	assert(
		q.Bookkeeping.getOffsetAt(root, 2) == 0,
		"consumed modifier slot contributes 0 (mapped child sits at position 2 → offset counts slot 1 only)"
	)
	print("PASS")
end

print()
print()
print("=== 9. 없는 키 — leaf 모듈 크래시 대신 Claim 메시지(hunt C F7, H-418/H-442/H-504 부류) ===")
do
	local root = makeTemplate()
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		return q.Claim(root, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"("Nope")({ Text = "x" }) }))
	end)
	assert(
		not ok and string.find(tostring(err), "Claim: no child matched key Nope", 1, true) ~= nil,
		"missing key names the key: " .. tostring(err)
	)
	assert(string.find(tostring(err), "LifetimeHandle", 1, true) == nil, "no leaf module in the message")
	mock.assertBlamesUser(err, "spec.claim.luau", "missing-key error blames the Claim line", errLine)
	print("PASS")
end

print()
print(
	"=== 10. 루트 디스크립터의 문자열 키·자식 자리의 q.MapperRoot — claim-plan §7-1대로 런타임 가드 없음(debug 검사만), 자식 M.Root는 '부재' 메시지(round10 G-4·G-5 축소) ==="
)
do
	local root = makeTemplate()
	local out = q.Claim(root, q.Mapper "Frame"("Title")({ Name = "x" })) -- the root key is ignored (debug prints a note)
	assert(out == root and root.Name == "x", "root-key form claims the root itself, as before")
	local root2 = makeTemplate()
	local ok2, err2 = pcall(function()
		return q.Claim(root2, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"(q.MapperRoot)({}) }))
	end)
	assert(
		not ok2 and string.find(tostring(err2), "Claim: no child matched key", 1, true) ~= nil,
		"q.MapperRoot as a child key: the mock finds nothing → absence message: " .. tostring(err2)
	)
	print("PASS")
end

print()
print(
	"=== 11. round10 Q49 (a) (2026-09-17) — 이름은 맞고 클래스가 다른 자식은 '부재'로 거부(엔진 IsA / mock ClassName); 맞는 클래스는 그대로 ==="
)
do
	local root, title = makeTemplate() -- Title is a TextLabel
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		return q.Claim(root, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "ImageLabel"("Title")({ Name = "x" }) }))
	end)
	assert(
		not ok
			and string.find(tostring(err), "Claim: no child matched key Title", 1, true) ~= nil
			and string.find(tostring(err), "must also be a ImageLabel", 1, true) ~= nil,
		"class mismatch is a fail-fast absence: " .. tostring(err)
	)
	assert(title.Name == "Title", "nothing was applied to the wrong-class child")
	mock.assertBlamesUser(err, "spec.claim.luau", "class-mismatch error blames the Claim line", errLine)
	local root2, title2 = makeTemplate()
	q.Claim(root2, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"("Title")({ Name = "ok" }) }))
	assert(title2.Name == "ok", "matching class still resolves")
	print("PASS")
end

print()
print(
	"=== 12. round11 H-539 (2026-09-17) — 해석은 두 패스: 자식 부재/클래스 불일치/재사용은 아무것도 claim하기 전에 던지고, 고친 재시도가 그대로 통한다 ==="
)
do
	local root, title = makeTemplate()
	local ok, err = pcall(function()
		return q.Claim(
			root,
			q.Mapper "Frame"(q.MapperRoot)({
				q.Mapper "TextLabel"("Title")({ Name = "t" }),
				q.Mapper "Frame"("Wrong")({}),
			})
		)
	end)
	assert(
		not ok and string.find(tostring(err), "Claim: no child matched key Wrong", 1, true) ~= nil,
		"the real cause: " .. tostring(err)
	)
	assert(title.Name == "Title", "nothing was driven")
	-- fixed retry on the SAME root: `nativeClaim` (mock: gchold presence, same as the real provider) would
	-- say "already claimed" if root or the earlier sibling had been claimed by the failed call
	local out = q.Claim(root, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"("Title")({ Name = "t" }) }))
	assert(
		out == root and title.Name == "t",
		"a fixed retry claims and drives normally (nothing was claimed by the failed call)"
	)
	-- the same descriptor object at two slots of one tree: rejected before any claim
	local root2, title2 = makeTemplate()
	local d = q.Mapper "TextLabel"("Title")({ Name = "x" })
	local ok2, err2 = pcall(function()
		return q.Claim(root2, q.Mapper "Frame"(q.MapperRoot)({ d, d }))
	end)
	assert(
		not ok2 and string.find(tostring(err2), "already used", 1, true) ~= nil,
		"same descriptor twice: " .. tostring(err2)
	)
	local out2 = q.Claim(root2, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"("Title")({ Name = "y" }) }))
	assert(out2 == root2 and title2.Name == "y", "still nothing was claimed by the rejected call")
	print("PASS")
end

print()
print(
	"=== 13. round11 H-551 (2026-09-17) — 이미 claim된 루트는 첫 mutation에서 던져 자식을 건드리지 않는다; 서로 다른 디스크립터가 같은 자식으로 해석되면 1패스에서 거부 ==="
)
do
	local root, title = makeTemplate()
	q.Backend.nativeClaim(root) -- someone owns the root already
	local ok, err = pcall(function()
		return q.Claim(root, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"("Title")({ Name = "t" }) }))
	end)
	assert(not ok and string.find(tostring(err), "already claimed", 1, true) ~= nil, tostring(err))
	assert(title.Name == "Title", "the child was neither driven …")
	q.Claim(title, q.Mapper "TextLabel"(q.MapperRoot)({ Name = "u" })) -- ... nor claimed: a direct Claim on it still works
	assert(title.Name == "u")
	local root2, title2 = makeTemplate()
	local ok2, err2 = pcall(function()
		return q.Claim(
			root2,
			q.Mapper "Frame"(q.MapperRoot)({
				q.Mapper "TextLabel"("Title")({ Name = "a" }),
				q.Mapper "TextLabel"("Title")({ Name = "b" }),
			})
		)
	end)
	assert(
		not ok2
			and string.find(tostring(err2), "Claim: two mapper descriptors resolved to the same Instance", 1, true)
				~= nil,
		tostring(err2)
	)
	assert(title2.Name == "Title", "nothing driven")
	q.Claim(root2, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"("Title")({ Name = "c" }) })) -- nothing was claimed by the rejected call
	assert(title2.Name == "c")
	-- array-key domain: pass 1 is a pure mapping pass. A [0] descriptor is resolved, claimed and driven
	-- like any other; the bad key is drive's Quad0085 on the parent, AFTER the claims (documented in
	-- roblox/04 - the honest path, not a pass-1 check).
	-- Ref: 2026-10-01 H-560 (withdrawn) round11
	local root3, title3 = makeTemplate()
	local ok3, err3 = pcall(function()
		return q.Claim(root3, q.Mapper "Frame"(q.MapperRoot)({ [0] = q.Mapper "TextLabel"("Title")({ Name = "z" }) }))
	end)
	assert(
		not ok3
			and string.find(
					tostring(err3),
					"Quad0085 Dispatch.drive: array keys must be positive integers (got 0)",
					1,
					true
				)
				~= nil,
		tostring(err3)
	)
	assert(
		q.Backend.isClaimed(root3) and q.Backend.isClaimed(title3) and title3.Name == "z",
		"the claims (and the child's drive) already happened"
	)
	print("PASS")
end

print()
print("=== 14. round11 H-568 (2026-09-17) — q.Raw.Mapper(옛 newMapperClass) 이름 게이트 ===")
do
	local ok, err = pcall(function()
		return q.Raw.Mapper(5 :: any)
	end)
	assert(
		not ok
			and string.find(tostring(err), "Raw.Mapper: className must be a non-empty string (got number)", 1, true)
				~= nil,
		tostring(err)
	)
	print("PASS")
end

print()
print(
	"=== 16. round11 Q64 (b) (2026-09-18) — 이미 quad 소유인 자식은 1패스의 isClaimed 게이트에서 거부: 인스턴스 이름을 실은 Claim: 문구, 루트·형제는 무손상, 그 자식을 뺀 재시도는 통한다 ==="
)
do
	local root, title = makeTemplate()
	local widget = Instance.new("Frame")
	widget.Name = "Widget"
	q.Backend.nativeClaim(widget) -- a quad-owned widget parked in the template
	widget.Parent = root
	local ok, err = pcall(function()
		return q.Claim(
			root,
			q.Mapper "Frame"(q.MapperRoot)({
				q.Mapper "TextLabel"("Title")({ Name = "t" }),
				q.Mapper "Frame"("Widget")({}),
			})
		)
	end)
	assert(
		not ok
			and string.find(tostring(err), "Claim: ", 1, true) ~= nil
			and string.find(tostring(err), "already claimed by quad", 1, true) ~= nil
			and string.find(tostring(err), "Widget", 1, true) ~= nil,
		"pass 1 names the owned child: " .. tostring(err)
	)
	assert(
		not q.Backend.isClaimed(root) and not q.Backend.isClaimed(title) and title.Name == "Title",
		"root and the earlier sibling were not claimed nor driven"
	)
	-- leave the owned child out of the descriptor: the retry claims the rest normally
	local out = q.Claim(root, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"("Title")({ Name = "t" }) }))
	assert(out == root and title.Name == "t" and q.Backend.isClaimed(root), "retry on the same root works")
	print("PASS")
end

print()
print(
	"=== 17. round13 Q85 (a′) (2026-10-01) — Modifier 필드의 디스크립터는 만드는 줄에서 거부; 같은 날 (i) 1패스 숫자 키 검사는 철회 — 디스크립터가 아닌 값의 나쁜 숫자 키는 claim·drive 뒤 drive의 Quad0085 ==="
)
do
	for _, badKey in { 0, 2.5, -1 } do
		local root, title = makeTemplate()
		local ok, err = pcall(function()
			return q.Claim(
				root,
				q.Mapper "Frame"(q.MapperRoot)({
					q.Mapper "TextLabel"("Title")({ Name = "t" }),
					[badKey] = q.Elem "Frame"({}),
				})
			)
		end)
		assert(
			not ok
				and string.find(
						tostring(err),
						`Quad0085 Dispatch.drive: array keys must be positive integers (got {badKey})`,
						1,
						true
					)
					~= nil,
			tostring(err)
		)
		-- pass 1 is a mapping pass: the root and the mapped child are claimed and the child driven
		-- before the root's drive refuses the key - so a retry on the same root is Quad0029
		-- Ref: 2026-10-01
		assert(
			q.Backend.isClaimed(root) and q.Backend.isClaimed(title) and title.Name == "t",
			"claimed and the child driven before drive's Quad0085"
		)
		local okR, errR = pcall(function()
			return q.Claim(root, q.Mapper "Frame"(q.MapperRoot)({ q.Mapper "TextLabel"("Title")({ Name = "t" }) }))
		end)
		assert(not okR and string.find(tostring(errR), "Quad0029", 1, true) ~= nil, tostring(errR))
	end
	-- a mapper descriptor inside a Modifier field: refused where the Modifier is made (initial table / setter)
	local errALine = 0
	local okA, errA = pcall(function()
		errALine = (debug.info(1, "l") :: any) + 1
		return q.Raw.Modifier({ Title = q.Mapper "TextLabel"("Title")({}) })
	end)
	assert(
		not okA
			and string.find(tostring(errA), "Quad0057", 1, true) ~= nil
			and string.find(tostring(errA), "mapper descriptor", 1, true) ~= nil,
		tostring(errA)
	)
	mock.assertBlamesUser(errA, "spec.claim.luau", "Quad0057 blame", errALine)
	local errBLine = 0
	local okB, errB = pcall(function()
		errBLine = (debug.info(1, "l") :: any) + 1
		return (q.Raw.Modifier() :: any):Title(q.Mapper "TextLabel"("Title")({}))
	end)
	assert(not okB and string.find(tostring(errB), "Quad0057", 1, true) ~= nil, tostring(errB))
	mock.assertBlamesUser(errB, "spec.claim.luau", "Quad0057 blame", errBLine)
	print("PASS")
end

print()
print(
	"=== 18. round14 Q154 — Claim 에러 id: 디스크립터가 아닌 둘째 인자는 Quad0034(아무것도 claim하기 전), 빈·비문자열 클래스 이름은 Quad0026 ==="
)
-- Contract: roblox/04 error table (Quad0034 "둘째 인자가 디스크립터가 아님") and "위 표의 `Claim: ...` 에러는
-- **아무것도 claim하기 전에** 납니다"; errors/06 Quad0026 ("문자열이 아니거나 빈 문자열일 때").
-- Mutants this block kills: the descriptor gate, `className == ""`.
-- Ref: E73 CL15 CL16
do
	local function raises(id: string, what: string, fn: () -> ()): any
		local ok, err = pcall(fn)
		assert(
			not ok and string.find(tostring(err), id, 1, true) ~= nil,
			what .. ": expected " .. id .. ", got " .. tostring(err)
		)
		return err
	end
	for _, notDescriptor in
		{ { _props = {} }, {}, "Frame", 5, q.Mapper "Frame", q.Mapper "Frame"(q.MapperRoot) } :: { any }
	do
		local root = makeTemplate()
		local errLine = 0
		local err = raises("Quad0034", "second argument " .. typeof(notDescriptor), function()
			errLine = (debug.info(1, "l") :: any) + 1
			q.Claim(root, notDescriptor)
		end)
		mock.assertBlamesUser(err, "spec.claim.luau", "Quad0034 blames the Claim line", errLine)
		assert(q.Backend.isClaimed(root) == false, "refused before anything was claimed")
	end
	local okNil = pcall(function()
		q.Claim(makeTemplate(), nil :: any)
	end)
	assert(not okNil, "a missing descriptor is refused too")

	for _, badName in { "", 5, false } :: { any } do
		raises("Quad0026", "newMapperClass(" .. tostring(badName) .. ")", function()
			q.Raw.Mapper(badName)
		end)
	end
	local okNoName, errNoName = pcall(function()
		return (q.Raw.Mapper :: any)()
	end)
	assert(
		not okNoName and string.find(tostring(errNoName), "Quad0026", 1, true) ~= nil,
		"newMapperClass(): " .. tostring(errNoName)
	)
	print("PASS")
end

print("=== ALL PASS ===")
