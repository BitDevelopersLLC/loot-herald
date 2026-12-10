# Daily data review (run by a scheduled Claude cloud agent)

Every morning a Claude Code cloud agent ("routine") clones this repo and
follows this file. It checks for WoW Forever changes, updates the addon when
the evidence supports it, and **publishes automatically**: a push to `main`
that bumps `## Version` in the TOC releases to GitHub and CurseForge (see
`.github/workflows/ci.yml`; the `tag` job runs only after the tests pass). The
owner approved automatic publishing on 2026-12-09, with the limits below.

> **PUBLISHING IS PAUSED (since 2026-12-10).** v0.3.0 reworked the scoring
> (simulator-based weights, healing/damage split, weapon fixes) and was
> released for the owner to test in game. Until the owner removes this
> notice: never bump `## Version`, and put any change on a
> `review/YYYY-MM-DD` branch with a pull request (step 5) instead of pushing
> to `main`. Everything else in this file still applies.

If you are the agent: read `CLAUDE.md`, the last entry of `JOURNAL.md`,
`TODO.md`, `docs/MAINTENANCE.md` and `CHANGELOG.md` first.

## 1. Find out what changed since the last review
- The last review date is in the newest `JOURNAL.md` entry whose title starts
  with "Daily review", "Weekly review" or "Data review". A day with no change
  leaves no journal entry, so also read the newest comment on the "Weekly
  review log" issue.
- Read Blizzard's posts since that date. Primary sources first:
  - https://news.blizzard.com/en-us/article/24315281 — Blizzard's single,
    rolling "WoW: Forever Hotfixes" article. Each day is added as a new dated
    section at the top, and the title changes to the newest date. Fetch it
    directly and read every section dated after the last review. Search
    results often show an older title and miss the newest days.
  - https://worldofwarcraft.blizzard.com/en-us/news (other WoW: Forever news)
  - https://us.forums.blizzard.com/en/wow/c/wow-forever/346 (blue posts, class tuning)
- Check the live game version: `python3 tools/check_game_version.py` (dry run).
- For stat priorities, use Wowhead Forever, Method.gg and Warcraft Tavern guides
  only as secondary sources, and note each guide's last-updated date. Many
  third-party Forever sites are low quality; don't rely on one alone.
- Check open GitHub issues for weight suggestions or `/lh selftest` reports
  (`gh issue list`).

## 2. Decide whether anything needs to change
Look for changes that affect:
- what a spec values (talents that convert stats, scaling changes, Stamina/Intellect formulas)
- hit caps, Expertise caps, or rating-to-percent conversion
- tooltip wording of item stats (`Data/TooltipPatterns.lua`)
- which classes can use armor types, weapons, shields or relics (`Data/ClassRules.lua`)
- new stats, new classes or specs, a new interface number

Ability damage, threat, pet, consumable, quest and profession changes usually
don't change what a gear stat is worth. Don't turn them into weight changes
unless a primary source or two independent guides give new numbers.

**If nothing relevant changed:** change no files and push nothing. On
Wednesdays only, add one comment to the "Weekly review log" issue (labelled
`weekly-review`) summarising the week's checks with source links. On other
days, stop without commenting.

## 3. Make the changes
- **Never hand-edit `Data/SimWeights.lua`.** It is generated from the Forever
  simulator by `tools/sim_weights.py`, and the twice-monthly simulator review
  ([SIM-REVIEW.md](SIM-REVIEW.md)) keeps it current. If a hotfix clearly
  changes what a simulated spec values, note it in the journal and TODO for
  the next simulator review. Hand-set profiles in `Data/Profiles.lua` (those
  without `sim = true`) may still be edited here.
- Edit only what the evidence supports. Keep weights simple and explain each
  change in a comment where it isn't obvious. Cite the source and date.
- If a saved setting's default changes meaning, add a `MigrateDB` step
  (`Core/Init.lua`) and bump `ns.DB_VERSION`.
- Add or update tests in `tests/run_tests.lua` for every change, then run
  `bash tools/run-tests.sh`. **All tests must pass.** If they don't and you
  can't fix the cause, push nothing; go to step 5 (needs the owner).
- If the game version changed, update `ns.DATA_REVIEWED_FOR` in `Data/Profiles.lua`.
- Add the change to `CHANGELOG.md` under `## Unreleased` (create it if
  missing), written for players.
- Append a `JOURNAL.md` entry titled `YYYY-MM-DD — Daily review: <headline>`
  using the Rule 2 format, and update `TODO.md`.

## 4. Decide whether to publish, then push to `main`
Publish (bump `## Version`) only when **all** of these hold:
- `## Unreleased` in `CHANGELOG.md` has a real change players would notice.
  CurseForge's moderation policy ("Fair Play") forbids re-uploads without
  changes and "minimal and/or nonfunctional changes" made to look active.
- The last release (the newest `v*` tag, `git tag --sort=-creatordate`) is at
  least 3 days old. Exception: a fix for something that is broken for players
  now (wrong verdicts, a Lua error, an item stat no longer read).
- Nothing in the change needs an in-game check (see step 5).

To publish: bump `## Version` in `LootHerald/LootHerald.toc` (patch, 0.2.**1**,
for data only; minor, 0.**3**.0, for new features), and rename
`## Unreleased` in `CHANGELOG.md` to `## X.Y.Z (YYYY-MM-DD)`. If you don't
publish, leave the version alone; the change waits in `## Unreleased` for the
next release.

Then commit on `main` (Conventional Commits: `fix:` for data corrections,
`feat:` for new stats or features) and `git push origin main`. Afterwards:
- Watch the CI run for that commit (`gh run list --branch main --limit 3`,
  `gh run watch <id>`). If you published, confirm the `tag` job and the tag's
  `release` run succeed.
- Send the owner a push notification: what changed, whether it was published
  and as which version, and the GitHub release link.
- If CI fails, send a push notification saying so with the run link. Don't
  try to force a release.

## 5. Things that need the owner (PR + notification, never publish)
Put these on a branch `review/YYYY-MM-DD`, open a pull request with an
"In-game checks before merging" checklist, and send a push notification:
- Anything that can only be confirmed in game (API rating vs percent, new
  tooltip wording you haven't seen in a `/lh debug` report).
- A new interface number, new classes or specs, or a change to many profiles
  at once (more than about a third of them).
- Tests failing for a reason you can't fix.

## Hard rules (always)
- Never add anything that rolls, loots or acts for the player.
- Never force-push, rewrite history, delete branches or tags, or create tags
  yourself (CI tags releases).
- Never change repository settings, variables or secrets, the license, the
  addon's name, or `.github/workflows/`.
- Never bump the version just to publish something.
