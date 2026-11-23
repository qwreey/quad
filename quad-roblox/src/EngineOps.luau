--!strict
--[[
	quad-roblox EngineOps - the injected engine ops this file implements. The
	op *inventory* source is the `architecture.md` EngineOps line; the lifetime
	ops (holdLifetime and friends) live in LifetimeHandle.luau, and this file
	carries the rest:
	Ref: round14 Q4 (a)

	  native* physical-tree layer (signatures: `base/slot-plan.md` "native*"):
	    nativeInsert (target, offset, elements)
	    nativeExtract(target, offset, elements, newElements?)  -- keep alive
	    nativeRemove (target, offset, elements, newElements?)  -- destroy
	    nativeMove   (target, fromOffset, elements, toOffset)
	    nativeSwap   (target, offsetA, elementsA, offsetB, elementsB)
	    nativeDispose(element)
	  judgement/hook ops (absent means the `Quad0108` not-installed stub throws - as for every slot):
	    isInst(value) / onDestroying(inst, fn) / nativeFindChild(inst, key, className?)
	  (`nativeClaim` also belongs to this inventory but is implemented in
	   LifetimeHandle.luau - it shares InstData with holdLifetime/isHeld.)

	  base-owned handlers' injected ops (the Tag/Attr engine axis):
	    addTag(inst, {string}) / removeTag(inst, {string})  -- CollectionService
	    setAttr(inst, name, v)                           -- v == nil deletes
	  `game` is read at CALL time (not install time) so CLI specs can shim it
	  through this installer's environment (the Property-handler idiom).
	  Ref: 2026-09-03 M10, dispatch-core-plan.md (base-owned handlers and injected engine ops)

	  the two time ops (`debounce-throttle-plan.md` 6):
	    setTimeout(func, delay) -> Timeout   -- task.delay(delay, func) - ARGUMENT ORDER FLIPS
	    clearTimeout(timeout)                -- task.cancel(timeout._native)
	  `task` is read at CALL time (same seam as `game`) so CLI specs can shim it.
	  Ref: 2026-09-08

	Roblox ignores `offset` - child order is not a physical property here, so
	positional args exist only to satisfy the injected-op contract shared with
	offset-using backends (DOM). `nativeMove`/`nativeSwap` are deliberate
	no-ops: every slot must be installed (an absent one is the `Quad0108`
	stub; there is no composition fallback), and a detach+reattach reorder
	(two `.Parent` writes -> AncestryChanged refires, flicker) would change
	nothing physical on Roblox.
	Ref: round1 Q6 H-501, H-34 H-44
]]

local QuadTypes = require("../luau_packages/quad_types")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local function install(quad: any)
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

	local function nativeMove(_target: any, _fromOffset: number, _elements: { any }, _toOffset: number)
		-- no-op on purpose (see header) - order is bookkeeping, not physical, on Roblox
	end

	local function nativeSwap(
		_target: any,
		_offsetA: number,
		_elementsA: { any },
		_offsetB: number,
		_elementsB: { any }
	)
		-- no-op on purpose (see header)
	end

	local function nativeDispose(element: any)
		element:Destroy()
	end

	local function isInst(value: any): boolean
		-- the cast defeats typeof-narrowing's lookup
		-- of the (CLI-unknown) `Instance` type so analyze output stays clean -
		-- identical behavior at runtime
		-- Ref: H-292 (b)
		return (typeof(value) :: string) == "Instance"
	end

	local function onDestroying(inst: any, fn: () -> ()): any
		return inst.Destroying:Connect(fn)
	end

	-- The mapper's class rides along - a child with the right name but the wrong class is
	-- "not found" (`IsA`, so subclasses pass). Without it, `M.TextLabel("Kid")` would claim an
	-- ImageLabel named Kid when the props happened to overlap.
	-- Ref: 2026-09-17 round10 Q49 (a)
	local function nativeFindChild(inst: any, key: any, className: string?): any?
		local child = inst:FindFirstChild(key)
		if child ~= nil and className ~= nil and not child:IsA(className) then
			return nil
		end
		return child
	end

	-- Tag/Attr ops. Batched `{string}` is the contract
	-- (a web backend rewrites className once); Roblox has no batch API, so
	-- the loop is here rather than in the base handler.
	-- The service is fetched lazily at first use and memoized - the same seam as
	-- `Property.luau`'s `getTweenService` (call-time read keeps the getfenv shim
	-- usable; one GetService per module instance, not per tag diff batch)
	-- Ref: M10 H-465
	local collectionService: any = nil
	local function getCollectionService(): any
		if collectionService == nil then
			collectionService = game:GetService("CollectionService")
		end
		return collectionService
	end

	local function addTag(inst: any, names: { string })
		local cs = getCollectionService()
		for _, name in names do
			cs:AddTag(inst, name)
		end
	end

	local function removeTag(inst: any, names: { string })
		local cs = getCollectionService()
		for _, name in names do
			cs:RemoveTag(inst, name)
		end
	end

	local function setAttr(inst: any, name: string, v: any)
		inst:SetAttribute(name, v) -- nil deletes natively
	end

	-- Time ops. `Timeout` = `{ __quadTimeout = true, _native = <thread> }` - the
	-- marker makes the handle nominal for `clearTimeout` (debounce-throttle-plan 6); base never
	-- reads `_native`. Gates here: these are the backend's public surface too.
	local function setTimeout(func: () -> (), delay: number): QuadTypes.Timeout
		if type(func) ~= "function" then
			Err.errorBefore(`Quad0215 setTimeout: func must be a function (got {typeof(func)})`, SURFACE)
		end
		if type(delay) ~= "number" or delay ~= delay or delay < 0 then
			-- a number tail shows the value (-1, nan); inf still passes
			-- Ref: 2026-09-28 round13 Q90 6), Q100 a2 (not taken)
			Err.errorBefore(
				`Quad0216 setTimeout: delay must be a non-negative number (got {if type(delay) == "number"
					then tostring(delay)
					else typeof(delay)})`,
				SURFACE
			)
		end
		return { __quadTimeout = true :: true, _native = task.delay(delay, func) } -- NOTE: order flipped vs the op
	end

	local function clearTimeout(timeout: any)
		if type(timeout) ~= "table" or timeout.__quadTimeout ~= true then
			Err.errorBefore(
				`Quad0217 clearTimeout: timeout must be a Timeout from setTimeout (got {typeof(timeout)})`,
				SURFACE
			)
		end
		-- `task.cancel` on an already-fired (dead) thread is a silent no-op (measured in
		-- Studio) - a late cancel by a user holding the handle needs no guard.
		-- Ref: 2026-09-08
		task.cancel(timeout._native)
	end

	quad.Backend.nativeInsert = nativeInsert
	quad.Backend.nativeExtract = nativeExtract
	quad.Backend.nativeRemove = nativeRemove
	quad.Backend.nativeMove = nativeMove
	quad.Backend.nativeSwap = nativeSwap
	quad.Backend.nativeDispose = nativeDispose
	quad.Backend.isInst = isInst
	quad.Backend.onDestroying = onDestroying
	quad.Backend.nativeFindChild = nativeFindChild
	quad.Backend.addTag = addTag
	quad.Backend.removeTag = removeTag
	quad.Backend.setAttr = setAttr
	quad.Backend.setTimeout = setTimeout
	quad.Backend.clearTimeout = clearTimeout

	-- tag everything the backend installs (see LifetimeHandle.luau)
	-- Ref: H-238
	Err.setFuncLevel(
		SURFACE,
		nativeInsert,
		nativeExtract,
		nativeRemove,
		nativeMove,
		nativeSwap,
		nativeDispose,
		isInst,
		onDestroying,
		nativeFindChild,
		addTag,
		removeTag,
		setAttr,
		setTimeout,
		clearTimeout
	)
end

return install
