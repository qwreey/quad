--!strict
local MaterialM = require("../src")
local q = require("./Quad")
local Material = MaterialM(q)
local StoryKit = require("./StoryKit")
local StoryParts = require("./StoryParts")
local holder = StoryParts.holder
local caption = StoryParts.caption
local show = StoryParts.show
local page = StoryParts.page
local themed = StoryParts.themed

-- M2.RangeSlider (the Material 2 look - same props and behaviour as RangeSlider.story): Min/Max/Step/ticks are construction-time (the story rebuilds on change); the two Sources live outside the
-- rebuild so the handles keep their place, and `Disabled` / `ShowLabel` are live.
type Look = { Min: number, Max: number, Step: number?, Ticks: boolean, Label: boolean }

return StoryKit.story({
	controls = {
		Min = StoryKit.Slider(0, -50, 50, 1),
		Max = StoryKit.Slider(100, 60, 200, 1),
		Step = StoryKit.Slider(0, 0, 20, 1), -- 0 = continuous
		ShowTicks = false,
		ShowLabel = true,
		Disabled = false,
		Scheme = StoryKit.Choose({ "light", "dark" }),
	},
	render = function(c)
		local theme, follow = themed(c.Scheme)
		local lo = q.Source(20)
		local hi = q.Source(70)
		local ended = q.Source("-")
		local look: q.State<Look> = c.Min:Compute(function(self, _prev, max, step, ticks, label)
			local s: number = step:Get()
			local mn: number, mx: number = self:Get(), max:Get()
			-- the range must be a multiple of Step (the slider raises otherwise - MDC's rule): the story trims Max down
			-- to the last whole step, and a Step wider than the range means continuous
			local stepped = s > 0 and mx - mn >= s
			return {
				Min = mn,
				Max = if stepped then mn + math.floor((mx - mn) / s) * s else mx,
				Step = if stepped then s else nil,
				Ticks = ticks:Get() == true,
				Label = label:Get() == true,
			}
		end, c.Max, c.Step, c.ShowTicks, c.ShowLabel)
		local both: q.State<string> = lo:Compute(function(self, _prev, h)
			return string.format("%.2f .. %.2f", self:Get(), h:Get())
		end, hi)
		return page(theme, follow, {
			holder(
				56,
				StoryKit.rebuild<<Look>>(look, function(l: Look)
					return Material.M2.RangeSlider({
						Start = lo,
						End = hi,
						Min = l.Min,
						Max = l.Max,
						Step = l.Step,
						ShowTicks = l.Ticks,
						ShowLabel = l.Label,
						Disabled = c.Disabled,
						OnChangeEnd = function(a: number, b: number)
							ended:Set(string.format("%.2f .. %.2f", a, b))
						end,
						Theme = theme,
					})
				end)
			),
			caption(
				theme,
				show<<string>>(both, "Start .. End = ", function(s: string)
					return s
				end)
			),
			caption(
				theme,
				show<<string>>(ended, "Last drag ended at ", function(s: string)
					return s
				end)
			),
			caption(theme, "A press grabs the nearest handle; keys move one handle, Return / gamepad X switches."),
		})
	end,
})
