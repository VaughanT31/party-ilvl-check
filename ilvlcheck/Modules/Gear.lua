local addonName, ns = ...
local ILvlCheck = ns.ILvlCheck

-- Enchantable slots for the current season. Like the consumable buff names in
-- Core.lua, this list changes between expansions: update it each season from a
-- current enchanting guide. Off-hand only counts when it's an actual weapon
-- (not a shield or held-in-off-hand item), see IsWeapon below.
local ENCHANT_SLOTS_RETAIL = {
    { slot = 1, label = "Head" },
    { slot = 3, label = "Shoulder" },
    { slot = 5, label = "Chest" },
    { slot = 7, label = "Legs" },
    { slot = 8, label = "Feet" },
    { slot = 11, label = "Ring 1" },
    { slot = 12, label = "Ring 2" },
    { slot = 16, label = "Main Hand" },
    { slot = 17, label = "Off Hand", weaponOnly = true },
}

-- WoW Forever: the slots its enchanting covers (Enchant Necklace, Cloak,
-- Chest, Bracer, Gloves, Boots, Weapon, 2H Weapon, Shield, Off-Hand). The
-- off hand counts when it's a weapon or a shield.
local ENCHANT_SLOTS_FOREVER = {
    { slot = 2, label = "Neck" },
    { slot = 15, label = "Back" },
    { slot = 5, label = "Chest" },
    { slot = 9, label = "Wrist" },
    { slot = 10, label = "Hands" },
    { slot = 8, label = "Feet" },
    { slot = 16, label = "Main Hand" },
    { slot = 17, label = "Off Hand", weaponOrShield = true },
}
local ENCHANT_SLOTS = ns.IS_FOREVER and ENCHANT_SLOTS_FOREVER or ENCHANT_SLOTS_RETAIL

-- Every slot that can carry a socket, checked for empty ones.
local SOCKET_SLOTS = {
    { slot = 1, label = "Head" }, { slot = 2, label = "Neck" }, { slot = 3, label = "Shoulder" },
    { slot = 15, label = "Back" }, { slot = 5, label = "Chest" }, { slot = 9, label = "Wrist" },
    { slot = 10, label = "Hands" }, { slot = 6, label = "Waist" }, { slot = 7, label = "Legs" },
    { slot = 8, label = "Feet" }, { slot = 11, label = "Ring 1" }, { slot = 12, label = "Ring 2" },
    { slot = 13, label = "Trinket 1" }, { slot = 14, label = "Trinket 2" },
    { slot = 16, label = "Main Hand" }, { slot = 17, label = "Off Hand" },
}

-- itemString fields: item:itemID:enchantID:gem1:gem2:gem3:gem4:...
local function ParseLink(link)
    local enchant, g1, g2, g3, g4 = link:match("item:%-?%d*:(%-?%d*):(%-?%d*):(%-?%d*):(%-?%d*):(%-?%d*)")
    local gems = 0
    for _, gem in ipairs({ g1, g2, g3, g4 }) do
        if tonumber(gem) and tonumber(gem) > 0 then
            gems = gems + 1
        end
    end
    return tonumber(enchant) or 0, gems
end

-- Socket count comes from the item's stats (EMPTY_SOCKET_* keys), which reflect
-- the bonus IDs on this exact copy. Returns nil when the item isn't cached yet,
-- so an unloaded item never reads as "no sockets".
local function CountSockets(link)
    local getStats = (C_Item and C_Item.GetItemStats) or GetItemStats
    local stats = getStats and getStats(link)
    if not stats then
        return nil
    end

    local sockets = 0
    for key, value in pairs(stats) do
        if type(key) == "string" and key:find("^EMPTY_SOCKET_") then
            sockets = sockets + value
        end
    end
    return sockets
end

-- Tier set pieces: the five tier slots, counted by the item set they belong
-- to (C_Item.GetItemInfo's setID). The biggest set wins, so a stray crafted or
-- PvP set piece doesn't count. Items the game hasn't cached yet are skipped,
-- so a count can come in low the first time.
local TIER_SLOTS = { 1, 3, 5, 7, 10 } -- head, shoulder, chest, legs, hands

local function CountTierPieces(unit)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not getInfo then
        return nil
    end
    local bySet, best = {}, 0
    for _, slot in ipairs(TIER_SLOTS) do
        local link = GetInventoryItemLink(unit, slot)
        local setID = link and select(16, getInfo(link))
        if setID and setID > 0 then
            bySet[setID] = (bySet[setID] or 0) + 1
            best = math.max(best, bySet[setID])
        end
    end
    return best
end
ns.CountTierPieces = CountTierPieces

local function IsWeapon(link)
    local getInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not getInfo then
        return false
    end
    local classID = select(6, getInfo(link))
    return classID == (Enum.ItemClass and Enum.ItemClass.Weapon or 2)
end

local function IsShield(link)
    local getInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not getInfo then
        return false
    end
    local _, _, _, equipLoc = getInfo(link)
    return equipLoc == "INVTYPE_SHIELD"
end

-- Returns { missingEnchants = { labels }, emptySockets = { labels } } for the
-- unit's equipped gear, or nil when nothing is readable (inspect data gone).
-- For other players this must run while their inspect data is still loaded,
-- i.e. from INSPECT_READY before ClearInspectPlayer.
function ILvlCheck:AuditGear(unit)
    if not unit or not UnitExists(unit) then
        return nil
    end

    local audit = { missingEnchants = {}, emptySockets = {} }
    local anyItem = false

    for _, info in ipairs(ENCHANT_SLOTS) do
        local link = GetInventoryItemLink(unit, info.slot)
        if link then
            anyItem = true
            local counts = true
            if info.weaponOnly then counts = IsWeapon(link) end
            if info.weaponOrShield then counts = IsWeapon(link) or IsShield(link) end
            if counts then
                local enchant = ParseLink(link)
                if enchant == 0 then
                    audit.missingEnchants[#audit.missingEnchants + 1] = info.label
                end
            end
        end
    end

    for _, info in ipairs(SOCKET_SLOTS) do
        local link = GetInventoryItemLink(unit, info.slot)
        if link then
            anyItem = true
            local sockets = CountSockets(link)
            local _, gems = ParseLink(link)
            if sockets and sockets > gems then
                audit.emptySockets[#audit.emptySockets + 1] = info.label
            end
        end
    end

    if not anyItem then
        return nil
    end
    audit.tierPieces = CountTierPieces(unit)
    -- Item level per slot, for the loot helper (1.11, Modules/Loot.lua).
    audit.slots = ns.Loot and ns.Loot.ReadSlots(unit) or nil
    return audit
end

function ILvlCheck:ApplyGearAudit(entry, audit)
    if not entry then
        return
    end

    entry.gearAudit = audit
    if audit and audit.slots and ns.Loot then
        ns.Loot.RememberEntry(entry, audit.slots)
    end
    -- Durability rides on the gear check for its tooltip: shared (1.8), or your own.
    if audit then
        if entry.unit and UnitIsUnit(entry.unit, "player") then
            audit.durability = ns.AverageDurability and ns.AverageDurability()
        else
            audit.durability = entry.durability
        end
    end
    entry.buffStatus = entry.buffStatus or {}
    if audit then
        entry.buffStatus.GEAR = #audit.missingEnchants == 0 and #audit.emptySockets == 0
    else
        entry.buffStatus.GEAR = nil
    end
end

-- Player's own temporary weapon enchant (oil / whetstone). Other players'
-- temporary enchants aren't exposed by any API, so this is self-only.
function ILvlCheck:HasWeaponOil()
    if not GetWeaponEnchantInfo then
        return false
    end
    local hasMainHand = GetWeaponEnchantInfo()
    return hasMainHand and true or false
end

function ILvlCheck:GenerateMockGearAudit()
    local tier = math.random(2, 5)
    if math.random() > 0.4 then
        return { missingEnchants = {}, emptySockets = {}, tierPieces = tier }
    end
    return { missingEnchants = { "Legs", "Ring 2" }, emptySockets = { "Neck" }, tierPieces = tier }
end
