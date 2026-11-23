--!strict
-- What does the `==` refinement turn the local into? Each `_r: string = x` line makes the solver print the type.
type Tag = { n: number }
type Inter = ((...string) -> Tag) & { Merged: (...Tag) -> Tag }
type QI = { Tag: Inter, x: number }
type QF = { Tag: (...string) -> Tag, x: number }

local function mkI(): QI return nil :: any end
local function mkF(): QF return nil :: any end

local ai, bi = mkI(), mkI()
if ai == bi then local _r: string = ai end -- line 12: refined type of a QI local

local af, bf = mkF(), mkF()
if af == bf then local _r: string = af end -- line 15: control

-- the refinement alone, spelled as a type: QI & QI and the field intersection Inter & Inter
type II = QI & QI
local function mkII(): II return nil :: any end
local _r2: string = mkII() -- line 20
local function mkInterInter(): Inter & Inter return nil :: any end
local _r3: string = mkInterInter() -- line 22
local function mkInterQ(): QI & { x: number } return nil :: any end
local _r4: string = mkInterQ().x -- line 24
local function mkQOpt(): QI & (QI?) return nil :: any end
local _r5: string = mkQOpt() -- line 26
