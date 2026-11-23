--!strict
--[[
	InstanceShorthandHandler - the UI convenience keys `UICorner` /
	`UIPadding` / `UIPaddingOffset` / `UIScale`. A special-key handler that
	finds-or-makes a MANAGED child and delegates the child's property writes to
	`Dispatch.process(child, prop, v, 1)`. `v == nil` destroys the managed child
	after `retractFrom`; the retractor is `Void`; Tween values are mapped with
	`:Mapped(wrap)` so the Tween wrapper survives and PropertyHandler stays
	the only Tween interpreter - ONE copy per emit, `:Mapped(wrap, cbWrap)` /
	`:Wrapped(cbWrap)`, callbacks from the last key only; see process. The
	`UI` prefix keeps the keys from colliding with real properties.
	Ref: M10 round20, ui-shorthand-plan.md (mechanism, Tween support, conclusion), H-218 H-135, 2026-09-28 round13 Q92, H-138

	One lookup table drives all four keys: `{ class, childName, props, wrap }`.
	`UIPadding` and `UIPaddingOffset` SHARE the managed `_quad_padding` child
	(v1 did too - `class.lua` PaddingAll/PaddingAllOffset): both delegate to
	the same four `(child, PaddingX)` chains at index 1, so the last written key
	wins per property, and `nil` on either key destroys the shared child.
	Ref: round20 Q2 (a) (ui-shorthand-plan simplification candidate), H-335

	Priority: `HANDLER_PRIORITY_NORMAL + 1` - above PropertyHandler
	by priority, not by Reflection rejection (the lower layer must
	not know the shorthand key set); below the HIGH band so `key = None`
	still reaches this handler as nil through NoneHandler's recursion.
	Ref: Q4 (a), H-138

	Managed child: created through the module's own instance path
	(`quad.Elem(class)({ Name = childName })` -`Instance.new` -> `nativeClaim`
	-> drive, so gcconn/gchold are set up exactly like any quad instance,
	`UI-5`), parented by this handler (physical attach - the same place
	InstanceChildHandler does it), and remembered in a `Relate` keyed by
	childName (lookup by reference, never `FindFirstChild`).
	The name is display/judgement only ("quad's own child"); a user-made
	`UICorner` is never touched. A managed child the user destroyed or
	re-parented is out of contract (Q5 (a)) - and note the engine does NOT
	raise on property writes to a destroyed Instance (only `Parent` is locked),
	so such a write goes to the corpse silently. What IS gated:
	the managed child holds a seat
	`(inst, childName)` in the shared ownership registry
	(`Bookkeeping.claimOwnerAt` at creation, `releaseOwner` before destroy), so
	`q.dispose(child)` refuses it and no static seat or Slot can take it.
	Ref: round10 G-6 (writes to a corpse), 2026-09-17 round10 Q48 (a) (the seat)

	Hash keys => no Length/Offset bookkeeping (array positions are array-only).
	No validation raises of its own - see the process body.
	Ref: H-39, 2026-09-07 Q17
]]

local QuadTypes = require("../../luau_packages/quad_types")

local PADDING_PROPS = { "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" }

local function identity(v: any): any
	return v
end

local function offsetUDim(v: any): any
	return UDim.new(0, v)
end

-- number -> offset UDim; a UDim (or anything else - engine validates) passes through
local function numberOrUDim(v: any): any
	if type(v) == "number" then
		return UDim.new(0, v)
	end
	return v
end

local TABLE: { [string]: { class: string, childName: string, props: { string }, wrap: (any) -> any } } = {
	UICorner = { class = "UICorner", childName = "_quad_round", props = { "CornerRadius" }, wrap = numberOrUDim },
	UIPadding = { class = "UIPadding", childName = "_quad_padding", props = PADDING_PROPS, wrap = identity },
	UIPaddingOffset = { class = "UIPadding", childName = "_quad_padding", props = PADDING_PROPS, wrap = offsetUDim },
	UIScale = { class = "UIScale", childName = "_quad_scale", props = { "Scale" }, wrap = identity },
}

local function install(quad: any)
	local dispatch = quad.Dispatch
	local Void = quad.Void
	local isTween = quad.isTween

	-- (inst, childName) -> managed child (weak-keyed by inst)
	local managed = quad.Relate()

	local function ensureManagedChild(inst: any, entry: any): any
		local child = managed:GetStrong(inst, entry.childName)
		if child == nil then
			-- late read: `quad.Elem` is merged by UseProvider after this install ran
			-- Ref: H-174
			child = quad.Elem(entry.class)({ Name = entry.childName })
			-- fresh Instance - never held, cannot raise
			-- Ref: Q48 (a)
			quad.Bookkeeping.claimOwnerAt(child, inst, entry.childName)
			child.Parent = inst
			managed:SetStrong(inst, entry.childName, child)
		end
		return child
	end

	local function destroyManagedChild(inst: any, entry: any)
		local child = managed:GetStrong(inst, entry.childName)
		if child == nil then
			return
		end
		-- retract the delegated chains BEFORE destroying - a reactive
		-- shorthand value's StateHandler subscription would otherwise pile up per
		-- destroy/recreate cycle (static values: no-op retractor, ~free)
		-- Ref: H-218
		for _, prop in entry.props do
			dispatch.retractFrom(child, prop, 1)
		end
		managed:SetStrong(inst, entry.childName, nil)
		-- free the seat before the corpse
		-- Ref: Q48 (a)
		quad.Bookkeeping.releaseOwner(child, inst)
		child:Destroy()
	end

	dispatch.addHandler({
		name = "InstanceShorthand",
		-- only string keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "string",
		isHandlable = function(_inst: any, k: any, _v: any): boolean
			return type(k) == "string" and TABLE[k] ~= nil
		end,
		priority = dispatch.HANDLER_PRIORITY_NORMAL + 1,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			local entry = TABLE[k]
			if v == nil then
				destroyManagedChild(inst, entry) -- the nil case is process's own job (ui-shorthand-plan)
				return Void
			end
			local tweenIn = isTween(v)
			-- No value gate here - the type surface is the first
			-- defense; a wrong value raises where it is first used (`UDim.new` inside `offsetUDim`
			-- for UIPaddingOffset, or the delegated property write for the others; there is no
			-- `numberOnly` field). The wrap runs BEFORE the
			-- managed child is created, so such a raise leaves no half-made child behind.
			-- Tween stays a Tween - only `.Value` is wrapped (`UI-8`, `Tween:Mapped`). The
			-- fresh object per emit is harmless: the Property handler dedups by target VALUE
			-- (an object-identity check would break exactly here)
			-- Ref: 2026-09-07 Q17 (a), H-402, round3 H-449, 2026-09-08 round3 Q25
			-- A Tween becomes ONE mapped
			-- copy per emit, shared by every delegated chain (identity wrap included -`Wrapped` instead of
			-- `Mapped`). Its callbacks are wrapped through the handle (`cb:Map` - this handler never names the
			-- callback fields): each chain's Property reports `(child, prop, mappedValue)`, and only the LAST
			-- key's report reaches the user, as `(parent, shorthand key, the value the user gave)`. The last key
			-- matters because the chains run in `entry.props` order (an array - deterministic): a callback that
			-- re-enters this shorthand synchronously (a snap, a replacement window, a new emit cancelling all
			-- four) runs when no later chain is left to overwrite with this emit's value. The parent is read at
			-- fire time (`child.Parent`), never captured - capturing it would pin it for the tween's life (the
			-- same GC reason the callbacks take no captured arguments); the managed child's teardown retracts
			-- before unparenting.
			-- Ref: 2026-09-28 round13 tween-callback-structure 8-1 (bundle 1), 2026-09-21 (the GC reason)
			local mapped
			if tweenIn then
				local lastProp = entry.props[#entry.props]
				local shortKey, userValue = k, v.Value
				local function wrapCallbacks(cb: any): any
					return cb:Map(function(f: any): any
						return function(child: any, prop: string, _value: any)
							if prop == lastProp then
								f(child.Parent, shortKey, userValue)
							end
						end
					end)
				end
				mapped = if entry.wrap == identity
					then v:Wrapped(wrapCallbacks)
					else v:Mapped(entry.wrap, wrapCallbacks)
			else
				mapped = entry.wrap(v)
			end
			local child = ensureManagedChild(inst, entry)
			for _, prop in entry.props do
				dispatch.process(child, prop, mapped, 1) -- new chain per (child, prop), index 1
			end
			-- nothing to undo - destruction is the `v == nil` path
			-- Ref: H-135
			return Void
		end,
	} :: QuadTypes.Handler)
end

return install
