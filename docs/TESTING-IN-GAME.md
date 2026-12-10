# In-game test checklist (WoW Forever)

The logic is unit-tested offline, but the parts that talk to the game client
can only be checked in the live client. Work through this list. Each answer
tells us whether a fallback is needed.

## 1. Loads cleanly
- [ ] `/dump select(4, GetBuildInfo())` prints the interface number. Does it match `16001` in `LootHerald.toc`? If not, update the `.toc`.
- [ ] The addon shows as enabled (not "out of date") on the AddOns screen.
- [ ] No Lua errors at login. Turn on `/console scriptErrors 1` to see them.
- [ ] The welcome message appears once.

## 2. Role detection
- [ ] `/lh` shows a sensible suggested role for your talents.
- [ ] Run `/dump GetSpecialization()`, `/dump GetNumTalentTabs()` and `/dump GetTalentTabInfo(1)`, and write down what they return. Role.lua handles both the old and new GetTalentTabInfo shapes.
- [ ] Entering a dungeon opens the role picker after about 2 seconds.
- [ ] Choosing a role prints "Judging loot for ...".

## 3. Item reading (most important)
Shift-click items into `/lh debug [item]` and check:
- [ ] Plain stats (+Stamina, +Intellect, Armor) appear under **Raw API stats**.
- [ ] Healing/spell damage gear: is the bonus in the API stats, or only read from the tooltip? Either works. Note which.
- [ ] Hit/crit gear: is the value `1` (percent) or a bigger rating number? If it's a rating, check that the converted % looks right. Adjust `RATING_PER_PERCENT` in ItemReader.lua (now 10, from community guides). When the tooltip was read, its percent wins, so the source should say "tooltip (percent)".
- [ ] Expertise gear (for example Edgemaster's Handguards, "Reduces chance to be Dodged or Parried by 1.0%"): EXPERTISE reads as 1. Note the raw API key and value.
- [ ] A decimal Hit item (for example Truestrike Shoulders, 1.5%): HIT reads as 1.5, not 1 or 15.
- [ ] A healer item with "healing done by up to X and damage done by up to Y": HEAL = X and SPDMG = Y.
- [ ] Is anything counted twice? The total should match what you'd add up by hand.
- [ ] Weapons: DPS is read, and a bow or wand shows as RDPS.
- [ ] "Use:" trinkets show as "special (not scored)".

## 4. Loot rolls
- [ ] In a dungeon, a gear drop prints a chat line, and an alert appears for upgrades.
- [ ] The timer bar counts down. The alert disappears when the roll ends.
- [ ] The **Need** button on our alert rolls Need. For a BoP item, Blizzard's confirmation still appears.
- [ ] Greed and Pass work. Need is greyed out when the game won't let you Need.
- [ ] Several drops at once stack neatly.

## 5. Need announcement (`/lh announce` on, in a group)
- [ ] `/lh test`, then click Need: the chat shows a preview of the line.
- [ ] Real drop: click Need on **Loot Herald's alert**. One line appears in party chat (or instance chat in a dungeon-finder group).
- [ ] Real drop: click Need on **Blizzard's roll window** instead. The line is still posted, exactly once.
- [ ] Bind-on-pickup item: the line appears only after you confirm. Cancel the confirmation and nothing is posted.
- [ ] Note whether the game blocks the message right after a boss kill (it says "Couldn't post..."). If it does, check that `/lh post` fills the chat box.
- [ ] No Lua error or "blocked action" popup.

## 6. Tooltips and UI
- [ ] Hovering gear in bags shows the "Loot Herald:" line.
- [ ] `/lh test` shows three themed alerts. Dragging moves them, and the position is saved after `/reload`.
- [ ] `/lh options` opens the settings panel. The checkboxes save.

## 7. v0.3.0 scoring changes (check after updating to v0.3.0)
- [ ] **The screenshot case.** Resto Druid holding Hefty Battlehammer of
      Healing: `/lh check` Jagged Star of Magic. The why line reads
      **-20 Healing** (not "-34 Healing, +14 Spell Power"), and the Balance
      off-spec line reads **+3 Spell Damage**. Matches the game's own
      "If you replace this item" lines.
- [ ] `/lh debug` on a "damage and healing by up to N" item lists both
      `HEAL` and `SPDMG` = N, and no `SP` row.
- [ ] **Percent:** alerts and tooltips say "+x% overall", and ordinary
      upgrades land between about +0.5% and +5%, not +20-60%.
- [ ] **Pairing:** while holding a two-hander, `/lh check` a one-hander with an
      off-hand item in your bags. The note says "Paired with [item] from
      your bags". Move the off-hand to the bank: the note says the off hand is
      empty.
- [ ] **Off-hand drop with a two-hander:** `/lh check` a shield or held-in-
      off-hand item with a one-hander in your bags: it gets a verdict.
- [ ] **Dual wield:** on a Rogue or Fury Warrior, `/lh check` an off-hand
      weapon. `/lh debug` shows its weapon DPS weighted as "Off-hand" (OHDPS).
- [ ] `/lh weights` on a simulated spec (e.g. Fury) says "From the WoW Forever
      simulator", and on a healer, Mage or Warlock it says "Cross-checked:
      Swing Timer, Naowh and SixtySim Forever sims".
- [ ] **Healers:** on a healer, `/lh check` an item with lots of Intellect
      against one with a little more Healing. Intellect now counts for about
      2-3 Healing a point (it was 0.6-1.0).
- [ ] **Alert position:** `/lh resetpos` (or Settings > Reset alert position),
      then `/lh test`. The first alert starts below the game's green
      "roll NEED!" text instead of under it.
- [ ] `/lh weight SP 1` says spell power is split and sets HEAL or SPDMG.
- [ ] Settings: the Upgrade threshold reads "0.5% of your gear" and steps by 0.1.
- [ ] An item with "Decreases the magical resistances of your spell targets"
      or "Spell Piercing" shows `SPPEN` in `/lh debug`. Note the exact wording
      Forever uses.

Report results as a GitHub issue. Include the `/lh debug` output for anything
that's scored wrong.
