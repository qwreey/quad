--[[
	Runtime shim of the docs snippet gate (`scripts/doc-snippets.py`, run by test.sh). The gate copies this file to
	.doc-snippets/_shim.luau next to the generated snippet files. It gives a doc snippet the Roblox globals it expects,
	on top of quad-base's mock (`quad-base/test/mock.luau`) and the REAL quad-roblox provider (the spec.handlers
	idiom: inject into the quad-roblox modules' envs with getfenv, because the CLI's global table is read-only per
	module).

	Data types (UDim2, Color3, …) are permissive value objects: any field read returns another value object, calling
	one returns one, arithmetic returns one. They carry no semantics — a snippet that depends on data-type VALUES, or
	on an engine service the shim does not model (CollectionService:GetTagged, script, real templates), is marked
	`no-run` in the docs. task.defer/delay run at `flush()` on a virtual clock; task.wait returns at once.
]]
local mock = require("../quad-base/test/mock")
local REFLECT = require("./_reflect")

local function valueObject(kind: string, args: { any }): any
	local v = { __docsnipKind = kind, args = args }
	return setmetatable(v, {
		__index = function(_self: any, key: any): any
			return valueObject(kind .. "." .. tostring(key), {})
		end,
		__call = function(_self: any, ...: any): any
			return valueObject(kind, { ... })
		end,
		__add = function(a: any, _b: any): any
			return a
		end,
		__sub = function(a: any, _b: any): any
			return a
		end,
		__mul = function(a: any, _b: any): any
			return a
		end,
		__div = function(a: any, _b: any): any
			return a
		end,
		__unm = function(a: any): any
			return a
		end,
		__tostring = function(): string
			return kind
		end,
	})
end

local function ctor(kind: string): any
	return setmetatable({}, {
		__index = function(_self: any, key: any): any
			return function(...: any): any
				return valueObject(kind, { key, ... })
			end
		end,
	})
end

local enumCache: { [string]: any } = {}
local Enum = setmetatable({}, {
	__index = function(_self: any, enumType: string): any
		local t = enumCache[enumType]
		if t == nil then
			local items: { [string]: any } = {}
			t = setmetatable({}, {
				__index = function(_s: any, name: string): any
					local it = items[name]
					if it == nil then
						it = table.freeze({ Name = name, EnumType = enumType, Value = 0 })
						items[name] = it
					end
					return it
				end,
			})
			enumCache[enumType] = t
		end
		return t
	end,
})

-- task: spawn runs now; defer / delay queue and run at flush() (virtual clock — no real waiting)
local queue: { { any } } = {}
local clock = 0
local seq = 0 -- insertion counter: tie-break for equal times
local task = {
	spawn = function(f: any, ...: any): any
		local co = if type(f) == "thread" then f else coroutine.create(f)
		coroutine.resume(co, ...)
		return co
	end,
	defer = function(f: any, ...: any): any
		seq += 1
		local entry = { at = clock, seq = seq, f = f, args = table.pack(...) }
		table.insert(queue, entry)
		return entry
	end,
	delay = function(t: number, f: any, ...: any): any
		seq += 1
		local entry = { at = clock + (t or 0), seq = seq, f = f, args = table.pack(...) }
		table.insert(queue, entry)
		return entry
	end,
	cancel = function(entry: any)
		local i = table.find(queue, entry)
		if i then
			table.remove(queue, i)
		end
	end,
	wait = function(t: number?): number
		return t or 0
	end,
}

local function flush()
	local guard = 0
	while #queue > 0 do
		guard += 1
		if guard > 10000 then
			error("docsnip shim: task queue did not drain")
		end
		-- table.sort is not stable: equal times are ordered by insertion (FIFO) through seq
		table.sort(queue, function(a, b)
			return if a.at == b.at then a.seq < b.seq else a.at < b.at
		end)
		local e = table.remove(queue, 1) :: any
		clock = math.max(clock, e.at)
		if type(e.f) == "function" then
			e.f(table.unpack(e.args, 1, e.args.n))
		end
	end
end

local reflected: { [string]: { any } } = {}
local W = { Write = "" }
for className, props in REFLECT.props do
	local list = {}
	for _, n in props do
		table.insert(list, { Name = n, Permits = W })
	end
	reflected[className] = list
end
for className, events in REFLECT.events do
	mock.declareEvents(className, events)
end
local gameServices = mock.gameShim(reflected)

local function permissive(name: string): any
	return valueObject(name, {})
end

local playerGui = mock.Instance.new("PlayerGui")
local localPlayer = setmetatable({
	Name = "DocPlayer",
	UserId = 1,
	PlayerGui = playerGui,
	WaitForChild = function(_self: any, name: string): any
		if name == "PlayerGui" then
			return playerGui
		end
		return mock.Instance.new(name)
	end,
}, {
	__index = function(_s: any, k: any): any
		return permissive("Player." .. tostring(k))
	end,
})

local services: { [string]: any } = {
	Players = { LocalPlayer = localPlayer, PlayerAdded = mock.newSignal(), PlayerRemoving = mock.newSignal() },
	RunService = {
		Heartbeat = mock.newSignal(),
		RenderStepped = mock.newSignal(),
		Stepped = mock.newSignal(),
		IsStudio = function()
			return true
		end,
		IsClient = function()
			return true
		end,
	},
	UserInputService = { InputBegan = mock.newSignal(), InputEnded = mock.newSignal(), InputChanged = mock.newSignal() },
	GuiService = { SelectedObject = nil },
}

local game = setmetatable({
	GetService = function(_self: any, name: string): any
		if name == "CollectionService" or name == "TweenService" or name == "ReflectionService" then
			return gameServices:GetService(name)
		end
		local s = services[name]
		if s == nil then
			s = permissive(name)
			services[name] = s
		end
		return s
	end,
	IsLoaded = function()
		return true
	end,
	Loaded = mock.newSignal(),
}, {
	__index = function(_s: any, k: any): any
		return permissive("game." .. tostring(k))
	end,
})

local G = {
	UDim2 = ctor("UDim2"),
	UDim = ctor("UDim"),
	Vector2 = ctor("Vector2"),
	Vector3 = ctor("Vector3"),
	Color3 = ctor("Color3"),
	Rect = ctor("Rect"),
	Font = ctor("Font"),
	NumberRange = ctor("NumberRange"),
	NumberSequence = ctor("NumberSequence"),
	ColorSequence = ctor("ColorSequence"),
	NumberSequenceKeypoint = ctor("NumberSequenceKeypoint"),
	ColorSequenceKeypoint = ctor("ColorSequenceKeypoint"),
	CFrame = ctor("CFrame"),
	BrickColor = ctor("BrickColor"),
	TweenInfo = mock.tweenInfoShim,
	Enum = Enum,
	task = task,
	game = game,
	workspace = permissive("workspace"),
	Instance = { new = mock.Instance.new },
	warn = function(...: any)
		print("[warn]", ...)
	end,
}

local M = {}

-- fill a snippet module's env with the globals above (call as the snippet's first statement)
function M.globals(env: any)
	for k, v in G do
		env[k] = v
	end
end

-- after `Quad:UseProvider(QuadRoblox)`: put the same globals into every quad-roblox module's env
-- literal requires (a pcall(require, path) would resolve relative to the wrong caller)
local function robloxModules(): { any }
	return {
		require("../quad-roblox/src"),
		require("../quad-roblox/src/Animate"),
		require("../quad-roblox/src/EngineOps"),
		require("../quad-roblox/src/LifetimeHandle"),
		require("../quad-roblox/src/Reflection"),
		require("../quad-roblox/src/RobloxFactory"),
		require("../quad-roblox/src/Tween"),
		require("../quad-roblox/src/TweenOptions"),
		require("../quad-roblox/src/Handlers/Event"),
		require("../quad-roblox/src/Handlers/InstanceChild"),
		require("../quad-roblox/src/Handlers/InstanceShorthand"),
		require("../quad-roblox/src/Handlers/OnChange"),
		require("../quad-roblox/src/Handlers/OnEvent"),
		require("../quad-roblox/src/Handlers/Property"),
		require("../quad-roblox/src/Surface/Runtime"),
	}
end

local function firstFunction(v: any, depth: number): any
	if type(v) == "function" then
		return v
	end
	if type(v) ~= "table" or depth > 2 then
		return nil
	end
	for _, x in v do
		local f = firstFunction(x, depth + 1)
		if f then
			return f
		end
	end
	return nil
end

function M.install(q: any)
	local injected = 0
	local seen = {}
	local function inject(f: any)
		if f == nil then
			return
		end
		local env = getfenv(f)
		if seen[env] then
			return
		end
		seen[env] = true
		M.globals(env)
		injected += 1
	end
	for _, mod in robloxModules() do
		inject(firstFunction(mod, 0))
	end
	for _, name in { "Elem", "Tween", "Animate", "OnChange", "OnEvent", "Modifier", "Spread", "Claim" } do
		local f = q[name]
		if type(f) == "function" then
			inject(f)
		end
	end
	q.Backend.isInst = mock.isMockInstance
	return injected
end

M.flush = flush
return M
