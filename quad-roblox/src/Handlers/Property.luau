--!strict
--[[
	PropertyHandler - the plain-property terminal handler (backend-owned:
	Reflection is an engine concept).
	Ref: dispatch-core-plan.md (base-owned handlers and engine ops)

	Match rule: string key, key ~= "Parent" (the rejection IS the
	runtime guard: no handler matches, so `Dispatch.process` raises its
	regular no-match error; no special wording), and the key is a real
	property of `inst.ClassName` per `ReflectionService:GetPropertiesOfClass`
	(descriptor array with `.Name`, inherited included - Studio-measured).
	Event keys are NOT properties in that API (`GetEventsOfClass` and
	`GetPropertiesOfClass` are disjoint), so they fall through to
	`Handlers/Event.luau` - a separate handler one band step below
	(`NORMAL - 1`). A string key that is neither raises the regular
	no-match error.
	Ref: H-142 H-148, 2026-09-02 and 2026-09-03 (Studio measurements), 2026-09-17 round10 Q58 (나)

	A plain value is one write (`inst[k] = v`); a Tween value is the playback
	state machine below (fire/settle/announce/snap). Either way hash keys touch no Length/Offset
	bookkeeping (that is about ARRAY positions only). A property cannot be
	"unset", and a descending-diff replacement simply writes the next value - so
	the retractor does nothing on a value swap. The per-(inst, k) retractor is
	returned by EVERY chain -
	on teardown (`retracting == true`: `Dispatch.retractFrom`, the shorthand's
	managed-child destroy, AND Dispatch's handler-switch branch) it `Cancel`s the
	running engine tween and downgrades that record to `true` (the
	record is per (inst, k) for the Instance's life - never reset to nil, so "first
	set = snap" is quad's first write to that property); on a value swap (`retracting == false`) it does nothing,
	because `process` already cancels/Finish-snaps by the INCOMING tween's
	`Override`. Without it the engine tween would run on into the destroyed child (Studio:
	the corner just vanished) and the stale slot would dedup a re-declared same-target
	tween away. One closure per (inst, k), cached - not one per emit.
	Ref: H-39, 2026-09-17 round10 Q53 (a), round11 H-547 (every chain), round11 Q65, G-7
	`v == nil` (a `None` re-dispatch, or a
	State that computed nil) WRITES nil - object
	references (Adornee/Part0/NextSelection*) are released only this way; a
	property that cannot take nil raises in the engine, and that raise is the
	user's error to see (a skip would swallow None silently). An active tween
	on that key is cancelled first (plain-value path), spec.tweenproperty 6.
	Ref: 2026-09-08 Q33 (a), M10 H-352 (the reversed skip)

	`isTween(realv)` is a branch INSIDE process, not a
	handler - the 3-state relation slot per (inst, propName):
	  nil                            never processed here -> first set SNAPS
	                                 (even a Tween writes `Value` directly -
	                                 no engine tween, no entry animation)
	  true                           set before (plain value), no active engine tween
	  { Value }                      a Tween SNAPPED here (first set) -
	                                 no engine tween, the target is kept for the dedup below
	  { Tween = TweenBase, Value }   an engine tween is running toward Value
	Ref: M11 unit 2) round19, tween-plan.md (3-state store, override policy, option value shape), 2026-09-08 Q26 (a)
	Dedup: an incoming Tween whose `Value` EQUALS the recorded target does nothing - the
	active tween keeps running, a finished one is not re-triggered. Only `Value` is compared
	(Time/Style/... are not comparison targets, as option changes never re-animate);
	`Tween{ Dedup = false }` opts out. Value equality is the engine's (`UDim.new(0, 8)` twice
	is equal), which is why the shorthand handler's `Mapped` copies fold too. A plain-value
	slot (`true`) records no value, so a Tween arriving there always plays.
	Ref: 2026-09-08 round3 Q25 (replaced the 2026-09-07 Q12 object-identity check)
	Order: the property is written FIRST and the slot record after it (plain value, zero-time
	snap, Finish snap) - the engine tween writes the property only asynchronously, so within the
	synchronous section the engine cannot see which came first. What the order must survive is a
	RE-ENTRY: with Immediate signals the write fires the changed signal synchronously, and a
	`q.Out`/`OnChange` round trip may feed the same slot again from inside the write (the engine
	hands back a normalized value, an `Animate` upstream turns it into a Tween). That inner
	process settles the previous record and installs its own, so the outer one re-checks the slot
	right after each of its writes and YIELDS when it changed (the outer one gives up) - otherwise
	it would overwrite the inner record and leave that engine tween playing with nothing able to
	cancel it. A value that was re-entered gets none of its remaining callbacks (the existing
	rule). The FIRST set of a slot needs no re-check: it runs inside the State handler's Observer
	install, where a re-entrant emit is held, not delivered (mutants of a re-check there survived
	the spec). The round trip being DEFINED covers the engine echoing back what quad wrote; a
	callback that puts a different value of its own into the slot it is being called from stays
	undefined (core/07).
	Ref: 2026-10-12 round14 Q184 (a), H-895
	The override policy consulted is the INCOMING Tween's `Override`:
	`"Finish"` snaps the previous target first; `"Cancel"` (default)
	and a plain incoming value continue from the interpolated value as-is.
	Ref: H-328, H-343
	`TweenInfo`: `Info` wins; otherwise the convenience fields go to
	`TweenInfo.new` positionally with the engine's own defaults filled in for
	absent fields (an explicit nil is rejected by the engine). `TweenService`/`TweenInfo` are read lazily so the
	CLI spec can shim both through `getfenv` (same seam as Reflection).
	Engine-typed option misuse (`Style = 3`, wrong `Info`) raises the engine's
	own error inside process - same class as `inst[k] = wrongValue`.
	Ref: H-333, Q5 (a)

	The `game` global is read lazily inside the cache miss path so the CLI
	spec can substitute a Reflection shim via `getfenv` (same seam the D
	pipeline spec uses for `Instance`).
]]

local QuadTypes = require("../../luau_packages/quad_types")
local Reflection = require("../Reflection")

local function install(quad: any)
	local dispatch = quad.Dispatch
	local isTween = quad.isTween

	-- 3-state slot (header) - weak-keyed by inst through Relate, so a dying
	-- instance drops its slots (and the engine tween handle) with it
	local tweenSlots = quad.Relate()
	-- (inst, k) -> the tween-chain retractor. Weak VALUE: the closure captures `inst`, so a strong
	-- bucket value would back-reference its own weak key and pin every tweened Instance for the
	-- module's lifetime (Luau has no ephemerons).
	-- The live chain holds the retractor strongly (`list[index].retractor`); after teardown the
	-- entry may collect and a later chain simply mints a new one - identity never matters.
	-- Ref: round10 Q53 (a), H-71 H-229 (checkpoint code-review)
	local tweenRetractors = quad.Relate()

	-- Tween callbacks
	-- `Started`/`Completed`/`Cancelled`, called `(inst, prop, value)` - the Instance, this property's key, and the
	-- target of the Tween the event is about. Nothing is CAPTURED for that (a closure holding `inst` in the engine
	-- tween's connection would pin the Instance while the record holds the tween; weak-key tables are not
	-- ephemerons): the connection reads `rec.Tween.Instance`/`rec.Key`/
	-- `rec.Value` when it fires, every other site has `inst`/`k` in scope. Where they fire:
	--   Started - right after `engineTween:Play()`; on a snap, right before Completed.
	--   Completed - from the engine `Completed` signal, only for `PlaybackState.Completed` (a natural finish),
	--               and on a snap (first write, or an Info-less `Time == 0`). Whether a tween finished is decided
	--               ONLY by that signal having arrived: the engine's `PlaybackState` is not read synchronously and
	--               the property's value is the engine's business, so a tween that reached its target but whose
	--               notice is still queued has not finished as far as quad is concerned. The engine re-fires
	--               `Completed(Cancelled)` even for a finished tween (REPORT 2), so the connection disconnects
	--               itself on its first fire and the record remembers `Done`.
	--   Cancelled - at quad's OWN `:Cancel()` site, on a value replacement or a teardown, for a tween whose
	--               Completed has not arrived. The engine's own Cancelled notice is deferred (REPORT 3) - never used.
	-- Collect -> write -> call: `process` settles the previous record WITHOUT calling the user,
	-- writes its own record (and `Play`s), and only then calls, in order: previous value's Cancelled
	-- -> this value's Started -> (snap) Completed. A callback that re-enters the same (inst, k) replaces
	-- the record; the later callbacks of THIS value are then skipped (`GetStrong(inst, k) ~= rec`). So writing the
	-- same property from any callback lands in order and leaves one tween - the Property-layer half of that
	-- UB is closed (the StateHandler None-switch outer frame is not covered). Settle callbacks (the previous
	-- value's, teardown's) are skipped on an Instance quad no longer claims (a corpse under
	-- `retractFrom`; the engine tween is still cancelled). A Destroy runs no chain retractor, so a tween keeps
	-- running on the destroyed Instance and the engine still sends `Completed` (REPORT 5, 6) - ignored by the same
	-- `isClaimed` gate. Dedup-skipped same-target Tween fires nothing (no tween starts) -
	-- the callbacks that stay wired are those of the value that actually STARTED the tween. A connection and the
	-- `Cb`/`Key` fields are made only when the value carries Completed or Cancelled (the connection is needed for
	-- the `Done` bookkeeping even when only Cancelled is given - otherwise a finished tween would get Cancelled
	-- on teardown); callback-less tweens keep the plain record shape and GC profile. `Done` means SETTLED and is set
	-- before any callback runs (a cost-free order - a throwing callback then does not leave the record "running",
	-- but the state after a throw is an observation, not a promise: the exception-safety contract in `architecture.md`);
	-- `Cb` is released as soon as it has been handed out.
	-- Ref: 2026-09-21 docs-review 1-5, 2026-09-28 round13 bundle 1 (tween-callback-structure 8-1), round13 3/7
	-- Ref: audit/tween/completed-2026-09-21/REPORT.md (7, 8 and the REPORT numbers above), H-581 Q99, H-589
	-- Ref: round13 Q82 (a), round12 Q71 H-594, 2026-10-02 (throw order)
	local function fire(v: any, name: string, inst: any, k: any, value: any)
		-- annotated on purpose: an unannotated `v[name]` narrowed by `~= nil` comes out as `*error-type* | ~nil`
		-- under the new solver
		-- Ref: 2026-09-21 typing-limits 8.24
		local cb: ((any, string, any) -> ())? = v[name]
		if cb ~= nil then
			cb(inst, k, value)
		end
	end
	-- The ONE function every `Completed` is called from (snap,
	-- engine notice) - kept apart from `Started`/`Cancelled` and registered as a defined
	-- re-entry frame for quad-base's debug feedback check (`Observer.luau` `fedBackDirectly`): chaining the next
	-- tween from `Completed` is defined (on a snap it runs synchronously inside this property's dispatch),
	-- so a write back to the same State from here is not reported; one from `Started`/`Cancelled`
	-- still is (undefined). The registration is read only under `q.debug`.
	-- Held in a table field and always called through it: `-O2` inlines a small local
	-- function at its direct call sites (`luau-compile --remarks -O2`: all three were), and the frame the check
	-- looks for would be gone.
	-- The field call costs one call level even with debug off - kept on purpose: the
	-- frame must be the same path always, or `q.debug` turned on while a tween is in flight would not find it.
	-- Ref: 2026-10-06 round14 Q174 follow-up (b) and 2 (3), Q163, Q164 (a'), round14 check pass code-review 6
	local Frames = {}
	function Frames.fireCompleted(v: any, inst: any, k: any, value: any)
		fire(v, "Completed", inst, k, value)
	end
	quad._reentryFrames[Frames.fireCompleted] = true
	-- A SETTLE callback (the previous value's Cancelled, and teardown's Cancelled) -
	-- not on an Instance quad no longer claims (a corpse under `retractFrom`); the Cancel
	-- itself already happened in `settle`. Same gate as the engine connection's.
	-- Ref: round13 bundle 1, round13 Q82 (a), Q71 H-594
	local function fireCancelled(cb: any?, inst: any, k: any, value: any)
		if cb ~= nil and quad.Backend.isClaimed(inst) then
			fire(cb, "Cancelled", inst, k, value)
		end
	end
	-- "collect -> write -> call": settle a record WITHOUT calling the user - Cancel its engine tween if
	-- its Completed has not arrived, drop its connection, and hand back the callback holder so the caller fires
	-- Cancelled after its own slot write.
	-- The property keeps whatever value it reached (engine `Cancel` semantics).
	-- Ref: round13 bundle 1
	local function settle(rec: any): any?
		local conn = rec.Conn
		if conn ~= nil then
			rec.Conn = nil
			conn:Disconnect()
		end
		if rec.Done then
			return nil
		end
		rec.Done = true -- settle first (header)
		local cb = rec.Cb
		rec.Cb = nil
		-- `Cancel` on a tween that already reached its target leaves the value at the target and
		-- does not throw; its queued notice died with the connection above.
		-- Ref: H-581, audit tween-completed-2026-09-21 fact 2, tween-premises-2026-10-22 fact 2
		rec.Tween:Cancel()
		return cb
	end
	-- The call phase of a transition - runs AFTER the slot holds `rec` (and after `Play`). Order:
	-- previous value's settle (Cancelled) -> this value's Started -> (snap) Completed. A
	-- callback that re-entered the same (inst, k) and replaced `rec` stops the chain: the later callbacks of
	-- THIS value are not fired (the OLD-FIRST `GetStrong` check, generalized). `oldValue` = the previous
	-- record's target (the value its callbacks were about).
	-- Ref: round13 bundle 1, Q91
	local function announce(inst: any, k: any, rec: any, v: any, oldCb: any?, oldValue: any, snapped: boolean)
		fireCancelled(oldCb, inst, k, oldValue)
		if tweenSlots:GetStrong(inst, k) ~= rec then
			return
		end
		-- This value's own callbacks are NOT gated on `isClaimed`:
		-- a `process` on an Instance quad no longer claims is
		-- UB input, and `q.debug` reports it at `Dispatch.process`'s entry. Only the settle side above
		-- (`retractFrom` on a corpse) keeps its gate.
		-- Ref: 2026-10-04 round14 Q166 (a) (dropped the 2026-09-28 code-review widening), H-293, Q82
		fire(v, "Started", inst, k, v.Value)
		if snapped and v.Completed ~= nil and tweenSlots:GetStrong(inst, k) == rec then
			Frames.fireCompleted(v, inst, k, v.Value)
		end
	end
	-- Snap: write the target now, no engine tween; `{ Value }` keeps the dedup honest.
	-- Ref: Q26 (a)
	local function snap(inst: any, k: any, v: any)
		inst[k] = v.Value
		local srec = { Value = v.Value }
		tweenSlots:SetStrong(inst, k, srec)
		announce(inst, k, srec, v, nil, nil, true)
	end

	local function tweenRetractor(inst: any, k: any): (any?, boolean) -> ()
		local r = tweenRetractors:GetWeak(inst, k)
		if r == nil then
			r = function(_nextValue: any?, retracting: boolean)
				if not retracting then
					return -- value swap: process handles the previous tween (Override)
				end
				-- Teardown does NOT forget that the property was
				-- written. "First set = snap" means quad's first write to THIS (inst, k) - the record lives
				-- with the Instance (weak key), not with the chain. Only a record that names a RUNNING tween
				-- is downgraded: after `Cancel` the property sits at an interpolated value, so its `Value`
				-- would be a lie the dedup believes (a re-declared same-target tween skipped for good).
				-- `true` = "set before, target unknown" - the next Tween always plays. A `true` / `{ Value }`
				-- record (nothing running) stays: the property really holds that value. Resetting the
				-- slot to nil would also fire on a handler switch (plain <-> State, via None - the
				-- (B) branch calls the old retractor with retracting == true) and make the next Tween snap.
				-- Ref: 2026-09-18 round11 Q65, G-7
				local slot = tweenSlots:GetStrong(inst, k)
				if type(slot) == "table" and slot.Tween ~= nil then
					local cb = settle(slot) -- Cancel + Disconnect; callback held
					-- `.Tween` is still set after a tween COMPLETED on its own,
					-- and then the property really holds `Value` - keep the `{ Value }` snap record so the
					-- dedup stays right. The record's truth is read from the property itself, not from the
					-- engine's PlaybackState (engine-agnostic, mock-safe); `Done` only gates the callback.
					-- Ref: 2026-09-18 code-review
					tweenSlots:SetStrong(inst, k, if inst[k] == slot.Value then { Value = slot.Value } else true)
					-- fired after this retractor's own record write
					-- Ref: round13 bundle 1
					fireCancelled(cb, inst, k, slot.Value)
				end
			end
			tweenRetractors:SetWeak(inst, k, r)
		end
		return r
	end

	local tweenService: any = nil
	local function getTweenService(): any
		if tweenService == nil then
			tweenService = game:GetService("TweenService")
		end
		return tweenService
	end

	-- `TweenInfo.new` rejects an explicit nil in an
	-- enum position ("third argument expects Enum.EasingDirection"), so the
	-- convenience fields cannot be passed through as nil - the defaults are
	-- spelled out here and equal `TweenInfo.new()`'s own (a copy of the default
	-- table in tween-plan's option value shape section; the engine stays the source of the values).
	-- Ref: 2026-09-06 H-333 (Studio measurement)
	local function buildInfo(v: any): any
		if v.Info ~= nil then
			return v.Info
		end
		return TweenInfo.new(
			if v.Time ~= nil then v.Time else 1,
			if v.Style ~= nil then v.Style else Enum.EasingStyle.Quad,
			if v.Direction ~= nil then v.Direction else Enum.EasingDirection.Out,
			if v.RepeatCount ~= nil then v.RepeatCount else 0,
			if v.Reverses ~= nil then v.Reverses else false,
			if v.DelayTime ~= nil then v.DelayTime else 0
		)
	end

	-- className -> { [propName]: true } (inherited included - one Reflection
	-- call per class, cached for the module's lifetime; `Reflection.luau`
	-- memoizer). `game` is read HERE (the getfenv shim seam, header).
	-- Ref: post-implementation review Q3 4)
	local isPropertyOf = Reflection.memberSet(function(className: string): { any }
		return game:GetService("ReflectionService"):GetPropertiesOfClass(className)
	end, function(d: any): boolean
		-- match the write surface only - a read-only property (AbsoluteSize and the like)
		-- has no `Permits.Write` key at all (measured in Studio). Without the filter the
		-- assignment raises a raw engine error in the middle of h.process and the NOOP
		-- marker sticks.
		-- Ref: H-302 (the runtime side of H-297 (a)), 2026-09-02, H-103
		return d.Permits ~= nil and d.Permits.Write ~= nil
	end)

	dispatch.addHandler({
		name = "Property",
		-- only string keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "string",
		isHandlable = function(inst: any, k: any, _v: any): boolean
			return type(k) == "string" and k ~= "Parent" and isPropertyOf(inst.ClassName, k)
		end,
		priority = dispatch.HANDLER_PRIORITY_NORMAL,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			-- NO nil skip: nil is a legitimate write
			-- (object references - Adornee/Part0/NextSelection* - release only this way; the
			-- engine itself raises on a property that cannot take nil, and that is the user's
			-- error to see). A skip-defense would silently swallow None here.
			-- A nil takes the plain-value path below: it cancels an active tween and writes nil.
			-- Ref: 2026-09-08 Q33 (a) round3 11, M10 H-352
			local prev = tweenSlots:GetStrong(inst, k)
			local tweenIn = isTween(v)
			if tweenIn and type(prev) == "table" and v.Dedup ~= false and prev.Value == v.Value then
				-- same target VALUE - the active tween keeps
				-- running, no cancel + restart; a completed tween is not
				-- re-triggered either. `Tween{ Dedup = false }` is the re-trigger switch.
				-- Still a tween chain: teardown must cancel/clear.
				-- Ref: 2026-09-08 Q25, H-391, Q53
				return tweenRetractor(inst, k)
			end
			if prev == nil then
				-- branch 1: first set - snap, no animation even for a Tween value.
				-- A Tween keeps `{ Value }` (no engine
				-- tween) so the value dedup above already holds after the snap.
				-- Ref: 2026-09-08 Q26 (a) round3 4
				if tweenIn then
					snap(inst, k, v)
				else
					inst[k] = v
					tweenSlots:SetStrong(inst, k, true)
				end
				-- every chain, see the plain tail below
				-- Ref: H-547
				return tweenRetractor(inst, k)
			end
			-- An Info-less `Time == 0` Tween with nothing else to play (no delay, no repeat, no
			-- reverse) is a snap with callbacks - Animate's CanAnimate=false path hands one over, and a hand-written
			-- one behaves the same (the only difference from the engine is that the write is synchronous;
			-- CHANGELOG Changed). Any of those fields set keeps the engine path.
			-- Ref: 2026-09-21 (and its code-review)
			local zeroTime = tweenIn
				and v.Info == nil
				and v.Time == 0
				and (v.DelayTime == nil or v.DelayTime == 0)
				and (v.RepeatCount == nil or v.RepeatCount == 0)
				and v.Reverses ~= true
			-- Two orderings below cost nothing, so they are kept - NOT a promise about the state after a
			-- throw (the exception-safety contract in `architecture.md`: after a raise the bookkeeping is undefined).
			-- Read-then-write, second site: the NEW engine tween is built
			-- before the old one is touched -`TweenService:Create` may raise on engine-typed options
			-- (header), and cancelling first would leave a slot naming a dead tween whose stale target a later
			-- `Finish` snaps to. The slot is written before `Play`.
			-- `Play` itself does not raise (measured in Studio: a destroyed Instance, a second `Play`, a parent-less
			-- Instance, a destroyed Tween object - all fine; only `Create` raises), so the engine-tween path below has
			-- no throw between its settle and its slot write.
			-- Ref: H-406 (H-256 (a)), 2026-10-22 H-874
			local engineTween = if tweenIn and not zeroTime
				then getTweenService():Create(inst, buildInfo(v), { [k] = v.Value })
				else nil
			-- The previous value's settle, fired after our write (with its own target as `value`).
			-- On the plain and zero-time paths the INSTANCE WRITE goes first, so an engine
			-- rejection of the value (a nil the property cannot take, a wrong type) comes before anything is settled.
			-- The engine-tween path settles before its slot write (a `Finish` needs the previous target first).
			-- Observed, not contract: what a raise in either path leaves behind is not something callers may rely on.
			-- Ref: round13 bundle 1, 2026-09-28 code-review
			local prevActive = type(prev) == "table" and prev.Tween ~= nil
			if not tweenIn then
				inst[k] = v
				if tweenSlots:GetStrong(inst, k) ~= prev then
					-- re-entered from the write's signal; the inner process settled prev
					-- Ref: Q184 (a)
					return tweenRetractor(inst, k)
				end
				local oldCb = nil
				if prevActive then
					oldCb = settle(prev)
				end
				tweenSlots:SetStrong(inst, k, true)
				fireCancelled(oldCb, inst, k, if prevActive then prev.Value else nil)
				-- every chain (see the note at the end)
				-- Ref: H-547
				return tweenRetractor(inst, k)
			end
			if zeroTime then
				inst[k] = v.Value
				if tweenSlots:GetStrong(inst, k) ~= prev then
					-- re-entered from the write's signal, as above
					-- Ref: Q184 (a)
					return tweenRetractor(inst, k)
				end
				local oldCb = nil
				if prevActive then
					oldCb = settle(prev)
				end
				local srec = { Value = v.Value }
				tweenSlots:SetStrong(inst, k, srec)
				announce(inst, k, srec, v, oldCb, if prevActive then prev.Value else nil, true)
				return tweenRetractor(inst, k)
			end
			local oldCb: any, oldValue: any = nil, nil
			if prevActive then
				if v.Override == "Finish" then
					-- The Finish snap is written BEFORE settle (the engine tween writes only
					-- asynchronously, so the order is invisible to the engine) - a re-entry from its signal
					-- then finds prev unsettled and does the whole transition itself, callbacks in order
					-- Ref: Q184 (a)
					inst[k] = prev.Value
					if tweenSlots:GetStrong(inst, k) ~= prev then
						return tweenRetractor(inst, k) -- our engineTween was never played
					end
				end
				oldCb = settle(prev) -- Cancel + Disconnect; callback held
				oldValue = prev.Value
			end
			-- branches 2/3 tail (engine tween): slot, then play
			do
				local rec: any = { Tween = engineTween, Value = v.Value }
				tweenSlots:SetStrong(inst, k, rec)
				if v.Completed ~= nil or v.Cancelled ~= nil then
					-- `Cb` and the connection share this gate (header: Cancelled alone still needs `Done`);
					-- the closure captures `rec`/`conn` only - never `inst`. `Key` = the property name the
					-- connection reports as `prop` (a string - pins nothing); inst/value are read off the record.
					-- Ref: round13 bundle 1
					rec.Cb = v
					rec.Key = k
					local conn: any
					conn = engineTween.Completed:Connect(function(state: any)
						conn:Disconnect()
						if rec.Conn == conn then
							rec.Conn = nil
						end
						if state == Enum.PlaybackState.Completed and not rec.Done then
							rec.Done = true
							local cb = rec.Cb
							rec.Cb = nil
							-- A Destroy runs no chain retractor, so the
							-- engine tween finishes on the corpse and still sends this notice (REPORT 5, 6). Not undone,
							-- just IGNORED: `isClaimed` reads the gcconn Destroy cuts synchronously (even under
							-- Deferred), and only a claimed Instance can carry a tween in the first place. The Instance
							-- is read off the tween (the engine tween holds it anyway) - the closure still captures no
							-- `inst`.
							-- Ref: 2026-09-21 round12 Q71 H-594
							if cb ~= nil and quad.Backend.isClaimed(rec.Tween.Instance) then
								Frames.fireCompleted(cb, rec.Tween.Instance, rec.Key, rec.Value)
							end
						end
					end)
					rec.Conn = conn
				end
				engineTween:Play()
				announce(inst, k, rec, v, oldCb, oldValue, false)
			end
			-- EVERY chain returns the retractor, not only one that has carried
			-- a Tween. Two reasons - (1) a `GetWeak(...) or Void` would rely on the previous
			-- chain's `list[index].retractor` keeping the closure alive, but Dispatch parks NOOP there
			-- before calling `process`, so a GC step inside this function would turn it into Void (the
			-- Tween record then survives teardown: no Cancel, next re-drive animates); (2) a chain that
			-- never carried a Tween would write `true` with Void, so after teardown the next Tween would
			-- skip branch 1 and animate instead of snapping (tween-plan "3-state store"). The retractor is
			-- cached weakly and re-minted when collected - identity never matters.
			-- Ref: round11 H-547 (explorer D')
			return tweenRetractor(inst, k)
		end,
	} :: QuadTypes.Handler)
end

return install
