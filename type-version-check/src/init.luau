--!strict
--[[
	Compile-time version pattern matching - a general utility with no dependency on `quad`.

	It lives in the quad workspace for now but is meant to move to its own repository, so this file never mixes in
	quad-only names or types. quad-types' `CheckedQuad<T, Pattern>` is just one consumer built on top of it.
	Ref: 2026-08-19 HUMAN_TODO.md

	**Pattern grammar**:
	1. **Split on `|` first** - alternatives (OR); passing any one passes. For consumers compatible with several
	   majors: `"3.2^.0^|4.0^.0^"` (3.x from 3.2.0, or any 4.x). `|` comes first because placing it later would
	   leave unclear which major the `0^` of `3|4.0^.0^` applies to. Without `|` there is one alternative, so every
	   older pattern is still valid.
	2. Each alternative (and the actual version) splits as SemVer 2.0.0 `<core>[-<prerelease>][+<build>]`: **cut the
	   build (after `+`) off first** (always ignored on both sides; the `-` in `3.0.0+build-7` is not a prerelease
	   separator), then split what is left **at the first `-` only** (a `-` inside a prerelease identifier is part of
	   the string - `rc-1`). No tail is `nil`; an empty tail (`"3.0.0-"`) is `""`.
	3. **Both sides must agree on whether there is a prerelease tail** - a pattern without one (including
	   `"3.*.*"`) does not accept rc builds, and a pattern with one does not accept releases. Prereleases and
	   releases do not mix: the tool treats beta and rc alike, and whether to accept them is the pattern writer's
	   call. A consumer that also wants rcs adds an alternative with a tail (`"3.3.0|3.3.0-rc.1^"`).
	4. Core and prerelease are each split on `.` and judged **separately** (a different number of places is a
	   mismatch). Per place:
	   - `"*"` - anything passes
	   - `"N^"` - a number of at least N. **Lexicographic floor**: when the place is **greater** than N, the rest
	     of that section (core or prerelease) is not looked at and it passes; when equal, go on to the next place
	     (`"3.3^.4^"` accepts 3.4.0). Has no effect on a non-numeric place.
	   - anything else - exactly the same string (letter places of a prerelease such as `rc`/`beta` fall here - no
	     ordering between them)
	   Passing the floor in the core does not skip the prerelease: whoever writes an rc pattern is taken to know the
	   core is a fixed version. So `"3.3^.0^-rc.1^"` does not accept `3.4.0-rc.0` (split ranges with `|`).
	Ref: 2026-09-15 (grammar redefined), 2026-09-10 (rule 3 narrowed the old rule that ignored the actual tail when
	the pattern had none)

	Examples: `"3.*.*"` (releases of major 3), `"3.2^.0^"` (3.2.0 or later within major 3), `"3.2^.0^|4.0^.0^"`
	(two majors), `"3.3.0-rc.2"` (that rc only), `"3.3.0-rc.1^"` (rcs of 3.3.0 from rc.1), `"0.0.0"` (exact match).
	Broken input (`""`, `"-"`, an empty alternative) has no special guard: the place count or tail check fails and
	it falls to false on its own.

	**The judging logic is written out again inside the `type function` below (a duplicate) - a measured
	constraint**: a `type function` cannot reference a local function in the file's outer scope (compilation fails
	with `Type function cannot reference outer local 'X'`). So the runtime utility and the `type function` body
	must be physically separate functions even though the logic is the same. Fix one and fix the other too (and
	the Python port in `scripts/check-version.py`).
]]

-- `<core>[-<prerelease>][+<build>]`: cut the build off **first**, then everything after the first `-` of what is
-- left is the prerelease. No tail is nil, not an empty string (`"3.0.0-"` stays "has an empty prerelease").
local function splitTail(version: string): (string, string?)
	local core = version
	local plusIndex = string.find(core, "+", 1, true)
	if plusIndex ~= nil then
		core = string.sub(core, 1, plusIndex - 1)
	end
	local dashIndex = string.find(core, "-", 1, true)
	if dashIndex ~= nil then
		return string.sub(core, 1, dashIndex - 1), string.sub(core, dashIndex + 1)
	end
	return core, nil
end

-- Judge the `.` places of one section (core or prerelease): `*` / lexicographic `N^` / exact match
local function matchesPlaces(actual: string, pattern: string): boolean
	local actualParts = string.split(actual, ".")
	local patternParts = string.split(pattern, ".")
	if #actualParts ~= #patternParts then
		return false
	end
	for i, patternPart in patternParts do
		local actualPart = actualParts[i]
		if patternPart == "*" then
			continue
		end
		if string.sub(patternPart, -1) == "^" then
			local minValue = tonumber(string.sub(patternPart, 1, -2))
			local actualNumber = tonumber(actualPart)
			if minValue == nil or actualNumber == nil or actualNumber < minValue then
				return false
			end
			if actualNumber > minValue then
				return true -- lexicographic floor: the rest of this section is ignored
			end
		elseif actualPart ~= patternPart then
			return false
		end
	end
	return true
end

local function matchesAlternative(actual: string, pattern: string): boolean
	local actualCore, actualPrerelease = splitTail(actual)
	local patternCore, patternPrerelease = splitTail(pattern)
	if (actualPrerelease == nil) ~= (patternPrerelease == nil) then
		return false -- prerelease and release never mix
	end
	if not matchesPlaces(actualCore, patternCore) then
		return false
	end
	if patternPrerelease ~= nil and actualPrerelease ~= nil then
		return matchesPlaces(actualPrerelease, patternPrerelease)
	end
	return true
end

local function matchesPattern(actual: string, pattern: string): boolean
	for _, alternative in string.split(pattern, "|") do
		if matchesAlternative(actual, alternative) then
			return true
		end
	end
	return false
end

--[[
	`CheckVersion<Actual, Pattern>` - both `Actual` and `Pattern` must be string literal (singleton) types. The
	rules are exactly the "Pattern grammar" above. On a match it returns a trivial `true` only; on a mismatch it
	prints a readable message and returns `types.never`. It does not use `error()`: luau-lsp 1.70.1 and Studio do
	show an `error()` message, but as two diagnostics ("type function errored at runtime" plus the `never`
	reduction), while `print` + `never` gives one clean line.

	**The value this type function returns never holds the original type** - it returns neither `Actual`/`Pattern`
	nor a rebuild of them, only a trivial `true`. Consumers expose the result only in a separate field that never
	mixes with the original: a generic self method (`AddPlugin<Self, P>` style) called later on a value that went
	through a `type function` was measured to break silently. See quad-types' `CheckedQuad<T, Pattern>` for an
	example.
	Ref: typing-limits 6, quad-types-plan.md, 2026-11-19 typing-limits 0 (error() correction)
]]
-- selene: allow(undefined_variable) - `types` is a special global injected only inside a `type function` block
-- (a false positive for the same reason as in quad-types/src/init.luau).
export type function CheckVersion(actual: type, pattern: type): type
	-- Probe with `tag` + `:value()`, not `pcall`: luau-lsp 1.69.0 had no `pcall` in type functions (it reported
	-- `Unknown global 'pcall'` and skipped this function, so a wrong pattern produced no diagnostic). 1.70.1 and
	-- current Studio do have it; the tag probe stays because it works on both.
	-- Ref: 2026-11-19 typing-limits 8.18
	local actualValue = if actual.tag == "singleton" then actual:value() else nil
	if type(actualValue) ~= "string" then
		print("type-version-check: expected a string literal type for the actual version")
		return types.never
	end

	local patternValue = if pattern.tag == "singleton" then pattern:value() else nil
	if type(patternValue) ~= "string" then
		print("type-version-check: expected a string literal type for the version pattern")
		return types.never
	end

	-- Same logic as splitTail/matchesPlaces/matchesAlternative/matchesPattern above: copied because a type
	-- function cannot call the outer functions (see the header).
	local function splitTail(version: string): (string, string?)
		local core = version
		local plusIndex = string.find(core, "+", 1, true)
		if plusIndex ~= nil then
			core = string.sub(core, 1, plusIndex - 1)
		end
		local dashIndex = string.find(core, "-", 1, true)
		if dashIndex ~= nil then
			return string.sub(core, 1, dashIndex - 1), string.sub(core, dashIndex + 1)
		end
		return core, nil
	end

	local function matchesPlaces(actualStr: string, patternStr: string): boolean
		local actualParts = string.split(actualStr, ".")
		local patternParts = string.split(patternStr, ".")
		if #actualParts ~= #patternParts then
			return false
		end
		for i, patternPart in patternParts do
			local actualPart = actualParts[i]
			if patternPart == "*" then
				continue
			end
			if string.sub(patternPart, -1) == "^" then
				local minValue = tonumber(string.sub(patternPart, 1, -2))
				local actualNumber = tonumber(actualPart)
				if minValue == nil or actualNumber == nil or actualNumber < minValue then
					return false
				end
				if actualNumber > minValue then
					return true
				end
			elseif actualPart ~= patternPart then
				return false
			end
		end
		return true
	end

	local function matchesAlternative(actualStr: string, patternStr: string): boolean
		local actualCore, actualPrerelease = splitTail(actualStr)
		local patternCore, patternPrerelease = splitTail(patternStr)
		if (actualPrerelease == nil) ~= (patternPrerelease == nil) then
			return false
		end
		if not matchesPlaces(actualCore, patternCore) then
			return false
		end
		if patternPrerelease ~= nil and actualPrerelease ~= nil then
			return matchesPlaces(actualPrerelease, patternPrerelease)
		end
		return true
	end

	local matched = false
	for _, alternative in string.split(patternValue :: string, "|") do
		if matchesAlternative(actualValue :: string, alternative) then
			matched = true
			break
		end
	end

	if not matched then
		print(`type-version-check: version "{actualValue}" does not match pattern "{patternValue}"`)
		return types.never
	end

	return types.singleton(true)
end

-- Priming: an exported type function that its own module never instantiates is not
-- exported when `LuauDoNotExportBrokenTypeFunction` is on (luau-lsp `analyze` enables every FFlag by
-- default; the flag is off in Luau's defaults and in Roblox's synced values today, so editors were
-- fine - but it may ship). One instantiation here opens the function for consumers with any
-- arguments. Not exported on purpose - a local alias primes just as well (measured), and an
-- exported one would become a public name.
-- Ref: 2026-09-16 typing-limits 8.18 (correction), 8.22
type _Prime = CheckVersion<"0.0.0", "0.*.*">

return {
	matchesPattern = matchesPattern,
}
