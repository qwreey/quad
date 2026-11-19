--!strict
--[[
	The kit's type module - it holds no quad instance. The kit is a factory of the game's q (`Material(q)`): every
	module is `build(q)` cached per q (`q:GetOrCreate`), so the kit never finds
	or installs quad itself and two installed copies of quad cannot split the kit from the game. `Q` is the q a module
	receives - quad-base with the Roblox provider installed (`UseProvider(QuadRoblox)` in the game's setup module).
	Ref: 2026-10-22 research/kit-packaging-plan.md

	These two requires are the ONLY place that knows where quad's types live: the linkers pesde writes for the
	kit's own dependencies (pesde.toml - quad_roblox_types, quad_types; the publish staging moves quad_types to its
	roblox twin, `../roblox_packages/quad_types`). quad-base itself is not required.
]]

local RobloxModule = require("../roblox_packages/quad_roblox_types")
local QuadTypes = require("../luau_packages/quad_types")

export type Q = QuadTypes.Quad & RobloxModule.RobloxExtension
-- the entry slot for the game's q (src/init.luau) - one read field that compares across copies of quad_types
export type QuadMarker = QuadTypes.QuadMarker

-- core value types (quad-types)
export type State<T> = QuadTypes.State<T>
export type Source<T> = QuadTypes.Source<T>
export type StateData<T> = QuadTypes.StateData<T>
export type Slot<T> = QuadTypes.Slot<T>
export type SlotItem<T> = QuadTypes.SlotItem<T>
export type Ref<T> = QuadTypes.Ref<T>
export type PreRef<T> = QuadTypes.PreRef<T>
export type PostRef<T> = QuadTypes.PostRef<T>
export type Observer = QuadTypes.Observer
export type Effect = QuadTypes.Effect
export type Store<T> = QuadTypes.Store<T>
export type Context = QuadTypes.Context
export type Provider<T> = QuadTypes.Provider<T>
export type KeyGone = QuadTypes.KeyGone
export type SlotCtx<Item, UD, T> = QuadTypes.SlotCtx<Item, UD, T>
-- input slots take the markers, not the full types: a marker has no method set for the checker to expand, so a props
-- table costs little to compare (quad's own rule, docs/how-to/01-component-conventions.md "값이든 State든 받는 prop")
export type StateMarker<T> = QuadTypes.StateMarker<T>
export type SourceMarker<T> = QuadTypes.SourceMarker<T>
export type SlotMarker<T> = QuadTypes.SlotMarker<T>

-- typed surface (quad-roblox module root): one generic per axis, the class is the type argument
export type Modifier<C> = RobloxModule.Modifier<C>
export type ModifierInto<C> = RobloxModule.ModifierInto<C>
export type Spread<C> = RobloxModule.Spread<C>
export type SpreadInto<C> = RobloxModule.SpreadInto<C>
export type Props<C> = RobloxModule.Props<C>
export type ElemCtor<C> = RobloxModule.ElemCtor<C>
export type OnChangeDescriptor<K> = RobloxModule.OnChangeDescriptor<K>
export type OnEventDescriptor<K> = RobloxModule.OnEventDescriptor<K>
export type ModifierField<T> = RobloxModule.ModifierField<T>
export type ModifierFieldOut<T> = RobloxModule.ModifierFieldOut<T>
export type Tween<T> = RobloxModule.Tween<T>
export type TweenOptions<T> = RobloxModule.TweenOptions<T>
export type AnimateInfo = RobloxModule.AnimateInfo

return table.freeze({})
