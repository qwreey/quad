--!strict
--[[
	IconView: draws ONE icon prop value (Button / SplitButton `Icon`, Slider `TrackIcon*`) as the instance it resolves to
	(`Icons.resolve` — see Icons.luau "ICON PROPS"): an `ImageLabel` for an image (a name with an image, an asset URL), a
	`TextLabel` glyph for the rest (a name whose image was overridden away, or any other text). One instance either way.

	    IconView.new({ Name = "Icon", Icon = "check", Size = 18, Color = c, Transparency = t, LayoutOrder = 1 })
	Options
	  Icon         string | State<string>   a static string is resolved once (image or glyph); a State is always an
	                                        IMAGE whose `Image` follows `Icons.imageOf(value)` (the date picker header
	                                        switches arrowDown / arrowUp this way)
	  Size         number                   the icon box (square, px); a glyph is drawn at this text size
	  Color        Color3 | State<Color3>   ImageColor3 / TextColor3 (the images are white on transparency — tinted)
	  Transparency number | State<number>?  ImageTransparency / TextTransparency
	  Name, Position, AnchorPoint, LayoutOrder, Visible, Rotation (number | State<number>)   passed through
	Glyphs use `LineHeight = 1` and the TitleLarge face (the 8th-QA rule of GlyphButton: one glyph, its em box centered).
	Returns the instance and its kind ("Image" | "Glyph").
]]

local Quad = require("./Quad")
local Icons = require("./Icons")
local TextM = require("./Text")
local ThemeM = require("./Theme")

export type ColorIn = Color3 | Quad.StateMarker<Color3> | ThemeM.Animated
export type NumberIn = number | Quad.StateMarker<number> | ThemeM.Animated
export type Options = {
	Icon: string | Quad.StateMarker<string>,
	Size: number,
	Color: ColorIn,
	Transparency: NumberIn?,
	Name: string?,
	Position: (UDim2 | Quad.StateMarker<UDim2>)?,
	AnchorPoint: Vector2?,
	LayoutOrder: number?,
	Visible: (boolean | Quad.StateMarker<boolean>)?,
	Rotation: NumberIn?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Text = TextM(q)
local Theme = ThemeM(q)

local ImageLabel = q.Elem "ImageLabel"
local TextLabel = q.Elem "TextLabel"



local glyphStyle = Text.Label("TitleLarge")

local function new(o: Options): (Instance, Icons.Kind)
	local icon = o.Icon
	local kind: Icons.Kind = "Image"
	local image: string | Quad.StateMarker<string>
	local glyph = ""
	if type(icon) == "string" then
		local k, v = Icons.resolve(icon)
		kind = k
		image = v
		glyph = v
	else
		image = (icon :: Quad.State<string>):Compute(function(self)
			return Icons.imageOf(self:Get())
		end)
	end
	local size = UDim2.fromOffset(o.Size, o.Size)
	if kind == "Image" then
		return ImageLabel {
			Name = o.Name or "Icon",
			Size = size,
			Position = o.Position,
			AnchorPoint = o.AnchorPoint,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = image,
			ImageColor3 = o.Color,
			ImageTransparency = o.Transparency,
			LayoutOrder = o.LayoutOrder,
			Visible = o.Visible,
			Rotation = o.Rotation,
		},
			kind
	end
	return TextLabel {
		Name = o.Name or "Icon",
		glyphStyle,
		Size = size,
		Position = o.Position,
		AnchorPoint = o.AnchorPoint,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = glyph,
		TextSize = o.Size,
		LineHeight = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextColor3 = o.Color,
		TextTransparency = o.Transparency,
		LayoutOrder = o.LayoutOrder,
		Visible = o.Visible,
		Rotation = o.Rotation,
	},
		kind
end

return { new = new }
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
