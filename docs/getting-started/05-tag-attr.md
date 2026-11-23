---
title: "05. 이름표와 속성 — Tag와 Attr"
description: "카드에 CollectionService 태그와 Attribute를 숫자 키 자리의 값으로 달고, 단 것을 기준으로 QueryDescendants로 찾아봅니다"
---
# [시작하기] 05. 이름표와 속성 — `Tag`와 `Attr`

> **대상 독자**: [04. 반응하기](./04-reacting.md)를 끝낸 개발자
> **목표**: 카드에 이름표(태그)와 속성(Attribute)을 달고, 화면 밖의 코드가 그것으로 카드를 찾게 하기

지금까지 숫자 키 자리에는 자식만 넣었습니다. 이 장에서는 인스턴스 자신에 붙는 표시 둘을 넣습니다. `CollectionService`의 태그와 인스턴스의 Attribute입니다.

04장 코드에 이어서 `card`를 고칩니다.

---

## 1. 이름표 붙이기 — `q.Tag`

```luau skip
    q.Tag("Card"),
```

`card`의 숫자 키 자리에 이 줄을 놓으면 카드에 태그 `Card`가 붙습니다. 자식과 같은 자리지만 자식이 생기지는 않습니다.

---

## 2. 값에서 나오는 이름표

이름표도 값을 따라 바뀌게 할 수 있습니다. 카운트가 짝수일 때만 `Even`을 붙여 봅니다.

```luau skip
    count:Compute(function(c)
        return if c:Get() % 2 == 0 then q.Tag("Even") else q.Tag()
    end),
```

태그 자리에 `State`를 놓으면, 그 `State`가 내놓는 `Tag`가 이름표가 됩니다. 짝수가 아니면 빈 태그 `q.Tag()`를 내놓아 아무 이름표도 붙이지 않습니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다(countText는 04장 그대로)
const count = q.Source(0)

const card = Frame {
    q.Tag("Card"),
    count:Compute(function(c)
        return if c:Get() % 2 == 0 then q.Tag("Even") else q.Tag()
    end),

    -- …프로퍼티와 라벨·버튼은 04장 그대로…
}
card.Parent = screen
```

**실행하면** 처음엔 카드에 `Card`와 `Even`이 붙어 있습니다. 버튼을 누를 때마다 `Even`이 떨어졌다 붙었다 합니다. `Card`는 계속 붙어 있습니다.

Studio 탐색기에서 `card`를 고르면 속성 창 아래쪽 **Tags** 칸에서 볼 수 있습니다.

---

## 3. 값 심기 — `q.Attr`

```luau skip
    q.Attr { Kind = "counter", Count = count },
```

`q.Attr`는 이름과 값을 묶어 Attribute로 심습니다. 값 자리에 `count`처럼 `State`나 `Source`를 넣으면, 그 Attribute가 값을 따라 바뀝니다.

```luau skip
const active = q.Source(true)
…
    q.Attr { Kind = "counter", Count = count, Active = active },
…
active:Set(q.None)
```

Attribute를 지우려면 그 값을 `q.None`으로 바꿉니다. `false`를 넣으면 지워지지 않고 `false`가 심깁니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다(countText는 04장 그대로)
const count = q.Source(0)
const active = q.Source(true)

const card = Frame {
    q.Tag("Card"),
    -- …2절의 짝수 이름표 그대로…
    q.Attr { Kind = "counter", Count = count, Active = active },

    -- …프로퍼티와 라벨·버튼은 04장 그대로…
}
card.Parent = screen

print(card:GetAttribute("Count"))   --> 0
count:Set(2)
print(card:GetAttribute("Count"))   --> 2

active:Set(q.None)
print(card:GetAttribute("Active"))  --> nil
```

**실행하면** 카드에 `Kind`, `Count`, `Active` 세 Attribute가 심깁니다. Studio 속성 창 아래쪽 **Attributes** 칸에서 볼 수 있습니다. `Count`는 버튼을 누를 때마다 따라 오르고, `active:Set(q.None)` 뒤에는 `Active`가 사라집니다. 확인이 끝나면 `print`와 `:Set` 줄은 지웁니다.

---

## 4. 붙인 것으로 찾기

이제 화면 밖의 코드가 태그나 Attribute로 카드를 찾을 수 있습니다.

```luau no-run
print(#screen:QueryDescendants(".Card"))            --> 1
print(#screen:QueryDescendants("[$Kind=counter]"))  --> 1
```

`QueryDescendants`는 선택자에 맞는 자손을 모두 돌려주는 Roblox 함수입니다. `.Card`는 태그가 `Card`인 것, `[$Kind=counter]`는 Attribute `Kind`가 `counter`인 것입니다.

**실행하면** 둘 다 `1`이 찍힙니다. 둘 다 방금 만든 카드입니다.

선택자에서 자손은 공백이 아니라 `>>`로 잇습니다. Attribute 이름 앞의 `$`를 빠뜨리면 에러 없이 0개가 나옵니다.

여기서 붙인 태그는 Roblox UI 스타일시트(`StyleRule`)의 선택자로도 고를 수 있습니다. 스타일시트는 아래 Roblox 문서에서 다룹니다.

---

## 이해 점검

```quiz
# 값에서 나오는 이름표

2절의 카드에서 카운트가 3일 때 카드에 붙어 있는 태그는 무엇인가요?

- [ ] `Card`와 `Even`
- [x] `Card`만
- [ ] 아무것도 없음

`q.Tag("Card")`는 늘 붙어 있고, 짝수 이름표 자리는 카운트가 홀수일 때 빈 태그 `q.Tag()`를 내놓습니다.
```

```quiz
# 태그로 찾는 선택자

`QueryDescendants`로 태그가 `Card`인 것을 찾으려면 어떤 선택자를 쓰나요?

- [x] `.Card`
- [ ] `#Card`
- [ ] `[$Card]`

태그는 `.`으로 고릅니다. `#Card`는 `Name`이 `Card`인 것, `[$Card]`는 `Card`라는 Attribute가 있는 것을 고릅니다.
```

---

## 더 알고 싶다면

- `tag:Added`/`:Removed` 같은 태그 연산, 한 이름을 두 자리에서 붙일 때, Attribute를 지우는 규칙 전부, `q.BooleanAttr` 같은 한 개짜리 함수, 이름이 겹칠 때의 에러 — [레퍼런스: `Tag` / `Attr`](../reference/core/09-tag-attr.md)
- [Roblox: `CollectionService`](https://create.roblox.com/docs/reference/engine/classes/CollectionService) · [인스턴스 Attribute](https://create.roblox.com/docs/studio/properties#instance-attributes)
- 선택자 문법 전체 — [Roblox: `Instance:QueryDescendants`](https://create.roblox.com/docs/reference/engine/classes/Instance#QueryDescendants)
- 태그를 선택자로 삼는 스타일시트 — [Roblox: UI 스타일링](https://create.roblox.com/docs/ui/styling) · [`StyleRule.Selector`](https://create.roblox.com/docs/reference/engine/classes/StyleRule#Selector)
