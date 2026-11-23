--!strict
--[[
	Animate - the `:Apply` combinator that wraps a State's value in a
	`Tween{...}` with fixed options. Named combinators attach through `:Apply`,
	never `:Compute` directly.
	Ref: M11 unit 3) round19, tween-plan.md (the `Animate` combinator, pseudocode 1:1; why `:Apply`), operator-plan.md

	  Position = mySource:Apply(Animate{ Style = Enum.EasingStyle.Bounce, Time = 0.3 })

	`Animate(info)` returns `factory(self) -> State`. Inside, `self:Compute`
	re-runs only when `self` (the Value) changes; every option field may be
	`T | State<T>` and is read through `resolve` (`:Get()` once, inside the
	fn) - so an option State changing does NOT re-animate on its own (a style
	change alone never restarts an animation), the next Value change picks up
	the latest options. `Tween{...}` itself still receives plain values only
	(its invariant: every `Tween{...}` field takes plain values).

	`CanAnimate` (`State<boolean> | boolean | nil`, default true - Q6 (a),
	casing confirmed): false => the Compute returns the plain value, so the
	PropertyHandler writes it directly (reduceMotion-style bypass). The
	factory's DECLARED type is `(self: any) -> State<Tween<any>>`
	(`types.luau` lists the four measured alternatives that fail):
	the honest `State<T | Tween<T>>` cannot be a slot-union member without the
	checker giving up, and `:Apply` only takes a non-generic factory. Every
	slot consumer accepts both shapes at runtime anyway.
	Ref: H-334 (four checked items)

	quad-roblox util, not a base primitive: it only
	composes `:Compute`, `isState` and `Tween{...}` from the module instance
	it is installed on - hence the install shape (module-level factory).
	Ref: tween-plan.md (package boundary)
]]

local QuadTypes = require("../luau_packages/quad_types")
local TweenOptions = require("./TweenOptions")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- `Dedup` rides along as a plain Tween field - the
-- dedup MECHANISM lives in the consumer, the Property handler, which compares the incoming
-- target `Value` with the slot's recorded target; Animate does not hand back the previous
-- Tween object, because identity breaks under any value transform, e.g. the shorthand
-- handler's `Mapped`.
-- The three callbacks ride along too (functions pass `resolve` untouched - not States).
-- Ref: 2026-09-08 round3 Q25 (replaced the 2026-09-07 Q12 identity model), 2026-09-21 (callbacks)
local FIELDS = TweenOptions.OPTION_FIELDS -- shared with `Tween.luau` (`TweenOptions.luau`)
-- callback option names (they never take a State)
-- Ref: round13 Q115 (a)
local CALLBACK_FIELDS: { [string]: boolean } = {}
for _, name in TweenOptions.CALLBACK_FIELDS do
	CALLBACK_FIELDS[name] = true
end

-- debug layer: unknown option keys
-- Unknown keys (typos such as `Duration`) are reported only under `q.debug`;
-- execution continues with the defaults. Body kept out of `Animate` (the logic carries
-- one line, the debug body sits apart).
-- Ref: 2026-09-15, architecture.md (debug layer)
local KNOWN_OPTIONS: { [string]: boolean } = { CanAnimate = true }
for _, name in FIELDS do
	KNOWN_OPTIONS[name] = true
end
-- The same pass names the convenience fields an `Info` overrides - for example
-- `Info` given and `Time` fed as a State here, and the tween "does not follow" the
-- Time (`Info` wins in the Property handler's `buildInfo`). The line itself is `Tween.luau`'s `warnInfoOverlap`
-- (one helper for both), handed over by `RobloxFactory` with the validator;
-- an `Info` State gets the "while it holds a value" wording (one holding nil leaves the
-- tween Info-less, the convenience fields then apply).
-- Ref: 2026-10-06 round14 Q179, round14 check pass code-review 4 and 5
local function warnUnknownOptions(
	info: { [any]: any },
	warnInfoOverlap: (string, any, boolean) -> (),
	isState: (any) -> boolean,
	debugPrint: (string) -> ()
)
	for key in info do
		if not KNOWN_OPTIONS[key] then
			debugPrint(
				`Animate: unknown option "{tostring(key)}" is ignored (known: {table.concat(FIELDS, ", ")}, CanAnimate)`
			)
		end
	end
	warnInfoOverlap("Animate", info, isState(info.Info))
end

local function install(
	quad: any,
	validateFields: (any, any?) -> (),
	tweenOutermost: (any) -> any,
	warnInfoOverlap: (string, any, boolean) -> (),
	debugPrint: (string) -> ()
): any
	local isState = quad.isState
	local None = quad.None
	-- the error namespace shared with quad-base
	-- Ref: H-231
	local Err = quad.errorNamespace

	-- if-then-else, not `and/or`: `false`-valued options (Override/CanAnimate)
	-- would leak the State object through an `and/or` ternary (canon note)
	local function resolve(v: any): any
		if isState(v) then
			return v:Get()
		else
			return v
		end
	end

	local function Animate(info: any): any
		if type(info) ~= "table" then
			Err.errorBeforeNearest(
				`Quad0214 Animate: options must be a table, e.g. Animate\{ Time = ... \} (got {typeof(info)})`,
				SURFACE
			)
		end
		if quad.debug then
			warnUnknownOptions(info, warnInfoOverlap, isState, debugPrint) -- debug layer (top of file)
		end
		-- validate the LITERAL options here, while the user's line is still on the
		-- stack - the Tween is built lazily inside Compute, where a raise would blame `Animate.luau`.
		-- State-valued options are resolved per run and validated by `Tween(opts)` then.
		-- The three callbacks never take a State (types and roblox/06 say so) - keep them in the
		-- literal set so a State fails `Quad0246` here, on the user's line; otherwise the animating
		-- path would `resolve` a State callback into a function while the `CanAnimate = false` path
		-- hands `info.Started` over raw and dies on the same option.
		-- Ref: H-464, 2026-09-28 round13 Q115 (a)
		local literal: { [string]: any } = {}
		for _, name in FIELDS do
			local v = info[name]
			if v ~= nil and (not isState(v) or CALLBACK_FIELDS[name]) then
				literal[name] = v
			end
		end
		validateFields(literal)
		-- CanAnimate needs its own check: `"no"`/`0`/a function are truthy and would silently
		-- animate. Literal here (user's `Animate{}` line, like `Quad0243`-`0247`); a State value
		-- is checked per run below (outermost blame).
		-- Ref: 2026-09-28 round13 Q116 (a)
		local canAnimateOpt = info.CanAnimate
		if canAnimateOpt ~= nil and not isState(canAnimateOpt) and type(canAnimateOpt) ~= "boolean" then
			Err.errorBeforeNearest(
				`Quad0253 Animate: CanAnimate must be a boolean or a State<boolean> (got {typeof(canAnimateOpt)})`,
				SURFACE
			)
		end
		return function(self: any): any
			-- A State-only factory, the Operator `Quad0018`
			-- shape. Through `mod:Apply` / `tag:Apply` / a Modifier setter's transform arm `self` is not a
			-- State and `self:Compute` would die inside quad (a VM error on `nil:Get`, or a missing method on a
			-- Tag). Nearest blame: `Modifier:Apply`/`Tag:Apply` are SURFACE-tagged, so the user's `:Apply`
			-- line; the setter transform arm is untagged, so there it falls back to this line.
			-- Ref: 2026-09-28 round13 Q104 (a), H-250
			if not isState(self) then
				-- the error-code note must sit on the id line, and the id is inside a multi-line interpolation once formatted
				-- stylua: ignore
				Err.errorBeforeNearest(`Quad0018 Animate: Apply target must be a State (got {if quad.isModifier(self) then "Modifier" elseif quad.isTag(self) then "Tag" else typeof(self)}) - put the Animate on the State that feeds the field: state:Apply(q.Animate\{ ... \})`, SURFACE) -- error-code: shared
			end
			return self:Compute(function(selfH: any): any
				local v = selfH:Get()
				if v == nil or v == None then
					-- nil/None pass through untouched -
					-- the Property handler writes nil (object references release this way);
					-- wrapping them in a Tween would reach the engine
					-- Ref: 2026-09-07 Q8 (a), Q33, H-379
					return v
				end

				local canAnimate = resolve(info.CanAnimate)
				if canAnimate == nil then
					canAnimate = true -- omitted => always animate (a State holding nil too)
				elseif type(canAnimate) ~= "boolean" then
					-- a State-valued CanAnimate, resolved per run (its own ID - one raise site, one ID)
					-- Ref: Q116 (a)
					Err.errorBefore(
						`Quad0254 Animate: CanAnimate State must hold a boolean or nil (got {typeof(canAnimate)})`,
						SURFACE
					)
				end
				if not canAnimate then
					-- callbacks must still fire without animation
					-- (a dialog's Visible handling hangs off Completed whether or not motion is on): hand the
					-- Property handler an Info-less `Time == 0` Tween - it snaps and calls Started/Completed
					-- synchronously, no engine tween. Without callbacks the plain value goes through
					-- (no wrapper - every slot consumer accepts it). Calling them from inside this
					-- Compute does not work: the property is not written yet at this point.
					-- Ref: 2026-09-21 docs-review 1-5 (a)
					local started, completed, cancelled = info.Started, info.Completed, info.Cancelled
					if started == nil and completed == nil and cancelled == nil then
						return v -- bypass: plain value, no Tween wrapper
					end
					return tweenOutermost({
						Value = v,
						Time = 0,
						Dedup = resolve(info.Dedup),
						Started = started,
						Completed = completed,
						Cancelled = cancelled,
					})
				end

				local opts: { [string]: any } = { Value = v }
				for _, name in FIELDS do
					opts[name] = resolve(info[name])
				end
				-- everything here runs inside Compute, where the nearest tagged frame is
				-- quad's own - so the whole construction (field checks AND the four `Value` checks) uses the
				-- outermost-blame constructor; a separate `validateFields(opts, Err.errorBefore)` line
				-- would duplicate what `tweenOutermost` runs
				-- Ref: H-502, round10 G-1
				return tweenOutermost(opts) -- a fresh value every run; the Property handler folds equal targets
			end)
		end
	end

	-- public factory tagged
	-- Ref: H-238
	Err.setFuncLevel(SURFACE, Animate)
	return Animate
end

return install
