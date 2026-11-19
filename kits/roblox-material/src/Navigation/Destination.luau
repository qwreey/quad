--!strict
--[[
	Navigation destinations: the one item model the kit's navigation components share - the navigation drawer's
	`NavigationDrawerItems`, `ShortNavigationBar` and `WideNavigationRail` (the same `{ Key, Label, Icon, Badge }` items and
	the same selection rule). Selection follows `Tabs`: ONE `Selected: Source<K>` for the whole set, a
	click does `Selected:SetIfChanged(key)`, then `OnChange(key)` when that changed the selection (the kit-wide meaning of
	OnChange: user-originated changes only), then `OnClick(key)` on every click (also on the selected one).

	    export type Destination<K> = { Key: K, Label: string | State<string>, Icon: string?, Badge: (string | State<string>)? }
	    Destination.isSelected(selected, key) -> State<boolean>
	    Destination.click(selected, key, onChange, onClick)        the click rule above

	`Icon` is an icon prop (Icons.resolve: an `Icons` name, an asset URL, or a glyph). `Badge` is the drawer item's trailing
	badge text (Compose NavigationDrawerItem `badge`); the bar and the rail draw it as an M3 badge on the icon (Compose
	`BadgedBox`): `""` = the small dot, any other text = the large badge with that text (Navigation/Item.luau).
]]

local Quad = require("../Quad")

export type Destination<K> = {
	read Key: K,
	read Label: string | Quad.StateMarker<string>,
	read Icon: (string | Quad.StateMarker<string>)?,
	read Badge: (string | Quad.StateMarker<string>)?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local function isSelected<K>(selected: Quad.State<K>, key: K): Quad.State<boolean>
	return selected:Compute(function(self)
		return self:Get() == key
	end)
end

local function click<K>(selected: Quad.Source<K>, key: K, onChange: ((key: K) -> ())?, onClick: ((key: K) -> ())?)
	local changed = selected:Get() ~= key
	selected:SetIfChanged(key)
	if changed and onChange then
		onChange(key)
	end
	if onClick then
		onClick(key)
	end
end

return {
	isSelected = isSelected,
	click = click,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
