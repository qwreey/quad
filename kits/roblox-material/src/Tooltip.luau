--!strict
--[[
	M3 plain tooltip: a small inverseSurface label that appears after hovering an element for a moment.

	    local tip = Tooltip.hook({ Text = "Add to favorites" })               -- optional: Delay, Overlay, Theme, Gap, Disabled
	    q.Elem "TextButton" { tip.Hook, Text = "Save" }                              -- the hook goes in the target array part
	    Button({ Label = "Save", Hooks = { tip.Hook } })                      -- every kit component takes `Hooks` for this
	    tip.IsOpen                                                            -- State<boolean>: is the tooltip up
	    tip.Close()                                                           -- hide right now (also cancels a pending show)

	Tooltip.Plain({ Text = "...", Closing = state?, MaxWidth = 200, Theme, Modifier }) is the bare visual (a TextLabel) for
	use without the hook (e.g. in your own overlay): inverseSurface, BodySmall (12/16), inverseOnSurface, corner 4,
	padding 8 x 4 (min height 24), wraps at MaxWidth (default 200). Text may be a State. `Hooks` (array-part values) as every kit
	component.

	hook options (all `read`):
	  Text      string | State<string>     the label (an open tooltip follows a State)
	  Delay     number?                    seconds of hovering before it shows, default 0.5
	  Gap       number?                    px between the target and the tooltip, default 4
	  Disabled  boolean | State<boolean>?  read when it would show
	  Overlay   Overlay?                   default `Overlay.default()`;  Theme  Theme?
	The returned Hook is ONE-SHOT and belongs to ONE element (create one `Tooltip.hook` per target). It connects only to
	events of that element (MouseEnter / MouseLeave / InputBegan / SelectionGained / SelectionLost / Destroying), so the
	connections die with it; nothing global is opened. Behavior: hover starts a task.delay (cancelled on leave); leaving,
	pressing (mouse/touch/gamepad A) or destroying the target closes it; gamepad / keyboard selection shows it too (same
	delay) and losing selection hides it. Placement: below the target, centered; flips above near the bottom edge and
	aligns to the target edge near the left/right edges (clamping uses the overlay layer AbsoluteSize; with a zero size -
	no layout yet - it stays centered below). Position is computed when it shows and does not follow a moving target.
	Enter: mounted snapped transparent and faded in from a PostRef hook (150 ms); exit: 100 ms fade through the Overlay
	closing phase. The tooltip does not take input (it is a plain label, not Active) and has no scrim.
	Instances: Tooltip.Plain = TextLabel + UICorner + UIPadding + UISizeConstraint (4). Not here: the M3 rich tooltip
	(subhead / actions) and touch long-press (no hover on touch devices - the press-hide rule keeps taps clean).
]]

local Quad = require("./Quad")
local Tokens = require("./Tokens")
local ThemeM = require("./Theme")
local UtilM = require("./Util")
local TextM = require("./Text")
local OverlayM = require("./Overlay")

export type Hook = typeof(UtilM(nil :: any).preHook(function() end))
export type PlainProps = {
	read Text: string | Quad.StateMarker<string>,
	read Closing: Quad.StateMarker<boolean>?,
	read MaxWidth: number?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<TextLabel>?,
	read Hooks: UtilM.Hooks?,
}
export type Options = {
	read Text: string | Quad.StateMarker<string>,
	read Delay: number?,
	read Gap: number?,
	read Disabled: (boolean | Quad.StateMarker<boolean>)?,
	read Overlay: OverlayM.Overlay?,
	read Theme: ThemeM.Theme?,
}
-- the kit-wide handle shape (closures without self): `Close()` hides it right now, `IsOpen` is whether it is up
export type Handle = {
	read Hook: Hook,
	read IsOpen: Quad.State<boolean>,
	Close: (result: unknown?) -> (),
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Util = UtilM(q)
local Text = TextM(q)
local Overlay = OverlayM(q)

local TextLabel = q.Elem "TextLabel"
local UIPadding = q.Elem "UIPadding"
local UISizeConstraint = q.Elem "UISizeConstraint"
local TextLabelModifier = q.Modifier "TextLabel"
local tooltipName = TextLabelModifier():Name("Tooltip")





local labelStyle = Text.Label("BodySmall")
-- Size is here (not inline) so the caller's Modifier can change it
local baseModifier = TextLabelModifier():AutomaticSize(Enum.AutomaticSize.XY):BorderSizePixel(0):TextWrapped(true):Size(UDim2.fromOffset(0, 24))

local function Plain(props: PlainProps): TextLabel
	local theme = Theme.resolve(props.Theme)
	local closing: Quad.State<boolean> = if props.Closing then q.Marker.toState(props.Closing) else q.Source(false)
	local entered = q.Source(false)
	local shown: Quad.State<boolean> = entered:Compute(function(self, _prev, c)
		return self:Get() and not c:Get()
	end, closing)
	local transparency: Quad.State<number> = shown:Compute(function(self)
		return if self:Get() then 0 else 1
	end)
	local fade = transparency:Apply(q.Animate(Tokens.Motion.options("Short3", "Linear")))
	return TextLabel {
		tooltipName,
		baseModifier,
		labelStyle,
		props.Modifier or q.None,
		Text = props.Text,
		BackgroundColor3 = theme.Color.InverseSurface,
		BackgroundTransparency = fade,
		TextColor3 = theme.Color.InverseOnSurface,
		TextTransparency = fade,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		UICorner = Tokens.Shape.corner("ExtraSmall"),
		UIPadding {
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 4),
		},
		UISizeConstraint { MaxSize = Vector2.new(props.MaxWidth or 200, math.huge) },
		Util.postHook(function()
			entered:Set(true)
		end),
		table.unpack(Util.hooks(props.Hooks)),
	}
end

local function isPress(input: InputObject): boolean
	local t = input.UserInputType
	return t == Enum.UserInputType.MouseButton1
		or t == Enum.UserInputType.Touch
		or (t == Enum.UserInputType.Gamepad1 and input.KeyCode == Enum.KeyCode.ButtonA)
end

local function hook(o: Options): Handle
	-- resolved at show time: a stale default overlay (its ScreenGui died) heals itself
	local function overlayNow(): OverlayM.Overlay
		return o.Overlay or Overlay.default()
	end
	local delay = o.Delay or 0.5
	local gap = o.Gap or 4
	local visible = q.Source(false)
	local pending: thread? = nil
	local open: OverlayM.Handle? = nil
	local target: GuiObject? = nil
	local hide: () -> ()
	local arm: () -> ()

	local function cancelPending()
		local t = pending
		if t ~= nil then
			pending = nil
			task.cancel(t)
		end
	end

	local function placement(): Quad.Modifier<TextLabel>
		local mod = TextLabelModifier()
		local host = target
		if host == nil then
			return mod
		end
		local layer = overlayNow().Layer
		local pos = host.AbsolutePosition - layer.AbsolutePosition
		local size = host.AbsoluteSize
		local bounds = layer.AbsoluteSize
		local cx = pos.X + size.X / 2
		local ax, x = 0.5, cx
		local ay, y = 0, pos.Y + size.Y + gap
		if bounds.X > 0 then
			if cx > bounds.X - 100 then
				ax, x = 1, pos.X + size.X
			elseif cx < 100 then
				ax, x = 0, pos.X
			end
		end
		if bounds.Y > 0 and y + 40 > bounds.Y then
			ay, y = 1, pos.Y - gap
		end
		return mod:AnchorPoint(Vector2.new(ax, ay)):Position(UDim2.fromOffset(x, y))
	end

	local function show()
		pending = nil
		if open ~= nil or target == nil or Util.peekBool(o.Disabled) then
			return
		end
		local modifier = placement()
		local h = overlayNow():Open({
			Content = function(oh: OverlayM.Handle): Instance
				return Plain({ Text = o.Text, Closing = oh.Closing, Theme = o.Theme, Modifier = modifier })
			end,
			ExitTime = Tokens.Motion.Duration.Short2,
			OnClose = function()
				visible:Set(false)
				open = nil -- also when the layer died under it: the next hover may open a fresh one
			end,
		})
		open = h
		visible:Set(true)
	end

	hide = function()
		cancelPending()
		local h = open
		if h ~= nil then
			open = nil
			h.Close()
		end
	end

	arm = function()
		if open == nil and pending == nil then
			pending = task.delay(delay, show)
		end
	end

	local theHook = Util.preHook(function(inst: GuiObject)
		target = inst
		inst.MouseEnter:Connect(function()
			arm()
		end)
		inst.MouseLeave:Connect(function()
			hide()
		end)
		inst.SelectionGained:Connect(function()
			arm()
		end)
		inst.SelectionLost:Connect(function()
			hide()
		end)
		inst.InputBegan:Connect(function(input: InputObject)
			if isPress(input) then
				hide()
			end
		end)
		inst.Destroying:Connect(function()
			hide()
			target = nil
		end)
	end)

	return {
		Hook = theHook,
		IsOpen = visible,
		Close = function(_result: unknown?)
			hide()
		end,
	}
end

return {
	Plain = Plain,
	hook = hook,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
