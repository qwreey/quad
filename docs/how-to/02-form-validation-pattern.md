---
title: "02. 가입 폼 만들기"
description: "아이디와 비밀번호를 받는 가입 폼을 만듭니다. 입력할 때마다 검사하고, 다 맞을 때만 제출 버튼을 켜고, 제출 결과는 폼 바깥에서 받습니다. 앞뒤 공백을 다듬는 법도 다룹니다"
---
# [실전 레시피] 02. 가입 폼 만들기

> **대상 독자**: 입력이 여럿인 화면을 만들고, 그 결과를 화면 바깥에서 받아야 하는 개발자  
> **다루는 개념**: 폼 상태를 한 테이블로 묶기, `q.Store`, `:Compute`로 만드는 판정, `q.Out`, 제출 결과를 `Observer`로 받기, `FocusLost`에서 입력 다듬기

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 1. 만들 것

아이디와 비밀번호를 받는 가입 폼입니다. 폼이 해야 하는 일은 넷입니다.

1. 입력이 바뀔 때마다 맞는지 검사합니다.
2. 맞지 않으면 에러 문구를 보입니다.
3. 전부 맞을 때만 제출 버튼이 눌립니다.
4. 제출한 값을 어떻게 할지는 폼이 정하지 않습니다. 서버로 보내는 것도, 다음 화면으로 넘어가는 것도 폼을 띄운 쪽이 합니다.

넷째가 이 장의 뼈대를 정합니다. 폼이 쓰는 상태를 폼 **바깥에서** 만들어 폼에 넘깁니다. 그러면 바깥이 같은 상태를 들고 있으니 결과를 볼 수 있습니다.

---

## 2. 폼 상태를 한 테이블로

입력값, 판정, 제출 결과를 테이블 하나에 담아 돌려주는 함수를 만듭니다. 입력값은 [`q.Store`](../getting-started/17-store.md)에 모읍니다.

```luau
-- 폼 상태만 모아 둔 모듈(예: ReplicatedStorage/Client/UI/RegistrationFormState).
-- 화면을 만들지 않으므로 UI 없이도 require해서 검증할 수 있습니다.
type Submission = { Username: string, Password: string }

local function makeFormState()
    -- [1] 원본 입력값
    const store = q.Store({
        Username = q.Source(""),
        Password = q.Source(""),
    })

    -- [2] 필드마다의 판정
    const isUsernameValid: q.State<boolean> = store.Username:Compute(function(self)
        return #self:Get() >= 4
    end)

    const isPasswordValid: q.State<boolean> = store.Password:Compute(function(self)
        const text = self:Get()
        return #text >= 8 and string.find(text, "%d") ~= nil
    end)

    -- [3] 둘을 하나로: 뒤에 넘긴 isPasswordValid가 함수의 셋째 인자로 온다
    const canSubmit: q.State<boolean> = isUsernameValid:Compute(function(validUser, _previous, validPass)
        return validUser:Get() and validPass:Get()
    end, isPasswordValid)

    -- [4] 제출한 값이 담기는 자리
    const submitted = q.Source<<Submission?>>(nil)

    return {
        Store = store,
        IsUsernameValid = isUsernameValid,
        IsPasswordValid = isPasswordValid,
        CanSubmit = canSubmit,
        Submitted = submitted,
    }
end

type FormState = typeof(makeFormState())
```

돌려주는 테이블에는 이런 것이 들어 있습니다.

| 필드 | 무엇 |
|---|---|
| `Store` | 사용자가 친 값. 입력창이 여기에 쓰고 여기서 읽습니다. |
| `IsUsernameValid`, `IsPasswordValid` | 필드마다의 판정. 입력값에서 `:Compute`로 계산합니다. |
| `CanSubmit` | 전부 맞는지. 두 판정에서 계산합니다. |
| `Submitted` | 제출한 값이 담길 자리. 처음에는 `nil`입니다. |

화면에 관한 것은 하나도 없습니다. 그래서 이 함수는 화면을 띄우지 않고도 불러서 검사할 수 있습니다([확장 03. Studio 없이 테스트하기](../extend/03-testing-with-a-provider.md)).

`FormState` 타입은 손으로 적지 않습니다. `typeof(makeFormState())`가 돌려주는 테이블의 모양을 그대로 타입으로 씁니다.

---

## 3. 화면에 잇기

폼 컴포넌트는 받은 상태를 화면에 잇기만 합니다. 상태를 만들지 않고, 결과를 어디로 보낼지도 정하지 않습니다.

```luau continue
local function RegistrationForm(props: { read Form: FormState }): Frame
    const form = props.Form
    const store = form.Store

    -- 보이는 모양(색, 표시 여부)은 폼 상태가 아니라 이 컴포넌트의 것이다
    const showUsernameError: q.State<boolean> = form.IsUsernameValid:Compute(function(valid)
        return not valid:Get()
    end)
    const submitColor: q.State<Color3> = form.CanSubmit:Compute(function(enabled)
        return if enabled:Get()
            then Color3.fromRGB(0, 170, 255)
            else Color3.fromRGB(80, 80, 90)
    end)

    return q.Elem "Frame" {
        Size = UDim2.new(0, 320, 0, 240),
        BackgroundColor3 = Color3.fromRGB(30, 30, 35),

        -- 세로로 쌓는다(Size 같은 모양 프로퍼티는 줄이려고 뺐다)
        q.Elem "UIListLayout" { Padding = UDim.new(0, 8) },

        -- 아이디 입력창
        q.Elem "TextBox" {
            PlaceholderText = "아이디 (4자 이상)",
            Text = store.Username, -- 상태에서 입력창으로
            q.Out "TextBox" "Text" (store.Username), -- 입력창에서 상태로
        },

        -- 아이디 에러 메시지
        q.Elem "TextLabel" {
            Text = "아이디는 4글자 이상이어야 합니다.",
            TextColor3 = Color3.fromRGB(255, 100, 100),
            Visible = showUsernameError,
        },

        -- 비밀번호 입력창
        q.Elem "TextBox" {
            PlaceholderText = "비밀번호 (8자 이상, 숫자 포함)",
            Text = store.Password,
            q.Out "TextBox" "Text" (store.Password),
        },

        -- 제출 버튼: 결과를 직접 처리하지 않고 상태에 적기만 한다
        q.Elem "TextButton" {
            Text = "가입하기",
            Interactable = form.CanSubmit, -- false면 눌리지 않는다
            BackgroundColor3 = submitColor,
            Activated = function()
                -- Interactable로 이미 막히지만, 상태 기준으로 한 번 더 확인한다
                if not form.CanSubmit:Get() then
                    return
                end
                form.Submitted:Set({
                    Username = store.Username:Get(),
                    Password = store.Password:Get(),
                })
            end,
        },
    }
end
```

입력창은 `Text = store.Username`으로 상태를 받아 보이고, [`q.Out`](../getting-started/06-flowing-back.md#3-그대로-넣을-때--qout)으로 친 값을 상태에 되돌려 씁니다. 같은 값이 내려갔다 올라와서 끝없이 돌 것처럼 보이지만 돌지 않습니다. 올라온 값이 상태와 같으면 `q.Out`이 건너뜁니다.

제출 버튼은 `form.Submitted:Set(...)`까지만 합니다. 그 값으로 무엇을 할지는 여기에 없습니다.

판정과 모양은 나눠 둡니다. "제출할 수 있는가"(`CanSubmit`)는 폼 상태에 있고, "그때 버튼이 무슨 색인가"(`submitColor`)는 컴포넌트에 있습니다. 이렇게 나누면 같은 폼 상태에 다른 모양의 화면을 붙일 수 있습니다.

---

## 4. 바깥에서 결과 받기

폼을 띄우는 쪽이 폼 상태를 만들어 넘기고, 같은 테이블의 `Submitted`를 지켜봅니다.

```luau continue
-- 진입점(예: Main.client.luau)
const form = makeFormState()

const screen = q.Elem "ScreenGui" {
    RegistrationForm { Form = form },

    -- 이 ScreenGui가 있는 동안만 지켜본다
    form.Submitted:Observer(function(target)
        const payload = target:Get()
        if payload == nil then
            return -- 처음 한 번은 아직 제출 전이다
        end
        -- 여기서 서버로 보내거나 다음 화면으로 넘긴다
        print("가입 요청:", payload.Username)
    end),
}
```

- `Observer`는 만들어지는 순간에 한 번 불립니다. 그때는 아직 제출 전이라 `nil`입니다. 그래서 `nil`을 걸러 냅니다.
- 화면을 `q.dispose(screen)`으로 내리면 지켜보는 것도 같이 끝납니다.
- 같은 폼을 두 개 띄우려면 `makeFormState()`를 두 번 부릅니다. 두 벌은 서로 섞이지 않습니다.

폼 상태를 폼 안에서 만들었다면 바깥이 `Submitted`를 볼 길이 없습니다. 모듈에 하나만 만들어 두고 같이 썼다면 같은 폼을 두 개 띄울 수 없습니다. 띄우는 쪽이 띄울 때마다 한 벌씩 만들면 둘 다 풀립니다.

<details>
<summary><strong>상태 대신 콜백으로 받고 싶다면</strong></summary>

`props.OnSubmit` 콜백을 받는 모양도 됩니다. `Submitted`를 대신하는 것이고, 둘을 같이 두지는 않습니다. 나가는 길이 둘이면 어느 쪽을 믿어야 하는지 알 수 없습니다.

```luau continue
-- props에 콜백이 하나 늘고, makeFormState의 [4] Submitted는 없앤다
type Props = { read Form: FormState, read OnSubmit: (Submission) -> () }

local function submit(props: Props)
    if not props.Form.CanSubmit:Get() then
        return
    end
    props.OnSubmit({
        Username = props.Form.Store.Username:Get(),
        Password = props.Form.Store.Password:Get(),
    })
end
```

3절의 버튼은 `Activated = function() submit(props) end`가 되고, 띄우는 쪽은 `RegistrationForm { Form = form, OnSubmit = function(payload) ... end }`로 넘깁니다.

대신 잃는 것이 둘 있습니다.

- 결과를 받는 쪽이 하나로 정해집니다. 둘이 받으려면 띄우는 쪽이 직접 나눠 줘야 합니다.
- 화면이 사라진 뒤에 콜백이 불리지 않게 막는 일이 띄우는 쪽 몫이 됩니다. `Observer`는 화면과 함께 끝나지만 콜백은 그렇지 않습니다.

</details>

---

## 5. 앞뒤 공백 다듬기

지금의 폼은 친 그대로 검사합니다. 아이디 칸에 `abc `처럼 끝에 공백을 넣으면 네 글자로 세어 통과하고, 제출한 값에도 공백이 그대로 실립니다.

앞뒤 공백을 깎는 함수를 둡니다.

```luau continue
local function trim(s: string): string
    return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end
```

### 입력창에 다듬은 값을 꽂으면

먼저 떠오르는 것은 다듬은 값을 입력창에 바로 보이는 모양입니다.

```luau skip
-- 권하지 않는 모양
const trimmedUsername: q.State<string> = store.Username:Compute(function(self)
    return trim(self:Get())
end)

q.Elem "TextBox" {
    Text = trimmedUsername,         -- 다듬은 값을 입력창에
    q.Out "TextBox" "Text" (store.Username), -- 입력창 → 원본
}
```

돌기는 합니다. 그런데 **띄어쓰기를 칠 수 없습니다.** `hello world`를 치려고 `hello` 뒤에 띄어쓰기를 누르는 순간 입력창이 `hello`로 돌아가고, 이어 친 `w`가 붙어 `hellow`가 됩니다. 치는 중인 글자를 코드가 덮어쓰면 커서 자리가 옮겨질 수도 있습니다.

`store.Username`을 지켜보는 다른 쪽도 Roblox의 기본 신호 설정에서는 입력 한 번에 값을 두 번 받을 수 있습니다. 다듬기 전의 값과 다듬은 값입니다.

### 판정은 다듬은 값으로, 입력창은 다 친 뒤에

입력창은 3절 그대로 친 값과 이어 둡니다. 다듬은 값은 `:Compute`로 따로 만들고, 판정과 제출이 그 값을 읽습니다.

```luau skip
-- makeFormState 안에서, [2]의 아이디 판정을 다듬은 값 위로 옮긴다
const username: q.State<string> = store.Username:Compute(function(self)
    return trim(self:Get())
end)

const isUsernameValid: q.State<boolean> = username:Compute(function(self)
    return #self:Get() >= 4
end)

-- 돌려주는 테이블에 `Username = username`을 더한다. 제출이 이 값을 읽는다
```

입력창에 보이는 글자까지 다듬으려면, 사용자가 다 친 때에 한 번 적습니다. `TextBox`의 `FocusLost`는 입력창을 벗어날 때 납니다. 엔터로 끝낼 때도 납니다.

```luau skip
-- RegistrationForm 안의 아이디 입력창
q.Elem "TextBox" {
    PlaceholderText = "아이디 (4자 이상)",
    Text = store.Username, -- 치는 동안에는 친 그대로 보인다
    q.Out "TextBox" "Text" (store.Username),
    FocusLost = function()
        -- 입력을 마친 시점에 다듬은 값을 원본에 적는다
        store.Username:Set(form.Username:Get())
    end,
},
```

3절의 제출 버튼이 적는 값도 `Username = form.Username:Get()`으로 바꿉니다.

`FocusLost` 같은 이벤트 함수 안에서 `:Set`하는 것은 괜찮습니다. 값이 바깥에서 들어오는 자리이기 때문입니다. 같은 일을 `store.Username`을 지켜보는 `Observer` 안에서 하면 안 됩니다. `Observer`가 자기가 지켜보는 값을 다시 쓰는 것은 [정의되지 않은 동작](../reference/core/05-observer-effect.md#stateobserverfn)입니다.

이제 치는 동안에는 입력창이 친 그대로입니다. 판정은 다듬은 값으로 바로 바뀝니다. 입력창을 벗어나면 입력창의 글자도 다듬은 값이 됩니다.

비밀번호처럼 공백도 값인 필드는 다듬지 않습니다. 필드마다 정합니다.

### 길이 제한은 치는 순간에

최대 길이는 다듬기와 다릅니다. 넘친 글자가 입력창에 보이면 안 되니, 다 친 뒤가 아니라 치는 순간에 잘라야 합니다. 그 방법은 [시작하기 06장 2-2절](../getting-started/06-flowing-back.md#2-2-고쳐서-넣을-때)에 있습니다.

---

## 이해 점검

```quiz
# 폼 상태를 어디서 만드나

폼 상태를 폼 컴포넌트 안이 아니라 띄우는 쪽에서 만들어 넘기는 까닭은 무엇인가요?

- [x] 띄우는 쪽이 같은 상태를 들고 있어야 제출 결과를 볼 수 있고, 띄울 때마다 한 벌씩 만들면 같은 폼을 여럿 띄워도 섞이지 않습니다
- [ ] 모듈에 하나만 만들어 두고 같이 쓰면 폼을 여럿 띄울 때 편하기 때문입니다
- [ ] 컴포넌트 안에서 만들면 `:Compute`를 쓸 수 없기 때문입니다

폼 안에서 만들면 바깥이 `Submitted`를 볼 길이 없습니다. 모듈에 하나만 두면 같은 폼 두 개가 같은 값을 보게 됩니다. `makeFormState()`를 띄울 때마다 부르면 둘 다 풀립니다. 폼 상태가 화면과 떨어져 있으니, 화면 없이 상태만 검사할 수도 있습니다.
```

```quiz
# 제출 결과를 지켜볼 때

`form.Submitted:Observer(fn)`을 화면에 놓았습니다. `fn`이 처음 불릴 때 주의할 점은 무엇인가요?

- [x] 만들어지는 순간에 한 번 불리고 그때 값은 아직 `nil`이라, `nil`을 걸러 내야 합니다
- [ ] 제출한 값이 인자로 넘어오니 그 인자를 바로 씁니다
- [ ] 제출 버튼을 누르기 전에는 한 번도 불리지 않습니다

`Observer`의 함수는 값을 인자로 받지 않고 `target:Get()`으로 읽습니다. 제출 버튼을 누르면 한 번 더 불리고, 그때 제출한 값이 들어 있습니다.
```

```quiz
# 입력 다듬기

아이디의 앞뒤 공백을 깎은 값으로 검사하고, 입력창의 글자도 결국 다듬고 싶습니다. 어떻게 하나요?

- [x] 입력창은 친 값과 이어 두고, 판정은 `:Compute`로 다듬은 값을 읽고, 입력창의 글자는 `FocusLost`에서 다듬은 값으로 적습니다
- [ ] 입력창의 `Text`에 다듬은 값을 바로 꽂습니다
- [ ] 입력값을 지켜보는 `Observer` 안에서 다듬은 값을 같은 입력값에 다시 `:Set`합니다

`Text`에 다듬은 값을 바로 꽂으면 끝 공백이 치는 즉시 지워져서 띄어쓰기를 칠 수 없습니다. `Observer` 안에서 자기가 지켜보는 값을 다시 쓰는 것은 정의되지 않은 동작입니다. `FocusLost` 같은 이벤트 안에서 쓰는 것은 괜찮습니다.
```
