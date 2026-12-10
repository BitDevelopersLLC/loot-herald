-- Loot Herald: shared namespace, defaults and small helpers.
-- Every file in this addon receives (addonName, ns) from the game client.
local ADDON_NAME, ns = ...

ns.ADDON_NAME = ADDON_NAME
ns.TITLE = "Loot Herald"
ns.SHORT = "Loot Herald"
ns.GOLD = "d4af37"
ns.PREFIX = "|cffd4af37[Loot Herald]|r "

local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.VERSION = (GetMeta and GetMeta(ADDON_NAME, "Version")) or "dev"

-- Account-wide settings (SavedVariables: LootHeraldDB)
ns.defaults = {
    enabled = true,
    onlyInInstances = true,   -- only judge rolls inside dungeons (and raids, see below)
    includeRaids = true,
    -- Percent of your whole equipped gear's value for your role: at least
    -- +threshold is an Upgrade, within +/-threshold is About Equal. One slot is
    -- roughly 1/16 of your gear, so +0.5% is a clear gain in that slot.
    threshold = 0.5,
    alertOnEqual = true,      -- "better or equal" -> equal items alert too
    alertOffSpec = true,      -- tell me when it's an upgrade for another spec/role of my class
    alertOnUnscored = true,   -- items with Use:/proc effects we can't score
    respectArmorType = true,  -- a warrior shouldn't Need leather, etc.
    playSound = true,
    raidWarning = true,       -- big centre-screen text for upgrades
    chatSummary = true,       -- one chat line per drop judged
    tooltipLine = true,       -- add a verdict line to item tooltips everywhere
    announceNeed = false,     -- opt-in: post "Need on [item]: +14% upgrade ... (why)" to group chat
    askRoleOnEnter = true,    -- role picker when entering a dungeon
    alertScale = 1.0,
    customWeights = {},       -- [profileKey][STAT] = number (user overrides)
    showWhy = true,           -- "+22 Healing, +8 Int, -5 Spirit" on alerts and tooltips
    groupCheck = true,        -- "also good for: <party member>"
    bindWarning = true,       -- Bind on Equip reminder
    hitCap = true,            -- hit past the cap is worth nothing
    -- Hit caps in % against raid bosses (level +3) for WoW Forever's merged Hit
    -- stat, per community guides and the in-game Skills tab (Blizzard hasn't
    -- published them). Vanilla was 9/16. 5-player dungeon bosses (+2) need less
    -- (about 6% melee). Change with /lh hitcap <melee> <spell> [bonus].
    hitCapMelee = 8,
    hitCapSpell = 17,
    hitBonus = 0,             -- hit from talents/racials that gear doesn't show
    expertiseCap = true,      -- expertise past the caps is worth less, then nothing
    -- Raid-boss dodge (soft cap) and parry (hard cap) chances in %, per
    -- community guides for WoW Forever. Tanks still gain from expertise
    -- between the caps (fewer parries) at half value. Melee DPS attack
    -- from behind, where bosses can't parry, so for them it stops at the
    -- soft cap. Change with /lh expcap <soft> <hard> [bonus].
    expertiseSoftCap = 6.5,
    expertiseHardCap = 14,
    expertiseBonus = 0,       -- expertise from talents/racials that gear doesn't show
    welcomed = false,
}

-- Per-character settings (SavedVariablesPerCharacter: LootHeraldCharDB)
ns.charDefaults = {
    profileKey = nil,     -- chosen class/spec/role profile
    dontAsk = false,      -- skip the picker unless talents or group role change
    lastTree = nil,       -- talent signals when the profile was picked
    lastSpecName = nil,
    lastAssigned = nil,
    history = {},
}

-- Saved-settings format version. Bump it and add a step to MigrateDB when a
-- default that players may already have saved changes meaning.
ns.DB_VERSION = 3

-- Upgrade saved settings from older versions of the addon. ApplyDefaults only
-- fills in missing keys, so a changed default never reaches existing players
-- without this. Values the player set themselves are left alone.
function ns.MigrateDB(db)
    local version = db.dbVersion or 1
    if version < 2 then
        -- 0.2.0: hit caps changed from the Vanilla 9/16 to Forever's 8/17.
        if db.hitCapMelee == 9 then db.hitCapMelee = 8 end
        if db.hitCapSpell == 16 then db.hitCapSpell = 17 end
    end
    if version < 3 then
        -- 0.3.0: the percent is a share of the whole character, not of one
        -- slot, so the old 3% default would hide most real upgrades.
        if db.threshold == 3 then db.threshold = 0.5 end
        -- 0.3.0: "Spell Power" (SP) is split into Healing and Spell Damage.
        -- A player's own SP weight carries over to both.
        for _, custom in pairs(db.customWeights or {}) do
            if type(custom) == "table" and custom.SP then
                custom.HEAL = custom.HEAL or custom.SP
                custom.SPDMG = custom.SPDMG or custom.SP
                custom.SP = nil
            end
        end
    end
    db.dbVersion = ns.DB_VERSION
    return db
end

function ns.ApplyDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if target[k] == nil then
            if type(v) == "table" then
                target[k] = ns.ApplyDefaults({}, v)
            else
                target[k] = v
            end
        end
    end
    return target
end

function ns.Print(fmt, ...)
    local msg = (select("#", ...) > 0) and string.format(fmt, ...) or tostring(fmt)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(ns.PREFIX .. msg)
    else
        print(ns.PREFIX .. msg)
    end
end

ns.debugMode = false
function ns.Debug(fmt, ...)
    if ns.debugMode then ns.Print("|cff888888debug:|r " .. tostring(fmt), ...) end
end

function ns.Color(hex, text)
    return "|cff" .. hex .. tostring(text) .. "|r"
end

-- Verdict colours (hex) used by chat, tooltip and alert text.
ns.VERDICT_COLORS = {
    UPGRADE   = "1eff00",
    EQUAL     = "ffd100",
    OFFSPEC   = "66b3ff",
    REVIEW    = "ff9933",
    DOWNGRADE = "9d9d9d",
    NONE      = "9d9d9d",
    NOT_USABLE = "9d9d9d",
}

-- "+14%", "+1.8%", "-0.4%". Small changes keep one decimal, since a whole
-- character's percent is usually small; "+2.0%" is shortened to "+2%".
function ns.FormatPct(pct)
    if not pct then return "" end
    local sign = pct >= 0 and "+" or "-"
    local a = math.abs(pct)
    local text = (a < 10) and string.format("%.1f", a) or string.format("%.0f", a)
    text = text:gsub("%.0$", "")
    return sign .. text .. "%"
end
