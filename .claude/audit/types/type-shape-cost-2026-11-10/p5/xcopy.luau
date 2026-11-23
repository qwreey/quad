--!strict
-- typing-limits 8.43 reproduction: two package copies of quad-types (quad-roblox's and devui's), each a separate
-- declaration. Values typed by copy A are passed to slots typed by copy B. SHOW = recorded per variant.
local QA = require("../../../../../quad-roblox/luau_packages/quad_types")
local QB = require("../../../../../kits/roblox-devui/luau_packages/quad_types")
local qa: QA.Quad = nil :: any
local function takeQuad(q: QB.Quad) end
takeQuad(qa) -- SHOW full Quad across copies (8.43: fails at baseline)
local m: QB.QuadMarker = qa
local sa: QA.Source<number> = nil :: any
local function takeSource(s: QB.Source<number>) end
takeSource(sa) -- SHOW full Source across copies
local function takeState(s: QB.State<number>) end
takeState(sa) -- SHOW full State across copies
local ra: QA.Ref<number?> = nil :: any
local function takeRef(r: QB.Ref<number?>) end
takeRef(ra) -- SHOW full Ref across copies
local ba: QA.Blocker = nil :: any
local function takeBlocker(b: QB.Blocker) end
takeBlocker(ba) -- SHOW Blocker across copies
local sla: QA.Slot<Instance> = nil :: any
local function takeSlot(s: QB.Slot<Instance>) end
takeSlot(sla) -- SHOW Slot across copies
local function takeStateWrong(s: QB.State<string>) end
takeStateWrong(sa) -- NEG wrong T across copies
