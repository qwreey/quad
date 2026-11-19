--!strict
--[[
	quad-base 최상위 진입점.
	`.claude/base/architecture.md` 확정 결정 13 / `.claude/base/module-lifecycle-plan.md`
	"New()의 내부 구성 — InitXxx 팩토리 체이닝" / "RunInit — 함수 자체를
	릴레이션 키로 쓰는 멱등 가드" / "AddPlugin" 절 그대로.

	`require(quad-base)`는 이미 만들어진 기본 인스턴스 자체다 — 다중
	인스턴스화가 필요한 드문 경우에만 반환값의 `.NewModule()`(3.3까지 `.New()`)을 명시적으로 호출.

	`Quad` 타입 자체는 여기서 선언하지 않고 `quad-types`(워크스페이스
	패키지, 구현 없이 타입 계약만)에서 그대로 가져와 씀 — quad-roblox 같은
	백엔드 패키지가 이 무거운 quad-base 전체 대신 `quad-types`만 의존할 수
	있게 하기 위함(`.claude/base/project-setup-plan.md` "quad-types" 절).
]]

local Relate = require("@self/Relate")
local Err = require("@self/ErrorNamespace")
local Brand = require("@self/Brand")
local RefModule = require("@self/Ref") -- M8 단위 ②부터 { Ref, Init } — Init이 leaf 핸들러·가드 등록(H-278)
local Ref = RefModule.Ref
local PreRef = require("@self/Ref/PreRef") -- M8 단위 ①
local PostRef = require("@self/Ref/PostRef")
local Void = require("@self/Void")
local QuadTypes = require("./luau_packages/quad_types")
local TypeVersionCheck = require("./luau_packages/type_version_check")
local InitDebug = require("@self/Debug")
local InitLifetimeHandle = require("@self/LifetimeHandle")
local State = require("@self/State")
local InitSource = require("@self/Source")
local InitStore = require("@self/Store")
local Observer = require("@self/Observer")
local Effect = require("@self/Effect")
local Blocker = require("@self/Blocker")
local InitDispatch = require("@self/Dispatch")
local InitClaim = require("@self/Claim")
local SlotInit = require("@self/Slot") -- M6(탐사 구현 편입)
local NoneModule = require("@self/None") -- 2026-10-01: top-level value module (옛 `Dispatch/None.luau`) — Init registers NoneHandler
local None = NoneModule.None
local TagModule = require("@self/Tag")
local AttrKeyModule = require("@self/Attr/Key")
local AttrModule = require("@self/Attr")
local ModifierModule = require("@self/Dispatch/Modifier") -- M7 단위 ①(값 런타임 — 핸들러는 단위 ②)
local SpreadModule = require("@self/Dispatch/Spread") -- [2026-10-20 3.4.0] untyped Spread (q.Raw.Spread)
local InitBackendStubs = require("@self/BackendStubs") -- [2026-10-20 3.4.0, round15 H-929] top-level backend-contract stubs
-- 2026-09-08 순수 슈거 셋(사용자 결정 "간단히 만들어 놓고 다듬기" — 문서화 전에 표면부터)
local DebounceModule = require("@self/Debounce") -- `Debounce`/`Throttle`(base/debounce-throttle-plan) — 인스턴스별(주입 시간 op를 읽는다)
local LifecycleHooks = require("@self/LifecycleHooks") -- `OnCreated`/`OnRendered`/`OnDestroyed`(base/lifecycle-hooks-plan) — 인스턴스별(`Effect`)
local FallbackModule = require("@self/Fallback") -- `Fallback`/`Traceback`(base/fallback-plan) — 의존 없는 잎
local ContextModule = require("@self/Context") -- 2026-09-08 `Context`/`Provider`(base/context-plan) — 의존 없는 잎
local OperatorModule = require("@self/Operator") -- 2026-09-08 `Operator.*`(base/operator-plan) — 의존 없는 잎
local debugPrint = require("@self/DebugPrint") -- `q.debug` diagnostics (prefix + one channel)

type Quad = QuadTypes.Quad

-- (module, initFn) -> 이미 실행됐는가. New()가 몇 번 불려도 module마다
-- weak-키잉되므로 별도 정리 불필요(module이 GC되면 이 기록도 같이 사라짐).
local runInitRelate = Relate()

-- (module, "provider") -> 설치된 프로바이더 fn. `UseProvider`의 1슬롯
-- identity 락(`H-305` (d′), 사용자 확정 2026-09-02) — RunInit 멱등 가드의
-- 공개판. runInitRelate와 같은 이유로 weak-키잉.
local providerRelate = Relate()
-- [2026-09-15] AddPlugin identity dedup — same weak-keying reason as runInitRelate
local pluginRelate = Relate()

-- A component takes reactive props as `StateMarker<T>` (no methods, so a props type stays cheap to check) and
-- calls methods in its body: this gives the marker back as the State it already is. A `:: any` cast would
-- do the same at run time but stops checking T; the brand check catches a plain value that slipped past
-- an unchecked caller. Lives in `q.Marker` (see the contract on quad-types `Quad.Marker`).
local function markerToState(m: any): any
	if not Brand.isState(m) then
		Err.errorBeforeNearest(`Quad0290 Marker.toState: expected a State (got {typeof(m)}) - normalize literals first: if type(v) == "string" then q.Source(v) else q.Marker.toState(v)`, QuadTypes.ERROR_LEVEL_SURFACE)
	end
	return m
end

-- The same for a slot the component writes (`SourceMarker<T>` props): a derived State passes no type check here
-- only when the caller cast it, so the brand check is what stops a write into a derived node.
local function markerToSource(m: any): any
	if not Brand.isSource(m) then
		Err.errorBeforeNearest(`Quad0291 Marker.toSource: expected a Source (got {if Brand.isState(m) then "a derived State" else typeof(m)}) - the SourceMarker type already refuses this, so check the type first: look for a cast or an any that let it through; a slot the component writes needs a q.Source, not a :Compute result`, QuadTypes.ERROR_LEVEL_SURFACE)
	end
	return m
end

-- Ref markers (`RefMarker` / `RefOutMarker` / `RefInMarker` props, 2026-11-06): a full Ref satisfies all three, so
-- these take a Ref or a marker and give back the same box under the full type or a one-way view. One mistake (the
-- value is not a Ref), one check, one id shared by the three.
local function markerToRef(m: any): any
	if not Brand.isRef(m) then
		Err.errorBeforeNearest(`Quad0292 Marker.toRef: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef`, QuadTypes.ERROR_LEVEL_SURFACE) -- error-code: shared
	end
	return m
end
local function markerToRefOut(m: any): any
	if not Brand.isRef(m) then
		Err.errorBeforeNearest(`Quad0292 Marker.toRefOut: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef`, QuadTypes.ERROR_LEVEL_SURFACE) -- error-code: shared
	end
	return m
end
local function markerToRefIn(m: any): any
	if not Brand.isRef(m) then
		Err.errorBeforeNearest(`Quad0292 Marker.toRefIn: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef`, QuadTypes.ERROR_LEVEL_SURFACE) -- error-code: shared
	end
	return m
end

local function New(): Quad
	-- [2026-10-01 user decision] base brand predicates take the provider path: every `is*` field below is
	-- registered in this instance's `BrandPredicates` right where it is set — a public `is*` predicate IS a
	-- registered brand predicate, and Dispatch's diagnostics scan (`brandNameOf`) needs no base list.
	local brandPredicates = QuadTypes.Brand()
	local function brandPredicate(predicate: (any) -> boolean): (any) -> boolean
		brandPredicates:Register(predicate)
		return predicate
	end
	local module = {
		-- [2026-10-20 3.4.0] a new independent instance — named `New` until 3.4.0 (declaration-surface-plan 5절, 사용자 동의 2026-10-16)
		NewModule = New,
		-- [2026-10-20 3.4.0] base raw materials — the untyped constructors a backend builds its typed surface on
		-- (declaration-surface-plan 5절 `q.Raw`, 사용자 2026-10-16). `Mapper` is filled by Claim's Init (per instance).
		Raw = {
			Modifier = ModifierModule.Modifier,
			Spread = SpreadModule.Spread,
			Mapper = nil :: any,
		},
		Version = "4.0.0",
		-- the QuadMarker brand: a library entry slot takes the game's q as `QuadMarker` and checks this field at run
		-- time (quad-types QuadMarker). Ref: H-973
		__quadModule = true,
		-- [2026-09-15 공개 표면 (12)] per-instance identity token — an EMPTY table, never the module
		-- itself (holds nothing). Subsystems store it on their per-instance impl and compare it where a
		-- value may come from another instance (`ModuleIdentity.luau`).
		moduleIdentity = {},
		-- [2026-09-15 공개 표면 (30) 사용자 결정] 백엔드가 심는 계약 op(생명주기·엔진·태그/속성·시간)의
		-- 네임스페이스 — 스텁은 각 Init이 채우고 프로바이더가 덮는다(멤버 이름은 옛 평평한 이름 그대로).
		Backend = {} :: any,
		-- [2026-09-28 round13 Q106 — 사용자 결정] 브랜드 술어 등록 집합 — 프로바이더가 설치 때 자기 `is<Brand>`
		-- 술어를 등록하고 Dispatch의 진단 스캔(`brandNameOf`)은 등록된 `is*` 필드만 본다. 모듈 인스턴스가 원천
		-- (quad-types 전역이면 사본마다 집합이 갈린다 — 사용자: "런타임 모듈 하나가 원천이다로 보면 깔끔하게 떨어져").
		-- [2026-10-01] base 브랜드도 같은 경로 — 아래 `is*` 필드가 달리는 자리에서 `brandPredicate`로 등록된다.
		BrandPredicates = brandPredicates,
		-- [2026-10-06 round14 Q161 — 사용자 결정] 능력(프로토콜) 브랜드의 공개 집합 — 이번엔 `DispatchHint` 하나
		-- (Dispatch 매치 실패 안내 훅 `__dispatchHint(key) -> string?`; `Brand.luau`의 `DispatchHintBrand` 머리 주석).
		-- `BrandPredicates`(이름 붙이기용 술어 등록부)와는 종류가 달라 그 안에 넣지 않는다. 키 추가는 BREAKING 아님
		-- (Bindable·Epoch는 계약으로 낼 준비가 될 때).
		Protocols = { DispatchHint = Brand.DispatchHintBrand },
		-- Marker namespace (contract in quad-types `Quad.Marker`): a fresh table per instance, so an entry a
		-- provider or plugin adds (`q.Marker.toTween`) stays on the module it was installed on.
		Marker = {
			toState = markerToState,
			toSource = markerToSource,
			toRef = markerToRef,
			toRefOut = markerToRefOut,
			toRefIn = markerToRefIn,
		},

		-- M2 공통 기반 — 의존 없는 잎 모듈 재export(`ROADMAP.md` M2 `H-80`)
		Relate = Relate,
		Void = Void,
		-- `H-231`: 공유 에러 네임스페이스 — 백엔드·플러그인은 자기 quad-error
		-- 사본으로 네임스페이스를 만들지 말고 이걸 받아 태깅/raise할 것
		errorNamespace = Err,
		None = None, -- M3 단위 2 — 센티널(`architecture.md` 최상위 export)
		Ref = Ref,
		PreRef = PreRef, -- M8 단위 ① — 런타임은 Ref, 브랜드·_fired만 다름
		PostRef = PostRef,
		Blocker = Blocker, -- 단위 4 — 게이트 정책 잎 모듈(인스턴스 간 공유)
		isEpoch = brandPredicate(Brand.isEpoch),
		isSource = brandPredicate(Brand.isSource),
		isState = brandPredicate(Brand.isState),
		isStore = brandPredicate(Brand.isStore),
		isObserver = brandPredicate(Brand.isObserver),
		isEffect = brandPredicate(Brand.isEffect),
		isBlocker = brandPredicate(Brand.isBlocker),
		isContext = brandPredicate(Brand.isContext),
		isProvider = brandPredicate(Brand.isProvider),
		isModifier = brandPredicate(Brand.isModifier),
		isRef = brandPredicate(Brand.isRef),
		isPreRef = brandPredicate(Brand.isPreRef),
		isPostRef = brandPredicate(Brand.isPostRef),
		isMapperDescriptor = brandPredicate(Brand.isMapperDescriptor), -- M5 단위 ④(Claim)
		isSlot = brandPredicate(Brand.isSlot), -- `H-403` (was installed by Slot.Init — still is, same function)
		isTag = brandPredicate(Brand.isTag), -- M10 (round16)
		isAttr = brandPredicate(Brand.isAttr),
		isAttrKey = brandPredicate(Brand.isAttrKey),
		-- M10 값 네임스페이스 — 리터럴 모양이 곧 `Quad` 타입이라 여기 직접
		-- 싣는다(핸들러·스텁 설치는 아래 RunInit들이 함).
		-- [H10-3/H10-4 (d), 2026-09-02 사용자 확정] 콜러블 테이블은
		-- setmetatable<A,B> 타입 표기로 리터럴 `:: Quad`를 그대로 통과한다 —
		-- fork의 잠정 `:: any` 캐스트는 통합에서 제거(typing-limits 8.6절)
		Tag = TagModule.Tag,
		-- `q.Modifier` is the backend's typed constructor since 3.4.0 (a stub until a provider installs it — BackendStubs)
		Attr = AttrModule.Attr,
		AttrKey = AttrKeyModule.AttrKey,
		-- [2026-09-03 사용자 확정] 스칼라 패밀리는 그룹 위의 타입드 슈가
		-- (`Attr({ [name] = value })`) — AttrKey는 무타입 프리미티브
		StringAttr = AttrModule.StringAttr,
		NumberAttr = AttrModule.NumberAttr,
		BooleanAttr = AttrModule.BooleanAttr,
		-- 컴포넌트 에러 격리 슈거(잎 모듈 재export, `base/fallback-plan.md`)
		Fallback = FallbackModule.Fallback,
		Traceback = FallbackModule.Traceback,
		-- 2026-09-08: 명시적 값 컨테이너(`Context()`/`Context.Provider()`)와 연산자 콤비네이터 네임스페이스
		Context = ContextModule.Context,
		Operator = OperatorModule.Operator,
	} :: Quad

	local moduleW = module :: any -- PROBE item5: the five method definitions write read fields
	function moduleW.RunInit(self, initFn)
		if type(initFn) ~= "function" then
			-- round11 `H-566` (탐사 G′ 4): the siblings got this gate on 2026-09-16 (hunt F); nil died
			-- in Relate ("key must not be nil", leaf blame), a number as "attempt to call"
			Err.errorBeforeNearest(`Quad0208 RunInit: initFn must be a function (got {typeof(initFn)})`, QuadTypes.ERROR_LEVEL_SURFACE)
		end
		if runInitRelate:GetStrong(self, initFn) then
			return -- 이 module 인스턴스에 이 initFn은 이미 실행됨, no-op
		end
		runInitRelate:SetStrong(self, initFn, true) -- 실제 실행 전에 먼저 표시(순환 의존 대비)
		initFn(self)
	end

	-- AddPlugin/UseProvider 공용 병합(리뷰 `H-308` — 복사 2벌은 `H-261`
	-- 선례의 드리프트 자리; 순수 데이터 병합이라 본문 공유 금지 원칙의
	-- "데이터·순수 술어" 예외에 해당)
	local function mergeExtension(self: any, extension: any, who: string)
		-- [2026-09-16 hunt F] a plugin/provider that mutates the module and forgets to return its
		-- extension table died in this loop ("attempt to iterate over a nil value", this file blamed)
		if type(extension) ~= "table" then
			Err.errorBeforeNearest(`Quad0209 {who}: the function must return its extension table (got {typeof(extension)} - return an empty table if it adds nothing)`, QuadTypes.ERROR_LEVEL_SURFACE) -- Nearest like the sibling gates -- error-code: shared
		end
		for k, v in extension do
			self[k] = v
		end
	end

	function moduleW.AddPlugin(self, pluginFn)
		if type(pluginFn) ~= "function" then -- [2026-09-16 hunt F] nil reached Relate ("key must not be nil", leaf file blamed)
			Err.errorBeforeNearest(`Quad0210 AddPlugin: plugin must be a function (got {typeof(pluginFn)})`, QuadTypes.ERROR_LEVEL_SURFACE)
		end
		-- [2026-09-15 사용자 결정] RunInit처럼 identity dedup — 여러 스크립트가 같은 모듈을 require한 뒤
		-- 각자 `:AddPlugin(spring)`을 불러도 한 번만 설치된다. 표시는 성공 후(UseProvider `H-307`과 같은
		-- 이유 — 도중에 던진 플러그인의 재시도가 no-op로 삼켜지지 않게).
		if pluginRelate:GetStrong(self, pluginFn) then
			return self :: any
		end
		local extension = pluginFn(self)
		if type(extension) ~= "table" then -- before the debug loop below iterates it (code-review: debug mode skipped the gate)
			Err.errorBeforeNearest(`Quad0209 AddPlugin: the function must return its extension table (got {typeof(extension)} - return an empty table if it adds nothing)`, QuadTypes.ERROR_LEVEL_SURFACE) -- error-code: shared
		end
		-- [2026-09-15 사용자 결정] 기존 필드 덮어쓰기는 막지 않는다(코어를 의도적으로
		-- 확장하는 플러그인을 닫을 이유가 없음) — 다만 위험한 표면이라 debug일 때
		-- 눈에 띄게 알린다. 설치 시점에 한 번만 도는 검사라 hot path 비용이 없다.
		-- UseProvider는 제외: 프로바이더는 수명 스텁 등 기존 슬롯을 덮는 게 계약이다.
		if module.debug then
			for k, v in extension do
				local existing = self[k]
				if existing ~= nil and existing ~= v then
					debugPrint(
						`AddPlugin: plugin overwrites existing module field "{tostring(k)}"`
							.. " - intended if the plugin extends a core part on purpose; otherwise rename the plugin's field"
					)
				end
			end
		end
		mergeExtension(self, extension, "AddPlugin")
		pluginRelate:SetStrong(self, pluginFn, true)
		return self :: any
	end

	-- `UseProvider` — 백엔드(프로바이더) 설치 전용, AddPlugin과 병합
	-- 동작은 같지만 계약이 다르다: **모듈당 1슬롯, fn identity 락**
	-- (`H-305` (d′)). 같은 fn 재호출은 no-op(멱등 — require 캐시가 같은
	-- 모듈이면 같은 identity를 주므로 일반 케이스는 자연 통과, 사용자
	-- 확정), 다른 identity(다른 프로바이더든 같은 백엔드의 **다른
	-- 사본/버전**이든)는 error — 옛 `_initializedBy` 문자열 마커는 사본을
	-- 구분 못 해 조용히 묵인했던 것(사용자 진단)을 이 락이 대체한다.
	-- 락이 base에 사는 이유: 프로바이더 작성자가 가드를 빠뜨리는
	-- `H-294`류 실수를 구조적으로 차단.
	function moduleW.UseProvider(self, providerFn)
		if type(providerFn) ~= "function" then -- [2026-09-16 hunt F] `UseProvider(nil)` was a silent no-op (nil == nil hit the idempotent branch)
			Err.errorBeforeNearest(`Quad0212 UseProvider: provider must be a function (got {typeof(providerFn)})`, QuadTypes.ERROR_LEVEL_SURFACE)
		end
		local current = providerRelate:GetStrong(self, "provider")
		if current == providerFn then
			return self :: any -- same provider again — idempotent no-op
		end
		if current ~= nil then
			-- 점유자를 이름으로 못 짚는다(identity 락엔 문자열 이름이 없고,
			-- 소스 경로를 메시지에 실으면 "내부 경로 blame 금지" spec 규약에
			-- 걸린다) — 메시지는 계약만 말한다
			Err.errorBeforeNearest( -- direct-call surface (checklist 0, `H-349`)
				"Quad0213 UseProvider: this Quad module already has a provider - a module cannot serve two backends",
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		-- 마킹은 성공 후(리뷰 `H-307`) — RunInit의 실행-전 표시는 순환
		-- 의존 대비인데 프로바이더 설치엔 그 계약이 없고(설치 중 자기
		-- UseProvider 재호출은 계약 밖), 실행-전 표시는 providerFn이 도중
		-- 던졌을 때 슬롯만 점유된 채 확장이 영영 병합되지 않는 좀비를
		-- 만든다(재시도가 멱등 no-op로 삼켜짐).
		local extension = providerFn(self)
		mergeExtension(self, extension, "UseProvider")
		providerRelate:SetStrong(self, "provider", providerFn)
		return self :: any
	end

	-- `GetOrCreate` — a per-instance result cache for consumers that are not providers (component kits:
	-- every kit module is a factory of q, `require("./Common")(q)`). Unlike `RunInit` it returns the stored
	-- value. The store is a plain local table held by this instance's closures — strong key, strong value,
	-- gone with the instance. A weak side table keyed by the instance would leak: the cached value (a kit
	-- module table) holds the instance through its closures, and Luau has no ephemerons.
	-- Ref: research/kit-packaging-plan.md 3.7 (user decision 2026-10-22)
	local created: { [any]: any } = {}
	local building: { [any]: true } = {}
	function moduleW.GetOrCreate(self, key, build)
		if key == nil then
			Err.errorBeforeNearest("Quad0282 GetOrCreate: key must not be nil", QuadTypes.ERROR_LEVEL_SURFACE)
		end
		if type(build) ~= "function" then
			Err.errorBeforeNearest(`Quad0283 GetOrCreate: build must be a function (got {typeof(build)})`, QuadTypes.ERROR_LEVEL_SURFACE)
		end
		local existing = created[key]
		if existing ~= nil then
			return existing
		end
		if building[key] then
			-- a cycle: the build of this key asked for itself, and there is no value to hand out yet
			Err.errorBeforeNearest(
				`Quad0284 GetOrCreate: "{tostring(key)}" is still being built - its build asked for itself (directly or through a sibling); move the late use into a function that runs after the build`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		-- marked during the build only, cleared on failure: a build that threw can be retried (the lesson of
		-- UseProvider's mark-after-success, `H-307`)
		building[key] = true
		local ok, result = pcall(build, self)
		building[key] = nil
		if not ok then
			error(result, 0) -- error-code: rethrow
		end
		if result == nil then
			Err.errorBeforeNearest(
				`Quad0285 GetOrCreate: the build for "{tostring(key)}" returned nil - return the value to cache (nil cannot be told apart from "not built yet")`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		created[key] = result
		return result
	end

	-- `AssertProvider` — a consumer (a kit) checks that the game installed the backend it needs, without
	-- installing anything itself. It compares the record the provider wrote in `Backend.provider`
	-- (name + version) instead of the provider function: the kit's copy of the provider package may be a
	-- different copy than the one the game installed.
	-- Ref: research/kit-packaging-plan.md 3.7 (user decision 2026-10-22)
	function moduleW.AssertProvider(self, name, versionPattern)
		if type(name) ~= "string" or type(versionPattern) ~= "string" then
			Err.errorBeforeNearest(
				`Quad0286 AssertProvider: name and versionPattern must be strings (got {typeof(name)}, {typeof(versionPattern)})`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		local info = (self :: any).Backend.provider
		if type(info) ~= "table" then
			Err.errorBeforeNearest(
				`Quad0287 AssertProvider: no provider is installed on this quad module (expected "{name}") - call q:UseProvider(...) in the game's setup module before handing q over`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		if info.name ~= name then
			Err.errorBeforeNearest(
				`Quad0288 AssertProvider: the installed provider is "{tostring(info.name)}", expected "{name}"`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		if type(info.version) ~= "string" or not TypeVersionCheck.matchesPattern(info.version, versionPattern) then
			Err.errorBeforeNearest(
				`Quad0289 AssertProvider: provider "{name}" is version '{tostring(info.version)}', which does not match '{versionPattern}'`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
	end

	module:RunInit(InitDebug)
	module:RunInit(InitLifetimeHandle) -- 생명주기 4종은 여기서 구현(round11 Q59); hold op 넷 등 엔진 op 에러 스텁 — 백엔드가 덮어씀
	-- 반응형 코어(M2 단위 2) — `H-174`: 인스턴스별 팩토리. 각 Init이 자기 의존성을
	-- `module:RunInit(...)`로 직접 당겨오므로(멱등) 여기 순서는 무관하다.
	module:RunInit(State.Init)
	module:RunInit(InitSource)
	module:RunInit(InitStore)
	module:RunInit(Observer.Init) -- 단위 3 — 레지스트리 둘의 소유 모듈(`H-99`)
	module:RunInit(Effect.Init)
	module:RunInit(InitDispatch) -- M3 단위 1 — 인스턴스별 레지스트리 + chains(+ NilHandler·Processed* 자기 말단)
	module:RunInit(NoneModule.Init) -- M3 단위 3 — NoneHandler(값 모듈이 자기 등록, `H-278` — 2026-10-01 Dispatch에서 이동)
	module:RunInit(RefModule.Init) -- M8 단위 ② — RefLeafHandler + PreRef/PostRef 가드(자기 등록)
	module:RunInit(InitClaim) -- M5 단위 ④ — Claim + 매퍼 디스크립터(claim-plan)
	module:RunInit(SlotInit) -- M6 — top-level Slot 값 타입 + SlotHandler(자기 등록)
	-- M10 (round16 spike) — Tag/Attr 값 + 핸들러(자기 등록, `H-278` 관례)
	module:RunInit(TagModule.Init)
	module:RunInit(AttrKeyModule.Init)
	module:RunInit(AttrModule.Init)
	-- 2026-09-08 슈거 — 시간 게이트(주입 `setTimeout`/`clearTimeout` 위)와 생명주기 훅(`Effect` 위)
	module:RunInit(DebounceModule.Init)
	module:RunInit(LifecycleHooks.Init)
	module:RunInit(InitBackendStubs) -- [2026-10-20 3.4.0, round15 H-929] after every Init: a name a subsystem set is not stubbed
	-- 서브시스템이 늘어날 때마다 이 자리에 module:RunInit(InitXxx)를 순서 무관하게 추가

	-- `H-231`: 모듈 표면도 태그 레이어에 — 인스턴스별 클로저라 여기서
	Err.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, module.RunInit, module.AddPlugin, module.UseProvider, module.GetOrCreate, module.AssertProvider)
	Err.setFuncLevel(
		QuadTypes.ERROR_LEVEL_SURFACE,
		module.Marker.toState,
		module.Marker.toSource,
		module.Marker.toRef,
		module.Marker.toRefOut,
		module.Marker.toRefIn
	)

	return module
end

return New()
