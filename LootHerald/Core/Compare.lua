-- Loot Herald: compare a dropped item with what the player has equipped.
local _, ns = ...

local Compare = {}
ns.Compare = Compare

-- Inventory slot ids
local HEAD, NECK, SHOULDER, CHEST, WAIST, LEGS, FEET, WRIST, HANDS = 1, 2, 3, 5, 6, 7, 8, 9, 10
local FINGER1, FINGER2, TRINKET1, TRINKET2, BACK, MAINHAND, OFFHAND, RANGED = 11, 12, 13, 14, 15, 16, 17, 18

Compare.SLOT_NAMES = {
    [HEAD] = "Head", [NECK] = "Neck", [SHOULDER] = "Shoulder", [CHEST] = "Chest", [WAIST] = "Waist",
    [LEGS] = "Legs", [FEET] = "Feet", [WRIST] = "Wrist", [HANDS] = "Hands",
    [FINGER1] = "Ring", [FINGER2] = "Ring", [TRINKET1] = "Trinket", [TRINKET2] = "Trinket",
    [BACK] = "Back", [MAINHAND] = "Main Hand", [OFFHAND] = "Off Hand", [RANGED] = "Ranged / Relic",
}

-- equipLoc -> list of slot sets to compare against. The best result wins
-- (so a ring is compared with your weaker ring).
local SIMPLE = {
    INVTYPE_HEAD = { { HEAD } }, INVTYPE_NECK = { { NECK } }, INVTYPE_SHOULDER = { { SHOULDER } },
    INVTYPE_CHEST = { { CHEST } }, INVTYPE_ROBE = { { CHEST } }, INVTYPE_WAIST = { { WAIST } },
    INVTYPE_LEGS = { { LEGS } }, INVTYPE_FEET = { { FEET } }, INVTYPE_WRIST = { { WRIST } },
    INVTYPE_HAND = { { HANDS } }, INVTYPE_FINGER = { { FINGER1 }, { FINGER2 } },
    INVTYPE_TRINKET = { { TRINKET1 }, { TRINKET2 } }, INVTYPE_CLOAK = { { BACK } },
    INVTYPE_RANGED = { { RANGED } }, INVTYPE_RANGEDRIGHT = { { RANGED } },
    INVTYPE_THROWN = { { RANGED } }, INVTYPE_RELIC = { { RANGED } },
}

local OFFHAND_LOCS = { INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true }
local ONEHAND_WEAPON_LOCS = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true }

function Compare.ItemInstant(link)
    local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not fn or not link then return nil end
    local itemID, _, _, equipLoc, icon, classID, subclassID = fn(link)
    return itemID, equipLoc, icon, classID, subclassID
end

local function EquippedLink(slot)
    return GetInventoryItemLink("player", slot)
end

local function EquippedLoc(slot)
    local link = EquippedLink(slot)
    if not link then return nil end
    local _, loc = Compare.ItemInstant(link)
    return loc, link
end

-- Can (and should) this class use the item? Returns ok, reason.
function Compare.CheckUsable(classFile, level, equipLoc, classID, subclassID, respectArmorType)
    if classID == ns.ITEM_CLASS_ARMOR then
        if subclassID == 6 then
            if ns.ARMOR_PREF[classFile] and not ns.CAN_SHIELD[classFile] then
                return false, "Your class can't use shields"
            end
        elseif subclassID and subclassID >= 7 and subclassID <= 11 then
            local relic = ns.RELIC_SUBCLASS[classFile]
            if ns.ARMOR_PREF[classFile] and relic ~= subclassID then
                return false, "That relic is for another class"
            end
        elseif ns.ARMOR_TYPED_SLOTS[equipLoc] and subclassID and subclassID >= 1 and subclassID <= 4 then
            local pref = ns.PreferredArmor(classFile, level)
            if pref then
                if subclassID > pref then
                    return false, string.format("You can't wear %s yet", ns.ARMOR_NAMES[subclassID])
                end
                if respectArmorType and subclassID < pref then
                    return false, string.format("%s isn't your armor type (%s)",
                        ns.ARMOR_NAMES[subclassID], ns.ARMOR_NAMES[pref])
                end
            end
        end
    elseif classID == ns.ITEM_CLASS_WEAPON then
        local prof = ns.WEAPON_PROF[classFile]
        if prof and subclassID and not prof[subclassID] then
            return false, string.format("Your class can't use %s", ns.WEAPON_NAMES[subclassID] or "this weapon")
        end
    end
    return true
end

-- PURE: an item's stats as they count in one hand. Weapon DPS in the off
-- hand is OHDPS (worth far less: off-hand swings deal half damage, and most
-- abilities use the main hand); in any other slot it stays DPS.
function Compare.HandStats(stats, slot)
    if slot ~= OFFHAND or not stats or not stats.DPS then return stats or {} end
    local out = {}
    for k, v in pairs(stats) do out[k] = v end
    out.OHDPS = (out.OHDPS or 0) + out.DPS
    out.DPS = nil
    return out
end

local MAINHAND_LOCS = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true }

-- GAME: every item link in the player's bags (backpack and the four bags).
function Compare.BagLinks()
    local out = {}
    local numSlots = C_Container and C_Container.GetContainerNumSlots
    local getLink = C_Container and C_Container.GetContainerItemLink
    if not (numSlots and getLink) then return out end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local ok, n = pcall(numSlots, bag)
        if ok and type(n) == "number" then
            for slot = 1, n do
                local okLink, link = pcall(getLink, bag, slot)
                if okLink and type(link) == "string" then out[#out + 1] = link end
            end
        end
    end
    return out
end

-- The best item in the bags to hold in `slot` next to a new weapon, for this
-- profile. `locs` says which equip locations fit. Returns link, stats.
function Compare.BestBagPartner(slot, locs, weights, classFile, level)
    local best, bestStats, bestScore
    for _, link in ipairs(Compare.BagLinks()) do
        local _, loc, _, classID, subclassID = Compare.ItemInstant(link)
        if loc and locs[loc] and Compare.CheckUsable(classFile, level, loc, classID, subclassID, false) then
            local stats = Compare.HandStats(ns.ItemReader.GetStats(link, loc).stats, slot)
            local score = ns.Scoring.Score(stats, weights)
            if score > 0 and (not bestScore or score > bestScore) then
                best, bestStats, bestScore = link, stats, score
            end
        end
    end
    return best, bestStats
end

-- Which equipped slots should a new item be compared with?
-- Returns a list of plans (or nil) and an optional note. A plan:
--   slots   = equipped slots the new item (and its partner) would replace
--   newSlot = the slot the new item goes in
--   partner = { link, stats } from the bags that goes in the other hand
--             (a one-hander needs an off-hand to stand up to a two-hander)
function Compare.CandidateSets(equipLoc, classFile, weights, level)
    local mhLoc = EquippedLoc(MAINHAND)
    local mhIs2H = (mhLoc == "INVTYPE_2HWEAPON")
    local function plan(slots, newSlot, partner) return { slots = slots, newSlot = newSlot, partner = partner } end

    if equipLoc == "INVTYPE_2HWEAPON" then
        return { plan({ MAINHAND, OFFHAND }, MAINHAND) }
    end
    if OFFHAND_LOCS[equipLoc] then
        if not mhIs2H then return { plan({ OFFHAND }, OFFHAND) } end
        local link, stats = Compare.BestBagPartner(MAINHAND, MAINHAND_LOCS, weights or {}, classFile, level)
        if not link then
            return nil, "You're using a two-handed weapon and have no one-hander in your bags to pair it with"
        end
        return { plan({ MAINHAND }, OFFHAND, { link = link, stats = stats }) },
            "Paired with " .. link .. " from your bags, against your two-hander"
    end
    if MAINHAND_LOCS[equipLoc] then
        if mhIs2H then
            local locs = { INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true, INVTYPE_WEAPONOFFHAND = true }
            if ns.CAN_DUAL_WIELD[classFile] then locs.INVTYPE_WEAPON = true end
            if not ns.CAN_SHIELD[classFile] then locs.INVTYPE_SHIELD = nil end
            local link, stats = Compare.BestBagPartner(OFFHAND, locs, weights or {}, classFile, level)
            if link then
                return { plan({ MAINHAND }, MAINHAND, { link = link, stats = stats }) },
                    "Paired with " .. link .. " from your bags, against your two-hander"
            end
            return { plan({ MAINHAND }, MAINHAND) },
                "Compared with your two-hander, with an empty off hand (no off-hand item in your bags)"
        end
        local plans = { plan({ MAINHAND }, MAINHAND) }
        if equipLoc == "INVTYPE_WEAPON" and ns.CAN_DUAL_WIELD[classFile] then
            local ohLoc = EquippedLoc(OFFHAND)
            if ohLoc == nil or ONEHAND_WEAPON_LOCS[ohLoc] then
                plans[#plans + 1] = plan({ OFFHAND }, OFFHAND)
            end
        end
        return plans
    end
    local sets = SIMPLE[equipLoc]
    if not sets then return nil end
    local plans = {}
    for _, set in ipairs(sets) do plans[#plans + 1] = plan(set, set[1]) end
    return plans
end

-- Score of everything the player has equipped (each item counted in its own
-- hand). Verdicts are a share of this, so "+2%" means 2% of your whole gear's
-- value for this role, not 2% of one slot.
function Compare.CharacterScore(weights)
    local total = 0
    for slot = HEAD, RANGED do
        if slot ~= 4 then -- shirt
            local link = EquippedLink(slot)
            if link then
                local _, loc = Compare.ItemInstant(link)
                local stats = Compare.HandStats(ns.ItemReader.GetStats(link, loc).stats, slot)
                total = total + ns.Scoring.Score(stats, weights)
            end
        end
    end
    return total
end

-- Hit cap (%) for a profile, or false when the hit cap option is off.
function Compare.HitCapFor(profile)
    local db = ns.db
    if not db or not db.hitCap or not profile then return false end
    if profile.hitCapType == "spell" then return db.hitCapSpell or 17 end
    return db.hitCapMelee or 8
end

-- What a tank's expertise between the soft and hard caps is worth, per point.
-- It only removes parries there, about half the avoided attacks below the
-- soft cap.
Compare.TANK_OVER_SOFT_EXPERTISE = 0.5

-- Expertise caps for a profile: softCap, hardCap, value past the soft cap
-- (0..1). Returns false when the expertise cap option is off. Tanks face the
-- boss, so expertise past the dodge cap still removes parries; everyone else
-- attacks from behind and gains nothing past it.
function Compare.ExpertiseCapFor(profile)
    local db = ns.db
    if not db or not db.expertiseCap or not profile then return false end
    local soft = db.expertiseSoftCap or 6.5
    if profile.role == "TANK" then
        return soft, db.expertiseHardCap or 14, Compare.TANK_OVER_SOFT_EXPERTISE
    end
    return soft, soft, 0
end

-- Total of one percent stat from everything equipped, plus `bonus`.
function Compare.EquippedStat(stat, bonus)
    local total = bonus or 0
    for slot = HEAD, RANGED do
        if slot ~= 4 then -- shirt
            local link = EquippedLink(slot)
            if link then
                local _, loc = Compare.ItemInstant(link)
                total = total + (ns.ItemReader.GetStats(link, loc).stats[stat] or 0)
            end
        end
    end
    return total
end

-- Total Hit % from everything equipped, plus the player's manual bonus.
function Compare.EquippedHit()
    return Compare.EquippedStat("HIT", ns.db and ns.db.hitBonus)
end

-- Total Expertise % from everything equipped, plus the player's manual bonus.
function Compare.EquippedExpertise()
    return Compare.EquippedStat("EXPERTISE", ns.db and ns.db.expertiseBonus)
end

-- Main entry point.
-- result.verdict: UPGRADE / EQUAL / DOWNGRADE / NONE / REVIEW / NOT_USABLE / NOT_GEAR
function Compare.Evaluate(link, profile, weights, opts)
    opts = opts or {}
    local res = { link = link, profile = profile, specials = {}, replaced = {} }
    local _, equipLoc, icon, classID, subclassID = Compare.ItemInstant(link)
    res.icon, res.equipLoc = icon, equipLoc

    if not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP_IGNORE" or equipLoc == "INVTYPE_NON_EQUIP"
        or equipLoc == "INVTYPE_BAG" or equipLoc == "INVTYPE_BODY" or equipLoc == "INVTYPE_TABARD"
        or equipLoc == "INVTYPE_AMMO" or equipLoc == "INVTYPE_QUIVER" then
        res.verdict = "NOT_GEAR"
        return res
    end

    local classFile = opts.classFile or select(2, UnitClass("player"))
    local level = opts.level or UnitLevel("player")
    local respect = opts.respectArmorType
    if respect == nil then respect = not ns.db or ns.db.respectArmorType ~= false end

    local ok, why = Compare.CheckUsable(classFile, level, equipLoc, classID, subclassID, respect)
    if not ok then
        res.verdict, res.reason = "NOT_USABLE", why
        return res
    end

    local plans, note = Compare.CandidateSets(equipLoc, classFile, weights, level)
    res.note = note
    if not plans then
        res.verdict, res.reason = "NONE", note
        return res
    end

    local info = ns.ItemReader.GetStats(link, equipLoc)
    res.stats, res.specials = info.stats, info.specials

    local cap = opts.hitCap
    if cap == nil then cap = Compare.HitCapFor(profile) end
    local gearHit = cap and (opts.gearHit or Compare.EquippedHit()) or 0
    local expSoft, expHard, expOver
    if opts.expertiseCap == nil then
        expSoft, expHard, expOver = Compare.ExpertiseCapFor(profile)
    elseif opts.expertiseCap then
        expSoft, expHard, expOver = opts.expertiseCap[1], opts.expertiseCap[2], opts.expertiseCap[3]
    end
    local gearExp = expSoft and (opts.gearExpertise or Compare.EquippedExpertise()) or 0

    local S = ns.Scoring
    local charScore = opts.characterScore or Compare.CharacterScore(weights)
    local best
    for _, p in ipairs(plans) do
        local oldStats, links, empty, special = {}, {}, true, false
        for _, slot in ipairs(p.slots) do
            local eq = EquippedLink(slot)
            if eq then
                empty = false
                links[#links + 1] = eq
                if eq == link then res.isEquipped = true end
                local _, eqLoc = Compare.ItemInstant(eq)
                local eqInfo = ns.ItemReader.GetStats(eq, eqLoc)
                S.AddStats(oldStats, Compare.HandStats(eqInfo.stats, slot))
                if #eqInfo.specials > 0 then special = true end
            end
        end
        local newStats = Compare.HandStats(info.stats, p.newSlot)
        if p.partner then
            newStats = S.AddStats(S.AddStats({}, newStats), p.partner.stats)
        end
        local newEff, oldEff, capped = newStats, oldStats, false
        if cap then
            local baseHit = gearHit - (oldStats.HIT or 0)
            newEff, capped = S.ApplyHitCap(newStats, baseHit, cap)
            oldEff = S.ApplyHitCap(oldStats, baseHit, cap)
        end
        local expCapped = false
        if expSoft then
            local baseExp = gearExp - (oldStats.EXPERTISE or 0)
            newEff, expCapped = S.ApplyExpertiseCap(newEff, baseExp, expSoft, expHard, expOver)
            oldEff = S.ApplyExpertiseCap(oldEff, baseExp, expSoft, expHard, expOver)
        end
        local newScore, old = S.Score(newEff, weights), S.Score(oldEff, weights)
        local pct, noBase = S.PercentChange(newScore, old, charScore)
        local slotPct = S.PercentChange(newScore, old)
        if not best or pct > best.pct then
            best = { pct = pct, slotPct = slotPct, old = old, new = newScore, links = links, empty = empty,
                     noBase = noBase, slot = p.slots[1], special = special, newEff = newEff, oldEff = oldEff,
                     capped = capped, expCapped = expCapped, partner = p.partner and p.partner.link }
        end
    end

    local newScore = best.new
    res.newScore, res.pct, res.oldScore, res.replaced = newScore, best.pct, best.old, best.links
    res.emptySlot, res.slotName, res.replacedHasSpecial = best.empty, Compare.SLOT_NAMES[best.slot], best.special
    res.diff = S.StatDiff(best.newEff, best.oldEff, weights)
    res.hitCapped = best.capped
    res.partner = best.partner
    res.expertiseCapped = best.expCapped

    local threshold = opts.threshold or (ns.db and ns.db.threshold) or 0.5
    res.verdict = ns.Scoring.Classify(best.pct, threshold, best.noBase, newScore)

    -- Effects we can't put a number on (Use:, Chance on hit:, unusual Equip:).
    -- (A modest loss on the slot itself might be made up by the effect.)
    if #res.specials > 0 and (res.verdict == "NONE" or (res.verdict == "DOWNGRADE" and best.slotPct > -25)) then
        res.verdict = "REVIEW"
        res.reason = "Has an effect Loot Herald can't score - read the tooltip"
    end
    return res
end
