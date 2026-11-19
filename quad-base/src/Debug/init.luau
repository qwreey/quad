--!strict
--[[
	InitDebug(module) - installs the `module.debug` surface.

	The caller (`module:RunInit(InitDebug)` in `init.luau`) already guards
	against a second run, so this file assumes it runs exactly once and just
	mutates the module, with no guard of its own.
	Ref: module-lifecycle-plan.md debug flag section, RunInit idempotence guard
]]

local debugPrint = require("./DebugPrint")

local function Init(module: any)
	module.debug = false
	-- the diagnostic channel itself, reachable per instance - internal (`_`), not a surface: the specs and
	-- the kit harnesses swap `print` in ITS environment (`getfenv(q._debugPrint)`) to capture the lines, since
	-- they all leave through one file.
	-- Ref: H-915
	module._debugPrint = debugPrint
end

return Init
