--!strict
--[[
	Blocker — value-based emit deferral, as a POLICY on top of `state:Gate`.
	`.claude/base/blocker-plan.md` "메커니즘 (확정)", `.claude/base/gate-plan.md`
	5번 (`blocker:Policy(emit)`), as-is.

	  Blocker() -> blocker
	  blocker:On()              -- Blocking = true, nothing else
	  blocker:Off()             -- Blocking = false FIRST, then every registered handle with emit=true
	  blocker:OffWithoutEmit()  -- same path with emit=false: the withheld batch is DISCARDED
	  blocker.Blocking          -- read-only boolean (2026-09-15: one field replaces the old flag + accessor pair)
	  blocker:Policy(emit) -> onUpstreamEmit
	                            -- this blocker's gate policy as a value; registers the
	                            -- onunblock handle at THIS call (weak-key set)
	  state:Apply(blocker)      -- == state:Gate(function(emit) return blocker:Policy(emit) end)
	                            -- via the method-form `__apply` (`H-158`; old `state:Block` is gone)

	Ownership (`H-63`): the handle set is weak-key; the strong owner of a handle
	is the `onUpstreamEmit` closure the policy returns (upvalue), so a handle
	lives exactly as long as its GateNode. A Blocker holding handles strongly
	was rejected — it would pin every gated state and its upstream chain.
	`Off`/`OffWithoutEmit` snapshot the set before walking (a flush can create
	new gates mid-walk). `Blocking` is a plain boolean — nesting the same
	Blocker is deliberately unsupported; make a new one per overlapping batch.
	"HasBlockedEmit" has no field here: it IS `next(gate._withheld) ~= nil`, and
	the gate's `emit(commit) -> boolean` is the only channel to it.

	Dependency-free leaf (`Brand` only) — it never touches lifetime gates, so it
	is shared across quad instances like `Ref`.
]]

local Brand = require("./Brand")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

export type Blocker = QuadTypes.Blocker

local BlockerBrand = Brand.BlockerBrand
local DispatchHintBrand = Brand.DispatchHintBrand -- `q.Protocols.DispatchHint` (round14 Q161)

local WEAK_KEY_MT = { __mode = "k" }

local BlockerImpl = {}
BlockerImpl.__index = BlockerImpl
-- `__tostring` (2026-09-08, advisory 권고 1)
function BlockerImpl.__tostring(self: any): string
	return `Blocker({if self.Blocking then "on" else "off"})`
end
-- round14 Q161·Q182 (a) (user decision 2026-10-06): the `q.Protocols.DispatchHint` hook — a Blocker is a
-- gate policy applied to a State, never a prop value (it used to get the "belongs in a numeric slot" hint,
-- which raised again there)
function BlockerImpl.__dispatchHint(_self: any, _key: any): string?
	return "a Blocker is not a value for any key: apply it to a State (state:Apply(blocker)) and place that State"
end


function BlockerImpl.On(self: any): any
	self.Blocking = true
	return self
end

-- Shared by Off/OffWithoutEmit — the only difference is the flag passed on.
local function runHandles(self: any, doEmit: boolean)
	local snapshot: { (boolean) -> () } = {}
	for handle in self._handles do -- `H-63` (3): snapshot, then walk
		snapshot[#snapshot + 1] = handle
	end
	for _, handle in snapshot do
		if self.Blocking then
			-- `H-203` (a): a downstream fired by an earlier handle's flush re-blocked
			-- this blocker — stop; the remaining handles keep their withheld batches
			-- for the next Off. A half-flushed stop is fine by quad's contract
			-- (user, 2026-08-31: "중간에서 멈춰도 quad 정의 상 문제는 없는 상태").
			return
		end
		handle(doEmit)
	end
end

function BlockerImpl.Off(self: any): any
	self.Blocking = false -- first, so a flush that re-enters sees the blocker open
	runHandles(self, true)
	return self
end

function BlockerImpl.OffWithoutEmit(self: any): any
	self.Blocking = false
	runHandles(self, false)
	return self
end

-- The gate policy, as a value. `emit` is the gate's flush: `emit()` propagates
-- the withheld batch, `emit(false)` discards it, both no-ops on an empty batch
-- (so the handle is idempotent for free — gate-plan 8번).
function BlockerImpl.Policy(self: any, emit: (boolean?) -> boolean): () -> ()
	if type(emit) ~= "function" then
		-- `H-492` (2026-09-08 2차 감사 F-1/I-2): the only gate-policy surface without an
		-- argument gate — a non-function sat in `_handles` until `Off()` called it,
		-- blaming `Blocker.luau` with a raw VM error. Siblings `State:Gate`/`State:Apply` gate here.
		Err.errorBeforeNearest(`Quad0017 Blocker: Policy emit must be a function (got {typeof(emit)})`, SURFACE)
	end
	local function handle(doEmit: boolean)
		if doEmit then
			emit()
		else
			emit(false)
		end
	end
	self._handles[handle] = true -- `H-63` (1): weak-key set
	return function() -- onUpstreamEmit — `H-63` (2): THIS closure is the handle's strong owner
		if self.Blocking then
			return -- the gate already put the source into its withheld set; nothing to do
		end
		handle(true) -- open: pass through — going through `handle` is what keeps it alive (upvalue)
	end
end

-- Applicative factory, method form (`H-158`): `state:Apply(blocker)`.
function BlockerImpl.__apply(self: any, state: any): any
	-- round10 H-2: the one gate-policy entry without an argument gate (`H-492` closed `Policy`'s `emit`;
	-- `TimedGate:__apply` and every sibling `Apply` check the target) — `__apply(5)` died on `.Gate`
	if not Brand.isState(state) then -- code-review: `{ Gate = f }` passed the duck check
		Err.errorBeforeNearest(`Quad0018 Blocker: Apply target must be a State (got {typeof(state)})`, SURFACE) -- error-code: shared
	end
	return state:Gate(function(emit)
		return self:Policy(emit)
	end)
end

local function Blocker(): Blocker
	local self = setmetatable({
		Blocking = false,
		_handles = setmetatable({}, WEAK_KEY_MT),
	}, BlockerImpl)
	BlockerBrand:Register(self)
	DispatchHintBrand:Register(self)
	return (self :: any) :: Blocker
end

-- `H-231`: public surface joins the shared error-namespace tag layer
Err.setFuncLevel(SURFACE, BlockerImpl.On, BlockerImpl.Off, BlockerImpl.OffWithoutEmit, BlockerImpl.Policy, BlockerImpl.__apply, Blocker)

return Blocker
