--!strict
--[[
	Slider behaviour shared by every slider LOOK (M3 `Slider`/`RangeSlider` in this folder, M2 `M2.Slider`/`M2.RangeSlider`
	in `../M2/`): the value model (Min/Max/Step snapping, the one write path, OnChange/OnChangeEnd), the pointer (press
	jumps + drag, `Interaction.drag`), the keys (`KeyNav`), hover / pressed / focus States and the host width. A look file
	only draws: it places the hooks below on its host and derives its track / handle / label from the States. No look
	branch lives here — the look inputs are `Look.Inset`, the px from a host edge to the handle CENTER at Min / Max
	(the pointer maps over the host length minus both insets), and the M3 variants' AXIS and CENTER: `Look.Vertical`
	(the pointer and the keys work along Y), `Look.Flip` (Min at the axis' far end — the vertical slider with Min at the
	bottom) and `Look.Centered` (an own Value starts at the middle). The M2 look passes none of the three.

	    local b = Behavior.single(props, { Name = "Slider", Inset = 8 })
	    q.Elem "Frame" { b.InteractionHook, b.DragHook, b.KeyHook, Interactable = b.Interactable, Selectable = b.Interactable, ... }
	    -- b.Value / b.Frac / b.Dragging / b.Focused / b.Width ... drive the look

	    local r = Behavior.range(props, { Name = "RangeSlider", Inset = 8 })
	    q.Elem "Frame" { r.InteractionHook, r.DragHook, r.KeyHook, MouseMoved = r.MouseMoved, ... }
	    local s = r.handle("Start")   -- { IsKey, Hovered, Focused, Dragged } of one handle

	Props (both shapes are the public props of the looks; all `read`):
	  single  Value Source<number>? (nil = own, starting at Min — or at (Min + Max) / 2 with `Look.Centered`, as MDC
          `setCentered`)
	  range   Start, End Source<number>? (nil = own, at Min / Max); Start <= End is kept by user input (a handle stops at
	          the other; the two may meet). A programmatic Start > End is shown as given.
	  Min, Max     number?   default 0 / 1, STATIC; Max must be > Min
	  Step         number?   nil = continuous; snaps every written value to Min + n*Step (the looks draw ticks)
	  ShowTicks    boolean?  (read by the looks)
	  KeyStep      number?   arrow increment; default Step, or (Max - Min) / 20
	  Format       ((value: number) -> string)?   label text; default integers plain, else up to 2 decimals
	  Unit         Unit?     (`../Unit.luau`) label text = Unit.format(Unit, value) — for a value kept as an integer and
	               shown scaled ({ Scale = 0.01, Suffix = "%" }: 3725 reads "37.25%"). `Format`, when given, wins.
	  ShowLabel    boolean?  (read by the looks)
	  Disabled     boolean | State<boolean>?   no input, not selectable
	  OnChange     single (value) / range (startValue, endValue) -> (): after each USER change, only when changed
	  OnChangeEnd  same shape: on pointer release and after each key adjust; NOT on a cancelled drag
	  Theme, Modifier, Hooks   (read by the looks)

	Pointer: a press anywhere on the host jumps the value (range: grabs the NEAREST handle, equal distance picks by the
	side of the press) and continues as a drag. A range drag that BEGINS on a closed range takes its handle from the first
	movement (right -> End, left -> Start). The pointer maps with AbsolutePosition / AbsoluteSize read at event time.
	Keys (host is ONE selection stop, `KeyNav` "Horizontal"): Left/Right (+ D-pad) +-KeyStep, PageUp/PageDown +-10 KeyStep,
	Home/End = Min/Max; range: Return / KeypadEnter / gamepad ButtonX switch the KEY handle (the one last dragged, Start
	at first). Up/Down are neither mapped nor pinned (they walk the selection on).
	Vertical (`Look.Vertical`, `KeyNav` "Vertical"): Up/Down (+ D-pad) move the handle the way the arrow points — +-KeyStep
	(Up = toward Max when Min is at the bottom, toward Min when Min is at the top), PageUp/PageDown the same way by 10
	KeyStep, Home/End = Min/Max (Compose `Slider.kt` vertical key handling: DirectionUp = value - sign * delta with
	sign -1 for a reversed (bottom-first) slider, PageUp likewise); Left/Right walk the selection on.
	Length: `Length` (also `Width`, the name the horizontal looks use) follows the host's AbsoluteSize along the axis (0
	before layout) through ONE property-changed connection on the host itself (dies with it) — the M3 look hides track
	pieces / ticks / inset icons that are shorter than a corner or fall in the handle gap, which needs pixels.
	Global connections: as `Interaction.drag` (three only while dragging) and `KeyNav` (one only while selected).
]]

local Quad = require("../Quad")
local ThemeM = require("../Theme")
local UtilM = require("../Util")
local InteractionM = require("../Interaction")
local InteractiveM = require("../Interactive")
local KeyNavM = require("../KeyNav")
local Unit = require("../Unit")
local RippleM = require("../Ripple")

export type SliderProps = {
	read Value: Quad.SourceMarker<number>?,
	read Min: number?,
	read Max: number?,
	read Step: number?,
	read ShowTicks: boolean?,
	read KeyStep: number?,
	read Format: ((value: number) -> string)?,
	read Unit: Unit.Unit?,
	read ShowLabel: boolean?,
	read Disabled: (boolean | Quad.StateMarker<boolean>)?,
	read OnChange: ((value: number) -> ())?,
	read OnChangeEnd: ((value: number) -> ())?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}
export type RangeSliderProps = {
	read Start: Quad.SourceMarker<number>?,
	read End: Quad.SourceMarker<number>?,
	read Min: number?,
	read Max: number?,
	read Step: number?,
	read ShowTicks: boolean?,
	read KeyStep: number?,
	read Format: ((value: number) -> string)?,
	read Unit: Unit.Unit?,
	read ShowLabel: boolean?,
	read Disabled: (boolean | Quad.StateMarker<boolean>)?,
	read OnChange: ((startValue: number, endValue: number) -> ())?,
	read OnChangeEnd: ((startValue: number, endValue: number) -> ())?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}
export type Which = "Start" | "End"
export type Look = {
	Name: string, -- for error messages
	Inset: number, -- px from a host edge to the handle center at Min / Max
	Vertical: boolean?, -- the axis is Y (pointer, length, keys)
	Flip: boolean?, -- Min at the axis' far end (vertical: Min at the bottom)
	Centered: boolean?, -- an own Value starts at (Min + Max) / 2
}
type Hook = InteractionM.Hook
export type Common = {
	read Min: number,
	read Max: number,
	read Range: number,
	read Step: number?,
	read Format: (value: number) -> string,
	read Disabled: Quad.State<boolean>,
	read Interactable: Quad.State<boolean>,
	read Width: Quad.State<number>,
	read Length: Quad.State<number>,
	read Hovered: Quad.State<boolean>,
	read Pressed: Quad.State<boolean>,
	read Focused: Quad.State<boolean>,
	read Dragging: Quad.State<boolean>,
	read InteractionHook: Hook,
	read DragHook: Hook,
	read KeyHook: Hook,
}
export type Single = Common & {
	read Value: Quad.Source<number>,
	read Frac: Quad.State<number>,
}
export type HandleStates = {
	read IsKey: Quad.State<boolean>,
	read Hovered: Quad.State<boolean>,
	read Focused: Quad.State<boolean>,
	read Dragged: Quad.State<boolean>,
}
export type Range = Common & {
	read Start: Quad.Source<number>,
	read End: Quad.Source<number>,
	read FracStart: Quad.State<number>,
	read FracEnd: Quad.State<number>,
	read Key: Quad.State<Which>,
	read Nearest: Quad.State<Which>,
	read MouseMoved: (x: number, y: number) -> (),
	read handle: (h: Which) -> HandleStates,
}
type Config = {
	min: number,
	max: number,
	range: number,
	step: number?,
	keyStep: number,
	format: (value: number) -> string,
	disabled: Quad.State<boolean>,
	vertical: boolean,
	flip: boolean,
}
-- the host tracker: hover / press / focus (hidden engine selection box), the host instance and its length
type HostTracker = {
	ix: InteractionM.Interaction,
	length: Quad.Source<number>,
	valueAt: (x: number, y: number) -> number?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Util = UtilM(q)
local Interaction = InteractionM(q)
local Interactive = InteractiveM(q)
local KeyNav = KeyNavM(q)
local Ripple = RippleM(q)

local function defaultFormat(v: number): string
	-- round to 2 decimals FIRST: 0.004 is "0", not "0.00" with its zeros cut ("0.")
	v = math.floor(v * 100 + 0.5) / 100
	if v == math.floor(v) then
		return string.format("%d", v)
	end
	local s = string.format("%.2f", v)
	s = string.gsub(s, "0+$", "")
	return s
end


-- validated static configuration. A bad prop raises through `Util.fail`, which blames the caller of the nearest public
-- (tagged) function — the look's constructor (Slider / RangeSlider / M2.*) — however many frames sit between. The one
-- hand-counted level left is `Unit.check(unit, 4)`: Unit is a pure module whose public `check` takes the level as an
-- argument (4: config -> Behavior.single/range -> the look's constructor -> its caller).
local function config(
	name: string,
	min0: number?,
	max0: number?,
	step: number?,
	keyStep0: number?,
	format: ((value: number) -> string)?,
	unit: Unit.Unit?,
	disabled0: (boolean | Quad.StateMarker<boolean>)?,
	look: Look
): Config
	local min: number = min0 or 0
	local max: number = max0 or 1
	if not (max > min) then
		Util.fail(name, "Max must be greater than Min")
	end
	local range = max - min
	if step ~= nil and not (step > 0) then
		Util.fail(name, "Step must be positive")
	end
	if step ~= nil then
		-- MDC `BaseSlider.validateStepSize` ("The stepSize must be 0, or a factor of the valueFrom-valueTo range");
		-- Compose takes a step COUNT, so its range always divides. Otherwise Max is never reached (0..10 by 3 stops
		-- at 9) while the end stop is drawn at Max. A small tolerance for float steps (1 / 0.1 is 10.000000000000002).
		local count = range / step
		if math.abs(count - math.floor(count + 0.5)) > 1e-6 then
			Util.fail(name, `Max - Min ({range}) must be a multiple of Step ({step})`)
		end
	end
	local unitFormat: ((value: number) -> string)? = nil
	if unit ~= nil then
		Unit.check(unit, 4)
		local u: Unit.Unit = unit
		unitFormat = function(v: number): string
			return Unit.format(u, v)
		end
	end
	return {
		min = min,
		max = max,
		range = range,
		step = step,
		keyStep = keyStep0 or step or range / 20,
		format = format or unitFormat or defaultFormat,
		disabled = Util.asState(disabled0),
		vertical = look.Vertical == true,
		flip = look.Vertical == true and look.Flip == true,
	}
end

local function snapper(c: Config): (number) -> number
	local min, max, step = c.min, c.max, c.step
	return function(v: number): number
		v = math.clamp(v, min, max)
		if step ~= nil then
			v = math.clamp(min + math.floor((v - min) / step + 0.5) * step, min, max)
		end
		return v
	end
end

local function hostTracker(c: Config, look: Look): HostTracker
	local length = q.Source(0)
	local host: GuiObject? = nil
	local inset = look.Inset
	local vertical, flip = c.vertical, c.flip
	local function along(v: Vector2): number
		return if vertical then v.Y else v.X
	end
	local ix = Interaction.new({
		Disabled = c.disabled,
		OnHost = function(inst: GuiObject)
			host = inst
			inst.SelectionImageObject = Interactive.noSelectionImage()
			length:Set(along(inst.AbsoluteSize))
			inst:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				length:SetIfChanged(along(inst.AbsoluteSize))
			end)
			inst.Destroying:Connect(function()
				host = nil
			end)
		end,
	})
	-- pointer (x, y) -> value (unsnapped), nil before the host is laid out
	local function valueAt(x: number, y: number): number?
		local h = host
		if h == nil then
			return nil
		end
		local w = along(h.AbsoluteSize) - 2 * inset
		if w <= 0 then
			return nil
		end
		local p = if vertical then y - Ripple.Config.PointerInset.Y else x - Ripple.Config.PointerInset.X
		local f = (p - along(h.AbsolutePosition) - inset) / w
		if flip then
			f = 1 - f
		end
		return c.min + f * c.range
	end
	return { ix = ix, length = length, valueAt = valueAt }
end

-- the key -> target mapping shared by both shapes (nil = not a value key)
local function keyTarget(c: Config, kc: Enum.KeyCode, cur: number): number?
	if c.vertical then
		-- the way the arrow points: Up is toward Max when Min is at the bottom (flip), toward Min otherwise
		local up = if c.flip then 1 else -1
		if kc == Enum.KeyCode.Up or kc == Enum.KeyCode.DPadUp then
			return cur + up * c.keyStep
		elseif kc == Enum.KeyCode.Down or kc == Enum.KeyCode.DPadDown then
			return cur - up * c.keyStep
		elseif kc == Enum.KeyCode.PageUp then
			return cur + up * 10 * c.keyStep
		elseif kc == Enum.KeyCode.PageDown then
			return cur - up * 10 * c.keyStep
		elseif kc == Enum.KeyCode.Home then
			return c.min
		elseif kc == Enum.KeyCode.End then
			return c.max
		end
		return nil
	end
	if kc == Enum.KeyCode.Left or kc == Enum.KeyCode.DPadLeft then
		return cur - c.keyStep
	elseif kc == Enum.KeyCode.Right or kc == Enum.KeyCode.DPadRight then
		return cur + c.keyStep
	elseif kc == Enum.KeyCode.PageDown then
		return cur - 10 * c.keyStep
	elseif kc == Enum.KeyCode.PageUp then
		return cur + 10 * c.keyStep
	elseif kc == Enum.KeyCode.Home then
		return c.min
	elseif kc == Enum.KeyCode.End then
		return c.max
	end
	return nil
end

local function single(props: SliderProps, look: Look): Single
	local c = config(look.Name, props.Min, props.Max, props.Step, props.KeyStep, props.Format, props.Unit, props.Disabled, look)
	local snap = snapper(c)
	local value: Quad.Source<number> = if props.Value then q.Marker.toSource(props.Value) else q.Source(if look.Centered then snap((c.min + c.max) / 2) else c.min)
	local min, range = c.min, c.range

	-- the one write path for user input (drag + keys): snapped, only when changed
	local function commit(raw: number): boolean
		if c.disabled:Get() then
			return false -- disabled while a drag is under way: the drag no longer writes
		end
		local v = snap(raw)
		if v == value:Get() then
			return false
		end
		value:Set(v)
		if props.OnChange then
			props.OnChange(v)
		end
		return true
	end

	local frac: Quad.State<number> = value:Compute(function(self)
		return math.clamp((self:Get() - min) / range, 0, 1)
	end)

	local t = hostTracker(c, look)
	local function commitFrom(x: number, y: number)
		local v = t.valueAt(x, y)
		if v ~= nil then
			commit(v)
		end
	end
	local drag = Interaction.drag({
		Disabled = c.disabled,
		OnBegan = commitFrom,
		OnMoved = function(x: number, y: number)
			commitFrom(x, y)
		end,
		OnEnded = function(x: number, y: number, cancelled: boolean)
			if not cancelled then
				commitFrom(x, y)
				-- still reported when `Disabled` turned on during the drag: OnChangeEnd means "the gesture ended"
				if props.OnChangeEnd then
					props.OnChangeEnd(value:Get())
				end
			end
		end,
	})
	local keys = KeyNav.hook(function(input: InputObject)
		if c.disabled:Get() then
			return
		end
		local target = keyTarget(c, input.KeyCode, value:Get())
		if target ~= nil and commit(target) and props.OnChangeEnd then
			props.OnChangeEnd(value:Get())
		end
	end, nil, { Pin = if c.vertical then "Vertical" else "Horizontal" })

	return {
		Min = c.min,
		Max = c.max,
		Range = c.range,
		Step = c.step,
		Format = c.format,
		Disabled = c.disabled,
		Interactable = Util.interactable(c.disabled),
		Width = t.length,
		Length = t.length,
		Hovered = t.ix.Hovered,
		Pressed = t.ix.Pressed,
		Focused = t.ix.Focused,
		Dragging = drag.Dragging,
		InteractionHook = t.ix.Hook,
		DragHook = drag.Hook,
		KeyHook = keys,
		Value = value,
		Frac = frac,
	}
end

local function range(props: RangeSliderProps, look: Look): Range
	local c = config(look.Name, props.Min, props.Max, props.Step, props.KeyStep, props.Format, props.Unit, props.Disabled, look)
	local snap = snapper(c)
	local min, rangeWidth = c.min, c.range
	local startS: Quad.Source<number> = if props.Start then q.Marker.toSource(props.Start) else q.Source(c.min)
	local endS: Quad.Source<number> = if props.End then q.Marker.toSource(props.End) else q.Source(c.max)

	-- the handle a drag / the keys move, and the handle nearest the pointer (hover)
	local which = q.Source("Start" :: Which)
	local nearest = q.Source("Start" :: Which)

	-- the one write path for user input: snapped, kept on its side of the other handle, only when changed
	local function commit(h: Which, raw: number): boolean
		if c.disabled:Get() then
			return false -- disabled while a drag is under way: the drag no longer writes
		end
		local v = snap(raw)
		local src = if h == "Start" then startS else endS
		if h == "Start" then
			v = math.min(v, endS:Get())
		else
			v = math.max(v, startS:Get())
		end
		if v == src:Get() then
			return false
		end
		src:Set(v)
		if props.OnChange then
			props.OnChange(startS:Get(), endS:Get())
		end
		return true
	end

	local function toFrac(v: number): number
		return math.clamp((v - min) / rangeWidth, 0, 1)
	end
	local fracStart: Quad.State<number> = startS:Compute(function(self)
		return toFrac(self:Get())
	end)
	local fracEnd: Quad.State<number> = endS:Compute(function(self)
		return toFrac(self:Get())
	end)

	local t = hostTracker(c, look)
	local function nearestTo(v: number): Which
		local s, e = startS:Get(), endS:Get()
		local ds, de = math.abs(v - s), math.abs(v - e)
		if ds < de then
			return "Start"
		elseif de < ds then
			return "End"
		end
		-- equal distance (the handles meet, or the press is exactly between): the side of the press decides
		return if v > e then "End" else "Start"
	end
	-- a drag that BEGAN on a closed range picks its handle from the first movement; a handle pushed into the other
	-- during a drag just stops there
	local undecided = false
	local function moveTo(x: number, y: number)
		local v = t.valueAt(x, y)
		if v == nil then
			return
		end
		if undecided then
			if which:Get() == "Start" and v > endS:Get() then
				which:Set("End")
			elseif which:Get() == "End" and v < startS:Get() then
				which:Set("Start")
			end
		end
		if commit(which:Get(), v) then
			undecided = false
		end
	end
	local drag = Interaction.drag({
		Disabled = c.disabled,
		OnBegan = function(x: number, y: number)
			local v = t.valueAt(x, y)
			if v == nil then
				return
			end
			which:Set(nearestTo(v))
			undecided = startS:Get() == endS:Get()
			moveTo(x, y)
		end,
		OnMoved = function(x: number, y: number)
			moveTo(x, y)
		end,
		OnEnded = function(x: number, y: number, cancelled: boolean)
			if not cancelled then
				moveTo(x, y)
				-- still reported when `Disabled` turned on during the drag: OnChangeEnd means "the gesture ended"
				if props.OnChangeEnd then
					props.OnChangeEnd(startS:Get(), endS:Get())
				end
			end
		end,
	})

	local keys = KeyNav.hook(function(input: InputObject)
		if c.disabled:Get() then
			return
		end
		local kc = input.KeyCode
		if kc == Enum.KeyCode.Return or kc == Enum.KeyCode.KeypadEnter or kc == Enum.KeyCode.ButtonX then
			which:Set(if which:Get() == "Start" then "End" else "Start")
			return
		end
		local h = which:Get()
		local target = keyTarget(c, kc, if h == "Start" then startS:Get() else endS:Get())
		if target ~= nil and commit(h, target) and props.OnChangeEnd then
			props.OnChangeEnd(startS:Get(), endS:Get())
		end
	end, nil, { Pin = if c.vertical then "Vertical" else "Horizontal" })

	local ix = t.ix
	local function handle(h: Which): HandleStates
		local isKey: Quad.State<boolean> = which:Compute(function(self)
			return self:Get() == h
		end)
		local hovered: Quad.State<boolean> = ix.Hovered:Compute(function(self, _prev, near, dragging)
			-- while a drag runs only the dragged handle reacts
			return self:Get() and not dragging:Get() and near:Get() == h
		end, nearest, drag.Dragging)
		local focused: Quad.State<boolean> = ix.Focused:Compute(function(self, _prev, me)
			return self:Get() and me:Get()
		end, isKey)
		local dragged: Quad.State<boolean> = drag.Dragging:Compute(function(self, _prev, me)
			return self:Get() and me:Get()
		end, isKey)
		return { IsKey = isKey, Hovered = hovered, Focused = focused, Dragged = dragged }
	end

	return {
		Min = c.min,
		Max = c.max,
		Range = c.range,
		Step = c.step,
		Format = c.format,
		Disabled = c.disabled,
		Interactable = Util.interactable(c.disabled),
		Width = t.length,
		Length = t.length,
		Hovered = ix.Hovered,
		Pressed = ix.Pressed,
		Focused = ix.Focused,
		Dragging = drag.Dragging,
		InteractionHook = ix.Hook,
		DragHook = drag.Hook,
		KeyHook = keys,
		Start = startS,
		End = endS,
		FracStart = fracStart,
		FracEnd = fracEnd,
		Key = which,
		Nearest = nearest,
		MouseMoved = function(x: number, y: number)
			local v = t.valueAt(x, y)
			if v ~= nil then
				nearest:SetIfChanged(nearestTo(v))
			end
		end,
		handle = handle,
	}
end

return {
	single = single,
	range = range,
	defaultFormat = defaultFormat,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
