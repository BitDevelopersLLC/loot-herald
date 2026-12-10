# Simulator review (twice a month, run by a scheduled Claude cloud agent)

On the 1st and 15th of each month a Claude Code cloud agent clones this repo
and follows this file. It checks Loot Herald's stat weights and game rules
against the open-source WoW Forever simulator,
[wowsims/forever](https://github.com/wowsims/forever) (MIT license), which
is updated almost daily.

**This review never publishes.** A weight change touches many profiles, and
the owner checks it in game first. Every change goes to a pull request.

If you are the agent: read `CLAUDE.md`, the last entry of `JOURNAL.md`,
`TODO.md`, `docs/MAINTENANCE.md` and `docs/DAILY-REVIEW.md` first. The daily
review's hard rules apply here too.

## 1. Get the simulator

```bash
git clone --depth 1 https://github.com/wowsims/forever /tmp/forever
git -C /tmp/forever log -1 --format='%h %cs %s'
```

Compare that commit with `ns.SIM_SOURCE` in `LootHerald/Data/SimWeights.lua`.
`git -C /tmp/forever log --oneline <old>..HEAD -- ui/specs sim/core` (fetch
more history with `git fetch --unshallow` if needed) shows what changed since
the last review.

## 2. Weights

```bash
python3 tools/sim_weights.py --sim /tmp/forever               # report only
```

It lists every weight that moved by more than 10% against the committed
`Data/SimWeights.lua`. If it fails because a preset was renamed or moved, fix
the `SPECS` table in `tools/sim_weights.py` (and its test).

- **No change over 10%:** write nothing for weights.
- **Changes:** run it again with `--write`, then `bash tools/run-tests.sh`.
  Look at each big move and find its cause in the simulator's commit log (a
  talent rework, a new gear set, a fixed bug). A change you can't explain
  still goes in, but say so in the PR.

## 3. Coverage

These Loot Herald profiles have no simulator weights yet (`SPECS` doesn't list
them): Arcane, Fire and Frost Mage; Affliction, Demonology and Destruction
Warlock; Holy and Protection Paladin; Restoration Shaman; Restoration Druid.

```bash
grep -rn "makePresetEpWeights(" -A1 /tmp/forever/ui/specs | grep "'"
```

If a new preset exists for one of them, add it to `SPECS` (pick the preset
closest to 5-player dungeons: single-target, pre-raid gear) and switch the
profile in `Data/Profiles.lua` to `sim = true, extra = SURVIVAL`, deleting
its hand-set `weights`. Add a test.

## 4. Game rules the addon hard-codes

Check these against the simulator's source and note any difference:

| Rule | Loot Herald | Simulator |
|---|---|---|
| Rating per 1% (Hit, Crit, Haste, Expertise, Dodge, Parry, Block) | `IR.RATING_PER_PERCENT`, `Core/ItemReader.lua` | `ui/sim/constants/mechanics.ts` |
| Health per Stamina | comment in `Data/Profiles.lua` | `HealthPerStamina`, `sim/core/character.go` |
| Hit caps (8% melee, 17% spell vs raid bosses) | `hitCapMelee`, `hitCapSpell`, `Core/Init.lua` | search `sim/core` for the miss table |
| Expertise caps (6.5% dodge, 14% parry) | `expertiseSoftCap`, `expertiseHardCap` | search `sim/core` for the dodge and parry tables |
| Off-hand damage (half, more with talents) | `OHDPS` weights (from the simulator) | `sim/core/attack.go` |
| Spell Piercing wording on items | `Data/TooltipPatterns.lua` | `ui/i18n` |

A changed rule is a code change: update it with a test, and if a saved
setting's default changes, add a `MigrateDB` step (`Core/Init.lua`).

## 5. Report

- **Anything changed:** branch `review/sim-YYYY-MM-DD`; commit (Conventional
  Commits, e.g. `fix: re-sync stat weights with the Forever simulator`)
  ending with the attribution line in the routine prompt; push; open a pull
  request with the `tools/sim_weights.py` report, the cause of each big
  change, the new simulator commit, and an **"In-game checks before merging"**
  checklist (`/lh weights` on an affected spec, `/lh check` on a few items).
  End the body with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
  Add the change under `## Unreleased` in `CHANGELOG.md`, a `JOURNAL.md` entry
  titled `YYYY-MM-DD — Simulator review: <headline>`, and update `TODO.md`,
  all on that branch. Send the owner a push notification with the PR link.
- **Nothing changed:** push nothing. Add one comment to the "Weekly review
  log" issue (#6): the simulator commit checked, "no weight moved more than
  10%", and anything noticed for later.

Never bump `## Version`, push to `main`, merge, or change `.github/workflows/`.
