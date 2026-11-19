--!strict
--[[
	quad-roblox LifetimeHandle - the instance side of the lifetime primitives:
	the four hold ops (`holdLifetime`/`releaseLifetime`/`isHeld`/`isHeldBy`) plus
	the injected ops `nativeClaim(inst)`/`isClaimed(inst)`.
	`bindLifetime`/`unbindLifetime`/`canBound`/`canExecute`
	themselves are quad-base's (`quad-base/src/LifetimeHandle.luau`) - a backend
	does not transcribe them; it only answers "hold this value on that
	Instance / let go / is it still held / held by this one?".
	Ref: 2026-09-18 round11 Q59

	Canonical source: `lifecycle-pattern.md` (0)/(1)/(3) - this
	file transcribes those sketches onto real Roblox Instances. The mock
	backend (`quad-base/test/mock.luau` `installLifetime`) is the same shape;
	the one deliberate divergence is WHEN the gchold/gcconn setup happens:
	  - here `nativeClaim(inst)` sets it up once at Instance creation (`New`
	    step 2)) or `Claim` time. Doing it lazily at bind time would reopen the
	    userdata-identity hole the (0) section exists to close (measured: an
	    unclaimed inst's userdata is collected within one GC cycle even while
	    alive in the tree);
	  - the mock sets it up lazily at the first hold of an ALREADY-claimed
	    instance (setup only).
	Ref: audit/spike10-full-run-2026-09-01.md A-6
	Ownership is the same gate on both: `holdLifetime` on an unclaimed inst is
	an error (the message says `bindLifetime:` - that is the primitive the user
	called). The mock throws the same "not claimed" error (`Instance.new` is
	born claimed, `Instance.foreign` is not).
	Ref: round14 H-290, round11 Q64, round13 H-658

	`nativeClaim` lives in this file (not EngineOps.luau) because the
	gcconn/gchold path shares `InstData` with `isHeld`/`holdLifetime` - the
	whole gchold/gcconn path belongs to the op. The op *inventory* source
	stays the `architecture.md` EngineOps line.
	Ref: claim-plan 7-9

	Relate comes from the module instance (`quad.Relate` - pure-Lua leaf
	re-exported by quad-base) so this package needs no runtime quad-base
	dependency.
	Ref: round14 Q3 (a)
]]

local QuadTypes = require("../luau_packages/quad_types")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local function install(quad: any)
	local Err = quad.errorNamespace
	local Relate = quad.Relate

	local InstData = Relate() -- inst  -> gchold/gcconn (nativeClaim fills)
	local BindData = Relate() -- value -> gchold/gcconn (holdLifetime fills)

	-- `false or`: keep the local from being constant-folded/inlined, which
	-- would drop the closure's upvalue captures (lifecycle-pattern (0)).
	local nop = (false or function(...: any) end) :: (...any) -> ()

	-- (0) - gcconn/gchold setup, exactly once per quad-owned Instance.
	-- The closure must capture BOTH gchold and inst: the engine keeps the
	-- connected callback alive, which pins the userdata (identity fix).
	local function nativeClaim(inst: any)
		-- Claiming an ALREADY-DESTROYED inst is
		-- UB - no guard on purpose. Measured on-device: Connect on a destroyed
		-- Instance succeeds and stays Connected forever (zombie binding +
		-- unbreakable capture). Any guard would break legitimate parentless
		-- claims (`:Clone()` results have no Parent) and quad's ownership
		-- concept starts at *creation* - feeding a destroyed object is not an
		-- intended input, and there is no reason to pick a vague method to
		-- defend what cannot be defended. Documented in claim-plan 7-13.
		-- Ref: H-293 (rejected, UB)
		if InstData:GetWeak(inst, "gchold") ~= nil then
			-- double claim: same inst passed to `Claim` twice, or claiming an
			-- inst `New` made - judged by setup presence alone (claim-plan 7-10).
			-- errorBefore (outermost) so the blame lands on the user's line even
			-- when the call arrives via `Claim`'s DFS
			-- Ref: H-272 (precedent)
			Err.errorBefore("Quad0225 nativeClaim: Instance is already claimed by quad", SURFACE)
		end
		local gchold: { [any]: any } = {}
		local gcconn = inst:GetPropertyChangedSignal("ClassName"):Connect(function()
			nop(gchold, inst) -- never fires; the capture is the point
		end)
		gchold[1] = gcconn -- array slot 1 is reserved for gcconn (values go in hash part)
		InstData:SetWeak(inst, "gchold", gchold)
		InstData:SetWeak(inst, "gcconn", gcconn)
	end

	-- Whether an inst is claimed: the presence of the setup (gchold) `nativeClaim` leaves (the same
	-- check as the double-claim test). Slot calls it when it takes an element (`Slot/Elements.luau`); a
	-- destroyed Instance reads false at once (gcconn cut - see below). Feeding a destroyed Instance is
	-- still UB.
	-- Ref: 2026-09-16, round11 H-548, H-293
	local function isClaimed(inst: any): boolean
		if inst == nil then
			return false
		end
		-- gchold/gcconn are weak values anchored by the gcconn closure, which
		-- Destroy cuts - so without this test a destroyed Instance would read as claimed until the
		-- next GC and as not claimed after it (`Slot:Add(corpse)` would pass and seat it before the
		-- GC, throw after). Feeding a destroyed Instance is UB, but the gate should not depend on GC
		-- pacing: a cut gcconn is "not claimed" right away (the two gate messages say a destroyed
		-- Instance counts as such).
		-- NOT applied to `nativeClaim`'s double-claim check above nor to `holdLifetime`'s gate: a
		-- corpse re-claimed pre-GC would get a fresh gcconn that never fires and read as alive forever.
		-- Ref: round11 H-548 (explorer D'), H-293
		local gcconn = InstData:GetWeak(inst, "gcconn")
		return InstData:GetWeak(inst, "gchold") ~= nil and gcconn ~= nil and gcconn.Connected == true
	end

	-- the four hold ops - the only lifetime code a backend owns
	-- quad-base composes `bindLifetime`/`unbindLifetime`/`canBound`/`canExecute` on top of
	-- these (`quad-base/src/LifetimeHandle.luau`): the nil gates, the refusal messages, the
	-- lifetime hooks and the `.Subscribed` arm (`BindableBrand`) live there. Here: gchold/gcconn only.
	-- Ref: 2026-09-18 round11 Q59, 2026-10-01 (BindableBrand)

	-- `isHeld(value)` - (a) inst-scoped liveness: the gcconn copy holdLifetime left on the
	-- value. inst destroyed -> Connected false at once; GC clears the weak entry later.
	local function isHeld(value: any): boolean
		if value == nil then
			-- a nil key would die in Relate
			-- Ref: round3 H-444 (G-14)
			return false
		end
		local gcconn = BindData:GetWeak(value, "gcconn")
		return gcconn ~= nil and gcconn.Connected == true
	end

	-- `isHeldBy(value, inst)` - is it THIS Instance's holder? (one message arm)
	-- Ref: H-395
	local function isHeldBy(value: any, inst: any): boolean
		if value == nil or inst == nil then
			return false
		end
		local held = BindData:GetWeak(value, "gchold")
		return held ~= nil and held == InstData:GetWeak(inst, "gchold")
	end

	-- `holdLifetime(inst, value)` - the commit. Called by base AFTER its gates (nil, canBound,
	-- `_assertBindable`) and BEFORE the value's post-commit hooks.
	local function holdLifetime(inst: any, value: any)
		local gchold = InstData:GetWeak(inst, "gchold")
		if gchold == nil then
			-- consequence of (0) - every quad-owned Instance is claimed
			-- at creation, so an unclaimed inst here means the caller handed us
			-- an Instance quad does not own. Lazy-claiming would reopen the
			-- userdata-identity hole, so fail fast instead.
			-- A destroyed quad Instance and a foreign one look the
			-- same here (Parent is nil at creation and right after Clone, so no ancestry test can tell
			-- them apart); one message names both.
			-- NOT `isClaimed`'s cut-gcconn test (note above): a corpse re-claimed pre-GC would
			-- get a fresh gcconn that never fires and read as alive forever.
			-- An Instance gets the "not claimed" reason (a `(got Instance)`
			-- tail would read as self-contradicting); a non-Instance owner key gets the type tail
			-- Ref: H-290, 2026-09-07 round1 Q20, H-548, 2026-09-28 round13 Q90 20) + code-review
			local detail = if typeof(inst) == "Instance"
				then "this Instance is not claimed by quad - it was not created or claimed through quad, or it has already been destroyed (a destroyed Instance cannot be reused)"
				else "owner must be an Instance claimed by quad (got " .. typeof(inst) .. ")"
			Err.errorBefore(`Quad0226 bindLifetime: {detail}`, SURFACE)
		end
		gchold[value] = true -- strong ref: value lives at least as long as inst (contract 1)
		-- the value carries its own liveness evidence (contract 2); both weak -
		-- gchold is kept alive by the (0) closure, gcconn by gchold[1]
		BindData:SetWeak(value, "gchold", gchold)
		BindData:SetWeak(value, "gcconn", InstData:GetWeak(inst, "gcconn"))
	end

	-- `releaseLifetime(value)` - the reverse; no-op when not held, inst untouched.
	local function releaseLifetime(value: any)
		local gchold = BindData:GetWeak(value, "gchold")
		if gchold ~= nil then
			gchold[value] = nil -- O(1) early release of this one value
		end
		BindData:SetWeak(value, "gchold", nil)
		BindData:SetWeak(value, "gcconn", nil)
	end

	quad.Backend.holdLifetime = holdLifetime
	quad.Backend.releaseLifetime = releaseLifetime
	quad.Backend.isHeld = isHeld
	quad.Backend.isHeldBy = isHeldBy
	quad.Backend.nativeClaim = nativeClaim
	quad.Backend.isClaimed = isClaimed

	-- the backend must tag every function it installs in the shared
	-- error namespace, or errorBeforeNearest below these frames cannot find
	-- the surface and blames the wrong line.
	-- Ref: H-238
	Err.setFuncLevel(SURFACE, holdLifetime, releaseLifetime, isHeld, isHeldBy, nativeClaim, isClaimed)
end

return install
