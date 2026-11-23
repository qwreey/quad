--!strict
--[[
	컴포넌트 합성 - strict 양성. props 타입에 생성 `<Class>Modifier`-
	`Into<Class>`(커스텀 클래스 Modifier를 인터페이스로 받는 정본 11절 관례),
	`Ref<Class?>`가 실리고, 컴포넌트가 `or None`으로 되꽂는 관용구가 `<Class>Elem`
	유니언(마커, RefMarker, None)을 통과하는가. 본문은 실행하지 않는다.
	Ref: M9 round21
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local QuadTypes = require("../luau_packages/quad_types")
local DeclarationModule = require("../src") -- 3.4.0: the root exports the type names

local q = Quad.NewModule():UseProvider(QuadRoblox)

type ButtonProps = {
	read Text: string?,
	read Modifier: DeclarationModule.ModifierInto<TextButton>?, -- 인터페이스 `Into<TextButton>`: TextButtonModifier, 상위 클래스, 커스텀 구현체 전부
	read Ref: QuadTypes.Ref<TextButton?>?,
	read Content: Instance?,
}

local function MaterialButton(props: ButtonProps): TextButton
	return q.Elem "TextButton"({
		if props.Modifier then props.Modifier else q.None,
		props.Ref or q.None,
		props.Content or q.None,
		Text = props.Text or "",
		UICorner = 4,
	})
end

type MaterialModifier = {
	read __quadModifier: "MaterialButtonTyped",
	AsTextButton: (self: MaterialModifier) -> DeclarationModule.Modifier<TextButton>,
	AsMaterialButtonTyped: (self: MaterialModifier) -> MaterialModifier,
}

-- children 자리의 Slot(정본 bind-system-plan "children 원소" 확장 규칙의 M6 팔)
-- Ref: H-351
local function _slotChild()
	-- 생성자 제네릭 추론은 캐스트로
	-- Ref: H-354
	local slot = q.Slot() :: QuadTypes.Slot<Instance>
	return q.Elem "Frame"({ slot }), q.Elem "ScrollingFrame"({ q.Elem "Frame"({}), slot, q.None })
end

-- children 자리의 Observer, Effect(정본 leaf 관용구 - strict 유니언 팔)
-- Ref: H-355 Q2 (a)
local function _observerChild()
	local s = q.Source(1)
	local o = s:Observer(function() end)
	local e = q.Effect(function() end)
	return q.Elem "Frame"({ o, e }), q.Elem "TextLabel"({ q.None, o, q.Elem "Frame"({}), e })
end

-- 전체형 `State<Instance>`/`Slot<Instance>` 팔이면 거부됐을 것들이 마커 팔(`StateMarker`/`SlotMarker`,
-- 읽기 자리라 공변)에 든다. 음성(State<number> 자식, 형제 Ref의 State, State<Modifier>,`Slot<Frame>`에
-- State<TextLabel> 요소 등 아홉)은 tmp 프로브로 전부 거부를 확인했다. `q.Slot()` 캐스트 없는 생성은
-- 그대로 안 된다 - 생성자 `T` 추론 문제라 별개.
-- Ref: 2026-09-07 H-354 round1 16 typing-limits 8.11
local function _markerChildren()
	local frameState = q.Source(q.Elem "Frame"({})) -- Source<Frame> - 옛 State<Instance> 불변 팔은 거부했다
	local maybe = q.Source(nil :: Frame?) -- State<Instance?> - NilHandler 팔(`State<Slot|nil>` 계약)
	local slot = q.Slot() :: QuadTypes.Slot<Frame> -- Slot<Frame>이 SlotMarker<Instance>에(공변)
	local slotState = q.Source(slot) -- State<Slot<Frame>> - Q1의 원래 팔, 팔 추가 없이 든다
	local ref = q.Ref(nil :: Frame?)
	local refState = q.Source(ref) -- State<Ref<Frame?>> - 8.7 캐비엇 5의 `:: FrameRefMarker` 캐스트 불필요
	-- leaf 종료 관용구 `State<Observer?>`(slot-plan)
	-- Ref: H-431 round3
	local obsState = q.Source(nil :: QuadTypes.Observer?)
	local effState = q.Source(nil :: QuadTypes.Effect?)
	local outer = q.Slot() :: QuadTypes.Slot<Instance>
	outer:Add(slot) -- Slot 요소 자리도 마커: Slot<Frame> -> Slot<Instance>
	outer:Add(frameState)
	local got: QuadTypes.SlotItem<Instance>? = outer:Get(1) -- 출력은 전체형(SlotItem)
	return q.Elem "Frame"({ frameState, maybe, slot, slotState, refState, obsState, effState, got :: any }),
		q.Elem "ScrollingFrame"({ outer })
end

local function _neverCalled()
	local ref = q.Ref(nil :: TextButton?)
	local a: TextButton = MaterialButton({
		Text = "a",
		Modifier = q.Modifier "TextButton"():BackgroundTransparency(0.5),
		Ref = ref,
		Content = q.Elem "TextLabel"({}),
	})
	local b: TextButton = MaterialButton({ Modifier = q.Modifier "GuiObject"():ZIndex(2) }) -- 상위 클래스 Modifier도 Into<TextButton>
	local Material = q.Raw.Modifier.TypedFactory<<MaterialModifier>>("MaterialButtonTyped")
	q.Raw.Modifier.DefineSubtype("TextButton", "MaterialButtonTyped")
	-- [3.4.0] a custom class plugs in through its own As (`ModifierInto` is a tag marker without methods - the 3.3
	-- `Into<Class>` interface a custom implementer satisfied by having `AsTextButton` is gone)
	local c: TextButton = MaterialButton({ Modifier = Material({}):AsTextButton() })
	local d: TextButton = MaterialButton({})
	local parent = q.Elem "Frame"({ a, b, c, d })
	return parent
end

-- A user-written `__apply` object is accepted by `state:Apply` under strict in the shapes GS 13 shows - the
-- object arm of `Apply` is `{ read __apply: any }`, so shapes other than `self: any, state: any` pass too.
-- Declared factories (Blocker / Debounce / Animate) keep passing. Type-only: never called.
-- Ref: 2026-10-12 Q144 (a) round13 round14 P6
local function _applyObjects()
	local count = q.Source(0)
	local unannotated = {
		__apply = function(self, state)
			return state
		end,
	}
	local a = count:Apply(unannotated)
	local innerAnnotated = {
		__apply = function(self, state)
			return state:Compute(function(c: QuadTypes.StateData<number>): number
				return c:Get() * 2
			end)
		end,
	}
	local b: QuadTypes.State<number> = count:Apply(innerAnnotated)
	local typedState = {
		__apply = function(self, state: QuadTypes.State<number>): QuadTypes.State<number>
			return state:Compute(function(c: QuadTypes.StateData<number>): number
				return c:Get() * 2
			end)
		end,
	}
	local c: QuadTypes.State<number> = count:Apply(typedState)
	local anyState = {
		__apply = function(self: any, state: any): any
			return state
		end,
	}
	local d: QuadTypes.State<number> = count:Apply(anyState)
	local e = count:Apply(q.Blocker())
	local f = count:Apply(q.Debounce({ Time = 0.1 }))
	local g = count:Apply(q.Animate({ Time = 0.1 }))
	return a, b, c, d, e, f, g
end

print("=== ALL PASS ===")
