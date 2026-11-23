--!strict
-- Item 5 controls against the INSTALLED quad-types. SHOW = recorded per variant (assignment lines must error under
-- the read variants and are expected to pass under baseline); unmarked = must pass; N-E-G marker = must error.
local QT = require("../../../../../quad-types/src")
local q: QT.Quad = nil :: any
local function f(...: any): any return nil end

-- (a) assignment to a method field
local ref: QT.Ref<number?> = q.Ref(nil :: number?)
ref.Callback = f -- SHOW assign <Self> generic method
local src: QT.Source<number> = q.Source(1)
src.Set = f -- SHOW assign Source method (outer intersection piece)
src.Compute = f -- SHOW assign State method (inner intersection piece)
src.Get = f -- SHOW assign StateData method (innermost piece)
local b: QT.Blocker = q.Blocker()
b.On = f -- SHOW
local sl: QT.Slot<Instance> = q.Slot() :: QT.Slot<Instance>
sl.Add = f -- SHOW
local tag: QT.Tag = q.Tag("a")
tag.Added = f -- SHOW setmetatable type
q.RunInit = f -- SHOW Quad method
q.Source = f -- SHOW Quad constructor field (v5b only)
q.isState = f -- SHOW Quad predicate field (v5b only)

-- (c) interactions that must keep working
local r1: QT.Ref<number?> = ref:Set(1):Callback(function(v) end):Wait()
local pre: QT.PreRef<number?> = q.PreRef(nil :: number?)
local r2: QT.PreRef<number?> = pre:Callback(function(v) end) -- <Self> keeps the PreRef brand
local r3: QT.Ref<number?> = pre
local r4: QT.PreRef<number?> = ref -- NEG a plain Ref is not a PreRef
local r5: QT.RefOutMarker<number?> = ref
local r6: QT.RefOut<number?> = q.Marker.toRefOut(ref)
local st: QT.State<number> = src
local s1: QT.State<string> = src:Compute(function(self) return tostring(self:Get()) end)
local s2: QT.Source<number> = src:Set(2):Emit()
local s3: QT.State<string> = src -- NEG
local function takeState(x: QT.State<number>) end
takeState(src)
takeState(q.Source("x")) -- NEG
local function takeData(x: QT.StateData<number>) end
takeData(src)
local g: QT.State<number> = src:Apply(b)
local t1: QT.Tag = tag:Added("x")
for n, _ in tag do
	local s: string = n
end
local t2: QT.Tag = q.Tag.Merged(tag, tag)
local c: QT.Context = q.Context()
local p = q.Context.Provider() :: QT.Provider<number>
local c1: number = c:Set(p, 1):Get(p)
local m: QT.Modifier = q.Raw.Modifier({ X = 1 })
local m1 = m:Peek<<number>>("X")
local qp = q:AddPlugin(function(qq) return { Extra = 1 } end)
local e1: number = qp.Extra
local qp2 = qp:GetOrCreate("k", function(qq) return 5 end)
local e2: number = qp2
local mk: QT.QuadMarker = q
local nm: QT.Quad = q.NewModule()
local u: QT.Quad = q -- the full module type into itself
local userObj = { Set = function(self: any, v: number) return self end }
local plain: { Set: (any, number) -> any } = src -- SHOW a read-write field slot fed from a value whose field is read
local plainR: { read Set: (any, number) -> any } = src
