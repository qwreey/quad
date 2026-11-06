--!strict
-- H10-3 minimal, pure Luau: the locals are INFERRED from a call (not annotated). `a == b` in an `and`
-- refines `a`; indexing `a` on the right then fails when the record has a function∩table field.
type Tag = { n: number }
type Inter = ((...string) -> Tag) & { Merged: (...Tag) -> Tag }
type Smt = setmetatable<{ Merged: (...Tag) -> Tag }, { __call: (self: any, ...string) -> Tag }>
type GenInter = { Merged: (...Tag) -> Tag } & (<T>(T) -> T)

type QI = { Tag: Inter, x: number }
type QS = { Tag: Smt, x: number }
type QG = { Tag: GenInter, x: number }
type QF = { Tag: (...string) -> Tag, x: number } -- plain function field (control)

local function mkI(): QI return nil :: any end
local function mkS(): QS return nil :: any end
local function mkG(): QG return nil :: any end
local function mkF(): QF return nil :: any end

local ai, bi = mkI(), mkI()
if ai == bi and ai.x == 1 then end -- line 20: intersection field

local as, bs = mkS(), mkS()
if as == bs and as.x == 1 then end -- line 23: setmetatable field

local ag, bg = mkG(), mkG()
if ag == bg and ag.x == 1 then end -- line 26: generic-call intersection field

local af, bf = mkF(), mkF()
if af == bf and af.x == 1 then end -- line 29: plain function field

local function mkC(): Inter return nil :: any end
local ci, di = mkC(), mkC()
if ci == di and ci.Merged() then end -- line 33: the callable itself

local ai2 = mkI()
local ai3 = mkI()
if ai2 == ai3 then local _y = ai2.x end -- line 37: refined inside an if body instead of `and`

local _neg: string = 1 -- line 39: negative control, must error
