--!strict
--[[
	M3 range slider: the M3 Slider look (`./init.luau`, `./Track.luau`) with TWO bar handles and THREE track pieces - an
	inactive piece from the start to the Start handle (rounded 8 outside, 2 at the handle), the active piece between the
	handles (rounded 2 at both ends), an inactive piece from the End handle to the end - plus a stop dot inside each outer
	end. The M2 look is `Material.M2.RangeSlider` (`../M2/RangeSlider.luau`) - same props, same behaviour.

	    local lo, hi = q.Source(20), q.Source(80)
	    RangeSlider({ Start = lo, End = hi, Min = 0, Max = 100 })                           -- continuous
	    RangeSlider({ Start = lo, End = hi, Min = 0, Max = 10, Step = 1, OnChangeEnd = save })  -- discrete, ticks

	Props: `Behavior.RangeSliderProps` (`./Behavior.luau`: Start, End, Min, Max, Step, ShowTicks, KeyStep, Format,
	ShowLabel, Unit, Disabled, OnChange(start, end), OnChangeEnd(start, end), Theme, Modifier, Hooks) and the M3 variants
	`Size`, `Orientation`, `TopToBottom` exactly as Slider (`./init.luau`; sizes `./Track.luau`). A vertical range slider is
	in the canon through MDC: `RangeSlider` extends `BaseSlider`, whose `android:orientation` it shares (Compose has no
	vertical RangeSlider). No `Centered` (not a range configuration in either) and no track icons (MDC: "Track icons can
	only be used when only 1 thumb is present"). Returns the host `Frame` (default size `UDim2.new(1, 0, 0, 44)`, like
	Slider).
	Behaviour (shared, see Behavior): a press grabs the NEAREST handle and drags it, a handle stops at the other, a drag
	that begins on a closed range picks its handle from the first movement; ONE selection stop, keys move the KEY handle
	(last dragged, Start at first), Return / KeypadEnter / gamepad ButtonX switch it.
	Look: as Slider; the dragged / key handle narrows to 2 px and draws above the other (ZIndex), the focus ring and the
	label are on the key handle. Hover has no visual (M3). Pieces hide as in Compose: an outer piece no longer than 8 px,
	the middle piece no longer than 2 px (handles together); a stop dot hides with its piece; ticks hide inside either
	handle's gap and at the two stop dots.
	Structure at rest (continuous): host > StartCap, StartBody, EndCap, EndBody (clip > Fill + UICorner, 3 each),
	Active (Frame + UICorner), StopStart, StopEnd (Frame + UICorner each), HandleStart / HandleEnd (Frame + UICorner +
	FocusRing UIStroke) > Label (TextLabel + UICorner + UIPadding) = 30 descendants; discrete adds 2 per inner tick.
	M3 deviations: as Slider; no minimum distance between the handles; both handles share one selection stop (M3 web
	focuses each thumb separately - a second stop would need its own D-pad pin).
]]

local Quad = require("../Quad")
local ThemeM = require("../Theme")
local Tokens = require("../Tokens")
local UtilM = require("../Util")
local StyleM = require("../Button/Style")
local BehaviorM = require("./Behavior")
local Unit = require("../Unit")
local TrackM = require("./Track")
local BubbleM = require("./Bubble")

export type Props = {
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
	-- M3 variants (as Slider)
	read Size: TrackM.SizeName?,
	read Orientation: TrackM.Orientation?,
	read TopToBottom: boolean?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Util = UtilM(q)
local Style = StyleM(q)
local Behavior = BehaviorM(q)
local Track = TrackM(q)
local Bubble = BubbleM(q)

local Frame = q.Elem "Frame"
local UIStroke = q.Elem "UIStroke"
local FrameModifier = q.Modifier "Frame"
local rangeName = FrameModifier():Name("RangeSlider")


local function RangeSlider(props: Props)
	local theme = Theme.resolve(props.Theme)
	local R = theme.Raw
	local g = Track.forLook("RangeSlider", props.Size, props.Orientation, props.TopToBottom)
	local r = Behavior.range(props, { Name = "RangeSlider", Inset = g.INSET, Vertical = g.Vertical, Flip = g.Flip })
	local disabled, width = r.Disabled, r.Length
	local fs, fe = r.FracStart, r.FracEnd
	local centerPx = g.centerPx
	local GAP, OUTER, INNER, INSET = g.GAP, g.OUTER, g.INNER, g.INSET

	local activeColor = Style.disabledPick(disabled, R.Primary, R.OnSurface)
	local activeT = Style.disabledNumber(disabled, 0, Style.DisabledContentTransparency)
	local inactiveColor = Style.disabledPick(disabled, R.SecondaryContainer, R.OnSurface)
	local inactiveT = Style.disabledNumber(disabled, 0, Style.DisabledContainerTransparency)

	local function edge(f: Quad.State<number>, offset: number): Quad.State<UDim>
		return f:Compute(function(self)
			local h = g.x(self:Get())
			return UDim.new(h.Scale, h.Offset + offset)
		end)
	end
	-- piece lengths in px (0 before layout). Compose's range slider keeps the hard threshold (no enableCornerShrinking:
	-- a piece no longer than its outer / inner radius is hidden); this kit shrinks a continuous range slider's pieces
	-- like the single slider's instead (Track header "SHRINKING ENDS") - the same pop would show at its ends.
	local shrinks = r.Step == nil
	local startRun: Quad.State<number> = width:Compute(function(self, _prev, f)
		local w = self:Get()
		return if w > 0 then centerPx(w, f:Get()) - GAP else 0
	end, fs)
	local endRun: Quad.State<number> = width:Compute(function(self, _prev, f)
		local w = self:Get()
		return if w > 0 then w - centerPx(w, f:Get()) - GAP else 0
	end, fe)
	local startShown: Quad.State<boolean> = startRun:Compute(function(self)
		return self:Get() > (if shrinks then 0 else OUTER)
	end)
	local endShown: Quad.State<boolean> = endRun:Compute(function(self)
		return self:Get() > (if shrinks then 0 else OUTER)
	end)
	local startStop: Quad.State<boolean> = startRun:Compute(function(self)
		return self:Get() > (if shrinks then INSET else OUTER)
	end)
	local endStop: Quad.State<boolean> = endRun:Compute(function(self)
		return self:Get() > (if shrinks then INSET else OUTER)
	end)
	local middleRun: Quad.State<number> = width:Compute(function(self, _prev, a, b)
		local w = self:Get()
		return if w > 0 then centerPx(w, b:Get()) - centerPx(w, a:Get()) - 2 * GAP else 0
	end, fs, fe)
	local middleShown: Quad.State<boolean> = middleRun:Compute(function(self)
		return self:Get() > (if shrinks then 0 else INNER)
	end)

	local pieces: { Instance } = {}
	for _, p in g.outerPiece({ Name = "Start", End = "Min", Edge = edge(fs, -GAP), Visible = startShown, Run = startRun, Color = inactiveColor, Transparency = inactiveT }) do
		table.insert(pieces, p)
	end
	for _, p in g.outerPiece({ Name = "End", End = "Max", Edge = edge(fe, GAP), Visible = endShown, Run = endRun, Color = inactiveColor, Transparency = inactiveT }) do
		table.insert(pieces, p)
	end
	table.insert(pieces, g.middlePiece({ Name = "Active", From = edge(fs, GAP), To = edge(fe, -GAP), Visible = middleShown, Run = middleRun, Color = activeColor, Transparency = activeT }))
	table.insert(pieces, g.stop({ Name = "StopStart", End = "Min", Visible = startStop, Color = activeColor, Transparency = activeT }))
	table.insert(pieces, g.stop({ Name = "StopEnd", End = "Max", Visible = endStop, Color = activeColor, Transparency = activeT }))

	local ticks = g.ticks({
		Step = r.Step,
		Range = r.Range,
		Fracs = { fs, fe },
		ActiveFrom = fs,
		ActiveTo = fe,
		Length = width,
		SkipFirst = true,
		SkipLast = true,
		ShowTicks = props.ShowTicks,
		Disabled = disabled,
		Theme = theme,
	})

	local function handle(h: BehaviorM.Which, f: Quad.State<number>, value: Quad.State<number>): Instance
		local s = r.handle(h)
		local narrow: Quad.State<boolean> = s.Dragged:Compute(function(self, _prev, focused)
			return self:Get() or focused:Get()
		end, s.Focused)
		local ringOn: Quad.State<boolean> = s.Focused:Compute(function(self, _prev, dis)
			return self:Get() and not dis:Get()
		end, disabled)
		local position: Quad.State<UDim2> = f:Compute(function(self)
			return g.point(g.x(self:Get()))
		end)
		local size: Quad.State<UDim2> = narrow:Compute(function(self)
			return g.handleSize(self:Get())
		end)
		-- the key / dragged handle draws above the other where they overlap
		local zIndex: Quad.State<number> = s.IsKey:Compute(function(self)
			return if self:Get() then 3 else 2
		end)
		local label: Instance? = nil
		if props.ShowLabel ~= false then
			local labelPosition, labelAnchor = Track.labelPlacement(g)
			label = Bubble.build({
				Dragging = s.Dragged,
				Focused = s.Focused,
				Disabled = disabled,
				Value = value,
				Format = r.Format,
				Theme = theme,
				Style = Bubble.M3,
				Position = labelPosition,
				AnchorPoint = labelAnchor,
			})
		end
		return Frame {
			Name = "Handle" .. h,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = size:Apply(q.Animate(Tokens.Motion.options("Short2", "Standard"))),
			BackgroundColor3 = activeColor,
			BackgroundTransparency = activeT,
			BorderSizePixel = 0,
			ZIndex = zIndex,
			UICorner = Tokens.Shape.corner("Full"),
			UIStroke {
				Name = "FocusRing",
				Color = theme.Color.Secondary,
				Thickness = 3,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				BorderStrokePosition = Enum.BorderStrokePosition.Outer,
				BorderOffset = UDim.new(0, 2),
				Enabled = ringOn,
			},
			label or q.None,
		}
	end

	return Frame {
		rangeName,
		FrameModifier():Size(g.hostSize()):BackgroundTransparency(1):BorderSizePixel(0),
		props.Modifier or q.None,
		r.InteractionHook,
		r.DragHook,
		r.KeyHook,
		Interactable = r.Interactable,
		Selectable = r.Interactable,
		MouseMoved = r.MouseMoved,
		q.Slot<<Instance>>(pieces),
		q.Slot<<Instance>>(ticks),
		handle("Start", fs, r.Start),
		handle("End", fe, r.End),
		table.unpack(Util.hooks(props.Hooks)),
	}
end

return RangeSlider
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
