--!strict
--[[
	The quad-base top-level entry point: `New()` assembles a module from InitXxx
	factories, `RunInit` is the idempotent guard keyed by the init function itself,
	and `AddPlugin` merges a plugin's extension.
	Ref: architecture.md 13, module-lifecycle-plan.md (New() internals, RunInit idempotence guard, AddPlugin)

	`require(quad-base)` is the already-made default instance itself - call the
	returned value's `.NewModule()` (`.New()` up to 3.3) explicitly only in the rare case
	that needs several instances.

	The `Quad` type itself is not declared here but taken as is from `quad-types` (a
	workspace package with type contracts and no implementation), so a backend package
	like quad-roblox can depend on `quad-types` alone instead of all of the heavy quad-base.
	Ref: project-setup-plan.md (quad-types)
]]

local Relate = require("@self/Relate")
local Err = require("@self/ErrorNamespace")
local Brand = require("@self/Brand")
-- { Ref, Init } - Init registers the leaf handler and guards
-- Ref: H-278 M8 unit 2
local RefModule = require("@self/Ref")
local Ref = RefModule.Ref
local PreRef = require("@self/Ref/PreRef")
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
local SlotInit = require("@self/Slot")
local NoneModule = require("@self/None") -- top-level value module - Init registers NoneHandler
local None = NoneModule.None
local TagModule = require("@self/Tag")
local AttrKeyModule = require("@self/Attr/Key")
local AttrModule = require("@self/Attr")
local ModifierModule = require("@self/Dispatch/Modifier") -- the value runtime (the handlers live in Dispatch)
local SpreadModule = require("@self/Dispatch/Spread") -- untyped Spread (q.Raw.Spread)
local InitBackendStubs = require("@self/BackendStubs") -- top-level backend-contract stubs
-- Pure sugar on top of the core primitives
-- Ref: 2026-09-08
local DebounceModule = require("@self/Debounce") -- `Debounce`/`Throttle` - per instance (reads the injected time ops)
local LifecycleHooks = require("@self/LifecycleHooks") -- `OnCreated`/`OnRendered`/`OnDestroyed` - per instance (`Effect`)
local FallbackModule = require("@self/Fallback") -- `Fallback`/`Traceback` - dependency-free leaf
local ContextModule = require("@self/Context") -- `Context`/`Provider` - dependency-free leaf
local OperatorModule = require("@self/Operator") -- `Operator.*` - dependency-free leaf
local debugPrint = require("@self/DebugPrint") -- `q.debug` diagnostics (prefix + one channel)

type Quad = QuadTypes.Quad

-- (module, initFn) -> has it run already. However often New() is called, entries are
-- weak-keyed per module, so no cleanup is needed (the record goes when the module is collected).
local runInitRelate = Relate()

-- (module, "provider") -> the installed provider fn. `UseProvider`'s one-slot
-- identity lock - the public counterpart of the RunInit idempotence guard.
-- Weak-keyed for the same reason as runInitRelate.
-- Ref: 2026-09-02 H-305 (d')
local providerRelate = Relate()
-- AddPlugin identity dedup - same weak-keying reason as runInitRelate
-- Ref: 2026-09-15
local pluginRelate = Relate()

-- A component takes reactive props as `StateMarker<T>` (no methods, so a props type stays cheap to check) and
-- calls methods in its body: this gives the marker back as the State it already is. A `:: any` cast would
-- do the same at run time but stops checking T; the brand check catches a plain value that slipped past
-- an unchecked caller. Lives in `q.Marker` (see the contract on quad-types `Quad.Marker`).
local function markerToState(m: any): any
	if not Brand.isState(m) then
		Err.errorBeforeNearest(
			`Quad0290 Marker.toState: expected a State (got {typeof(m)}) - normalize literals first: if type(v) == "string" then q.Source(v) else q.Marker.toState(v)`,
			QuadTypes.ERROR_LEVEL_SURFACE
		)
	end
	return m
end

-- The same for a slot the component writes (`SourceMarker<T>` props): a derived State passes no type check here
-- only when the caller cast it, so the brand check is what stops a write into a derived node.
local function markerToSource(m: any): any
	if not Brand.isSource(m) then
		Err.errorBeforeNearest(
			`Quad0291 Marker.toSource: expected a Source (got {if Brand.isState(m) then "a derived State" else typeof(m)}) - the SourceMarker type already refuses this, so check the type first: look for a cast or an any that let it through; a slot the component writes needs a q.Source, not a :Compute result`,
			QuadTypes.ERROR_LEVEL_SURFACE
		)
	end
	return m
end

-- Ref markers (`RefMarker` / `RefOutMarker` / `RefInMarker` props): a full Ref satisfies all three, so
-- these take a Ref or a marker and give back the same box under the full type or a one-way view. One mistake (the
-- value is not a Ref), one check, one id shared by the three.
-- Ref: 2026-11-06
local function markerToRef(m: any): any
	if not Brand.isRef(m) then
		Err.errorBeforeNearest(
			`Quad0292 Marker.toRef: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef`, -- error-code: shared
			QuadTypes.ERROR_LEVEL_SURFACE
		)
	end
	return m
end
local function markerToRefOut(m: any): any
	if not Brand.isRef(m) then
		Err.errorBeforeNearest(
			`Quad0292 Marker.toRefOut: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef`, -- error-code: shared
			QuadTypes.ERROR_LEVEL_SURFACE
		)
	end
	return m
end
local function markerToRefIn(m: any): any
	if not Brand.isRef(m) then
		Err.errorBeforeNearest(
			`Quad0292 Marker.toRefIn: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef`, -- error-code: shared
			QuadTypes.ERROR_LEVEL_SURFACE
		)
	end
	return m
end

local function New(): Quad
	-- base brand predicates take the provider path: every `is*` field below is
	-- registered in this instance's `BrandPredicates` right where it is set - a public `is*` predicate IS a
	-- registered brand predicate, and Dispatch's diagnostics scan (`brandNameOf`) needs no base list.
	-- Ref: 2026-10-01
	local brandPredicates = QuadTypes.Brand()
	local function brandPredicate(predicate: (any) -> boolean): (any) -> boolean
		brandPredicates:Register(predicate)
		return predicate
	end
	local module = {
		-- a new independent instance (named `New` up to 3.3)
		-- Ref: 2026-10-16 2026-10-20 archive/surveys/2026-09-30-declaration-surface-plan.md 5
		NewModule = New,
		-- base raw materials - the untyped constructors a backend builds its typed surface on.
		-- `Mapper` is filled by Claim's Init (per instance).
		-- Ref: 2026-10-16 2026-10-20 archive/surveys/2026-09-30-declaration-surface-plan.md 5 (q.Raw)
		Raw = {
			Modifier = ModifierModule.Modifier,
			Spread = SpreadModule.Spread,
			Mapper = nil :: any,
		},
		Version = "4.0.0",
		-- the QuadMarker brand: a library entry slot takes the game's q as `QuadMarker` and checks this field at run
		-- time (quad-types QuadMarker).
		-- Ref: H-973
		__quadModule = true,
		-- per-instance identity token - an EMPTY table, never the module
		-- itself (holds nothing). Subsystems store it on their per-instance impl and compare it where a
		-- value may come from another instance (`ModuleIdentity.luau`).
		-- Ref: 2026-09-15 public surface (12)
		moduleIdentity = {},
		-- the namespace of contract ops a backend installs (lifetime, engine, tag/attribute, time) -
		-- each Init fills in stubs and the provider overwrites them (member names are the old flat names).
		-- Ref: 2026-09-15 public surface (30)
		Backend = {} :: any,
		-- the registered brand-predicate set - a provider registers its own `is<Brand>` predicate at
		-- install, and Dispatch's diagnostics scan (`brandNameOf`) looks only at registered `is*` fields. The
		-- module instance is the source (a quad-types global would split the set per copy - one runtime
		-- module as the source keeps it clean). Base brands take the same path - the `is*` fields below
		-- are registered with `brandPredicate` where they are set.
		-- Ref: 2026-09-28 2026-10-01 Q106 round13
		BrandPredicates = brandPredicates,
		-- the public set of capability (protocol) brands - for now just `DispatchHint`
		-- (the Dispatch match-failure hint hook `__dispatchHint(key) -> string?`; see the `DispatchHintBrand`
		-- header comment in `Brand.luau`). It is a different kind from `BrandPredicates` (the predicate
		-- registry for naming), so it does not go in there. Adding a key is not BREAKING (Bindable and
		-- Epoch, when they are ready to be published as contracts).
		-- Ref: 2026-10-06 Q161 round14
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

		-- re-exports of dependency-free leaf modules
		-- Ref: H-80 ROADMAP.md M2
		Relate = Relate,
		Void = Void,
		-- the shared error namespace - backends and plugins must not build a namespace from their
		-- own quad-error copy; take this one to tag and raise
		-- Ref: H-231
		errorNamespace = Err,
		None = None, -- the sentinel (a top-level export)
		Ref = Ref,
		PreRef = PreRef, -- the Ref runtime; only the brand and _fired differ
		PostRef = PostRef,
		Blocker = Blocker, -- gate-policy leaf module (shared across instances)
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
		isMapperDescriptor = brandPredicate(Brand.isMapperDescriptor), -- Claim
		isSlot = brandPredicate(Brand.isSlot), -- also installed by Slot.Init (same function)
		isTag = brandPredicate(Brand.isTag),
		isAttr = brandPredicate(Brand.isAttr),
		isAttrKey = brandPredicate(Brand.isAttrKey),
		-- value namespaces - the literal's shape is the `Quad` type itself, so they go here
		-- directly (the RunInits below install the handlers and stubs).
		-- Callable tables pass the literal `:: Quad` as is through the setmetatable<A,B> type
		-- notation, with no `:: any` cast (typing-limits 8.6).
		-- Ref: 2026-09-02 H-403 H10-3 H10-4 (d) M10 round16
		Tag = TagModule.Tag,
		-- `q.Modifier` is the backend's typed constructor since 3.4.0 (a stub until a provider installs it - BackendStubs)
		Attr = AttrModule.Attr,
		AttrKey = AttrKeyModule.AttrKey,
		-- the scalar family is typed sugar over the group
		-- (`Attr({ [name] = value })`) - AttrKey is the untyped primitive
		-- Ref: 2026-09-03
		StringAttr = AttrModule.StringAttr,
		NumberAttr = AttrModule.NumberAttr,
		BooleanAttr = AttrModule.BooleanAttr,
		-- component error isolation sugar (leaf module re-export, fallback-plan)
		Fallback = FallbackModule.Fallback,
		Traceback = FallbackModule.Traceback,
		-- the explicit value container (`Context()`/`Context.Provider()`) and the operator combinator namespace
		-- Ref: 2026-09-08
		Context = ContextModule.Context,
		Operator = OperatorModule.Operator,
	} :: Quad

	-- The methods below are `read` in the Quad type (a caller must not replace them), so they are defined through a
	-- writable view of the same table. The view keeps each field's type, so the definitions are still checked against
	-- Quad and their parameters stay contextually typed (an `any` cast would drop both).
	-- Ref: 2026-11-23 Q17 research/quad-types-shape-plan.md 3
	local moduleMethods: {
		RunInit: typeof(module.RunInit),
		AddPlugin: typeof(module.AddPlugin),
		UseProvider: typeof(module.UseProvider),
		GetOrCreate: typeof(module.GetOrCreate),
		AssertProvider: typeof(module.AssertProvider),
	} =
		module :: any

	function moduleMethods.RunInit(self, initFn)
		if type(initFn) ~= "function" then
			-- without this gate nil would die in Relate ("key must not be nil", leaf blame), a number
			-- as "attempt to call"; the sibling entries have the same gate
			-- Ref: 2026-09-16 H-566 round11 (probe G' 4), hunt F
			Err.errorBeforeNearest(
				`Quad0208 RunInit: initFn must be a function (got {typeof(initFn)})`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		if runInitRelate:GetStrong(self, initFn) then
			return -- this initFn already ran on this module instance, no-op
		end
		runInitRelate:SetStrong(self, initFn, true) -- marked before the real run (guards against circular dependencies)
		initFn(self)
	end

	-- the merge shared by AddPlugin/UseProvider (two copies would drift apart; a pure data
	-- merge falls under the "data, pure predicates" exception to the no-shared-bodies principle)
	-- Ref: H-261 H-308 conventions.md design principles
	local function mergeExtension(self: any, extension: any, who: string)
		-- a plugin/provider that mutates the module and forgets to return its extension table
		-- would die in this loop ("attempt to iterate over a nil value", this file blamed)
		-- Ref: 2026-09-16 hunt F
		if type(extension) ~= "table" then
			Err.errorBeforeNearest(
				`Quad0209 {who}: the function must return its extension table (got {typeof(extension)} - return an empty table if it adds nothing)`, -- error-code: shared
				QuadTypes.ERROR_LEVEL_SURFACE
			) -- Nearest like the sibling gates
		end
		for k, v in extension do
			self[k] = v
		end
	end

	function moduleMethods.AddPlugin(self, pluginFn)
		if type(pluginFn) ~= "function" then -- nil would reach Relate ("key must not be nil", leaf file blamed)
			Err.errorBeforeNearest(
				`Quad0210 AddPlugin: plugin must be a function (got {typeof(pluginFn)})`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		-- identity dedup like RunInit - when several scripts require the same module and each
		-- calls `:AddPlugin(spring)`, it installs once. Marked after success (same reason as
		-- UseProvider - a retry of a plugin that threw midway must not be swallowed as a no-op).
		-- Ref: 2026-09-15 H-307
		if pluginRelate:GetStrong(self, pluginFn) then
			return self :: any
		end
		local extension = pluginFn(self)
		if type(extension) ~= "table" then -- before the debug loop below iterates it (the debug path must not skip the gate)
			Err.errorBeforeNearest(
				`Quad0209 AddPlugin: the function must return its extension table (got {typeof(extension)} - return an empty table if it adds nothing)`, -- error-code: shared
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		-- overwriting an existing field is not blocked (no reason to close off plugins that
		-- extend the core on purpose) - but it is a risky surface, so under debug it is reported
		-- visibly. The check runs once at install time, so the hot path pays nothing.
		-- Not for UseProvider: a provider overwriting existing slots (lifetime stubs etc.) is the contract.
		-- Ref: 2026-09-15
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

	-- `UseProvider` - for installing a backend (provider) only; it merges like AddPlugin but
	-- the contract differs: **one slot per module, fn identity lock**. Calling the same fn
	-- again is a no-op (idempotent - the require cache hands out the same identity for the
	-- same module, so the common case passes naturally); a different identity (another
	-- provider, or a **different copy/version** of the same backend) is an error - a string
	-- marker cannot tell copies apart and would silently let them through.
	-- The lock lives in base so a provider author cannot forget the guard.
	-- Ref: H-294 H-305 (d')
	function moduleMethods.UseProvider(self, providerFn)
		if type(providerFn) ~= "function" then -- `UseProvider(nil)` would be a silent no-op (nil == nil hits the idempotent branch)
			Err.errorBeforeNearest(
				`Quad0212 UseProvider: provider must be a function (got {typeof(providerFn)})`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		local current = providerRelate:GetStrong(self, "provider")
		if current == providerFn then
			return self :: any -- same provider again - idempotent no-op
		end
		if current ~= nil then
			-- the occupant cannot be named (the identity lock has no string name, and putting a
			-- source path in the message would break the spec rule against blaming internal
			-- paths) - the message states only the contract
			Err.errorBeforeNearest( -- direct-call surface (checklist 0)
				"Quad0213 UseProvider: this Quad module already has a provider - a module cannot serve two backends",
				QuadTypes.ERROR_LEVEL_SURFACE
			)
		end
		-- marked after success - RunInit's mark-before-run guards against circular
		-- dependencies, but provider installs have no such contract (re-calling UseProvider
		-- during the install is outside the contract), and marking before the run would leave a
		-- zombie when providerFn throws midway: the slot taken, the extension never merged
		-- (the retry swallowed as an idempotent no-op).
		-- Ref: H-307 H-349
		local extension = providerFn(self)
		mergeExtension(self, extension, "UseProvider")
		providerRelate:SetStrong(self, "provider", providerFn)
		return self :: any
	end

	-- `GetOrCreate` - a per-instance result cache for consumers that are not providers (component kits:
	-- every kit module is a factory of q, `require("./Common")(q)`). Unlike `RunInit` it returns the stored
	-- value. The store is a plain local table held by this instance's closures - strong key, strong value,
	-- gone with the instance. A weak side table keyed by the instance would leak: the cached value (a kit
	-- module table) holds the instance through its closures, and Luau has no ephemerons.
	-- Ref: 2026-10-22 kit-packaging-plan.md 3.7
	local created: { [any]: any } = {}
	local building: { [any]: true } = {}
	function moduleMethods.GetOrCreate(self, key, build)
		if key == nil then
			Err.errorBeforeNearest("Quad0282 GetOrCreate: key must not be nil", QuadTypes.ERROR_LEVEL_SURFACE)
		end
		if type(build) ~= "function" then
			Err.errorBeforeNearest(
				`Quad0283 GetOrCreate: build must be a function (got {typeof(build)})`,
				QuadTypes.ERROR_LEVEL_SURFACE
			)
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
		-- UseProvider's mark-after-success)
		-- Ref: H-307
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

	-- `AssertProvider` - a consumer (a kit) checks that the game installed the backend it needs, without
	-- installing anything itself. It compares the record the provider wrote in `Backend.provider`
	-- (name + version) instead of the provider function: the kit's copy of the provider package may be a
	-- different copy than the one the game installed.
	-- Ref: 2026-10-22 kit-packaging-plan.md 3.7
	function moduleMethods.AssertProvider(self, name, versionPattern)
		if type(name) ~= "string" or type(versionPattern) ~= "string" then
			Err.errorBeforeNearest(
				`Quad0286 AssertProvider: name and versionPattern must be strings (got {typeof(name)}, {typeof(
					versionPattern
				)})`,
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
	module:RunInit(InitLifetimeHandle) -- implements the four lifetime primitives; error stubs for the engine ops (the four hold ops etc.) that the backend overwrites
	-- the reactive core - per-instance factories. Each Init pulls its own dependencies in with
	-- `module:RunInit(...)` (idempotent), so the order here does not matter.
	-- Ref: H-99 H-174 Q59 round11
	module:RunInit(State.Init)
	module:RunInit(InitSource)
	module:RunInit(InitStore)
	module:RunInit(Observer.Init) -- owns the two registries
	module:RunInit(Effect.Init)
	module:RunInit(InitDispatch) -- per-instance registry + chains (+ NilHandler, the Processed* terminals of its own)
	module:RunInit(NoneModule.Init) -- NoneHandler (the value module registers its own)
	module:RunInit(RefModule.Init) -- RefLeafHandler + PreRef/PostRef guards (registers its own)
	module:RunInit(InitClaim) -- Claim + mapper descriptors (claim-plan)
	module:RunInit(SlotInit) -- top-level Slot value type + SlotHandler (registers its own)
	-- Tag/Attr values + handlers (each registers its own)
	-- Ref: H-278
	module:RunInit(TagModule.Init)
	module:RunInit(AttrKeyModule.Init)
	module:RunInit(AttrModule.Init)
	-- sugar - time gates (over the injected `setTimeout`/`clearTimeout`) and lifecycle hooks (over `Effect`)
	module:RunInit(DebounceModule.Init)
	module:RunInit(LifecycleHooks.Init)
	module:RunInit(InitBackendStubs) -- after every Init: a name a subsystem set is not stubbed
	-- each new subsystem adds its module:RunInit(InitXxx) here, in any order
	-- Ref: 2026-10-20 H-929 round15

	-- the module surface joins the tag layer too - per-instance closures, so it is done here
	-- Ref: H-231
	Err.setFuncLevel(
		QuadTypes.ERROR_LEVEL_SURFACE,
		module.RunInit,
		module.AddPlugin,
		module.UseProvider,
		module.GetOrCreate,
		module.AssertProvider
	)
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
