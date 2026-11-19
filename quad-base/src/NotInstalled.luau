--!strict
--[[
	`notInstalled(name, what, hint?)` - the loud stub a quad-base module puts on
	its public surface for an op a backend has to install (`Tag.luau` tag ops,
	`Attr/Key.luau` attribute op, `LifetimeHandle.luau` lifetime primitives
	/ engine ops). One factory instead of three byte-identical
	copies. Message shape is the one the specs match on
	(`"<name> is not available"`).

	errorBefore (outermost), not Nearest: these stubs are reached from dispatch
	depth (handler process) AND from quad internals (`Observer.luau` `Subscribe`
	-> `canBound`, `Slot/Elements.luau` -> `isInst`); the stub tags ITSELF, so
	"nearest" would always be the stub's direct caller and blame quad internals.
	Outermost reaches the user's line from both; what it does not serve is a
	USER CALLBACK running inside a tagged public method (untagged stubs).
	The stubs sit on the public surface until a backend overwrites them
	(the backend tags its own replacements via `Quad.errorNamespace`).
	Ref: 2026-09-07 H-231 H-272 H-370 H-373 H-378 post-implementation review Q3 2, 4 Q7
]]

local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")

local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local function notInstalled(name: string, what: string, hint: string?): (...any) -> ...any
	local stub = function(...: any)
		Err.errorBefore(
			`Quad0108 quad: {name} is not available - no backend has installed {what} `
				.. `(install a provider with quad:UseProvider - a bare Quad.NewModule() has none{hint or ""})`,
			SURFACE
		)
	end
	Err.setFuncLevel(SURFACE, stub)
	return stub
end

return notInstalled
