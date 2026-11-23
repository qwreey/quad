--!strict
--[[
	Relate - a general relation primitive keyed weakly by inst.
	Ref: relate-plan.md (API, actual structure)
]]

local QuadTypes = require("../luau_packages/quad_types")

-- The type's source is `quad-types` (the `Quad.Relate` field must use the same type); this only re-exports it.
export type Relate = QuadTypes.Relate

type Bucket = {
	StrongMap: { [any]: any }?,
	WeakMap: { [any]: any }?,
}

-- One metatable shared by every WeakMap - no reason to make a new one each time
local WEAK_VALUE_MT = { __mode = "v" }

local RelateImpl = {}
RelateImpl.__index = RelateImpl

-- The one public surface without tags: a nil inst/key would die as `table index is nil` on a
-- Relate.luau line. Relate is a dependency-free leaf, so no quad-error tag: a plain level-2 error blames the caller,
-- which is the user's line for direct use and an already-gated quad frame otherwise.
-- The helper only builds the message; each method raises it at level 2 itself. A level-3 raise
-- inside a local helper breaks under -O2: the helper is inlined into the method and level 3
-- then skips past the user's frame.
-- Ref: 2026-09-08 H-499 I-6 architecture.md leaf modules; 2026-11-19 quadnomicon 11
local function argError(method: string, inst: any): string
	if inst == nil then
		return `Quad0138 Relate:{method}: inst must not be nil`
	end
	return `Quad0139 Relate:{method}: key must not be nil`
end

local function getBucket(self, inst: any): Bucket?
	return self.buckets[inst]
end

local function getOrCreateBucket(self, inst: any): Bucket
	local bucket = self.buckets[inst]
	if bucket == nil then
		bucket = {} :: Bucket
		self.buckets[inst] = bucket
	end
	return bucket
end

function RelateImpl:SetStrong(inst: any, key: any, value: any)
	if inst == nil or key == nil then
		error(argError("SetStrong", inst), 2) -- error-code: via argError
	end
	local bucket = getOrCreateBucket(self, inst)
	local strongMap = bucket.StrongMap
	if strongMap == nil then
		local newMap = {}
		bucket.StrongMap = newMap
		newMap[key] = value
		return
	end
	strongMap[key] = value
end

function RelateImpl:GetStrong(inst: any, key: any): any?
	if inst == nil or key == nil then
		error(argError("GetStrong", inst), 2) -- error-code: via argError
	end
	local bucket = getBucket(self, inst)
	if bucket == nil then
		return nil
	end
	local strongMap = bucket.StrongMap
	if strongMap == nil then
		return nil
	end
	return strongMap[key]
end

function RelateImpl:SetWeak(inst: any, key: any, value: any)
	if inst == nil or key == nil then
		error(argError("SetWeak", inst), 2) -- error-code: via argError
	end
	local bucket = getOrCreateBucket(self, inst)
	local weakMap = bucket.WeakMap
	if weakMap == nil then
		-- `:: any` detour: the metatable-carrying type `{ @metatable WEAK_VALUE_MT, {} }`
		-- is not a subtype of the plain indexer `Bucket.WeakMap` expects.
		-- Ref: H-211
		local newMap: { [any]: any } = setmetatable({}, WEAK_VALUE_MT) :: any
		bucket.WeakMap = newMap
		newMap[key] = value
		return
	end
	weakMap[key] = value
end

function RelateImpl:GetWeak(inst: any, key: any): any?
	if inst == nil or key == nil then
		error(argError("GetWeak", inst), 2) -- error-code: via argError
	end
	local bucket = getBucket(self, inst)
	if bucket == nil then
		return nil
	end
	local weakMap = bucket.WeakMap
	if weakMap == nil then
		return nil
	end
	return weakMap[key]
end

local function Relate(): Relate
	local self = setmetatable({
		buckets = setmetatable({}, { __mode = "k" }) :: { [any]: Bucket },
	}, RelateImpl)
	return (self :: any) :: Relate
end

return Relate
