--!strict
--[[
	InputColor3 (Iris: InputColor3) - a swatch, R / G / B drag fields (0-255) and a hex box for a Color3 Source.

		InputColor3 {
			Text: string | State<string>?,         trailing label
			Value: Source<Color3>?,                two-way; an internal Source (white) when omitted
			OnChange: ((c: Color3) -> ())?,        after Value changed through the UI
			Disabled: (boolean | State<boolean>)?,
			NoPicker: boolean?,                    the swatch does not open the picker
			Style: Style?, Modifier: ModifierInto<Frame>?,
		}

	Swatch | R | G | B (DragNum fields: drag, or click to type, 0-255 integers) | hex box ("#rrggbb"; also accepts "rgb" /
	"rrggbb" / "#rgb"; invalid text reverts on Enter / focus loss). Returns a row Frame. Clicking the swatch
	opens `OpenColorPicker` on the same Value (live; Cancel puts the colour back) over the window the row is in - that
	window is blocked while it is open (Modal "Window"), or the whole screen outside a devui window. `NoPicker = true`
	keeps the swatch a plain swatch (the picker's own row uses it).
	Ref: 2026-10-21 audit/naming/devui-2026-10-21d/
]]

local Quad = require("../Quad")
local CommonM = require("../Common")
local InteractionM = require("../Interaction")
local InputVectorM = require("./InputVector")
local NumberFormat = require("./NumberFormat")
local StyleM = require("../Style")
local UtilM = require("../Util")

type State<T> = Quad.State<T>
type StateMarker<T> = Quad.StateMarker<T>
type Source<T> = Quad.Source<T>
type SourceMarker<T> = Quad.SourceMarker<T>
type Style = StyleM.Style
export type InputColor3Props = {
	read Text: (string | StateMarker<string>)?,
	read Value: SourceMarker<Color3>?,
	read OnChange: ((c: Color3) -> ())?,
	read Disabled: (boolean | StateMarker<boolean>)?,
	read NoPicker: boolean?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<Frame>?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Common = CommonM(q)
local Interaction = InteractionM(q)
local InputVector = InputVectorM(q)
local Style = StyleM(q)
local Util = UtilM(q)

local Frame = q.Elem "Frame"
local TextButton = q.Elem "TextButton"
local TextBox = q.Elem "TextBox"
local UIPadding = q.Elem "UIPadding"
local FrameModifier = q.Modifier "Frame"
local inputColor3Name = FrameModifier():Name("InputColor3")



local function byte(x: number): number
	return math.floor(x * 255 + 0.5)
end

local function hexField(style: Style, value: Source<Color3>, enabled: State<boolean>, onChange: ((Color3) -> ())?): TextBox
	local refresh: Source<number> = q.Source(0)
	local shown: State<string> = value:Compute(function(self, _prev, _tick)
		local c = self:Get()
		return NumberFormat.toHex(byte(c.R), byte(c.G), byte(c.B))
	end, refresh)
	local boxRef: Quad.Ref<TextBox?> = q.Ref<<TextBox?>>(nil)
	local hover = Interaction.hover()
	local look = Common.fieldLook(style, hover, enabled)
	local textLook = Common.textLook(style, enabled)
	local padX: State<UDim> = Util.pxX(style.Metrics.FramePadding)
	return TextBox({
		boxRef,
		hover.Hook,
		-- clip the text: a long text would run out of the box's left edge, a placeholder out of a narrow box
		-- Ref: 2026-10-21 U29 feedback/devplorer-2026-10-21.md
		ClipsDescendants = true,
		Name = "Hex",
		LayoutOrder = 5,
		Text = shown,
		TextEditable = enabled,
		ClearTextOnFocus = false,
		FontFace = style.Metrics.TextFont,
		TextSize = style.Metrics.TextSize,
		TextColor3 = textLook.Color,
		TextTransparency = textLook.Transparency,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundColor3 = look.Color,
		BackgroundTransparency = look.Transparency,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = Common.frameHeight(style),
		FocusLost = function(_enterPressed: boolean, _input: InputObject)
			local box = boxRef.Value
			-- a text that still is what the box was given was not edited: reading it back would quantize a colour that
			-- is not on the 8-bit grid (0.5 -> 128 / 255) and report a change the user did not make
			if box ~= nil and box.Text ~= shown:Get() then
				local r, g, b = NumberFormat.parseHex(box.Text)
				if r ~= nil and g ~= nil and b ~= nil then
					local c = Color3.fromRGB(r, g, b)
					if c ~= value:Get() then
						value:Set(c)
						if onChange then
							onChange(c)
						end
					end
				end
			end
			-- canonical text back into the box (also reverts invalid input)
			refresh:Set(refresh:Get() + 1)
		end,
		UICorner = style.Metrics.FrameRounding,
		UIPadding({ PaddingLeft = padX, PaddingRight = padX }),
		Common.stroke(style),
	})
end

-- the devui Window root a row is in (its content surface, named "Window"), nil outside one
local function windowOf(inst: Instance?): Instance?
	local cursor = inst and inst.Parent
	while cursor ~= nil do
		if cursor.Name == "Window" and cursor.ClassName == "Frame" then
			return cursor
		end
		cursor = cursor.Parent
	end
	return nil
end

local function InputColor3(props: InputColor3Props): Frame
	local style = props.Style or Style.default
	local swatchRef = q.Ref(nil :: TextButton?)
	local value: Source<Color3> = if props.Value then q.Marker.toSource(props.Value) else q.Source(Color3.new(1, 1, 1))
	local enabled = Common.enabled(props.Disabled)
	local o: InputVectorM.FieldOptions =
		{ Drag = true, Min = 0, Max = 255, Step = 1, Speed = 1, Enabled = enabled, Style = style }
	local swatchSize: State<UDim2> = style.FrameHeight:Compute(function(self)
		return UDim2.fromOffset(self:Get(), self:Get())
	end)
	return Frame({
		inputColor3Name,
		props.Modifier or q.None,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Common.rowLayout(style),
		if props.NoPicker
			then Frame({
				Name = "Swatch",
				LayoutOrder = 0,
				Size = swatchSize,
				BackgroundColor3 = value,
				BorderSizePixel = 0,
				UICorner = style.Metrics.FrameRounding,
				Common.stroke(style),
			})
			else TextButton({
				Name = "Swatch",
				LayoutOrder = 0,
				Size = swatchSize,
				BackgroundColor3 = value,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "",
				UICorner = style.Metrics.FrameRounding,
				Common.stroke(style),
				Activated = function(_input: InputObject, _count: number)
					if not enabled:Get() then
						return
					end
					-- (required here, not at the top: the picker's own row is an InputColor3)
					local ColorPicker = require("../ColorPicker")(q) :: any
					ColorPicker.OpenColorPicker({
						Title = if type(props.Text) == "string" then props.Text else nil,
						Value = value,
						OnChange = props.OnChange,
						Window = windowOf(swatchRef.Value),
						Style = style,
					})
				end,
				swatchRef,
			}),
		InputVector.component<<Color3>>(value, function(c: Color3)
			return byte(c.R)
		end, function(c: Color3, n: number)
			return Color3.fromRGB(n, byte(c.G), byte(c.B))
		end, props.OnChange, o, 1, "R"),
		InputVector.component<<Color3>>(value, function(c: Color3)
			return byte(c.G)
		end, function(c: Color3, n: number)
			return Color3.fromRGB(byte(c.R), n, byte(c.B))
		end, props.OnChange, o, 2, "G"),
		InputVector.component<<Color3>>(value, function(c: Color3)
			return byte(c.B)
		end, function(c: Color3, n: number)
			return Color3.fromRGB(byte(c.R), byte(c.G), n)
		end, props.OnChange, o, 3, "B"),
		hexField(style, value, enabled, props.OnChange),
		if props.Text then Common.label(style, props.Text, enabled, 6) else q.None,
	})
end

return InputColor3
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
