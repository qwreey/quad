--!strict
--[[
	Void - the single no-op function quad exports.

	Every place that would otherwise hand out a fresh `function() end`
	(handler retractors, cleanup slots, ...) returns this one value instead.
	Dependency-free leaf on purpose: `Dispatch/init.luau` binds it at
	file scope, so defining it on the top-level `init.luau` would be a
	circular require.
	Ref: H-162 architecture.md source tree
]]

local function Void(...: any) end

return Void
