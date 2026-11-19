--!strict
--[[
	PostRef - a `Ref` with a construction-time fire contract. SAME runtime as `Ref` (`.Value`/
	`:Set`/`:Callback`/`:Wait` ...), plus:
	  - the `PostRefBrand` brand on top of `RefBrand`/`EpochBrand` (multi-tagging -
	    `isRef` is true for all three kinds, `isPostRef` only for this one,
	    `brand-plan.md`), and the type marker `__quadPostRef` for the
	    nominal type `QuadTypes.PostRef<T>`;
	  - `_fired = false` - the one-shot guard the dispatch pre-pass
	    flips when it consumes the slot; a fired PostRef placed again errors
	    there (stale `.Value` would silently re-fire callbacks; a PreRef has
	    no notion of being cancelled).
	Timing: fires AFTER this instance's array part (children, subtrees) and hash
	part (properties, events) are all done. Parent attachment is NOT part of
	the contract either way - only "all children are attached".
	Children-array literal item ONLY - Modifier fields / Source / Store values
	are rejected by the types and at run time - a Modifier field when it is set (Quad0057), a string key by
	the FALLBACK guard (Quad0068).
	Ref: H-300 ref-plan.md (PostRef; PreRef has no cancel), M8 brief 0 Q6
]]

local Brand = require("../Brand")
local QuadTypes = require("../../luau_packages/quad_types")
local Err = require("../ErrorNamespace")
local tagged = require("../Ref")._tagged
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

export type PostRef<T> = QuadTypes.PostRef<T>

local function PostRef<T>(default: T): PostRef<T>
	return tagged(default, Brand.PostRefBrand, "__quadPostRef") :: PostRef<T>
end

-- Tag as a public surface function so its errors blame the caller
-- Ref: H-231
Err.setFuncLevel(SURFACE, PostRef)

return PostRef
