--[[
	Tag 계약 - 값 API(`base/tag-plan.md` "값 모양") +
	TagFallbackHandler 참조 카운트(같은 문서 "메커니즘" 절: addTag는 process,
	removeTag는 retractor, 위치(k) 기준 홀더 집합, 배치 호출, 깜빡임 방지) +
	미주입 스텁 안내 에러. mock의 tag op(`installTagAttrOps`)와 호출
	로그로 "실제 엔진 호출은 진짜 바뀐 이름에만"을 직접 관측한다.
	Ref: M10 round16 spike
]]

local Quad = require("../src")
local mock = require("./mock")
local newQuad = mock.newQuad
local Instance = mock.Instance

print("=== 1. 값 API — immutable clone 체이닝, Merged 합집합, 빈 Tag 유효 ===")
do
	local q = newQuad()
	local a = q.Tag("selected", "primary")
	assert(q.isTag(a), "brand")
	assert(a:Contains("selected") and a:Contains("primary") and not a:Contains("x"), "Contains")
	local b = a:Added("hover")
	assert(b ~= a and b:Contains("hover") and not a:Contains("hover"), "Added clones — original untouched")
	local c = b:Removed({ "selected", "primary" })
	assert(c:Contains("hover") and not c:Contains("selected"), "Removed takes {string} too")
	local d = a:Added({ "x", "y" })
	assert(d:Contains("x") and d:Contains("y"), "Added takes {string}")
	local m = q.Tag.Merged(a, c)
	assert(m:Contains("selected") and m:Contains("primary") and m:Contains("hover"), "Merged = lossless union")
	assert(q.isTag(q.Tag()), "empty Tag is valid")
	local n = 0
	for name, present in a do -- iterates with `__iter`
		local s: string = name
		assert(type(s) == "string" and present == true, "__iter yields (name, true)")
		n += 1
	end
	assert(n == 2, "__iter walks exactly the held names")
	assert((a :: any).Names == nil, "the :Names() method is gone")
	assert(a:Apply(function(self: any)
		return self:Contains("selected")
	end) == true, "Apply sugar")
	assert(not pcall(function()
		(a :: any).x = 1
	end), "frozen")
	print("PASS")
end

print()
print("=== 2. 미주입 스텁 — 백엔드 없는 quad에서 Tag를 걸면 안내 에러(blame은 사용자 줄) ===")
do
	local q = Quad.NewModule()
	-- mockProvider가 tag op까지 심으므로(installLifetime은
	-- 그 위임 래퍼) "생명주기만 설치"가 불가능하다 - 모듈 자신의 스텁을
	-- 붙잡아 뒀다가 프로바이더 설치 뒤 그 op만 되돌린다(Tag.luau는
	-- `module.Backend.addTag`를 호출 시점에 읽는다). 그래야 디스패치 경유
	-- blame 경로(핸들러 프레임을 지나 사용자 줄까지)가 계속 검증된다.
	-- Ref: M10 engine axis, H-174, integration review
	local stub = q.Backend.addTag
	mock.installLifetime(q)
	q.Backend.addTag = stub
	local inst = Instance.new("Frame")
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		q.Dispatch.drive(inst, { q.Tag("a") })
	end)
	assert(not ok, "must error without a backend")
	assert(string.find(tostring(err), "addTag is not available", 1, true) ~= nil, "guidance message: " .. tostring(err))
	mock.assertBlamesUser(err, "spec.tag.luau", "stub blame", errLine)
	-- 생성자, 합성 검증도 사용자 줄을 blame(표면 태깅)
	-- Ref: H-238 integration audit 2
	local errCLine = 0
	local okC, errC = pcall(function()
		errCLine = (debug.info(1, "l") :: any) + 1
		q.Tag(123 :: any) -- deliberate misuse (runtime gate); luau-lsp 1.70.1 rejects it statically
	end)
	assert(
		not okC and string.find(tostring(errC), "names must be strings", 1, true) ~= nil,
		"constructor validates: " .. tostring(errC)
	)
	mock.assertBlamesUser(errC, "spec.tag.luau", "constructor blame", errCLine)
	-- Removed도 Added와 같은 검증 - 비문자열은 조용한 no-op이 아니다
	-- Ref: H-344 handover review
	local errRLine = 0
	local okR, errR = pcall(function()
		errRLine = (debug.info(1, "l") :: any) + 1
		q.Tag("a"):Removed(123 :: any)
	end)
	assert(
		not okR and string.find(tostring(errR), "names must be strings", 1, true) ~= nil,
		"Removed validates: " .. tostring(errR)
	)
	mock.assertBlamesUser(errR, "spec.tag.luau", "Removed blame", errRLine)
	-- A nil ARGUMENT is "nothing" -`Added`/`Removed`/constructor slots/`Merged` slots;
	-- the immutable idiom `tag:Added(if cond then "x" else nil)` stays an expression that must be assigned
	-- Ref: 2026-09-21
	local nilAdded = q.Tag("a"):Added(nil)
	assert(nilAdded:Contains("a") and not nilAdded:Contains("x"), "Added(nil) = clone with nothing added")
	local nilRemoved = q.Tag("a"):Removed(nil)
	assert(nilRemoved:Contains("a"), "Removed(nil) = clone with nothing removed")
	local cond = false
	local chained = q.Tag("Card"):Added(if cond then "Even" else nil):Removed(if cond then nil else "Card")
	assert(not chained:Contains("Even") and not chained:Contains("Card"), "conditional chaining reads left to right")
	-- 통합 리뷰: 리스트 안 nil 구멍은 여전히 에러(테이블은 nil을 못 담아 뒤가 조용히 잘린다) - 인자 슬롯은 개수가 정확해 무시
	local slotTag = q.Tag("a", nil, "c")
	assert(slotTag:Contains("a") and slotTag:Contains("c"), "a nil vararg slot is nothing — names after it are kept")
	local okH, errH = pcall(function()
		q.Tag({ "a", nil, "c" } :: any) -- deliberate misuse; luau-lsp 1.70.1 rejects it statically
	end)
	assert(
		not okH and string.find(tostring(errH), "nil holes", 1, true) ~= nil,
		"a nil HOLE in a list is still a validation error: " .. tostring(errH)
	)
	assert(q.Tag.Merged(q.Tag("a"), nil, q.Tag("b")):Contains("b"), "Merged skips nil slots")
	local okCn = pcall(function()
		return q.Tag("a"):Contains(nil :: any)
	end)
	assert(not okCn, "Contains(nil) stays an error (H-468)")
	local errMLine = 0
	local okM, errM = pcall(function()
		errMLine = (debug.info(1, "l") :: any) + 1
		q.Tag.Merged(q.Tag("a"), 42 :: any) -- :: any - 타입이 잡는 걸 런타임 경로로 밀어 blame 검증
	end)
	assert(not okM, "Merged validates")
	mock.assertBlamesUser(errM, "spec.tag.luau", "Merged blame", errMLine)
	-- A Source / AttrKey / hash table / nil-hole list must not pass
	-- `ipairs` as an EMPTY list (silent no-op) - validation errors. A Tag VALUE
	-- is not in this set: `names` is `string | Tag | { names }` everywhere, see the positives below.
	-- Ref: H-380, 2026-09-07 archive/surveys/2026-09-07-source-layout-plan.md 3 (b)
	local a = q.Tag("alpha")
	for label, bad in
		{
			source = q.Source(1),
			attrKey = q.AttrKey("k"),
			hash = { gamma = true },
			hole = { "b", nil, "c" },
			nested = { "b", { 42 } },
		} :: { [string]: any }
	do
		local errLLine = 0
		local okL, errL = pcall(function()
			errLLine = (debug.info(1, "l") :: any) + 1
			a:Added(bad)
		end)
		assert(
			not okL and string.find(tostring(errL), "names must be strings", 1, true) ~= nil,
			label .. " is not a name list: " .. tostring(errL)
		)
		mock.assertBlamesUser(errL, "spec.tag.luau", label .. " blame", errLLine)
		assert(not pcall(function()
			a:Removed(bad)
		end), label .. ": Removed validates too")
		assert(not pcall(function()
			q.Tag(bad)
		end), label .. ": constructor validates too")
	end
	assert(
		a:Added({ "b", "c" }):Contains("c") and not a:Added({}):Contains("b"),
		"a real {string} list (and an empty one) still works"
	)
	-- The three shapes through every door - constructor, Added, Removed -
	-- and nested to any depth; Tag.Merged stays the Tags-only strict spelling
	-- Ref: 2026-09-07 source-layout-plan 3 (b)
	local g = q.Tag("gamma", "delta")
	local mixed = q.Tag(a, "x", { "y", g, { "w" } }, { "list", "only" })
	for _, name in { "alpha", "x", "y", "gamma", "delta", "w", "list", "only" } do
		assert(mixed:Contains(name), "constructor flattens strings, Tags and nested lists: " .. name)
	end
	assert(q.Tag({ "a", "b" }):Contains("b"), "constructor takes a list directly (H-389 reversed)")
	assert(
		a:Added(g):Contains("delta") and a:Added({ g, "z" }):Contains("z"),
		"Added takes a Tag / a list holding a Tag"
	)
	assert(
		not mixed:Removed(g):Contains("gamma") and mixed:Removed({ "x", g }):Contains("alpha"),
		"Removed takes the same union"
	)
	assert(not pcall(function()
		q.Tag.Merged(g, "x" :: any)
	end), "Merged stays Tags-only")
	-- An empty name is rejected at the surface, not inside the engine op
	-- Ref: H-417 G-01 external review
	-- each case records its own line just before the call it expects to raise
	local errELine = 0
	for label, f in
		{
			ctor = function()
				errELine = (debug.info(1, "l") :: any) + 1
				q.Tag("")
			end,
			added = function()
				errELine = (debug.info(1, "l") :: any) + 1
				a:Added("")
			end,
			list = function()
				errELine = (debug.info(1, "l") :: any) + 1
				a:Added({ "b", "" })
			end,
		} :: { [string]: () -> () }
	do
		local okE, errE = pcall(f)
		assert(
			not okE and string.find(tostring(errE), "empty string", 1, true) ~= nil,
			label .. ": empty tag name rejected: " .. tostring(errE)
		)
		mock.assertBlamesUser(errE, "spec.tag.luau", label .. " empty-name blame", errELine)
	end
	-- The metatable message names the shape, the plain-branded
	-- message names its kind - neither mentions a metatable it has not got
	-- Ref: H-389 (ii) (iii)
	local _, errMT = pcall(function()
		a:Added(setmetatable({ "b" }, {}) :: any)
	end)
	assert(
		string.find(tostring(errMT), "table with a metatable", 1, true) ~= nil,
		"non-Tag metatable table: shape message: " .. tostring(errMT)
	)
	local _, errAK = pcall(function()
		a:Added(q.AttrKey("k") :: any)
	end)
	assert(
		string.find(tostring(errAK), "AttrKey/Mapper descriptor", 1, true) ~= nil
			and string.find(tostring(errAK), "metatable", 1, true) == nil,
		"plain-branded value: names its kind, not a metatable it has not got (5순회): " .. tostring(errAK)
	)
	assert((a :: any).__quadTag == true, "TagMarker field readable (H-300)")
	print("PASS")
end

local function newTagQuad(log: { string }?)
	local q = newQuad()
	mock.installTagAttrOps(q, log)
	return q
end

print()
print("=== 3. process/retractor 왕복 — Tag(A)→Tag(B) 깜빡임 방지, Tag(A)→nil 전량 제거 ===")
do
	local log: { string } = {}
	local q = newTagQuad(log)
	local inst = Instance.new("Frame")
	local src = q.Source(q.Tag("a", "b"))
	q.Dispatch.drive(inst, { src })
	assert(table.concat(mock.getTags(inst), ",") == "a,b", "initial names applied")
	assert(#log == 1 and log[1] == "addTag:a,b", "one batched addTag: " .. table.concat(log, " | "))

	src:Set(q.Tag("b", "c")) -- a 빠지고 c 들어옴, b 생존
	assert(table.concat(mock.getTags(inst), ",") == "b,c", "diffed to b,c")
	-- 진짜 바뀐 이름에만 엔진 호출: remove a -> add c (b는 어느 쪽에도 없음)
	assert(
		#log == 3 and log[2] == "removeTag:a" and log[3] == "addTag:c",
		"no flicker on survivor: " .. table.concat(log, " | ")
	)

	src:Set(nil) -- 핸들러 교체(NilHandler) - 전량 제거
	assert(#mock.getTags(inst) == 0, "all names removed on nil")
	assert(log[4] == "removeTag:b,c", "batched removal: " .. table.concat(log, " | "))
	print("PASS")
end

print()
print("=== 4. 참조 카운트 — 겹친 이름·같은 객체 재사용(위치 기준)이 합집합으로 안전 ===")
do
	local log: { string } = {}
	local q = newTagQuad(log)
	local inst = Instance.new("Frame")
	local SHARED = q.Tag("a") -- immutable 재사용 관례 - 두 위치에 같은 객체
	local s1 = q.Source(SHARED)
	local s2 = q.Source(q.Tag("a", "b"))
	q.Dispatch.drive(inst, { s1, s2 })
	assert(table.concat(mock.getTags(inst), ",") == "a,b", "union")
	assert(
		log[1] == "addTag:a" and log[2] == "addTag:b",
		"second position adds only the new name: " .. table.concat(log, " | ")
	)

	s2:Set(q.Tag()) -- 위치 2가 a,b를 놓음 - a는 위치 1이 아직 잡고 있다
	assert(table.concat(mock.getTags(inst), ",") == "a", "a survives via position 1")
	assert(log[3] == "removeTag:b", "only b actually removed: " .. table.concat(log, " | "))

	s1:Set(q.Tag()) -- 마지막 홀더가 놓음
	assert(#mock.getTags(inst) == 0, "now a is gone too")
	assert(log[4] == "removeTag:a", "refcounted removal: " .. table.concat(log, " | "))
	print("PASS")
end

print()
print("=== 5. H-39 부기 — Tag를 자식보다 앞에 둬도 recompute가 죽지 않는다 ===")
do
	local q = newTagQuad()
	local inst = Instance.new("Frame")
	local sources = {}
	local leafLog: { string } = {}
	mock.addSpecLeaf(q, sources, leafLog) -- 문자열 leaf(자리 기여 1)
	q.Dispatch.drive(inst, { q.Tag("card"), "child" }) -- Tag 앞, leaf 뒤
	-- Tag 자리(k=1)가 None/0으로 등록됐으므로 offset 산술이 성립한다
	assert(q.Bookkeeping.getOffsetAt(inst, 2) == 0, "Tag contributes 0 to the offset math")
	print("PASS")
end

print()
print("=== 6. 같은 객체 재발행(no-op emit) — 홀더 유지, 엔진 호출 0 ===")
do
	local log: { string } = {}
	local q = newTagQuad(log)
	local inst = Instance.new("Frame")
	local t = q.Tag("a")
	local src = q.Source(t)
	q.Dispatch.drive(inst, { src })
	local before = #log
	src:Set(t) -- 같은 immutable 객체 - retractor가 v == nextValue로 순수 스킵
	src:Emit()
	assert(#log == before, "no engine calls on identical re-emission: " .. table.concat(log, " | "))
	assert(table.concat(mock.getTags(inst), ",") == "a", "state intact")
	print("PASS")
end

print(
	"=== Gemini 5차 G-20 — Contains는 가변인자(전부 있으면 true, 0개는 true), nil/비문자열은 에러(Q32, H-468) ==="
)
do
	local q = newQuad()
	local t = q.Tag("a", "b")
	assert(t:Contains("a") and t:Contains("a", "b") and not t:Contains("a", "c") and t:Contains(), "vararg membership")
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		return t:Contains(nil)
	end)
	assert(
		not ok
			and string.find(tostring(err), "Tag:Contains: names must be strings (got nil at argument 1)", 1, true)
				~= nil,
		"Contains(nil) errors: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.tag.luau", "Contains(nil) blame", errLine)
	local ok2, err2 = pcall(function()
		return t:Contains("a", 5)
	end)
	assert(
		not ok2 and string.find(tostring(err2), "got number at argument 2", 1, true) ~= nil,
		"Contains non-string errors: " .. tostring(err2)
	)
	print("PASS")
end

print()
print()
print("=== 7. 2026-09-08 2차 감사 H-497 — Tag:Apply(비함수)는 표면 에러(옛: Tag.luau VM 에러) ===")
do
	local q = newQuad()
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		return q.Tag("a"):Apply(5)
	end)
	assert(
		not ok and string.find(tostring(err), "Tag: Apply factory must be a function (got number)", 1, true) ~= nil,
		"gate: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.tag.luau", "Tag:Apply gate", errLine)
	assert(q.Tag("a"):Apply(function(t)
		return t
	end) ~= nil, "function factory still works")
	print("PASS")
end

print("=== ALL PASS ===")
