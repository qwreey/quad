--[[
	quad-base용 최소 mock - Vide `test/mock.luau` 선례를 따르되 범위를 더
	좁힘(`.claude/base/architecture.md` "테스트 전략" 절): parent/children
	트리 + 타입 검증 없는 property bag + property별 변경 시그널만(+ `IsA` -
	계층 없는 `ClassName` 동등, round10 Q49). 클래스별 프로퍼티 스키마/
	`WaitForChild`/`DataModel`은 만들지 않는다 -
	quad-base 코어는 `inst`를 `any`로 취급하고 Instance 특정 동작을 참조하지
	않으므로 mock이 실제 Roblox 충실도를 가질 이유가 없다(같은 절).

	Vide의 mock과 달리 GC-독립 userdata 프록시 트릭을 안 씀 - 그건 Roblox
	엔진 userdata가 Lua 참조와 무관하게 회수, 재생성되는 **엔진 GC 동일성**을
	흉내내려는 것이고, 그건 quad-roblox의 `nativeClaim`이 실기기에서 다루는
	자리라 mock 범위 밖. 반면 **생명주기 계약 로직**(생존을 gcconn의 `.Connected`로
	판정하는 것)은 mock 시그널 위에서 그대로 재현한다 - 아래 `installLifetime`.

	**[2026-08-28 M2, ROADMAP `H-97`] `installLifetime(quad)`** - 생명주기 hold op 넷
	(`holdLifetime`/`releaseLifetime`/`isHeld`/`isHeldBy`)의 mock 백엔드. **[2026-09-18
	round11 Q59]** `bindLifetime`/`unbindLifetime`/`canBound`/`canExecute` 자체는 quad-base가
	이 넷 위에 조립한다(`quad-base/src/LifetimeHandle.luau`) - 백엔드는 gchold/gcconn 부기만.
	quad-roblox가 할 모듈 뮤테이션을 그대로 흉내내며, 본문은
	`.claude/base/lifecycle-pattern.md` (0)/(1)의 실 구현 스케치를 그대로 옮긴
	것(gcconn = 절대 안 발화하는 `ClassName` 변경 시그널의 Connection,
	gchold = inst에 매달린 값들의 강참조 홀더, `InstData`/`BindData` 두 Relate).
	이걸 위해 `Destroy`가 Roblox처럼 동작한다 - Destroying 발화 -> Parent nil ->
	**자손까지 Destroy** -> **그 인스턴스의 모든 Connection을 끊는다**(`Connected =
	false`), 두 번째 Destroy는 no-op. gcconn의 `.Connected`가 곧 생존 판정이라서.
	Roblox와 다른 점 하나: gcconn/gchold 셋업은 quad-roblox에선 `nativeClaim`이
	Instance를 만들 때 하는 일인데, mock은 **이미 claim된** Instance의 첫 `holdLifetime`에
	lazy로 세운다(셋업만 lazy - 소유 판정은 아래). **[2026-09-18 round11 Q64]** "quad 소유"의
	판정은 `Data.claimed` 플래그 하나다 -`Instance.new`는 Declaration이 만든 것의 대역이라
	태어날 때 claim(`isClaimed` 참, `nativeClaim`/`Claim`은 "already claimed"), 밖에서 만든
	것은 `Instance.foreign`(`nativeClaim`/`Claim`이 지나가야 참). **[2026-09-27 round13 `H-658`]**
	예전엔 `holdLifetime`이 미claim 인스턴스도 lazy로 claim해 주어 foreign 호스트가 조용히
	통과했다 - 이제 quad-roblox와 같은 게이트("not claimed")로 던진다. 전엔 `isClaimed`가
	"살아 있는 mock이면 참"이고 이중 claim 판정은 gchold 유무라 두 뜻이 갈라져 있었다.
]]

export type Signal = {
	Connect: (self: Signal, fn: (...any) -> ()) -> Connection,
	Fire: (self: Signal, ...any) -> (),
	DisconnectAll: (self: Signal) -> (),
}

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

local Signal = {}
Signal.__index = Signal

local function newSignal(): Signal
	return (setmetatable({ connections = {} }, Signal) :: any) :: Signal
end

function Signal:Connect(fn: (...any) -> ()): Connection
	local connections = (self :: any).connections
	local conn = { Connected = true, fn = fn }
	function conn.Disconnect(self2)
		if not self2.Connected then
			return
		end
		self2.Connected = false
		local i = table.find(connections, conn)
		if i then
			table.remove(connections, i)
		end
	end
	table.insert(connections, conn)
	return (conn :: any) :: Connection
end

-- Destroy가 부른다 - Roblox는 Destroy 시 그 인스턴스의 모든 연결을 끊는다.
function Signal:DisconnectAll()
	local connections = (self :: any).connections
	for i = #connections, 1, -1 do
		connections[i].Connected = false
		connections[i] = nil
	end
end

function Signal:Fire(...: any)
	-- 발화 도중 연결이 끊기는 경우를 대비해 스냅샷을 뜬 뒤 순회(Vide 선례)
	local snapshot = table.clone((self :: any).connections)
	for i = #snapshot, 1, -1 do
		local conn = snapshot[i]
		if conn.Connected then
			conn.fn(...)
		end
	end
end

export type MockInstance = {
	ClassName: string,
	Name: string,
	Parent: MockInstance?,
	Destroying: Signal,
	GetPropertyChangedSignal: (self: MockInstance, property: string) -> Signal,
	GetChildren: (self: MockInstance) -> { MockInstance },
	FindFirstChild: (self: MockInstance, name: string) -> MockInstance?,
	Destroy: (self: MockInstance) -> (),
	[string]: any, -- 타입 검증 없는 property bag
}

type Data = {
	className: string,
	name: string,
	parent: Data?,
	children: { Data },
	changed: { [any]: Signal },
	properties: { [any]: any },
	events: { [string]: Signal }, -- lazily minted per declared event name (M10)
	destroying: Signal,
	destroyed: boolean,
	claimed: boolean, -- round11 Q64 (2026-09-18): ONE notion of "quad-owned" for the mock - see Instance.new
}

local dataOf = setmetatable({}, { __mode = "k" }) :: { [any]: Data }
local proxyOf = setmetatable({}, { __mode = "v" }) :: { [Data]: any }

-- M10 (2026-09-03): engine events. Real instances expose `inst.MouseButton1Click`
-- as an RBXScriptSignal AND Reflection lists it under `GetEventsOfClass`; the
-- mock keeps both in step from ONE registry - a spec declares the event names
-- of a class once (`mock.declareEvents`), then `inst[name]` on that class
-- yields a Signal (lazily minted, per instance) and `gameShim`'s
-- `GetEventsOfClass` returns `{ Name = ... }` descriptors for the same names.
-- Flat by class name (no inheritance model in the mock).
local declaredEvents: { [string]: { [string]: true } } = {}

local function declareEvents(className: string, names: { string })
	local set = declaredEvents[className]
	if set == nil then
		set = {}
		declaredEvents[className] = set
	end
	for _, n in names do
		set[n] = true
	end
end

local methods = {}

local function fireChanged(data: Data, key: any)
	local sig = data.changed[key]
	if sig then
		sig:Fire()
	end
end

local function getData(inst: any): Data
	local data = dataOf[inst]
	if data == nil then
		error("not a mock instance", 2)
	end
	return data
end

local function getProxy(data: Data): any
	local existing = proxyOf[data]
	if existing then
		return existing
	end

	local proxy = setmetatable({}, {
		__tostring = function() -- Roblox: `tostring(inst)` is its Name - error messages rely on it
			return data.name
		end,
		__index = function(_, key)
			if methods[key] then
				return methods[key]
			elseif key == "Name" then
				return data.name
			elseif key == "ClassName" then
				return data.className
			elseif key == "Parent" then
				if data.parent == nil then
					return nil
				end
				return getProxy(data.parent)
			elseif key == "Destroying" then
				return data.destroying
			else
				local declared = declaredEvents[data.className]
				if declared ~= nil and declared[key] then
					local sig = data.events[key]
					if sig == nil then
						sig = newSignal()
						data.events[key] = sig
					end
					return sig
				end
				return data.properties[key]
			end
		end,
		__newindex = function(_, key, value)
			if key == "Name" then
				if type(value) ~= "string" then
					error("Name must be a string", 2)
				end
				data.name = value
			elseif key == "Parent" then
				assert(value == nil or dataOf[value] ~= nil, "attempt to set non-instance as Parent")
				if value ~= nil then
					-- engine fidelity (2026-10-01): Roblox refuses a Parent that is the instance itself or one
					-- of its descendants - quad's own cycle guards (`Quad0220`/`Quad0173`) run only with
					-- `q.debug` on, so with it off the cycle must stop HERE, as it does on the engine, instead
					-- of leaving a looped tree that hangs every later descendant walk
					local target = getData(value)
					local cursor = target
					while cursor ~= nil do
						if cursor == data then
							error(`Attempt to set parent of {data.name} to {target.name} would result in circular reference`, 2)
						end
						cursor = cursor.parent
					end
				end
				if data.parent then
					local siblings = data.parent.children
					local i = table.find(siblings, data)
					if i then
						table.remove(siblings, i)
					end
				end
				if value == nil then
					data.parent = nil
				else
					local newParentData = getData(value)
					data.parent = newParentData
					table.insert(newParentData.children, data)
				end
			else
				local declared = declaredEvents[data.className]
				if declared ~= nil and declared[key] then
					-- Roblox rejects assignment to a signal member; keep the mock's
					-- read/write fidelity symmetric so `inst.Event = fn` cannot
					-- pass under CLI and fail only in Studio (M10 리뷰 반영)
					error(`{key} is an event of {data.className} and cannot be assigned`, 2)
				end
				data.properties[key] = value
			end
			fireChanged(data, key)
		end,
	})

	dataOf[proxy] = data
	proxyOf[data] = proxy
	return proxy
end

local Instance = {}

-- round11 Q64 (user decision 2026-09-18): the mock has ONE notion of "claimed by quad". `Instance.new`
-- stands in for a Declaration-made Instance (there is no Declaration in the mock) and is claimed at
-- birth -`isClaimed` true, `nativeClaim`/`Claim` refuse it as "already claimed". An Instance made
-- OUTSIDE quad (the thing `Claim` adopts and the Slot/InstanceChild gates reject) is
-- `Instance.foreign(className)`. Before, `isClaimed` said "any live mock instance" while the double-
-- claim check said "has gchold" - two meanings, and pass 1 of `Claim` could not ask the gate.
local function newInstance(className: string, claimed: boolean): MockInstance
	local data: Data = {
		className = className,
		name = className,
		parent = nil,
		children = {},
		changed = {},
		properties = {},
		events = {},
		destroying = newSignal(),
		destroyed = false,
		claimed = claimed,
	}
	return (getProxy(data) :: any) :: MockInstance
end

function Instance.new(className: string): MockInstance
	return newInstance(className, true)
end

-- an Instance quad did not make and has not claimed (Roblox: `Instance.new`, `:Clone()`, Studio-built)
function Instance.foreign(className: string): MockInstance
	return newInstance(className, false)
end

-- M10 engine-axis (2026-09-03): tag/attribute state lives here so BOTH routes
-- observe the same store - the mock provider's own ops (mock backend, quad-base
-- specs) and quad-roblox's real EngineOps run under CLI against these mock
-- instances (`inst:SetAttribute` + a CollectionService shim from `gameShim`).
-- Keyed by the Data record (like `properties`/`changed`), NOT the proxy: the
-- proxy is re-minted after GC (`proxyOf` is weak-valued), so a proxy-keyed
-- store would silently drop tags/attributes a spec re-derives through
-- Parent/GetChildren after a collect (통합 리뷰 발견). One private set of
-- mutators/readers - the shim, the instance methods and the provider ops all
-- delegate here so the two routes cannot drift.
local tagsOfData = setmetatable({}, { __mode = "k" }) :: { [Data]: { [string]: true } }
local attributesOfData = setmetatable({}, { __mode = "k" }) :: { [Data]: { [string]: any } }

local function tagSetOf(inst: any, create: boolean): { [string]: true }?
	local data = getData(inst)
	local set = tagsOfData[data]
	if set == nil and create then
		set = {}
		tagsOfData[data] = set
	end
	return set
end

local function attrMapOf(inst: any): { [string]: any }
	local data = getData(inst)
	local map = attributesOfData[data]
	if map == nil then
		map = {}
		attributesOfData[data] = map
	end
	return map
end

local function addNames(inst: any, names: { string })
	local set = tagSetOf(inst, true) :: { [string]: true }
	for _, n in names do
		set[n] = true
	end
end

local function removeNames(inst: any, names: { string })
	local set = tagSetOf(inst, false)
	if set then
		for _, n in names do
			set[n] = nil
		end
	end
end

local function readTags(inst: any): { string }
	local out: { string } = {}
	for n in pairs(tagSetOf(inst, false) or {}) do
		table.insert(out, n)
	end
	table.sort(out)
	return out
end

local function readAttributes(inst: any): { [string]: any }
	return table.clone(attrMapOf(inst))
end

function methods.SetAttribute(inst: any, name: string, v: any)
	-- [2026-09-27 round13 E11] the engine rejects values that are not attribute types - a Lua table,
	-- function or thread is never one (Studio 2026-09-08: "Array is not a supported attribute type").
	-- The mock used to store anything, so `[q.AttrKey("T")] = {}` and a State that emits a table passed
	-- every spec while failing on the engine. Names (RBX prefix, length) are engine knowledge - unmeasured, not gated.
	local t = type(v)
	if t == "table" or t == "function" or t == "thread" then
		error(`{t} is not a supported attribute type`, 2)
	end
	attrMapOf(inst)[name] = v -- nil deletes, like Roblox
end

function methods.GetAttribute(inst: any, name: string): any
	return attrMapOf(inst)[name]
end

function methods.GetAttributes(inst: any): { [string]: any }
	return readAttributes(inst)
end

function methods.GetPropertyChangedSignal(inst: any, property: string): Signal
	local data = getData(inst)
	local sig = data.changed[property]
	if sig == nil then
		sig = newSignal()
		data.changed[property] = sig
	end
	return sig
end

function methods.GetChildren(inst: any): { any }
	local data = getData(inst)
	local out = table.create(#data.children)
	for i, childData in data.children do
		out[i] = getProxy(childData)
	end
	return out
end

-- round10 Q49 (a): the real `nativeFindChild` (quad-roblox EngineOps, run over mock instances by
-- the quad-roblox specs) calls `child:IsA(className)`. No class hierarchy here (file header), so
-- `IsA` is plain `ClassName` equality - the one Instance method added since the header's list.
function methods.IsA(inst: any, className: string): boolean
	return inst.ClassName == className
end

function methods.FindFirstChild(inst: any, name: string): any?
	local data = getData(inst)
	for _, childData in data.children do
		if childData.name == name then
			return getProxy(childData)
		end
	end
	return nil
end

function methods.Destroy(inst: any)
	local data = getData(inst)
	if data.destroyed then
		return -- Roblox처럼 두 번째 Destroy는 no-op (Destroying 핸들러 안의 재귀 Destroy 포함)
	end
	data.destroyed = true
	-- Roblox 순서: Destroying 발화 -> Parent = nil(변경 시그널 관측 가능) -> 자손 Destroy
	-- -> 이 인스턴스의 모든 연결 해제. gcconn(`ClassName` 변경 시그널)의 `.Connected`가
	-- 생존 판정의 근거라 마지막 단계가 곧 canExecute의 전환이다.
	data.destroying:Fire()
	if data.parent then
		local siblings = data.parent.children
		local i = table.find(siblings, data)
		if i then
			table.remove(siblings, i)
		end
		data.parent = nil
		fireChanged(data, "Parent")
	end
	for _, childData in table.clone(data.children) do
		methods.Destroy(getProxy(childData))
	end
	data.destroying:DisconnectAll()
	for _, sig in data.events do
		sig:DisconnectAll() -- event Connections die with the instance too (M10 리뷰 반영)
	end
	for _, sig in data.changed do
		sig:DisconnectAll()
	end
end

local function isMockInstance(value: any): boolean
	return dataOf[value] ~= nil
end

--[[
	installLifetime(quad) -`.claude/base/lifecycle-pattern.md` (0)/(1) 스케치를
	mock 시그널 위에 그대로 옮김. quad 모듈 인스턴스를 뮤테이션한다(quad-roblox와
	같은 경로). 반환값은 없고, 같은 quad에 두 번 부르면 두 번째는 무시된다.
]]
local Relate = require("../src/Relate")
local QuadTypes = require("../luau_packages/quad_types")

--[[
	installNative(quad) - [M6 fork -> (d′) 편입: mockProvider 본문이 부른다,
	단독 export 아님] the mock backend's `native*` layer +
	`isInst`, mirroring `quad-roblox/src/EngineOps.luau`'s M5 share (Roblox
	shape: `offset` is ignored - child order is LayoutOrder-based, not physical,
	so the mock keeps that faithfully). Slot needs a physical target to mount
	onto in CLI, and these are the only Slot->engine seam. `nativeMove`/
	`nativeSwap` are deliberate no-op overrides (same reason as Roblox: order
	is bookkeeping, not physical). `isInst` = "is this a mountable element" =
	a mock instance.
]]
local function installNative(quad: any)
	local Err = quad.errorNamespace

	local function nativeInsert(target: any, _offset: number, elements: { any })
		for _, element in elements do
			element.Parent = target
		end
	end
	local function nativeExtract(target: any, _offset: number, elements: { any }, newElements: { any }?)
		for _, element in elements do
			element.Parent = nil -- keep alive, out of the tree
		end
		if newElements ~= nil then
			for _, element in newElements do
				element.Parent = target
			end
		end
	end
	local function nativeRemove(target: any, _offset: number, elements: { any }, newElements: { any }?)
		for _, element in elements do
			element:Destroy()
		end
		if newElements ~= nil then
			for _, element in newElements do
				element.Parent = target
			end
		end
	end
	-- 2순회 `H-374`: the real provider's `nativeFindChild(inst, key, className?)` is
	-- `inst:FindFirstChild(key)` + `IsA(className)` (quad-roblox EngineOps) - the mock has no
	-- class hierarchy (file header), so the class check is `ClassName ==` (round10 Q49 (a))
	local function nativeFindChild(inst: any, key: any, className: string?): any?
		local child = inst:FindFirstChild(key)
		if child ~= nil and className ~= nil and child.ClassName ~= className then
			return nil
		end
		return child
	end
	local function nativeMove(_target: any, _fromOffset: number, _elements: { any }, _toOffset: number) end
	local function nativeSwap(_target: any, _oa: number, _ea: { any }, _ob: number, _eb: { any }) end
	local function nativeDispose(element: any)
		element:Destroy()
	end
	local function isInst(value: any): boolean
		return isMockInstance(value)
	end

	quad.Backend.nativeInsert = nativeInsert
	quad.Backend.nativeExtract = nativeExtract
	quad.Backend.nativeRemove = nativeRemove
	quad.Backend.nativeMove = nativeMove
	quad.Backend.nativeFindChild = nativeFindChild
	quad.Backend.nativeSwap = nativeSwap
	quad.Backend.nativeDispose = nativeDispose
	quad.Backend.isInst = isInst

	Err.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, nativeInsert, nativeExtract, nativeRemove, nativeMove, nativeSwap, nativeDispose, nativeFindChild, isInst)
end

-- `H-294` (a, 사용자 확정: "mock 또한 하나의 백엔드이다") - mock도 실
-- 백엔드와 같은 설치 계약을 지킨다. **[H-305 (d′)]** 옛 `_initializedBy`
-- 3분기(그 전엔 `installed` weak 테이블)는 `UseProvider`의 fn identity
-- 락으로 대체 - 이 `mockProvider`가 락 키가 되는 안정 identity다. 아래
-- `installLifetime`은 `quad:UseProvider(mockProvider)` 위임 래퍼(기존 spec
-- 호출부 호환).
-- M10 (round16 spike -> 2026-09-03 engine axis): mock tag/attribute ops. The
-- mock provider installs them like every other op (H-305 (d′) "all providers
-- have the same shape" - user-delegated choice, fork-integration morning
-- reply 4); `installTagAttrOps(quad, log)` stays exported as the
-- OBSERVATION re-install: the optional `log` records every engine call (names
-- sorted - set iteration order is not deterministic) so specs can assert the
-- batching / "only truly changed names" contracts. Bodies delegate to the
-- private store helpers up by the instance methods.
local function installTagAttrOps(quad: any, log: { string }?)
	local function record(op: string, names: { string })
		if log == nil then
			return
		end
		local sorted = table.clone(names)
		table.sort(sorted)
		table.insert(log, op .. ":" .. table.concat(sorted, ","))
	end
	local function addTag(inst: any, names: { string })
		addNames(inst, names)
		record("addTag", names)
	end
	local function removeTag(inst: any, names: { string })
		removeNames(inst, names)
		record("removeTag", names)
	end
	local function setAttr(inst: any, name: string, v: any)
		-- [2026-09-27 round13 E29] same gate as `methods.SetAttribute` (`H-659`): quad-base specs and
		-- headless snippets on `mock.newQuad()` reach attributes through THIS op, not the instance method,
		-- so without it `[q.AttrKey("T")] = {}` still passed here while failing on the engine (`H-748`).
		local t = type(v)
		if t == "table" or t == "function" or t == "thread" then
			error(`{t} is not a supported attribute type`, 2)
		end
		attrMapOf(inst)[name] = v -- v == nil deletes (the injected-op contract)
		if log ~= nil then
			table.insert(log, `setAttr:{name}={tostring(v)}`)
		end
	end
	quad.Backend.addTag = addTag
	quad.Backend.removeTag = removeTag
	quad.Backend.setAttr = setAttr
	-- `H-238`: the backend tags everything it installs
	quad.errorNamespace.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, addTag, removeTag, setAttr)
end

--[[
	Virtual clock + timers (2026-09-08) - the mock's `setTimeout`/`clearTimeout`
	(`debounce-throttle-plan.md` 6절 injected ops, 11절 "가상 시계로 결정론적
	테스트"). No engine scheduler in CLI Luau: time only moves when a spec calls
	`advanceTime(dt)`, which fires every due timer in (at, seq) order - a timer
	scheduled by a firing callback that falls inside the same advance fires in
	that same call. `clearTimeout` on a fired/cancelled handle is a no-op - the
	same as Roblox `task.cancel` on a dead thread (Studio 2026-09-08 실측,
	`audit/sugar-studio-2026-09-08.md`).
]]
type Timer = { at: number, seq: number, fn: () -> (), live: boolean }
local clock = 0
local timers: { Timer } = {}
local timerSeq = 0
local timerLog: { string } = {}

local function now(): number
	return clock
end

local function pendingTimers(): number
	local n = 0
	for _, t in timers do
		if t.live then
			n += 1
		end
	end
	return n
end

local function advanceTime(dt: number)
	local target = clock + dt
	while true do
		local best: Timer? = nil
		local bi = 0
		for i, t in timers do
			if t.live and t.at <= target and (best == nil or t.at < best.at or (t.at == best.at and t.seq < best.seq)) then
				best, bi = t, i
			end
		end
		if best == nil then
			break
		end
		table.remove(timers, bi)
		best.live = false
		clock = best.at
		timerLog[#timerLog + 1] = `fire@{clock}`
		best.fn()
	end
	clock = target
end

local function resetTimers()
	clock = 0
	timers = {}
	timerSeq = 0
	timerLog = {}
end

local function installTimers(quad: any)
	local Err = quad.errorNamespace
	local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE
	local function setTimeout(fn: any, delay: any): QuadTypes.Timeout
		if type(fn) ~= "function" then
			Err.errorBefore(`setTimeout: func must be a function (got {typeof(fn)})`, SURFACE)
		end
		if type(delay) ~= "number" or delay ~= delay or delay < 0 then
			Err.errorBefore(`setTimeout: delay must be a non-negative number (got {if type(delay) == "number" then tostring(delay) else typeof(delay)})`, SURFACE)
		end
		timerSeq += 1
		local t: Timer = { at = clock + delay, seq = timerSeq, fn = fn, live = true }
		timers[#timers + 1] = t
		timerLog[#timerLog + 1] = `set({delay})@{clock}`
		return { __quadTimeout = true :: true, _native = t }
	end
	local function clearTimeout(timeout: any)
		if type(timeout) ~= "table" or timeout.__quadTimeout ~= true then
			Err.errorBefore(`clearTimeout: timeout must be a Timeout from setTimeout (got {typeof(timeout)})`, SURFACE)
		end
		local t = timeout._native
		if t.live then
			t.live = false
			timerLog[#timerLog + 1] = `clear@{clock}`
			local idx = table.find(timers, t)
			if idx then
				table.remove(timers, idx)
			end
		end
	end
	quad.Backend.setTimeout = setTimeout
	quad.Backend.clearTimeout = clearTimeout
	Err.setFuncLevel(SURFACE, setTimeout, clearTimeout)
end

local function mockProvider(quad: any): {} -- `{}`, not `{ [any]: any }`/`any`: an indexer/any return makes every later `q.<member>` an error type under strict (typing-limits 8.35) - how-to 06 points here as the model
	-- `H-272`: 백엔드 교체 함수의 사용자 오용 error도 워커 경유 - 단위 4 이후
	-- holdLifetime의 주 호출부가 디스패치 깊이(Leaf.process -> bindLifetime)라 리터럴 level 2는
	-- quad 내부를 blame했다. errorBefore(최외곽)면 직접 호출, 디스패치 경유
	-- 양쪽에서 사용자 줄에 닿는다(`lifecycle-pattern.md` 스케치도 같이 정정).
	local Err = quad.errorNamespace
	local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

	local InstData = Relate() -- inst  -> gchold/gcconn ((0)에서 채움)
	local BindData = Relate() -- value -> gchold/gcconn (holdLifetime이 채움)

	-- `false or`: local 함수가 상수 접힘/인라인되면 아래 클로저의 업밸류 캡처가 사라진다
	local nop = (false or function(...: any) end) :: (...any) -> ()

	-- (0) gchold/gcconn 셋업 - mock은 이미 claim된 인스턴스의 첫 hold에 lazy로 세운다(헤더 주석). Q64: `claimed` 플래그가 소유 판정.
	local function claim(inst: any)
		getData(inst).claimed = true
		if InstData:GetWeak(inst, "gchold") ~= nil then
			return
		end
		local gchold = {}
		local gcconn = inst:GetPropertyChangedSignal("ClassName"):Connect(function()
			nop(gchold, inst) -- 절대 발화 안 함. 클로저가 gchold와 inst를 업밸류로 붙잡는 게 전부
		end)
		gchold[1] = gcconn -- 배열 자리 1번은 gcconn 전용(값들은 해시 자리에)
		if getData(inst).destroyed then
			-- lazy claim의 구멍(리뷰 `H-171`): 이미 Destroy된 인스턴스의 옛 gcconn은 연결이
			-- 끊겨 GC되므로 여기로 다시 들어오는데, 새 gcconn이 Connected=true면 그 값은
			-- 영원히 산다. Roblox에선 nativeClaim이 생성 시 1회라 이 경로 자체가 없다 -
			-- 죽은 인스턴스에 묶인 값은 즉시 죽은 상태로 시작하게 맞춘다.
			gcconn:Disconnect()
		end
		InstData:SetWeak(inst, "gchold", gchold)
		InstData:SetWeak(inst, "gcconn", gcconn)
	end

	-- ── hold op 넷 (round11 Q59, 2026-09-18) - 백엔드가 가진 생명주기 코드는 이것뿐 ──
	-- `bindLifetime`/`unbindLifetime`/`canBound`/`canExecute`는 quad-base가 이 넷 위에 조립한다
	-- (`quad-base/src/LifetimeHandle.luau`): nil 게이트, 거부 메시지, Observer/Effect 훅,`.Subscribed`
	-- 팔은 거기. 여기는 gchold/gcconn 부기만 - quad-roblox와 같은 모양(lazy claim 하나만 다름).

	-- `isHeld(value)` - inst-scoped 생존: holdLifetime이 value에 복사해둔 gcconn의 `.Connected`
	local function isHeld(value: any): boolean
		if value == nil then
			return false -- round3 `H-444`: nil 키는 Relate에서 죽는다
		end
		local gcconn = BindData:GetWeak(value, "gcconn")
		return gcconn ~= nil and gcconn.Connected == true
	end

	-- `isHeldBy(value, inst)` - 5순회 `H-395`의 same-Instance 메시지 팔 (lazy claim이 아직
	-- 안 돌았으면 inst 쪽 홀더가 없어 거짓)
	local function isHeldBy(value: any, inst: any): boolean
		if value == nil or inst == nil then
			return false
		end
		local held = BindData:GetWeak(value, "gchold")
		return held ~= nil and held == InstData:GetWeak(inst, "gchold")
	end

	-- `holdLifetime(inst, value)` - 커밋. base가 자기 게이트(nil, canBound,`_assertBindable`) 뒤,
	-- 값의 커밋 뒤 훅(`_afterBind` -`BindableBrand`, 2026-10-01) 앞에 부른다.
	local function holdLifetime(inst: any, value: any)
		if not isMockInstance(inst) then
			Err.errorBefore("bindLifetime: inst is not a mock instance", SURFACE) -- 사용자가 부른 프리미티브 이름으로
		end
		-- [2026-09-27 round13 E11] quad-roblox와 같은 게이트 - quad 소유가 아닌 인스턴스(`Instance.foreign`)는
		-- 아무것도 쓰지 않고 던진다(계약 4). 예전엔 여기서 lazy claim을 해 foreign 호스트가 조용히 통과했고,
		-- 그 근거("mock 인스턴스는 quad 밖에서 만들어지므로")는 Q64가 `Instance.new`를 태어날 때 claim으로
		-- 바꾼 뒤 사라졸 것이었다. gchold/gcconn 셋업만 첫 hold에 lazy로 남긴다(이미 claim된 인스턴스에 한해).
		if not getData(inst).claimed then
			Err.errorBefore("bindLifetime: this Instance is not claimed by quad - it was not created or claimed through quad (mock: Instance.foreign needs nativeClaim/Claim first)", SURFACE)
		end
		claim(inst)

		local gchold = InstData:GetWeak(inst, "gchold")
		gchold[value] = true -- 강참조: inst가 사는 동안 value 생존 보장(계약 1)
		-- value가 자기 홀더/생존 판정 근거를 직접 들고 있게 함(계약 2). 둘 다 weak.
		BindData:SetWeak(value, "gchold", gchold)
		BindData:SetWeak(value, "gcconn", InstData:GetWeak(inst, "gcconn"))
	end

	-- `releaseLifetime(value)` - 역. 안 쥐고 있으면 no-op, inst는 안 건드림, cleanup 안 부름.
	local function releaseLifetime(value: any)
		local gchold = BindData:GetWeak(value, "gchold")
		if gchold then
			gchold[value] = nil -- 이 value 하나만 조기 해제
		end
		BindData:SetWeak(value, "gchold", nil)
		BindData:SetWeak(value, "gcconn", nil)
	end

	-- 주입 op `onDestroying(inst, fn): Connection` - quad-roblox는 `inst.Destroying:Connect(fn)`
	-- 한 줄(`architecture.md` EngineOps). mock은 그 시그널을 그대로 쓴다.
	local function onDestroying(inst: any, fn: () -> ()): any
		if not isMockInstance(inst) then
			Err.errorBefore("onDestroying: inst is not a mock instance", SURFACE)
		end
		return inst.Destroying:Connect(fn)
	end

	-- 2순회 `H-374`: the explicit `nativeClaim` op the real provider installs
	-- (`H-305` (d′) "전부 같은 형태" - mock is a backend too, `H-294`). The
	-- internal `claim` stays idempotent (it only sets up gchold/gcconn on an
	-- already-claimed Instance); the explicit op mirrors the real one's
	-- double-claim contract (7-10). [2026-09-27 round13 `H-658`] `holdLifetime`
	-- no longer claims on demand -`bindLifetime(foreign, v)` is rejected "not
	-- claimed" here exactly as by the real provider (the old "error trajectory
	-- differs" note is gone with the lazy claim).
	local function nativeClaim(inst: any)
		if not isMockInstance(inst) then
			Err.errorBefore("nativeClaim: inst is not a mock instance", SURFACE)
		end
		if getData(inst).claimed then -- Q64: ONE notion -`claim()` raises this flag before it ever writes gchold, so the flag alone is the check
			Err.errorBefore("nativeClaim: Instance is already claimed by quad", SURFACE)
		end
		claim(inst)
	end

	quad.Backend.holdLifetime = holdLifetime
	quad.Backend.releaseLifetime = releaseLifetime
	quad.Backend.isHeld = isHeld
	quad.Backend.isHeldBy = isHeldBy
	quad.Backend.onDestroying = onDestroying
	-- [2026-09-16] `isClaimed` - round11 Q64 (2026-09-18): the mock's one `claimed` flag (`Instance.new` =
	-- born claimed, `Instance.foreign` = not until `nativeClaim`/`Claim` -`H-658`: a hold no longer claims). The real provider answers
	-- from the gchold setup + gcconn `.Connected` (round11 `H-548`: a destroyed Instance is "not
	-- claimed" at once, not after the next GC) - mirrored by the `destroyed` half.
	local function isClaimed(inst: any): boolean
		if not isMockInstance(inst) then
			return false
		end
		local data = getData(inst)
		return data.claimed and not data.destroyed
	end
	quad.Backend.nativeClaim = nativeClaim
	quad.Backend.isClaimed = isClaimed

	-- `H-238`: 백엔드는 자기 교체 함수들을 공유 에러 네임스페이스에 태그한다
	-- (`LifetimeHandle.luau` 계약 - 안 하면 이 경로 아래의 errorBeforeNearest가
	-- 표면 프레임을 못 찾아 blame이 엉뚱한 바깥/raise 자리로 간다).
	quad.errorNamespace.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, holdLifetime, releaseLifetime, isHeld, isHeldBy, onDestroying, nativeClaim, isClaimed)
	installNative(quad) -- [M6 편입] native*+isInst도 mock 백엔드의 일부 - 한 프로바이더가 전부 설치(H-305 (d′) "전부 같은 형태")
	installTagAttrOps(quad) -- [M10 엔진 축] addTag/removeTag/setAttr도 같은 프로바이더가(로그는 재설치 opt-in)
	installTimers(quad) -- 2026-09-08: 시간 op 둘도 같은 프로바이더가(가상 시계 - 위 `advanceTime`)
	return {} -- mock은 얹는 공개 표면이 없다(Declaration 없음) - 빈 확장
end

local function installLifetime(quad: any)
	quad:UseProvider(mockProvider)
end


-- `H-261`: 세 spec이 같은 헬퍼를 그대로 복사하고 있었다(`H-206` 선례 -
-- 3벌 복사가 추출 트리거). mock이 install 표면의 소유자라 여기가 집이다.
local Quad = require("../src")
local function newQuad(): any
	local q = Quad.NewModule()
	installLifetime(q) -- mockProvider가 생명주기+native*+isInst 전부 설치
	return q
end

-- `H-271`: spec-로컬 문자열 leaf 핸들러(자리 기여 1, 재사용 Source memo,
-- 등록 순서 setOffsetSource -> setLength)도 두 spec이 복사하고 있었다 -
-- H-263이 spec.nonenil 안에서 접은 걸 spec.integration이 한 파일 건너 다시
-- 벌렸다. 같은 근거(공유 헬퍼는 mock 소유)로 여기로. log가 있으면 retractor가
-- 기록한다.
local function addSpecLeaf(q: any, sources: { any }, log: { string }?)
	q.Dispatch.addHandler({
		name = "SpecLeaf",
		isHandlable = function(_inst: any, k: any, v: any): boolean
			return type(k) == "number" and type(v) == "string"
		end,
		priority = q.Dispatch.HANDLER_PRIORITY_NORMAL,
		process = function(inst: any, k: any, _v: any, _index: number): (any?, boolean) -> ()
			local src = sources[k] or q.Source(-1)
			sources[k] = src
			q.Bookkeeping.setOffsetSource(inst, k, src)
			q.Bookkeeping.setLength(inst, k, 1)
			if log ~= nil then
				local logList: { string } = log
				return function(hint: any?, retracting: boolean)
					-- `H-258` 플래그까지 기록 - 공유 헬퍼가 관측을 막으면
					-- 어떤 spec도 이 계약을 검증할 수 없다 (`H-281`)
					table.insert(logList, `leaf:retract:{k}:{tostring(hint)}:{tostring(retracting)}`)
				end
			end
			return Quad.Void
		end,
	} :: QuadTypes.Handler)
end

-- `H-282`: blame 단언 관용구(사용자 파일을 찍고 quad 내부는 안 찍는다)가
-- spec들에 여러 벌 복사되며 내부-제외 검사가 한 곳에서 드리프트했다 - 한
-- 헬퍼로. `/src/`는 quad-base/src, quad-error/src 둘 다 걸린다(테스트 경로엔 없음).
-- `wantLine` pins the exact line: the file name alone also passes when a wrong error level points at
-- another line of the same file (which is what -O2 inlining does to a hand-counted level).
-- Callers read it at the use site, `(debug.info(1, "l") :: any) + 1` on the line before the call that
-- should be blamed, never through a local helper (-O2 inlines it and debug.info(2) names another frame).
local function assertBlamesUser(err: any, wantFile: string, label: string?, wantLine: number?)
	local msg = tostring(err)
	assert(string.find(msg, wantFile, 1, true) ~= nil, `{label or "blame"}: expected {wantFile} in: {msg}`)
	assert(string.find(msg, "/src/", 1, true) == nil, `{label or "blame"}: must not blame quad internals: {msg}`)
	if wantLine ~= nil then
		assert(string.find(msg, `{wantFile}:{wantLine}:`, 1, true) ~= nil, `{label or "blame"}: expected line {wantLine} in: {msg}`)
	end
end

-- (M5 단위 4) 리뷰) Reflection 심 공장 - spec.handlers/spec.claim이 같은
-- 심을 손 복사하고 있었다(`H-261` 선례: 공유 헬퍼는 mock이 집). 디스크립터
-- 모양은 Studio 실측(.Name + Permits.Write 키 유무 = 쓰기 가능성)과 동형 -
-- 모양이 또 바뀌면 여기 한 곳만 고친다. REFLECTED 내용은 spec별 파라미터.
-- CollectionService shim (M10 engine axis) - the four members quad-roblox
-- EngineOps uses - delegates to the private store helpers (same store `mock.getTags` reads).
local collectionServiceShim = {
	AddTag = function(_self: any, inst: any, name: string)
		addNames(inst, { name })
	end,
	RemoveTag = function(_self: any, inst: any, name: string)
		removeNames(inst, { name })
	end,
	HasTag = function(_self: any, inst: any, name: string): boolean
		local set = tagSetOf(inst, false)
		return set ~= nil and set[name] == true
	end,
	GetTags = function(_self: any, inst: any): { string }
		return readTags(inst)
	end,
}

-- TweenService shim (M11 unit 2), round19) - no interpolation: `Create` records
-- the call and hands back a tween whose Play/Cancel only flip PlaybackState
-- (Cancel leaves the property untouched, like the engine). Specs read
-- `tweenLog` and reset it per section. `TweenInfo` shim records the
-- positional args as-is (the handler fills absent fields with the engine
-- defaults -`H-333`, an explicit nil is rejected by the real TweenInfo.new;
-- the spec asserts the filled values).
local tweenLog: { any } = {}

local function newMockTween(inst: any, info: any, props: { [string]: any }): any
	-- `Instance` is held WEAKLY (round8 Q47, Studio 실측 2026-09-08): a real Tween userdata does
	-- not keep the target in the Lua object graph, so the strong field here made the
	-- Property handler's tween slot (`Relate` weak-key/strong-value - not an ephemeron in
	-- Luau) pin every tweened-then-destroyed Instance forever in the CLI (30 MB / 10k) while
	-- the engine collects it. Specs never read `tween.Instance`; keep it readable anyway.
	local holder = setmetatable({ inst }, { __mode = "v" })
	local tween = {
		TweenInfo = info,
		PropertyTable = props,
		PlaybackState = "Begin",
		plays = 0,
		cancels = 0,
		-- [2026-09-21] `Completed(playbackState)` - the engine fires it DEFERRED (next yield) with
		-- `Cancelled` on `Cancel` (even for a tween that already finished) and `Completed` on a
		-- natural finish (`audit/tween-completed-2026-09-21/REPORT.md`). Here `Cancel` fires it
		-- SYNCHRONOUSLY (stricter than the engine - quad must have disconnected before cancelling)
		-- and the natural finish is simulated by `simulateCompleted` (no clock in the mock).
		Completed = newSignal(),
	}
	function tween.Play(self: any)
		self.plays += 1
		self.PlaybackState = "Playing"
	end
	function tween.Cancel(self: any)
		self.cancels += 1
		self.PlaybackState = "Cancelled"
		self.Completed:Fire("Cancelled")
	end
	function tween.simulateCompleted(self: any)
		self.PlaybackState = "Completed"
		self.Completed:Fire("Completed")
	end
	return setmetatable(tween, { __index = function(_self: any, key: any): any
		if key == "Instance" then return holder[1] end
		return nil
	end })
end

local tweenServiceShim = {
	Create = function(_self: any, inst: any, info: any, props: { [string]: any }): any
		local tween = newMockTween(inst, info, props)
		table.insert(tweenLog, { inst = inst, info = info, props = props, tween = tween })
		return tween
	end,
}

local tweenInfoShim = {
	new = function(...: any): any
		return table.freeze({ __mockTweenInfo = true, args = table.pack(...) })
	end,
}

local function resetTweenLog()
	table.clear(tweenLog)
end

local function gameShim(reflected: { [string]: { any } })
	return {
		GetService = function(_self: any, name: string): any
			if name == "CollectionService" then
				return collectionServiceShim
			end
			if name == "TweenService" then
				return tweenServiceShim
			end
			assert(name == "ReflectionService", "only ReflectionService/CollectionService/TweenService are shimmed")
			return {
				GetPropertiesOfClass = function(_s: any, className: string): { any }
					return reflected[className] or {}
				end,
				-- events come from the mock's own registry (`declareEvents`) so
				-- Reflection and `inst[name]` never disagree
				GetEventsOfClass = function(_s: any, className: string): { any }
					local out: { any } = {}
					for name in pairs(declaredEvents[className] or {}) do
						table.insert(out, { Name = name })
					end
					table.sort(out, function(a: any, b: any)
						return a.Name < b.Name
					end)
					return out
				end,
			}
		end,
	}
end

-- observation readers for specs (the same functions the shim/methods use)
local getTags = readTags
local getAttributes = readAttributes

-- round15 `H-905`: every public function must carry the SURFACE tag, or a raise inside it blames a quad file
-- instead of the user's line - and nothing fails when a new method forgets `setFuncLevel`. Walks the module
-- table (sub-tables included, `_`-prefixed and the given exempt paths skipped) and the method tables of the
-- given values (their metatable `__index` chain); returns the paths of untagged functions, sorted.
-- Iterates with `next` - a table with `__call` (Attr, Tag) would otherwise be CALLED by generalized iteration.
local function untaggedSurface(q: any, values: { [string]: any }, exempt: { [string]: boolean }): { string }
	local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE
	local Err = q.errorNamespace
	local out: { string } = {}
	local seen: { [any]: boolean } = {}
	local function walk(t: any, path: string, depth: number)
		if seen[t] or depth > 4 then
			return
		end
		seen[t] = true
		for k, v in next, t do
			local here = path .. "." .. tostring(k)
			if type(k) == "string" and string.sub(k, 1, 1) ~= "_" and not exempt[here] then
				if type(v) == "function" then
					if Err.getFuncLevel(v) ~= SURFACE then
						table.insert(out, here)
					end
				elseif type(v) == "table" then
					walk(v, here, depth + 1)
					local mt: any = getmetatable(v)
					if type(mt) == "table" and type(rawget(mt, "__call")) == "function" and Err.getFuncLevel(mt.__call) ~= SURFACE then
						table.insert(out, here .. "()")
					end
				end
			end
		end
	end
	walk(q, "q", 0)
	for name, v in values do
		local mt: any = getmetatable(v)
		local idx: any = if type(mt) == "table" then rawget(mt, "__index") else nil
		local guard = 0
		while type(idx) == "table" and guard < 8 do
			guard += 1
			for k, f in next, idx do
				local here = name .. ":" .. tostring(k)
				if type(k) == "string" and string.sub(k, 1, 1) ~= "_" and type(f) == "function" and not exempt[here] and Err.getFuncLevel(f) ~= SURFACE then
					table.insert(out, here)
				end
			end
			local up: any = getmetatable(idx)
			idx = if type(up) == "table" then rawget(up, "__index") else nil
		end
	end
	table.sort(out)
	return out
end

-- isDestroyed(inst) - spec predicate for "Destroy() ran on this mock
-- instance" (the proxy exposes no field for it; `inst._destroyed` reads nil
-- and made spec.slot 12's assertion vacuous - M6 잔여 마감 발견).
local function isDestroyed(inst: any): boolean
	return getData(inst).destroyed
end

return {
	Instance = Instance,
	isDestroyed = isDestroyed,
	declareEvents = declareEvents,
	gameShim = gameShim,
	tweenLog = tweenLog, -- M11 unit 2)
	tweenInfoShim = tweenInfoShim,
	resetTweenLog = resetTweenLog,
	newSignal = newSignal,
	isMockInstance = isMockInstance,
	installLifetime = installLifetime,
	mockProvider = mockProvider, -- UseProvider 락 identity(교차 백엔드 spec용)
	newQuad = newQuad,
	addSpecLeaf = addSpecLeaf,
	assertBlamesUser = assertBlamesUser,
	untaggedSurface = untaggedSurface, -- round15 `H-905`
	installTagAttrOps = installTagAttrOps,
	getTags = getTags,
	getAttributes = getAttributes,
	-- virtual clock (2026-09-08) - Debounce/Throttle specs
	advanceTime = advanceTime,
	now = now,
	pendingTimers = pendingTimers,
	resetTimers = resetTimers,
	timerLog = function(): { string }
		return timerLog
	end,
}
