--!strict
-- Item 2 controls against the INSTALLED quad-types (whatever variant abrun/install put there).
-- N-E-G marker = must error; SHOW = record what is reported (no verdict); unmarked = must pass.
local QT = require("../../../../../quad-types/src")
local q: QT.Quad = nil :: any

-- ── Blocker ─────────────────────────────────────────────
local b: QT.Blocker = q.Blocker()
local b1: QT.Blocker = b:On():Off():OffWithoutEmit()
local b2: number = b:On() -- NEG chain result is a Blocker
local b3 = b:On():Nope() -- NEG unknown member after chain
b.On() -- SHOW dot-call, no self
b.On(5) -- SHOW dot-call, wrong self
b.On(b) -- explicit self is legal
b.Policy(5, function() return true end) -- SHOW dot-call wrong self (non-self return)
type BX = QT.Blocker & { Extra: (self: any) -> number }
local bx: BX = nil :: any
local b4: number = bx:On():Extra() -- SHOW plugin-extended chain
local b5: number = bx:Extra()
local src: QT.Source<number> = q.Source(1)
local b6: QT.State<number> = src:Apply(b) -- state:Apply(blocker) accepted

-- ── Observer / Effect ───────────────────────────────────
local o: QT.Observer = src:Observer()
local o1: QT.Observer = o:Subscribe():WeakUnsubscribe()
local o2: number = o:Subscribe() -- NEG
o.Subscribe() -- SHOW
o.Subscribe(5) -- SHOW
type OX = QT.Observer & { Extra: (self: any) -> number }
local ox: OX = nil :: any
local o3: number = ox:Subscribe():Extra() -- SHOW
local e: QT.Effect = q.Effect(function() end, src)
local e1: QT.Effect = e:Rerun():Subscribe():Unsubscribe()
local e2: QT.Observer = e:Rerun() -- NEG Effect is not an Observer
e.Rerun(5) -- SHOW
e.Rerun(o) -- SHOW an Observer passed as Effect self
local e3: QT.ObserverMarker = e -- NEG markers stay distinct
local e4: QT.Observer | QT.TagMarker = e -- SHOW 8.9-style: same-name recursive methods in a union member

-- ── TimedGate / GateHandle ──────────────────────────────
local tg: QT.TimedGate = q.Debounce({ Time = 0.3 })
tg:Flush()
tg:Cancel()
tg.Flush() -- SHOW
tg.Flush(5) -- SHOW
local tg1: QT.State<number> = src:Apply(tg)
local gh: QT.GateHandle = nil :: any
gh:Flush()
gh.Cancel(5) -- SHOW
local hr = q.Ref(nil :: QT.GateHandle?)
local tg2 = q.Debounce({ Time = 1, Handle = hr })
local tg3 = q.Debounce({ Time = 1, Handle = q.Ref(nil :: number?) }) -- NEG wrong handle box

-- ── Context ─────────────────────────────────────────────
local ctx: QT.Context = q.Context()
local pn = q.Context.Provider() :: QT.Provider<number>
local ps = q.Context.Provider() :: QT.Provider<string>
local c1: QT.Context = ctx:Set(pn, 1):Set(ps, "x")
local c2: number = ctx:Get(pn)
local c3: string = ctx:Get(pn) -- NEG
ctx:Set(pn, "x") -- NEG provider T
local c4: number? = ctx:Peek(pn)
ctx.Get(pn) -- SHOW dot-call
ctx.Set(pn, 1) -- SHOW
type CX = QT.Context & { Extra: (self: any) -> number }
local cx: CX = nil :: any
local c5: number = cx:Set(pn, 1):Extra() -- SHOW

-- ── Source<T> ───────────────────────────────────────────
local s1: QT.Source<number> = src:Set(1):SetIfChanged(2):SetAndDispose(3):Emit()
local s2: QT.Source<string> = src:Set(1) -- NEG
src:Set("x") -- NEG wrong T
local s3: QT.State<number> = src:Set(1):Depend()
local s4: QT.State<string> = src:Set(1):Compute(function(self) return tostring(self:Get()) end)
src.Set(1) -- SHOW dot-call, no self
src.Set(src, 1)
src.Set(q.Source("x"), 1) -- SHOW other-T Source as self
local derived: QT.State<number> = src:Depend()
;(derived :: any):Set(1)
local function setter<T>(s: QT.Source<T>, v: T)
	s:Set(v):Emit()
end
setter(src, 1) -- SHOW baseline: T not inferred
setter<<number>>(src, 1)
setter(src, "x") -- NEG
type SX = QT.Source<number> & { Extra: (self: any) -> number }
local sx: SX = nil :: any
local s5: number = sx:Set(1):Extra() -- SHOW
local st = q.Store({ hp = q.Source(10) })
local s6: QT.Source<number> = st.hp:Set(11)
local s7: number = st.hp:Set(11):Get()
local s8: string = st.hp:Set(11):Get() -- NEG
local s9: QT.SourceMarker<number> = src
local s10: QT.SourceMarker<string> = src -- NEG
local s11 = q.Source(5):Set(6):Set(7)
local s12: QT.Source<number> = s11

-- ── Tag / Attr ──────────────────────────────────────────
local tag: QT.Tag = q.Tag("a")
local t1: QT.Tag = tag:Added("x"):Removed("y")
local t2: boolean = tag:Contains("x", "y")
local t3: number = tag:Added("x") -- NEG
tag.Added("x") -- SHOW
tag.Contains("x") -- SHOW
local t4: boolean = tag:Apply(function(t) return t:Contains("a") end) -- SHOW unannotated factory
local t4b: boolean = tag:Apply(function(t: QT.Tag) return t:Contains("a") end)
local t5: number = tag:Apply(function(t: QT.Tag) return t:Nope() end) -- NEG factory param still typed
for name, _ in tag do
	local nm: string = name
end
local t6: QT.Tag = q.Tag(tag, "b")
type TX = QT.Tag & { Extra: (self: any) -> number }
local tx: TX = nil :: any
local t7: number = tx:Added("z"):Extra() -- SHOW
local attr: QT.Attr = q.Attr({ X = 1 })
local a1: { [string]: any } = attr:NameMap()
attr.NameMap() -- SHOW
attr.NameMap(5) -- SHOW
local a2: QT.Attr = q.Attr.Merged(attr, q.StringAttr("n", "v"))

-- ── Modifier (base, untyped) ────────────────────────────
local m: QT.Modifier = q.Raw.Modifier({ X = 1 })
local m1 = m:Peek<<number>>("X")
local m2: number = m:Peek<<number>>("X") -- NEG stored-as-is output is not a bare number
local m3: QT.Modifier = m:As<<QT.Modifier>>()
local m4 = m:Overridden({ Y = 2 })
m.Peek("X") -- SHOW
m.As() -- SHOW
local m5 = m:Apply(function(x) return 1 end)
