--!strict
--[[
	App bars (Material 3) — Compose material3 AppBar.kt (androidx/androidx@40ff481 compose/material3/material3/src/commonMain/
	kotlin/androidx/compose/material3/), m3.material.io/components/app-bars.

	    local scroll = Material.TopAppBarDefaults.exitUntilCollapsedScrollBehavior()
	    Material.MediumFlexibleTopAppBar({ Title = "Inbox", Subtitle = "3 unread", ScrollBehavior = scroll,
	        NavigationIcon = { Icon = "rbxassetid://…", Label = "Back", OnClick = back },
	        Actions = { { Icon = "rbxassetid://…", Label = "Search", OnClick = search } } })
	    -- in a Material.Scaffold (TopBar = the bar): the content region starts at the bar's current bottom
	    Content = function(innerPadding) return q.Elem "ScrollingFrame" { scroll.Hook, q.Elem "UIPadding" { PaddingTop = innerPadding.Top }, … } end

	Top: TopAppBar / CenterAlignedTopAppBar / MediumTopAppBar / MediumFlexibleTopAppBar / LargeTopAppBar /
	LargeFlexibleTopAppBar (Top.luau). Scrolling: TopAppBarState + TopAppBarDefaults (pinned / enterAlways /
	exitUntilCollapsed behaviors and the default heights — Scroll.luau). Bottom: BottomAppBar and FlexibleBottomAppBar (the
	docked toolbar — Bottom.luau). The action model shared with the toolbars: AppBarAction (Actions.luau).
]]

local TopM = require("@self/Top")
local BottomM = require("@self/Bottom")
local ScrollM = require("@self/Scroll")
local ActionsM = require("@self/Actions")
local Quad = require("./Quad")

export type TopAppBarProps = TopM.Props
export type TopAppBarAlignment = TopM.Alignment
export type BottomAppBarProps = BottomM.BottomProps
export type FlexibleBottomAppBarProps = BottomM.FlexibleProps
export type FlexibleArrangement = BottomM.Arrangement
export type Fab = BottomM.Fab
export type TopAppBarState = ScrollM.TopAppBarState
export type TopAppBarStateOptions = ScrollM.StateOptions
export type TopAppBarScrollBehavior = ScrollM.TopAppBarScrollBehavior
export type ScrollBehaviorOptions = ScrollM.BehaviorOptions
export type Action = ActionsM.Action
export type Entry = ActionsM.Entry

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Top = TopM(q)
local Bottom = BottomM(q)
local Scroll = ScrollM(q)
local Actions = ActionsM(q)

return {
	TopAppBar = Top.TopAppBar,
	CenterAlignedTopAppBar = Top.CenterAlignedTopAppBar,
	MediumTopAppBar = Top.MediumTopAppBar,
	MediumFlexibleTopAppBar = Top.MediumFlexibleTopAppBar,
	LargeTopAppBar = Top.LargeTopAppBar,
	LargeFlexibleTopAppBar = Top.LargeFlexibleTopAppBar,
	BottomAppBar = Bottom.BottomAppBar,
	FlexibleBottomAppBar = Bottom.FlexibleBottomAppBar,
	TopAppBarState = Scroll.TopAppBarState,
	TopAppBarDefaults = Scroll.TopAppBarDefaults,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
