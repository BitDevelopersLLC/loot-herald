# Changelog

## Unreleased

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
