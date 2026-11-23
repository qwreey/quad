--!strict
local MaterialM = require("../src")
local q = require("./Quad")
local Material = MaterialM(q)
local StoryKit = require("./StoryKit")
local StoryParts = require("./StoryParts")
local holder = StoryParts.holder
local caption = StoryParts.caption
local show = StoryParts.show
local tostr = StoryParts.tostr
local page = StoryParts.page
local themed = StoryParts.themed

-- M2.Slider (the Material 2 look of Slider - same props and behaviour, see Slider.story for the M3 default): Min/Max/Step/ticks are construction-time (the story rebuilds on change); the value Source lives outside the
-- rebuild so the position survives, and `Disabled` / `ShowLabel` are live. `Format` shows percent.
type Look = { Min: number, Max: number, Step: number?, Ticks: boolean, Label: boolean, Percent: boolean }

return StoryKit.story({
	controls = {
		Min = StoryKit.Slider(0, -50, 50, 1),
		Max = StoryKit.Slider(100, 60, 200, 1),
		Step = StoryKit.Slider(0, 0, 20, 1), -- 0 = continuous
		ShowTicks = false,
		ShowLabel = true,
		Percent = false,
		Disabled = false,
		Scheme = StoryKit.Choose({ "light", "dark" }),
	},
	render = function(c)
		local theme, follow = themed(c.Scheme)
		local value = q.Source(30)
		local ended = q.Source(0)
		local look: q.State<Look> = c.Min:Compute(function(self, _prev, max, step, ticks, label, percent)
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
				Percent = percent:Get() == true,
			}
		end, c.Max, c.Step, c.ShowTicks, c.ShowLabel, c.Percent)
		return page(theme, follow, {
			holder(
				56,
				StoryKit.rebuild<<Look>>(look, function(l: Look)
					local mn, mx = l.Min, l.Max
					return Material.M2.Slider({
						Value = value,
						Min = mn,
						Max = mx,
						Step = l.Step,
						ShowTicks = l.Ticks,
						ShowLabel = l.Label,
						Format = if l.Percent
							then function(v: number): string
								return string.format("%d%%", (v - mn) / (mx - mn) * 100)
							end
							else nil,
						Disabled = c.Disabled,
						OnChangeEnd = function(v: number)
							ended:Set(v)
						end,
						Theme = theme,
					})
				end)
			),
			caption(
				theme,
				show<<number>>(value, "Value = ", function(v: number)
					return string.format("%.2f", v)
				end)
			),
			caption(theme, show<<number>>(ended, "Last drag ended at ", tostr)),
		})
	end,
})
