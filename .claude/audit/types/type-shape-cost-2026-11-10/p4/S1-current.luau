--!strict
type StateData<T> = { read __quadState: true, read __quadStateValue: T, Get: (self: StateData<T>) -> T }
type State<T> = StateData<T> & {
	Compute: <U>(self: StateData<T>, fn: (self: StateData<T>, previous: U?, ...any) -> U, ...any) -> State<U>,
	Depend: (self: StateData<T>, ...any) -> State<T>,
	Apply: (<U>(self: StateData<T>, factory: (State<T>) -> U) -> U) & ((self: StateData<T>, factory: { read __apply: any }) -> any),
}
type Source<T> = State<T> & { Set: (self: Source<T>, v: T) -> Source<T> }
local src: Source<number> = nil :: any
local s: State<number> = src

-- annotated factory: result type is the factory's return
local a1: string = s:Apply(function(x: State<number>): string return tostring(x:Get()) end)
local a2: number = s:Apply(function(x: State<number>): string return "" end) -- NEG result must stay string
s:Apply(function(x: State<string>): string return x:Get() end) -- NEG factory for another T
-- unannotated factory: is the parameter inferred, and is the result checked?
local u1 = s:Apply(function(x) return x:Get() + 1 end) -- SHOW unannotated factory
local u2: string = u1 -- SHOW result of unannotated factory (should be number -> error)
s:Apply(function(x) return x:Nope() end) -- SHOW unannotated, unknown member
-- factory that calls a State method on its parameter
local c1 = s:Apply(function(x) return x:Compute(function(y) return y:Get() * 2 end) end) -- SHOW
local c2: State<number> = s:Apply(function(x: State<number>): State<number> return x:Depend() end)
local c3: State<string> = s:Apply(function(x: State<number>): State<number> return x:Depend() end) -- NEG
-- a Source receiver
local d1: number = src:Apply(function(x: State<number>): number return x:Get() end)
-- named reusable factory (operator-plan style)
local function double(x: State<number>): State<number>
	return x:Compute(function(y) return y:Get() * 2 end)
end
local n1: State<number> = s:Apply(double)
local n2: State<string> = s:Apply(double) -- NEG
local function strf(x: State<string>): number return 1 end
s:Apply(strf) -- NEG factory over State<string>
-- reference row: Compute's own -> State<U> leak (typing-limits 1) on this luau-lsp
local k1 = s:Compute(function(y) return tostring(y:Get()) end)
local k2: number = k1:Get() -- SHOW §1 says this leaks silently
