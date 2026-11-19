--!strict
--[[
	DrawerState: the state of a navigation drawer - Compose material3 `DrawerState` / `rememberDrawerState` (androidx/androidx
	@40ff481 compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/NavigationDrawer.kt 113-313).

	    local drawer = Material.DrawerState({ InitialValue = "Closed" })
	    drawer.Open() / drawer.Close()          -- animate (no veto - Compose's open() / close() do not ask confirmStateChange)
	    drawer.SnapTo("Open")                   -- jump
	    drawer.IsOpen:Get()                     -- CurrentValue == "Open" (Compose isOpen: the SETTLED value)
	    drawer.CurrentValue / drawer.TargetValue   State<"Closed" | "Open">

	Options (all optional, `read`)
	  InitialValue        ("Closed" | "Open")?        default "Closed" (rememberDrawerState has no default; the samples use Closed)
	  ConfirmStateChange  ((DrawerValue) -> boolean)?  veto for a released drag and the scrim tap (Compose confirmStateChange)
	Fields: CurrentValue, TargetValue, IsOpen (State); Open, Close, SnapTo (closures, no self).
	One drawer drives a state (the one built last takes it over); the drawer component owns the anchors and the motion
	(NavigationDrawer/Drawer.luau).
]]

local Quad = require("../Quad")
local AnchoredM = require("../Sheet/Anchored")
local UtilM = require("../Util")

export type DrawerValue = "Closed" | "Open"
export type Options = {
	read InitialValue: DrawerValue?,
	read ConfirmStateChange: ((value: DrawerValue) -> boolean)?,
}
export type DrawerState = {
	read CurrentValue: Quad.State<DrawerValue>,
	read TargetValue: Quad.State<DrawerValue>,
	read IsOpen: Quad.State<boolean>,
	read Open: () -> (),
	read Close: () -> (),
	read SnapTo: (value: DrawerValue) -> (),
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Anchored = AnchoredM(q)
local Util = UtilM(q)

local function DrawerState(o: Options?): DrawerState
	local opts: Options = o or {}
	local initial: DrawerValue = opts.InitialValue or "Closed"
	if initial ~= "Closed" and initial ~= "Open" then
		Util.fail("DrawerState", `InitialValue must be "Closed" or "Open" (got {tostring(initial)})`)
	end
	local confirm = opts.ConfirmStateChange
	local rec = Anchored.new(initial, { Closed = true, Open = true }, if confirm then function(v: string): boolean
		return confirm(v :: DrawerValue)
	end else nil)
	local isOpen: Quad.State<boolean> = rec.Current:Compute(function(self)
		return self:Get() == "Open"
	end)
	local state: DrawerState = {
		CurrentValue = rec.Current :: any,
		TargetValue = rec.Target :: any,
		IsOpen = isOpen,
		Open = function()
			Anchored.go(rec, "Open", "Show")
		end,
		Close = function()
			Anchored.go(rec, "Closed", "Hide")
		end,
		SnapTo = function(value: DrawerValue)
			if value ~= "Closed" and value ~= "Open" then
				Util.fail("DrawerState.SnapTo", `"Closed" or "Open" (got {tostring(value)})`)
			end
			Anchored.snap(rec, value)
		end,
	}
	Anchored.bind(state, rec)
	Util.tagSurface(state) -- `SnapTo` & co. are public surface (a usage error blames the caller)
	return state
end

return { DrawerState = DrawerState }
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
