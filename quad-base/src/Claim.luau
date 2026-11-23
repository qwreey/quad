--!strict
--[[
	`Claim(inst, descriptor) -> inst` - take ownership of an EXISTING tree
	(PlayerGui children, `template:Clone()` copies, Studio-authored GUI) and
	drive it like a quad-made one. quad-base owns the traversal/bookkeeping and
	the provider hands only two ops (`nativeClaim`, `nativeFindChild`), so a
	backend implements the handles and not the algorithm.

	Shape (a layer ON TOP of drive, handlers unchanged; TWO passes):
	  pass 1 `resolve` - DFS down resolving mapper descriptors by key
	  (`nativeFindChild`), validating only (one-shot, props table, absence /
	  class mismatch, one descriptor per child) and stacking a bottom-up plan;
	  pass 2 `commit` -`nativeClaim` every planned inst ROOT-FIRST (the first
	  mutation is the root claim, so an already-claimed root touches nothing;
	  each inst is claimed BEFORE its drive - same reason `New`'s 2) precedes
	  3) 4)), then drive children bottom-up, then the parent.
	  A resolved child's array slot is REPLACED by its Instance so
	  `InstanceChildHandler` sees a plain static child (2 - the PreRef
	  "Processed sentinel" half of the idiom is deliberately NOT taken).

	Descriptors are one-shot (`_fired`, PreRef idiom) - reuse errors.
	Double claim: pass 1 asks `isClaimed` first and raises
	`Quad0029`; `nativeClaim`'s own setup-presence error (no registry
	here) is only reachable through UB paths (destroyed-before-GC re-claim).
	Name duplication is UB (debug-mode checks are the debug tooling's, not ours).

	Implementation picks the plan left open (all vetoable):
	  - user table mutated IN PLACE (a fresh table would shift
	    ProcessedModifier slots/indices away from `New`'s - the 2 caveat
	    that motivated the choice);
	  - descriptors hidden inside Modifier FIELDS are not visited by the
	    DFS (a Modifier is a property bag - a descriptor in a field is a
	    misuse, and flatten only merges fields into the hash part);
	  - flatten is owned by `Dispatch.drive`, so this path gets Modifier
	    consumption for free by calling `drive` - nothing Claim-specific;
	  - generic descriptor factory (`q.Raw.Mapper(className)`) + root
	    sentinel `MapperRoot` live HERE (base); the backend's typed
	    `q.Mapper "Frame"` is built on it.
	Ref: 2026-09-04 H-303 H-539 H-551 Q64 round11 round14 round17 Q4 claim-plan 2 3 4 6 7-10 9
]]

local Brand = require("./Brand")
local QuadTypes = require("../luau_packages/quad_types")
local sentinel = require("./Dispatch/Handler").sentinel
local debugPrint = require("./DebugPrint") -- `q.debug` diagnostics (prefix + one channel)
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- Root key sentinel - the value behind `q.MapperRoot`.
-- Ref: claim-plan 7-1
local MapperRoot = sentinel("MapperRoot")

local function Init(module: any)
	local Err = module.errorNamespace

	-- (className)(key)(props) -> descriptor. The backend's `q.Mapper "Frame"` is this
	-- curried factory with types on top.
	local function newMapperClass(className: string): (key: any) -> (props: any) -> any
		if type(className) ~= "string" or className == "" then
			-- The sibling factories (`Modifier.TypedFactory`/`DefineSubtype`) gate the name the same way
			-- Ref: H-568 round11
			Err.errorBeforeNearest(
				`Quad0026 Raw.Mapper: className must be a non-empty string (got {typeof(className)})`,
				SURFACE
			)
		end
		local function keyed(key: any): (props: any) -> any
			local function staged(props: any): any
				local desc = {
					-- Type marker only; the check is the brand
					-- Ref: H-300
					_mapper = true :: true,
					_className = className,
					_key = key,
					_props = props,
					_fired = false,
				}
				Brand.MapperBrand:Register(desc)
				return desc
			end
			Err.setFuncLevel(SURFACE, staged)
			return staged
		end
		Err.setFuncLevel(SURFACE, keyed)
		return keyed
	end

	-- DFS resolve + bottom-up drive - TWO passes: pass 1 resolves the whole tree WITHOUT
	-- touching anything (`_fired`/props/`nativeFindChild`/`isClaimed` checks only - the pre-pass
	-- rule: a multi-element op validates everything before it mutates), pass 2 claims + drives
	-- bottom-up. Claiming the root before its children were looked up would leave root (and
	-- every earlier sibling) claimed on a missing/wrong-class child, and a fixed retry would die
	-- on "already claimed" instead of the real cause. What remains non-atomic: the drive itself
	-- (a handler throw mid-tree - the element constructor's general mid-throw UB).
	-- Ref: H-30 H-31 H-425 H-471 H-539 Q64 round10 round11 claim-plan 4
	type Step = { inst: any, desc: any, children: { [number]: any } }
	local function resolve(inst: any, desc: any, plan: { Step }, seen: { [any]: boolean })
		if desc._fired or seen[desc] then -- `seen`: the same descriptor at two slots of one tree
			Err.errorBeforeNearest(
				"Quad0027 Claim: mapper descriptor was already used (descriptors are one-shot)",
				SURFACE
			)
		end
		seen[desc] = true
		if seen[inst] then
			-- Two DIFFERENT descriptors resolving to the same child would pass pass 1 and the second
			-- `nativeClaim` would die mid-commit with a leaf message
			-- Ref: H-551 round11
			Err.errorBeforeNearest(
				`Quad0028 Claim: two mapper descriptors resolved to the same Instance {tostring(inst)} - each child needs exactly one descriptor`,
				SURFACE
			)
		end
		seen[inst] = true
		-- Ask the backend's `isClaimed` in the validating pass: an already-owned child (a widget parked
		-- in a template, a child claimed earlier) would otherwise pass pass 1 and die in `commit` at its
		-- `nativeClaim` with the provider's leaf message, leaving the root and earlier siblings claimed
		-- (and the root unclaimable for good). Only an unclaimed Instance can be claimed. The root goes
		-- through here too, so a double claim of the root carries the Instance's name instead of the
		-- provider's bare line.
		-- Ref: 2026-09-18 Q64 round11
		if module.Backend.isClaimed(inst) then
			Err.errorBeforeNearest(
				`Quad0029 Claim: {tostring(inst)} is already claimed by quad - an Instance quad made (q.Elem) or already Claimed cannot be claimed again (leave it out of the descriptor and drive it separately, or dispose it and rebuild)`,
				SURFACE
			)
		end
		-- A non-table props must fail here: in the `for` below it would die AFTER
		-- `nativeClaim`/`_fired` were committed, and a fixed retry would then hit
		-- "already claimed". `drive`'s own gate comes too late for Claim.
		-- Ref: H-256 H-419 H-425
		if type(desc._props) ~= "table" then
			Err.errorBeforeNearest(`Quad0030 Claim: mapper props must be a table (got {typeof(desc._props)})`, SURFACE)
		end
		-- The same generalized iteration as `drive`: `ipairs` stops at a nil hole, so a descriptor
		-- after the hole would leak unresolved into drive. Holes themselves are the `or None`
		-- idiom's job - here we see every array slot drive sees.
		-- Ref: H-304
		local children: { [number]: any } = {}
		for i, v in desc._props :: { [any]: any } do
			-- No array-key domain check here. Pass 1 is a pure MAPPING pass: find the descriptors among
			-- the props, resolve them to Instances and stack the plan so the drive order matches `New`'s.
			-- A bad array key (`[0]`, `[1.5]`, descriptor or not) is `drive`'s `Quad0085`, raised after
			-- claim/drive of what precedes it - documented (roblox/04). `Quad0031` is retired.
			-- Ref: 2026-10-01 H-560 Q85 round11 round13
			if type(i) == "number" and Brand.isMapperDescriptor(v) then
				-- Name duplication is UB (debug checks belong to the debug tooling). Absence fails fast:
				-- left to crash naturally it dies deep in Relate with a leaf message that shows neither
				-- the key nor the subject. A non-string key (M.Root in a child slot, a number) is
				-- backend-defined - Roblox's FindFirstChild raises its own error on it
				-- Ref: 2026-09-16 H-418 H-442 H-504 G-5 round10 claim-plan 3 7-1
				if module.debug and type(v._key) ~= "string" then
					debugPrint(
						`Claim: child descriptor key is a {typeof(v._key)} - M.Root is only for the root descriptor; a child key is a name`
					)
				end
				-- The descriptor's class goes to the backend - a same-name child of another class is
				-- "not matched" (Roblox: `IsA`; mock: ClassName)
				-- Ref: 2026-09-17 Q49 round10
				local child = module.Backend.nativeFindChild(inst, v._key, v._className)
				if child == nil then
					Err.errorBeforeNearest(
						`Quad0032 Claim: no child matched key {tostring(v._key)} under {tostring(inst)} (mapper {tostring(
							v._className
						)}) - a child with that name must also be a {tostring(v._className)}`,
						SURFACE
					)
				end
				resolve(child, v, plan, seen)
				children[i] = child
			end
		end
		table.insert(plan, { inst = inst, desc = desc, children = children }) -- children first: the drive order is bottom-up
	end

	local function commit(plan: { Step })
		-- Claims go ROOT-FIRST (reverse of the bottom-up plan) so `nativeClaim(root)` is the first
		-- mutation - with claims interleaved bottom-up, an already-claimed root would be reported only
		-- after every child had been claimed AND driven. Drives still run bottom-up below; "claim
		-- before its drive" holds for every inst.
		-- Ref: H-551 round11 claim-plan 4
		for i = #plan, 1, -1 do
			local step = plan[i]
			module.Backend.nativeClaim(step.inst) -- own it first; inst-keyed Relate entries start below
			-- Consume the descriptor only once the claim is ours - a nativeClaim raise (already
			-- claimed) would otherwise burn it first, and the retry would report "already used"
			-- instead of the real cause
			-- Ref: H-425 H-471 claim-plan 7-9
			step.desc._fired = true
		end
		for _, step in plan do
			local inst, desc = step.inst, step.desc
			local props = desc._props
			for i, child in step.children do
				-- Replace with the resolved Instance so InstanceChildHandler takes it as is. The child
				-- was claimed and driven by an earlier step (bottom-up).
				-- Ref: claim-plan 2 4
				props[i] = child
			end
			module.Dispatch.drive(inst, props)
		end
	end

	local function Claim(inst: any, desc: any): any
		-- Every check inside ONE `q.Claim` call (these two and pass 1's `Quad0027` to `0030`/`0032`;
		-- `0031` retired) blames NEAREST. Nothing in quad re-enters `Claim` - `resolve`/`commit` are
		-- untagged locals - so its own frame is the only tagged one below the user's line;
		-- OUTERMOST would skip it and name the `:Set` that woke a callback calling `Claim`.
		-- (`drive`/`bindLifetime`/`getOffsetAt` stay OUTERMOST: reached through tagged handler
		-- layers, where the nearest frame is quad's own.)
		-- Check the first argument: a nil or non-Instance would reach the backend's `nativeClaim`,
		-- whose first line indexes it (raw VM error blaming `LifetimeHandle.luau`). `isInst` is the
		-- backend's own predicate (the base stub raises a clear "not installed" error).
		-- Ref: 2026-09-29 H-418 G-06 Q89 round13
		if not module.Backend.isInst(inst) then
			Err.errorBeforeNearest(
				`Quad0033 Claim: first argument must be an Instance of the installed backend (got {typeof(inst)})`,
				SURFACE
			)
		end
		if not Brand.isMapperDescriptor(desc) then
			Err.errorBeforeNearest(
				'Quad0034 Claim: second argument must be a mapper descriptor (q.Mapper "Frame" (key) {…})',
				SURFACE
			)
		end
		-- A DEBUG check, not a runtime guard: the root descriptor's key is never read, so
		-- `M.Frame("SomeName")` at the root claims `inst` itself
		-- Ref: G-4 round10 claim-plan 3 7-1
		if module.debug and desc._key ~= MapperRoot then
			debugPrint(
				`Claim: the root descriptor's key {tostring(desc._key)} is ignored - the root takes M.Root; put a keyed descriptor in the root's props instead`
			)
		end
		local plan: { Step } = {}
		resolve(inst, desc, plan, {})
		commit(plan)
		return inst
	end

	module.Claim = Claim
	module.MapperRoot = MapperRoot
	module.Raw.Mapper = newMapperClass
	-- isMapperDescriptor is owned by the init.luau literal alone; do not assign it here too
	Err.setFuncLevel(SURFACE, Claim, newMapperClass)
end

return Init
