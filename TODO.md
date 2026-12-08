# Loot Herald: TODO

Format: `- [ ] **P#** title — context (added YYYY-MM-DD)`. `[~]` = in progress.
P0 blocking, P1 next, P2 planned, P3 someday.

## Bug
- [ ] **P2** In game, check the healing+damage line (HEAL = X, SPDMG = Y) on a Forever healing item — not yet confirmed (added 2026-12-08)

## Feature
- [ ] **P2** Expertise caps — value drops by about half past the 6.5% soft cap and is worth nothing past 14%; currently uncapped (added 2026-12-07)
- [ ] **P2** "Spell Piercing" stat (replaces Spell Penetration) — tooltip wording unknown; get an item's text with `/lh debug` (added 2026-12-07)
- [ ] **P3** Dungeon vs raid hit caps — 5-player bosses (+2) need about 6% melee, raids 8%; could switch automatically by instance type (added 2026-12-07)
- [ ] **P3** Subtlety dagger preference — Hemorrhage does 210% weapon damage with a dagger since Dec 7 tuning (added 2026-12-07)

## Refactor

## Docs
- [ ] **P2** Re-check weights after the Dec 7 class tuning goes live and after raids open Dec 9 — confirm with Blizzard's hotfix page (added 2026-12-07)

## Test
- [ ] **P2** In-game regression pass after the data update — run `/lh selftest` and `/lh debug` on a caster and a melee character, following docs/TESTING-IN-GAME.md (added 2026-12-07)

## Infra
- [ ] **P2** Review and merge the open Dependabot PRs #1-#4 (checkout 7, setup-python 7, gh-actions-lua 13, action-gh-release 3) — run CI first (added 2026-12-07)
- [ ] **P3** Pin a Lua linter (luacheck) and wire pre-commit hooks — Rule 3/6; the project has none yet (added 2026-12-07)
- [ ] **P1** CurseForge go-live — owner creates the project and sets the CF_API_KEY secret; add `## X-Curse-Project-ID` to the TOC; set AUTO_RELEASE=true after the in-game check (LAUNCH-CHECKLIST §4) (added 2026-12-07)
- [ ] **P2** Check the first weekly review run on 2026-12-09 (routine trig_01Lyq1NhfvEySubwYePxVrGC) — did it open a PR or log to the issue correctly? (added 2026-12-07)
- [ ] **P3** Wago Addons project + WAGO_API_TOKEN secret (added 2026-12-07)

## Open questions

## Recently completed
- 2026-12-08: In-game check of v0.2.0 — decimal Hit reads 1.5 and Expertise reads 1 (owner).
- 2026-12-07: CurseForge project created (ID 1859943, slug loot-herald); CF_API_KEY secret set.
- 2026-12-07: CurseForge release pipeline (packager v2.7.0, .pkgmeta, AUTO_RELEASE gate) and weekly review routine created.
- 2026-12-07: Data review for WoW Forever 1.60.1 → v0.2.0 (parser fixes, Expertise/Haste, hit caps 8/17 with settings migration, weight updates).
- 2026-12-07: Added TODO.md and JOURNAL.md (Rule 1 and Rule 2); earlier history carried over from ClaudeLog.md.
- 2026-11-13: v0.1.0 committed and pushed to the public GitHub repo.
