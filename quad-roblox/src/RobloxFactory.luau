--!strict
--[[
	RobloxFactory(module) - mutates a quad-base module instance into the
	Roblox backend: installs the lifetime primitives + `nativeClaim`
	(LifetimeHandle.luau) and the M5 engine ops (EngineOps.luau), then
	returns the typed extension (`RobloxExtension` - the class-first surface, 3.4.0) for the
	`UseProvider` merge.

	Passing this factory to `AddPlugin` (instead of `UseProvider`) is UB - the
	lock lives in `UseProvider` only.
	Ref: 2026-09-07 round1 Q10 (c)

	No guard here: a string marker set by the factory cannot tell two COPIES
	of quad-roblox apart (a second copy - even a different version - would
	read the same marker and silently no-op). The one-slot contract lives in
	quad-base's `UseProvider` as an fn-identity lock - same fn re-install is an
	idempotent no-op (require caching gives the same identity in the normal
	case), any different identity errors loudly. Install ONLY through
	`quad:UseProvider(QuadRoblox)`; a direct `RobloxFactory(module)` call
	bypasses the lock and the extension merge (unsupported).
	Ref: 2026-09-02 H-305 (d') (replaced the `_initializedBy` marker)
]]

-- Tween is a quad-roblox value: its option vocabulary is Roblox's
-- Ref: 2026-09-07 tween-plan.md (package boundary)
local installTween = require("./Tween")
local installLifetime = require("./LifetimeHandle")
local installEngineOps = require("./EngineOps")
local installPropertyHandler = require("./Handlers/Property")
local installInstanceChildHandler = require("./Handlers/InstanceChild")
local installEventHandler = require("./Handlers/Event")
-- the UI shorthand keys (UICorner and friends)
-- Ref: M10 round20
local installInstanceShorthandHandler = require("./Handlers/InstanceShorthand")
local OnChangeModule = require("./Handlers/OnChange")
local OnEventModule = require("./Handlers/OnEvent") -- event descriptors (array part)
local SurfaceRuntime = require("./Surface/Runtime") -- the class-first curried surface
-- the :Apply combinator, built on the module instance's Tween/isState
-- Ref: M11 unit 3)
local installAnimate = require("./Animate")

local function RobloxFactory(module: any): any
	-- FIRST: Property/InstanceShorthand read `quad.Tween`/`quad.isTween` off the module at their
	-- own install (Animate gets Tween's validator/constructor passed in below) (Tween.luau sets both directly and returns the pair)
	local tween = installTween(module)
	-- register the provider brand predicate in the module
	-- instance's set - quad-base's diagnostic scan trusts only registered `is*` fields
	-- Ref: 2026-09-28 round13 Q106
	module.BrandPredicates:Register(tween.isTween)
	installLifetime(module)
	installEngineOps(module)
	-- backend-owned handlers: Property/InstanceChild, Event/OnChange. Slot's
	-- handler belongs to quad-base, so it is not here.
	-- Ref: M5 unit 3), M10
	installPropertyHandler(module)
	installInstanceChildHandler(module)
	installEventHandler(module)
	-- UICorner/UIPadding/UIPaddingOffset/UIScale - a higher priority than PropertyHandler
	-- Ref: H-138
	installInstanceShorthandHandler(module)
	OnChangeModule.install(module)
	OnEventModule.install(module)
	-- The surface rides `UseProvider`'s extension merge (not direct module writes) - the returned
	-- table is that extension and `RobloxExtension` (init.luau) types it. The class-first curried
	-- surface lives in `Surface/Runtime.luau`; the descriptor stages are module-level.
	-- Ref: H-299 H-305 (d'), 2026-10-20 (replaced the generated `Declaration`)
	local surface =
		SurfaceRuntime.install(module, OnChangeModule.makeOnChange, OnChangeModule.makeOut, OnEventModule.OnEvent)
	return {
		Elem = surface.Elem,
		Modifier = surface.Modifier,
		Spread = surface.Spread,
		Mapper = surface.Mapper,
		OnEvent = surface.OnEvent,
		ForClasses = surface.ForClasses,
		OnChange = surface.OnChange,
		-- write-back sugar over OnChange
		-- Ref: 2026-09-21 archive/surveys/2026-09-21-upward-flow-plan.md 8
		Out = surface.Out,
		-- eager literal-option check shares Tween's validator (and its debug Info-overlap line)
		-- Ref: H-464
		Animate = installAnimate(
			module,
			tween.validateFields,
			tween.tweenOutermost,
			tween.warnInfoOverlap,
			tween.debugPrint
		),
		Tween = tween.Tween, -- already on the module (install) - listed so the typed extension is honest
		isTween = tween.isTween,
	}
end

return RobloxFactory
