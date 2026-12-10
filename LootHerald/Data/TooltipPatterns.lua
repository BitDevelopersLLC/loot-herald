-- Loot Herald: English tooltip patterns.
--
-- The game API (C_Item.GetItemStats) reports the plain stats (+Stamina, Armor,
-- ...), but Vanilla-style "Equip:" bonuses such as spell damage, hit and crit
-- may only appear in the tooltip text. These patterns read them. A stat the API
-- already reported is never counted twice (see ItemReader.lua).
--
-- Each entry: pattern (Lua pattern, first capture = number), stat, and
--   equip = true   only match lines that start with "Equip:"
--   school = true  first capture is a school name, second is the number
--   stat2          a second stat read from the second capture (one line that
--                  carries two bonuses, e.g. healing and damage)
--
-- WoW Forever shows percent stats with one decimal ("by 1.5%"), so percent
-- captures use ([%d%.]+). Some items still use older capitalised wording
-- ("Critical Strike with Spells"), so those letters are matched either way.
--
-- If WoW Forever words a bonus differently, fix it here. `/lh debug <item>`
-- prints every tooltip line and what was read from it.
local _, ns = ...

ns.SCHOOL_STATS = {
    fire = "SPFIRE", frost = "SPFROST", shadow = "SPSHADOW",
    arcane = "SPARCANE", nature = "SPNATURE", holy = "SPHOLY",
}

ns.TooltipPatterns = {
    -- Spell power family
    { pattern = "Increases damage and healing done by magical spells and effects by up to (%d+)", stat = "SP", equip = true },
    { pattern = "Increases spell damage and healing by up to (%d+)", stat = "SP", equip = true },
    -- Forever healing gear: "healing done by up to 42 and damage done by up to 14 ..."
    { pattern = "Increases healing done by up to (%d+) and damage done by up to (%d+)", stat = "HEAL", stat2 = "SPDMG", equip = true },
    { pattern = "Increases healing done by spells and effects by up to (%d+)", stat = "HEAL", equip = true },
    { pattern = "Increases healing done by up to (%d+)", stat = "HEAL", equip = true },
    { pattern = "Increases damage done by magical spells and effects by up to (%d+)", stat = "SPDMG", equip = true },
    { pattern = "Increases damage done by (%a+) spells and effects by up to (%d+)", school = true, equip = true },
    { pattern = "Increases spell power by (%d+)", stat = "SP", equip = true },
    { pattern = "^%+(%d+) Spell Power", stat = "SP" },
    { pattern = "^%+(%d+) Healing Spells", stat = "HEAL" },
    { pattern = "^%+(%d+) (%a+) Spell Damage", school = true, swap = true },
    -- Spell penetration. Forever calls the stat "Spell Piercing"; the item
    -- wording is still unconfirmed in game, so both forms are read.
    { pattern = "Decreases the magical resistances of your spell targets by (%d+)", stat = "SPPEN", equip = true },
    { pattern = "[Ss]pell [Pp]iercing[%a ]* by (%d+)", stat = "SPPEN", equip = true },
    { pattern = "^%+(%d+) Spell Piercing", stat = "SPPEN" },

    -- Hit / crit (merged in WoW Forever: one Hit stat, one Crit stat)
    -- One pattern each covers "by 2.0%", "with spells by 1%" and
    -- "with Melee and Ranged attacks by 1.0%".
    { pattern = "Improves your chance to hit[%a ]* by ([%d%.]+)%%", stat = "HIT", equip = true },
    { pattern = "Improves your chance to get a [Cc]ritical [Ss]trike[%a ]* by ([%d%.]+)%%", stat = "CRIT", equip = true },
    { pattern = "^%+([%d%.]+)%% Hit", stat = "HIT" },
    { pattern = "^%+([%d%.]+)%% Critical Strike", stat = "CRIT" },

    -- Expertise (new in WoW Forever): "Reduces chance to be Dodged or Parried by 1.0%"
    -- and the set-bonus form "...for your attacks to be dodged or parried by 2%".
    { pattern = "to be [Dd]odged or [Pp]arried by ([%d%.]+)%%", stat = "EXPERTISE", equip = true },

    -- Regeneration
    { pattern = "Restores %+?(%d+) mana per 5 sec", stat = "MP5", equip = true },
    { pattern = "Restores %+?(%d+) health per 5 sec", stat = "HP5", equip = true },
    { pattern = "^%+(%d+) [Mm]ana every 5 [Ss]ec", stat = "MP5" },
    { pattern = "^%+?(%d+) [Mm]ana per 5 [Ss]ec", stat = "MP5" },

    -- Attack power
    { pattern = "%+(%d+) ranged Attack Power", stat = "RAP", equip = true },
    { pattern = "Increases ranged attack power by (%d+)", stat = "RAP", equip = true },
    { pattern = "%+(%d+) Attack Power", stat = "AP", equip = true },
    { pattern = "Increases attack power by (%d+)", stat = "AP", equip = true },
    { pattern = "^%+(%d+) Attack Power", stat = "AP" },

    -- Tanking
    { pattern = "Increased Defense %+(%d+)", stat = "DEF", equip = true },
    { pattern = "Increases defense rating by (%d+)", stat = "DEF", equip = true },
    { pattern = "^%+(%d+) Defense", stat = "DEF" },
    { pattern = "Increases your chance to [Dd]odge an attack by ([%d%.]+)%%", stat = "DODGE", equip = true },
    { pattern = "Increases your chance to [Pp]arry an attack by ([%d%.]+)%%", stat = "PARRY", equip = true },
    { pattern = "Increases your chance to [Bb]lock attacks with a shield by ([%d%.]+)%%", stat = "BLOCK", equip = true },
    { pattern = "Increases the block value of your shield by (%d+)", stat = "BLOCKVALUE", equip = true },

    -- Base lines on the item itself (not "Equip:")
    { pattern = "^(%d+) Armor$", stat = "ARMOR" },
    { pattern = "^(%d+) Block$", stat = "BLOCKVALUE" },
    { pattern = "^%+(%d+) Block Value$", stat = "BLOCKVALUE" },
    { pattern = "%(([%d%.]+) damage per second%)", stat = "DPS" },
    { pattern = "^%+(%d+) Strength$", stat = "STR" },
    { pattern = "^%+(%d+) Agility$", stat = "AGI" },
    { pattern = "^%+(%d+) Stamina$", stat = "STA" },
    { pattern = "^%+(%d+) Intellect$", stat = "INT" },
    { pattern = "^%+(%d+) Spirit$", stat = "SPI" },
}

-- Lines that describe an effect we can't turn into a number.
ns.SPECIAL_PREFIXES = { "^Equip: ", "^Use: ", "^Chance on hit: " }
