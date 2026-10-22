--!strict
--[[
	The stories' own setup module — what a game that consumes the kit has (quad docs getting-started/01-setup):
	install the Roblox provider on quad-base and hand that q to the kit (`require("../src")(q)`). The kit holds no
	quad of its own — it is a factory of the q it is given, so this q IS the q the kit's widgets use (States and
	Modifiers mix freely). These requires point at the in-repo workspace copies; a game uses its package paths
	(e.g. `@game/ReplicatedStorage/Packages/quad_base`).
]]

local Quad = require("../../../quad-roblox/luau_packages/quad_base")
local RobloxModule = require("../../../quad-roblox/src")
local QuadTypes = require("../../../quad-roblox/luau_packages/quad_types")

local q = Quad:UseProvider(RobloxModule.QuadRoblox)

export type State<T> = QuadTypes.State<T>
export type Source<T> = QuadTypes.Source<T>
export type StateData<T> = QuadTypes.StateData<T>
export type Slot<T> = QuadTypes.Slot<T>
export type Effect = QuadTypes.Effect

-- typed surface (quad-roblox module root)
export type Modifier<C> = RobloxModule.Modifier<C>
export type ModifierInto<C> = RobloxModule.ModifierInto<C>
export type Spread<C> = RobloxModule.Spread<C>
export type SpreadInto<C> = RobloxModule.SpreadInto<C>
export type Props<C> = RobloxModule.Props<C>
export type ElemCtor<C> = RobloxModule.ElemCtor<C>
export type OnChangeDescriptor<K> = RobloxModule.OnChangeDescriptor<K>
export type OnEventDescriptor<K> = RobloxModule.OnEventDescriptor<K>

return q
