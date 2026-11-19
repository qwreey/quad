--!strict
--[[
	Handler - the handler contract (types) + the shared frozen marker-sentinel
	constructor. The handler contract:

	  isHandlable(inst, key, value) -> boolean  -- pure, fast predicate (no side
	                                            -- effects; validation happens
	                                            -- *after* selection, inside process)
	  priority: number                          -- open numeric space; use the
	                                            -- HANDLER_PRIORITY_* band constants
	                                            -- (defined in quad-types, re-exported
	                                            -- on the module) +/- offsets
	  keyType: ("number" | "string")?           -- optional:
	                                            -- the only key type this handler can
	                                            -- match - getHandler scans per-type
	                                            -- buckets; absent = every bucket.
	                                            -- isHandlable stays the decider.
	  debugOnly: boolean?                       -- optional: true =
	                                            -- a candidate only on scans where
	                                            -- `module.debug` is on (read per scan);
	                                            -- its isHandlable may print a diagnostic
	                                            -- - the one exception to "no side effects".
	  process(inst, key, value, index) -> retractor
	     -- does the work and returns the closure `(nextValue, retracting)` that
	     -- undoes exactly what this call did. Returning nil is a contract
	     -- violation (Dispatch errors immediately); return `Void` when there is
	     -- nothing to undo.
	     -- `nextValue` is either nil (plain retract) or a new value this same
	     -- handler is about to process - nothing else can arrive (descending
	     -- diff). `retracting` is true on a plain retract and
	     -- false when the same handler reprocesses `nextValue` right after.
	Ref: 2026-09-01 2026-10-01 H-162 H-258 H-484 Q37 Q135 round7 round13 dispatch-core-plan.md

	This file is a leaf on purpose: concrete handlers and `Dispatch/init.luau`
	both depend on it, never the other way around (Dispatch is not a
	primitive - the dependency is one-way). The type itself is owned by
	`quad-types` (so `Quad.Dispatch.addHandler` and backends share it) and only
	re-exported here.

	`sentinel(name)`: the one constructor for
	every frozen marker sentinel -`None` (top-level `None.luau`), the drive's own
	`ProcessedModifier` (`Dispatch/Modifier/init.luau`) / `ProcessedPreRef`-`PostRef`
	(`Dispatch/RefPrePass.luau`), Slot's `Detach`/`KeyGone` and Claim's `MapperRoot`. It must sit in a leaf both sides can require: `None.luau` ->
	`Dispatch/init.luau` -> `Dispatch/RefPrePass.luau` would otherwise loop back to `None.luau`.
	Ref: 2026-10-01
]]

local QuadTypes = require("../../luau_packages/quad_types")

export type Handler = QuadTypes.Handler

-- The sentinel carries one MARKER field `__quad<Name> = true` so its
-- TYPE is structurally expressible, plus a `__tostring` - kept in one place so the
-- sentinel convention cannot drift between copies. Runtime judgement
-- is identity (`v == sentinel`); freezing keeps the shared value untouchable.
-- Ref: H-300 M8 3)
local function sentinel(name: string): any
	return table.freeze(setmetatable({ ["__quad" .. name] = true :: true }, {
		__tostring = function()
			return name
		end,
	}))
end

return { sentinel = sentinel }
