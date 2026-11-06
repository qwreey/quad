--!strict
-- H10-3 minimal: a table type with a function∩table field; `a == b` refinement in an `and`, then index `a`.
type Tag = { n: number }
type Inter = ((...string) -> Tag) & { Merged: (...Tag) -> Tag }
type Smt = setmetatable<{ Merged: (...Tag) -> Tag }, { __call: (self: any, ...string) -> Tag }>
type GenInter = { Merged: (...Tag) -> Tag } & (<T>(T) -> T)

type QI = { Tag: Inter, x: number }
type QS = { Tag: Smt, x: number }
type QG = { Tag: GenInter, x: number }
type QF = { Tag: (...string) -> Tag, x: number } -- plain function field (control)

local ai: QI = (nil :: any)
local bi: QI = (nil :: any)
if ai == bi and ai.x == 1 then end -- line 15: intersection field

local as: QS = (nil :: any)
local bs: QS = (nil :: any)
if as == bs and as.x == 1 then end -- line 19: setmetatable field

local ag: QG = (nil :: any)
local bg: QG = (nil :: any)
if ag == bg and ag.x == 1 then end -- line 23: generic-call intersection field

local af: QF = (nil :: any)
local bf: QF = (nil :: any)
if af == bf and af.x == 1 then end -- line 27: plain function field

-- the callable itself compared
local ci: Inter = (nil :: any)
local di: Inter = (nil :: any)
if ci == di and ci.Merged() then end -- line 32

local _neg: string = 1 -- line 34: negative control, must error
