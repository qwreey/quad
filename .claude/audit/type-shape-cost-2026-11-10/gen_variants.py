#!/usr/bin/env python3
"""Build variant files of quad-types/src/init.luau from init.baseline.luau (exact-string replacements, each asserted
to hit exactly once). Writes variants/<name>.luau.

v2-generic-self : item 2 (ii) — every listed method's `self` is a method-level generic `Self`; own-type returns are `Self`.
v2-marker-self  : item 2 (iii) — `self` is a method-free marker; own-type returns stay the full type.
                  PROVISIONAL names (user decides names): fields `__quadBlocker`/`__quadTimedGate`/`__quadGateHandle`
                  (pure phantoms — no runtime field today) and alias `ContextMarker` (field `__quadContext` exists at runtime).
"""
from pathlib import Path

A = Path(__file__).resolve().parent
BASE = (A / "init.baseline.luau").read_text()
(A / "variants").mkdir(exist_ok=True)


def apply(src, pairs):
    for old, new in pairs:
        n = src.count(old)
        assert n == 1, (n, old)
        src = src.replace(old, new)
    return src


# (old, generic-self, marker-self)
TRIPLES = [
    # Observer
    ("\tSubscribe: (self: Observer) -> Observer,\n\tWeakSubscribe: (self: Observer) -> Observer,\n\tUnsubscribe: (self: Observer) -> Observer,\n\tWeakUnsubscribe: (self: Observer) -> Observer,",
     "\tSubscribe: <Self>(self: Self) -> Self,\n\tWeakSubscribe: <Self>(self: Self) -> Self,\n\tUnsubscribe: <Self>(self: Self) -> Self,\n\tWeakUnsubscribe: <Self>(self: Self) -> Self,",
     "\tSubscribe: (self: ObserverMarker) -> Observer,\n\tWeakSubscribe: (self: ObserverMarker) -> Observer,\n\tUnsubscribe: (self: ObserverMarker) -> Observer,\n\tWeakUnsubscribe: (self: ObserverMarker) -> Observer,"),
    # Effect
    ("\tRerun: (self: Effect) -> Effect,\n\tSubscribe: (self: Effect) -> Effect,\n\tWeakSubscribe: (self: Effect) -> Effect,\n\tUnsubscribe: (self: Effect) -> Effect,\n\tWeakUnsubscribe: (self: Effect) -> Effect,",
     "\tRerun: <Self>(self: Self) -> Self,\n\tSubscribe: <Self>(self: Self) -> Self,\n\tWeakSubscribe: <Self>(self: Self) -> Self,\n\tUnsubscribe: <Self>(self: Self) -> Self,\n\tWeakUnsubscribe: <Self>(self: Self) -> Self,",
     "\tRerun: (self: EffectMarker) -> Effect,\n\tSubscribe: (self: EffectMarker) -> Effect,\n\tWeakSubscribe: (self: EffectMarker) -> Effect,\n\tUnsubscribe: (self: EffectMarker) -> Effect,\n\tWeakUnsubscribe: (self: EffectMarker) -> Effect,"),
    # Blocker
    ("\tread Blocking: boolean,\n\tOn: (self: Blocker) -> Blocker,\n\tOff: (self: Blocker) -> Blocker,\n\tOffWithoutEmit: (self: Blocker) -> Blocker,\n\tPolicy: (self: Blocker, emit: GateEmit) -> () -> (),",
     "\tread Blocking: boolean,\n\tOn: <Self>(self: Self) -> Self,\n\tOff: <Self>(self: Self) -> Self,\n\tOffWithoutEmit: <Self>(self: Self) -> Self,\n\tPolicy: <Self>(self: Self, emit: GateEmit) -> () -> (),",
     "\tread __quadBlocker: true, -- PROVISIONAL phantom\n\tread Blocking: boolean,\n\tOn: (self: { read __quadBlocker: true }) -> Blocker,\n\tOff: (self: { read __quadBlocker: true }) -> Blocker,\n\tOffWithoutEmit: (self: { read __quadBlocker: true }) -> Blocker,\n\tPolicy: (self: { read __quadBlocker: true }, emit: GateEmit) -> () -> (),"),
    # GateHandle
    ("\tFlush: (self: GateHandle) -> (), -- 보류분이 있으면 지금 통과(+창 재개방), 없으면 no-op\n\tCancel: (self: GateHandle) -> (), -- 보류분을 버리고 idle로(전파 없음)",
     "\tFlush: <Self>(self: Self) -> (),\n\tCancel: <Self>(self: Self) -> (),",
     "\tread __quadGateHandle: true, -- PROVISIONAL phantom\n\tFlush: (self: { read __quadGateHandle: true }) -> (),\n\tCancel: (self: { read __quadGateHandle: true }) -> (),"),
    # TimedGate
    ("\tFlush: (self: TimedGate) -> (),\n\tCancel: (self: TimedGate) -> (),",
     "\tFlush: <Self>(self: Self) -> (),\n\tCancel: <Self>(self: Self) -> (),",
     "\tread __quadTimedGate: true, -- PROVISIONAL phantom\n\tFlush: (self: { read __quadTimedGate: true }) -> (),\n\tCancel: (self: { read __quadTimedGate: true }) -> (),"),
    # Context
    ("\tSet: <T>(self: Context, provider: Provider<T>, value: T) -> Context, -- 이 가방을 변경, self 반환\n\tGet: <T>(self: Context, provider: Provider<T>) -> T, -- 없으면 에러(사용자 결정)\n\tPeek: <T>(self: Context, provider: Provider<T>) -> T?, -- 없으면 nil — 있는지 확인용",
     "\tSet: <Self, T>(self: Self, provider: Provider<T>, value: T) -> Self,\n\tGet: <Self, T>(self: Self, provider: Provider<T>) -> T,\n\tPeek: <Self, T>(self: Self, provider: Provider<T>) -> T?,",
     "\tSet: <T>(self: { read __quadContext: true }, provider: Provider<T>, value: T) -> Context,\n\tGet: <T>(self: { read __quadContext: true }, provider: Provider<T>) -> T,\n\tPeek: <T>(self: { read __quadContext: true }, provider: Provider<T>) -> T?,"),
    # Source<T>
    ("\tSet: (self: Source<T>, v: T) -> Source<T>,",
     "\tSet: <Self>(self: Self, v: T) -> Self,",
     "\tSet: (self: SourceMarker<T>, v: T) -> Source<T>,"),
    ("\tSetIfChanged: (self: Source<T>, v: T) -> Source<T>,",
     "\tSetIfChanged: <Self>(self: Self, v: T) -> Self,",
     "\tSetIfChanged: (self: SourceMarker<T>, v: T) -> Source<T>,"),
    ("\tSetAndDispose: (self: Source<T>, v: T) -> Source<T>,",
     "\tSetAndDispose: <Self>(self: Self, v: T) -> Self,",
     "\tSetAndDispose: (self: SourceMarker<T>, v: T) -> Source<T>,"),
    ("\tEmit: (self: Source<T>) -> Source<T>,",
     "\tEmit: <Self>(self: Self) -> Self,",
     "\tEmit: (self: SourceMarker<T>) -> Source<T>,"),
    # Tag
    ("\tAdded: (self: Tag, names: TagNames?) -> Tag, -- nil = nothing to add (2026-09-21) — `tag:Added(if cond then \"x\" else nil)`\n\tRemoved: (self: Tag, names: TagNames?) -> Tag,\n\tContains: (self: Tag, ...string) -> boolean, -- all present; vararg (`H-468`)\n\tApply: <U>(self: Tag, factory: (Tag) -> U) -> U,",
     "\tAdded: <Self>(self: Self, names: TagNames?) -> Self,\n\tRemoved: <Self>(self: Self, names: TagNames?) -> Self,\n\tContains: <Self>(self: Self, ...string) -> boolean,\n\tApply: <Self, U>(self: Self, factory: (Self) -> U) -> U,",
     "\tAdded: (self: TagMarker, names: TagNames?) -> Tag,\n\tRemoved: (self: TagMarker, names: TagNames?) -> Tag,\n\tContains: (self: TagMarker, ...string) -> boolean,\n\tApply: <U>(self: TagMarker, factory: (Tag) -> U) -> U,"),
    # Attr
    ("\tNameMap: (self: Attr) -> { [string]: any },",
     "\tNameMap: <Self>(self: Self) -> { [string]: any },",
     "\tNameMap: (self: AttrMarker) -> { [string]: any },"),
    # Modifier (Apply is already `self: any`)
    ("\tPeek: <T>(self: Modifier, key: string) -> ModifierFieldOut<T>?,",
     "\tPeek: <T, Self>(self: Self, key: string) -> ModifierFieldOut<T>?,",
     "\tPeek: <T>(self: ModifierMarker, key: string) -> ModifierFieldOut<T>?,"),
    ("\tOverridden: (self: Modifier, ...any) -> any,",
     "\tOverridden: <Self>(self: Self, ...any) -> any,",
     "\tOverridden: (self: ModifierMarker, ...any) -> any,"),
    ("\tAs: <T>(self: Modifier, name: string?) -> T,",
     "\tAs: <T, Self>(self: Self, name: string?) -> T,",
     "\tAs: <T>(self: ModifierMarker, name: string?) -> T,"),
]
gen = apply(BASE, [(o, g) for o, g, _ in TRIPLES])
mark = apply(BASE, [(o, m) for o, _, m in TRIPLES])
(A / "variants/v2-generic-self.luau").write_text(gen)
(A / "variants/v2-marker-self.luau").write_text(mark)
print("ok")
