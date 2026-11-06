--!strict
-- The kit-gate flavor: a generic method `<Self, T>(self: Self, build: (Self) -> T) -> T` (q:GetOrCreate) called on a value
-- whose type is a table intersection (Quad & RobloxExtension) holding a function∩table field.
type Tag = { n: number }
type Inter = ((...string) -> Tag) & { Merged: (...Tag) -> Tag }
type Smt = setmetatable<{ Merged: (...Tag) -> Tag }, { __call: (self: any, ...string) -> Tag }>
type GenInter = { Merged: (...Tag) -> Tag } & (<T>(T) -> T)

type AI = { Tag: Inter, x: number, Get: <Self, T>(self: Self, build: (Self) -> T) -> T }
type AS = { Tag: Smt, x: number, Get: <Self, T>(self: Self, build: (Self) -> T) -> T }
type AG = { Tag: GenInter, x: number, Get: <Self, T>(self: Self, build: (Self) -> T) -> T }
type B = { y: number }

type QI = AI & B
type QS = AS & B
type QG = AG & B

local function buildI(q: QI) return q.y end
local function buildS(q: QS) return q.y end
local function buildG(q: QG) return q.y end
local function buildA(q: AI) return q.x end

local qi: QI = nil :: any
local qs: QS = nil :: any
local qg: QG = nil :: any
local ai: AI = nil :: any
local _1 = qi:Get(buildI) -- line 27: intersection field, table intersection receiver
local _2 = qs:Get(buildS) -- line 28: setmetatable field
local _3 = qg:Get(buildG) -- line 29: generic-call intersection field
local _4 = ai:Get(buildA) -- line 30: intersection field, plain table receiver (no & B)

-- the subtyping question underneath: is QI a subtype of itself?
local function takesQI(_q: QI) end
takesQI(qi) -- line 34
local function takesAI(_q: AI) end
takesAI(ai) -- line 36
local _5: QI = qi -- line 37

local _neg: string = 1 -- line 39: negative control
