--!strict
--[[
	quad-roblox package entry. `QuadRoblox` is the PROVIDER FUNCTION for
	`quad:UseProvider(QuadRoblox)` (the shape spike 23 planned): it version-checks the
	injected quad-base instance AT RUNTIME. A compile-time `CheckedQuad` check cannot
	work here: a generic-body local annotation is never re-evaluated per call site
	(quad-types-plan trap 2, measured), and NO type position forces the
	check through the `UseProvider` indirection (candidate matrix measured;
	presumably a type-system limit separate from the FFlag finding in
	`typing-limits.md` 8.18 - that matrix was never re-run
	with `LuauDoNotExportBrokenTypeFunction=false`, so treat this as an
	unverified assumption). One string compare at install - this package's `VERSION_PATTERN` is the
	same-major lower bound `M.m^.p^`, set by each release bump; independently published
	backends pick their own), lets RobloxFactory mutate the module (ops/handlers), and
	returns the typed extension `RobloxExtension` - so `q.Elem "Frame"` and the rest of the class-first surface
	are fully typed through the `Self & P` intersection with zero casts (the type functions in
	`Surface/init.luau`). The one-slot/identity guard lives in `UseProvider` itself, not here.
	Ref: 2026-09-02 H-305 (d'), H-306 (a), 2026-08-19 spike 23, 2026-09-16 typing-limits 8.18

	Runtime dependencies are quad-types + type-version-check (both small and
	engine-free) + quad-roblox-types (the public types, re-exported below; it holds
	no values) - the module instance arrives as an argument, so
	quad-base is never required here (tests use it as a dev dependency instead).
	Ref: round14 Q3 (a)
]]

local QuadTypes = require("./luau_packages/quad_types")
local TypeVersionCheck = require("./luau_packages/type_version_check")
local RobloxFactory = require("@self/RobloxFactory")
local RobloxTypes = require("./roblox_packages/quad_roblox_types")

-- An independently published backend changes only this line, to a looser pattern ("0.*.*" and the like).
-- Floor within the current major - base minors/patches at or above this release pass
-- (major has no `^`: a post-release BREAKING bumps it for real). `check-version.py bump` rewrites the floor.
-- Ref: 2026-09-15
local VERSION_PATTERN = "4.0^.0^"
-- this package's own version, written into `Backend.provider` for `q:AssertProvider` (kept equal to pesde.toml by check-version.py)
local VERSION = "4.0.0"

-- The public types live in the value-free package `quad_roblox_types`; every name stays reachable here so a game's
-- `QuadRoblox.Modifier<Frame>` and a kit's `RobloxTypes.Modifier<Frame>` are the same type.
export type Props<C> = RobloxTypes.Props<C>
export type PropsHashPart<C> = RobloxTypes.PropsHashPart<C>
export type PropsArrayItem<C> = RobloxTypes.PropsArrayItem<C>
export type MapperProps<C> = RobloxTypes.MapperProps<C>
export type Modifier<C> = RobloxTypes.Modifier<C>
export type ModifierInto<C> = RobloxTypes.ModifierInto<C>
export type ModifierField<T> = RobloxTypes.ModifierField<T>
export type ModifierFieldOut<T> = RobloxTypes.ModifierFieldOut<T>
export type Spread<C> = RobloxTypes.Spread<C>
export type SpreadInto<C> = RobloxTypes.SpreadInto<C>
export type ElemCtor<C> = RobloxTypes.ElemCtor<C>
export type PropertyMap<C> = RobloxTypes.PropertyMap<C>
export type OnChangeDescriptor<K> = RobloxTypes.OnChangeDescriptor<K>
export type OnEventDescriptor<K> = RobloxTypes.OnEventDescriptor<K>

export type Tween<T> = RobloxTypes.Tween<T>
export type TweenData<T> = RobloxTypes.TweenData<T>
export type TweenOptions<T> = RobloxTypes.TweenOptions<T>
export type TweenOverride = RobloxTypes.TweenOverride
export type TweenConstructor = RobloxTypes.TweenConstructor
export type AnimateInfo = RobloxTypes.AnimateInfo
export type AnimateFn = RobloxTypes.AnimateFn
export type RobloxExtension = RobloxTypes.RobloxExtension

local function QuadRoblox<T>(quad: T): RobloxExtension
	local q = quad :: any
	-- surface tag so raises below blame the caller's line
	-- Ref: H-238
	q.errorNamespace.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, QuadRoblox)
	-- runtime version gate - errors climb to the consumer's
	-- UseProvider line (UseProvider is the outermost tagged frame)
	-- Ref: H-306 (a)
	if type(q.Version) ~= "string" or not TypeVersionCheck.matchesPattern(q.Version, VERSION_PATTERN) then
		q.errorNamespace.errorBefore(
			`Quad0228 quad-roblox: requires a quad-base matching version pattern '{VERSION_PATTERN}' (got '{tostring(
				q.Version
			)}')`,
			QuadTypes.ERROR_LEVEL_SURFACE
		)
	end
	local extension = RobloxFactory(q)
	-- written after the factory succeeded, like UseProvider's own mark (a provider that threw is not installed)
	q.Backend.provider = table.freeze({ name = "quad-roblox", version = VERSION })
	return extension
end

return {
	QuadRoblox = QuadRoblox,
}
