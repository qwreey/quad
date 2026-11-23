--!strict
--[[
	quad-roblox-types package entry - the Roblox provider's public TYPES with no values: the module returns an empty
	table and nothing in this package runs anything but type declarations. `quad_roblox` re-exports every name here
	under the same name; a library that only takes the game's q (`require(kit)(q)`) depends on this package instead,
	so its tree does not need the provider's runtime to load.

	The public type names (`archive/surveys/2026-10-16-declaration-naming-table.md` 5절): one generic per axis, the class is the type
	argument (`Modifier<Frame>`), computed by the type functions in `Surface/init.luau` from the checker's own class
	types + the policy data `Surface/Data.luau` (`scripts/gen-d.py emit`).
]]

local Types = require("@self/types")
local Surface = require("@self/Surface")

export type Props<C> = Surface.Props<C>
export type PropsHashPart<C> = Surface.PropsHashPart<C>
export type PropsArrayItem<C> = Surface.PropsArrayItem<C>
export type MapperProps<C> = Surface.MapperProps<C>
export type Modifier<C> = Surface.Modifier<C>
export type ModifierInto<C> = Surface.ModifierInto<C>
export type ModifierField<T> = Surface.ModifierField<T>
export type ModifierFieldOut<T> = Surface.ModifierFieldOut<T>
export type Spread<C> = Surface.Spread<C>
export type SpreadInto<C> = Surface.SpreadInto<C>
export type ElemCtor<C> = Surface.ElemCtor<C>
export type PropertyMap<C> = Surface.PropertyMap<C>
export type OnChangeDescriptor<K> = Surface.OnChangeDescriptor<K>
export type OnEventDescriptor<K> = Surface.OnEventDescriptor<K>

export type Tween<T> = Types.Tween<T>
export type TweenData<T> = Types.TweenData<T>
export type TweenOptions<T> = Types.TweenOptions<T>
export type TweenOverride = Types.TweenOverride
export type TweenConstructor = Types.TweenConstructor
export type AnimateInfo = Types.AnimateInfo
export type AnimateFn = Types.AnimateFn

-- The class-first surface fields are read off `Surface.BuiltinSurface` one by one (a literal field list keeps this the
-- one place `scripts/doc-coverage.py` reads the extension's names from).
-- `Out`'s source is the invariant `SourceMarker<T>` (it rejects a `:Compute` State, which has no
-- `__quadSource` brand - the marker + `Set` shape of typing-limits 8.25 is what failed, not a marker as such).
-- Ref: 2026-11-06
export type RobloxExtension = {
	Elem: index<Surface.BuiltinSurface, "Elem">,
	Modifier: index<Surface.BuiltinSurface, "Modifier">,
	Spread: index<Surface.BuiltinSurface, "Spread">,
	Mapper: index<Surface.BuiltinSurface, "Mapper">,
	OnChange: index<Surface.BuiltinSurface, "OnChange">,
	OnEvent: index<Surface.BuiltinSurface, "OnEvent">,
	Out: index<Surface.BuiltinSurface, "Out">,
	ForClasses: Surface.ForClasses,
	Animate: AnimateFn,
	Tween: Types.TweenConstructor,
	isTween: (x: any) -> boolean,
}

return {}
