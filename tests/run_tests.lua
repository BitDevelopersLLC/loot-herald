-- Offline tests for Loot Herald's logic (no game client needed).
-- Run from the repository root with Lua 5.1+:   lua tests/run_tests.lua
-- The game API is replaced with small stubs below.

ROOT = ROOT or "."
local ADDON = ROOT .. "/LootHerald/"

-- ---------------------------------------------------------------------------
-- Tiny test framework
-- ---------------------------------------------------------------------------
local passed, failed = 0, 0
local function check(cond, name, detail)
    if cond then
        passed = passed + 1
    else
        failed = failed + 1
        print("FAIL: " .. name .. (detail and ("  (" .. tostring(detail) .. ")") or ""))
    end
end
local function eq(a, b, name) check(a == b, name, "got " .. tostring(a) .. ", want " .. tostring(b)) end
local function near(a, b, name) check(type(a) == "number" and math.abs(a - b) < 0.01, name, "got " .. tostring(a) .. ", want " .. tostring(b)) end

-- ---------------------------------------------------------------------------
-- Game API stubs
-- ---------------------------------------------------------------------------
local ITEMS = {}      -- link -> { loc, class, sub, api = {}, tip = {} }
local EQUIPPED = {}   -- slot -> link
local PLAYER = { class = "DRUID", localized = "Druid", level = 60 }

function GetLocale() return "enUS" end
function UnitClass() return PLAYER.localized, PLAYER.class end
function UnitLevel() return PLAYER.level end
function GetInventoryItemLink(_, slot) return EQUIPPED[slot] end
C_Item = {
    GetItemInfoInstant = function(link)
        local it = ITEMS[link]
        if not it then return nil end
        return 1, "Armor", "Misc", it.loc, 134400, it.class, it.sub
    end,
    GetItemStats = function(link) return (ITEMS[link] or {}).api end,
}
C_TooltipInfo = {
    GetHyperlink = function(link)
        local lines = {}
        for _, t in ipairs((ITEMS[link] or {}).tip or {}) do lines[#lines + 1] = { leftText = t } end
        return { lines = lines }
    end,
}

local BAGS = {}       -- list of links in the bags
C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and #BAGS or 0 end,
    GetContainerItemLink = function(bag, slot) return bag == 0 and BAGS[slot] or nil end,
}

local function item(link, loc, class, sub, api, tip)
    ITEMS[link] = { loc = loc, class = class, sub = sub, api = api or {}, tip = tip or {} }
    return link
end
local ARMOR, WEAPON = 4, 2

-- ---------------------------------------------------------------------------
-- Load the addon's logic files with a shared namespace
-- ---------------------------------------------------------------------------
local ns = {}
local LOGIC = {
    "Core/Init.lua", "Data/SimWeights.lua", "Data/Profiles.lua", "Data/ClassRules.lua", "Data/TooltipPatterns.lua",
    "Core/Scoring.lua", "Core/ItemReader.lua", "Core/Compare.lua", "Core/Role.lua", "Core/Judge.lua", "Core/Announce.lua", "Core/SelfTest.lua",
}
for _, f in ipairs(LOGIC) do
    local chunk, err = loadfile(ADDON .. f)
    assert(chunk, err)
    chunk("LootHerald", ns)
end

-- Every other file must at least compile.
local ALL = {
    "UI/Theme.lua", "UI/AlertFrame.lua", "UI/RolePicker.lua", "UI/Options.lua", "UI/Tooltip.lua",
    "Core/Events.lua", "Core/Slash.lua",
}
for _, f in ipairs(ALL) do
    local chunk, err = loadfile(ADDON .. f)
    check(chunk ~= nil, "compiles: " .. f, err)
end

ns.db = ns.ApplyDefaults({}, ns.defaults)
ns.char = ns.ApplyDefaults({}, ns.charDefaults)

-- ---------------------------------------------------------------------------
-- Profiles
-- ---------------------------------------------------------------------------
do
    local classes = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
    local keys = {}
    for _, c in ipairs(classes) do
        local list = ns.Profiles[c]
        check(list and #list >= 3, "profiles exist for " .. c)
        local trees = {}
        for _, p in ipairs(list or {}) do
            check(not keys[p.key], "unique key " .. p.key)
            keys[p.key] = true
            check(ns.ROLE_LABELS[p.role] ~= nil, "valid role " .. p.key)
            trees[p.tree] = true
            for stat, w in pairs(p.weights) do
                check(ns.STAT_LABELS[stat] ~= nil, "known stat " .. p.key .. "." .. stat)
                check(type(w) == "number", "numeric weight " .. p.key .. "." .. stat)
            end
            check(p.weights.HEAL ~= nil and p.weights.SPDMG ~= nil, "derived weights filled " .. p.key)
        end
        check(trees[1] and trees[2] and trees[3], "all three talent trees covered for " .. c)
    end
    local resto = ns.Role.FindProfile("DRUID", "DRUID_RESTO")
    eq(resto.weights.HEAL, 1.0, "resto HEAL weight")
    eq(ns.Role.FindProfile("MAGE", "MAGE_FIRE").weights.HEAL, 0, "mage gets nothing from healing-only gear")
    eq(ns.Role.FindProfile("MAGE", "MAGE_FIRE").weights.SPDMG, 1.0, "mage values spell damage")
    eq(resto.weights.SPDMG, 0, "healer gets nothing from damage-only gear")
end

-- ---------------------------------------------------------------------------
-- Tooltip parsing
-- ---------------------------------------------------------------------------
do
    local stats, specials = ns.ItemReader.ParseTooltipLines({
        "Robe of Testing",
        "Binds when picked up",
        "Chest", "Cloth",
        "64 Armor",
        "+12 Intellect",
        "|cff00ff00Equip: Increases healing done by spells and effects by up to 33.|r",
        "Equip: Improves your chance to get a critical strike with spells by 1%.",
        "Equip: Restores 4 mana per 5 sec.",
        "Equip: Increases damage done by Fire spells and effects by up to 20.",
        "Equip: Improves your chance to hit by 2%.",
        "(2) Set: +10 Stamina",
        "Use: Restores 375 to 625 mana.",
        "Chance on hit: Blasts the target for 50 Fire damage.",
        "\"Smells faintly of sulfur.\"",
    })
    eq(stats.HEAL, 33, "parse healing")
    eq(stats.CRIT, 1, "parse spell crit as merged crit")
    eq(stats.MP5, 4, "parse mp5")
    eq(stats.SPFIRE, 20, "parse school damage")
    eq(stats.HIT, 2, "parse hit")
    eq(stats.ARMOR, 64, "parse armor line")
    eq(stats.INT, 12, "parse base intellect")
    eq(stats.STA, nil, "set bonus ignored")
    eq(#specials, 2, "two special effect lines")

    local w = ns.ItemReader.ParseTooltipLines({ "Speed 2.60", "45 - 85 Damage", "(25.0 damage per second)",
        "Equip: +24 Attack Power.", "Equip: +12 ranged Attack Power.", "Equip: Increased Defense +7.",
        "Equip: Increases damage and healing done by magical spells and effects by up to 18." })
    near(w.DPS, 25.0, "parse weapon dps")
    eq(w.AP, 24, "parse attack power")
    eq(w.RAP, 12, "parse ranged attack power (not counted as AP)")
    eq(w.DEF, 7, "parse defense")
    eq(w.SP, 18, "parse damage+healing")
end

-- ---------------------------------------------------------------------------
-- Merging API + tooltip
-- ---------------------------------------------------------------------------
do
    local s = ns.ItemReader.Merge({ ITEM_MOD_SPELL_POWER_SHORT = 20, ITEM_MOD_STAMINA_SHORT = 5 }, { HEAL = 20, STA = 5, MP5 = 3 })
    eq(s.HEAL, 20, "API spell power counts as healing (tooltip healing not added again)")
    eq(s.SPDMG, 20, "API spell power counts as spell damage")
    eq(s.SP, nil, "spell power is split, not kept as SP")
    eq(s.STA, 5, "stamina not doubled")
    eq(s.MP5, 3, "tooltip mp5 added")
    local r = ns.ItemReader.Merge({ ITEM_MOD_HIT_RATING_SHORT = 20 }, {})
    near(r.HIT, 2, "hit rating converted to percent (10 rating = 1%)")
    local p = ns.ItemReader.Merge({ ITEM_MOD_HIT_RATING_SHORT = 1 }, {})
    eq(p.HIT, 1, "small hit value treated as percent")
    local g = ns.ItemReader.Merge({ ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30 }, {}, "INVTYPE_RANGED")
    eq(g.RDPS, 30, "ranged weapon dps becomes RDPS")
    eq(g.DPS, nil, "no melee DPS for a bow")
end

-- ---------------------------------------------------------------------------
-- Scoring
-- ---------------------------------------------------------------------------
do
    local S = ns.Scoring
    eq(S.Score({ STR = 10, STA = 10 }, { STR = 1, STA = 0.5 }), 15, "score sum")
    local pct, noBase = S.PercentChange(110, 100)
    near(pct, 10, "percent change")
    eq(noBase, false, "has baseline")
    local _, nb = S.PercentChange(5, 0)
    eq(nb, true, "empty baseline")
    eq(S.Classify(5, 3, false, 10), "UPGRADE", "classify upgrade")
    eq(S.Classify(1, 3, false, 10), "EQUAL", "classify equal")
    eq(S.Classify(-2.9, 3, false, 10), "EQUAL", "classify slight loss as equal")
    eq(S.Classify(-10, 3, false, 10), "DOWNGRADE", "classify downgrade")
    eq(S.Classify(0, 3, true, 0), "NONE", "worthless item")
    eq(S.Classify(100, 3, true, 4), "UPGRADE", "anything useful in empty slot")
    local m = S.MergeWeights({ A = 1, B = 2 }, { B = 5 })
    eq(m.B, 5, "override weight")
    eq(m.A, 1, "keep base weight")
end

-- ---------------------------------------------------------------------------
-- Role detection
-- ---------------------------------------------------------------------------
do
    local R = ns.Role
    local druid = ns.Profiles.DRUID
    eq(R.ChooseProfile(druid, 2, nil, "TANK").key, "DRUID_FERAL_BEAR", "feral + tank role -> bear")
    eq(R.ChooseProfile(druid, 2, nil, nil).key, "DRUID_FERAL_CAT", "feral, no role -> cat (default)")
    eq(R.ChooseProfile(druid, 3, nil, nil).key, "DRUID_RESTO", "tree 3 -> resto")
    eq(R.ChooseProfile(druid, nil, "Guardian", nil).key, "DRUID_FERAL_BEAR", "retail spec name alias")
    eq(R.ChooseProfile(druid, nil, nil, "HEALER").key, "DRUID_RESTO", "healer role only")
    eq(R.ChooseProfile(ns.Profiles.WARRIOR, nil, nil, nil).key, "WARRIOR_ARMS", "no signals -> first profile")
    eq(R.PointsFromTabInfo("Balance", "icon", 31, "file"), 31, "vanilla GetTalentTabInfo shape")
    eq(R.PointsFromTabInfo(283, "Balance", "desc", 136096, 31), 31, "newer GetTalentTabInfo shape")
end

-- ---------------------------------------------------------------------------
-- Compare.Evaluate with fake gear
-- ---------------------------------------------------------------------------
local function reset(class, localized, level)
    for k in pairs(EQUIPPED) do EQUIPPED[k] = nil end
    for k in pairs(BAGS) do BAGS[k] = nil end
    PLAYER.class, PLAYER.localized, PLAYER.level = class, localized, level or 60
    ns.ItemReader.ClearCache()
end

local function evaluate(link, key, opts)
    local p = ns.Role.FindProfile(PLAYER.class, key)
    return ns.Compare.Evaluate(link, p, ns.Role.GetWeights(p), opts)
end

do -- Resto druid head upgrade
    reset("DRUID", "Druid")
    EQUIPPED[1] = item("oldHead", "INVTYPE_HEAD", ARMOR, 2, { ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_SPIRIT_SHORT = 5 })
    local new = item("newHead", "INVTYPE_HEAD", ARMOR, 2, { ITEM_MOD_INTELLECT_SHORT = 8 },
        { "Equip: Increases healing done by spells and effects by up to 22." })
    local r = evaluate(new, "DRUID_RESTO")
    eq(r.verdict, "UPGRADE", "resto: healing helm is an upgrade")
    eq(r.replaced[1], "oldHead", "resto: replaces old helm")
    local cat = evaluate(new, "DRUID_FERAL_CAT")
    eq(cat.verdict, "DOWNGRADE", "cat: healing helm is not an upgrade")

    local mail = item("mailHead", "INVTYPE_HEAD", ARMOR, 3, { ITEM_MOD_INTELLECT_SHORT = 30 })
    eq(evaluate(mail, "DRUID_RESTO").verdict, "NOT_USABLE", "druid can't wear mail")

    local wand = item("wand", "INVTYPE_RANGEDRIGHT", WEAPON, 19, { ITEM_MOD_INTELLECT_SHORT = 5 })
    eq(evaluate(wand, "DRUID_RESTO").verdict, "NOT_USABLE", "druid can't use wands")
end

do -- Off-spec detection through Judge.Item
    reset("DRUID", "Druid")
    ns.char.profileKey = "DRUID_RESTO"
    EQUIPPED[3] = item("oldShoulder", "INVTYPE_SHOULDER", ARMOR, 2, { ITEM_MOD_INTELLECT_SHORT = 12 })
    local agi = item("agiShoulder", "INVTYPE_SHOULDER", ARMOR, 2, { ITEM_MOD_AGILITY_SHORT = 15, ITEM_MOD_STAMINA_SHORT = 10 })
    local res = ns.Judge.Item(agi)
    eq(res.display, "OFFSPEC", "agility shoulders: off-spec for a resto druid")
    check(res.offspec and #res.offspec >= 1, "off-spec list filled")
    check(ns.Judge.ShortText(res) ~= nil, "short text for off-spec")
    ns.char.profileKey = nil
end

do -- Warrior armor type
    reset("WARRIOR", "Warrior", 60)
    EQUIPPED[5] = item("plateChest", "INVTYPE_CHEST", ARMOR, 4, { ITEM_MOD_STRENGTH_SHORT = 10 })
    local mailChest = item("mailChest", "INVTYPE_CHEST", ARMOR, 3, { ITEM_MOD_STRENGTH_SHORT = 20 })
    eq(evaluate(mailChest, "WARRIOR_ARMS").verdict, "NOT_USABLE", "lvl 60 warrior: mail isn't your type")
    eq(evaluate(mailChest, "WARRIOR_ARMS", { respectArmorType = false }).verdict, "UPGRADE", "armor type rule can be off")
    PLAYER.level = 30
    eq(evaluate(mailChest, "WARRIOR_ARMS").verdict, "UPGRADE", "lvl 30 warrior: mail is fine")
    local plate = item("plateLegs", "INVTYPE_LEGS", ARMOR, 4, { ITEM_MOD_STRENGTH_SHORT = 5 })
    eq(evaluate(plate, "WARRIOR_ARMS").verdict, "NOT_USABLE", "lvl 30 warrior: can't wear plate yet")
end

do -- Rings compare against the weaker ring; empty slots; equal items
    reset("ROGUE", "Rogue")
    EQUIPPED[11] = item("strongRing", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 20 })
    EQUIPPED[12] = item("weakRing", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 5 })
    local mid = item("midRing", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 10 })
    local r = evaluate(mid, "ROGUE_COMBAT")
    eq(r.verdict, "UPGRADE", "ring beats the weaker ring")
    eq(r.replaced[1], "weakRing", "ring replaces the weaker ring")

    local same = item("sameRing", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 20 })
    EQUIPPED[12] = item("strongRing2", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 20 })
    eq(evaluate(same, "ROGUE_COMBAT").verdict, "EQUAL", "identical ring is about equal")

    local cloak = item("cloak", "INVTYPE_CLOAK", ARMOR, 1, { ITEM_MOD_AGILITY_SHORT = 3 })
    local c = evaluate(cloak, "ROGUE_COMBAT")
    eq(c.verdict, "UPGRADE", "anything useful fills an empty slot")
    eq(c.emptySlot, true, "empty slot flagged")

    local leatherCloth = item("clothGloves", "INVTYPE_HAND", ARMOR, 1, { ITEM_MOD_AGILITY_SHORT = 30 })
    eq(evaluate(leatherCloth, "ROGUE_COMBAT").verdict, "NOT_USABLE", "rogue skips cloth gloves")
end

do -- Weapons
    reset("WARRIOR", "Warrior", 60)
    EQUIPPED[16] = item("sword", "INVTYPE_WEAPON", WEAPON, 7, { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30 })
    EQUIPPED[17] = item("shield", "INVTYPE_SHIELD", ARMOR, 6, { RESISTANCE0_NAME = 1500, ITEM_MOD_STAMINA_SHORT = 10 })
    local twoH = item("greatsword", "INVTYPE_2HWEAPON", WEAPON, 8, { ITEM_MOD_STRENGTH_SHORT = 25, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 48 })
    local arms = evaluate(twoH, "WARRIOR_ARMS")
    eq(arms.verdict, "UPGRADE", "arms: big two-hander beats sword + shield")
    eq(#arms.replaced, 2, "two-hander replaces both hands")
    local prot = evaluate(twoH, "WARRIOR_PROT")
    check(prot.verdict ~= "UPGRADE", "prot: two-hander doesn't beat the shield", prot.verdict)

    EQUIPPED[16], EQUIPPED[17] = twoH, nil
    local shield2 = item("shield2", "INVTYPE_SHIELD", ARMOR, 6, { RESISTANCE0_NAME = 1700 })
    eq(evaluate(shield2, "WARRIOR_PROT").verdict, "NONE", "off-hand while holding a two-hander")

    local wand = item("wand2", "INVTYPE_RANGEDRIGHT", WEAPON, 19, {})
    eq(evaluate(wand, "WARRIOR_ARMS").verdict, "NOT_USABLE", "warrior can't use wands")
end

do -- Special effects
    reset("MAGE", "Mage")
    EQUIPPED[13] = item("trinketA", "INVTYPE_TRINKET", ARMOR, 0, { ITEM_MOD_INTELLECT_SHORT = 10 })
    EQUIPPED[14] = item("trinketB", "INVTYPE_TRINKET", ARMOR, 0, { ITEM_MOD_INTELLECT_SHORT = 10 })
    local useOnly = item("useTrinket", "INVTYPE_TRINKET", ARMOR, 0, {}, { "Use: Increases spell damage by up to 175 for 20 sec." })
    local r = evaluate(useOnly, "MAGE_FIRE")
    eq(r.verdict, "REVIEW", "use-only trinket asks for a manual look")
    check(ns.Judge.ShortText(r) ~= nil, "review short text")

    local notGear = item("potion", "", 0, 0, {})
    eq(evaluate(notGear, "MAGE_FIRE").verdict, "NOT_GEAR", "non-equippable ignored")
end

do -- Alert decision
    local db = ns.ApplyDefaults({}, ns.defaults)
    check(ns.Judge.ShouldAlert({ display = "UPGRADE" }, db), "alert on upgrade")
    check(ns.Judge.ShouldAlert({ display = "EQUAL" }, db), "alert on equal by default")
    db.alertOnEqual = false
    check(not ns.Judge.ShouldAlert({ display = "EQUAL" }, db), "equal alerts can be turned off")
    check(not ns.Judge.ShouldAlert({ display = "DOWNGRADE" }, db), "no alert on downgrade")
end

-- ---------------------------------------------------------------------------
-- v0.1 release features: why / hit cap / group check / bind warning
-- ---------------------------------------------------------------------------
do -- Pure helpers
    local S = ns.Scoring
    local rows = S.StatDiff({ HEAL = 22, INT = 8 }, { INT = 10, SPI = 5 }, { HEAL = 1, INT = 0.6, SPI = 0.15, STR = 1 })
    eq(rows[1].stat, "HEAL", "diff: biggest effect first")
    eq(#rows, 3, "diff: only changed stats that matter")
    local capped, was = S.ApplyHitCap({ HIT = 3, AGI = 5 }, 8, 9)
    eq(capped.HIT, 1, "hit cap: only 1% of room left")
    eq(was, true, "hit cap: flagged")
    local same = S.ApplyHitCap({ HIT = 1 }, 2, 9)
    eq(same.HIT, 1, "hit cap: under cap untouched")
    eq(S.ApplyHitCap({ HIT = 2 }, 12, 9).HIT, 0, "hit cap: already over cap")
    local arms = ns.Role.FindProfile("WARRIOR", "WARRIOR_ARMS").weights
    near(S.Share({ STR = 10 }, arms, ns.Judge.BestScore({ STR = 10 })), 1, "share: STR is fully an arms stat")
    eq(S.Share({}, {}, ns.Judge.BestScore({})), 0, "share: empty item")

    eq(ns.Judge.BindNote(ns.Judge.BIND_EQUIP, false) ~= nil, true, "bind note for BoE")
    eq(ns.Judge.BindNote(ns.Judge.BIND_PICKUP, true), nil, "no bind note for BoP")
    eq(ns.Judge.BindNote(nil, false), nil, "no bind note when unknown")

    local why = ns.Judge.WhyText({ diff = rows })
    check(why and why:find("+22 Healing", 1, true), "why text names the stat", why)
    eq(ns.Judge.WhyText({ diff = {} }), nil, "no why text without changes")
    check(ns.Judge.WhyText({ diff = { { stat = "HIT", delta = 1, points = 16 } } }):find("+1% Hit", 1, true), "percent stats show %")
end

do -- Evaluate fills the diff
    reset("DRUID", "Druid")
    EQUIPPED[1] = item("oldHead2", "INVTYPE_HEAD", ARMOR, 2, { ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_SPIRIT_SHORT = 5 })
    local new = item("newHead2", "INVTYPE_HEAD", ARMOR, 2, { ITEM_MOD_INTELLECT_SHORT = 8 },
        { "Equip: Increases healing done by spells and effects by up to 22." })
    local r = evaluate(new, "DRUID_RESTO")
    eq(r.diff[1].stat, "HEAL", "evaluate: why leads with healing")
end

do -- Hit cap in a real comparison
    reset("ROGUE", "Rogue")
    EQUIPPED[1] = item("hitHead", "INVTYPE_HEAD", ARMOR, 2, { ITEM_MOD_HIT_RATING_SHORT = 3 })
    EQUIPPED[5] = item("hitChest", "INVTYPE_CHEST", ARMOR, 2, { ITEM_MOD_HIT_RATING_SHORT = 4 })
    EQUIPPED[11] = item("agiRing1", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 10 })
    EQUIPPED[12] = item("agiRing2", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 10 })
    local hitRing = item("hitRing", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_HIT_RATING_SHORT = 3 })
    local capped = evaluate(hitRing, "ROGUE_COMBAT")
    eq(capped.hitCapped, true, "rogue at 7% hit: ring's hit is capped")
    local hitW = ns.Role.FindProfile("ROGUE", "ROGUE_COMBAT").weights.HIT
    near(capped.newScore, hitW, "only 1% hit counts")
    ns.db.hitCap = false
    local uncapped = evaluate(hitRing, "ROGUE_COMBAT")
    near(uncapped.newScore, 3 * hitW, "cap off: all 3% count")
    ns.db.hitCap = true
    eq(ns.Compare.EquippedHit(), 7, "equipped hit adds up")
    eq(ns.Compare.HitCapFor(ns.Role.FindProfile("MAGE", "MAGE_FIRE")), 17, "casters use the Forever spell cap")
    eq(ns.Compare.HitCapFor(ns.Role.FindProfile("ROGUE", "ROGUE_COMBAT")), 8, "melee use the Forever melee cap")
    eq(ns.Compare.HitCapFor(ns.Role.FindProfile("PALADIN", "PALADIN_RET")), 8, "Ret (Spell Power heavy) still uses the melee cap")
end

do -- Expertise caps: pure helper
    local X = ns.Scoring.ApplyExpertiseCap
    -- Melee DPS: soft == hard, nothing counts past the dodge cap.
    local dps, was = X({ EXPERTISE = 3, AGI = 5 }, 5, 6.5, 6.5, 0)
    near(dps.EXPERTISE, 1.5, "expertise dps: only 1.5% of room left")
    eq(was, true, "expertise dps: flagged")
    eq(dps.AGI, 5, "expertise dps: other stats kept")
    local under, wasUnder = X({ EXPERTISE = 3 }, 2, 6.5, 6.5, 0)
    eq(under.EXPERTISE, 3, "expertise dps: under the cap untouched")
    eq(wasUnder, false, "expertise dps: under the cap not flagged")
    near(X({ EXPERTISE = 2 }, 7, 6.5, 6.5, 0).EXPERTISE, 0, "expertise dps: already past the cap")
    -- Tanks: full to 6.5, half to 14, nothing after.
    near(X({ EXPERTISE = 3 }, 5, 6.5, 14, 0.5).EXPERTISE, 2.25, "expertise tank: 1.5 full + 1.5 at half")
    near(X({ EXPERTISE = 3 }, 13, 6.5, 14, 0.5).EXPERTISE, 0.5, "expertise tank: 1 at half before the hard cap")
    near(X({ EXPERTISE = 3 }, 15, 6.5, 14, 0.5).EXPERTISE, 0, "expertise tank: past the hard cap")
    near(X({ EXPERTISE = 4 }, 0, 6.5, 14, 0.5).EXPERTISE, 4, "expertise tank: fresh tank, all counts")
    near(X({ EXPERTISE = 10 }, 0, 6.5, 14, 0.5).EXPERTISE, 8.25, "expertise tank: one item crosses both caps")
    local plain = { AGI = 5 }
    eq(X(plain, 5, 6.5, 6.5, 0), plain, "expertise: item without expertise unchanged")
    eq(X({ EXPERTISE = 3 }, 9, nil).EXPERTISE, 3, "expertise: no cap given, unchanged")
end

do -- Expertise caps in a real comparison
    local EXP_TIP = "Equip: Reduces chance to be Dodged or Parried by %s%%."
    local function setup(class, localized)
        reset(class, localized)
        EQUIPPED[1] = item("expHead", "INVTYPE_HEAD", ARMOR, 2, {}, { EXP_TIP:format("6.0") })
        EQUIPPED[11] = item("agiRingA", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 10 })
        EQUIPPED[12] = item("agiRingB", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 10 })
        return item("expRing", "INVTYPE_FINGER", ARMOR, 0, {}, { EXP_TIP:format("2.0") })
    end
    local function weight(class, key) return ns.Role.GetWeights(ns.Role.FindProfile(class, key)).EXPERTISE end

    local ring = setup("ROGUE", "Rogue")
    eq(ns.Compare.EquippedExpertise(), 6, "equipped expertise adds up")
    local rogue = evaluate(ring, "ROGUE_COMBAT")
    eq(rogue.expertiseCapped, true, "rogue at 6% expertise: ring's expertise is capped")
    near(rogue.newScore, 0.5 * weight("ROGUE", "ROGUE_COMBAT"), "rogue: only 0.5% counts (dodge cap)")
    check(ns.Judge.WhyText(rogue):find("Expertise over the cap counts less", 1, true), "why text explains the expertise cap")
    ns.db.expertiseCap = false
    near(evaluate(ring, "ROGUE_COMBAT").newScore, 2 * weight("ROGUE", "ROGUE_COMBAT"), "expertise cap off: all 2% count")
    ns.db.expertiseCap = true

    ring = setup("WARRIOR", "Warrior")
    local prot = evaluate(ring, "WARRIOR_PROT")
    near(prot.newScore, 1.25 * weight("WARRIOR", "WARRIOR_PROT"), "prot: 0.5% full + 1.5% at half value")
    eq(prot.expertiseCapped, true, "prot: flagged")

    ns.db.expertiseBonus = 1
    eq(ns.Compare.EquippedExpertise(), 7, "expertise bonus from talents is added")
    near(evaluate(ring, "WARRIOR_FURY").newScore, 0, "fury past the dodge cap: expertise worth nothing")
    ns.db.expertiseBonus = 0

    local soft, hard, over = ns.Compare.ExpertiseCapFor(ns.Role.FindProfile("WARRIOR", "WARRIOR_PROT"))
    eq(soft, 6.5, "tank soft cap"); eq(hard, 14, "tank hard cap"); eq(over, 0.5, "tank half value between caps")
    soft, hard, over = ns.Compare.ExpertiseCapFor(ns.Role.FindProfile("WARRIOR", "WARRIOR_ARMS"))
    eq(soft, 6.5, "dps soft cap"); eq(hard, 6.5, "dps stops at the soft cap"); eq(over, 0, "dps nothing past it")
    local fresh = ns.ApplyDefaults({}, ns.defaults)
    eq(fresh.expertiseCap, true, "fresh install: expertise cap on")
    eq(fresh.expertiseSoftCap, 6.5, "fresh install: soft cap 6.5")
    eq(fresh.expertiseHardCap, 14, "fresh install: hard cap 14")
end

do -- Group check (who else wants it)
    local agiLeather = { AGI = 15, STA = 8 }
    local W = ns.Judge.MemberWants
    check(W(agiLeather, "INVTYPE_CHEST", ARMOR, 2, "ROGUE", 60, nil) ~= nil, "group: rogue wants agility leather")
    check(W(agiLeather, "INVTYPE_CHEST", ARMOR, 2, "DRUID", 60, "DPS") ~= nil, "group: cat druid wants it")
    eq(W(agiLeather, "INVTYPE_CHEST", ARMOR, 2, "DRUID", 60, "HEALER"), nil, "group: resto druid doesn't")
    eq(W(agiLeather, "INVTYPE_CHEST", ARMOR, 2, "MAGE", 60, nil), nil, "group: mage can't wear leather")
    eq(W(agiLeather, "INVTYPE_CHEST", ARMOR, 2, "WARRIOR", 60, nil), nil, "group: lvl 60 warrior skips leather")
    local spellCloth = { HEAL = 20, SPDMG = 20, INT = 10 }
    check(W(spellCloth, "INVTYPE_HEAD", ARMOR, 1, "MAGE", 60, nil) ~= nil, "group: mage wants spell cloth")
    eq(W({ STA = 5 }, "INVTYPE_FINGER", ARMOR, 0, "MAGE", 60, "DPS"), nil, "group: stamina-only ring isn't a caster item")
end

do -- Announce Need rolls in group chat
    reset("DRUID", "Druid")
    local resto = ns.Role.FindProfile("DRUID", "DRUID_RESTO")
    local diff = { { stat = "HEAL", delta = 22, points = 22 }, { stat = "INT", delta = 8, points = 4.8 },
                   { stat = "SPI", delta = -5, points = -0.75 } }
    local up = { link = "[Robe of Testing]", display = "UPGRADE", pct = 14.2, profile = resto, diff = diff }
    local msg = ns.Judge.AnnounceText(up)
    eq(msg, "[Loot Herald] Need on [Robe of Testing]: +14% overall upgrade for my Restoration Druid (+22 Healing, +8 Int, -5 Spirit)",
       "announce: upgrade message")
    check(msg and not msg:find("|", 1, true), "announce: no colour codes in chat text")
    local eqRes = { link = "[Ring]", display = "EQUAL", pct = 1, profile = resto }
    eq(ns.Judge.AnnounceText(eqRes), "[Loot Herald] Need on [Ring]: about equal (+1%) for my Restoration Druid", "announce: equal, no why")
    local empty = { link = "[Cloak]", display = "UPGRADE", pct = 100, emptySlot = true, profile = resto, diff = diff }
    check(ns.Judge.AnnounceText(empty):find("fills an empty slot", 1, true), "announce: empty slot wording")
    eq(ns.Judge.AnnounceText({ link = "[X]", display = "DOWNGRADE", pct = -20, profile = resto }), nil, "announce: never for downgrades")
    eq(ns.Judge.AnnounceText({ link = "[X]", display = "OFFSPEC", pct = -5, profile = resto }), nil, "announce: never for off-spec")
    local long = { link = "[" .. string.rep("A", 170) .. "]", display = "UPGRADE", pct = 5, profile = resto, diff = diff }
    local longMsg = ns.Judge.AnnounceText(long)
    check(#longMsg <= 255, "announce: trims the why to fit 255 chars", #longMsg)
    check(longMsg:find("(+22 Healing", 1, true), "announce: keeps the top stat when trimming")

    local A = ns.Announce
    local pat = A.PatternFromFormat("You have selected Need for: %s")
    check(("You have selected Need for: |cff0070dd|Hitem:1234::::|h[Thing]|h|r"):match(pat) ~= nil, "announce: need chat pattern matches")
    check(("You have selected Greed for: [Thing]"):match(pat) == nil, "announce: greed line ignored")
    eq(A.ItemID("|cff0070dd|Hitem:1234::::|h[Thing]|h|r"), 1234, "announce: item id from link")
    eq(A.PickChannel(true, true, true), "INSTANCE_CHAT", "announce: instance group chat first")
    eq(A.PickChannel(false, true, true), "RAID", "announce: raid")
    eq(A.PickChannel(false, false, true), "PARTY", "announce: party")
    eq(A.PickChannel(false, false, false), nil, "announce: solo posts nothing")
    eq(ns.defaults.announceNeed, false, "announce: off by default")
end

do -- Maintenance helpers
    local T = ns.SelfTest
    eq(T.IsNewer("1.61.0", "1.60.1"), true, "selftest: newer minor")
    eq(T.IsNewer("1.60.1", "1.60.1"), false, "selftest: same version")
    eq(T.IsNewer("1.60.1", "1.61.0"), false, "selftest: older")
    eq(T.IsNewer("1.60.10", "1.60.9"), true, "selftest: numeric, not text, comparison")
    check(type(ns.DATA_REVIEWED_FOR) == "string", "data reviewed-for version is set")

    local L = ns.ItemReader.LooksLikeMissedStat
    eq(L("Equip: Increases spell penetration by up to 10."), true, "missed stat: 'by up to N'")
    eq(L("Equip: Improves your haste by 2%."), true, "missed stat: 'by N%'")
    eq(L("Equip: +15 Haste."), true, "missed stat: '+N'")
    eq(L("Equip: Increases your movement speed slightly."), false, "special effect isn't a missed stat")
    eq(L("Use: Restores 375 to 625 mana."), false, "Use: lines ignored")

    local _, _, unknown = ns.ItemReader.Merge({ ITEM_MOD_STAMINA_SHORT = 5, ITEM_MOD_NEW_THING_SHORT = 7 }, {})
    eq(#unknown, 1, "merge reports unknown API stat keys")
    eq(unknown[1], "ITEM_MOD_NEW_THING_SHORT", "unknown key name")
end

-- ---------------------------------------------------------------------------
-- WoW Forever data review (2026-12-07): tooltip wording, new stats, settings
-- ---------------------------------------------------------------------------
do
    local P = ns.ItemReader.ParseTooltipLines
    local f = P({
        "Equip: Improves your chance to hit by 1.5%.",
        "Equip: Improves your chance to get a critical strike by 1.0%.",
        "Equip: Increases your chance to Dodge an attack by 1.5%.",
        "Equip: Reduces chance to be Dodged or Parried by 1.0%.",
        "Equip: Restores +7 mana per 5 sec.",
    })
    near(f.HIT, 1.5, "forever: decimal hit percent")
    near(f.CRIT, 1.0, "forever: decimal crit percent")
    near(f.DODGE, 1.5, "forever: capitalised Dodge with decimal")
    near(f.EXPERTISE, 1.0, "forever: expertise line")
    eq(f.MP5, 7, "forever: 'Restores +7 mana per 5 sec'")

    near(P({ "Equip: Improves your chance to get a Critical Strike with Melee and Ranged attacks by 1.0%." }).CRIT, 1,
        "forever: legacy melee/ranged crit wording")
    near(P({ "Equip: Improves your chance to get a Critical Strike with Spells by 1.0%." }).CRIT, 1,
        "forever: legacy spell crit wording")
    near(P({ "Equip: Improves your chance to hit with spells by 1%." }).HIT, 1, "forever: legacy spell hit wording")
    near(P({ "(2) Set: Reduces the chance for your attacks to be dodged or parried by 2%." }).EXPERTISE or 0, 0,
        "forever: set-bonus expertise ignored (set bonuses aren't scored)")
    near(P({ "Equip: Reduces the chance for your attacks to be dodged or parried by 2%." }).EXPERTISE, 2,
        "forever: long expertise wording")
    eq(P({ "6 mana per 5 sec." }).MP5, 6, "forever: bare mana per 5 line")
    eq(P({ "+30 Block Value" }).BLOCKVALUE, 30, "forever: +N Block Value line")
    eq(P({ "Equip: Increases spell damage and healing by up to 18." }).SP, 18, "forever: short spell power wording (parsed as SP, split in Merge)")

    local h = P({ "Equip: Increases healing done by up to 42 and damage done by up to 14 for all magical spells and effects." })
    eq(h.HEAL, 42, "forever: healing part of a healing+damage line")
    eq(h.SPDMG, 14, "forever: damage part of a healing+damage line")

    -- Healing gear: worth 42 to a healer, 14 to a caster.
    local resto = ns.Role.FindProfile("DRUID", "DRUID_RESTO").weights
    local fire = ns.Role.FindProfile("MAGE", "MAGE_FIRE").weights
    near(ns.Scoring.Score(h, resto), 42, "healer values the healing part")
    near(ns.Scoring.Score(h, fire), 14, "caster values the damage part")

    -- Percent from the tooltip beats an API number that may be a rating.
    local m, src = ns.ItemReader.Merge({ ITEM_MOD_HIT_RATING_SHORT = 5 }, { HIT = 0.5 })
    near(m.HIT, 0.5, "tooltip percent beats ambiguous API value")
    eq(src.HIT, "tooltip (percent)", "source says tooltip percent")
    local e = ns.ItemReader.Merge({ ITEM_MOD_EXPERTISE_RATING_SHORT = 10, ITEM_MOD_HASTE_RATING_SHORT = 20 }, {})
    near(e.EXPERTISE, 1, "API expertise rating maps and converts")
    near(e.HASTE, 2, "API haste rating maps and converts")

    eq(ns.ItemReader.LooksLikeMissedStat("Equip: Improves something new by 1.5%."), true, "missed stat: decimal percent")

    -- Weights reflect Forever changes.
    local cat = ns.Role.FindProfile("DRUID", "DRUID_FERAL_CAT").weights
    check((cat.DPS or 0) > 0, "forever: feral cat values weapon DPS")
    check((ns.Role.FindProfile("DRUID", "DRUID_FERAL_BEAR").weights.DPS or 0) > 0, "forever: bear values weapon DPS")
    local ret = ns.Role.FindProfile("PALADIN", "PALADIN_RET").weights
    check(ret.SPDMG > 0.5 and ret.SPHOLY > 0, "forever: Ret values spell damage and Holy damage")
    eq(ret.HEAL, 0, "forever: Ret gets nothing from healing power")
    check(ns.Role.FindProfile("PALADIN", "PALADIN_PROT").weights.SPDMG >= 0.8, "forever: Prot Paladin values spell damage")
    local enh = ns.Role.FindProfile("SHAMAN", "SHAMAN_ENH").weights
    check(enh.STR > enh.AGI, "forever: Enhancement values Strength over Agility")
    for _, list in pairs(ns.Profiles) do
        for _, p in ipairs(list) do
            if p.role ~= "HEALER" and p.weights.HIT and p.weights.HIT >= 10 and p.hitCapType == "melee" and p.weights.DPS and p.weights.DPS >= 5 then
                check((p.weights.EXPERTISE or 0) > 0, "forever: melee profile values expertise: " .. p.key)
            end
        end
    end
    eq(ns.STAT_SHORT.EXPERTISE, "Expertise", "expertise short label")
    eq(ns.PERCENT_STAT.EXPERTISE, true, "expertise shown as percent")

    -- Saved-settings migration.
    local old = ns.MigrateDB({ hitCapMelee = 9, hitCapSpell = 16 })
    eq(old.hitCapMelee, 8, "migrate: old default melee cap updated")
    eq(old.hitCapSpell, 17, "migrate: old default spell cap updated")
    eq(old.dbVersion, ns.DB_VERSION, "migrate: version recorded")
    local custom = ns.MigrateDB({ hitCapMelee = 6, hitCapSpell = 11 })
    eq(custom.hitCapMelee, 6, "migrate: player's own melee cap kept")
    eq(custom.hitCapSpell, 11, "migrate: player's own spell cap kept")
    local again = ns.MigrateDB({ hitCapMelee = 9, hitCapSpell = 16, dbVersion = 2 })
    eq(again.hitCapMelee, 9, "migrate: runs once (already-migrated 9 kept)")
    local fresh = ns.MigrateDB(ns.ApplyDefaults({}, ns.defaults))
    eq(fresh.hitCapMelee, 8, "fresh install: melee cap 8")
    eq(fresh.hitCapSpell, 17, "fresh install: spell cap 17")
end


-- ---------------------------------------------------------------------------
-- v0.3.0: simulator weights, healing/damage split, weapons, whole-character %
-- (prompted by player feedback on Reddit, 2026-12-10; see CREDITS.md)
-- ---------------------------------------------------------------------------
do -- Simulator weights are wired in
    for key in pairs(ns.SimWeights) do
        local found
        for _, list in pairs(ns.Profiles) do
            for _, p in ipairs(list) do if p.key == key then found = p end end
        end
        -- Tracked so the review sees changes, but not used: these presets never
        -- run out of mana (see the Priest comment in Data/Profiles.lua).
        local trackedOnly = { PRIEST_DISC = true, PRIEST_HOLY = true, PALADIN_PROT = true }
        if trackedOnly[key] then
            check(found and not found.sim and found.source, "tracked-only sim preset is cross-checked instead: " .. key)
        else
            check(found and found.sim, "simulator weights used by a sim profile: " .. key)
        end
    end
    for _, list in pairs(ns.Profiles) do
        for _, p in ipairs(list) do
            for stat, w in pairs(p.weights) do
                check(w >= 0, "no negative weight: " .. p.key .. "." .. stat)
            end
            check(p.weights.SP == nil, "no combined SP weight left: " .. p.key)
            if p.sim then check(type(p.simPreset) == "string", "sim preset name kept: " .. p.key) end
        end
    end
    check(type(ns.SIM_SOURCE.commit) == "string", "simulator commit recorded")
    local fury = ns.Role.FindProfile("WARRIOR", "WARRIOR_FURY").weights
    check(fury.OHDPS > 0 and fury.OHDPS < fury.DPS / 2, "fury: off-hand weapon DPS worth far less than main hand")
    eq(fury.STA, 0.1, "extra: small survival Stamina laid over the simulator's value")
    check(ns.Role.FindProfile("WARRIOR", "WARRIOR_PROT").weights.HIT < 1, "prot warrior: hit barely matters (simulator)")
    check(ns.Role.FindProfile("PRIEST", "PRIEST_SHADOW").weights.SPPEN > 1, "shadow: spell piercing valued")
end

do -- The Reddit screenshot: Resto Druid, Hefty Battlehammer of Healing vs Jagged Star of Magic
    reset("DRUID", "Druid", 20)
    EQUIPPED[16] = item("hefty", "INVTYPE_2HWEAPON", WEAPON, 5, {}, {
        "Hefty Battlehammer of Healing", "Two-Hand", "(12.5 damage per second)", "+9 Intellect",
        "Equip: Increases healing done by up to 34 and damage done by up to 11 for all magical spells and effects." })
    local star = item("star", "INVTYPE_WEAPONMAINHAND", WEAPON, 4, {}, {
        "Jagged Star of Magic", "Main Hand", "(8.2 damage per second)", "+3 Intellect",
        "Equip: Increases damage and healing done by magical spells and effects by up to 14." })
    local resto = evaluate(star, "DRUID_RESTO")
    local why = ns.Judge.WhyText(resto)
    check(why:find("-20 Healing", 1, true), "screenshot: resto sees -20 Healing (34 -> 14), as the game does", why)
    check(not why:find("Spell Power", 1, true) and not why:find("Spell Damage", 1, true),
        "screenshot: no spell damage in a healer's why line", why)
    eq(resto.verdict, "DOWNGRADE", "screenshot: still a downgrade for resto")
    check(resto.note and resto.note:find("empty off hand", 1, true), "screenshot: says the off hand is empty", resto.note)

    local balance = evaluate(star, "DRUID_BALANCE")
    local bwhy = ns.Judge.WhyText(balance)
    check(bwhy:find("+3 Spell Damage", 1, true), "screenshot: balance sees +3 Spell Damage (11 -> 14)", bwhy)

    -- With an off-hand in the bags, the one-hander is judged as a pair.
    BAGS[1] = item("orb", "INVTYPE_HOLDABLE", ARMOR, 0, { ITEM_MOD_INTELLECT_SHORT = 6 },
        { "Equip: Increases healing done by spells and effects by up to 24." })
    BAGS[2] = item("junkOrb", "INVTYPE_HOLDABLE", ARMOR, 0, { ITEM_MOD_SPIRIT_SHORT = 1 })
    local paired = evaluate(star, "DRUID_RESTO")
    eq(paired.partner, "orb", "pairing: best off-hand from the bags is used")
    check(paired.note:find("Paired with orb", 1, true), "pairing: note names the off-hand", paired.note)
    check(paired.pct > resto.pct, "pairing: one-hander plus off-hand scores better than the one-hander alone")
end

do -- Off-hand items while holding a two-hander
    reset("WARRIOR", "Warrior", 60)
    EQUIPPED[16] = item("bigAxe", "INVTYPE_2HWEAPON", WEAPON, 1, { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 50 })
    local shield = item("tankShield", "INVTYPE_SHIELD", ARMOR, 6, { RESISTANCE0_NAME = 1700, ITEM_MOD_STAMINA_SHORT = 12 })
    local none = evaluate(shield, "WARRIOR_PROT")
    eq(none.verdict, "NONE", "off-hand, two-hander, empty bags: can't judge")
    check(none.reason:find("no one-hander in your bags", 1, true), "off-hand: explains why", none.reason)
    BAGS[1] = item("bagSword", "INVTYPE_WEAPON", WEAPON, 7, { ITEM_MOD_STAMINA_SHORT = 10, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 35 })
    local withSword = evaluate(shield, "WARRIOR_PROT")
    eq(withSword.partner, "bagSword", "off-hand: paired with a one-hander from the bags")
    check(withSword.verdict ~= "NONE", "off-hand: now judged", withSword.verdict)
end

do -- Off-hand weapon DPS counts as off-hand
    local hs = ns.Compare.HandStats({ DPS = 30, AGI = 5 }, 17)
    eq(hs.OHDPS, 30, "hand stats: off-hand DPS")
    eq(hs.DPS, nil, "hand stats: no main-hand DPS in the off hand")
    eq(ns.Compare.HandStats({ DPS = 30 }, 16).DPS, 30, "hand stats: main hand unchanged")

    reset("ROGUE", "Rogue")
    local w = ns.Role.FindProfile("ROGUE", "ROGUE_COMBAT").weights
    EQUIPPED[16] = item("mhSword", "INVTYPE_WEAPON", WEAPON, 7, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40 })
    EQUIPPED[17] = item("ohSword", "INVTYPE_WEAPON", WEAPON, 7, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30 })
    local better = item("ohBetter", "INVTYPE_WEAPONOFFHAND", WEAPON, 15, { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 35 })
    local r = evaluate(better, "ROGUE_COMBAT", { characterScore = 1000 })
    near(r.newScore - r.oldScore, 5 * w.OHDPS, "off-hand dagger: +5 DPS at the off-hand weight")
    near(ns.Compare.CharacterScore(w), 40 * w.DPS + 30 * w.OHDPS, "character score counts each weapon in its own hand")
end

do -- Percent of the whole character
    near(ns.Scoring.PercentChange(12, 10, 200), 1, "whole-character percent: +2 of 200 = +1%")
    local _, nb = ns.Scoring.PercentChange(5, 0, 100)
    eq(nb, true, "whole-character percent: empty slot still flagged")
    near(ns.Scoring.PercentChange(12, 10), 20, "slot percent without a baseline")

    reset("ROGUE", "Rogue")
    EQUIPPED[1] = item("bigHead", "INVTYPE_HEAD", ARMOR, 2, { ITEM_MOD_AGILITY_SHORT = 90 })
    EQUIPPED[11] = item("smallRing", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 10 })
    EQUIPPED[12] = item("smallRing2", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 10 })
    local ring = item("ring11", "INVTYPE_FINGER", ARMOR, 0, { ITEM_MOD_AGILITY_SHORT = 11 })
    local r = evaluate(ring, "ROGUE_COMBAT")
    near(r.pct, 1 / 110 * 100, "+1 Agi on a 110-Agi character is +0.9%, not +10%")
    eq(r.verdict, "UPGRADE", "a +0.9% gain passes the 0.5% threshold")
    eq(ns.Judge.ShortText(r):find("overall", 1, true) ~= nil, true, "short text says overall")
end

do -- Formatting, rating conversion, Spell Piercing, migration
    eq(ns.FormatPct(14.2), "+14%", "pct: big numbers whole")
    eq(ns.FormatPct(1.84), "+1.8%", "pct: small numbers one decimal")
    eq(ns.FormatPct(2.0), "+2%", "pct: trailing .0 dropped")
    eq(ns.FormatPct(-0.44), "-0.4%", "pct: negative")
    near(ns.ItemReader.Merge({ ITEM_MOD_CRIT_RATING_SHORT = 14 }, {}).CRIT, 1, "crit rating: 14 per 1%")
    near(ns.ItemReader.Merge({ ITEM_MOD_PARRY_RATING_SHORT = 15 }, {}).PARRY, 1, "parry rating: 15 per 1%")
    near(ns.ItemReader.Merge({ ITEM_MOD_HIT_RATING_SHORT = 20 }, {}).HIT, 2, "hit rating: 10 per 1%")
    eq(ns.ItemReader.ParseTooltipLines({ "Equip: Decreases the magical resistances of your spell targets by 10." }).SPPEN, 10,
        "spell piercing: classic wording")
    eq(ns.ItemReader.ParseTooltipLines({ "Equip: Increases your spell piercing by 8." }).SPPEN, 8, "spell piercing: Forever wording")
    eq(ns.ItemReader.Merge({ ITEM_MOD_SPELL_PENETRATION_SHORT = 5 }, {}).SPPEN, 5, "spell piercing: API key")

    local old = ns.MigrateDB({ dbVersion = 2, threshold = 3, customWeights = { DRUID_RESTO = { SP = 1.2, INT = 0.5 } } })
    eq(old.threshold, 0.5, "migrate v3: old 3% threshold becomes 0.5%")
    eq(old.customWeights.DRUID_RESTO.HEAL, 1.2, "migrate v3: SP override carries to HEAL")
    eq(old.customWeights.DRUID_RESTO.SPDMG, 1.2, "migrate v3: SP override carries to SPDMG")
    eq(old.customWeights.DRUID_RESTO.SP, nil, "migrate v3: SP override removed")
    eq(ns.MigrateDB({ dbVersion = 2, threshold = 1 }).threshold, 1, "migrate v3: player's own threshold kept")
    eq(ns.defaults.threshold, 0.5, "fresh install: 0.5% threshold")
end


do -- v0.3.0: healers and casters match the published mana-limited Forever sims
    local healers = { {"PALADIN","PALADIN_HOLY"}, {"PRIEST","PRIEST_DISC"}, {"PRIEST","PRIEST_HOLY"},
                      {"SHAMAN","SHAMAN_RESTO"}, {"DRUID","DRUID_RESTO"} }
    for _, h in ipairs(healers) do
        local p = ns.Role.FindProfile(h[1], h[2])
        local w = p.weights
        check(w.INT >= 1.5 and w.INT <= 3.5, "healer Int in the sims' range: " .. h[2])
        check(w.MP5 >= 1.5 and w.MP5 <= 4, "healer Mp5 in the sims' range: " .. h[2])
        check(w.CRIT >= 8 and w.HASTE > 0, "healer crit and haste valued: " .. h[2])
        check(p.source ~= nil, "healer says where its weights came from: " .. h[2])
        -- The question players ask: +25 Intellect beats +10 Healing for every healer.
        check(25 * w.INT > 10 * w.HEAL, "25 Int beats 10 Healing: " .. h[2])
    end
    for _, k in ipairs({ "MAGE_ARCANE", "MAGE_FIRE", "MAGE_FROST" }) do
        check(ns.Role.FindProfile("MAGE", k).weights.HIT >= 14, "mage hit per the sims: " .. k)
    end
    check(ns.Role.FindProfile("WARLOCK", "WARLOCK_AFF").weights.HIT < ns.Role.FindProfile("WARLOCK", "WARLOCK_DESTRO").weights.HIT,
        "affliction leans on hit less than destruction")
end

do -- Crash safety: every profile of every class works on a stat-heavy item.
    -- Guards automated weight updates: regenerated weights must never crash
    -- scoring or produce NaN / infinite / negative numbers.
    local localized = { WARRIOR="Warrior", PALADIN="Paladin", HUNTER="Hunter", ROGUE="Rogue", PRIEST="Priest",
        SHAMAN="Shaman", MAGE="Mage", WARLOCK="Warlock", DRUID="Druid" }
    local api = {
        ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_AGILITY_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 10,
        ITEM_MOD_INTELLECT_SHORT = 10, ITEM_MOD_SPIRIT_SHORT = 5, ITEM_MOD_CRIT_RATING_SHORT = 14,
        ITEM_MOD_HIT_RATING_SHORT = 10, ITEM_MOD_HASTE_RATING_SHORT = 10,
    }
    local profiles = 0
    for class, list in pairs(ns.Profiles) do
        for _, prof in ipairs(list) do
            profiles = profiles + 1
            for stat, w in pairs(ns.Role.GetWeights(prof)) do
                check(type(w) == "number" and w == w and w >= 0 and w < math.huge,
                    "finite weight: " .. prof.key .. "." .. stat)
            end
            reset(class, localized[class] or class)
            EQUIPPED[1] = item("smokeOld" .. prof.key, "INVTYPE_HEAD", ARMOR, 1, { ITEM_MOD_STAMINA_SHORT = 5 })
            local new = item("smokeNew" .. prof.key, "INVTYPE_HEAD", ARMOR, 1, api,
                { "Equip: Increases healing done by spells and effects by up to 22.",
                  "Equip: Increases damage and healing done by magical spells and effects by up to 11." })
            local ok, r = pcall(function() return evaluate(new, prof.key) end)
            check(ok, "evaluate does not crash: " .. prof.key, ok and nil or r)
            if ok and r.newScore then
                check(r.newScore == r.newScore and r.newScore < math.huge, "finite score: " .. prof.key)
            end
            local ok2 = pcall(function() return ns.Role.GetWeights(prof) end)
            check(ok2, "weights load: " .. prof.key)
        end
    end
    check(profiles >= 28, "all profiles covered by the smoke test")
end

print(string.format("\n%d passed, %d failed", passed, failed))
if failed > 0 and os and os.exit then os.exit(1) end
