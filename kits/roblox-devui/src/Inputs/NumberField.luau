--!strict
--[[
	NumberField - the numeric text field every number widget is built from (InputNum, DragNum, the vector and colour
	rows). One TextBox that SHOWS a number and reports user edits through `OnSet`; it owns no value itself, so the
	vector widgets can feed it one component of a bigger value.

		NumberField.Edit { Value, OnSet, Min?, Max?, Step?, Format?, Enabled, Style?, Modifier?, Spread?, Name? }
			type, then commit on FocusLost/Enter: parse -> clamp/snap -> `OnSet(n)`. Invalid text reverts to the current value.
			Leaving the box with the text it was showing (focus without an edit) calls nothing.
		NumberField.Drag { same + Speed? }
			drag horizontally to change the value (`Speed` units per pixel, default = Step or 1; a 3px dead zone separates
			a click from a drag); a click without drag (release inside the dead zone) enters text editing, which commits
			like Edit.

	Props:
		Value    State<number>         what is shown (a Source works: it is a State)
		OnSet    (n: number) -> ()      called with the normalized number on every user change (text commit / drag move)
		Enabled  State<boolean>         false: not editable, drag ignored (Common.enabled(props.Disabled))

	WHY NOT q.Out HERE: while typing, the text is not a number yet ("1." / "-" / ""), so nothing is written mid-wave; the
	text is read from the box when it loses focus and the canonical text is pushed back through a refresh tick on the
	`shown` Compute (so an invalid or unchanged commit still repaints the box with the canonical text). Nothing here
	feeds the upstream of an Observer: the box only ever reads `Value`; writes happen in the FocusLost / drag callbacks.
]]

local Quad = require("../Quad")
local CommonM = require("../Common")
local InteractionM = require("../Interaction")
local NumberFormat = require("./NumberFormat")
local StyleM = require("../Style")
local UtilM = require("../Util")

type State<T> = Quad.State<T>
type StateMarker<T> = Quad.StateMarker<T>
type Source<T> = Quad.Source<T>
type Style = StyleM.Style
export type FieldProps = {
	read Value: StateMarker<number>,
	read OnSet: (n: number) -> (),
	read Min: number?,
	read Max: number?,
	read Step: number?,
	read Format: string?,
	read Speed: number?,
	read Enabled: StateMarker<boolean>,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<TextBox>?,
	-- [3.4.0] anything the element table can hold, spread into the box (refs, hooks, OnEvent descriptors, properties)
	read Spread: Quad.SpreadInto<TextBox>?,
	read Name: string?,
	read LayoutOrder: number?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Common = CommonM(q)
local Interaction = InteractionM(q)
local Style = StyleM(q)
local Util = UtilM(q)

local TextBox = q.Elem "TextBox"
local UIFlexItem = q.Elem "UIFlexItem"
local UIPadding = q.Elem "UIPadding"
local TextBoxModifier = q.Modifier "TextBox"
-- the host Name is an argument here; a closed set of names, so each builds one Modifier
local hostNames: { [string]: Quad.Modifier<TextBox> } = {}
local function hostName(name: string): Quad.Modifier<TextBox>
	local m = hostNames[name]
	if m == nil then
		m = TextBoxModifier():Name(name)
		hostNames[name] = m
	end
	return m
end



-- pointer travel (px) below which a press-release is a click, not a drag
local DRAG_DEAD_ZONE = 3

local NumberField = {}

-- the text of the box now, or nil when it does not exist any more
local function boxText(ref: Quad.Ref<TextBox?>): string?
	local box = ref.Value
	if box == nil then
		return nil
	end
	return box.Text
end

local function build(props: FieldProps, dragging: boolean): TextBox
	local style = props.Style or Style.default
	local min, max, step = props.Min, props.Max, props.Step
	local fmt = props.Format or NumberFormat.defaultFormat(step)
	local value = q.Marker.toState(props.Value)
	local enabled = q.Marker.toState(props.Enabled)

	local refresh: Source<number> = q.Source(0)
	local shown: State<string> = value:Compute(function(self, _prev, _tick)
		return NumberFormat.format(self:Get(), fmt, step)
	end, refresh)
	local boxRef: Quad.Ref<TextBox?> = q.Ref<<TextBox?>>(nil)
	local editing: Source<boolean> = q.Source(not dragging)

	local function repaint()
		refresh:Set(refresh:Get() + 1)
	end

	-- commit the text typed into the box (FocusLost / Enter). A text that still is what the box was given (`shown`) was
	-- not edited: nothing is written - reading it back would round the value to the format ("%.3f" shows 0.12345 as
	-- "0.123") and call `OnSet` for a change the user did not make.
	local function commit()
		local text = boxText(boxRef)
		if text ~= nil and text ~= shown:Get() then
			local n = NumberFormat.commitText(text, min, max, step)
			if n ~= nil then
				props.OnSet(n)
			end
		end
		repaint()
	end

	local hover = Interaction.hover()
	local look = Common.fieldLook(style, hover, enabled)
	local textLook = Common.textLook(style, enabled)
	local padX: State<UDim> = Util.pxX(style.Metrics.FramePadding)

	-- drag state (per field instance)
	local startValue = 0
	local moved = false
	local tracking = false
	local speed = props.Speed or step or 1

	local dragHook: any = q.None
	if dragging then
		local drag = Interaction.drag({
			Enabled = enabled,
			OnBegin = function(_x, _y)
				if editing:Get() or not enabled:Get() then
					return
				end
				tracking = true
				moved = false
				startValue = value:Get()
			end,
			OnMove = function(_x, _y, dx, _dy)
				-- (`enabled`: Disabled set while the drag is under way - the drag no longer writes, as SliderNum)
				if not tracking or not enabled:Get() then
					return
				end
				if not moved then
					if math.abs(dx) <= DRAG_DEAD_ZONE then
						return
					end
					moved = true
				end
				props.OnSet(NumberFormat.normalize(startValue + dx * speed, min, max, step))
			end,
			OnEnd = function(_x, _y, _dx, _dy, cancelled)
				if not tracking then
					return
				end
				tracking = false
				if not moved and not cancelled then
					-- a click: edit the text
					editing:Set(true)
					local box = boxRef.Value
					if box ~= nil then
						box:CaptureFocus()
					end
				end
			end,
		})
		dragHook = drag.Hook
	end

	return TextBox({
		hostName(props.Name or (if dragging then "DragField" else "InputField")),
		props.Modifier or q.None,
		props.Spread or q.None,
		boxRef,
		hover.Hook,
		-- clip the text: a long text would run out of the box's left edge, a placeholder out of a narrow box
		-- Ref: 2026-10-21 U29 feedback/devplorer-2026-10-21.md
		ClipsDescendants = true,
		dragHook,
		LayoutOrder = props.LayoutOrder or 0,
		Text = shown,
		TextEditable = if dragging then editing else enabled,
		ClearTextOnFocus = false,
		FontFace = style.Metrics.TextFont,
		TextSize = style.Metrics.TextSize,
		TextColor3 = textLook.Color,
		TextTransparency = textLook.Transparency,
		TextXAlignment = if dragging then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
		BackgroundColor3 = look.Color,
		BackgroundTransparency = look.Transparency,
		BorderSizePixel = 0,
		Size = Common.frameHeight(style),
		FocusLost = function(_enterPressed: boolean, _input: InputObject)
			if editing:Get() then
				commit()
			end
			if dragging then
				editing:Set(false)
			end
		end,
		UICorner = style.Metrics.FrameRounding,
		UIPadding({ PaddingLeft = padX, PaddingRight = padX }),
		Common.stroke(style),
		UIFlexItem({ FlexMode = Enum.UIFlexMode.Fill }),
	})
end

function NumberField.Edit(props: FieldProps): TextBox
	return build(props, false)
end

function NumberField.Drag(props: FieldProps): TextBox
	return build(props, true)
end

return NumberField
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
