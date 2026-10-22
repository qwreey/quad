--!strict
--[[
	Navigation drawers (Material 3) — Compose material3 NavigationDrawer.kt (androidx/androidx@40ff481 compose/material3/
	material3/src/commonMain/kotlin/androidx/compose/material3/), with MDC NavigationView's section headline and divider
	(Compose has none) — m3.material.io/components/navigation-drawer.

	    local drawer = Material.DrawerState({ InitialValue = "Closed" })
	    local page = q.Source("inbox")
	    Material.ModalNavigationDrawer({
	        DrawerState = drawer,
	        DrawerContent = Material.ModalDrawerSheet({ Children = q.Slot<<Instance>>({
	            Material.NavigationDrawerItems<<string>>({ Selected = page, Items = {
	                { Headline = "Mail" },
	                { Key = "inbox", Label = "Inbox", Icon = "rbxassetid://…", Badge = "24" },
	                "divider",
	                { Key = "trash", Label = "Trash" },
	            } }),
	        }) }),
	        Content = q.Slot<<Instance>>({ screen }),
	    })

	Layouts: ModalNavigationDrawer / DismissibleNavigationDrawer / PermanentNavigationDrawer (Drawer.luau). Sheets:
	ModalDrawerSheet / DismissibleDrawerSheet / PermanentDrawerSheet (Sheet.luau). Content: NavigationDrawerItem (one row,
	`Selected` per item — Compose's form), NavigationDrawerItems (data + ONE `Selected: Source<K>`, the Tabs form),
	NavigationDrawerHeadline, NavigationDrawerDivider (Item.luau). State: DrawerState (State.luau). The destination item
	model is shared with the coming navigation bar / rail (Navigation/Destination.luau).
]]

local DrawerM = require("@self/Drawer")
local SheetM = require("@self/Sheet")
local ItemM = require("@self/Item")
local StateM = require("@self/State")
local Quad = require("./Quad")

export type DrawerValue = StateM.DrawerValue
export type DrawerState = StateM.DrawerState
export type DrawerStateOptions = StateM.Options
export type ModalProps = DrawerM.ModalProps
export type DismissibleProps = DrawerM.DismissibleProps
export type PermanentProps = DrawerM.PermanentProps
export type SheetProps = SheetM.Props
export type ItemProps = ItemM.ItemProps
export type HeadlineProps = ItemM.HeadlineProps
export type DividerProps = ItemM.DividerProps
export type ItemsProps<K> = ItemM.ItemsProps<K>
export type Entry<K> = ItemM.Entry<K>

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Drawer = DrawerM(q)
local Sheet = SheetM(q)
local Item = ItemM(q)
local State = StateM(q)

return {
	DrawerState = State.DrawerState,
	ModalNavigationDrawer = Drawer.ModalNavigationDrawer,
	DismissibleNavigationDrawer = Drawer.DismissibleNavigationDrawer,
	PermanentNavigationDrawer = Drawer.PermanentNavigationDrawer,
	ModalDrawerSheet = Sheet.ModalDrawerSheet,
	DismissibleDrawerSheet = Sheet.DismissibleDrawerSheet,
	PermanentDrawerSheet = Sheet.PermanentDrawerSheet,
	NavigationDrawerItem = Item.NavigationDrawerItem,
	NavigationDrawerItems = Item.NavigationDrawerItems,
	NavigationDrawerHeadline = Item.NavigationDrawerHeadline,
	NavigationDrawerDivider = Item.NavigationDrawerDivider,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
