# Changelog

## 0.3.1 (2027-01-01)

- Stat weights re-synced with the Forever simulator (Jan 1): Retribution Paladin
  Haste 14.7 → 8.6 (Hit, Crit, Intellect and Spell Power down 10-25%), Hunter
  Haste 7.1 → 8.4 with ranged weapon DPS down 20% (Survival: weapon DPS now
  counts for almost nothing), Protection Warrior Defense, Dodge and Parry down
  about 18%. Protection Paladin's simulator preset is tracked but not used yet.

## 0.3.0 (2026-12-10)

Thanks to two r/wow players whose feedback led to most of this release (see
CREDITS.md).

**Simulator-based stat weights**
- 16 of the 28 class roles now take their weights from the open-source WoW
  Forever simulator (wowsims/forever), converted to Loot Herald's units. Some
  changed a lot: Hit was overvalued for Fury (17 → 7.7 per 1%) and Combat
  (17 → 12.3), undervalued for Enhancement (14 → 35) and Retribution, and
  Protection Warriors barely need it. `/lh weights` shows where your spec's
  weights come from.
- **Healers value Intellect and mana regen properly.** Every published Forever
  sim where healers can run out of mana (Swing Timer, Naowh, SixtySim) puts a
  point of Intellect at about 2-4 Healing, but Loot Herald had 0.6-1.0. All
  five healer specs now sit near the middle of those sims, so "+25 Intellect
  or +10 Healing?" comes out the way the sims say. The simulator's own Priest
  presets are not used: they never run out of mana, so they value Intellect
  and Mp5 at a tenth of that.
- Mage and Warlock Hit and Crit re-checked against the Swing Timer and Naowh
  sims: Mage Hit 11-12 → 15 and Crit up; Affliction Hit 12 → 7 (its DoTs lean
  less on hit); Warlock Crit 7 → 8.5-10. Protection Paladin Expertise 8 → 12.
- Reads **Spell Piercing** (spell penetration), which the simulator values
  highly for Shadow Priests and Elemental Shamans.

**Healing and spell damage are separate stats**
- "Increases damage and healing by up to 14" now counts as 14 healing and 14
  spell damage, as the game does. Swapping a "healing 34 / damage 11" weapon
  for it now reads **-20 Healing** for a healer and **+3 Spell Damage** for a
  caster, matching the game's own comparison tooltip. (The score was right
  before; the "why" line wasn't.)

**Weapons**
- Off-hand weapon DPS counts as off-hand DPS, worth roughly a quarter of
  main-hand DPS (off-hand swings deal half damage, and abilities use the main
  hand). Before, a dual wielder's off hand counted in full, which skewed
  every two-hander vs dual-wield comparison.
- A one-hander that drops while you hold a two-hander is compared as a pair
  with the best off-hand item in your bags. Before, it was compared alone, so
  it nearly always looked worse.
- An off-hand drop while you hold a two-hander is paired with the best
  one-hander in your bags (before: no verdict).

**The percent is now of your whole gear**
- "+1.8% overall" means the item adds 1.8% to your whole equipped gear's value
  for your role. Before, it was a percent of one slot, so small items made
  huge-looking numbers. The default Upgrade threshold is now 0.5% (saved
  settings still on the old 3% default move to 0.5% automatically).

**Fixes**
- The alert now appears below the game's centre-screen "roll NEED!" text
  instead of under it. If you moved the alert before, use Settings > Reset
  alert position to get the new spot.
- Crit, Dodge, Parry and Block ratings from the game API now convert at their
  real rates (14, 12, 15 and 5 per 1%). Before, all used 10.
- Group check: who else wants an item now compares each role with the role
  that values the item most, so spell items are judged fairly.

**Expertise caps**
- Expertise past the boss's dodge chance (6.5%) no longer counts for melee DPS,
  because bosses can't parry attacks from behind. Tanks keep half its value up
  to the parry chance (14%), and nothing past that. The alert says "Expertise
  over the cap counts less" when this changes a score.
- New `/lh expcap <soft> <hard> [bonus]` command and an options checkbox
  ("Value Expertise less past its caps", on by default).

## 0.2.0 (2026-12-07)
Data review for WoW Forever 1.60.1 (hotfixes through December 4, plus the
announced December 7 class tuning).

**Item reading**
- Reads Forever's decimal percents ("Improves your chance to hit by 1.5%").
  Before, decimal Hit, Crit, Dodge, Parry and Block from tooltips were missed.
- Reads the new **Expertise** stat ("Reduces chance to be Dodged or Parried by 1.0%") and Haste.
- Reads the older capitalised wordings ("Critical Strike with Spells", "with
  Melee and Ranged attacks"), "Restores +7 mana per 5 sec", "6 mana per 5 sec",
  "+30 Block Value" and "Increases spell damage and healing by up to N".
- Healing gear that says "healing done by up to 42 and damage done by up to 14"
  now counts 42 for healers and 14 for casters. Before, the damage part was dropped.
- When the tooltip states a percent, it wins over the API value. A small API
  number such as 5 could be a rating (0.5%) rather than 5%. API ratings now
  convert at 10 per 1% (was 14).

**Hit caps**
- Defaults changed from Vanilla's 9% / 16% to Forever's **8% melee / 17% spell**
  against raid bosses. Saved settings still on the old defaults update
  automatically; caps you set yourself with `/lh hitcap` are kept.

**Stat weights**
- Stamina weights raised for non-tanks (15 health per point since the Dec 1 hotfix).
- Feral Cat and Bear now value weapon DPS (Forever paws hit for weapon DPS).
  Bear weights follow Forever tank EP values: Expertise and Hit matter more, and Defense less.
- Retribution and Protection Paladin value Spell Power and Holy damage
  (Retribution now ranks Spell Power above Strength), and still use the melee hit cap.
- Protection Warrior: Expertise and Hit added. Dodge, Parry and Block chance lowered.
- Enhancement Shaman: Intellect raised (Mental Dexterity), Agility slightly lower.
- Shadow Priest and Frost Mage crit raised. Destruction crit lowered.
  Demonology values Fire and Shadow equally.
- Holy Priest: Spirit above Intellect (Spiritual Guidance). Holy Paladin Intellect raised.
- Balance Druid (reworked Nov 25): Arcane slightly above Nature, crit raised.
- Marksmanship Hunter Intellect raised (Careful Aim). Restoration Shaman crit raised.
- Expertise weights added to every melee DPS spec and the tanks. Haste added for casters.

## 0.1.0 (unreleased)
- First version for World of Warcraft: Forever (interface 16001).
- Role profiles for every class and talent tree (Feral is split into Bear and Cat).
- A role picker when you enter a dungeon, with an auto-suggested role.
- Upgrade, About Equal, Off-Spec and Take a Look alerts on loot rolls, with Need/Greed/Pass buttons and a roll timer.
- A verdict line on item tooltips.
- `/lh debug`, `/lh weights`, `/lh weight`, `/lh history` and `/lh test`.
- Plain-English "why" line (for example "+22 Healing, +8 Int, -5 Spirit").
- Group check: shows which party members could also use a drop.
- Bind on Equip reminder.
- Hit cap awareness (`/lh hitcap`).
- Optional group-chat line when you roll Need, saying why (`/lh announce`, off by default).
- `/lh selftest` health check for game patches.
- A settings panel.
