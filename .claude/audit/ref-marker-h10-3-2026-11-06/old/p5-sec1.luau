--[[
	quad-roblox M5 단위 ① 계약 — `QuadRoblox` 진입점(`_initializedBy` 가드) +
	LifetimeHandle 실구현(nativeClaim eager·미claim bind 거부 `H-290`) +
	EngineOps M5 몫(native* 여섯, isInst/onDestroying/nativeFindChild).
	정본: `.claude/base/module-lifecycle-plan.md` `_initializedBy` 절,
	`lifecycle-pattern.md` (0)/(1), `architecture.md` EngineOps 줄,
	round14 brief §1 단위 ①.

	⚠️ quad 사본 혼입 주의: 이 spec의 quad-base는 **dev-dep 사본**
	(`../luau_packages/quad_base`, round14 Q3 (a)) 하나뿐이다. mock에서는
	quad를 만들지 않는 헬퍼(`Instance`/`assertBlamesUser`)만 빌린다 —
	`mock.newQuad`/`addSpecLeaf`는 mock 자신의 `../src`(원본 사본)로 quad를
	만들어 브랜드가 갈리므로 여기서 쓰면 안 된다.

	실기기 몫(진짜 Instance의 typeof·userdata 고정·Destroy 동기 전환)은
	Studio MCP 스모크가 따로 본다 — 여기 mock instance는 구조적 대역이다.
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local mock = require("../../quad-base/test/mock")
local Instance = mock.Instance

local SPEC_FILE = "spec.robloxfactory.luau"

print("=== 1. 진입점 — 팩토리 마커·재호출 no-op·다른 백엔드 점유는 error ===")
do
	local q = QuadRoblox(Quad.New())
	assert((q :: any)._initializedBy == "roblox", "factory sets the marker")
	local before = q.bindLifetime
	local again = QuadRoblox(q)
	assert(again == q and q.bindLifetime == before, "same factory again is a no-op (functions untouched)")

	local foreign = Quad.New()
	;(foreign :: any)._initializedBy = "web"
	local ok, err = pcall(function()
		QuadRoblox(foreign)
	end)
	assert(not ok, "a module another backend owns must be rejected")
	assert(string.find(tostring(err), "already initialized by 'web'", 1, true) ~= nil, "message names the occupier: " .. tostring(err))
	mock.assertBlamesUser(err, SPEC_FILE, "foreign backend")

	-- `H-294` (a): mock도 백엔드다 — 양방향 점유가 전부 시끄럽게 거부된다
	local okMockOver = pcall(function()
		mock.installLifetime(q)
	end)
	assert(not okMockOver, "mock must not silently overwrite the roblox backend")
	local mocked = Quad.New()
	mock.installLifetime(mocked)
	assert((mocked :: any)._initializedBy == "mock", "mock sets its own marker")
	local okRobloxOver, err2 = pcall(function()
		QuadRoblox(mocked)
	end)
	assert(not okRobloxOver, "roblox must not silently take over mock-bound handles")
	assert(string.find(tostring(err2), "already initialized by 'mock'", 1, true) ~= nil, "message names mock: " .. tostring(err2))
	print("PASS")
end
