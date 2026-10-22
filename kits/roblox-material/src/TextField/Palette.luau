--!strict
--[[
	TextField palette: the field's status (disabled > error > focused > hover > idle) and the four role colors derived
	from it. Each color is ONE animated State (`byStatus`), so a scheme switch and a status flip cross-fade together.
]]

local Quad = require("../Quad")
local ThemeM = require("../Theme")
local StyleM = require("../Button/Style")
local Ctx = require("./Ctx")

type Palette = {
	Disabled: Quad.State<Color3>,
	Error: Quad.State<Color3>,
	Focused: Quad.State<Color3>,
	Hover: Quad.State<Color3>,
	Idle: Quad.State<Color3>,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Style = StyleM(q)

local function byStatus(status: Quad.State<Ctx.Status>, p: Palette): ThemeM.Animated
	local picked: Quad.State<Color3> = status:Compute(function(self, _prev, dis, err, foc, hov, idle)
		local s = self:Get()
		if s == "disabled" then
			return dis:Get()
		elseif s == "error" then
			return err:Get()
		elseif s == "focused" then
			return foc:Get()
		elseif s == "hover" then
			return hov:Get()
		end
		return idle:Get()
	end, p.Disabled, p.Error, p.Focused, p.Hover, p.Idle)
	return picked:Apply(Style.animation())
end

-- the status State from the focus / hover / error / disabled States
local function status(
	focused: Quad.State<boolean>,
	hovered: Quad.State<boolean>,
	errorS: Quad.State<boolean>,
	disabled: Quad.State<boolean>
): Quad.State<Ctx.Status>
	return focused:Compute(function(self, _prev, hov, err, dis): Ctx.Status
		if dis:Get() then
			return "disabled"
		elseif err:Get() then
			return "error"
		elseif self:Get() then
			return "focused"
		elseif hov:Get() then
			return "hover"
		end
		return "idle"
	end, hovered, errorS, disabled)
end

local function colors(st: Quad.State<Ctx.Status>, theme: ThemeM.Theme, filled: boolean): Ctx.Colors
	local R = theme.Raw
	return {
		Label = byStatus(st, {
			Disabled = R.OnSurface,
			Error = R.Error,
			Focused = R.Primary,
			Hover = R.OnSurfaceVariant,
			Idle = R.OnSurfaceVariant,
		}),
		Line = byStatus(st, {
			Disabled = R.OnSurface,
			Error = R.Error,
			Focused = R.Primary,
			Hover = R.OnSurface,
			Idle = if filled then R.OnSurfaceVariant else R.Outline,
		}),
		Support = byStatus(st, {
			Disabled = R.OnSurface,
			Error = R.Error,
			Focused = R.OnSurfaceVariant,
			Hover = R.OnSurfaceVariant,
			Idle = R.OnSurfaceVariant,
		}),
		Trailing = byStatus(st, {
			Disabled = R.OnSurface,
			Error = R.Error,
			Focused = R.OnSurfaceVariant,
			Hover = R.OnSurfaceVariant,
			Idle = R.OnSurfaceVariant,
		}),
	}
end

return { status = status, colors = colors }
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
