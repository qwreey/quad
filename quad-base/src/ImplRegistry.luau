--!strict
--[[
	Per-instance implementation registry access - the one copy of `implsOf`,
	shared by `State.luau`/`Observer.luau`/`Effect.luau` (three verbatim copies
	risked forking the registry scheme).
	Dependency-free LEAF module, shared across quad instances like `Ref`: it
	holds no state of its own - pure access to the `module` it is handed
	(sharing pure access is fine; bodies with per-type tails stay separate).

	Impls live ON the module instance (`module._impl`, private - a field set
	after RunInit and read by the sibling Inits). A weak-key map keyed by
	`module` would never collect: the impl's closures capture `module`, and
	Luau has no ephemerons, so every `Quad.NewModule()` would be pinned.
	Ref: H-174 H-181 H-206 relate-plan.md, conventions.md design principles
]]

local function implsOf(module: any): { [string]: any }
	local impls = rawget(module, "_impl")
	if impls == nil then
		impls = {}
		rawset(module, "_impl", impls)
	end
	return impls
end

return {
	implsOf = implsOf,
}
