--!strict
local Quad = require("../src/Quad")
local QT = require("../luau_packages/quad_types")
type X<T> = QT.RefOutMarker<T>
local q: Quad.Q = nil :: any
local function CReq(_p: { read Ref: X<Frame?> }) end
local function COpt(_p: { read Ref: X<Frame?>? }) end
local function DReq(_r: X<Frame?>) end
local function DOpt(_r: X<Frame?>?) end
local function GReq(_p: { read Ref: X<GuiObject?> }) end
local function GOpt(_p: { read Ref: X<GuiObject?>? }) end
local function GD(_r: X<GuiObject?>) end
local function GDOpt(_r: X<GuiObject?>?) end

do CReq({ Ref = q.Ref<<Frame?>>(nil) }) end
do local r = q.Ref<<Frame?>>(nil); CReq({ Ref = r }) end
do local r: Quad.Ref<Frame?> = q.Ref<<Frame?>>(nil); CReq({ Ref = r }) end
do COpt({ Ref = q.Ref<<Frame?>>(nil) }) end
do local r = q.Ref<<Frame?>>(nil); COpt({ Ref = r }) end
do local r: Quad.Ref<Frame?> = q.Ref<<Frame?>>(nil); COpt({ Ref = r }) end
do DReq(q.Ref<<Frame?>>(nil)) end
do local r = q.Ref<<Frame?>>(nil); DReq(r) end
do local r: Quad.Ref<Frame?> = q.Ref<<Frame?>>(nil); DReq(r) end
do DOpt(q.Ref<<Frame?>>(nil)) end
do local r = q.Ref<<Frame?>>(nil); DOpt(r) end
do local r: Quad.Ref<Frame?> = q.Ref<<Frame?>>(nil); DOpt(r) end
do CReq({ Ref = q.PreRef<<Frame?>>(nil) }) end
do local r = q.PreRef<<Frame?>>(nil); CReq({ Ref = r }) end
do local r: Quad.PreRef<Frame?> = q.PreRef<<Frame?>>(nil); CReq({ Ref = r }) end
do COpt({ Ref = q.PreRef<<Frame?>>(nil) }) end
do local r = q.PreRef<<Frame?>>(nil); COpt({ Ref = r }) end
do local r: Quad.PreRef<Frame?> = q.PreRef<<Frame?>>(nil); COpt({ Ref = r }) end
do DReq(q.PreRef<<Frame?>>(nil)) end
do local r = q.PreRef<<Frame?>>(nil); DReq(r) end
do local r: Quad.PreRef<Frame?> = q.PreRef<<Frame?>>(nil); DReq(r) end
do DOpt(q.PreRef<<Frame?>>(nil)) end
do local r = q.PreRef<<Frame?>>(nil); DOpt(r) end
do local r: Quad.PreRef<Frame?> = q.PreRef<<Frame?>>(nil); DOpt(r) end
do CReq({ Ref = q.PostRef<<Frame?>>(nil) }) end
do local r = q.PostRef<<Frame?>>(nil); CReq({ Ref = r }) end
do local r: Quad.PostRef<Frame?> = q.PostRef<<Frame?>>(nil); CReq({ Ref = r }) end
do COpt({ Ref = q.PostRef<<Frame?>>(nil) }) end
do local r = q.PostRef<<Frame?>>(nil); COpt({ Ref = r }) end
do local r: Quad.PostRef<Frame?> = q.PostRef<<Frame?>>(nil); COpt({ Ref = r }) end
do DReq(q.PostRef<<Frame?>>(nil)) end
do local r = q.PostRef<<Frame?>>(nil); DReq(r) end
do local r: Quad.PostRef<Frame?> = q.PostRef<<Frame?>>(nil); DReq(r) end
do DOpt(q.PostRef<<Frame?>>(nil)) end
do local r = q.PostRef<<Frame?>>(nil); DOpt(r) end
do local r: Quad.PostRef<Frame?> = q.PostRef<<Frame?>>(nil); DOpt(r) end
do CReq({ Ref = q.Ref<<TextLabel?>>(nil) }) end
do local r = q.Ref<<TextLabel?>>(nil); CReq({ Ref = r }) end
do local r: Quad.Ref<TextLabel?> = q.Ref<<TextLabel?>>(nil); CReq({ Ref = r }) end
do COpt({ Ref = q.Ref<<TextLabel?>>(nil) }) end
do local r = q.Ref<<TextLabel?>>(nil); COpt({ Ref = r }) end
do local r: Quad.Ref<TextLabel?> = q.Ref<<TextLabel?>>(nil); COpt({ Ref = r }) end
do DReq(q.Ref<<TextLabel?>>(nil)) end
do local r = q.Ref<<TextLabel?>>(nil); DReq(r) end
do local r: Quad.Ref<TextLabel?> = q.Ref<<TextLabel?>>(nil); DReq(r) end
do DOpt(q.Ref<<TextLabel?>>(nil)) end
do local r = q.Ref<<TextLabel?>>(nil); DOpt(r) end
do local r: Quad.Ref<TextLabel?> = q.Ref<<TextLabel?>>(nil); DOpt(r) end
do CReq({ Ref = q.Ref<<GuiObject?>>(nil) }) end
do local r = q.Ref<<GuiObject?>>(nil); CReq({ Ref = r }) end
do local r: Quad.Ref<GuiObject?> = q.Ref<<GuiObject?>>(nil); CReq({ Ref = r }) end
do COpt({ Ref = q.Ref<<GuiObject?>>(nil) }) end
do local r = q.Ref<<GuiObject?>>(nil); COpt({ Ref = r }) end
do local r: Quad.Ref<GuiObject?> = q.Ref<<GuiObject?>>(nil); COpt({ Ref = r }) end
do DReq(q.Ref<<GuiObject?>>(nil)) end
do local r = q.Ref<<GuiObject?>>(nil); DReq(r) end
do local r: Quad.Ref<GuiObject?> = q.Ref<<GuiObject?>>(nil); DReq(r) end
do DOpt(q.Ref<<GuiObject?>>(nil)) end
do local r = q.Ref<<GuiObject?>>(nil); DOpt(r) end
do local r: Quad.Ref<GuiObject?> = q.Ref<<GuiObject?>>(nil); DOpt(r) end
do CReq({ Ref = q.Ref(nil) }) end
do local r = q.Ref(nil); CReq({ Ref = r }) end
do local r: Quad.Ref<nil> = q.Ref(nil); CReq({ Ref = r }) end
do COpt({ Ref = q.Ref(nil) }) end
do local r = q.Ref(nil); COpt({ Ref = r }) end
do local r: Quad.Ref<nil> = q.Ref(nil); COpt({ Ref = r }) end
do DReq(q.Ref(nil)) end
do local r = q.Ref(nil); DReq(r) end
do local r: Quad.Ref<nil> = q.Ref(nil); DReq(r) end
do DOpt(q.Ref(nil)) end
do local r = q.Ref(nil); DOpt(r) end
do local r: Quad.Ref<nil> = q.Ref(nil); DOpt(r) end
do CReq({ Ref = q.Ref<<Frame>>(nil :: any) }) end
do local r = q.Ref<<Frame>>(nil :: any); CReq({ Ref = r }) end
do local r: Quad.Ref<Frame> = q.Ref<<Frame>>(nil :: any); CReq({ Ref = r }) end
do COpt({ Ref = q.Ref<<Frame>>(nil :: any) }) end
do local r = q.Ref<<Frame>>(nil :: any); COpt({ Ref = r }) end
do local r: Quad.Ref<Frame> = q.Ref<<Frame>>(nil :: any); COpt({ Ref = r }) end
do DReq(q.Ref<<Frame>>(nil :: any)) end
do local r = q.Ref<<Frame>>(nil :: any); DReq(r) end
do local r: Quad.Ref<Frame> = q.Ref<<Frame>>(nil :: any); DReq(r) end
do DOpt(q.Ref<<Frame>>(nil :: any)) end
do local r = q.Ref<<Frame>>(nil :: any); DOpt(r) end
do local r: Quad.Ref<Frame> = q.Ref<<Frame>>(nil :: any); DOpt(r) end
do CReq({ Ref = q.Source(nil :: Frame?) }) end
do local r = q.Source(nil :: Frame?); CReq({ Ref = r }) end
do local r: Quad.Source<Frame?> = q.Source(nil :: Frame?); CReq({ Ref = r }) end
do COpt({ Ref = q.Source(nil :: Frame?) }) end
do local r = q.Source(nil :: Frame?); COpt({ Ref = r }) end
do local r: Quad.Source<Frame?> = q.Source(nil :: Frame?); COpt({ Ref = r }) end
do DReq(q.Source(nil :: Frame?)) end
do local r = q.Source(nil :: Frame?); DReq(r) end
do local r: Quad.Source<Frame?> = q.Source(nil :: Frame?); DReq(r) end
do DOpt(q.Source(nil :: Frame?)) end
do local r = q.Source(nil :: Frame?); DOpt(r) end
do local r: Quad.Source<Frame?> = q.Source(nil :: Frame?); DOpt(r) end
do CReq({ Ref = 1 }) end
do local r = 1; CReq({ Ref = r }) end
do local r: number = 1; CReq({ Ref = r }) end
do COpt({ Ref = 1 }) end
do local r = 1; COpt({ Ref = r }) end
do local r: number = 1; COpt({ Ref = r }) end
do DReq(1) end
do local r = 1; DReq(r) end
do local r: number = 1; DReq(r) end
do DOpt(1) end
do local r = 1; DOpt(r) end
do local r: number = 1; DOpt(r) end
do CReq({ Ref = {} }) end
do local r = {}; CReq({ Ref = r }) end
do COpt({ Ref = {} }) end
do local r = {}; COpt({ Ref = r }) end
do DReq({}) end
do local r = {}; DReq(r) end
do DOpt({}) end
do local r = {}; DOpt(r) end
do GReq({ Ref = q.Ref<<Frame?>>(nil) }) end
do local r = q.Ref<<Frame?>>(nil); GReq({ Ref = r }) end
do local r: Quad.Ref<Frame?> = q.Ref<<Frame?>>(nil); GReq({ Ref = r }) end
do GOpt({ Ref = q.Ref<<Frame?>>(nil) }) end
do local r = q.Ref<<Frame?>>(nil); GOpt({ Ref = r }) end
do local r: Quad.Ref<Frame?> = q.Ref<<Frame?>>(nil); GOpt({ Ref = r }) end
do GD(q.Ref<<Frame?>>(nil)) end
do local r = q.Ref<<Frame?>>(nil); GD(r) end
do local r: Quad.Ref<Frame?> = q.Ref<<Frame?>>(nil); GD(r) end
do GDOpt(q.Ref<<Frame?>>(nil)) end
do local r = q.Ref<<Frame?>>(nil); GDOpt(r) end
do local r: Quad.Ref<Frame?> = q.Ref<<Frame?>>(nil); GDOpt(r) end
do GReq({ Ref = q.Ref<<GuiObject?>>(nil) }) end
do local r = q.Ref<<GuiObject?>>(nil); GReq({ Ref = r }) end
do local r: Quad.Ref<GuiObject?> = q.Ref<<GuiObject?>>(nil); GReq({ Ref = r }) end
do GOpt({ Ref = q.Ref<<GuiObject?>>(nil) }) end
do local r = q.Ref<<GuiObject?>>(nil); GOpt({ Ref = r }) end
do local r: Quad.Ref<GuiObject?> = q.Ref<<GuiObject?>>(nil); GOpt({ Ref = r }) end
do GD(q.Ref<<GuiObject?>>(nil)) end
do local r = q.Ref<<GuiObject?>>(nil); GD(r) end
do local r: Quad.Ref<GuiObject?> = q.Ref<<GuiObject?>>(nil); GD(r) end
do GDOpt(q.Ref<<GuiObject?>>(nil)) end
do local r = q.Ref<<GuiObject?>>(nil); GDOpt(r) end
do local r: Quad.Ref<GuiObject?> = q.Ref<<GuiObject?>>(nil); GDOpt(r) end
local _neg: string = 1 -- negative control
return nil
