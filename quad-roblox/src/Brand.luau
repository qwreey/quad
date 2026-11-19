--!strict
--[[
	Brand - quad-roblox's brand instances and predicates. The factory `Brand()`
	lives in quad-types so each package brands its own value types without
	quad-base; quad-base's `Brand.luau` is the same shape for the base types.
	Ref: 2026-09-07 brand-plan.md

	`TweenBrand`/`isTween` live here with `Tween.luau`: the option vocabulary is
	Roblox's, so the value type is a backend value. `isTween` is also installed
	on the module instance (Tween.luau's install) - the `is<Brand>` module field
	is the provider-brand contract, and the predicate is registered in the
	module instance's `BrandPredicates` at install (`RobloxFactory.luau`):
	quad-base's diagnostic scans the module's `is*` fields and trusts only
	registered ones (no Dispatch op).
	Ref: tween-plan.md (package boundary), 2026-09-08 round3 Q27, 2026-09-28 round13 Q106
]]

local QuadTypes = require("../luau_packages/quad_types")

local TweenBrand = QuadTypes.Brand()

local function isTween(x: any): boolean
	return TweenBrand:Is(x)
end

return {
	TweenBrand = TweenBrand,
	isTween = isTween,
}
