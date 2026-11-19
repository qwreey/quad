--!strict
--[[
	The `None` sentinel + its handler.

	`None` is a real value meaning "explicitly nothing" (`modifier-plan.md`
	2-1): ordered arrays (`flattened`, `bk.sourceList`) stay hole-free with it -
	`nil` would be indistinguishable from "not filled yet". `isNone` is
	`v == None` (identity - no Brand, `Brand.luau` header). Frozen so nothing
	can mutate the shared sentinel; the metatable names it for diagnostics.
	The top-level `init.luau` re-exports the value.

	A top-level module beside `Void.luau`: None is a value, so its handler is
	registered by THIS module's `Init` - each object is known where it is declared
	(Effect.luau/Observer.luau shape: pull `InitDispatch` via `RunInit`, then
	`addHandler`), so Dispatch does not depend on the core objects. What stays in
	Dispatch: `NilHandler` (a number-key real `nil` is an empty seat, not an object -
	the drive's own terminal) and the `Processed*` nop terminals.

	  - `NoneHandler` - recursion ONLY: matches `v == None` anywhere (array or
	    hash -`drive` has no None skip branch) and hands `nil` down with
	    `index + 1`. The real cleanup lives in one place (`NilHandler` at a
	    number key / whatever handler owns the hash key), and the descending diff
	    already retracts a previous occupant when the handler changes, so its
	    retractor is the shared no-op `Void`.

	The frozen marker-sentinel constructor (`sentinel`) is NOT here: the `Processed*`
	sentinels in `Dispatch/` need it and this module requires `Dispatch` for its
	registration, so it sits in the Dispatch leaf `Dispatch/Handler.luau` (no cycle).
	Ref: 2026-10-01 H-233 H-278 dispatch-core-plan.md (None sentinel), modifier-plan.md 2-1
]]

local Void = require("./Void")
local InitDispatch = require("./Dispatch")
local sentinel = require("./Dispatch/Handler").sentinel
local QuadTypes = require("../luau_packages/quad_types")

-- The sentinel carries one MARKER field so
-- its TYPE becomes structurally expressible (`QuadTypes.None`; the
-- backend prop/children unions need it; an empty table type would match every
-- table; "marker" on purpose - NOT a `Brand.luau` Brand, which this value
-- deliberately has none of). Runtime judgement is STILL identity (`v == None`) - the field is
-- advisory typing only, and freezing keeps it untouchable.
-- Ref: 2026-09-02 H-300 (a)
local None = sentinel("None")

-- Called once per module instance (top-level `init.luau` -`module:RunInit(None.Init)`).
-- The handler closes over that instance's dispatch (the factory pattern);
-- addHandler tags the received functions into the shared error namespace itself.
-- Ref: H-174
local function Init(module: any)
	module:RunInit(InitDispatch) -- idempotent pull
	local dispatch: QuadTypes.Dispatch = module.Dispatch
	dispatch.addHandler({
		name = "NoneHandler",
		-- the sentinel itself - real nil can't come out of a table traversal;
		-- reactive nil is NilHandler's (array) or the key's own handler's (hash)
		isHandlable = function(_inst: any, _k: any, v: any): boolean
			return v == None
		end,
		priority = dispatch.HANDLER_PRIORITY_HIGH,
		process = function(inst: any, k: any, _v: any, index: number): (any?, boolean) -> ()
			-- recursion only - once we pass nil the sentinel no longer exists,
			-- and the next priority scan narrows naturally (same shape as
			-- StateHandler's realv recursion; same no-infinite-loop argument).
			dispatch.process(inst, k, nil, index + 1)
			return Void
		end,
	})
end

return { None = None, Init = Init }
