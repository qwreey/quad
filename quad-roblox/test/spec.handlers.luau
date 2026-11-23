--[[
	`Handlers/Property.luau`(Reflection 멤버십 매치, `Parent`- 비프로퍼티
	거부) + `Handlers/InstanceChild.luau`(부기 순서, dedup, 내림 철거) 계약.
	정본: dispatch-core-plan의 부기 순서 블록.

	CLI 실주행 심 셋(전부 의도된 주입면):
	- `getfenv(D.New).Instance` - 생성 D의 lazy 전역(단위 2) spec 선례)
	- `getfenv(Property install 함수).game` - Reflection 심(디스크립터 배열
	  `.Name` 모양은 Studio 실측 그대로)
	- `q.Backend.isInst` - "주입 술어" 자리(mock 인식으로 교체)
	Ref: 2026-09-02 M5 unit 3 H-134 H-154 H-40 ROADMAP M5
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local installProperty = require("../src/Handlers/Property")
-- 문자열 키는 Event 리플렉션도 지난다
-- Ref: M10
local installEvent = require("../src/Handlers/Event")
local mock = require("../../quad-base/test/mock")
local Instance = mock.Instance

local SPEC_FILE = "spec.handlers.luau"

-- Reflection 심 - 실측된 디스크립터 모양({ Name = ... } 배열, 상속 포함)
-- 실측 모양 그대로: 쓰기 가능하면 Permits.Write 키 존재, 읽기 전용은 부재.
-- "Parent"를 목록에 **넣는다** - 실물 Reflection이 포함하므로(실측),
-- Parent 제외를 지키는 건 오직 핸들러의 `k ~= "Parent"` 가드 한 줄이고 spec은
-- 그 줄의 회귀를 잡아야 한다(빼두면 멤버십 실패가 가드를 가림).
-- Ref: H-142
local W = { Write = "" }
local REFLECTED: { [string]: { any } } = {
	Frame = {
		{ Name = "Name", Permits = W },
		{ Name = "Size", Permits = W },
		{ Name = "BackgroundTransparency", Permits = W },
		{ Name = "Visible", Permits = W },
		{ Name = "ZIndex", Permits = W },
		{ Name = "Parent", Permits = W },
		-- 읽기 전용 대조군
		-- Ref: H-302
		{ Name = "AbsoluteSize", Permits = {} },
	},
	TextLabel = {
		{ Name = "Name", Permits = W },
		{ Name = "Text", Permits = W },
		{ Name = "Visible", Permits = W },
	},
}
local reflectionCalls: { [string]: number } = {}
-- 공유 심(mock.gameShim - 리뷰 반영) + 이 spec만의 호출 카운터 래핑(7절)
local counted = setmetatable({}, {
	__index = function(_, className)
		reflectionCalls[className] = (reflectionCalls[className] or 0) + 1
		return REFLECTED[className]
	end,
}) :: any
local gameShim = mock.gameShim(counted)

local q: any = Quad.NewModule():UseProvider(QuadRoblox);
(getfenv(installProperty) :: any).game = gameShim; -- Property 모듈 env에 주입
(getfenv(installEvent) :: any).game = gameShim; -- Event 모듈도 같은 심(이벤트 미선언 -> 매치 없음)
(getfenv(q.Elem) :: any).Instance = { new = mock.Instance.new }
q.Backend.isInst = mock.isMockInstance -- 주입 술어 교체(파일 헤더)
q.errorNamespace.setFuncLevel((require("../luau_packages/quad_types") :: any).ERROR_LEVEL_SURFACE, q.Backend.isInst)

print("=== 1. Property — Reflection 멤버십 매치로 실프로퍼티만 세팅 ===")
do
	local f = q.Elem "Frame"({ Name = "Styled", Size = 42, Visible = true }) :: any
	assert(f.Name == "Styled" and f.Size == 42 and f.Visible == true, "properties assigned through the pipeline")
	print("PASS")
end

print()
print("=== 2. 비프로퍼티 문자열 키·Parent 키 — 매치 핸들러 없음 error(H-142 배선) ===")
do
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Elem "Frame"({ Bogus = 1 })
	end)
	assert(not ok, "a non-property string key must not silently pass")
	mock.assertBlamesUser(err, SPEC_FILE, "bogus key", errLine)

	local f = Instance.new("Frame")
	q.Backend.nativeClaim(f)
	local ok2 = pcall(function()
		q.Dispatch.process(f, "Parent", Instance.new("Frame"), 1)
	end)
	assert(
		not ok2,
		"the Parent key must never match any handler (H-142 — 심이 Parent를 포함하므로 이 거부는 가드 한 줄의 몫)"
	)

	-- 읽기 전용 프로퍼티는 매치 자체가 안 된다(쓰기 표면만)
	-- Ref: H-302
	local ok3 = pcall(function()
		q.Dispatch.process(f, "AbsoluteSize", 5, 1)
	end)
	assert(not ok3, "read-only properties must not match (H-302 write-permit filter)")
	print("PASS")
end

print()
print("=== 3. InstanceChild — 마운트 + H-134 부기(오프셋 산술이 실제로 선다) ===")
do
	local c1, c2 = Instance.new("TextLabel"), Instance.new("TextLabel")
	-- static children must be quad-owned (spec 11)
	-- Ref: 2026-09-16
	q.Backend.nativeClaim(c1)
	q.Backend.nativeClaim(c2)
	c1.Name, c2.Name = "A", "B"
	local f = q.Elem "Frame"({ c1, c2 }) :: any
	assert(c1.Parent == f and c2.Parent == f, "both static children mounted")
	assert(
		q.Bookkeeping.getOffsetAt(f, 1) == 0 and q.Bookkeeping.getOffsetAt(f, 2) == 1,
		"H-39/H-134: each terminal registered length 1 — offsets 0,1"
	)
	print("PASS")
end

print()
print("=== 4. 교체·철거 — 옛 자식은 내림(파괴 아님), H-154 dedup은 detach를 접는다 ===")
do
	local c1, c3 = Instance.new("TextLabel"), Instance.new("TextLabel")
	q.Backend.nativeClaim(c1)
	q.Backend.nativeClaim(c3)
	c1.Name, c3.Name = "Old", "New"
	local f = q.Elem "Frame"({ c1 }) :: any

	-- 같은 값 재발행 - dedup: Parent가 nil로 내려가는 전이가 없어야 한다
	local nilTransitions = 0
	c1:GetPropertyChangedSignal("Parent"):Connect(function()
		if c1.Parent == nil then
			nilTransitions += 1
		end
	end)
	q.Dispatch.process(f, 1, c1, 1)
	assert(c1.Parent == f and nilTransitions == 0, "H-154: same-value re-emission never detaches")

	-- 교체 - 옛 자식은 내려가고(살아있음) 새 자식이 그 자리에
	q.Dispatch.process(f, 1, c3, 1)
	assert(c1.Parent == nil and c1.Name == "Old", "old child demoted, NOT destroyed")
	assert(c3.Parent == f, "replacement mounted")
	-- 위치 2의 오프셋(=자리 1의 길이 합)이 살아있는 부기를 실제로 핀한다 -
	-- 위치 1의 0은 부트스트랩 경로라 공허(리뷰 발견)
	assert(q.Bookkeeping.getOffsetAt(f, 2) == 1, "replacement kept length 1 at position 1 (real bookkeeping pin)")

	-- 단순 철거 - retractFrom 경유
	q.Dispatch.retractFrom(f, 1, 1)
	assert(c3.Parent == nil, "plain retraction demotes the child")
	assert(q.Bookkeeping.getOffsetAt(f, 2) == 0, "retract set length 0 (H-134 retract bookkeeping)")
	print("PASS")
end

print()
print("=== 5. 반응형 자식 — State<Instance>가 StateHandler → InstanceChild로 흐른다 ===")
do
	local c1, c2 = Instance.new("TextLabel"), Instance.new("TextLabel")
	q.Backend.nativeClaim(c1)
	q.Backend.nativeClaim(c2)
	c1.Name, c2.Name = "R1", "R2"
	local src = q.Source(c1)
	local f = q.Elem "Frame"({ src }) :: any
	assert(c1.Parent == f, "reactive child mounted through StateHandler unwrap")
	src:Set(c2)
	assert(c1.Parent == nil and c2.Parent == f, "re-emission demotes old, mounts new")
	print("PASS")
end

print()
print(
	"=== 6. 반응형 프로퍼티(탐사자 🟡-1 승격) — StateHandler(HIGH)>Property(NORMAL)가 load-bearing ==="
)
do
	-- 이 우선순위가 회귀하면 mock에선 `inst.Size = <State 테이블>`이 조용히
	-- 성공한다(property bag) - 그래서 실값 단언으로 핀한다
	local src = q.Source(10)
	local f = q.Elem "Frame"({ Size = src }) :: any
	assert(f.Size == 10, "reactive property drove the unwrapped value, not the State table")
	src:Set(20)
	assert(f.Size == 20, "re-emission reaches the property")
	-- 평문 전환 - 옛 observer는 죽어서 stale 쓰기가 없어야 한다
	q.Dispatch.process(f, "Size", 5, 1)
	assert(f.Size == 5, "plain value replaces the reactive binding")
	src:Set(30)
	assert(f.Size == 5, "dead store cannot overwrite (old observer retracted)")
	print("PASS")
end

print()
print("=== 7. Reflection 캐시(탐사자 🟡-2a·b 승격) — 클래스당 정확히 1회 + 멤버십 분리 ===")
do
	local before = reflectionCalls.Frame or 0
	q.Elem "Frame"({ Visible = true })
	q.Elem "Frame"({ Visible = false })
	assert(
		(reflectionCalls.Frame or 0) - before <= 1,
		"GetPropertiesOfClass is cached per class (at most one new call)"
	)
	-- 클래스별 분리 - TextLabel의 Text는 Frame에선 프로퍼티가 아니다
	local ok = pcall(function()
		q.Elem "Frame"({ Text = "nope" })
	end)
	assert(not ok, "membership is per-class (Text is not a Frame property)")
	print("PASS")
end

print()
print(
	"=== 8. 타입 교대(탐사자 🟡-2c·d 승격) — child↔None↔nil에서 형제 오프셋 추적 + StateHandler 경유 dedup ==="
)
do
	local c1, c2, sib = Instance.new("TextLabel"), Instance.new("TextLabel"), Instance.new("TextLabel")
	q.Backend.nativeClaim(c1)
	q.Backend.nativeClaim(c2)
	q.Backend.nativeClaim(sib)
	local src = q.Source(c1 :: any)
	local f = q.Elem "Frame"({ src, sib }) :: any
	assert(c1.Parent == f and q.Bookkeeping.getOffsetAt(f, 2) == 1, "reactive child contributes length 1")

	src:Set(q.None) -- NoneHandler -> nil 재귀 -> NilHandler(길이 0)
	assert(
		c1.Parent == nil and q.Bookkeeping.getOffsetAt(f, 2) == 0,
		"None hands off to NilHandler — sibling offset follows"
	)

	src:Set(c2 :: any)
	assert(c2.Parent == f and q.Bookkeeping.getOffsetAt(f, 2) == 1, "back to a child — offset restored")

	-- StateHandler 경유 같은 값 재발행 - dedup이 재발행 경로에서도 detach를 접는다
	local nilTransitions = 0
	c2:GetPropertyChangedSignal("Parent"):Connect(function()
		if c2.Parent == nil then
			nilTransitions += 1
		end
	end)
	src:Set(c2 :: any)
	assert(c2.Parent == f and nilTransitions == 0, "H-154 dedup holds through the StateHandler re-emission path")

	src:Set(nil :: any) -- 진짜 nil - NilHandler 직행
	assert(c2.Parent == nil and q.Bookkeeping.getOffsetAt(f, 2) == 0, "reactive nil unmounts and zeroes the length")
	print("PASS")
end

print()
print(
	"=== 9. Property nil 쓰기(Q33 (a), 2026-09-08 — M10 skip-defense 역전) — None/nil 재발행은 nil을 쓴다(오브젝트 참조 해제 경로; 못 받는 타입은 엔진이 에러) ==="
)
do
	local src = q.Source(true)
	local f = q.Elem "Frame"({ Visible = src }) :: any
	assert(f.Visible == true, "initial reactive write")
	-- mock의 프로퍼티 백은 nil 대입을 받아주므로 회귀는 "값이 nil이 됐는가"로 핀한다
	src:Set(q.None) -- NoneHandler -> nil 재귀 -> Property(키 매치, v == nil)
	assert(f.Visible == nil, "None re-dispatch WRITES nil (release path)")
	src:Set(true)
	src:Set(nil :: any)
	assert(f.Visible == nil, "plain nil writes nil too")
	src:Set(false)
	assert(f.Visible == false, "a real value writes again")
	print("PASS")
end

print()
print(
	"=== 10. Modifier(M7 단위 ②) — D.Frame { mod, … }: flatten이 drive 안에서 돌아 필드가 프로퍼티로 앉는다 ==="
)
do
	local src = q.Source(3)
	local mod = q.Raw.Modifier():Name("FromMod"):ZIndex(src):Visible(false)
	local f = q.Elem "Frame"({ mod, Visible = true }) :: any
	assert(f.Name == "FromMod" and f.ZIndex == 3, "modifier fields landed as properties (State unwrapped)")
	assert(f.Visible == true, "inline key beats the modifier")
	src:Set(4)
	assert(f.ZIndex == 4, "reactive field stays live")
	-- 자식과 섞여도 오프셋 무영향
	local c = Instance.new("TextLabel")
	q.Backend.nativeClaim(c)
	local f2 = q.Elem "Frame"({ q.Raw.Modifier():Name("M"), c }) :: any
	assert(
		c.Parent == f2 and q.Bookkeeping.getOffsetAt(f2, 2) == 0 and f2.Name == "M",
		"sentinel slot contributes 0; child mounts"
	)
	print("PASS")
end

print()
print()
print(
	"=== 11. 미claim 정적 자식 거부 — Slot 게이트와 대칭(2026-09-16 사용자 결정, question.md §2) ==="
)
do
	-- quad-roblox specs run the REAL LifetimeHandle over mock instances, so this exercises the
	-- real predicate (gchold setup) - no override needed.
	local foreign, owned = Instance.new("TextLabel"), Instance.new("TextLabel")
	q.Backend.nativeClaim(owned)
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		return q.Elem "Frame"({ foreign })
	end)
	assert(
		not ok and string.find(tostring(err), "Quad0219 Dispatch: this Instance is not claimed by quad", 1, true) ~= nil,
		"unclaimed static child rejected: " .. tostring(err)
	)
	assert(foreign.Parent == nil, "no bookkeeping/parenting happened before the raise")
	mock.assertBlamesUser(err, "spec.handlers.luau", "static-child gate blames the D.Frame line", errLine)
	local f = q.Elem "Frame"({ owned }) :: any
	assert(owned.Parent == f, "claimed child mounts")
	print("PASS")
end

print()
print(
	"=== 12. 정적 자식 소유권 자리(round10 Q48 (a), 2026-09-17 사용자 결정) — Slot과 같은 레지스트리, 한 값은 한 자리 ==="
)
do
	local c = q.Elem "TextLabel"({}) :: any
	local a = q.Elem "Frame"({ c }) :: any
	assert(c.Parent == a, "first static seat mounts")
	-- (1) a second static seat refuses instead of silently re-parenting
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		return q.Elem "Frame"({ c })
	end)
	assert(
		not ok
			and string.find(
					tostring(err),
					"Bookkeeping.claimOwnerAt: this element is already mounted elsewhere",
					1,
					true
				)
				~= nil,
		"double static mount rejected: " .. tostring(err)
	)
	assert(c.Parent == a, "the first tree keeps its child")
	mock.assertBlamesUser(err, SPEC_FILE, "double-mount raise blames the D.Frame line", errLine)
	-- (2) the same child twice in one Declaration
	local c2 = q.Elem "TextLabel"({}) :: any
	local ok2, err2 = pcall(function()
		return q.Elem "Frame"({ c2, c2 })
	end)
	assert(
		not ok2 and string.find(tostring(err2), "already mounted elsewhere", 1, true) ~= nil,
		"{c, c} rejected: " .. tostring(err2)
	)
	-- (3) a Slot cannot take a statically seated child, and a static seat cannot take a Slot element
	local err3Line = (debug.info(1, "l") :: any) + 2
	local ok3, err3 = pcall(function()
		return q.Slot():Add(c)
	end)
	-- caught by rawAdd's claimOwner (no pre-pass owner check): subject `Slot:`, Quad0156
	-- Ref: 2026-10-06 Q170 round14
	assert(
		not ok3 and string.find(tostring(err3), "Quad0156 Slot: this element is already mounted", 1, true) ~= nil,
		"Slot refuses a static child: " .. tostring(err3)
	)
	mock.assertBlamesUser(err3, SPEC_FILE, "Quad0156 blames the Add line", err3Line)
	local e = q.Elem "TextLabel"({}) :: any
	local s = q.Slot({ e })
	local ok4, err4 = pcall(function()
		return q.Elem "Frame"({ e })
	end)
	assert(
		not ok4 and string.find(tostring(err4), "already mounted elsewhere", 1, true) ~= nil,
		"static seat refuses a Slot element: " .. tostring(err4)
	)
	-- (4) dispose refuses a seated child; after the seat is retracted it is disposable
	local ok5, err5 = pcall(function()
		q.dispose(c)
	end)
	assert(
		not ok5
			and string.find(
					tostring(err5),
					"dispose: this value is still held by a Slot or a mounted position",
					1,
					true
				)
				~= nil,
		"dispose refuses a seated static child: " .. tostring(err5)
	)
	-- (c2 stays seated in the half-built Frame above - a raise mid-Declaration leaves the seats
	-- taken so far, as any handler raise does; use a fresh child here)
	local c4 = q.Elem "TextLabel"({}) :: any
	local st = q.Source(c4)
	local b = q.Elem "Frame"({ st }) :: any
	assert(c4.Parent == b, "reactive static seat mounts")
	st:Set(nil)
	assert(c4.Parent == nil, "retracted")
	q.dispose(c4) -- seat released by the retractor - allowed now
	-- (5) dedup: re-emitting the same child keeps the seat (no release/reclaim) and stays mounted
	-- Ref: H-154
	local c3 = q.Elem "TextLabel"({}) :: any
	local st3 = q.Source(c3)
	local p3 = q.Elem "Frame"({ st3 }) :: any
	st3:Set(c3)
	assert(c3.Parent == p3, "same-value re-emit keeps the child mounted")
	local ok6 = pcall(function()
		return q.Elem "Frame"({ c3 })
	end)
	assert(not ok6, "still seated after the dedup re-emit")
	s:Clear()
	q.dispose(e)
	-- (6) (checkpoint code-review) a bad position key through the public process never seats the child
	local c5 = q.Elem "TextLabel"({}) :: any
	local host5 = q.Elem "Frame"({}) :: any
	local ok7 = pcall(function()
		q.Dispatch.process(host5, 0, c5, 1)
	end)
	assert(not ok7, "key 0 matches no handler")
	local host6 = q.Elem "Frame"({ c5 }) :: any
	assert(c5.Parent == host6, "no seat leaked from the rejected call")
	-- (7) `source:SetAndDispose`: the (4) sequence in one call - the retractor releases
	-- the seat during the Set, then the replaced child is disposed; the new one takes the seat
	-- Ref: 2026-10-01
	local o1, o2 = q.Elem "TextLabel"({}) :: any, q.Elem "TextLabel"({}) :: any
	local st7 = q.Source(o1)
	local p7 = q.Elem "Frame"({ st7 }) :: any
	st7:SetAndDispose(o2)
	assert(mock.isDestroyed(o1) and o2.Parent == p7, "old child disposed after its seat was released; new child seated")
	st7:SetAndDispose(nil)
	assert(mock.isDestroyed(o2) and st7:Get() == nil, "Set(nil) then dispose")
	print("PASS")
end

print()
print(
	"=== 13. round10 Q58 (나) (2026-09-17) — quad-roblox 핸들러끼리는 우선순위 동률이 없다(q.debug 설치 시 tie 출력 0): Event·OnChange는 NORMAL - 1 ==="
)
do
	local printed = {}
	local env = getfenv(q._debugPrint) :: any -- every quad-base `q.debug` line leaves through DebugPrint.luau
	local oldPrint = rawget(env, "print")
	env.print = function(...: any)
		table.insert(printed, table.concat({ ... }, " "))
	end
	local q2: any = Quad.NewModule()
	q2.debug = true
	q2:UseProvider(QuadRoblox)
	env.print = oldPrint
	for _, line in printed do
		assert(string.find(line, "priority tie", 1, true) == nil, "tie line printed: " .. line)
	end
	local byName = {}
	for _, h in q2.Dispatch.listHandlers() do
		byName[h.name] = h.priority
	end
	assert(byName.Event == byName.Property - 1 and byName.OnChange == byName.InstanceChild - 1, "band offsets")
	print("PASS")
end

print()
print(
	"=== 14. round11 H-544/H-545/H-546/H-548 (2026-09-17) — 정적 자리 순환 가드·소유권 op nil 게이트·파괴된 인스턴스는 즉시 미claim·nil 구멍 메시지의 회수 경로 ==="
)
do
	-- A cycle through the static seat is refused before any bookkeeping (the same guard Slot has) -
	-- a debug-layer check: only with q.debug on
	-- Ref: 2026-10-01 H-545 H-500
	q.debug = true
	local host = q.Elem "Frame"({}) :: any
	local seat = q.Source(nil :: any)
	local f = q.Elem "Frame"({ seat }) :: any
	f.Parent = host
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		seat:Set(f)
	end)
	assert(
		not ok
			and string.find(tostring(err), "Quad0220 Dispatch: cannot place an Instance inside itself", 1, true)
				~= nil,
		"self: " .. tostring(err)
	)
	mock.assertBlamesUser(err, SPEC_FILE, "Quad0220 blame (outermost — the Set line)", errLine)
	local ok2, err2 = pcall(function()
		seat:Set(host)
	end)
	assert(
		not ok2
			and string.find(
					tostring(err2),
					"cannot place an Instance inside itself or one of its own descendants",
					1,
					true
				)
				~= nil,
		"ancestor: " .. tostring(err2)
	)
	assert(f.Parent == host and host.Parent == nil, "tree untouched")
	-- an OCCUPIED State seat: the old child is already down before the guard raises (same shape
	-- as the two sibling arms - documented in CHANGELOG)
	-- Ref: Q60
	local old = q.Elem "TextLabel"({}) :: any
	local seat2 = q.Source(old)
	local f2 = q.Elem "Frame"({ seat2 }) :: any
	f2.Parent = host
	local okc = pcall(function()
		seat2:Set(host)
	end)
	assert(not okc and old.Parent == nil, "the previous occupant is retracted before the rejection (Q60)")
	q.debug = false
	-- debug OFF: no ancestor walk - the engine's own circular-reference raise at `v.Parent = inst`
	-- stops it (the mock mirrors it), after the seat was taken (no integrity promise after a throw)
	local host3 = q.Elem "Frame"({}) :: any
	local seat3 = q.Source(nil :: any)
	local f3 = q.Elem "Frame"({ seat3 }) :: any
	f3.Parent = host3
	local ok9, err9 = pcall(function()
		seat3:Set(host3)
	end)
	assert(
		not ok9
			and string.find(tostring(err9), "Quad0220", 1, true) == nil
			and string.find(tostring(err9), "circular reference", 1, true) ~= nil,
		"debug off: engine error, not Quad0220: " .. tostring(err9)
	)
	assert(f3.Parent == host3 and host3.Parent == nil, "the engine refused the write — no looped tree")
	q.dispose(old)
	q.dispose(host) -- nothing seated by the rejected calls
	-- The two public seat ops fail fast on nil, like their six Bookkeeping siblings
	-- Ref: H-546
	local c = q.Elem "TextLabel"({}) :: any
	local ok3, err3 = pcall(function()
		return q.Bookkeeping.claimOwnerAt(nil, c, 1)
	end)
	assert(
		not ok3 and string.find(tostring(err3), "Bookkeeping.claimOwnerAt: element must not be nil", 1, true) ~= nil,
		tostring(err3)
	)
	local ok4, err4 = pcall(function()
		return q.Bookkeeping.claimOwnerAt(c, nil, 1)
	end)
	assert(
		not ok4
			and string.find(tostring(err4), "Bookkeeping.claimOwnerAt: inst (ownerKey) must not be nil", 1, true)
				~= nil,
		tostring(err4)
	)
	local ok5, err5 = pcall(function()
		return q.Bookkeeping.releaseOwner(nil, c)
	end)
	assert(
		not ok5 and string.find(tostring(err5), "Bookkeeping.releaseOwner: element must not be nil", 1, true) ~= nil,
		tostring(err5)
	)
	local ok4b, err4b = pcall(function()
		return q.Bookkeeping.claimOwnerAt(c, c, nil)
	end)
	assert(
		not ok4b and string.find(tostring(err4b), "Bookkeeping.claimOwnerAt: k (seat key", 1, true) ~= nil,
		tostring(err4b)
	)
	local ok6, err6 = pcall(function()
		return q.Bookkeeping.releaseOwner(c, nil)
	end)
	assert(
		not ok6 and string.find(tostring(err6), "Bookkeeping.releaseOwner: ownerKey must not be nil", 1, true) ~= nil,
		tostring(err6)
	)
	q.dispose(c) -- nothing was seated by the rejected calls
	-- A destroyed quad Instance is "not claimed" right away (not after the next GC)
	-- Ref: H-548
	local corpse = q.Elem "TextLabel"({}) :: any
	assert(q.Backend.isClaimed(corpse), "alive: claimed")
	corpse:Destroy()
	assert(not q.Backend.isClaimed(corpse), "destroyed: not claimed, before any GC")
	local ok7, err7 = pcall(function()
		return q.Slot({ corpse })
	end)
	assert(
		not ok7 and string.find(tostring(err7), "not claimed", 1, true) ~= nil,
		"Slot refuses the corpse deterministically: " .. tostring(err7)
	)
	-- The nil-hole message names the half-built Instance as the recovery path
	-- Ref: H-544
	local c1 = q.Elem "TextLabel"({}) :: any
	local c3 = q.Elem "TextLabel"({}) :: any
	local ok8, err8 = pcall(function()
		return q.Elem "Frame"({ c1, nil :: any, c3 })
	end)
	assert(
		not ok8 and string.find(tostring(err8), "stay seated in the half-built Instance", 1, true) ~= nil,
		tostring(err8)
	)
	assert(c1.Parent ~= nil, "the child placed before the raise sits in the half-built Frame")
	q.dispose(c1.Parent) -- the documented recovery: dispose the half-built host
	print("PASS")
end

print()
print(
	"=== 15. round13 Q135 후속 (2026-10-01) — 문자 키의 배열 전용 quad 값: q.debug면 debugOnly 필터가 경고 한 줄(같은 요소·키는 한 번), 동작은 그대로; 끄면 0줄; 숫자 키는 안 봄 ==="
)
do
	local filters: { [string]: any } = {}
	for _, h in q.Dispatch.listHandlers() do
		if h.debugOnly == true then
			filters[h.name] = h
		end
	end
	for _, name in
		{
			"RefStringKeyDebugFilter",
			"ObserverStringKeyDebugFilter",
			"EffectStringKeyDebugFilter",
			"SlotStringKeyDebugFilter",
			"TagStringKeyDebugFilter",
			"AttrStringKeyDebugFilter",
		}
	do
		assert(filters[name] ~= nil, "filter registered: " .. name)
		assert(
			filters[name].priority == q.Dispatch.HANDLER_PRIORITY_NORMAL + 2 and filters[name].keyType == "string",
			"band NORMAL + 2, string keys only: " .. name
		)
	end
	-- every quad-base `q.debug` line leaves through DebugPrint.luau - one env to capture
	local env = getfenv(q._debugPrint) :: any
	local oldPrint = rawget(env, "print")
	local lines: { string } = {}
	env.print = function(...: any)
		table.insert(lines, table.concat({ ... }, " "))
	end
	local made: { any } = {}
	local function frame(props: any): any
		local f = q.Elem "Frame"(props) :: any
		table.insert(made, f)
		return f
	end
	-- (1) debug off: silent, the Property handler takes the value as before
	q.debug = false
	local r1 = q.Ref(nil)
	local f1 = frame({ Size = r1 })
	assert(#lines == 0 and f1.Size == r1, "off: no line, value assigned as before")
	-- (2) debug on: one line naming the kind and the key, behavior unchanged
	q.debug = true
	local r2 = q.Ref(nil)
	local f2 = frame({ Size = r2 })
	assert(#lines == 1 and f2.Size == r2, "on: one line, value still assigned")
	assert(string.find(lines[1], 'Ref: found at string key "Size" - must be an array item', 1, true) ~= nil, lines[1])
	-- (3) the same (inst, key) re-emitted by a State: one line; another key: its own line
	local s = q.Source(q.Ref(nil))
	local f3 = frame({ Size = s })
	for _ = 1, 20 do
		s:Set(q.Ref(nil))
	end
	assert(#lines == 2, `one line for 21 values at one (inst, key) (got {#lines})`)
	frame({ Visible = q.Tag("t") })
	assert(
		#lines == 3 and string.find(lines[3], "[quad debug] Tag:", 1, true) == 1,
		"another key, another kind: " .. tostring(lines[3])
	)
	-- (4) toggled off while the bound State keeps emitting: no lines, value tracks
	q.debug = false
	local last = q.Ref(nil)
	s:Set(last)
	assert(#lines == 3 and f3.Size == last, "toggled off: no lines, value tracks")
	-- (5) number keys are never inspected (the values' own home)
	q.debug = true
	local r6 = q.Ref(nil)
	local f6 = frame({ r6, q.Slot(), q.Source(1):Observer(function() end), q.Effect(function() end) }) -- (Tag/Attr at a number key need the engine services this spec does not shim)
	assert(#lines == 3 and r6.Value == f6, "number keys: no line")
	-- (6) ordinary string-key values: no line (only the six kinds are named)
	frame({ Name = "n", Size = q.Source(3), Visible = true })
	assert(#lines == 3, "plain values / State at a string key: no line")
	q.debug = false
	env.print = oldPrint
	for _, f in made do
		f:Destroy()
	end
	print("PASS")
end

print("=== ALL PASS ===")
