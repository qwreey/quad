--!strict
local Quad = require("../quad-base/src")
local QuadTypes = require("../quad-base/luau_packages/quad_types")
type SourceMarker<T> = QuadTypes.SourceMarker<T>
type StateMarker<T> = QuadTypes.StateMarker<T>
local q = Quad.NewModule()

-- L10 SourceMarker invariance: narrower Source into wider marker -> expect NEG
local a1: SourceMarker<number?> = q.Source(5)
-- L12 enum narrower -> expect NEG
local a2: SourceMarker<EnumItem> = (nil :: any) :: QuadTypes.Source<Enum.EasingStyle>
-- L14 exact -> OK
local a3: SourceMarker<number> = q.Source(5)
-- L16 optional slot narrower -> expect NEG
local a4: { read V: SourceMarker<number?>? } = { V = (nil :: any) :: QuadTypes.Source<number> }
-- L18 a Source into StateMarker wider -> OK (covariant)
local a5: StateMarker<number?> = q.Source(5)
-- L20 a plain table into SourceMarker -> NEG
local a6: SourceMarker<number> = {}
-- L22 Debounce handle: Ref<nil> -> expect NEG
local d1 = q.Debounce { Time = 1, Handle = q.Ref(nil) }
-- L24 Debounce handle correct -> OK
local d2 = q.Debounce { Time = 1, Handle = q.Ref<<QuadTypes.GateHandle?>>(nil) }
-- L26 RefOut view callback narrower fn -> expect NEG
local gref = q.Ref<<number?>>(nil)
local out: QuadTypes.RefOut<(number | string)?> = q.Marker.toRefOut(gref)
out:Callback(function(v: number?) end)
-- L30 RefIn view Set wrong type -> expect NEG
local inv: QuadTypes.RefIn<number> = q.Marker.toRefIn(gref)
inv:Set("x")
-- L33 RefOut view Set must not exist -> expect NEG
out:Set(1)
-- L35 toState of a plain number -> expect NEG
local s1 = q.Marker.toState(5)
-- L37 toRefOut of a Source -> expect NEG
local s2 = q.Marker.toRefOut(q.Source(1))
-- L39 SourceMarker given a Source<T> of union exactly -> OK
local a7: SourceMarker<number?> = q.Source<<number?>>(5)
-- L41 Store field? NumArg with a Source<number> -> OK
local o1 = q.Source(1):Apply(q.Operator.Add(q.Source(2)))
-- L43 NumArg with a Source<string> -> expect NEG
local o2 = q.Source(1):Apply(q.Operator.Add(q.Source("x")))
-- L45 toSource result usable
local m: SourceMarker<number> = q.Source(3)
local back = q.Marker.toSource(m)
back:Set(4)
back:Set("x") -- L48 expect NEG
return {}
