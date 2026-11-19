--!strict
--[[
	Fallback / Traceback - component error isolation, as pure functions over
	`pcall` / `xpcall`+`debug.traceback`, as sketched in the plan:

	  Fallback(base, onError)  -> function(...) -- pcall(base, ...); on error onError(err)
	  Traceback(base, onError) -> function(...) -- xpcall; on error onError(err, trace)

	`err` is `any` - Luau `error()` throws arbitrary values and this layer does
	NOT massage them (no string assumption, no prefix stripping; `err: any`
	must be documented). `trace` is always a string for Traceback
	(`debug.traceback(nil, 2)` taken inside the xpcall handler, i.e. at the
	throw site, measured).

	Known gap (backlog): a partial tree built before the throw is not
	reclaimed (instances made so far hold themselves through gcconn). Nothing
	here hides that.

	Dependency-free leaf - shared across quad instances like `Ref`.
	Ref: fallback-plan.md (mechanism sketch, err: any, unresolved partial tree), audit fallback-xpcall-verification.md
]]

local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")

local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local function checkArgs(name: string, base: any, onError: any)
	if type(base) ~= "function" then
		Err.errorBeforeNearest(`Quad0099 {name}: base must be a function (got {typeof(base)})`, SURFACE)
	end
	if type(onError) ~= "function" then
		Err.errorBeforeNearest(`Quad0100 {name}: onError must be a function (got {typeof(onError)})`, SURFACE)
	end
end

local function Fallback(base: any, onError: any): any
	checkArgs("Fallback", base, onError)
	return function(...: any): any
		local ok, resultOrErr = pcall(base, ...)
		if ok then
			return resultOrErr
		end
		return onError(resultOrErr)
	end
end

local function Traceback(base: any, onError: any): any
	checkArgs("Traceback", base, onError)
	return function(...: any): any
		local trace: string? = nil
		local ok, resultOrErr = xpcall(base, function(err: any): any
			trace = debug.traceback(nil, 2)
			return err
		end, ...)
		if ok then
			return resultOrErr
		end
		return onError(resultOrErr, trace :: string)
	end
end

-- Tag as public surface functions so their errors blame the caller
-- Ref: H-231
Err.setFuncLevel(SURFACE, Fallback, Traceback)

return { Fallback = Fallback, Traceback = Traceback }
