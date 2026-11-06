--!strict
--[[
	Text style modifiers from the M3 type scale. Each returns a reusable `Modifier` (immutable — safe to keep
	in a module-level local) carrying FontFace (Roboto), TextSize and LineHeight for one type role. Color is
	NOT included (it comes from the theme role the component uses).

	    q.Elem "TextLabel" { Text = "Hello", Text_.Label("BodyLarge"), TextColor3 = theme.Color.OnSurface }
	  Text.Label(role)   -> q.Modifier "TextLabel" ()    for TextLabel
	  Text.Button(role)  -> q.Modifier "TextButton" ()   for TextButton
	  Text.Box(role)     -> q.Modifier "TextBox" ()      for TextBox
	`role` is a `Tokens.Typography` role name ("LabelLarge", "BodyMedium", ...). `family` (optional) replaces
	the Roboto family (`Typography.FallbackFamily` is the documented fallback).
	Roblox `LineHeight` is a multiplier, so the spec line height (e.g. 20 px at 14 px) becomes 20/14.
]]

local Quad = require("./Quad")
local Typography = require("./Tokens/Typography")

export type Role = Typography.Role

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local TextBoxModifier = q.Modifier "TextBox"
local TextButtonModifier = q.Modifier "TextButton"
local TextLabelModifier = q.Modifier "TextLabel"


local function Label(role: Role, family: string?)
	local e = Typography.Scale[role]
	return TextLabelModifier():FontFace(Typography.font(role, family)):TextSize(e.Size):LineHeight(Typography.lineHeightScale(role))
end

local function Button(role: Role, family: string?)
	local e = Typography.Scale[role]
	return TextButtonModifier():FontFace(Typography.font(role, family)):TextSize(e.Size):LineHeight(Typography.lineHeightScale(role))
end

local function Box(role: Role, family: string?)
	local e = Typography.Scale[role]
	return TextBoxModifier():FontFace(Typography.font(role, family)):TextSize(e.Size):LineHeight(Typography.lineHeightScale(role))
end

return {
	Label = Label,
	Button = Button,
	Box = Box,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return (q :: any):GetOrCreate(build, build)
end
-- stylua: ignore end
