--!strict
--[[
	ProgressBar (Iris: ProgressBar).

		ProgressBar { Value: number | State<number>,        -- 0..1 (clamped)
		              Text: string | State<string>?,        -- overlay text; default is the percentage ("42%")
		              Style: Style?, Modifier: ModifierInto<Frame>? }

	Two GuiObjects (track Frame + Fill Frame) and one TextLabel overlay, plus UICorner helpers. Full width,
	FrameHeight tall. The fill colour is the PlotHistogram token, the track FrameBg.
]]

local Quad = require("./Quad")
local StyleM = require("./Style")

type State<T> = Quad.State<T>
type StateMarker<T> = Quad.StateMarker<T>
type Style = StyleM.Style
export type ProgressBarProps = {
	read Value: number | StateMarker<number>,
	read Text: (string | StateMarker<string>)?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<Frame>?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Style = StyleM(q)

local Frame = q.Elem "Frame"
local TextLabel = q.Elem "TextLabel"
local FrameModifier = q.Modifier "Frame"
local progressBarName = FrameModifier():Name("ProgressBar")



local function asState(v: number | StateMarker<number>): State<number>
	if type(v) == "number" then
		return q.Source(v)
	end
	return q.Marker.toState(v)
end

local function ProgressBar(props: ProgressBarProps): Frame
	local style = props.Style or Style.default
	local value = asState(props.Value)
	local fraction: State<number> = value:Compute(function(self)
		return math.clamp(self:Get(), 0, 1)
	end)
	local fillSize: State<UDim2> = fraction:Compute(function(self)
		return UDim2.new(self:Get(), 0, 1, 0)
	end)
	local label: string | StateMarker<string>
	if props.Text ~= nil then
		label = props.Text
	else
		local percent: State<string> = fraction:Compute(function(self)
			return `{math.floor(self:Get() * 100 + 0.5)}%`
		end)
		label = percent
	end
	local height: State<UDim2> = style.FrameHeight:Compute(function(self)
		return UDim2.new(1, 0, 0, self:Get())
	end)
	return Frame({
		progressBarName,
		props.Modifier or q.None,
		Size = height,
		BackgroundColor3 = style.Color.FrameBg,
		BackgroundTransparency = style.Transparency.FrameBg,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		UICorner = style.Metrics.FrameRounding,
		Frame({
			Name = "Fill",
			Size = fillSize,
			BackgroundColor3 = style.Color.PlotHistogram,
			BackgroundTransparency = style.Transparency.PlotHistogram,
			BorderSizePixel = 0,
		}),
		TextLabel({
			Name = "Label",
			Size = UDim2.fromScale(1, 1),
			Text = label,
			FontFace = style.Metrics.TextFont,
			TextSize = style.Metrics.TextSize,
			TextColor3 = style.Color.Text,
			TextTransparency = style.Transparency.Text,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 2,
		}),
	})
end

return {
	ProgressBar = ProgressBar,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
