-- Loot Herald: class / spec / role profiles and their stat weights.
--
-- HOW TO READ THESE NUMBERS
--   A weight is "how much one point of this stat is worth" for that role.
--   The main stat of each role is 1.0; everything else is relative to it.
--   An item's score is simply  sum(stat value x weight).
--
--   HIT, CRIT, DODGE, PARRY, BLOCK, EXPERTISE and HASTE are weighted per 1%
--   (Forever items say "Improves your chance to hit by 1.5%"). WoW Forever
--   merges spell/melee/ranged hit into one Hit stat and the crit stats into one
--   Crit stat, so each profile has a single HIT and a single CRIT weight.
--
--   HEAL  = healing power. SPDMG = spell damage (all schools).
--   Forever items list the two separately: "Increases damage and healing done
--   by magical spells by up to 14" gives 14 HEAL and 14 SPDMG, and healing gear
--   such as "healing by up to 34 and damage by up to 11" gives 34 HEAL and
--   11 SPDMG. Healers weigh HEAL, damage dealers SPDMG. SPFIRE etc. are bonus
--   damage for one school. SPPEN = Spell Piercing (spell penetration).
--
--   DPS   = weapon damage per second in the main hand (or a two-hander).
--   OHDPS = weapon damage per second in the off hand. Off-hand swings deal
--           half damage and most abilities use the main hand, so it's worth
--           far less (about a quarter of DPS for rogues and Fury).
--   RDPS  = damage per second of a ranged weapon / wand / thrown.
--
-- WHERE THE NUMBERS COME FROM
--   Profiles marked `sim = true` take their weights from the WoW Forever
--   simulator (wowsims/forever), converted by tools/sim_weights.py into
--   Data/SimWeights.lua. Those are simulated on pre-raid level 60 gear, so
--   they're a good estimate for a fresh 60, not an exact answer for your gear:
--   for close calls, sim your own character at https://www.wowsims.com/forever/.
--   `extra` lists the few values that are NOT from the simulator (and why);
--   they replace the simulator's value for that stat.
--   Profiles with `weights` instead have no usable simulator preset. Their
--   numbers are cross-checked against published WoW Forever simulations
--   (Swing Timer, Naowh, SixtySim; see CREDITS.md) and set near the middle of
--   what those sims agree on; `source` says which. All healers are in this
--   group: the simulator's Priest presets never run out of mana, so they
--   value Intellect and Mp5 at a tenth of what every mana-limited sim finds.
--   docs/MAINTENANCE.md describes the twice-monthly simulator review.
--
-- If you think a number is wrong, open an issue or pull request, or override
-- it in game:  /lh weight CRIT 10
--
-- Stat keys (see ns.STAT_LABELS below):
--   STR AGI STA INT SPI ARMOR AP RAP HEAL SPDMG SPFIRE SPFROST SPSHADOW
--   SPARCANE SPNATURE SPHOLY SPPEN MP5 HP5 HIT CRIT DEF DODGE PARRY BLOCK
--   BLOCKVALUE EXPERTISE HASTE DPS OHDPS RDPS
local _, ns = ...

-- The game version these weights and rules were last reviewed against.
-- Update this whenever you finish the patch-day checklist (docs/MAINTENANCE.md).
-- /lh selftest warns when the game is newer than this.
ns.DATA_REVIEWED_FOR = "1.60.1"

ns.STAT_LABELS = {
    STR = "Strength", AGI = "Agility", STA = "Stamina", INT = "Intellect", SPI = "Spirit",
    ARMOR = "Armor", AP = "Attack Power", RAP = "Ranged Attack Power",
    HEAL = "Healing", SPDMG = "Spell Damage",
    SPFIRE = "Fire Spell Damage", SPFROST = "Frost Spell Damage", SPSHADOW = "Shadow Spell Damage",
    SPARCANE = "Arcane Spell Damage", SPNATURE = "Nature Spell Damage", SPHOLY = "Holy Spell Damage",
    SPPEN = "Spell Piercing", MP5 = "Mana per 5 sec", HP5 = "Health per 5 sec",
    HIT = "Hit %", CRIT = "Crit %", DEF = "Defense", DODGE = "Dodge %", PARRY = "Parry %",
    BLOCK = "Block %", BLOCKVALUE = "Block Value", EXPERTISE = "Expertise %", HASTE = "Haste %",
    DPS = "Main-hand Weapon DPS", OHDPS = "Off-hand Weapon DPS", RDPS = "Ranged Weapon DPS",
}

ns.ROLE_LABELS = { TANK = "Tank", HEALER = "Healer", DPS = "Damage" }

-- key     unique id, saved per character
-- name    shown to the player
-- tree    talent tree index (1-3) this profile belongs to, used for auto-detect
-- role    TANK / HEALER / DPS
-- aliases other spec names the game client might report for this profile
-- default preferred profile when a talent tree has more than one (Feral)
-- sim     weights come from Data/SimWeights.lua (the Forever simulator)
-- extra   hand-set values laid over the simulator's (see "WHERE THE NUMBERS COME FROM")
-- weights hand-set weights, for specs the simulator doesn't cover yet

-- The simulator measures damage (or healing, or tank survival) only, so it
-- gives Stamina next to nothing for damage dealers and healers. A little
-- Stamina still keeps you alive in a dungeon. This small value only breaks
-- ties; it never makes a Stamina item beat one with your real stats.
local SURVIVAL = { STA = 0.1 }

ns.Profiles = {
    WARRIOR = {
        { key = "WARRIOR_ARMS", name = "Arms", tree = 1, role = "DPS", sim = true, extra = SURVIVAL },
        { key = "WARRIOR_FURY", name = "Fury", tree = 2, role = "DPS", sim = true, extra = SURVIVAL },
        { key = "WARRIOR_PROT", name = "Protection", tree = 3, role = "TANK", sim = true },
    },
    PALADIN = {
        -- Illumination refunds mana on crits, so Crit and Intellect rank high.
        -- Sims: Int 3.1 / 3.1, Mp5 3.1 / 4.1, Crit 26 / 24 per 1%, Spirit 0.6 / 0.9.
        { key = "PALADIN_HOLY", name = "Holy", tree = 1, role = "HEALER", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { HEAL = 1.0, INT = 2.5, MP5 = 2.5, CRIT = 20, HASTE = 10, SPI = 0.5, STA = 0.1 } },
        -- Hand-set: the simulator's Protection preset has no weights, and the
        -- published sims score threat only. Forever Protection uses Spell
        -- Power as its damage and threat stat (Soulforge set, Nov 17).
        -- Expertise follows Naowh (15.5) and the Protection Warrior sim (17.9).
        -- The simulator added a Protection Paladin preset on 2026-12-29
        -- (Pre-BiS - Balanced, Umbrinoth). tools/sim_weights.py tracks it, but
        -- it is not used: it weighs Stamina at 0.3 Armor, Dodge and Parry far
        -- above Defense, and no published site agrees yet. Owner to decide.
        { key = "PALADIN_PROT", name = "Protection", tree = 2, role = "TANK",
          source = "Hand-set (Naowh, Protection Warrior sim); simulator preset tracked, not used",
          weights = { STA = 1.0, DEF = 1.2, ARMOR = 0.05, BLOCKVALUE = 0.45, BLOCK = 7, DODGE = 7, PARRY = 7,
                      SPDMG = 0.8, SPHOLY = 0.8, INT = 0.3, AGI = 0.4, STR = 0.3, HIT = 10, EXPERTISE = 12, CRIT = 4,
                      MP5 = 0.8, DPS = 1.0 } },
        -- Forever Retribution scales with Spell Power and Holy damage but uses
        -- the melee hit cap, so hitCapType is set explicitly.
        { key = "PALADIN_RET", name = "Retribution", tree = 3, role = "DPS", hitCapType = "melee", sim = true, extra = SURVIVAL },
    },
    HUNTER = {
        { key = "HUNTER_BM", name = "Beast Mastery", tree = 1, role = "DPS", sim = true, extra = SURVIVAL },
        { key = "HUNTER_MM", name = "Marksmanship", tree = 2, role = "DPS", aliases = { "Marksman" }, sim = true, extra = SURVIVAL },
        { key = "HUNTER_SV", name = "Survival", tree = 3, role = "DPS", sim = true, extra = SURVIVAL },
    },
    ROGUE = {
        { key = "ROGUE_ASSA", name = "Assassination", tree = 1, role = "DPS", sim = true, extra = SURVIVAL },
        { key = "ROGUE_COMBAT", name = "Combat", tree = 2, role = "DPS", aliases = { "Outlaw" }, sim = true, extra = SURVIVAL },
        { key = "ROGUE_SUB", name = "Subtlety", tree = 3, role = "DPS", sim = true, extra = SURVIVAL },
    },
    PRIEST = {
        -- Not the simulator's Priest presets (Int 0.2-0.35, Mp5 0.4-0.6): they
        -- never run out of mana. tools/sim_weights.py still tracks them, so the
        -- twice-monthly review notices if they change.
        -- Disc sims: Int 3.2 / 2.9, Mp5 3.3 / 3.9, Spirit 1.2 / 1.5, Crit 14 / 14.
        { key = "PRIEST_DISC", name = "Discipline", tree = 1, role = "HEALER", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { HEAL = 1.0, INT = 2.8, MP5 = 3.3, SPI = 1.2, CRIT = 13, HASTE = 8, STA = 0.1 } },
        -- Holy sims: Int 4.1 / 3.2, Mp5 7.6 / 4.3, Spirit 3.2 / 1.6, Crit 12 / 16.
        { key = "PRIEST_HOLY", name = "Holy", tree = 2, role = "HEALER", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { HEAL = 1.0, INT = 3.0, MP5 = 3.5, SPI = 1.5, CRIT = 12, HASTE = 10, STA = 0.1 } },
        { key = "PRIEST_SHADOW", name = "Shadow", tree = 3, role = "DPS", sim = true, extra = SURVIVAL },
    },
    SHAMAN = {
        { key = "SHAMAN_ELE", name = "Elemental", tree = 1, role = "DPS", sim = true, extra = SURVIVAL },
        -- Strength is the main stat; Mental Dexterity turns Intellect into attack power.
        { key = "SHAMAN_ENH", name = "Enhancement", tree = 2, role = "DPS", sim = true, extra = SURVIVAL },
        -- Sims: Int 3.7 / 2.0 / 2.0, Mp5 3.1 / 2.5 / 1.5, Crit 18 / 30 / 13,
        -- Haste 17 / 13, Spirit 1.0 / 0.8 (SixtySim at 2-minute fights).
        { key = "SHAMAN_RESTO", name = "Restoration", tree = 3, role = "HEALER", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { HEAL = 1.0, INT = 2.0, MP5 = 2.2, CRIT = 15, HASTE = 12, SPI = 0.7, STA = 0.1 } },
    },
    MAGE = {
        -- No simulator weights yet. Hit and Crit per 1% from the Swing Timer and
        -- Naowh sims (Arcane Hit 16.5 / 18.8, Fire 18.0 / 14.7, Frost 17.7 / 16.8),
        -- a little under both. Hit only counts up to the spell cap.
        { key = "MAGE_ARCANE", name = "Arcane", tree = 1, role = "DPS", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { SPDMG = 1.0, SPARCANE = 0.9, SPFROST = 0.5, SPFIRE = 0.5, HIT = 15, CRIT = 10, HASTE = 6.5, INT = 0.9,
                      SPI = 0.2, MP5 = 0.8, STA = 0.1 } },
        { key = "MAGE_FIRE", name = "Fire", tree = 2, role = "DPS", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { SPDMG = 1.0, SPFIRE = 1.0, HIT = 15, CRIT = 11, HASTE = 8, INT = 0.3, SPI = 0.1, MP5 = 0.6, STA = 0.1 } },
        { key = "MAGE_FROST", name = "Frost", tree = 3, role = "DPS", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { SPDMG = 1.0, SPFROST = 1.0, HIT = 15, CRIT = 9, HASTE = 9, INT = 0.25, SPI = 0.1, MP5 = 0.6, STA = 0.1 } },
    },
    WARLOCK = {
        -- No simulator weights yet. Per 1% from the Swing Timer and Naowh sims:
        -- Affliction Hit 6.9 / 5.7 (its DoTs lean less on hit), Crit 10.2 / 10.2;
        -- Demonology Hit 12.1 / 12.2, Crit 7.8-12.4 / 8; Destruction Hit 13.4 /
        -- 11.8, Crit 10.0 / 10.2.
        { key = "WARLOCK_AFF", name = "Affliction", tree = 1, role = "DPS", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { SPDMG = 1.0, SPSHADOW = 1.0, SPFIRE = 0.1, HIT = 7, CRIT = 10, HASTE = 8, INT = 0.3, SPI = 0.15, STA = 0.2 } },
        -- Forever Demonology deals Fire or Shadow depending on the Brand chosen.
        { key = "WARLOCK_DEMO", name = "Demonology", tree = 2, role = "DPS", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { SPDMG = 1.0, SPSHADOW = 0.6, SPFIRE = 0.6, HIT = 12, CRIT = 8.5, HASTE = 5, INT = 0.3, SPI = 0.1, STA = 0.25 } },
        { key = "WARLOCK_DESTRO", name = "Destruction", tree = 3, role = "DPS", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { SPDMG = 1.0, SPSHADOW = 0.6, SPFIRE = 0.7, HIT = 12, CRIT = 10, HASTE = 7, INT = 0.4, SPI = 0.1, STA = 0.2 } },
    },
    DRUID = {
        { key = "DRUID_BALANCE", name = "Balance", tree = 1, role = "DPS", sim = true, extra = SURVIVAL },
        -- Forever feral paws hit for the weapon's DPS, so weapon DPS counts.
        { key = "DRUID_FERAL_CAT", name = "Feral (Cat)", tree = 2, role = "DPS", default = true, sim = true, extra = SURVIVAL },
        { key = "DRUID_FERAL_BEAR", name = "Feral (Bear)", tree = 2, role = "TANK", aliases = { "Guardian" }, sim = true },
        -- Sims: Int 2.8 / 1.7, Mp5 1.8 / 2.4, Crit 13 / 10, Haste 13,
        -- Spirit 6.1 / 1.0 (Spirit also powers Bloom; the 6.1 is one sim's outlier).
        { key = "DRUID_RESTO", name = "Restoration", tree = 3, role = "HEALER", source = "Cross-checked: Swing Timer, Naowh and SixtySim Forever sims (Dec 2026)",
          weights = { HEAL = 1.0, INT = 1.8, MP5 = 2.0, SPI = 1.0, CRIT = 10, HASTE = 8, STA = 0.1 } },
    },
}

-- Fallback for any class this file doesn't know yet (a future Forever class).
ns.GenericProfiles = {
    { key = "GENERIC_TANK", name = "Tank", role = "TANK",
      weights = { STA = 1.0, ARMOR = 0.05, DEF = 1.1, DODGE = 7, PARRY = 6, BLOCK = 5, BLOCKVALUE = 0.35, AGI = 0.6, STR = 0.5, HIT = 7, EXPERTISE = 10 } },
    { key = "GENERIC_HEALER", name = "Healer", role = "HEALER",
      weights = { HEAL = 1.0, INT = 2.0, SPI = 0.7, MP5 = 2.2, CRIT = 12, HASTE = 8, STA = 0.1 } },
    { key = "GENERIC_MELEE", name = "Melee Damage", role = "DPS",
      weights = { STR = 1.0, AGI = 0.8, AP = 0.5, CRIT = 14, HIT = 12, EXPERTISE = 12, STA = 0.1, DPS = 6.0, OHDPS = 1.5 } },
    { key = "GENERIC_RANGED", name = "Ranged Damage", role = "DPS",
      weights = { AGI = 1.0, RAP = 0.35, CRIT = 12, HIT = 13, INT = 0.5, STA = 0.1, RDPS = 3.3 } },
    { key = "GENERIC_CASTER", name = "Caster Damage", role = "DPS",
      weights = { SPDMG = 1.0, HIT = 11.5, CRIT = 9, HASTE = 8, INT = 0.3, SPI = 0.1, MP5 = 0.3, STA = 0.1 } },
}

-- Build each profile's final weights:
--   sim profiles: the simulator's weights, then `extra` on top.
--   Every profile: HEAL, SPDMG and OHDPS exist (0 when unused), so a stat
--   that doesn't matter to a role is visibly worth 0 in /lh weights.
--   hitCapType: casters use the spell hit cap, everyone else the melee/ranged cap.
local function Finalize(profile)
    if profile.sim then
        local src = ns.SimWeights and ns.SimWeights[profile.key]
        assert(src, "no simulator weights for " .. profile.key)
        local w = {}
        for stat, v in pairs(src.weights) do w[stat] = v end
        for stat, v in pairs(profile.extra or {}) do w[stat] = v end
        profile.weights = w
        profile.simPreset = src.preset
    end
    local w = profile.weights
    w.HEAL = w.HEAL or 0
    w.SPDMG = w.SPDMG or 0
    w.OHDPS = w.OHDPS or 0
    if profile.hitCapType == nil then
        profile.hitCapType = (w.SPDMG >= 1 and profile.role ~= "HEALER") and "spell" or "melee"
    end
end

for _, list in pairs(ns.Profiles) do
    for _, p in ipairs(list) do Finalize(p) end
end
for _, p in ipairs(ns.GenericProfiles) do Finalize(p) end

-- Short names for the "why" line: "+22 Healing, +8 Int, -5 Spirit".
ns.STAT_SHORT = {
    STR = "Str", AGI = "Agi", STA = "Stam", INT = "Int", SPI = "Spirit", ARMOR = "Armor",
    AP = "AP", RAP = "Ranged AP", HEAL = "Healing", SPDMG = "Spell Damage", SPPEN = "Spell Piercing",
    SPFIRE = "Fire Dmg", SPFROST = "Frost Dmg", SPSHADOW = "Shadow Dmg", SPARCANE = "Arcane Dmg",
    SPNATURE = "Nature Dmg", SPHOLY = "Holy Dmg", MP5 = "Mp5", HP5 = "Hp5",
    HIT = "Hit", CRIT = "Crit", DEF = "Defense", DODGE = "Dodge", PARRY = "Parry", BLOCK = "Block",
    BLOCKVALUE = "Block Value", EXPERTISE = "Expertise", HASTE = "Haste", DPS = "Weapon DPS",
    OHDPS = "Off-hand DPS", RDPS = "Ranged DPS",
}
ns.PERCENT_STAT = { HIT = true, CRIT = true, DODGE = true, PARRY = true, BLOCK = true, EXPERTISE = true, HASTE = true }
