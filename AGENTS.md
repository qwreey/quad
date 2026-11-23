# quad - entry point for external models (Gemini `agy`, OpenAI `codex`)

<!-- This file holds no knowledge; it only points at the canonical sources. Keep it under 6KB. Role and reporting
     rules are added by the delegate skill's preamble on every run, so they are not written here. -->

quad is a DOMless UI renderer library for Roblox, written in Luau (packages `quad-base`, `quad-roblox`, `quad-types`,
`quad-roblox-types`, `quad-error`, `type-version-check`, kits under `kits/`, user docs under `docs/`). The main worker
is a Claude session; you were called to give a different view on a narrow question.

## Canonical sources - the only standard of judgment

The rules originate below; if this file disagrees, they win.

- `CLAUDE.md` and the files it imports with `@`: `.claude/conventions.md`, `.claude/project-context.md`, `.claude/todos.md`.
- `.claude/rules/*.md`: follow the rule whose `paths:` header matches the file you touch.
- Design sources: `.claude/base/` (start with `.claude/base/architecture.md`); it wins over every other record.
  Type-system limits measured in this repo: `.claude/base/typing-limits.md`.
- User docs (what a library user is promised): `docs/reference/` (stability and "observed, not a contract" rules are
  in `docs/reference/00-index.md`), tutorial `docs/getting-started/`.
- Shared Luau knowledge (read-only): `/code/Projects/qwreey-harness/packs/luau-kb/AGENTS.md`.

## Already known - do not raise again

- Review ledgers: `.claude/qa-request/` (list in its `README.md`; findings are numbered `H-nnn`, user questions `Qnnn`).
- Open user questions: `.claude/question.md` and `.claude/plan/` (decisions answered are in `.claude/archive/plan/decisions/`).
- Reversed or rejected designs: `.claude/archive/`. Dead approaches that must not be re-proposed are listed in
  `.claude/project-context.md` ("함정" section).
- Known type-checker limits: `.claude/base/typing-limits.md`.

## Checks

The verdict is the exit code, never a count of "PASS" lines.
- Full: `./scripts/test.sh` (it runs `scripts/relink.sh` first: the `luau` CLI cannot follow the pesde symlinks, so
  plain `luau`/`luau-analyze` without it silently types modules as `any`). Kits: `kits/<kit>/test/run.sh`.
- Types: `mise exec -- luau-lsp analyze --flag:LuauSolverV2=true` with the limit flags and `--definitions` exactly as
  `scripts/test.sh` passes them; without the limit flags real errors can disappear behind "too complex".
- Format: `mise exec -- stylua .` from the repository root only (from a subfolder `f<<T>>` becomes a shift).
- Docs records: `python3 .claude/tools/doc-check.py`.
- Probes go under your task folder; a probe that requires repo packages uses relative requires such as
  `require("../../quad-base/src")` from its own location.

## Repository-specific cautions

- `luau_packages/` and `roblox_packages/` are installed, not committed: run `mise exec -- pesde install` in a fresh
  worktree before any check.
- Anything about the Roblox engine (signals, Destroy, tweens, Studio Script Analysis) needs Studio to confirm; a CLI
  mock result is "estimated" for engine behavior.
- `.claude/audit/` and `.claude/session/` are snapshots: true at their date, not current design.
- Comments in `.luau` are English with a reason and an optional `-- Ref:` tail (`.claude/rules/source-comments.md`).

## When asked for a full audit

Read `.claude/qa-request/external-review-entry.md` first and follow it.
