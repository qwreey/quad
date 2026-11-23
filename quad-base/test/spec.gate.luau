--[[
	Gate 계약 - setup 2단 모양 / `emit(commit) -> boolean` /
	값은 안 가린다 / 흡수 집합 스냅샷, unfold,`Peek`- flush 순서 / 빈 배치 no-op /
	`GateNode` 조립 / 게이트는 emit 경로만 미룬다, 그리고 state-epoch 게이트 예외.
	Ref: gate-plan (proposed shape) 2 3 4 8 (GateNode, emit-path contract), state-epoch-plan 4
]]

local Quad = require("../src")
local Brand = require("../src/Brand")
local QuadTypes = require("../luau_packages/quad_types")

type State<T> = QuadTypes.State<T>
type Probe = { count: number, last: any, _receive: (self: Probe, from: any) -> () }

local Source = Quad.Source

local function probe(target: any): Probe
	local p = { count = 0, last = nil :: any } :: Probe
	function p._receive(self: Probe, from: any)
		self.count += 1
		self.last = from
	end
	target._subs[p] = true
	return p
end

-- 켜고 끌 수 있는 최소 정책: 열려 있으면 바로 flush, 닫혀 있으면 쌓아둠
local function switchPolicy()
	local open = true
	local emitRef: any
	local function setup(emit: (boolean?) -> boolean): () -> ()
		emitRef = emit
		return function()
			if open then
				emit()
			end
		end
	end
	local ctl = {
		setup = setup,
		close = function()
			open = false
		end,
		open = function()
			open = true
		end,
		flush = function(commit: boolean?): boolean
			return emitRef(commit)
		end,
	}
	return ctl
end

print("=== 1. 조립 — setup은 생성 시 1회, StateBrand 등록, State 노드로 위임(Get은 pass-through) ===")
do
	local s = Source(1)
	local setups = 0
	local g: State<number> = s:Gate(function(emit)
		setups += 1
		assert(type(emit) == "function", "setup receives the flush handle")
		return function()
			emit()
		end
	end)
	assert(setups == 1, "setup ran once")
	assert(
		Brand.StateBrand:Is(g) and Quad.isState(g) and not Quad.isEpoch(g),
		"a GateNode is a State (H-152), not an Epoch"
	)
	assert(g:Get() == 1, "value passes through")
	s:Set(2)
	assert(g:Get() == 2, "…and follows the upstream")
	local bad = pcall(function()
		s:Gate(5 :: any)
	end)
	assert(not bad, "setup must be a function")
	local bad2 = pcall(function()
		s:Gate(function()
			return nil :: any
		end)
	end)
	assert(not bad2, "setup must return the onUpstreamEmit function")
	-- The node is DETACHED while setup runs - a THROWING setup must not
	-- leave a zombie subscriber either (not only the non-function return).
	-- Ref: H-200 (b) H-188
	local bad3, err3 = pcall(function()
		s:Gate(function()
			error("setup boom")
		end)
	end)
	assert(not bad3 and string.find(tostring(err3), "setup boom", 1, true) ~= nil, "a throwing setup propagates")
	s:Set(3) -- the half-built nodes were never attached - no nil callee, no zombie
	local left = 0
	for sub in pairs((s :: any)._subs) do
		if sub ~= g then
			left += 1
		end
	end
	assert(left == 0, "a failed Gate (throw or bad return) left nothing in the upstream's subscriber set")
	print("PASS")
end

print()
print("=== 2. 열린 게이트 — 통과하되 출처는 게이트의 배치(집합)로 바뀐다 ===")
do
	local s = Source(1)
	local ctl = switchPolicy()
	local g: State<number> = s:Gate(ctl.setup)
	local p = probe(g)
	s:Set(2)
	assert(p.count == 1, "passed through once")
	assert(
		type(p.last) == "table" and p.last[s] == true and next(p.last, s) == nil,
		"payload is the detached batch set {[s]=true}, not the source itself"
	)
	print("PASS")
end

print()
print("=== 3. 닫힌 게이트 — 유보: 통지 없음, 값은 Get으로 보인다(3번), 풀면 배치 1회 ===")
do
	local s = Source(1)
	local ctl = switchPolicy()
	local g: State<number> = s:Gate(ctl.setup)
	local p = probe(g)
	ctl.close()
	s:Set(2)
	s:Set(3)
	assert(p.count == 0, "withheld: no downstream notification")
	assert(g:Get() == 3, "…but the value is visible through Get (gate is emit-only)")
	assert(
		ctl.flush() == true and p.count == 1 and p.last[s] == true,
		"flush: one batch with the source; returned true"
	)
	assert(ctl.flush() == false and p.count == 1, "empty batch: nothing happens, returns false (8번)")
	print("PASS")
end

print()
print(
	"=== 4. emit(false) — 배치를 버린다: 전파도 Sync도 없음, 다음 진짜 emit이 스스로 낫는다 ==="
)
do
	local s = Source(1)
	local ctl = switchPolicy()
	local g: State<number> = s:Gate(ctl.setup)
	local p = probe(g)
	ctl.close()
	s:Set(2)
	assert(ctl.flush(false) == true and p.count == 0, "discarded: had something (true) but nothing propagated")
	assert(ctl.flush(false) == false, "…and now it is empty")
	ctl.open()
	s:Set(3)
	assert(p.count == 1, "the next real emit propagates normally")
	print("PASS")
end

print()
print(
	"=== 5. 규칙 3 — 같은 리비전이 두 경로로 와도 정책은 한 번(다이아몬드), 유보 중엔 Peek이라 재도착은 정책 재실행(무해) ==="
)
do
	local s = Source(1)
	local a: State<number> = s:Compute(function(x): number
		return x:Get()
	end)
	local b: State<number> = s:Compute(function(x): number
		return x:Get()
	end)
	local w: State<number> = a:Depend(b)
	local policyRuns = 0
	local g: State<number> = w:Gate(function(emit)
		return function()
			policyRuns += 1
			emit()
		end
	end)
	local p = probe(g)
	s:Set(2)
	assert(policyRuns == 1 and p.count == 1, "one Set through a diamond → policy once, downstream once")
	-- 유보 중 같은 리비전 재도착: emitEpochMap을 Peek만 하므로 규칙 2로 정책이 한 번 더 돈다(집합엔 이미 있어 무해)
	local runs2 = 0
	local held: any
	local g2: State<number> = s:Gate(function(emit)
		held = emit
		return function()
			runs2 += 1
		end
	end)
	local p2 = probe(g2)
	s:Set(3);
	(g2 :: any):_receive(s) -- 같은 리비전이 다른 경로로 또 옴
	assert(runs2 == 2, "while withheld, the same revision re-arriving runs the policy again (Peek, not Update)")
	assert(
		held() == true and p2.count == 1 and p2.last[s] == true,
		"…but the batch still carries the source once (set)"
	)
	print("PASS")
end

print()
print(
	"=== 6. flush 순서 — 스왑 → Sync(배치) → 전파: 전파 중 재진입 flush는 새 테이블에 쌓인다(하류 Effect가 상류를 Set — 정의된 경로) ==="
)
do
	-- 재진입은 하류 Effect가 낸다 - Effect의 자기 의존성(상류 포함) Set은 지연 재실행이 푸는
	-- 정의된 경로다. 맨 구독자/Observer 하류가 상류를 되먹이는 것은 UB라 그 모양으로는 고정하지 않는다.
	-- Ref: 2026-10-01
	local q = require("./mock").newQuad() -- an Effect needs the lifetime backend to subscribe
	local s = q.Source(1)
	local ctl = switchPolicy()
	local g: State<number> = s:Gate(ctl.setup)
	local seen: { any } = {}
	local sub = {}
	function sub._receive(_self: any, from: any)
		table.insert(seen, from)
	end
	(g :: any)._subs[sub] = true
	local reenter = true
	local e = q.Effect(function()
		if reenter and g:Get() == 2 then
			reenter = false
			s:Set(99) -- downstream Effect sets upstream while the outer propagation is on the stack
		end
	end, g):Subscribe()
	s:Set(2)
	assert(not reenter, "the Effect re-entered")
	assert(#seen == 2, "outer batch and the nested batch each arrived once")
	assert(seen[1] ~= seen[2], "the nested wave used a NEW withheld table — the outer batch was not cleared under it")
	assert(next((g :: any)._withheld) == nil, "nothing left withheld")
	assert(g:Get() == 99)
	e:Unsubscribe()
	print("PASS")
end

print()
print(
	"=== 7. 게이트 안 게이트 — 받은 배치를 풀어 자기 집합에 합친다(참조를 들고 있지 않는다) ==="
)
do
	local s, t = Source(1), Source(1)
	local outerCtl, innerCtl = switchPolicy(), switchPolicy()
	local outer: State<number> = s:Depend(t):Gate(outerCtl.setup)
	local inner: State<number> = outer:Gate(innerCtl.setup)
	local p = probe(inner)
	innerCtl.close()
	s:Set(2) -- outer passes {s}; inner withholds
	t:Set(2) -- outer passes {t}; inner withholds
	assert(p.count == 0, "inner withheld both")
	local w = (inner :: any)._withheld
	assert(w[s] == true and w[t] == true, "inner unfolded both batches into its own set")
	innerCtl.flush()
	assert(p.count == 1 and p.last[s] == true and p.last[t] == true, "one merged batch downstream")
	print("PASS")
end

print()
print(
	"=== 8. 유보 중 Get으로 앞당겨 읽은 하류 — 풀릴 때 통지만 오고 재계산 없음(규칙 2) ==="
)
do
	local s = Source(1)
	local ctl = switchPolicy()
	local g: State<number> = s:Gate(ctl.setup)
	local runs = 0
	local d: State<number> = g:Compute(function(x): number
		runs += 1
		return x:Get() * 10
	end)
	local p = probe(d)
	assert(d:Get() == 10 and runs == 1, "seed")
	ctl.close()
	s:Set(2)
	assert(d:Get() == 20 and runs == 2, "Get walks through the gate (value not gated)")
	ctl.flush()
	assert(p.count == 1, "the released batch notifies downstream (rule 2)")
	assert(d:Get() == 20 and runs == 2, "…without recomputing — value was already current")
	print("PASS")
end

print()
print("=== 9. 흡수 집합은 weak-key, 스왑된 새 테이블도 weak (H-9) ===")
do
	local ctl = switchPolicy()
	local root = Source(1)
	local g: State<number> = root:Gate(ctl.setup)
	ctl.close()
	root:Set(2)
	ctl.flush(false)
	assert(getmetatable((g :: any)._withheld).__mode == "k", "swapped-in table is weak-keyed too")
	print("PASS")
end

print()
print(
	"=== 10. H-198 — 닫힌 게이트 너머의 상류 변경: Get이 Refresh 드리프트로 따라잡는다; fn 도중의 Set(UB)은 관측만 ==="
)
do
	-- 정의된 경로: 닫힌 게이트 너머의 Set은 N의 _receive에 안 오지만 다음 Get의 Refresh 드리프트가 잡는다
	local S0 = Source(1)
	local b0 = Quad.Blocker()
	local N0: State<number> = S0:Apply(b0):Compute(function(x)
		return x:Get()
	end)
	assert(N0:Get() == 1)
	b0:On()
	S0:Set(5)
	assert(N0:Get() == 5, "drift behind a closed gate: the next Get recomputes")
	b0:Off()
	-- 관측 - 계약 아님: fn 도중의 S:Set(99)는 UB("Compute 순수성"). 게이트가 emit을 유보해 N의 _receive에 안
	-- 오지만, fn 직전 스탬프라 다음 Get의 Refresh 드리프트가 잡는다(스탬프가 fn 뒤라면 영구 stale).
	-- 같은 Get 안의 재시작은 없다.
	-- Ref: H-198, 2026-10-01
	local S = Source(1)
	local b = Quad.Blocker()
	local g2: State<number> = S:Apply(b)
	b:On()
	local first = true
	local runs = 0
	local N: State<number> = g2:Compute(function(x)
		runs += 1
		local v = x:Get()
		if first then
			first = false
			S:Set(99) -- lands DURING fn, behind the closed gate (UB)
		end
		return v
	end)
	assert(N:Get() == 1 and runs == 1, "observation: the Get returned what fn computed, no restart")
	assert(N:Get() == 99 and runs == 2, "observation: the next Get caught the drift (stamp before fn)")
	assert(N:Get() == 99 and runs == 2, "stable — no further recompute")
	-- 나중 flush는 규칙 2로 떨어진다: 통지만, 재계산 없음
	local p = probe(N)
	b:Off()
	assert(p.count == 1, "the flush still notifies downstream (rule 2)")
	assert(runs == 2, "…but recomputes nothing — the value was already current")
	print("PASS")
end

print()
print("=== ALL PASS ===")
