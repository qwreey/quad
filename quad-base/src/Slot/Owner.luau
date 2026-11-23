--!strict
--[[
	Slot/Owner.luau - the elementOwner ownership ops (claimOwner / claimOwnerAt /
	releaseOwner): who holds a given element, and the "already mounted" raises.

	Installed by `Slot/init.luau` with `(S, module)` (see its header for the split
	and the `S` protocol).

	ONE registry for every mount site.
	`claimOwnerAt`/`releaseOwner` are published on `module.Bookkeeping` so quad-roblox's
	static-child and shorthand-managed-child handlers register their `(inst, k)` seats in
	the same `elementOwner` the Slot paths use - a value can be held by exactly one seat
	(Slot element, top-level Slot mount, static child, managed child) and `dispose`
	refuses it while held, so a static child cannot be silently double-mounted. The
	messages below are prefixed `Bookkeeping.<op>:` because they raise from any of
	those seats, not from Slot alone.
	Ref: 2026-09-17 Q48 round10 4
]]

local Types = require("./types")

return function(S: Types.SlotInternal, module: any)
	-- The ONE "already held" check for Slot elements.
	-- The CRUD pre-pass neither scans the Slot's existing elements nor reads a State element's
	-- current value (lazy model - State/:List elements are settled when the Slot mounts or the value
	-- changes), so this claim (made by rawAdd/rawReplace even before mount) is where a duplicate
	-- surfaces, and `Add(A); Add(A)` and `Slot{ A, A }` meet at the same raise. The message says
	-- which case it is:
	--   a manual Slot that already holds it    -> Quad0170 (a second mount - reorder with Move/Swap)
	--   a manual Slot, held elsewhere           -> Quad0156 (CRUD line - nearest blame)
	--   a :List/:Single Slot (incl. the wrapper a State element becomes) -> Quad0156, which names the
	--     mount-time cause: two elements that became the same Instance (reconcile depth - outermost)
	-- Ref: 2026-10-06 Q170 round14
	local function claimOwner(element: any, ownerKey: any, fromDetached: boolean?)
		local cur = S.elementOwner:GetWeak(element, S.OWNER)
		if cur ~= nil then
			if not (fromDetached and cur == ownerKey) then
				if ownerKey._listed then
					S.Err.errorBefore(
						"Quad0156 Slot: this element is already mounted - multiple mounts are not allowed (a State or :List element is settled when its Slot mounts or the value changes, so two elements that became the same Instance - two States holding one value, an updateFn returning the same Instance twice, a :Lazy fn returning an element already mounted elsewhere - collide here, not at Add)" -- error-code: shared
							.. S.ZOMBIE_NOTE,
						S.SURFACE
					)
				end
				S.Err.errorBeforeNearest( -- error-code: inline if
					if cur == ownerKey
						then "Quad0170 Slot: this element is already in this Slot (a second mount) - reorder with Move/Swap instead of adding it again" -- error-code: shared
						else "Quad0156 Slot: this element is already mounted - multiple mounts are not allowed" -- error-code: shared
							.. S.ZOMBIE_NOTE,
					S.SURFACE
				)
			end
			return
		end
		S.elementOwner:SetWeak(element, S.OWNER, ownerKey)
	end

	local function claimOwnerAt(element: any, inst: any, k: any): boolean
		-- This is public, so check the arguments: a nil element would die as
		-- `Relate:GetWeak: inst must not be nil` (leaf blame), and a nil inst would "succeed" (OWNER
		-- nil, OWNER_POS k -> the caller attaches under nobody). Same fail-fast as the six
		-- `Bookkeeping.<op>` siblings.
		-- Ref: H-504 H-546 Q48 round11
		if element == nil then
			S.Err.errorBeforeNearest("Quad0157 Bookkeeping.claimOwnerAt: element must not be nil", S.SURFACE)
		end
		if inst == nil then
			S.Err.errorBeforeNearest("Quad0020 Bookkeeping.claimOwnerAt: inst (ownerKey) must not be nil", S.SURFACE) -- error-code: shared
		end
		-- A nil position would write OWNER_POS = nil and return true - a seat nobody could re-confirm
		-- or release from the handler side
		-- Ref: round11 A 5
		if k == nil then
			S.Err.errorBeforeNearest(
				"Quad0159 Bookkeeping.claimOwnerAt: k (seat key - a position or a shorthand child name) must not be nil",
				S.SURFACE
			)
		end
		local current = S.elementOwner:GetWeak(element, S.OWNER)
		if current == inst and S.elementOwner:GetWeak(element, S.OWNER_POS) == k then
			return false -- exactly this position already holds it - re-confirm, no-op
		end
		if current ~= nil then
			S.Err.errorBefore(
				"Quad0156 Bookkeeping.claimOwnerAt: this element is already mounted elsewhere - one value takes one seat, so the same element cannot sit in two parent tables, twice in one table, or in two Slots" -- error-code: shared
					.. S.ZOMBIE_NOTE,
				S.SURFACE
			)
		end
		S.elementOwner:SetWeak(element, S.OWNER, inst)
		S.elementOwner:SetWeak(element, S.OWNER_POS, k)
		return true
	end

	local function releaseOwner(element: any, ownerKey: any)
		if element == nil then
			-- Same nil-element fail-fast as claimOwnerAt
			-- Ref: H-546
			S.Err.errorBeforeNearest("Quad0161 Bookkeeping.releaseOwner: element must not be nil", S.SURFACE)
		end
		if ownerKey == nil then
			S.Err.errorBeforeNearest("Quad0020 Bookkeeping.releaseOwner: ownerKey must not be nil", S.SURFACE) -- error-code: shared
		end
		local current = S.elementOwner:GetWeak(element, S.OWNER)
		if current ~= ownerKey then
			-- This is public: a handler author releasing what they never claimed lands here
			-- with the same tracking-broken meaning - nearest blame (their retractor line)
			-- Ref: Q48
			S.Err.errorBeforeNearest(
				"Quad0163 Bookkeeping.releaseOwner: this element is not owned by this ownerKey - ownership tracking is broken",
				S.SURFACE
			)
		end
		S.elementOwner:SetWeak(element, S.OWNER, nil)
		S.elementOwner:SetWeak(element, S.OWNER_POS, nil)
	end

	S.claimOwner = claimOwner
	S.claimOwnerAt = claimOwnerAt
	S.releaseOwner = releaseOwner
end
