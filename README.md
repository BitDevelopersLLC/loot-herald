<p align="center"><img src="docs/logo.png" alt="Loot Herald logo: a golden herald's horn rising from an open treasure chest" width="200"></p>

# Loot Herald

**Know when to roll Need.** Loot Herald is a free, open-source addon for
**World of Warcraft: Forever**. When an item drops in a dungeon, it compares the
item with the gear you have on, for the role you're playing. If the item is an
upgrade (or about equal), it pops up a Warcraft-style alert telling you to
consider rolling **Need** instead of Greed.

It works for every class and role, for example:
- Restoration Druid: healing, Intellect, mana regen
- Feral Druid as a Bear tank or as Cat DPS
- Protection Warrior: Stamina, Defense, Armor, Block
- Fire Mage: spell damage and fire damage, Hit, Crit

> The addon never rolls for you. It tells you what it found and why, and you
> make the call.

<p align="center"><img src="docs/screenshots/upgrade-alerts.png" alt="Loot Herald's Upgrade, About Equal and Off-Spec Upgrade alerts, each with the item, the % change for the role and a Why line" width="600"></p>

More screenshots: [role picker](docs/screenshots/role-picker.png) ·
[tooltip line](docs/screenshots/tooltip.png) · [settings](docs/screenshots/settings.png)

## Features

- **Role picker when you enter a dungeon.** It suggests a role from your
  talents and your group role, and you confirm it. You can change it at any
  time with `/lh role`. Tick "Don't ask again" and it only asks again when your
  talents or group role change.
- **Upgrade alerts on loot rolls.** Each alert shows the item, how much it
  changes your whole gear's value for your role (for example "+1.8% overall"),
  the item it replaces, and a roll timer. The Need / Greed / Pass
  buttons do the same thing as the game's own buttons.
- **Four kinds of alert:**
  - **Upgrade!** Consider rolling Need. Upgrades also glow, play a raid-warning
    sound and show big text.
  - **About Equal.** A sidegrade within your threshold (0.5% of your gear by default).
  - **Off-Spec Upgrade.** Not better for your current role, but better for one of
    your class's other roles (for example, Bear gear for a Resto Druid). It
    suggests Greed.
  - **Take a Look.** The item has a "Use:" or "Chance on hit:" effect that can't
    be turned into a number.
- **The why, in plain English.** For example, "Why: +22 Healing, +8 Int, -5
  Spirit". It lists the stat changes that matter for your role, biggest first,
  on alerts, in chat and on tooltips.
- **Group check.** For example, "Also good for: Shadowstep (Combat Rogue)". It
  tells you who else in your party could use the drop, so you can roll fairly.
  It uses only what the game already shows about party members (class, level,
  group role), so it works even though WoW Forever blocks addon messages in
  dungeons.
- **Bind on Equip reminder.** BoE items can be traded or sold, so the alert
  reminds you to Need only if you'll actually wear the item.
- **Hit cap aware.** Hit past the cap is worth nothing. It adds up the Hit on
  your gear (plus any talent bonus you set) and stops valuing Hit you can't use.
  `/lh hitcap 8 17 3` sets the melee cap, spell cap and talent bonus.
- **Expertise cap aware.** Expertise up to the boss's dodge chance (6.5%)
  counts in full. Past it, melee DPS gain nothing (bosses can't parry attacks
  from behind), and tanks gain half value up to the parry chance (14%).
  `/lh expcap 6.5 14 2` sets the two caps and a talent bonus.
- **Tell your group why you rolled Need (optional, off by default).** When you
  roll Need on something Loot Herald called an Upgrade or About Equal, it
  posts one line in party, raid or instance chat. For example:
  `[Loot Herald] Need on [Robe of the Archmage]: +2.1% overall upgrade for my Restoration Druid (+22 Healing, +8 Int, -5 Spirit)`.
  It works whether you click Need on Loot Herald's alert or on Blizzard's roll
  window. It never posts about items it didn't recommend. Turn it on with
  `/lh announce` or in the settings panel.
- **Armor-type sense.** A plate wearer isn't told to Need mail, and a rogue isn't
  told to Need cloth. The rule follows each class's level-40 armor change.
- **Tooltip line everywhere.** Hover any item (bags, chat links, quest rewards,
  the auction house) to see "Loot Herald: Upgrade +1.8% overall for Restoration Druid".
- **You can see how every verdict was reached.** `/lh debug [item]` prints each
  stat, its weight, where it was read from, and the final score.
- **Adjustable weights.** `/lh weights` shows them and `/lh weight CRIT 10`
  overrides one.
- **Loot history.** `/lh history` lists the last drops it judged.
- **Warcraft look.** The alerts use the game's own dialog frames, gold borders
  and the Morpheus title font, so they fit in with the default UI.

## Install

**Easiest:** install it from
[CurseForge](https://www.curseforge.com/wow/addons/loot-herald) with the
CurseForge app (or another addon manager such as WowUp). Updates then arrive
automatically.

**By hand:**
1. Download the latest release zip (or clone this repo).
2. Copy the **`LootHerald`** folder (the one containing `LootHerald.toc`) into:
   `World of Warcraft\_forever_\Interface\AddOns\`
3. Fully restart the game (`/reload` is often not enough for a new addon).
4. On the character screen, open **AddOns** and make sure *Loot Herald* is
   enabled.

## Commands

| Command | What it does |
|---|---|
| `/lh` | Help and your current role |
| `/lh role` | Choose your class role (spec) |
| `/lh test` | Show sample alerts. Drag one to move them all |
| `/lh check [item]` | Is this an upgrade? (shift-click the item into chat) |
| `/lh debug [item]` | Show exactly how the item was scored |
| `/lh weights` | Show the stat weights for your role |
| `/lh weight <STAT> <value>` | Override one weight (`/lh weight reset` to undo) |
| `/lh history` | The last drops judged |
| `/lh announce` | Turn posting your Need rolls (and why) in group chat on or off |
| `/lh post` | Post a Need message the game blocked (it fills your chat box; you press Enter) |
| `/lh hitcap <melee> <spell> [bonus]` | Set the hit caps and your talent hit bonus |
| `/lh expcap <soft> <hard> [bonus]` | Set the expertise caps and your talent expertise bonus |
| `/lh selftest` | Health check after a game patch (paste the result into an issue) |
| `/lh on` / `/lh off` | Turn the addon on or off |
| `/lh options` | Settings window (also under Options > AddOns) |
| `/lh resetpos` | Move alerts back to the default spot |

## How the scoring works

1. Read the item's stats from the game API, plus any "Equip:" bonuses from the
   tooltip text (spell damage, healing, hit %, crit %, mp5, defense...). A stat
   is never counted twice. "Damage and healing by up to 14" counts as 14
   healing *and* 14 spell damage, the way the game counts it: healers use the
   healing part, damage dealers the damage part.
2. Score = the sum of each **stat × weight** for your role. For 16 of the 28
   class roles the weights come from the open-source
   [WoW Forever simulator](https://github.com/wowsims/forever)
   ([`Data/SimWeights.lua`](LootHerald/Data/SimWeights.lua), converted by
   [`tools/sim_weights.py`](tools/sim_weights.py)). Healers, Mages and
   Warlocks have no usable simulator weights, so theirs are cross-checked
   against published Forever sims (Swing Timer, Naowh, SixtySim) where healers
   can run out of mana, and set near the middle of what they agree on.
   Protection Paladin is hand-set. Each is marked in
   [`Data/Profiles.lua`](LootHerald/Data/Profiles.lua), and `/lh weights`
   says which kind your spec uses.
3. Score the item(s) you have equipped in that slot the same way. Rings and
   trinkets are compared with your *weaker* one. Weapons count in the hand
   they go in: off-hand weapon DPS is worth far less than main-hand DPS. A
   two-hander is compared with main hand + off hand together, and a one-hander
   is compared with your two-hander *paired with the best off-hand in your
   bags*.
4. The change is a share of **everything you have equipped**: "+1.8% overall"
   means the item adds 1.8% to your whole gear's value for your role. At least
   +threshold (0.5% by default) is an **Upgrade**; within ±threshold is
   **About Equal**.

### What this can and can't tell you

Stat weights are a quick estimate, not a simulation of your character. They
are measured on typical pre-raid gear and they shift as your gear changes, and
they can't see set bonuses, procs or "Use:" effects (Loot Herald flags those
items instead). That is fine for the question the addon answers in the few
seconds of a loot roll: *is this probably an upgrade for me, or should I leave
it for someone else?* For close calls and big decisions, sim your own
character at [wowsims.com/forever](https://www.wowsims.com/forever/).

Twice a month the weights are re-checked against the simulator (see
[docs/MAINTENANCE.md](docs/MAINTENANCE.md)). If you think one is wrong,
please open an issue or a pull request, or override it in game with
`/lh weight CRIT 10`.

## Known limitations

- The logic is unit-tested offline and checked in game by hand before each
  release; see [docs/TESTING-IN-GAME.md](docs/TESTING-IN-GAME.md).
- Tooltip reading is **English only** (enUS/enGB). Other languages use API
  stats only.
- Set bonuses and Use/proc effects are not scored. Items that have them are
  flagged instead.
- WoW Forever blocks hidden addon-to-addon messages inside instances, so there
  is no data sharing between players' addons. The optional Need announcement is
  an ordinary chat line. If the game blocks addon chat during a fight, the line
  waits until the block lifts (up to 2 minutes); after that, `/lh post` lets
  you send it yourself.

## Privacy

Loot Herald collects no data and sends nothing anywhere. The only thing it
ever posts is the optional Need message in your own group chat, which is off
by default.

## Development

- Logic lives in `LootHerald/Core` and `LootHerald/Data`. The UI lives in
  `LootHerald/UI`.
- Run all offline tests (Lua 5.1 or LuaJIT, plus python3) from the repo root: `bash tools/run-tests.sh`, or just the Lua part:
  `lua tests/run_tests.lua`
- The plan and roadmap are in [docs/PLAN.md](docs/PLAN.md).
- How the addon stays current as WoW Forever is patched: [docs/MAINTENANCE.md](docs/MAINTENANCE.md).
  A watcher checks Blizzard's patch server every 6 hours and opens a PR and an
  issue when a new game version ships.

## Credits

Player feedback has made Loot Herald more accurate; see [CREDITS.md](CREDITS.md).

## License

[MIT](LICENSE) © BitDevelopers LLC. This addon is free and always will be,
following Blizzard's UI Add-On policy: free, readable code, no ads.

World of Warcraft and WoW are trademarks of Blizzard Entertainment, Inc. This
project is not affiliated with or endorsed by Blizzard Entertainment.
