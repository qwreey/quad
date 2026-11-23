--[[
	quad-error contract - the assertions of the original experiment file, kept as a
	standing spec.
	Level tags are layer numbers; errorAt blames the line *inside* the
	outermost frame tagged with the layer, errorBefore blames that frame's
	caller. Untagged functions are layer 0; no match falls back to the raise
	site. The tag map is weak-keyed.
	Ref: H-231 round12
]]

local QuadError = require("../luau_packages/quad_error")
local mock = require("./mock")
-- One shared blame helper instead of per-spec copies.
-- Ref: H-282
local assertBlamesUser = mock.assertBlamesUser

-- 네임스페이스 형태(사본 분리 문제): 유틸은 상태 없는 생성자,
-- 태그 맵은 네임스페이스 인스턴스에 산다. 여기선 자체 네임스페이스로 계약만 검증.
-- Ref: H-231
local Err = QuadError.new()

-- strict 모드에서 `collectgarbage`는 선언 안 된 전역 - 표준 luau CLI엔 있다(Roblox엔 없음)
local collectgarbage = (_G :: any).collectgarbage :: () -> ()

-- The current line is read with debug.info(1, "l") at each use site, not through a helper: under -O2
-- a local helper is inlined and debug.info(2) then no longer names the caller.

local function assertBlames(err: any, wantLine: number, wantMsg: string)
	local msg = tostring(err)
	assert(
		string.find(msg, `:{wantLine}: {wantMsg}`, 1, true) ~= nil,
		`error should blame line {wantLine}: got "{msg}"`
	)
end

print("=== 1. errorAt — 태그된 프레임 **안**의 줄을 blame ===")
do
	local F = {} -- tagged functions live in fields like quad's own surfaces: -O2 inlines local functions and drops their tags
	local raiseLine = 0
	local callLine = 0
	function F.inner()
		raiseLine = (debug.info(1, "l") :: any) + 1
		Err.errorAt("boom-inner", 4)
	end
	Err.setFuncLevel(4, F.inner)
	function F.outer()
		F.inner()
	end
	Err.setFuncLevel(3, F.outer)

	local ok, err = pcall(F.outer)
	assert(not ok, "errorAt raises")
	assertBlames(err, raiseLine, "boom-inner") -- 레이어 4(=inner) 안의 errorAt 호출 줄

	-- 레이어 3(=outer)을 겨냥하면 outer 안(inner를 부른 줄)이 blame
	function F.inner3()
		Err.errorAt("boom-outer", 3)
	end
	Err.setFuncLevel(4, F.inner3)
	function F.outer3()
		callLine = (debug.info(1, "l") :: any) + 1
		F.inner3()
	end
	Err.setFuncLevel(3, F.outer3)
	local ok3, err3 = pcall(F.outer3)
	assert(not ok3, "outer-layer target raises")
	assertBlames(err3, callLine, "boom-outer")
	print("PASS")
end

print()
print("=== 2. errorBefore — 태그된 프레임의 **호출부**를 blame ===")
do
	local F = {} -- tagged functions live in fields like quad's own surfaces: -O2 inlines local functions and drops their tags
	function F.inner()
		Err.errorBefore("boom-before", 3)
	end
	Err.setFuncLevel(4, F.inner)
	function F.outer()
		F.inner()
	end
	Err.setFuncLevel(3, F.outer)

	local callSite = 0
	local ok, err = pcall(function()
		callSite = (debug.info(1, "l") :: any) + 1
		F.outer()
	end)
	assert(not ok, "errorBefore raises")
	assertBlames(err, callSite, "boom-before") -- outer(레이어 3)를 부른 줄
	print("PASS")
end

print()
print(
	"=== 3. 최상단부터 스캔 — 같은 태그가 겹치면 **바깥쪽**이 이긴다(샌드위치에 강건) ==="
)
do
	local F = {} -- tagged functions live in fields like quad's own surfaces: -O2 inlines local functions and drops their tags
	local outerCall = 0
	function F.deep()
		Err.errorAt("boom-outermost", 7)
	end
	function F.mid()
		F.deep()
	end
	-- mid는 태그 안 함(익명 중간 클로저 흉내) - 그래도 스캔이 끊기지 않는다
	function F.entry()
		outerCall = (debug.info(1, "l") :: any) + 1
		F.mid()
	end
	Err.setFuncLevel(7, F.deep)
	Err.setFuncLevel(7, F.entry) -- 같은 레이어 태그가 안팎에 둘 - 바깥(F.entry)이 매치
	local ok, err = pcall(F.entry)
	assert(not ok, "sandwiched raise still errors")
	assertBlames(err, outerCall, "boom-outermost") -- entry 안의 줄(= 바깥 매치)
	print("PASS")
end

print()
print("=== 4. 무태그 기본 — 매치 없으면 raise 자리로 폴백, 등록 안 된 함수는 level 0 ===")
do
	assert(Err.getFuncLevel(function() end) == QuadError.ERROR_LEVEL_DEFAULT, "untagged -> ERROR_LEVEL_DEFAULT (0)")
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		Err.errorAt("boom-nomatch", 99)
	end)
	assert(not ok, "no matching layer still raises")
	assert(string.find(tostring(err), "boom-nomatch", 1, true) ~= nil, "message survives the fallback")
	-- 폴백은 raise 자리를 blame한다 - quad-error 내부 줄이 아니라
	-- Ref: H-269
	assertBlamesUser(err, "spec.errorutil.luau", "errorAt fallback", errLine)
	local err2Line = 0
	local ok2, err2 = pcall(function()
		err2Line = (debug.info(1, "l") :: any) + 1
		Err.errorAtNearest("boom-nomatch-near", 99)
	end)
	assert(not ok2, "nearest raises")
	assertBlamesUser(err2, "spec.errorutil.luau", "errorAtNearest fallback", err2Line)
	-- Before 쌍의 폴백도 raise 자리 - 4/4 전부 커버(센티널 번역이
	-- 4벌 복사인 채 유지되는 이유는 quad-error 본문 주석 참고: 프레임 산술)
	-- Ref: H-283
	local errBLine = 0
	local okB, errB = pcall(function()
		errBLine = (debug.info(1, "l") :: any) + 1
		Err.errorBefore("boom-nomatch-before", 99)
	end)
	assert(not okB, "before raises")
	assertBlamesUser(errB, "spec.errorutil.luau", "errorBefore fallback", errBLine)
	local errBNLine = 0
	local okBN, errBN = pcall(function()
		errBNLine = (debug.info(1, "l") :: any) + 1
		Err.errorBeforeNearest("boom-nomatch-bnear", 99)
	end)
	assert(not okBN, "beforeNearest raises")
	assertBlamesUser(errBN, "spec.errorutil.luau", "errorBeforeNearest fallback", errBNLine)
	-- layer 0(무태그) 요청이 유령 최상단 프레임에 오매치되지 않는다 -
	-- 실재하는 최외곽 무태그 프레임(이 파일)을 blame
	-- Ref: H-270
	local ok3, err3 = pcall(function()
		Err.errorAt("boom-zero", QuadError.ERROR_LEVEL_DEFAULT)
	end)
	assert(
		not ok3 and string.find(tostring(err3), "spec.errorutil.luau", 1, true) ~= nil,
		`layer 0 matches a real frame: {tostring(err3)}`
	)
	print("PASS")
end

print()
print("=== 5. 태그 맵은 weak — 죽은 함수의 태그가 맵을 붙잡지 않는다 ===")
do
	local probe: { [number]: any } = setmetatable({}, { __mode = "v" }) :: any
	-- 팩토리 경유 + 업밸류 캡처 - (a) 무업밸류 클로저는 프로토에 캐싱돼 안 죽고,
	-- (b) 같은 프레임에서 인라인 생성하면 죽은 레지스터가 붙잡아 GC 관측이 안 된다
	-- (둘 다 이 spec을 쓰며 실측 - mock의 `false or` 관용구와 같은 계열)
	local function makeTagged(): any
		local upvalue = {}
		local fn = function()
			return upvalue
		end
		Err.setFuncLevel(5, fn)
		assert(Err.getFuncLevel(fn) == 5, "tag readable while alive")
		return fn
	end
	probe[1] = makeTagged()
	collectgarbage()
	collectgarbage()
	assert(probe[1] == nil, "tagging must not pin the function (weak-key map)")
	print("PASS")
end

print()
print("=== V. setFuncLevel(level, ...fns) — 가변인자 계약(2026-09-08 사용자 결정) ===")
do
	local function a() end
	local function b() end
	Err.setFuncLevel(6, a, b)
	assert(Err.getFuncLevel(a) == 6 and Err.getFuncLevel(b) == 6, "both tagged in one call")
	-- 배열 리터럴의 nil 구멍은 루프가 조용히 건너뛴다 - 가변인자는 로드 시점에 터진다
	-- Ref: H-410 list drift
	local okNil, errNil = pcall(function()
		Err.setFuncLevel(6, a, nil :: any, b)
	end)
	assert(
		not okNil and string.find(tostring(errNil), "argument #3 must be a function (got nil)", 1, true) ~= nil,
		"nil hole rejected: " .. tostring(errNil)
	)
	assert(Err.getFuncLevel(b) == 6, "the raise leaves earlier tags in place (b was tagged before)")
	-- 옛 (func, level) 순서는 level 자리에 함수가 와서 즉시 에러 - 조용한 오태깅 없음
	local okOld, errOld = pcall(function()
		Err.setFuncLevel(a :: any, 7)
	end)
	assert(
		not okOld and string.find(tostring(errOld), "level must be a number (got function)", 1, true) ~= nil,
		"old signature rejected: " .. tostring(errOld)
	)
	assert(Err.getFuncLevel(a) == 6, "a keeps its tag")
	Err.setFuncLevel(6) -- zero functions: a no-op, not an error
end

print("=== ALL PASS ===")
