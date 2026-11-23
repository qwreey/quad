--!strict
-- Item 3 controls (StateData<T> uses) against the INSTALLED quad-types. SHOW = recorded per variant.
local QT = require("../../../../../quad-types/src")
local q: QT.Quad = nil :: any
local src: QT.Source<number> = q.Source(1)
local other: QT.Source<number> = q.Source(2)

-- Compute callback parameter, unannotated (typing-limits 1 ② — the reason StateData exists)
local a1: QT.State<number> = src:Compute(function(self) return self:Get() + 1 end)
local a2 = src:Compute(function(self) return self:Get() + 1 end) -- unannotated result
src:Compute(function(self) return self:Nope() end) -- NEG unknown member on the callback parameter
src:Compute(function(self) local s: string = self:Get() return s end) -- NEG callback parameter keeps T
local a3: QT.State<string> = src:Compute(function(self) return self:Get() + 1 end) -- SHOW 1 ① leak (RHS unchecked)
src:Compute(function(self) local d = self:Depend() return 1 end) -- SHOW callback calls a full-State method
local a4: QT.State<number> = src:Compute(function(self, prev, d: QT.State<number>) return self:Get() + d:Get() end, other)
local a5: QT.State<number> = src:Compute(function(self, prev: number?) return (prev or 0) + self:Get() end)
-- kit/spec-style annotated callback parameters
local k1: QT.State<string> = src:Compute(function(self: QT.StateData<number>): string return tostring(self:Get()) end)
local k2: QT.State<string> = src:Compute(function(self: QT.State<number>): string return tostring(self:Get()) end) -- SHOW full-State annotation
local k3: QT.State<string> = src:Compute(function(self: QT.StateData<string>): string return self:Get() end) -- NEG wrong T annotation

-- Observer callback (ObserverFn targetState)
local o1 = src:Observer(function(t) local v: number = t:Get() end)
src:Observer(function(t) local v: string = t:Get() end) -- NEG
local o2 = src:Observer(function(t: QT.StateData<number>) end)
local o3 = src:Observer(function(t: QT.State<number>) end) -- SHOW full-State annotation

-- receivers (method self slots)
local d1: QT.State<number> = src:Depend(other)
local d2: QT.State<number> = d1:Depend():Gate(function(emit) return function() end end)
local d3 = d1:Observer()
local d4: QT.State<number> = q.Marker.toState(src)
local d5: QT.State<number> = d4:Compute(function(self) return self:Get() end)
src.Compute(5, function() return 1 end) -- SHOW dot-call with a wrong receiver
local function dbl<T>(s: QT.State<T>): QT.State<T> return s:Depend() end
local d6: QT.State<number> = dbl(src) -- SHOW generic T from a Source into State<T>
local d7: QT.State<number> = dbl<<number>>(src)

-- Apply with Operator factories (NumOp / Alternative)
local sum: QT.State<number> = src:Apply(q.Operator.Sum(1, other))
local sw = q.Source("x")
sw:Apply(q.Operator.Sum(1)) -- NEG NumOp factory over a State<string>
local bs = q.Source(true)
local nb: QT.State<boolean> = bs:Apply(q.Operator.Not)
local opt = q.Source(nil :: number?)
local alt: QT.State<number> = opt:Apply(q.Operator.Alternative(0))
local alt2: QT.State<number> = opt:Apply(q.Operator.Alternative(other))
local alt3 = opt:Apply(q.Operator.Alternative("x")) -- SHOW default of another type
local cl: QT.State<number> = src:Apply(q.Operator.Clamp(0, other))
local ff: QT.State<number> = src:Apply(function(st: QT.State<number>): QT.State<number> return st:Depend() end)
local ff2: number = src:Apply(function(st: QT.StateData<number>): number return st:Get() end)
