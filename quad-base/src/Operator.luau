--!strict
--[[
	Operator - named combinators over `:Compute`, applied with `state:Apply`
	(scope: arithmetic, bitwise, unary `Not`, plus the strong-precedent
	`Min`/`Max`/`Clamp` and nil-coalescing `Alternative`. NOT included on purpose:
	`And`/`Or` (combining them clashes with the reason to write if/else), comparisons
	(`Eq`/`Lt`/... - meaningless without a branch to feed; an `IfElse` is an open
	item), `Sub`/`Div`/`Xor` (no precedent as named combinators)).

	Every entry is `factory(self) -> State<U>`; N-ary ones curry:
	  reduceMotion:Apply(Operator.Not)
	  price:Apply(Operator.Sum(tax, shipping))     -- self + deps
	  value:Apply(Operator.Clamp(0, max))          -- args may be plain numbers or State<number>
	  maybe:Apply(Operator.Alternative(default))   -- nil -> default (plain or State)
	The factory captures its State deps and passes them to `self:Compute` itself
	- that is the whole reason for `:Apply` over `:Compute` (a reusable name can
	never drift from its deps). Plain (non-State) arguments are captured as
	constants. Dependency-free leaf, shared across quad instances.
	Ref: 2026-09-08 operator-plan.md (mechanism, why :Apply, scope)
]]

local Brand = require("./Brand")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")

local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE
local isState = Brand.isState

-- args: numbers or States. Returns the State deps (for Compute) and a reader
-- that yields each arg's current value given the handles Compute passes.
local function splitArgs(name: string, args: { any }, n: number, kind: string): ({ any }, (...any) -> { any })
	local deps = {}
	local isDep = {}
	for i = 1, n do -- `n` from select("#") - a nil argument must error, not vanish and shift the rest
		local a = args[i]
		if a == nil then
			Err.errorBeforeNearest(`Quad0118 Operator.{name}: argument #{i} is nil`, SURFACE)
		end
		if isState(a) then
			deps[#deps + 1] = a
			isDep[i] = true
		elseif type(a) ~= kind then
			Err.errorBeforeNearest(
				`Quad0119 Operator.{name}: argument #{i} must be a {kind} or a State<{kind}> (got {typeof(a)})`,
				SURFACE
			)
		end
	end
	local function read(...: any): { any }
		local handles = { ... }
		local out = table.create(n)
		local d = 0
		for i = 1, n do
			if isDep[i] then
				d += 1
				local v = handles[d]:Get()
				-- The factory checks each ARGUMENT for nil, but a State whose CURRENT VALUE is nil
				-- (fresh `store:Of`, `Indexed` miss, `Source<number?>`) would leave a hole here that
				-- `fold`'s generalized `for` skips - `Sum(price, nil, ship)` would quietly return
				-- `price + ship` while `Clamp`/`Shl` die with a raw VM error. Outermost blame:
				-- this runs inside Compute, so the user's `:Get()`/`:Set` line is the frame that matters.
				-- Ref: H-1 H-199 round10
				if v == nil then
					Err.errorBefore(
						`Quad0120 Operator.{name}: argument #{i} is a State whose current value is nil`,
						SURFACE
					)
				elseif type(v) ~= kind then
					Err.errorBefore(
						`Quad0121 Operator.{name}: argument #{i} is a State whose current value must be a {kind} (got {typeof(
							v
						)})`,
						SURFACE
					)
				end
				out[i] = v
			else
				out[i] = args[i]
			end
		end
		return out
	end
	return deps, read
end

-- every operator reads the target's value inside Compute - the check lives here so
-- fold/unary/withArg/Clamp share it (outermost blame: the user's :Get/:Set line)
-- Ref: H-535 round10
local function checkTarget(name: string, v: any, kind: string)
	if type(v) ~= kind then
		Err.errorBefore(
			`Quad0122 Operator.{name}: the Apply target's current value must be a {kind} (got {typeof(v)})`,
			SURFACE
		)
	end
	return v
end

local function checkSelf(name: string, self: any)
	if not isState(self) then
		Err.errorBeforeNearest(`Quad0018 Operator.{name}: Apply target must be a State (got {typeof(self)})`, SURFACE) -- error-code: shared
	end
end

-- N-ary numeric fold: self first, then the args in order.
-- `normalize`: the bitwise folds start from the target, so with NO arguments `Band()` would return
-- it untouched (-1 -> -1) while one argument and `Bnot` give the `bit32` result (-1 -> 4294967295);
-- normalizing the start makes zero arguments agree
-- Ref: 2026-09-30 Q141 1) round13
local function fold(
	name: string,
	op: (number, number) -> number,
	normalize: ((number) -> number)?
): (...any) -> (any) -> any
	return function(...: any)
		local deps, read = splitArgs(name, { ... }, select("#", ...), "number")
		return function(self: any): any
			checkSelf(name, self)
			return self:Compute(function(h: any, _prev: any, ...: any)
				local acc = checkTarget(name, h:Get(), "number")
				if normalize then
					acc = normalize(acc)
				end
				for _, v in read(...) do
					acc = op(acc, v)
				end
				return acc
			end, table.unpack(deps))
		end
	end
end

-- unary: self only
local function unary(name: string, op: (any) -> any): (any) -> any
	return function(self: any): any
		checkSelf(name, self)
		return self:Compute(function(h: any)
			return op(h:Get())
		end)
	end
end

-- unary with one numeric argument (shift amounts): `Shl(n)`
-- Fixed-arity factories (`Clamp`, `Shl`, `Shr`) ignore extra arguments, as Lua functions do - strict
-- catches them. `Quad0261` (a run-time rejection of extra arguments) is a retired id.
-- Ref: 2026-10-01 Q141 2) round13
local function withArg(name: string, op: (number, number) -> number): (any) -> (any) -> any
	return function(n: any)
		local deps, read = splitArgs(name, { n }, 1, "number")
		return function(self: any): any
			checkSelf(name, self)
			return self:Compute(function(h: any, _prev: any, ...: any)
				return op(checkTarget(name, h:Get(), "number"), read(...)[1])
			end, table.unpack(deps))
		end
	end
end

local Operator = {
	-- logic (unary only - see header)
	Not = unary("Not", function(v: any): boolean
		return not v
	end),
	-- arithmetic
	Sum = fold("Sum", function(a, b)
		return a + b
	end),
	Product = fold("Product", function(a, b)
		return a * b
	end),
	Min = fold("Min", math.min),
	Max = fold("Max", math.max),
	-- bitwise (Luau has no operators -`bit32`)
	Band = fold("Band", bit32.band, bit32.band),
	Bor = fold("Bor", bit32.bor, bit32.bor),
	Bxor = fold("Bxor", bit32.bxor, bit32.bxor),
	Bnot = unary("Bnot", function(v: any): number
		return bit32.bnot(checkTarget("Bnot", v, "number"))
	end),
	Shl = withArg("Shl", bit32.lshift),
	Shr = withArg("Shr", bit32.rshift),
}

-- Clamp(lo, hi): both may be numbers or States
function Operator.Clamp(lo: any, hi: any): (any) -> any
	local deps, read = splitArgs("Clamp", { lo, hi }, 2, "number")
	return function(self: any): any
		checkSelf("Clamp", self)
		return self:Compute(function(h: any, _prev: any, ...: any)
			local r = read(...)
			if r[1] ~= r[1] or r[2] ~= r[2] or r[1] > r[2] then -- NaN too: `>` is false on NaN and math.clamp would raise with this file's blame
				-- `math.clamp` raises its own "max must be greater than or equal to min" blaming
				-- this file - reactive bounds crossing for a frame is ordinary
				-- Ref: H-553 round11 (probe C'' 2)
				Err.errorBefore(
					`Quad0124 Operator.Clamp: min must be <= max and neither NaN (got min {r[1]}, max {r[2]})`,
					SURFACE
				)
			end
			return math.clamp(checkTarget("Clamp", h:Get(), "number"), r[1], r[2])
		end, table.unpack(deps))
	end
end

-- Indexed<<V>>(key): reactive field read -`theme:Apply(Operator.Indexed<<string>>("Primary"))`.
-- The VALUE type is given explicitly (the type of the indexed result goes in the type argument) -
-- inference from the key is out of reach for now; revisit when unannotated inference works.
-- Runtime is `h:Get()[key]`; a non-table value is the user's error (raised at emit depth -> outermost).
-- Ref: 2026-09-08 typing-limits 8.15
function Operator.Indexed(key: any): (any) -> any
	if key == nil then
		Err.errorBeforeNearest("Quad0125 Operator.Indexed: key must not be nil", SURFACE)
	end
	if isState(key) then
		-- every sibling takes `T | State<T>`, so a State key is a natural guess - it would
		-- silently read `t[<State object>]` (always nil) forever
		-- Ref: H-553 round11 (probe C'' 5)
		Err.errorBeforeNearest(
			"Quad0126 Operator.Indexed: key must be a plain value, not a State (the key is not reactive)",
			SURFACE
		)
	end
	return function(self: any): any
		checkSelf("Indexed", self)
		return self:Compute(function(h: any)
			local t = h:Get()
			if type(t) ~= "table" then
				Err.errorBefore(
					`Quad0127 Operator.Indexed: value is not a table (got {typeof(t)}) - cannot read [{tostring(key)}]`,
					SURFACE
				)
			end
			return t[key]
		end)
	end
end

-- Alternative(default): nil-coalescing -`State<T?>` -> `State<T>`; default may be a State
function Operator.Alternative(default: any): (any) -> any
	if default == nil then
		Err.errorBeforeNearest("Quad0128 Operator.Alternative: default must not be nil", SURFACE)
	end
	local deps = if isState(default) then { default } else {}
	return function(self: any): any
		checkSelf("Alternative", self)
		return self:Compute(function(h: any, _prev: any, d: any)
			local v = h:Get()
			if v ~= nil then
				return v
			end
			if d ~= nil then
				local dv = d:Get()
				if dv == nil then -- a plain nil default is refused at the factory; a State default whose value is nil gets here
					Err.errorBefore("Quad0129 Operator.Alternative: the default State's current value is nil", SURFACE)
				end
				return dv
			end
			return default
		end, table.unpack(deps))
	end
end

-- The curried entries (`Sum`...`Clamp`, `Alternative`) tag the OUTER call - their inner `factory(self)` runs
-- inside `State.Apply`, itself tagged; the unary entries (`Not`/`Bnot`) ARE the factory, so the tag lands on
-- the factory itself (a direct `Operator.Not(x)` call blames the caller)
-- Ref: H-231
Err.setFuncLevel(
	SURFACE,
	Operator.Not,
	Operator.Sum,
	Operator.Product,
	Operator.Min,
	Operator.Max,
	Operator.Band,
	Operator.Bor,
	Operator.Bxor,
	Operator.Bnot,
	Operator.Shl,
	Operator.Shr,
	Operator.Clamp,
	Operator.Indexed,
	Operator.Alternative
)

return { Operator = Operator }
