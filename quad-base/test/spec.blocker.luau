--[[
	Blocker 계약 - 메커니즘(On/Off/OffWithoutEmit/Policy,`Blocking` 필드/`__apply`,
	onunblock 핸들 보관 셋) / 재진입(네스팅)은 의도적으로 미지원, 그리고 gate 위임.
	Ref: H-63 blocker-plan, gate-plan 5 8
]]

local Quad = require("../src")
local QuadTypes = require("../luau_packages/quad_types")

type State<T> = QuadTypes.State<T>
type Probe = { count: number, last: any, _receive: (self: Probe, from: any) -> () }

-- strict 모드에서 `collectgarbage`는 선언 안 된 전역 - 표준 luau CLI엔 있다(Roblox엔 없음)
local collectgarbage = (_G :: any).collectgarbage :: () -> ()

local Source, Blocker = Quad.Source, Quad.Blocker

local function probe(target: any): Probe
	local p = { count = 0, last = nil :: any } :: Probe
	function p._receive(self: Probe, from: any)
		self.count += 1
		self.last = from
	end
	target._subs[p] = true
	return p
end

-- `Blocking` is a read field: read it through a call so the old solver does not refine `b` across asserts
-- (a field comparison narrows it; the old `:IsOn()` method call never did)
local function blocking(x: any): boolean
	return x.Blocking
end

print(
	"=== 1. 생성·상태 — On/Off/OffWithoutEmit은 self 반환, `Blocking` 필드(2026-09-15 옛 상태 필드·접근자 쌍 대체), 브랜드, 단순 불리언(카운터 아님) ==="
)
do
	local b = Blocker()
	assert(Quad.isBlocker(b) and not Quad.isState(b), "brand")
	assert(blocking(b) == false, "starts open")
	assert(b:On() == b and blocking(b) == true, "On")
	b:On() -- twice: still just true
	assert(b:Off() == b and blocking(b) == false, "Off — no counting: one Off closes two Ons")
	assert(b:OffWithoutEmit() == b and blocking(b) == false, "idempotent")
	print("PASS")
end

print()
print(
	"=== 2. state:Apply(blocker) — __apply 메소드형(H-158)으로 GateNode 하나, 열려 있으면 투명 통과 ==="
)
do
	local s = Source(1)
	local b = Blocker()
	local g: State<number> = s:Apply(b)
	assert(Quad.isState(g) and g ~= s and g:Get() == 1, "a new gated State (GateNode)")
	local p = probe(g)
	s:Set(2)
	assert(p.count == 1 and p.last[s] == true, "open: passes through as a batch")
	assert(g:Get() == 2, "value follows")
	print("PASS")
end

print()
print(
	"=== 3. On → 유보(HasBlockedEmit = withheld 비어있지 않음), Off → 정확히 1회 flush, 이미 비었으면 no-op ==="
)
do
	local s = Source(1)
	local b = Blocker()
	local g: State<number> = s:Apply(b)
	local p = probe(g)
	b:On()
	s:Set(2)
	s:Set(3)
	assert(p.count == 0 and g:Get() == 3, "blocked: no notification, value still visible")
	b:Off()
	assert(p.count == 1 and p.last[s] == true, "Off flushed exactly once")
	b:On()
	b:Off()
	assert(p.count == 1, "nothing withheld → Off does nothing (idempotent)")
	print("PASS")
end

print()
print("=== 4. OffWithoutEmit — 밀린 전파를 버리며 끈다, 다음 진짜 emit은 정상 ===")
do
	local s = Source(1)
	local b = Blocker()
	local g: State<number> = s:Apply(b)
	local p = probe(g)
	b:On()
	s:Set(2)
	b:OffWithoutEmit()
	assert(p.count == 0 and next((g :: any)._withheld) == nil, "discarded, set emptied")
	s:Set(3)
	assert(p.count == 1, "next real emit propagates")
	print("PASS")
end

print()
print(
	"=== 5. 하나의 Blocker가 여러 gated state를 — Off가 전부 풀고, 순회는 스냅샷(풀리는 중 새 등록 안전) ==="
)
do
	local s, t = Source(1), Source(1)
	local b = Blocker()
	local gs: State<number> = s:Apply(b)
	local gt: State<number> = t:Apply(b)
	local ps, pt = probe(gs), probe(gt)
	b:On()
	s:Set(2)
	t:Set(2)
	local newGate: any = nil
	local pn: any = nil
	local sub = {}
	function sub._receive(_self: any, _from: any)
		if newGate == nil then
			newGate = s:Apply(b) -- created mid-Off (mid-walk): must not break the walk
			pn = probe(newGate)
		end
	end
	(gs :: any)._subs[sub] = true
	b:Off()
	assert(ps.count == 1 and pt.count == 1, "both gated states flushed")
	assert(
		newGate ~= nil and pn.count == 0,
		"gate created mid-walk was not visited (snapshot) and had nothing withheld"
	)
	print("PASS")
end

print()
print(
	"=== 6. H-63 — 핸들은 weak-key, 강한 주인은 게이트의 onUpstreamEmit 클로저: 게이트가 죽으면 핸들도 사라진다 ==="
)
do
	local b = Blocker()
	local s = Source(1)
	local function make()
		local g: State<number> = s:Apply(b)
		g:Get()
	end
	make()
	collectgarbage()
	collectgarbage()
	assert(next((b :: any)._handles) == nil, "dead gate → its handle left the weak set (Blocker does not pin gates)")
	local g2: State<number> = s:Apply(b)
	local n = 0
	for _ in pairs((b :: any)._handles) do
		n += 1
	end
	assert(n == 1 and g2:Get() == 1, "a live gate keeps its handle")
	print("PASS")
end

print()
print("=== 7. Policy(emit)를 직접 Gate에 배선 — Apply와 같은 모양, 여러 노드가 정책을 공유 ===")
do
	local s = Source(1)
	local b = Blocker()
	local g: State<number> = s:Gate(function(emit)
		return b:Policy(emit)
	end)
	local p = probe(g)
	b:On()
	s:Set(2)
	assert(p.count == 0, "withheld via the shared blocker")
	b:Off()
	assert(p.count == 1, "released")
	print("PASS")
end

print()
print(
	"=== 8. H-203 — Off 순회 중 재차단: 남은 핸들은 유보 유지, Blocking true인 채 통지가 새지 않는다 ==="
)
do
	local b = Blocker()
	local s, t = Source(0), Source(0)
	local gs: State<number> = s:Apply(b)
	local gt: State<number> = t:Apply(b)
	-- 어느 게이트가 먼저 flush되든(스냅샷 순서는 비결정), 먼저 깨어난 쪽이 재차단한다
	local delivered = 0
	local function reblock()
		delivered += 1
		b:On()
	end
	local ps, pt = probe(gs), probe(gt)
	local origPs, origPt = ps._receive, pt._receive
	ps._receive = function(self: any, from: any)
		origPs(self, from)
		reblock()
	end
	pt._receive = function(self: any, from: any)
		origPt(self, from)
		reblock()
	end
	b:On()
	s:Set(1)
	t:Set(1)
	assert(delivered == 0, "both withheld")
	b:Off()
	assert(delivered == 1, "exactly one gate flushed — the re-block stopped the walk")
	assert(blocking(b) == true, "the mid-walk On() sticks")
	b:Off()
	assert(delivered == 2, "the survivor's withheld batch flushes on the next Off")
	print("PASS")
end

print()
print()
print(
	"=== 9. 2026-09-08 2차 감사 H-492 — Policy(emit)의 emit 게이트: 비함수는 등록 줄에서 표면 에러(옛: Off()에서 Blocker.luau VM 에러) ==="
)
do
	local b = Blocker()
	local ok, err = pcall(function()
		return b:Policy(5 :: any)
	end)
	assert(
		not ok and string.find(tostring(err), "Blocker: Policy emit must be a function (got number)", 1, true) ~= nil,
		"gate message: " .. tostring(err)
	)
	assert(
		string.find(tostring(err), "spec.blocker.luau", 1, true) ~= nil
			and string.find(tostring(err), "/src/", 1, true) == nil,
		"blames this file: " .. tostring(err)
	)
	local ok2, err2 = pcall(function()
		return b:Policy(nil :: any)
	end)
	assert(not ok2 and string.find(tostring(err2), "(got nil)", 1, true) ~= nil, "nil too: " .. tostring(err2))
	b:Off() -- nothing registered - still a no-op
	print("PASS")
end

print()
print("=== 10. round10 H-2 — Blocker:__apply의 대상 게이트(형제 Apply와 같은 모양) ===")
do
	local b = Blocker()
	local ok, err = pcall(function()
		return b:__apply(5)
	end)
	assert(
		not ok and string.find(tostring(err), "Blocker: Apply target must be a State (got number)", 1, true) ~= nil,
		"non-State target: " .. tostring(err)
	)
	assert(
		string.find(tostring(err), "Blocker.luau", 1, true) == nil,
		"no quad file on the blame line: " .. tostring(err)
	)
	local ok2 = pcall(function()
		return b:__apply({ Gate = function() end })
	end)
	assert(not ok2, "duck-typed table is not a State (brand check)")
	print("PASS")
end

print("=== ALL PASS ===")
