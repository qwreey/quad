--[[
	Length/Offset bookkeeping: the Length/Offset rules, the two cursor fields, and
	Blocker gating for batch registration. Registrations are called
	directly the way leaf handlers call them; `inst` is a mock Instance
	(the bk itself is gchold-anchored).
	Ref: H-229 dispatch-core-plan (Length/Offset, two fields, Blocker gating), M3 unit 2
]]

local QuadTypes = require("../luau_packages/quad_types")
local mock = require("./mock")

local Instance = mock.Instance
-- strict 모드에서 `collectgarbage`는 선언 안 된 전역 - 표준 luau CLI엔 있다(Roblox엔 없음)
local collectgarbage = (_G :: any).collectgarbage :: () -> ()

-- Shared helpers are owned by mock.
-- Ref: H-261
local newQuad = mock.newQuad -- 공용 헬퍼는 mock이 소유

-- 값 변경을 세는 프로브 - Source에 Observer를 달아 Set 횟수를 센다
local function probe(q: QuadTypes.Quad, src: any): () -> number
	local count = 0
	-- 등록만으로는 발화하지 않는다(canExecute 게이트) - 강한 구독을 세운다
	local obs = (src :: any)
		:Observer(function()
			count += 1
		end)
		:Subscribe()
	local _ = obs -- 강참조 유지(테스트 스코프)
	return function()
		return count - 1 -- 등록 즉시 1회 실행은 세지 않는다
	end
end

print(
	"=== 1. 등록 + 즉시 계산 — 배치 밖 순차 등록에서 각 자리 offset이 그 자리에서 맞는다 ==="
)
do
	local q = newQuad()
	local inst = Instance.new("Frame")
	local s1, s2, s3 = q.Source(-1), q.Source(-1), q.Source(-1)
	q.Bookkeeping.setOffsetSource(inst, 1, s1)
	q.Bookkeeping.setLength(inst, 1, 2)
	q.Bookkeeping.setOffsetSource(inst, 2, s2)
	q.Bookkeeping.setLength(inst, 2, 3)
	q.Bookkeeping.setOffsetSource(inst, 3, s3)
	q.Bookkeeping.setLength(inst, 3, 1)
	assert(s1:Get() == 0, "position 1 offset = base(0) for a physical inst")
	assert(s2:Get() == 2, "position 2 offset = length of 1")
	assert(s3:Get() == 5, "position 3 offset = lengths of 1..2")
	assert(q.Bookkeeping.getOffsetAt(inst, 3) == 5, "getOffsetAt agrees with the published Source")
	print("PASS")
end

print()
print("=== 2. None 자리 — 발행 채널 없음일 뿐 참여는 setLength가 답, 숫자는 pull ===")
do
	local q = newQuad()
	local inst = Instance.new("Frame")
	q.Bookkeeping.setOffsetSource(inst, 1, q.None) -- 얼리 리턴(계산 없음)
	q.Bookkeeping.setLength(inst, 1, 4)
	local s2 = q.Source(-1)
	q.Bookkeeping.setOffsetSource(inst, 2, s2)
	q.Bookkeeping.setLength(inst, 2, 1)
	assert(s2:Get() == 4, "a None neighbor still contributes its length")
	assert(q.Bookkeeping.getOffsetAt(inst, 1) == 0, "the None position's own number is pullable")
	print("PASS")
end

print()
print("=== 3. State 길이 — Observer가 recompute를 몰고, 뒤 형제 offset만 갱신된다 ===")
do
	local q = newQuad()
	local inst = Instance.new("Frame")
	local len1 = q.Source(2)
	local s1, s2, s3 = q.Source(-1), q.Source(-1), q.Source(-1)
	-- The element in that slot is the key gatedRecompute looks up.
	-- Ref: H-141
	local elem1 = Instance.new("Frame") -- 그 자리 요소(gatedRecompute가 조회할 키)
	q.Bookkeeping.setOffsetSource(inst, 1, s1)
	q.Bookkeeping.setLength(inst, 1, len1, inst, elem1)
	q.Bookkeeping.setOffsetSource(inst, 2, s2)
	q.Bookkeeping.setLength(inst, 2, 1)
	q.Bookkeeping.setOffsetSource(inst, 3, s3)
	q.Bookkeeping.setLength(inst, 3, 1)
	assert(s2:Get() == 2 and s3:Get() == 3, "initial offsets")

	local s1Sets = probe(q, s1)
	len1:Set(5)
	assert(s2:Get() == 5 and s3:Get() == 6, "trailing offsets follow the State length")
	assert(s1:Get() == 0 and s1Sets() == 0, "positions at or before the change don't re-Set")

	-- 같은 값 재-Set: Source는 항상 emit하지만 recompute의 ~= 가드가 offset 쓰기를 거른다
	-- Ref: H-68
	local s3Sets = probe(q, s3)
	len1:Set(5)
	assert(s3Sets() == 0, "unchanged offsets are not re-Set (Get ~= abs guard)")
	print("PASS")
end

print()
print(
	"=== 4. drive 배치 게이팅 — 등록 중 recompute 0회, 닫힌 뒤 한 번(offset은 즉시 계산이 이미 정확) ==="
)
do
	local q = newQuad()
	local sources: { any } = {}
	local setCounts: { number } = {}
	q.Dispatch.addHandler({
		name = "SpecLeaf",
		isHandlable = function(_inst: any, k: any, _v: any): boolean
			return type(k) == "number"
		end,
		priority = q.Dispatch.HANDLER_PRIORITY_NORMAL,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			local src = q.Source(-1)
			sources[k] = src
			-- 프로브를 **등록 전에** 설치해야 배치 중의 모든 Set이 세어진다 -
			-- drive가 끝난 뒤 달면 vacuous
			-- Ref: H-239
			setCounts[k] = 0
			local obs = (src :: any)
				:Observer(function()
					setCounts[k] += 1
				end)
				:Subscribe()
			local _ = obs
			setCounts[k] = 0 -- 등록 즉시 1회 실행 보정
			q.Bookkeeping.setOffsetSource(inst, k, src)
			q.Bookkeeping.setLength(inst, k, v) -- v = 이 자리의 기여도(숫자)
			return q.Void
		end,
	} :: QuadTypes.Handler)
	q.Dispatch.addHandler({
		name = "SpecHash",
		isHandlable = function(_inst: any, k: any, _v: any): boolean
			return type(k) ~= "number"
		end,
		priority = q.Dispatch.HANDLER_PRIORITY_LOW,
		process = function(_inst: any, _k: any, _v: any, _index: number): (any?, boolean) -> ()
			return q.Void
		end,
	} :: QuadTypes.Handler)

	local inst = Instance.new("Frame")
	q.Dispatch.drive(inst, { 2, 3, 1, Size = "s" })
	assert(
		sources[1]:Get() == 0 and sources[2]:Get() == 2 and sources[3]:Get() == 5,
		"immediate calc filled offsets in order"
	)
	assert((q.Bookkeeping :: any)._getBlocker(inst).Blocking == false, "batch blocker closed after drive")
	assert(q.Bookkeeping.getBookkeeping(inst).N == 3, "bk.N = registered array positions")

	-- 배치 중 각 Source가 정확히 1회만 Set을 받았다 - 즉시 계산 1회, 배치 중
	-- gatedRecompute는 전부 스킵, 마지막 recompute는 ~= 가드로 no-op(검증 패스)
	for k = 1, 3 do
		assert(setCounts[k] == 1, `source {k} received exactly one Set during the batch (got {setCounts[k]})`)
	end
	print("PASS")
end

print()
print(
	"=== 5. 되감기 + 재진입 게이트 — offset:Set 콜백이 앞자리를 바꾸면 그 자리부터 다시 돈다 ==="
)
do
	local q = newQuad()
	local inst = Instance.new("Frame")
	local s1, s2, s3 = q.Source(-1), q.Source(-1), q.Source(-1)
	q.Bookkeeping.setOffsetSource(inst, 1, s1)
	q.Bookkeeping.setLength(inst, 1, 1)
	q.Bookkeeping.setOffsetSource(inst, 2, s2)
	q.Bookkeeping.setLength(inst, 2, 1)
	q.Bookkeeping.setOffsetSource(inst, 3, s3)
	q.Bookkeeping.setLength(inst, 3, 1)
	assert(s2:Get() == 1 and s3:Get() == 2, "steady state")

	-- s2가 다음으로 Set되는 순간(= recompute 커서가 2일 때) 앞자리 1의 길이를
	-- 바꾼다 - 중첩 gatedRecompute는 recomputeBlocker에 막히고, 바깥 루프가
	-- offsetSetUpTo(1)로 되감아 2, 3을 새 베이스로 다시 Set해야 한다.
	local once = false
	local obs = (s2 :: any)
		:Observer(function()
			if not once and s2:Get() == 2 then
				once = true
				q.Bookkeeping.setLength(inst, 1, 5) -- 콜백 안 재진입 - 게이트 + 되감기 경로
			end
		end)
		:Subscribe()
	local _ = obs

	q.Bookkeeping.setLength(inst, 1, 2) -- 트리거: s2가 2로 Set되는 recompute
	assert(once, "the reentrant callback actually ran")
	assert(s2:Get() == 5, "position 2 rewound to the new base")
	assert(s3:Get() == 6, "position 3 followed")
	assert(q.Bookkeeping.getBookkeeping(inst).recomputeBlocker.Blocking == false, "reentry blocker released")
	print("PASS")
end

print()
print("=== 6. 캐시 무효화 — setLength(i)는 i까지 당기고, i 이전 캐시는 산다 ===")
do
	local q = newQuad()
	local inst = Instance.new("Frame")
	for i = 1, 4 do
		q.Bookkeeping.setOffsetSource(inst, i, q.None)
		q.Bookkeeping.setLength(inst, i, 1)
	end
	assert(q.Bookkeeping.getOffsetAt(inst, 4) == 3, "prefix cache built")
	local bk = q.Bookkeeping.getBookkeeping(inst)
	assert(bk.offsetCacheValidUpTo == 4, "cache valid to the pulled position")
	q.Bookkeeping.setLength(inst, 3, 7)
	-- 무효화는 둘 다 i까지 당긴다. setLength 꼬리의 동기 recompute는
	-- None 자리(발행 채널 없음)에서 캐시를 데우지 않으므로 캐시 커서는 당겨진
	-- 그대로 관측된다 - 값은 getOffsetAt이 온디맨드로 채워 답한다: 뒤 자리는 새
	-- 길이를 반영하고, i 이전 접두는 살아남은 캐시 그대로다.
	-- Ref: 2026-09-08 H-483
	assert(
		bk.offsetCacheValidUpTo == 3,
		"pulled to i and left there (flat recompute no longer warms the cache): " .. bk.offsetCacheValidUpTo
	)
	assert(q.Bookkeeping.getOffsetAt(inst, 4) == 9, "positions after i reflect the new length")
	assert(bk.offsetCacheValidUpTo == 4, "the pull refilled the cache on demand")
	assert(q.Bookkeeping.getOffsetAt(inst, 2) == 1, "positions before i kept their prefix")
	print("PASS")
end

print()
print("=== 7. H-229 패턴 — bk도 gchold 앵커: Destroy 후 부기 그래프 전체가 회수된다 ===")
do
	local q = newQuad()
	local weakProbe: { [number]: any } = setmetatable({}, { __mode = "v" }) :: any
	local function build(): any
		local inst = Instance.new("Frame")
		local len = q.Source(1)
		q.Bookkeeping.setOffsetSource(inst, 1, q.Source(-1))
		q.Bookkeeping.setLength(inst, 1, len, inst, Instance.new("Frame"))
		weakProbe[1] = q.Bookkeeping.getBookkeeping(inst)
		return inst
	end
	local inst = build()
	collectgarbage()
	collectgarbage()
	assert(weakProbe[1] ~= nil, "bk lives while the inst lives (gchold anchor)")
	inst:Destroy()
	inst = nil
	collectgarbage()
	collectgarbage()
	assert(weakProbe[1] == nil, "after Destroy the whole bookkeeping graph is collectable")
	print("PASS")
end

print()
print("=== 8. anchor 인자 — 길이 Observer의 생명주기는 부기 키가 아니라 앵커를 따른다 ===")
do
	local q = newQuad()
	local owner = Instance.new("Frame")
	local anchor = Instance.new("Frame")
	local len = q.Source(1)
	local s1, s2 = q.Source(-1), q.Source(-1)
	q.Bookkeeping.setOffsetSource(owner, 1, s1)
	q.Bookkeeping.setLength(owner, 1, len, anchor, anchor)
	q.Bookkeeping.setOffsetSource(owner, 2, s2)
	q.Bookkeeping.setLength(owner, 2, 1)
	len:Set(3)
	assert(s2:Get() == 3, "anchored observer drives recompute while the anchor lives")
	anchor:Destroy()
	len:Set(7)
	assert(s2:Get() == 3, "after the anchor dies the length observer no longer fires (canExecute gate)")
	print("PASS")
end

print()
print("=== 9. H-256 — 부기 진입점의 양의 정수 검증: 소수·음수·0·비숫자는 즉시 error ===")
do
	local q = newQuad()
	local owner = Instance.new("Frame")
	local bads: { any } = { 1.5, -1, 0, "1", 0 / 0 }
	for _, bad in bads do
		local errLine = 0
		local ok, err = pcall(function()
			errLine = (debug.info(1, "l") :: any) + 1
			q.Bookkeeping.setLength(owner, bad :: any, 1)
		end)
		assert(
			not ok and string.find(tostring(err), "positive integer", 1, true) ~= nil,
			`setLength rejects {tostring(bad)}: {tostring(err)}`
		)
		-- errorBeforeNearest(사용자 입력) - 부른 쪽(이 파일)을 blame
		-- Ref: H-282
		mock.assertBlamesUser(err, "spec.lengthoffset.luau", "gate blame", errLine) -- 내부-제외까지
		local ok2, err2 = pcall(function()
			q.Bookkeeping.setOffsetSource(owner, bad :: any, q.None)
		end)
		assert(
			not ok2 and string.find(tostring(err2), "positive integer", 1, true) ~= nil,
			`setOffsetSource rejects {tostring(bad)}: {tostring(err2)}`
		)
		-- setEmpty는 Dispatch 표면(표면 태그)이라 자기 앞에서 검증한다 - 안쪽 setOffsetSource가
		-- 던지면 nearest+1이 setEmpty 본문(quad 내부)을 blame하기 때문이다
		-- Ref: H-434 H-242 round3
		local err4Line = 0
		local ok4, err4 = pcall(function()
			err4Line = (debug.info(1, "l") :: any) + 1
			q.Bookkeeping.setEmpty(owner, bad :: any)
		end)
		assert(
			not ok4 and string.find(tostring(err4), "setEmpty: position must be a positive integer", 1, true) ~= nil,
			`setEmpty rejects {tostring(bad)}: {tostring(err4)}`
		)
		mock.assertBlamesUser(err4, "spec.lengthoffset.luau", "setEmpty gate blame", err4Line)
	end
	-- 오염이 전혀 안 남았는지 - 검증이 부기 변형 전에 있다
	local bk = q.Bookkeeping.getBookkeeping(owner)
	assert(bk.N == nil and bk.offsetCacheValidUpTo == 0, "rejected inputs left the bookkeeping untouched")
	-- 희소 양의 정수는 이 게이트를 통과한다 - 연속성은 recompute의 기존 error 몫
	q.Bookkeeping.setOffsetSource(owner, 3, q.None)
	local ok3, err3 = pcall(function()
		q.Bookkeeping.setLength(owner, 3, 0)
	end)
	assert(
		not ok3 and string.find(tostring(err3), "sourceList", 1, true) ~= nil,
		`contiguity is still recompute's own error, not this gate's: {tostring(err3)}`
	)
	assert(bk.N == 3, "the sparse position itself passed the gate before recompute objected")
	-- 공개 표면 셋째(getOffsetAt)도 같은 게이트 - 게이트가 없으면 0에서 cache[0](nil)을 돌려준다
	-- Ref: H-280
	local ok4, err4 = pcall(function()
		q.Bookkeeping.getOffsetAt(owner, 0)
	end)
	assert(
		not ok4 and string.find(tostring(err4), "positive integer", 1, true) ~= nil,
		`getOffsetAt gated too: {tostring(err4)}`
	)
	print("PASS")
end

print()
print(
	"=== 10. H-240의 원 재현(길이 Compute의 fn이 같은 owner의 앞자리를 setLength)은 round10 Q50 (a)부터 Compute 재진입 error다 — 그 fn이 중첩 recompute를 통해 자기 값을 다시 읽으므로 ==="
)
do
	-- Pins that the nested recompute does not re-run len2's fn inside itself (twice per generation).
	-- There are no read-window rewinds (cursor checks 1) 2), getOffsetAt's
	-- restart): a Compute length's fn that lowers a
	-- cursor is undefined (Compute purity). The defined rewind is spec 5 (the offset:Set window).
	-- Handler-author rule: a length Compute must not mutate its own owner's bookkeeping.
	-- Ref: 2026-10-06 Q50 H-240 Q171 (a) round14
	local q = newQuad()
	local inst = Instance.new("Frame")
	local s1 = q.Source(1)
	local src1, src2 = q.Source(-1), q.Source(-1)
	local poison = false
	local len2 = s1:Compute(function(x: any)
		if poison then
			poison = false
			q.Bookkeeping.setLength(inst, 1, 7)
		end
		return x:Get()
	end)
	q.Bookkeeping.setOffsetSource(inst, 1, src1)
	q.Bookkeeping.setLength(inst, 1, 1)
	q.Bookkeeping.setOffsetSource(inst, 2, src2)
	q.Bookkeeping.setLength(inst, 2, len2)
	assert(src1:Get() == 0 and src2:Get() == 1, "steady state (len2 == 1)")
	poison = true
	local ok, err = pcall(function()
		s1:Set(2)
	end)
	assert(
		not ok and string.find(tostring(err), "State: Compute fn is already running for this value", 1, true) ~= nil,
		"self-read through the nested recompute is the Q50 cycle error: " .. tostring(err)
	)
	print("PASS")
end

print()
print()
print(
	"=== 11. 5순회 H-392/H-397 — setOffsetSource는 부기를 만지기 전에 source를 읽는다(H-256 (a)); getOffsetAt은 N+1 너머를 사용자 입력 에러로 ==="
)
do
	local q = newQuad()
	local inst = Instance.new("Frame")
	local okBad = pcall(function()
		q.Bookkeeping.setOffsetSource(inst, 1, {} :: any) -- not a Source and not None
	end)
	assert(not okBad, "a non-Source offset target errors")
	-- bookkeeping untouched - pins the case where `sourceList[1]` held the bad table and
	-- the next setLength died inside recomputeBlocker:On(), freezing the owner
	-- Ref: H-392
	assert(
		(q :: any).Bookkeeping.getBookkeeping(inst).sourceList[1] == nil,
		"nothing was written before the read raised"
	)
	q.Bookkeeping.setOffsetSource(inst, 1, q.None)
	q.Bookkeeping.setLength(inst, 1, 5)
	assert(q.Bookkeeping.getOffsetAt(inst, 2) == 5, "offset arithmetic works after the rejected call")
	local s = q.Source(-1)
	q.Bookkeeping.setOffsetSource(inst, 1, s)
	assert(s:Get() == 0, "a real Source still gets its offset")
	-- N+1 is the last legal query; past it is user input, blamed here - not "bookkeeping is broken"
	assert(q.Bookkeeping.getOffsetAt(inst, 2) == 5, "N+1 legal")
	local errFarLine = 0
	local okFar, errFar = pcall(function()
		errFarLine = (debug.info(1, "l") :: any) + 1
		q.Bookkeeping.getOffsetAt(inst, 3)
	end)
	assert(
		not okFar
			and string.find(tostring(errFar), "past N+1", 1, true) ~= nil
			and string.find(tostring(errFar), "skipped its position registration", 1, true) ~= nil,
		"past N+1 names both causes (range / missing registration): " .. tostring(errFar)
	)
	-- The same range fault through the sibling surface `setOffsetSource`
	-- blames the caller too (pins nearest landing on Bookkeeping.luau itself)
	-- Ref: H-408
	local errViaLine = 0
	local okVia, errVia = pcall(function()
		errViaLine = (debug.info(1, "l") :: any) + 1
		q.Bookkeeping.setOffsetSource(inst, 5, q.Source(0))
	end)
	assert(
		not okVia and string.find(tostring(errVia), "past N+1", 1, true) ~= nil,
		"setOffsetSource past N+1 errors with the range message: " .. tostring(errVia)
	)
	mock.assertBlamesUser(
		errVia,
		"spec.lengthoffset.luau",
		"range error via setOffsetSource blames the caller",
		errViaLine
	)
	mock.assertBlamesUser(errFar, "spec.lengthoffset.luau", "getOffsetAt range blame", errFarLine)
	print("PASS")
end

print(
	"=== 12. 회신 3차(2026-09-07) — Q13 (b) setOffsetSource의 source 게이트(Source | None), Q15 (a) setLength 길이 도메인: 상수는 등록 시, State는 읽을 때(비음수 정수) ==="
)
do
	local q = newQuad()
	local inst = mock.Instance.new("Frame")
	local errSLine = 0
	local okS, errS = pcall(function()
		errSLine = (debug.info(1, "l") :: any) + 1
		q.Bookkeeping.setOffsetSource(
			inst,
			1,
			{
				Get = function()
					return 0
				end,
			} :: any
		)
	end)
	assert(
		not okS and string.find(tostring(errS), "source must be a Source<number> or None", 1, true) ~= nil,
		"plain table rejected: " .. tostring(errS)
	)
	mock.assertBlamesUser(errS, "spec.lengthoffset.luau", "setOffsetSource gate blame", errSLine)
	for _, bad in { -1, 1.5, "3" } :: { any } do
		local errLine = 0
		local ok, err = pcall(function()
			errLine = (debug.info(1, "l") :: any) + 1
			q.Bookkeeping.setLength(inst, 1, bad)
		end)
		assert(
			not ok and string.find(tostring(err), "length must be a non-negative integer", 1, true) ~= nil,
			`setLength rejects {tostring(bad)}: {tostring(err)}`
		)
		mock.assertBlamesUser(err, "spec.lengthoffset.luau", "setLength domain blame", errLine)
	end
	q.Bookkeeping.setOffsetSource(inst, 1, q.None)
	q.Bookkeeping.setLength(inst, 1, 0) -- zero is legal
	local len = q.Source(2)
	q.Bookkeeping.setOffsetSource(inst, 2, q.None)
	q.Bookkeeping.setLength(inst, 2, len)
	assert(q.Bookkeeping.getOffsetAt(inst, 3) == 2, "State length contributes")
	local errRLine = 0
	local okR, errR = pcall(function()
		errRLine = (debug.info(1, "l") :: any) + 1
		len:Set(-4) -- the length observer validates BEFORE recomputing
	end)
	assert(
		not okR and string.find(tostring(errR), "length must be a non-negative integer", 1, true) ~= nil,
		"State length checked in its observer: " .. tostring(errR)
	)
	mock.assertBlamesUser(errR, "spec.lengthoffset.luau", "State length blame is the :Set line", errRLine)
	-- The throw happened outside the recomputeBlocker window - the owner is NOT frozen
	-- Ref: H-445 round3
	len:Set(3)
	assert(q.Bookkeeping.getOffsetAt(inst, 3) == 3, "offsets keep flowing after the rejected value")
	print("PASS")
end

print(
	"=== 13. 탐사 A H-472 — recompute의 sourceList nil 메시지가 빠뜨린 등록 절반(setOffsetSource)을 짚는다(H-427 lengthList 형제와 대칭) ==="
)
do
	local q = newQuad()
	-- A leaf that registers only half of the bookkeeping pair.
	-- Ref: H-39
	q.Dispatch.addHandler({ -- a leaf that registers only half
		name = "BadLeaf",
		isHandlable = function(_i: any, k: any, v: any): boolean
			return type(k) == "number" and v == "bad-leaf"
		end,
		priority = q.Dispatch.HANDLER_PRIORITY_NORMAL,
		process = function(inst: any, k: any): any
			q.Bookkeeping.setLength(inst, k, 1)
			return q.Void
		end,
	})
	local ok, err = pcall(function()
		q.Dispatch.drive(Instance.new("Frame"), { "bad-leaf" })
	end)
	assert(
		not ok and string.find(tostring(err), "setLength without setOffsetSource?", 1, true) ~= nil,
		"mirror named: " .. tostring(err)
	)
	print("PASS")
end

print()
print()
print(
	"=== 14. 2026-09-08 감사 A-3 — H-483 None 분기 + 되감기: 커서가 None 자리로 내려가도 그 자리부터 다시 돈다 ==="
)
do
	-- 5절, 10절은 모든 자리가 Source라 None 분기(검사 1) 생략, 커서만 전진)를
	-- 되감기 경로에서 밟지 않는다. 여기선 None과 Source를 섞고, 재진입 setLength가
	-- 커서를 정확히 None 자리(2)로 내린다 - 검사 2) 가 잡아 i=2에서 재개하고, None 분기는
	-- 진입 스냅샷 뒤 사용자 코드 창 없이 커서만 올린 뒤 뒤 Source들이 새 베이스로 Set된다.
	-- Ref: H-483
	local q = newQuad()
	local inst = Instance.new("Frame")
	local src1, src3, src5 = q.Source(-1), q.Source(-1), q.Source(-1)
	q.Bookkeeping.setOffsetSource(inst, 1, src1)
	q.Bookkeeping.setLength(inst, 1, 1)
	q.Bookkeeping.setOffsetSource(inst, 2, q.None)
	q.Bookkeeping.setLength(inst, 2, 1)
	q.Bookkeeping.setOffsetSource(inst, 3, src3)
	q.Bookkeeping.setLength(inst, 3, 1)
	q.Bookkeeping.setOffsetSource(inst, 4, q.None)
	q.Bookkeeping.setLength(inst, 4, 1)
	q.Bookkeeping.setOffsetSource(inst, 5, src5)
	q.Bookkeeping.setLength(inst, 5, 1)
	assert(src1:Get() == 0 and src3:Get() == 2 and src5:Get() == 4, "steady state (mixed None/Source)")

	local once = false
	local obs = (src3 :: any)
		:Observer(function()
			if not once and src3:Get() == 3 then
				once = true
				q.Bookkeeping.setLength(inst, 2, 5) -- 커서를 None 자리 2로 내림 (재진입 -> 게이트 + 되감기)
			end
		end)
		:Subscribe()
	local _ = obs

	q.Bookkeeping.setLength(inst, 1, 2) -- 트리거: src3이 3으로 Set되는 recompute
	assert(once, "the reentrant callback actually ran")
	assert(src3:Get() == 7, `position 3 rewound through the None slot: 2 + 5 (got {src3:Get()})`)
	assert(src5:Get() == 9, `position 5 followed: 7 + 1 + 1 (got {src5:Get()})`)
	assert(q.Bookkeeping.getOffsetAt(inst, 4) == 8, "on-demand read of a None position after the rewind")
	local bk = q.Bookkeeping.getBookkeeping(inst)
	assert(bk.offsetSetUpTo == 5 and not bk.recomputeBlocker.Blocking, "the pass completed cleanly (no frozen blocker)")
	print("PASS")
end

print(
	"=== round13 Q151 (가) (2026-10-01) — State 길이의 초기값도 부기를 쓰기 전에 검사: 거부된 등록은 lengthList·N·오프셋을 건드리지 않고, 같은 자리에 유효한 State를 다시 등록하면 흐른다 ==="
)
do
	local q = newQuad()
	local inst = mock.Instance.new("Frame")
	for i = 1, 4 do
		q.Bookkeeping.setOffsetSource(inst, i, q.None)
	end
	q.Bookkeeping.setLength(inst, 1, 1)
	local bad = q.Source(-1)
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Bookkeeping.setLength(inst, 2, bad)
	end)
	assert(
		not ok
			and string.find(
					tostring(err),
					"Quad0021 Bookkeeping.setLength: length must be a non-negative integer (got -1)",
					1,
					true
				)
				~= nil,
		tostring(err)
	)
	mock.assertBlamesUser(err, "spec.lengthoffset.luau", "blames the setLength line", errLine)
	local bk = q.Bookkeeping.getBookkeeping(inst)
	assert(
		bk.lengthList[2] == nil and bk.N == 1 and bk.observers[2] == nil,
		"no bookkeeping written for the rejected registration"
	)
	local good = q.Source(2)
	q.Bookkeeping.setLength(inst, 2, good)
	q.Bookkeeping.setLength(inst, 3, 1)
	assert(
		q.Bookkeeping.getOffsetAt(inst, 4) == 4,
		"a valid State at the same position registers, offsets unpolluted: "
			.. tostring(q.Bookkeeping.getOffsetAt(inst, 4))
	)
	bad:Set(3)
	assert(q.Bookkeeping.getOffsetAt(inst, 4) == 4, "the rejected State left no observer behind")
	good:Set(5)
	assert(q.Bookkeeping.getOffsetAt(inst, 4) == 7, "and keeps flowing")
	print("PASS")
end

print()
print(
	"=== round14 (2026-10-02 사용자 — Effect와 같은 한도) — 부기 되감기 한 패스 1만 회 상한(Quad0267): 발산하는 고리는 멈추고, 수렴하는 고리·긴 목록은 그대로 ==="
)
do
	-- (a) divergent: position 2's offset subscriber flips position 1's length on every value it
	-- sees - each flip lowers the cursor below 2, the pass rewinds, re-Sets position 2, and so on.
	local q = newQuad()
	local inst = Instance.new("Frame")
	local s1, s2, s3 = q.Source(-1), q.Source(-1), q.Source(-1)
	q.Bookkeeping.setOffsetSource(inst, 1, s1)
	q.Bookkeeping.setLength(inst, 1, 1)
	q.Bookkeeping.setOffsetSource(inst, 2, s2)
	q.Bookkeeping.setLength(inst, 2, 1)
	q.Bookkeeping.setOffsetSource(inst, 3, s3)
	q.Bookkeeping.setLength(inst, 3, 1)
	local armed, runs = false, 0
	local obs = (s2 :: any)
		:Observer(function()
			if armed then
				runs += 1
				q.Bookkeeping.setLength(inst, 1, if s2:Get() == 2 then 1 else 2)
			end
		end)
		:Subscribe()
	local _ = obs
	armed = true
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Bookkeeping.setLength(inst, 1, 2) -- the user line that starts the pass
	end)
	assert(
		not ok
			and string.find(
					tostring(err),
					"Quad0267 Bookkeeping.recompute: rewound 10000 times in one pass",
					1,
					true
				)
				~= nil,
		tostring(err)
	)
	mock.assertBlamesUser(err, "spec.lengthoffset.luau", "blames the line that started the pass", errLine)
	-- negative control on the count: the subscriber ran past the limit, not earlier
	assert(runs > 10000 and runs <= 10002, `stopped at the limit (subscriber runs: {runs})`)
end
do
	-- (b) convergent: a subscriber that adjusts a length a few hundred times and then settles -
	-- every rewind below the limit is the defined path, the pass completes.
	local q = newQuad()
	local inst = Instance.new("Frame")
	local s1, s2 = q.Source(-1), q.Source(-1)
	q.Bookkeeping.setOffsetSource(inst, 1, s1)
	q.Bookkeeping.setLength(inst, 1, 1)
	q.Bookkeeping.setOffsetSource(inst, 2, s2)
	q.Bookkeeping.setLength(inst, 2, 1)
	local armed, runs = false, 0
	local obs = (s2 :: any)
		:Observer(function()
			if armed and s2:Get() < 500 then
				runs += 1
				q.Bookkeeping.setLength(inst, 1, s2:Get() + 1)
			end
		end)
		:Subscribe()
	local _ = obs
	armed = true
	q.Bookkeeping.setLength(inst, 1, 2)
	assert(s2:Get() == 500 and runs == 498, `converged after {runs} rewinds at offset {s2:Get()}`)
	assert(not q.Bookkeeping.getBookkeeping(inst).recomputeBlocker.Blocking, "pass completed")
end
do
	-- (c) iterations are not rewinds: one batched pass over 12000 positions raises nothing.
	local q = newQuad()
	local inst = Instance.new("Frame")
	local blocker = (q.Bookkeeping :: any)._getBlocker(inst)
	blocker:On()
	local last: any
	for i = 1, 12000 do
		last = q.Source(-1)
		q.Bookkeeping.setOffsetSource(inst, i, last)
		q.Bookkeeping.setLength(inst, i, 1)
	end
	blocker:OffWithoutEmit()
	local bk = q.Bookkeeping.getBookkeeping(inst);
	(q.Bookkeeping :: any)._recompute(inst, bk)
	assert(last:Get() == 11999 and bk.offsetSetUpTo == 12000, "a long ordinary pass is not capped")
end
do
	-- (d) the user-level shape: a sibling Slot's Offset observer flips the Slot before it on every value
	local q: any = newQuad()
	local a, b = q.Slot(), q.Slot()
	local host = Instance.new("Frame")
	q.Dispatch.drive(host, { a, b })
	local armed = false
	local obs = b.Offset
		:Observer(function()
			if armed then
				if b.Offset:Get() == 0 then
					a:Add(Instance.new("Frame"))
				else
					a:Remove(1)
				end
			end
		end)
		:Subscribe()
	local _ = obs
	armed = true
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		a:Add(Instance.new("Frame")) -- the user's CRUD line
	end)
	assert(not ok and string.find(tostring(err), "Quad0267", 1, true) ~= nil, tostring(err))
	mock.assertBlamesUser(err, "spec.lengthoffset.luau", "Slot Offset flip blames the CRUD line", errLine)
	print("PASS")
end

print()
print(
	"=== round14 Q154 — 되감기 한도는 자리 계산 한 번의 것: 수렴하는 고리가 여러 번의 계산에 걸쳐 합쳐서 1만 번 넘게 되감아도 던지지 않는다 ==="
)
-- Contract: core/06 `slot.Offset` (one offset pass that rewinds more than 10,000 times raises `Quad0267`),
-- errors/02 Quad0267. The section above pins the limit inside ONE pass ((a) divergent,
-- (b) convergent, (c) a long pass without rewinds); this pins that the count starts over with every
-- pass. Mutant: the rewind counter kept on the owner's bookkeeping.
-- Ref: round14 explore E K10b
do
	local q = newQuad()
	local inst = Instance.new("Frame")
	local s1, s2 = q.Source(-1), q.Source(-1)
	q.Bookkeeping.setOffsetSource(inst, 1, s1)
	q.Bookkeeping.setLength(inst, 1, 1)
	q.Bookkeeping.setOffsetSource(inst, 2, s2)
	q.Bookkeeping.setLength(inst, 2, 1)
	-- the (b) shape: position 2's offset subscriber grows position 1 until the offset reaches `target`
	local target, runs = 0, 0
	local obs = (s2 :: any)
		:Observer(function()
			if s2:Get() < target then
				runs += 1
				q.Bookkeeping.setLength(inst, 1, s2:Get() + 1)
			end
		end)
		:Subscribe()
	local _ = obs
	for pass = 1, 25 do
		target = pass * 500
		q.Bookkeeping.setLength(inst, 1, s2:Get() + 1) -- the user line that starts this pass (~500 rewinds)
		assert(s2:Get() == target, `pass {pass} converged at {s2:Get()}`)
	end
	assert(runs > 10000, `the passes rewound {runs} times in all`)
	assert(not q.Bookkeeping.getBookkeeping(inst).recomputeBlocker.Blocking, "every pass completed")
	print("PASS")
end

print()
print("=== ALL PASS ===")
