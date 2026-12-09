# Loot Herald: store page text and launch posts

Paste these into CurseForge (and Wago, if added), and use them for the
announcement posts. Keep them in step with the README when features change.

Links: GitHub https://github.com/BitDevelopersLLC/loot-herald ·
CurseForge https://www.curseforge.com/wow/addons/loot-herald

## Short description (one sentence)

Know when to roll Need: Loot Herald compares every dungeon drop with your gear
for the role you're playing and tells you whether it's an upgrade, and why.

## Long description (CurseForge "Description", Markdown)

**Know when to roll Need.** When an item drops in a dungeon or raid, Loot
Herald compares it with the gear you're wearing, for the role you're playing.
If it's an upgrade, you get a clear alert telling you to consider Need, with
the reason in plain English.

**Features**
- **Upgrade alerts on every roll:** the item, the % change for your role, what
  it replaces, and the roll timer. Upgrade, About Equal, Off-Spec Upgrade
  (suggests Greed), and Take a Look (special effects it can't score).
- **The why:** "+22 Healing, +8 Int, -5 Spirit". The stat changes that matter
  for your role, biggest first.
- **Every class and role:** role picker on dungeon entry, suggested from your
  talents and group role. Stat weights for every spec, reviewed for WoW Forever.
- **Group check:** "Also good for: Shadowstep (Combat Rogue)", so you can roll
  fairly.
- **Hit and Expertise cap aware:** stops valuing stats you can't use.
- **Bind on Equip reminder.**
- **Optional:** post "Need on [item]: +14% upgrade for my Resto Druid (why)"
  to group chat when you roll Need. Off by default.

**It never rolls for you.** The Need, Greed and Pass buttons do exactly what
the game's own buttons do, only when you click them.

**Commands:** `/lh` for help · `/lh role` · `/lh check [item]` · `/lh weights`
· `/lh options`

**Privacy:** Loot Herald collects no data and sends nothing anywhere. The only
thing it ever posts is the optional Need message in your own group chat, which
is off by default.

**Free and open source (MIT).** Bugs and stat-weight suggestions are welcome on
GitHub: https://github.com/BitDevelopersLLC/loot-herald

World of Warcraft and WoW are trademarks of Blizzard Entertainment, Inc. Loot
Herald is not affiliated with or endorsed by Blizzard Entertainment.

## Screenshot shot list

Take these in game (Print Screen saves to the game's `Screenshots` folder).
`/lh test` shows sample alerts at any time, so most need no real loot.
1. **Upgrade alert:** `/lh test`, with the green glow and the "Why" line visible.
2. **Role picker:** `/lh role`.
3. **Tooltip line:** hover over an item in your bags or on the Auction House.
4. **Settings panel:** `/lh options`.
5. Optional: **a real roll** in a dungeon, the alert next to Blizzard's roll window.

Rules: gameplay screenshots only, no Blizzard logos or key art. Hide your
character name and chat if you'd rather not show them.

## Launch posts (drafts)

### Blizzard forums, WoW Forever section
**Title:** Loot Herald: a free addon that tells you when a drop is an upgrade
for your role

Hi all, I made a free, open-source addon for WoW Forever called Loot Herald.
When something drops in a dungeon, it compares it with your gear for the role
you're playing (healer, tank, DPS, every class) and pops up an alert if it's an
upgrade, with the reason: "+22 Healing, +8 Int, -5 Spirit". It also tells you
who else in the group could use the drop, and it knows the Hit and Expertise
caps. It never rolls for you.

CurseForge: https://www.curseforge.com/wow/addons/loot-herald
GitHub: https://github.com/BitDevelopersLLC/loot-herald

Feedback on the stat weights is very welcome. `/lh debug [item]` shows exactly
how an item was scored.

### Reddit (check each subreddit's self-promotion rules first)
**r/wow rules (read 2026-12-09):** self-promotion at most once every 7 days.
AI-generated text and art are banned, so write the post yourself and leave
out the Midjourney logo. Disclose every use of AI in building the addon, and
say how it differs from existing addons. Blur character and guild names in
screenshots (blurred copies are in the gitignored `media/reddit/`). The draft
below is for other subreddits only.
**Title:** I made a free addon for WoW Forever that tells you when a dungeon
drop is an upgrade for your spec, and why

(Same body as the forum post, plus the GIF or the Upgrade alert screenshot.)

### Discord (WoWUIDev and community servers)
Loot Herald, a free and open-source WoW Forever addon: loot-roll alerts that
compare drops with your gear for your role ("Upgrade +14%: +22 Healing, +8
Int"). Group check and Hit/Expertise caps; it never rolls for you. Feedback,
especially on stat weights, is welcome.
https://www.curseforge.com/wow/addons/loot-herald

### Pitch to "best WoW Forever addons" writers
Subject: Loot Herald, a free WoW Forever addon for loot rolls

Hi, Loot Herald is a free, open-source WoW Forever addon that answers "should
I roll Need on this?". It compares each drop with your gear for your role,
shows the reason in plain English, and flags who else in the group could use
it. Screenshot attached. CurseForge:
https://www.curseforge.com/wow/addons/loot-herald. Happy to answer questions.
Thanks for considering it.
