--!strict
--[[
	RobloxFactory(module) - mutates a quad-base module instance into the
	Roblox backend: installs the lifetime primitives + `nativeClaim`
	(LifetimeHandle.luau) and the M5 engine ops (EngineOps.luau), then
	returns the typed extension (`RobloxExtension` - the class-first surface, 3.4.0) for the
	`UseProvider` merge.

	Passing this factory to `AddPlugin` (instead of `UseProvider`) is UB - the
	lock lives in `UseProvider` only (round1 Q10 (c), user decision 2026-09-07).

	No guard here (`H-305` (d′), 2026-09-02): the old `_initializedBy`
	string marker could not tell two COPIES of quad-roblox apart (a second
	copy - even a different version - read "roblox" and silently no-op'd;
	user diagnosis). The one-slot contract now lives in quad-base's
	`UseProvider` as an fn-identity lock - same fn re-install is an
	idempotent no-op (require caching gives the same identity in the normal
	case), any different identity errors loudly. Install ONLY through
	`quad:UseProvider(QuadRoblox)`; a direct `RobloxFactory(module)` call
	bypasses the lock and the extension merge (unsupported).
]]

local installTween = require("./Tween") -- 2026-09-07: Tween is a quad-roblox value (tween-plan "패키지 경계")
local installLifetime = require("./LifetimeHandle")
local installEngineOps = require("./EngineOps")
local installPropertyHandler = require("./Handlers/Property")
local installInstanceChildHandler = require("./Handlers/InstanceChild")
local installEventHandler = require("./Handlers/Event")
local installInstanceShorthandHandler = require("./Handlers/InstanceShorthand") -- M10 잔여(round20)
local OnChangeModule = require("./Handlers/OnChange")
local OnEventModule = require("./Handlers/OnEvent") -- [2026-10-20 3.4.0] event descriptors (array part)
local SurfaceRuntime = require("./Surface/Runtime") -- [2026-10-20 3.4.0] the class-first curried surface
local installAnimate = require("./Animate") -- M11 단위 3) - :Apply 콤비네이터(모듈 인스턴스의 Tween/isState 위)

local function RobloxFactory(module: any): any
	-- FIRST: Property/InstanceShorthand read `quad.Tween`/`quad.isTween` off the module at their
	-- own install (Animate gets Tween's validator/constructor passed in below) (Tween.luau sets both directly and returns the pair)
	local tween = installTween(module)
	-- round13 Q106 (user decision 2026-09-28): register the provider brand predicate in the module
	-- instance's set - quad-base's diagnostic scan trusts only registered `is*` fields
	module.BrandPredicates:Register(tween.isTween)
	installLifetime(module)
	installEngineOps(module)
	-- backend-owned handlers (M5 단위 3) - Property/InstanceChild; M10 -
	-- Event/OnChange; Slot의 핸들러는 quad-base 소유라 여기 없다)
	installPropertyHandler(module)
	installInstanceChildHandler(module)
	installEventHandler(module)
	installInstanceShorthandHandler(module) -- UICorner/UIPadding/UIPaddingOffset/UIScale - PropertyHandler보다 높은 우선순위(H-138)
	OnChangeModule.install(module)
	OnEventModule.install(module)
	-- `H-299` -> `H-305` (d′): the surface rides `UseProvider`'s extension merge (not direct module writes) - the returned
	-- table is that extension and `RobloxExtension` (init.luau) types it. [2026-10-20 3.4.0] the class-first curried
	-- surface (`Surface/Runtime.luau`) replaced the generated `Declaration`; the descriptor stages are module-level.
	local surface = SurfaceRuntime.install(module, OnChangeModule.makeOnChange, OnChangeModule.makeOut, OnEventModule.OnEvent)
	return {
		Elem = surface.Elem,
		Modifier = surface.Modifier,
		Spread = surface.Spread,
		Mapper = surface.Mapper,
		OnEvent = surface.OnEvent,
		ForClasses = surface.ForClasses,
		OnChange = surface.OnChange,
		Out = surface.Out, -- write-back sugar over OnChange (2026-09-21, `archive/surveys/2026-09-21-upward-flow-plan.md` 8절)
		Animate = installAnimate(module, tween.validateFields, tween.tweenOutermost, tween.warnInfoOverlap, tween.debugPrint), -- `H-464`: eager literal-option check shares Tween's validator (and its debug Info-overlap line)
		Tween = tween.Tween, -- already on the module (install) - listed so the typed extension is honest
		isTween = tween.isTween,
	}
end

return RobloxFactory
