--!strict
--[[
	`memberSet(fetch, accept?)` - the className -> { [memberName]: true } cache
	both Reflection-backed handlers keep (`Handlers/Property.luau`
	GetPropertiesOfClass, `Handlers/Event.luau` GetEventsOfClass): one
	Reflection call per class, cached for the module's lifetime, inherited
	members included. One body instead of two hand copies: sharing it is cheap
	and has no side effect.
	Ref: post-implementation review Q3 4)

	`fetch(className)` is a caller closure ON PURPOSE: the `game` read stays in
	the handler's own chunk, so the CLI specs' `getfenv(install<Handler>).game`
	shim seam (spec.claim etc.) keeps working - this module never touches
	`game`. `accept(descriptor)` filters (Property: write surface only).
	Ref: H-302
]]

local function memberSet(fetch: (string) -> { any }, accept: ((any) -> boolean)?): (string, string) -> boolean
	local sets: { [string]: { [string]: boolean } } = {}
	local acceptFn: (any) -> boolean = accept or function(_: any): boolean
		return true
	end
	return function(className: string, key: string): boolean
		local set = sets[className]
		if set == nil then
			set = {}
			for _, d in fetch(className) do
				if acceptFn(d) then
					set[d.Name] = true
				end
			end
			sets[className] = set
		end
		return set[key] == true
	end
end

return { memberSet = memberSet }
