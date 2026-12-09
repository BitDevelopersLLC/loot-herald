# Weekly data review (run by a scheduled Claude cloud agent)

Every Wednesday a Claude Code cloud agent ("routine") clones this repo and
follows this file. It **never pushes to `main`, never tags and never
publishes.** It opens a pull request; the owner reviews it, tests in game if
needed, and merges. Merging a PR that bumps `## Version` publishes the release
to GitHub and CurseForge automatically (see `.github/workflows/ci.yml`).

If you are the agent: read `CLAUDE.md`, the last entry of `JOURNAL.md`,
`TODO.md`, `docs/MAINTENANCE.md` and `CHANGELOG.md` first.

## 1. Find out what changed since the last review
- The last review date is in the newest `JOURNAL.md` entry whose title starts
  with "Weekly review" or "Data review".
- Read Blizzard's WoW Forever hotfix page and any new hotfix or class-tuning
  posts since that date. Primary sources first:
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

CurseForge's moderation policy ("Fair Play") forbids re-uploads without
changes and "minimal and/or nonfunctional changes" made to look active. Never
bump the version just to publish something; a release must carry a real data
or code change that players would notice.

**If nothing relevant changed:** don't open a PR. Add one comment to the
"Weekly review log" issue (create it, labelled `weekly-review`, if missing)
saying what you checked, with source links, and stop.

## 3. Make the changes
- Edit only what the evidence supports. Keep weights simple and explain each
  change in a comment where it isn't obvious. Cite the source and date.
- If a saved setting's default changes meaning, add a `MigrateDB` step
  (`Core/Init.lua`) and bump `ns.DB_VERSION`.
- Add or update tests in `tests/run_tests.lua` for every change, then run
  `bash tools/run-tests.sh`. **All tests must pass.**
- If the game version changed, update `ns.DATA_REVIEWED_FOR` in `Data/Profiles.lua`.
- Bump `## Version` in `LootHerald/LootHerald.toc`: patch (0.2.**1**) for data
  only, minor (0.**3**.0) for new features.
- Add a `CHANGELOG.md` entry for the new version, written for players.
- Append a `JOURNAL.md` entry titled `YYYY-MM-DD — Weekly review: <headline>`
  using the Rule 2 format, and update `TODO.md`.

## 4. Open the pull request
- Branch `weekly-review/YYYY-MM-DD`, Conventional Commit messages (`fix:` for
  data corrections, `feat:` for new stats or features).
- PR title: `Weekly review YYYY-MM-DD: <headline> (vX.Y.Z)`.
- PR body:
  - what changed and why, each with a source link
  - **an "In-game checks before merging" checklist**: specific items to run
    `/lh debug` on, and anything the tests can't prove
  - "Merging this publishes vX.Y.Z to CurseForge" (if AUTO_RELEASE is on)
- Never merge the PR, push to `main`, create tags or touch repository settings
  or secrets.

## Things that need a person (flag them in the PR, don't guess)
- Anything that can only be confirmed in game (API rating vs percent, new tooltip wording).
- Changes that would make the addon roll or act for the player. Never do this.
- Renaming the addon, changing the license, or anything touching secrets.
