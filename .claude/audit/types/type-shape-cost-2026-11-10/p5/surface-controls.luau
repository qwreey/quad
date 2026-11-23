--!strict
-- Item 5: generated <Class>Modifier setters as read vs read-write (quad-roblox-types Surface variant).
local QuadTypes = require("../../../../../quad-roblox-types/luau_packages/quad_types")
local Surface = require("../../../../../quad-roblox-types/src/Surface")
local q = (nil :: any) :: Surface.BuiltinSurface & {
	ForClasses: Surface.ForClasses,
	Source: <T>(v: T) -> QuadTypes.Source<T>,
	None: QuadTypes.None,
}
local Frame = q.Elem "Frame"
local FrameModifier = q.Modifier "Frame"
local GuiModifier = q.Modifier "GuiObject"
local LabelModifier = q.Modifier "TextLabel"
local function f(...: any): any return nil end

local m1 = FrameModifier():BackgroundTransparency(0.5):Size(UDim2.new())
m1.Size = f -- SHOW assign a generated setter
m1.Peek = f -- SHOW assign generated Peek
local g1 = GuiModifier():AsFrame():BackgroundTransparency(0.1)
local f1 = Frame { m1, g1, GuiModifier() }
local f2 = Frame { LabelModifier() } -- NEG sibling-class Modifier
local m2 = FrameModifier():Visible(5) -- NEG setter value
local pk = FrameModifier():Peek<<UDim2>>("Size")
local ap: number = FrameModifier():Apply(function(x) return 1 end)
local function takeGui(m: Surface.ModifierInto<Frame>) end
takeGui(GuiModifier())
takeGui(LabelModifier()) -- NEG
