--!strict
--[[
	PreRef - a `Ref` with a construction-time fire contract. SAME runtime as `Ref` (`.Value`/
	`:Set`/`:Callback`/`:Wait` ...), plus:
	  - the `PreRefBrand` brand on top of `RefBrand`/`EpochBrand` (multi-tagging -
	    `isRef` is true for all three kinds, `isPreRef` only for this one,
	    `brand-plan.md`), and the type marker `__quadPreRef` for the
	    nominal type `QuadTypes.PreRef<T>`;
	  - `_fired = false` - the one-shot guard the dispatch pre-pass
	    flips when it consumes the slot; a fired PreRef placed again errors
	    there (stale `.Value` would silently re-fire callbacks; a PreRef has
	    no notion of being cancelled).
	Timing: fires BEFORE anything else happens to the instance - the pre-pass
	hoists every PreRef regardless of its array position (relative order among
	PreRefs = array index order).
	Children-array literal item ONLY - Modifier fields / Source / Store values
	are rejected by the types and at run time - a Modifier field when it is set (Quad0057), a string key by
	the FALLBACK guard (Quad0068).
	Ref: H-300 ref-plan.md (phase option dropped, PreRef added; PreRef has no cancel)
]]

local Brand = require("../Brand")
local QuadTypes = require("../../luau_packages/quad_types")
local Err = require("../ErrorNamespace")
local tagged = require("../Ref")._tagged
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

export type PreRef<T> = QuadTypes.PreRef<T>

local function PreRef<T>(default: T): PreRef<T>
	return tagged(default, Brand.PreRefBrand, "__quadPreRef") :: PreRef<T>
end

-- Tag as a public surface function so its errors blame the caller
-- Ref: H-231
Err.setFuncLevel(SURFACE, PreRef)

return PreRef
