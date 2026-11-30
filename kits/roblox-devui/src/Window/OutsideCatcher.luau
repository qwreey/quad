--!strict
--[[
	OutsideCatcher (internal, compositor side): the one transparent sheet a window manager lays right under the focused
	window that asks for `ConsumeOutsidePress`, so the press that lands outside that window stops on the sheet (the
	engine stops a press at the first GuiButton, and its gameProcessed is true) and reaches nothing below - another
	window, a row of one, the game world. The rules (when it is laid, what a press on it means) are in
	Window/Manager.luau header "OUTSIDE PRESS"; this module only owns the instance and its presses.

		local catcher = OutsideCatcher.new(onOtherPress)
		catcher:Place(container, zIndex)   lay the sheet in `container` at `zIndex`: the container and MARGIN px around
		                                   it (a container smaller than the screen still keeps the press off the game)
		catcher:Hold(input)                a press began on the sheet: it stays until that press ends (the manager
		                                   calls this from its global press, the sheet's own InputBegan does it too)
		catcher:Lift()                     take the sheet away - at once, or when every press that began on it has
		                                   ended (at most RELEASE_WAIT seconds): lifted on the press, the release would
		                                   land on what is below (a button there would see a click)
		catcher:Is(inst) -> boolean        inst is the sheet

	The sheet is made on the first Place and kept for the next (one per manager); a sheet destroyed with its container
	(the app rebuilt its ScreenGui) is made again.

	`onOtherPress` runs when a mouse button the manager's press does not handle (right, middle) goes down on a laid
	sheet: it is eaten too, so the manager treats it as the outside press (a sheet that only ate it would be a dead
	click).
	Ref: 2026-11-30 devplorer feedback/devui.md (the press-eating window, its ClickCatcher reference)
]]

local Input = require("../Input")
local Quad = require("../Quad")

export type Catcher = {
	Place: (self: Catcher, container: Instance, zIndex: number) -> (),
	Hold: (self: Catcher, input: InputObject) -> (),
	Lift: (self: Catcher) -> (),
	Is: (self: Catcher, inst: Instance) -> boolean,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local TextButton = q.Elem "TextButton"

local OutsideCatcher = {}

-- how far the sheet reaches past its container (a container not measured yet, or a frame late, leaves no gap)
local MARGIN = 2000
-- the longest a lifted sheet waits for the presses that began on it (a press held longer releases onto what is below)
local RELEASE_WAIT = 5

-- (compared, not table keys: an EnumItem is not one value per item in every host - Lune makes a new one per read)
local function isOtherButton(t: Enum.UserInputType): boolean
	return t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.MouseButton3
end
local function isPress(input: InputObject): boolean
	local t = input.UserInputType
	return (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or isOtherButton(t))
		and input.UserInputState == Enum.UserInputState.Begin
end

-- one press: a mouse button by its name, a touch by its InputObject (one per finger)
local function pressKey(input: InputObject): any
	return if input.UserInputType == Enum.UserInputType.Touch then input else input.UserInputType.Name
end

function OutsideCatcher.new(onOtherPress: () -> ()): Catcher
	local sheet: TextButton? = nil
	local laid = false
	-- the presses that began on the sheet and have not ended
	local held: { [any]: true } = {}
	local endedConn: RBXScriptConnection? = nil
	local waiting: thread? = nil

	local function unparent()
		local w = waiting
		waiting = nil
		if w ~= nil and coroutine.running() ~= w then
			task.cancel(w)
		end
		local c = endedConn
		endedConn = nil
		if c ~= nil then
			c:Disconnect()
		end
		table.clear(held)
		if sheet ~= nil then
			sheet.Parent = nil
		end
	end

	local function hold(input: InputObject)
		if not isPress(input) then
			return
		end
		held[pressKey(input)] = true
		if endedConn ~= nil then
			return
		end

		-- the press ends: a lifted sheet goes with the last one
		endedConn = Input.service().InputEnded:Connect(function(ended: InputObject)
			local key = pressKey(ended)
			if not held[key] then
				return
			end
			held[key] = nil
			if not laid and next(held) == nil then
				unparent()
			end
		end)
	end

	local function made(): TextButton
		local s = sheet
		if s ~= nil then
			return s
		end
		local created = TextButton({
			Name = "WindowOutsideCatcher",
			Position = UDim2.fromOffset(-MARGIN, -MARGIN),
			Size = UDim2.new(1, 2 * MARGIN, 1, 2 * MARGIN),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Active = true,
			AutoButtonColor = false,
			Selectable = false,
			Text = "",
		}) :: TextButton
		-- destroyed with its container: the next Place makes a new one
		created.Destroying:Connect(function()
			if sheet == created then
				sheet = nil
				laid = false
				unparent()
			end
		end)
		created.InputBegan:Connect(function(input: InputObject)
			if not laid then
				return
			end
			hold(input)
			if isOtherButton(input.UserInputType) and input.UserInputState == Enum.UserInputState.Begin then
				onOtherPress()
			end
		end)
		sheet = created
		return created
	end

	local catcher: Catcher = {
		Place = function(_self: Catcher, container: Instance, zIndex: number)
			local s = made()
			laid = true
			local w = waiting
			waiting = nil
			if w ~= nil then
				task.cancel(w)
			end
			s.ZIndex = zIndex
			s.Parent = container
		end,
		Hold = function(_self: Catcher, input: InputObject)
			if laid then
				hold(input)
			end
		end,
		Lift = function(_self: Catcher)
			if not laid then
				return
			end
			laid = false
			if next(held) == nil then
				unparent()
				return
			end
			waiting = task.delay(RELEASE_WAIT, unparent)
		end,
		Is = function(_self: Catcher, inst: Instance): boolean
			return sheet ~= nil and inst == sheet
		end,
	}
	return catcher
end

return OutsideCatcher
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
