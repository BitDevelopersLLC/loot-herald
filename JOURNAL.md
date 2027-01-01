# Loot Herald: Journal

Append-only work log. Newest entry at the bottom. The last entry's **Last
working intention** is where the next session picks up.

Entries before 2026-12-07 were kept in `ClaudeLog.md`. That file is now frozen
as history, and new entries go here.

## 2026-11-13: v0.1.0 built, moved to bigweb, published to GitHub

**What changed:**
- Built the addon (first called "WoW Dungeon Drop", renamed to Loot Herald):
  28 class/spec/role profiles, item reading (API plus tooltip), slot
  comparison, armor and weapon rules, role picker, roll alerts, tooltip line,
  settings, `/lh` commands, the "why" line, the group check, the BoE reminder,
  hit cap awareness, and the opt-in Need announcement.
- Maintenance system: game version watcher (`tools/check_game_version.py` plus
  `game-watch.yml`), `/lh selftest`, `ns.DATA_REVIEWED_FOR`, Dependabot.
- Moved the project from Dropbox/Windows to bigweb at
  `/mnt/bigdata/projects/loot-herald`. Committed v0.1.0 and created the public
  repo `BitDevelopersLLC/loot-herald`.

**Why:** First release of the addon for WoW Forever (launched 2026-11-04).

**Decisions made:** Name "Loot Herald" (trademark-checked), MIT license, public
repo. bigweb is the only working copy. See `ClaudeLog.md` for details.

**Tests run:** 893 Lua checks and 5 Python tests pass. Not yet tested in game.

**Last working intention:** Link the addon into AddOns on the gaming PC and
test it in game.

## 2026-12-07: Data review for WoW Forever 1.60.1 → v0.2.0

**What changed:**
- Added `TODO.md` and `JOURNAL.md`. `ClaudeLog.md` is frozen; CLAUDE.md now points logging here.
- Item reading (`Data/TooltipPatterns.lua`, `Core/ItemReader.lua`):
  - Forever tooltips use decimal percents ("by 1.5%"). The old `(%d+)%%`
    patterns missed them, so tooltip Hit/Crit/Dodge/Parry/Block were not read.
  - Added Expertise and Haste, the legacy capitalised crit wordings, "Restores
    +N mana", bare "N mana per 5 sec", "+N Block Value", and "spell damage and
    healing by up to N".
  - The "healing done by up to X and damage done by up to Y" line now yields
    both values (new `stat2` pattern field).
  - A percent read from the tooltip now beats the API value. Ratings convert at
    10 per 1% (was 14).
- Hit cap defaults changed from 9/16 to 8/17. New `ns.MigrateDB` with
  `dbVersion`, called from ADDON_LOADED, moves saved settings still on the old
  9/16 defaults.
- `Data/Profiles.lua` weights updated (full list in CHANGELOG 0.2.0). Ret Paladin
  now has an explicit `hitCapType = "melee"`, because SP 1.1 would otherwise
  make it a caster for the hit cap.
- Version bumped to 0.2.0 in the TOC; CHANGELOG entry added. TESTING-IN-GAME §3
  has new checks.

**Why:** The owner has used the addon in game and wants to release an updated
version. The data dated from launch day (Nov 4). Since then Forever has shipped
5 builds (up to 1.60.1.71309), hotfixes (Stamina 15 HP/point, Hunter nerfs,
Balance rework, Prot Paladin Spell Power), and a new Expertise stat.

**Decisions made:**
- Sources: Blizzard's hotfix page (news 24315281) and the Dec 4-7 class tuning
  forum post as primary. Method.gg, Wowhead Forever and Warcraft Tavern for stat
  priorities; most say "WIP".
  - Bear weights adopt Method's EP values.
  - Hit caps 8/17 are community numbers; Blizzard hasn't published any.
- Raid-boss caps chosen over dungeon (+2) caps, matching every guide. A
  per-instance option is queued as P3.
- The settings migration only changes saved caps that equal the old defaults.
  A player who deliberately typed 9/16 will be moved too; accepted.
- Expertise is weighted but has no cap logic yet (P2).
- The Dec 7 tuning (Paladin, Rogue, Priest, Shaman, Druid) was not confirmed live
  at review time. Weights only take its direction lightly; re-check is queued.

**Tests run:** `bash tools/run-tests.sh`. Baseline 893 Lua + 5 Python passed;
after the changes 990 Lua + 5 Python pass. Added tests for every new tooltip
wording, the healing+damage split, the percent-vs-rating merge, the Expertise
and Haste API keys, Forever weight invariants, and the migration. Nothing in
this release has been tried in game yet.

**Last working intention:** Owner approves the commit and push. Then test the
v0.2.0 item reading in game (TODO P1), then tag `v0.2.0` and publish
(CurseForge/Wago not set up yet; LAUNCH-CHECKLIST §4).

## 2026-12-07: CurseForge release pipeline and weekly review agent

**What changed:**
- `ci.yml` release job now uses BigWigsMods/packager v2.7.0. `.pkgmeta` packages
  only the `LootHerald/` folder (plus README, LICENSE, CHANGELOG).
- A push to `main` with a new `## Version` tags and publishes (GitHub release
  plus CurseForge). It's gated by the repo variable `AUTO_RELEASE` (not set yet).
- `docs/WEEKLY-REVIEW.md` describes the weekly process. LAUNCH-CHECKLIST §4 and
  MAINTENANCE.md are updated.
- Created a claude.ai routine "Loot Herald weekly data review"
  (trig_01Lyq1NhfvEySubwYePxVrGC). It runs Wednesdays at 14:00 UTC (6am PST),
  on Sonnet 5.5, with no connectors. It follows WEEKLY-REVIEW.md and only opens
  PRs or comments on the "Weekly review log" issue.

**Why:** The owner wants to publish on CurseForge and have Claude review the
data weekly, with updates flowing to CurseForge.

**Decisions made:**
- Merging a PR is the owner's release approval. The agent can never merge, tag
  or publish, which keeps the project rule "publish only with the owner's OK".
- Packager pinned to v2.7.0, because the floating v2 tag predates correct
  Forever game-version mapping. Dependabot will propose bumps.
- AUTO_RELEASE stays off until the in-game check of v0.2.0 and the CurseForge
  setup are done.
- A local dry run of the packager was not done (running the downloaded script
  was blocked). Its source was read instead; the first real CI release will
  confirm it.

**Tests run:** 990 Lua + 5 Python pass. Workflow YAML parses. The release job
hasn't run yet (it's gated).

**Last working intention:** Owner steps: create the CurseForge project, then I
add `## X-Curse-Project-ID` to the TOC. The owner sets the `CF_API_KEY` secret,
does the in-game check of v0.2.0, then sets `AUTO_RELEASE=true` and pushes, and
v0.2.0 publishes. Check the first weekly run on 2026-12-09.

## 2026-12-08: CurseForge project linked, v0.2.0 verified in game

**What changed:**
- The owner created the CurseForge project (ID 1859943, slug `loot-herald`).
  `## X-Curse-Project-ID: 1859943` is in the TOC, and the README links to CurseForge.
- Added the `CF_API_KEY` repo secret. The first attempt through `!` saved an
  empty value (no keyboard input); the owner then set it in the GitHub website.
- Added `docs/logo.png` (original Midjourney art) and `docs/logo-400.png`
  (CurseForge requires a 400x400 avatar).
- Read CurseForge's moderation policy. Added its "Fair Play" rule (no trivial
  updates) to WEEKLY-REVIEW.md.
- Settings chosen: third-party distribution on, CurseForge automatic packaging
  off (our CI does the packaging).

**Why:** Get v0.2.0 published on CurseForge.

**Decisions made:** Enable `AUTO_RELEASE` only after the in-game check. That
check passed today.

**Tests run:** 990 Lua + 5 Python pass. In game (owner): `/lh debug` shows a
decimal Hit item as HIT 1.5 and Edgemaster's Handguards as EXPERTISE 1.

**Last working intention:** Once `AUTO_RELEASE=true`, this push makes CI tag
v0.2.0, create the GitHub release and upload to CurseForge. Watch that run.
Then check the weekly agent's first run on 2026-12-09.

## 2026-12-08: v0.2.0 released to GitHub and CurseForge

**What changed:**
- First auto-release: CI tagged v0.2.0, but the packager logged "Found future
  tag, not packaging". It skips a branch push whose commit has a tag and
  expects the tag push to start its own run, but tags pushed with GITHUB_TOKEN
  start no workflow.
- Fix (`ci.yml`): a new `tag` job, on pushes to main, tags the TOC version,
  then runs `gh workflow run ci.yml --ref v<version>`. The `release` job runs
  only on tag refs. Added the `workflow_dispatch` trigger.
- With the owner's OK, deleted the empty v0.2.0 tag (no release, nothing
  published) so CI could re-create it on the fixed commit.
- The release run then succeeded. It uploaded `LootHerald-v0.2.0-forever.zip`
  to CurseForge project 1859943 under game version 1.60.1 ("version-forever"
  build), and created the GitHub release
  https://github.com/BitDevelopersLLC/loot-herald/releases/tag/v0.2.0
- The owner created a `protect main` ruleset (block force pushes, restrict
  deletions). I checked it: active, default branch, those two rules only.

**Why:** Publish v0.2.0 after the in-game check passed.

**Decisions made:** No pull-request or status-check requirement on `main`.
The game watcher and these sessions push straight to `main`.

**Tests run:** CI tests green on every run. Checked the zip's contents: a
single `LootHerald/` folder with the addon, README, LICENSE and CHANGELOG
(no docs, tests or tools). The TOC has Interface 16001, Version 0.2.0 and the
Curse ID.

**Last working intention:** Wait for CurseForge moderation to approve the
project. Check the weekly agent's first run on 2026-12-09 (it should find the
Dec 7 tuning and the Dec 9 raid opening). Remaining launch items:
screenshots, then promotion (LAUNCH-CHECKLIST §3 and §6).

## 2026-12-09: Weekly review fixed, Dependabot bumps, Expertise caps, Dec 7-8 weight check

**What changed:**
- The first weekly review (14:07 UTC) found nothing to change but couldn't log
  it: GitHub returned 403 on creating an issue. The Claude GitHub App was never
  installed on the BitDevelopersLLC account, so cloud runs could clone the
  public repo but not write. That also means a run that needed to could not
  have pushed a branch or opened a PR. The owner installed the app (only
  loot-herald, issues and PRs read/write) and linked it in claude.ai.
- Cloud environment network access: still "Limited", plus Blizzard forums/news,
  worldofwarcraft.blizzard.com, us.patch.battle.net, Wowhead and Warcraft
  Tavern. Package managers allowed. A manual test run at 21:06 UTC created
  issue #6 "Weekly review log" (label weekly-review) and logged to it.
- Applied Dependabot PRs #1, #2 and #4 as one commit (checkout v7,
  gh-actions-lua v13, setup-python v7). CI and a manual game-watch run were
  green, and Dependabot closed the PRs.
- Expertise caps (`Scoring.ApplyExpertiseCap`, `Compare.ExpertiseCapFor`,
  `Compare.EquippedStat`): full value up to 6.5% (boss dodge). Tanks get half
  value up to 14% (boss parry), then nothing; melee DPS get nothing past 6.5%.
  New settings `expertiseCap`, `expertiseSoftCap`, `expertiseHardCap` and
  `expertiseBonus`, plus `/lh expcap`, an options checkbox and a why-text note.
  These are in CHANGELOG under "Unreleased".
- Re-checked the weights against Blizzard's rolling hotfix article (Dec 7 and
  Dec 8 sections; there is no Dec 9 section). WEEKLY-REVIEW.md now names that
  article directly, because the 21:06 run's searches missed Dec 8.

**Why:** The owner asked for the Dependabot PRs, then Expertise caps, then the
weight re-check. They had also received a push notification from the weekly run
saying it couldn't log.

**Decisions made:**
- Expertise is split by role, not the TODO's flat "half past 6.5%": bosses
  can't parry attacks from behind, so for melee DPS it is worth nothing past the
  dodge cap. The 6.5/14 numbers are community values. Blizzard hasn't published
  any.
- Dependabot bumps landed as one direct commit rather than three merges. #1 and
  #4 were tested against the pre-release-job workflow, and they would conflict
  on adjacent lines after #2.
- Dec 7-8 changes are ability damage, threat, talent, pet and consumable
  changes. None changes gear-stat value with published numbers, so there is no
  weight change and no version bump (the Fair Play "no trivial updates" rule).
  The small possible effects are queued as P3.
- The owner gave a standing OK to commit and push after green tests. Recording
  it in this project's CLAUDE.md was blocked by Claude's auto-mode safety check
  (an agent may not loosen its own rules). The owner needs to edit the
  CLAUDE.md "Commit, push or publish" bullet themselves. Publishing (a
  `## Version` bump) still needs an OK each time.

**Tests run:** `bash tools/run-tests.sh`: 990 Lua + 5 Python at the start, now
1021 Lua (31 new Expertise cap tests) + 5 Python, all passing. CI on the push
passed, and a manual game-watch run passed. The Expertise cap hasn't been tried
in game yet.

**Last working intention:** In game, check the Expertise cap (TODO Test P2) and
the healing+damage line. When happy, bump the TOC to 0.3.0 with the owner's OK
to release the Expertise caps. Next weekly run is 2026-12-16 06:00 Pacific:
check that it reads the rolling hotfix article. Then screenshots and promotion
(LAUNCH-CHECKLIST §3 and §6).

## 2026-12-09: Review agent switched to daily, publishing on its own

**What changed:** `docs/WEEKLY-REVIEW.md` is now `docs/DAILY-REVIEW.md`. The
routine (trig_01Lyq1NhfvEySubwYePxVrGC, renamed "Loot Herald daily data
review") runs every day at 06:00 Pacific. It pushes to `main` and bumps the
version, which publishes, when the rules allow. MAINTENANCE.md is updated to
match.

**Why:** The owner asked for daily checks and fully automatic updates and
releases.

**Decisions made:** The owner chose fully automatic publishing over a PR or a
manual release step. Guardrails:
- Tests gate the push and the CI tag job.
- A release needs a real player-visible change, and the newest tag must be at
  least 3 days old, except for fixes to breakage.
- Changes needing an in-game check, a new interface number, new specs or
  changes to many profiles go to a PR.
- The agent sends a push notification after every publish or CI failure.
- On a day with no change it pushes nothing, and it comments on issue #6 only
  on Wednesdays.
- The unreleased Expertise caps will ship with the first release the agent
  makes.

**Tests run:** `bash tools/run-tests.sh`: 1021 Lua + 5 Python pass. Docs-only
change.

**Last working intention:** First daily run is 2026-12-10 06:00 Pacific. Check
its log: did it fetch the hotfix article? If it had a change, was the push to
`main` accepted? Cloud sessions might refuse it; the fallback is a PR.

## 2026-12-09: Launch — store text, screenshots, forum and Reddit posts

**What changed:**
- `docs/STORE-PAGE.md` holds the short and long descriptions, the screenshot
  shot list and the post drafts. The README has a Privacy section and a
  screenshot. The launch checklist ticks are up to date.
- The owner took four in-game screenshots. Copies are in `docs/screenshots/`
  (the packager ignores that folder); the raw `media/` folder is gitignored.
  They're uploaded to the CurseForge gallery. CurseForge has approved the
  project and it is public (v0.2.0, 5 downloads).
- Blizzard forum post (US, WoW Forever):
  https://us.forums.blizzard.com/en/wow/t/loot-herald-a-free-addon-that-tells-you-when-a-drop-is-an-upgrade-for-your-role/2444943
  New accounts can't post links, so it tells readers to search CurseForge.
- r/wow post, written by the owner.

**Why:** LAUNCH-CHECKLIST §3 and §6.

**Decisions made:**
- r/wow bans AI-written text and art and requires disclosing AI use in addons.
  The owner wrote the post themselves and disclosed Claude-written code, the
  daily AI review agent, the Midjourney logo and AI-drafted store text.
  Character names were blurred (`media/reddit/`).
- The alert screenshot shows a real bug: the default alert position overlaps
  the game's big centre-screen text. It's queued as a P2 bug, and the alert
  shot will be retaken after the fix.
- The screenshot confirmed the HEAL half of the healing+damage line in game.

**Tests run:** 1021 Lua + 5 Python pass. Docs-only changes.

**Last working intention:** Launch §6 next: WoWUIDev Discord and WoW Forever
community Discords, then roundup writers. Add links to the forum post once the
account may post them. Fix the alert overlap. In-game check of the Expertise
caps before the daily agent ships them. Check the first daily-review run
(2026-12-10).

## 2026-12-10: Reddit feedback → v0.3.0 scoring rework (unreleased)

**What changed:**
- Paused the daily agent's publishing (`docs/DAILY-REVIEW.md` notice) until v0.3.0 ships.
- **Simulator-based weights.** `tools/sim_weights.py` converts the presets of
  the open-source Forever simulator (wowsims/forever, MIT, commit 0bc8bf0)
  into `Data/SimWeights.lua`: per 1% for percent stats (Hit/Haste/Expertise
  10, Crit 14, Dodge 12, Parry 15, Block 5 rating per 1%), main stat = 1,
  negative noise dropped. 18 of 28 profiles use it (`sim = true`, plus
  `extra = { STA = 0.1 }` for survival). Mage, Warlock, Holy/Prot Paladin,
  Resto Shaman and Resto Druid stay hand-set and labelled.
- **Healing/damage split.** "Damage and healing by up to N" becomes HEAL N +
  SPDMG N in `ItemReader.Merge`; the combined SP weight is gone.
- **Weapons.** Off-hand weapon DPS counts as OHDPS. A one-hander vs a
  two-hander is paired with the best bag off-hand; an off-hand drop with the
  best bag one-hander.
- **Percent of the whole character** (`Compare.CharacterScore`), default
  threshold 0.5%, "+x% overall" wording. MigrateDB v3 (threshold 3 → 0.5, SP
  overrides → HEAL/SPDMG).
- API ratings convert per stat; Spell Piercing read; group check compares
  with the best profile's score.
- CREDITS.md (Reddit commenters, wowsims MIT notice), README scoring section
  rewritten (incl. what weights can't do), CHANGELOG, SIM-REVIEW.md,
  MAINTENANCE.md, TESTING-IN-GAME §7.
- New routine trig_01KoJkr7NG7cJ9t44YmdpqdK "Loot Herald simulator review",
  1st and 15th at 07:00 Pacific, PR-only. Connectors cleared.

**Why:** The r/wow launch post was removed as AI content. Two commenters gave
specific feedback: the why line showed +14 Spell Power where the real gain
was +3, and fixed stat weights mislead (they pointed to sims, and to the
one-hand vs two-hand comparison in our screenshot). Research confirmed both
and found more: off-hand weapon DPS counted at full value, several Hit
weights far off (Fury 17 vs simulator 7.7), per-stat rating rates ignored.

**Decisions made:**
- The simulator is the source of truth for weights where it has a preset;
  the addon can't sim mid-roll, so it uses the simulator's weights and says
  plainly what they can't do. Raidbots' own guidance supports weights for a
  quick "is this maybe an upgrade" check.
- The simulator's Stamina for DPS/healers is ~0; we lay 0.1 on top for
  dungeon survival, labelled as not from the simulator.
- Hunter BM/MM use the ranged "Turret" preset, SV the "Weave" one; priest
  healers the "Single-Target" presets (dungeons heal one tank).
- foreverdb says 10 health per Stamina; the simulator says 15 (EV-0245), as
  our Dec 1 hotfix note did. Kept 15.
- Reddit reply: r/wow bans AI-written text, so the owner writes it. Talking
  points: (1) you were right about +3 vs +14: Forever items carry healing and
  damage separately and the addon showed them as one; fixed, and the why line
  now matches the game's own comparison; (2) agreed weights aren't sims: the
  weights now come from the wowsims Forever simulator, the percent is of
  your whole gear, and the README says to sim for close calls; (3) the 1H vs
  2H screenshot comparison was a real bug: one-handers are now paired with
  your best bag off-hand, and off-hand weapon DPS is weighted properly;
  (4) credited in CREDITS.md if they'd like (ask for their preferred name).

**Tests run:** `bash tools/run-tests.sh`: 1487 Lua + 14 Python pass (new:
the Reddit screenshot's exact items, pairing, off-hand DPS, whole-character
percent, migration, rating conversion, Spell Piercing, converter tests). CI
green on main (9eb4690).

**Last working intention:** The owner runs docs/TESTING-IN-GAME.md §7 (and the
Expertise cap check) in game. If good: bump `## Version` to 0.3.0, rename
`## Unreleased`, remove the publishing-pause notice from DAILY-REVIEW.md,
and push (auto-publishes). Add the commenters' usernames to CREDITS.md when
the owner sends them. Check the first simulator review on 2026-12-15.


## 2026-12-10 (later): healer weights cross-checked, v0.3.0 released

**What changed**
- A third r/wow commenter said stat weights miss healer mana (Spirit, Mp5)
  and tank priorities. Checking turned up a real gap: the simulator's Priest
  presets value Intellect at 0.2-0.35 and Mp5 at 0.4-0.6 Healing, while
  three published mana-limited Forever sims (Swing Timer, Dec 10; Naowh,
  Dec 2; SixtySim, Dec 6) put Intellect at about 2-4 and Mp5 at 1.5-4.
  Our hand-set healers had Int 0.6-1.0.
- All five healers (Holy Paladin, Disc/Holy Priest, Resto Shaman, Resto
  Druid) now sit near the middle of those sims, with a `source` field and
  the sims' numbers in comments. Priests no longer use the simulator presets
  (still tracked by tools/sim_weights.py). Generic healer raised to match.
- Mage and Warlock Hit/Crit/Int re-set from Swing Timer + Naowh (Mage Hit
  15, Affliction Hit 7, Warlock Crit 8.5-10). Prot Paladin Expertise 8 → 12.
- `/lh weights` prints the profile's source line.
- Alert default anchor moved from TOP -160 to TOP -235, below the
  RaidWarningFrame "roll NEED!" text (P2 bug).
- Docs: SIM-REVIEW §3b (re-read the cross-check sites; change only when two
  agree by >20%), README/CHANGELOG/CREDITS, TESTING-IN-GAME §7 additions.
- Released: `## Version` 0.3.0, CHANGELOG section dated. The daily agent's
  publishing pause stays until the owner confirms the in-game test.

**Why** The owner asked to "improve everything possible", run tests, and
update the live repo so they can install from CurseForge and test.

**Decisions made**
- Use the middle of the sims, rounded slightly conservative, never one
  site's numbers wholesale. Drop wowsims' Priest healer presets because they
  never run out of mana (Naowh notes the same failure mode).
- Owner explicitly approved publishing this release in this session.
- Kept the daily pause: a bad v0.3.0 shouldn't get auto-follow-up releases
  until the owner has tested it.

**Tests run** `bash tools/run-tests.sh`: 1520 Lua + 14 Python pass (new:
healer Int/Mp5 range, "25 Int beats 10 Healing", mage hit, tracked-only
priest presets). `luac -p` on every addon file.

**Last working intention** Owner updates from CurseForge and runs
TESTING-IN-GAME §7 + the Expertise cap check. If good, remove the pause
notice in DAILY-REVIEW.md. Add commenters' names to CREDITS.md when sent.
Check the first simulator review on 2026-12-15.

## 2026-12-10 (late): credit declined; test doc fix
- The r/wow commenter declined to be named ("no name on AI content").
  CREDITS.md keeps the anonymous "r/wow player" entries; username TODOs
  dropped.
- TESTING-IN-GAME §7 said `/lh reset`; the command is `/lh resetpos`. Fixed.
- Last working intention: unchanged — owner runs §7 on v0.3.0.


## 2027-01-01 — Simulator review: Ret, Hunter and Prot Warrior weights moved

**What changed**
- `tools/sim_weights.py`: simulator renamed the Enhancement Shaman and Balance
  Druid presets to "Pre-Raid BiS" (the tool failed with "Pre-BiS not found");
  `SPECS` fixed. Added PALADIN_PROT ("Pre-BiS - Balanced", Armor reference) as
  tracked-only, like the healers.
- `Data/SimWeights.lua` regenerated from wowsims/forever ecea46556 (was 0bc8bf0).
  16 weights moved >10%: Hunter BM/MM Haste 7.1 → 8.4 and RDPS 3.29 → 2.63;
  Hunter SV DPS 2.93 → 0 and RDPS 1.63 → 0.31; Ret Haste 14.7 → 8.61, Hit
  32.3 → 28, Crit 16 → 14.3, Int, Spell Power, Spell Piercing down; Prot
  Warrior Def/Dodge/Parry down about 18%.
- Causes (simulator log): Ret — 6b4aa4b5e/a761a505e/523c3efee (Unsealed Wrath
  EPs and P1 BiS updated); Hunter — 2b40d91d6 (haste EP measured with the pet
  taking it), 77e90b066 (SV turret build has its own haste EP), bbc3e148d (each
  build loads its weights); Prot Warrior — 2ba0ebcd6/9576f5914 (new BiS gear
  and Umbrinoth encounter). Not verified beyond commit titles.
- Game rules checked, no differences: rating per 1%, hit caps (8 / 17),
  expertise 6.5, off-hand half damage. Health per Stamina is 15 in the
  simulator (EV-0245); Loot Herald has no comment recording it. No new
  presets for Mage, Warlock, Holy Paladin, Resto Shaman/Druid.
- New: a Protection Paladin simulator preset (Dec 29). Not used: it weighs
  Stamina at 0.3 Armor and Dodge/Parry far above Defense. Owner decides.

**Why** Scheduled twice-monthly simulator review.

**Decisions made** Tracked Prot Paladin only. Did not bump the version or publish.

**Tests run** `bash tools/run-tests.sh`: 1518 Lua + 14 Python pass.

**Last working intention** Owner checks `/lh weights` on Ret/Hunter/Prot Warrior
in game, merges the PR, and decides on the Prot Paladin preset.

## 2027-01-01 (later): released 0.3.1 on the owner's OK
- Owner approved automatic release of simulator re-syncs (they can't check
  weights in game; the changes are frequent). Added a smoke test covering all
  profiles (finite weights, evaluate never crashes): 1939 Lua + 14 Python pass.
- `## Version` 0.3.1, CHANGELOG dated, PR #7 merged; CI tags and publishes.
- SIM-REVIEW.md now records the release policy. DAILY-REVIEW.md pause notice
  left alone (owner only spoke about simulator reviews).
