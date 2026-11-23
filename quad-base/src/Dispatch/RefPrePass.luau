--!strict
--[[
	PreRef/PostRef pre-pass + `Processed*Ref` sentinels/handlers: the pre-pass,
	hoisting and `ProcessedPreRef`; one sweep collects both kinds, and
	`postRefList` is drained after the body loop.
	Ref: ref-plan.md PreRef, PostRef

	Lives under Dispatch/ because the pre-pass is `drive`'s own stage (a)/(c)
	and the sentinels are Dispatch's concept (a consumed slot), so Dispatch can
	require this file without a cycle (`Ref/init.luau` requires Dispatch for its
	handler registration). The leaf handler and the two dynamic-path
	guards stay in `Ref/init.luau`; the two `Processed*Ref` nop terminals are
	registered by `Dispatch/init.luau` itself (with
	`ProcessedModifierHandler`, one local factory there).
	Ref: 2026-10-01 H-278

	  prePass(inst, flattened) -> postRefList?
	      one index-order walk of the array part:
	        isPreRef(v)  -> one-shot guard, `v:Set(inst)` NOW, slot := ProcessedPreRef
	        isPostRef(v) -> one-shot guard, push, slot := ProcessedPostRef
	      (`flatten` has already run - Modifier fields are hash keys by now,
	       so a PreRef hidden in a Modifier field never reaches here - and
	       the Modifier already refused it when the field was set: Quad0057)
	  firePostRefs(inst, list)
	      `v:Set(inst)` in push (= array index) order - called by `drive` after
	      the body loop and BEFORE the batch closes (the gate is still
	      on, one recompute catches up whatever a callback mutates). Every
	      child is placed physically by then; parent attachment is not part of
	      the contract either way.
	Ref: H-17 m8-implementation-round18-brief Q6
	  ProcessedPreRef / ProcessedPostRef - the sentinels; their handlers
	      (HIGH, `v == sentinel`, offsetSource None -> length 0 -> Void, the
	      `ProcessedModifierHandler` shape) are `Dispatch/init.luau`'s.

	One-shot: a fired PreRef/PostRef placed again is an error at the pre-pass
	(stale `.Value` would silently re-fire callbacks). `errorBefore`: the
	pre-pass runs inside the tagged `drive`, so the outermost surface's caller
	(the user's `q.Elem "Frame" {}` line) is blamed (same as the flatten rejection).
	Ref: H-272 H-312
]]

local Brand = require("../Brand")
local QuadTypes = require("../../luau_packages/quad_types")
local Err = require("../ErrorNamespace")
local sentinel = require("./Handler").sentinel -- the shared frozen marker-sentinel constructor
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local isPreRef = Brand.isPreRef
local isPostRef = Brand.isPostRef

local ProcessedPreRef = sentinel("ProcessedPreRef")
local ProcessedPostRef = sentinel("ProcessedPostRef")

local function fireOnce(v: any, kind: string)
	-- The mark goes up when the slot is PROCESSED, not when the callback fires, so the message
	-- says "already used" rather than "already fired" (a PostRef consumed by a mount that threw
	-- first never fired). `_fired` stays set here, before the fire.
	-- Ref: 2026-10-01 Q83 round13 ref-plan.md PostRef consumption timing
	if v._fired then
		Err.errorBefore(
			`Quad0069 {kind}: already used - a {kind} is one-shot (used up once quad places it, fired or not); make a new one for each instance`,
			SURFACE
		)
	end
	v._fired = true
end

local function prePass(inst: any, flattened: { [any]: any }): { any }?
	local postRefList: { any }? = nil
	for i = 1, #flattened do
		-- consumed IN PLACE (`ProcessedPreRef`/`PostRef` replace the slot) - the same
		-- contract as Modifier `flatten`: a props table belongs to one drive; driving
		-- the same table again sees sentinels, not the one-shot values
		-- Ref: H-339
		local v = flattened[i]
		if isPreRef(v) then
			fireOnce(v, "PreRef")
			v:Set(inst) -- fire, then consume (canon order - bind-system pipeline (a))
			flattened[i] = ProcessedPreRef
		elseif isPostRef(v) then
			fireOnce(v, "PostRef")
			if postRefList == nil then
				postRefList = {}
			end
			table.insert(postRefList :: { any }, v) -- push, then consume (canon order)
			flattened[i] = ProcessedPostRef
		end
	end
	return postRefList
end

local function firePostRefs(inst: any, list: { any })
	for _, v in list do
		v:Set(inst)
	end
end

local module = {
	ProcessedPreRef = ProcessedPreRef,
	ProcessedPostRef = ProcessedPostRef,
	prePass = prePass,
	firePostRefs = firePostRefs,
}

return module
