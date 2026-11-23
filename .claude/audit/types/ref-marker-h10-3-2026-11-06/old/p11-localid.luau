local QuadTypes = require("../luau_packages/quad_types")
local function id<T>(v: T): T return v end
local q = id((nil :: any) :: QuadTypes.Quad)
local again = id(q)
assert(again == q and q.bindLifetime == nil)
local _neg: string = 1
