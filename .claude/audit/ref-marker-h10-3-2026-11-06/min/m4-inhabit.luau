--!strict
-- Is function∩table itself uninhabited (never) to the solver, or only once intersected with itself?
type Tag = { n: number }
type Inter = ((...string) -> Tag) & { Merged: (...Tag) -> Tag }
type GenInter = { Merged: (...Tag) -> Tag } & (<T>(T) -> T)
local function mkC(): Inter return nil :: any end
local function mkG(): GenInter return nil :: any end
local _a: string = mkC() -- line 8: single Inter into string
local _b: string = mkC()("x") -- line 9: call result checked?
local _c = mkC()(123) -- line 10: call arg checked?
local _d: string = mkG()(1) -- line 11: generic call result T=number into string
local function mkCC(): Inter & Inter return nil :: any end
local _e: string = mkCC() -- line 13: Inter & Inter
local function mkGG(): GenInter & GenInter return nil :: any end
local _f: string = mkGG() -- line 15
-- record holding the callable, intersected with itself (what `a == b` builds)
type QI = { Tag: Inter, x: number }
local function mkQQ(): QI & QI return nil :: any end
local _g: string = mkQQ().x -- line 19: x through QI & QI
local _h: string = mkQQ().Tag -- line 20
