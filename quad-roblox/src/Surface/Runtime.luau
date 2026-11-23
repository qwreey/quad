--!strict
--[[
	The value side of the 3.4.0 typed surface (`Surface/init.luau` holds the types): the class-first curried
	constructors `q.Elem "Frame" {...}`, `q.Modifier "Frame" (...)`, `q.Spread "Frame" {...}`, `q.Mapper "Frame" (key) {...}`,
	`q.OnChange "Frame" "Text" (fn)`, `q.OnEvent "Frame" "MouseEnter" (fn)`, `q.Out "Frame" "Text" (src)`, and
	`q.ForClasses<<Map>>()` returning the same functions (only the types differ - the class map is the user's).
	Ref: archive/surveys/2026-09-30-declaration-surface-plan.md 5, archive/surveys/2026-10-20-release-3.4.0-plan.md unit 4

	The run-time check on the curried first argument is "a string" and nothing more - an unknown class fails where the
	engine meets it (`Instance.new`, the signal lookup). The class never reaches the Spread/Mapper runtime: it lives in
	the types.
	Ref: 2026-10-20

	3.4.0 removed the 3.3 forms (`q.Declaration`, `q.OnChange(name, fn)`, `q.Out(name, src)`, base's `q.Modifier(...)` -
	now `q.Raw.Modifier(...)`); `scripts/migrate-3.4.py` rewrites them.
]]

local QuadTypes = require("../../luau_packages/quad_types")
local Superclass = require("./Superclass")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- The descriptor stages below are shared by every quad made from the SAME quad-base copy (one function across quad
-- instances - spec.events "module-level factory") and built once per copy, keyed by that copy's error namespace: a
-- second quad-base copy installed under this quad-roblox gets its own stages, its own blame namespace and its own brand
-- predicates. The provider shape is meant to serve several quad-base copies; sharing one set of stages would let the
-- first installer's `isSource` make a second copy's `q.Out` refuse that copy's own Sources.
-- Ref: 2026-11-08

-- the class stage of every curried constructor. `ns` is the error namespace the calling stage is tagged in (the
-- descriptor stages: their quad-base copy's; the per-install surface: that quad's own)
local function checkClass(ns: any, fn: string, name: any, hint: string?)
	if type(name) ~= "string" or name == "" then
		ns.errorBeforeNearest(
			`Quad0278 {fn}: the first argument must be a class name string (got {if name == ""
				then '""'
				else typeof(name)}){hint or ""}`,
			SURFACE
		)
	end
end

-- the 3.3 two-argument descriptor forms (`q.OnChange("Text", fn)`, or the same pair one stage later after a hand
-- migration: `q.OnChange "TextLabel" ("Text", fn)`) would hand back a stage function that later fails far away in
-- Dispatch, or drop the callback - refuse the extra argument at the call (class and member stage alike)
local function checkOneArg(ns: any, fn: string, extra: number)
	if extra > 0 then
		ns.errorBeforeNearest(
			`Quad0281 {fn}: each stage takes one argument - write q.{fn} "Class" "Name" (…) (3.3's q.{fn}(name, …) form is gone)`, -- error-code: shared
			SURFACE
		)
	end
end

-- the member and value stages of OnChange/Out/OnEvent (tagged - they are what the user's line calls). `make` is an
-- UNTAGGED descriptor body: a tagged function calling a tagged one would blame quad's own frame (quad-error header).
-- The class lives only in the types, so the member stage is one function per descriptor kind and the value stage one
-- per (kind, member name) - cached, so an inline `q.OnEvent "Frame" "MouseEnter" (fn)` in a list renderer allocates
-- only the descriptor itself, as 3.3's module-level factories did. Ref: 3.4.0 review
local function curried(ns: any, fn: string, make: (string, any) -> any): any
	local values: { [any]: any } = {}
	local function member(name: any, ...: any): any
		checkOneArg(ns, fn, select("#", ...))
		local value = values[name]
		if value == nil then
			function value(v: any): any
				return make(name, v) -- the member name is checked here (Quad0221/0223/0279)
			end
			ns.setFuncLevel(SURFACE, value)
			-- only string names are cached: anything else fails in `make`, and must not grow the table
			if type(name) == "string" then
				values[name] = value
			end
		end
		return value
	end
	ns.setFuncLevel(SURFACE, member)
	return member
end

-- the per-copy descriptor stages (see the header note): `ctx` carries the copy's error namespace and brand predicates
-- into the untagged `make*` bodies
local function buildDescriptorStages(
	ns: any,
	ctx: any,
	makeOnChange: any,
	makeOut: any,
	makeOnEvent: any
): { [string]: any }
	local members = {
		OnChange = curried(ns, "OnChange", function(name: any, v: any): any
			return makeOnChange(name, v, ctx)
		end),
		Out = curried(ns, "Out", function(name: any, v: any): any
			return makeOut(name, v, ctx)
		end),
		OnEvent = curried(ns, "OnEvent", function(name: any, v: any): any
			return makeOnEvent(name, v, ctx)
		end),
	}
	local stages: { [string]: any } = {}
	function stages.OnChange(className: any, ...: any): any
		checkClass(ns, "OnChange", className)
		checkOneArg(ns, "OnChange", select("#", ...))
		return members.OnChange
	end
	function stages.OnEvent(className: any, ...: any): any
		checkClass(ns, "OnEvent", className)
		checkOneArg(ns, "OnEvent", select("#", ...))
		return members.OnEvent
	end
	function stages.Out(className: any, ...: any): any
		checkClass(ns, "Out", className)
		checkOneArg(ns, "Out", select("#", ...))
		return members.Out
	end
	ns.setFuncLevel(SURFACE, stages.OnChange, stages.OnEvent, stages.Out)
	return stages
end
local stagesByCopy: { [any]: { [string]: any } } = {}

-- install(quad, makeOnChange, makeOut, makeOnEvent) -> the extension fields (merged by `UseProvider`). The three
-- `make*` are the untagged descriptor bodies.
local function install(
	quad: any,
	makeOnChange: (string, any, any) -> any,
	makeOut: (string, any, any) -> any,
	makeOnEvent: (string, any, any) -> any
): { [string]: any }
	local copyNs = quad.errorNamespace
	local descriptorStages = stagesByCopy[copyNs]
	if descriptorStages == nil then
		local ctx = { errNS = copyNs, isSource = quad.isSource, isState = quad.isState }
		descriptorStages = buildDescriptorStages(copyNs, ctx, makeOnChange, makeOut, makeOnEvent)
		stagesByCopy[copyNs] = descriptorStages
	end
	local rawModifier = quad.Raw.Modifier
	local rawSpread = quad.Raw.Spread
	local rawMapper = quad.Raw.Mapper

	-- every `As<Class>` edge of the engine's creatable chains (DefineSubtype dedups - once per quad-base copy in effect)
	for sub, parent in Superclass :: { [string]: string } do
		rawModifier.DefineSubtype(parent, sub)
	end

	-- this quad's own namespace for everything made per install (a second quad-base copy installed under another
	-- quad keeps the blame on the user's line - 3.3's `Declaration.New` tagged the same way)
	local ns = quad.errorNamespace

	-- one stage per class name, made on first use (an inline `q.Elem "TextLabel" {...}` in a renderer must not allocate
	-- and tag a closure per call - 3.3's `D.TextLabel` was made once)
	local elemStages: { [string]: any } = {}
	local function elemOf(className: string): any
		local stage = elemStages[className]
		if stage == nil then
			function stage(props: any): any
				local inst = Instance.new(className)
				quad.Backend.nativeClaim(inst) -- right after creation, before any dispatch (bind-system-plan pipeline)
				quad.Dispatch.drive(inst, props)
				return inst
			end
			ns.setFuncLevel(SURFACE, stage)
			elemStages[className] = stage
		end
		return stage
	end

	local surface: { [string]: any } = {}
	-- the class stage takes the class name only: `q.Elem("Frame", props)` would hand back the stage function and
	-- drop the props, failing far away in Dispatch - the same mistake as a second argument at a descriptor stage
	local function checkClassStageArgs(fn: string, extra: number, shape: string)
		if extra > 0 then
			ns.errorBeforeNearest(
				`Quad0281 {fn}: each stage takes one argument - write q.{fn} "Class" {shape}`, -- error-code: shared
				SURFACE
			)
		end
	end
	function surface.Elem(className: any, ...: any): any
		checkClass(ns, "Elem", className)
		checkClassStageArgs("Elem", select("#", ...), "{ … }")
		return elemOf(className)
	end
	function surface.Modifier(className: any, ...: any): any
		checkClass(ns, "Modifier", className, " - base's untyped constructor is q.Raw.Modifier(...) since 3.4.0")
		checkClassStageArgs("Modifier", select("#", ...), "(…)")
		return rawModifier.TypedFactory(className) -- cannot fail on a non-empty string
	end
	function surface.Spread(className: any, ...: any): any
		checkClass(ns, "Spread", className)
		checkClassStageArgs("Spread", select("#", ...), "{ … }")
		return rawSpread
	end
	function surface.Mapper(className: any, ...: any): any
		checkClass(ns, "Mapper", className)
		checkClassStageArgs("Mapper", select("#", ...), "(root)({ … })")
		return rawMapper(className) -- cannot fail on a non-empty string
	end
	surface.OnChange = descriptorStages.OnChange
	surface.OnEvent = descriptorStages.OnEvent
	surface.Out = descriptorStages.Out
	ns.setFuncLevel(SURFACE, surface.Elem, surface.Modifier, surface.Spread, surface.Mapper)
	table.freeze(surface)

	local forClasses = {}
	function forClasses.ForClasses(): any
		return surface
	end
	ns.setFuncLevel(SURFACE, forClasses.ForClasses)

	return {
		Elem = surface.Elem,
		Modifier = surface.Modifier,
		Spread = surface.Spread,
		Mapper = surface.Mapper,
		OnChange = surface.OnChange,
		OnEvent = surface.OnEvent,
		Out = surface.Out,
		ForClasses = forClasses.ForClasses,
	}
end

return { install = install }
