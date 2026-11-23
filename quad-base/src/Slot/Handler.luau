--!strict
--[[
	SlotHandler - the top-level dispatch path for a Slot placed at a children
	array slot. base owns the
	reconciliation; the actual Parent ops are the injected native* layer.

	`register(dispatch, module)` is called by Slot.Init (the
	owning module), after `module._slotInternal` and `module.Dispatch`
	both exist. Observer.luau/Effect.luau's registerDispatchHandlers is the shape precedent.
	Ref: H-278 slot-plan.md
]]

local QuadTypes = require("../../luau_packages/quad_types")
local Err = require("../ErrorNamespace")
local ModuleIdentity = require("../ModuleIdentity")
local DebugKeyFilter = require("../DebugKeyFilter")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local function register(dispatch: any, module: any)
	local internal = module._slotInternal -- the internal surface init exposes (not the split's `S`)
	dispatch.addHandler({
		name = "SlotHandler",
		-- Only number keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "number",
		isHandlable = function(_inst: any, k: any, v: any): boolean
			-- Array-position guard (Tag/Attr handlers do the same):
			-- a Slot at a NAME key must not match - otherwise claim/bindLifetime
			-- commit before Bookkeeping.checkPosition throws an internal error
			-- and the ownership/lifetime bind is orphaned.
			-- Positive integer only: the public `Dispatch.process(inst, 0, slot, 1)` would
			-- otherwise commit the seat before `checkPosition`
			-- Ref: 2026-09-17 H-52
			return type(k) == "number" and k >= 1 and k % 1 == 0 and internal.isSlot(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_HIGH,
		process = function(inst: any, k: any, slotValue: any, _index: number): (any?, boolean) -> ()
			-- The pre-pass, top-level twin - a destroyed Slot
			-- must fail BEFORE `claimOwnerAt`/`bindLifetime` commit, or the corpse is
			-- owned by `inst` for good (the NOOP retractor never releases it)
			-- Ref: H-103 H-407 H6-19
			if slotValue._destroyed then
				Err.errorBefore("Quad0140 Slot: destroyed Slot cannot be mounted", SURFACE) -- error-code: shared
			end
			ModuleIdentity.assertOwnAtDispatch(module, slotValue, "Slot") -- before claim/bind commit (same reason as above)
			if internal.claimOwnerAt(slotValue, inst, k) then
				module.Backend.bindLifetime(inst, slotValue)
				internal.attachSlot(slotValue, inst, inst, k)
				internal.settleIdle() -- `slot:WhenIdle` requests made inside the mount's backend call
			end
			return function(nextValue: any, _retracting: boolean)
				-- nextValue is nil or a Slot the same handler will process (typed)
				if slotValue == nextValue then
					return
				end
				internal.unmountSlotTree(slotValue)
				-- The one terminal-registration body
				-- Ref: H-39
				module.Bookkeeping.setEmpty(inst, k)
				module.Backend.unbindLifetime(slotValue)
				internal.releaseOwner(slotValue, inst)
			end
		end,
	} :: QuadTypes.Handler)
	-- No FALLBACK guard: it would repeat what Dispatch's no-match message already says
	-- for a branded value at a string key (`Quad0076` "a quad value at a string key: it belongs in a numeric
	-- (array) slot"), and the debug filter below covers the key that names a real property. `Quad0141`
	-- is retired.
	-- Ref: 2026-10-02 H-567 round11
	DebugKeyFilter.register(dispatch, "SlotStringKeyDebugFilter", function(v: any): string?
		return if internal.isSlot(v) then "Slot" else nil
	end)
end

return { register = register }
