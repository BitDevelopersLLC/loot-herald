# Loot Herald: TODO

Format: `- [ ] **P#** title — context (added YYYY-MM-DD)`. `[~]` = in progress.
P0 blocking, P1 next, P2 planned, P3 someday.

## Bug
- [ ] **P2** Default alert position overlaps the big centre-screen "roll NEED!" text (RaidWarningFrame) — seen in /lh test screenshot; move the default anchor lower or the text, then retake docs/screenshots/upgrade-alerts.png (added 2026-12-09)
- [ ] **P3** In game, confirm the SPDMG half of the healing+damage line on a caster DPS (HEAL half confirmed 2026-12-09: Hefty Battlehammer of Healing read as 34 Healing) (added 2026-12-08)

## Feature
- [ ] **P1** Healer mana-regen weights disagree: hand-set Holy Paladin / Resto Shaman / Resto Druid value 1 MP5 at 2.2-2.3 Healing, but the simulator's Priest presets value it at 0.19-0.6 (and Holy Paladin Int 1.0 vs Priest 0.3-0.35). Research which is right for Forever dungeon/raid lengths before v0.3.0, then align the three profiles (added 2026-12-10)
- [ ] **P2** Simulator weights for the 10 hand-set specs (Holy/Prot Paladin, Resto Shaman, Resto Druid, Mages, Warlocks): wowsims has gear + rotations for them but no published weights. Option: install Go in the project folder and compute weights with the simulator's own stat-weight run, or ask wowsims to publish them (added 2026-12-10)
- [ ] **P3** Watch for evidence on small Dec 7-8 effects not yet weighted: Hunter pets now take hit from the Hunter's ranged hit (Dec 8), Mutilate 100% weapon damage, lower Bear threat multipliers — change weights only if guides publish new numbers (added 2026-12-09)
- [ ] **P3** Confirm the in-game wording of "Spell Piercing" items — v0.3.0 reads the classic "Decreases the magical resistances..." line and guesses "spell piercing by N"; check with `/lh debug` (added 2026-12-07, updated 2026-12-10)
- [ ] **P3** Beast Mastery Hunter uses the simulator's ranged "Turret" preset, measured with MM talents — switch if the simulator adds a BM preset (added 2026-12-10)
- [ ] **P3** Dungeon vs raid hit caps — 5-player bosses (+2) need about 6% melee, raids 8%; could switch automatically by instance type (added 2026-12-07)
- [ ] **P3** Subtlety dagger preference — Hemorrhage does 210% weapon damage with a dagger since Dec 7 tuning (added 2026-12-07)

## Refactor

## Docs
- [ ] **P2** Owner: send the two r/wow commenters' usernames (and whether they want credit) — then add the names to CREDITS.md and the v0.3.0 CHANGELOG (added 2026-12-10)
- [ ] **P2** Owner: thank the two r/wow commenters in your own words (r/wow bans AI-written text) — talking points in the 2026-12-10 JOURNAL entry (added 2026-12-10)
- [ ] **P2** Launch §6: WoWUIDev Discord + WoW Forever community Discords, then roundup-writer pitches (drafts in docs/STORE-PAGE.md) (added 2026-12-09)
- [ ] **P3** Add CurseForge/GitHub links to the Blizzard forum post once the account may post links (added 2026-12-09)

## Test
- [ ] **P1** In game, run docs/TESTING-IN-GAME.md §7 (v0.3.0 scoring changes) — then bump to 0.3.0 to release, and remove the "PUBLISHING IS PAUSED" notice from docs/DAILY-REVIEW.md (added 2026-12-10)
- [ ] **P1** In game, check the Expertise cap (before the daily agent's first release ships it) — on a melee DPS with 6%+ Expertise, `/lh check` an Expertise item and confirm the "Expertise over the cap counts less" note; `/lh expcap` prints the caps (added 2026-12-09)
- [ ] **P2** In-game regression pass after the data update — run `/lh selftest` and `/lh debug` on a caster and a melee character, following docs/TESTING-IN-GAME.md (added 2026-12-07)

## Infra
- [ ] **P2** Check the first simulator review (2026-12-15 07:00 Pacific, routine trig_01KoJkr7NG7cJ9t44YmdpqdK): did the clone and `tools/sim_weights.py` work in the cloud? (added 2026-12-10)
- [ ] **P3** Daily agent: confirm a push to `main` (or a PR) works the first time it has a change — the first run (2026-12-10) had nothing to push (added 2026-12-10)
- [ ] **P2** Owner: replace the "Commit, push or publish only with the owner's OK" bullet in CLAUDE.md with the standing commit/push OK (publishing still asks) — Claude was blocked from editing it (added 2026-12-09)
- [ ] **P3** Pin a Lua linter (luacheck) and wire pre-commit hooks — Rule 3/6; the project has none yet (added 2026-12-07)
- [ ] **P3** Wago Addons project + WAGO_API_TOKEN secret (added 2026-12-07)

## Open questions

## Recently completed
- 2026-12-10: v0.3.0 scoring rework from Reddit feedback (not yet released): simulator-based weights (tools/sim_weights.py → Data/SimWeights.lua, 18 of 28 roles), healing/damage split, off-hand weapon DPS, one-hander + bag off-hand pairing, whole-character percent (threshold 0.5%), per-stat rating conversion, Spell Piercing, CREDITS.md, twice-monthly simulator review routine.
- 2026-12-10: First daily-review run checked: it fetched the hotfix article (Dec 9 section), found nothing relevant and pushed nothing.
- 2026-12-09: Weights re-checked against Blizzard's Dec 7 and Dec 8 hotfixes (Dec 7 tuning confirmed live; no Dec 9 section). Nothing changes gear-stat value enough to justify an update; no version bump. WEEKLY-REVIEW.md now points at the rolling hotfix article.
- 2026-12-09: Expertise caps — full value to 6.5% (dodge), tanks half value to 14% (parry), melee DPS nothing past 6.5%; `/lh expcap` + options checkbox. Not yet released.
- 2026-12-09: Weekly review fixed — Claude GitHub App installed on loot-herald (it had no write access, so it couldn't log or open PRs), Blizzard/Wowhead/Warcraft Tavern domains allowed; test run logged to issue #6.
- 2026-12-09: Dependabot bumps applied in one commit (checkout 7, gh-actions-lua 13, setup-python 7); PRs #1, #2, #4 closed; CI and game watcher green.
- 2026-12-08: v0.2.0 released — GitHub release + CurseForge upload (WoW Forever 1.60.1, file LootHerald-v0.2.0-forever.zip); CI release flow fixed to dispatch on the tag.
- 2026-12-08: In-game check of v0.2.0 — decimal Hit reads 1.5 and Expertise reads 1 (owner).
- 2026-12-07: CurseForge project created (ID 1859943, slug loot-herald); CF_API_KEY secret set.
- 2026-12-07: CurseForge release pipeline (packager v2.7.0, .pkgmeta, AUTO_RELEASE gate) and weekly review routine created.
- 2026-12-07: Data review for WoW Forever 1.60.1 → v0.2.0 (parser fixes, Expertise/Haste, hit caps 8/17 with settings migration, weight updates).
- 2026-12-07: Added TODO.md and JOURNAL.md (Rule 1 and Rule 2); earlier history carried over from ClaudeLog.md.
- 2026-11-13: v0.1.0 committed and pushed to the public GitHub repo.
