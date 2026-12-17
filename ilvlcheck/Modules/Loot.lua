local addonName, ns = ...
local ILvlCheck = ns.ILvlCheck

-- Loot helper (1.11): when someone in your group loots gear, a chat line says
-- who it would be an upgrade for, so tradeable loot finds a home.
--
--   Party iLvl Check: Ironhide looted [Fervent Signet] (Ring, 678), they can
--   trade it. Upgrade for: Barkheal +13 (BiS), Frostbolt +6.
--
-- Personal loot can be traded when it isn't an upgrade for the person who
-- got it, so a line only shows when the looter can (or may) trade it and it's
-- an upgrade for someone else. It compares item levels, slot by slot, against
-- the gear each player had when they were last checked (inspected, or sent by
-- their own Party iLvl Check, 1.11 and up), and only counts players whose spec
-- can use the item. With Recommended Stats installed, it also says when the
-- item is on their spec's BiS list (or the second choice) for this content.
--
-- Only shown to you, never posted. /ilvlcheck loot off turns it off.

local Loot = {}
ns.Loot = Loot

local MAX_RECENT = 15
local SAME_DROP_SECONDS = 30
local PREFIX = "|cff66ccffParty iLvl Check:|r "

-- Gear each player had when last checked: [guid] = { slots = { [slot] = ilvl }, specID, classFile, name }
Loot.known = {}
Loot.recent = {}
local seen = {}

local function Secret(value)
    return value ~= nil and issecretvalue and issecretvalue(value)
end

function ns.LootHelperOn()
    return not ILvlCheckDB or ILvlCheckDB.lootHelper ~= false
end

function ns.SetLootHelper(on)
    ILvlCheckDB = ILvlCheckDB or {}
    ILvlCheckDB.lootHelper = on and true or false
end

-- Inventory slots an item can go in, by its equip location.
local EQUIP_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 },
    INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16 },
    INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_RANGED = { 16 },
    INVTYPE_RANGEDRIGHT = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 },
    INVTYPE_HOLDABLE = { 17 },
}

local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs",
    [8] = "Feet", [9] = "Wrist", [10] = "Hands", [11] = "Ring", [12] = "Ring", [13] = "Trinket",
    [14] = "Trinket", [15] = "Back", [16] = "Weapon", [17] = "Off Hand",
}

-- Recommended Stats' BiS slot names, by inventory slot.
local BIS_SLOTS = {
    [1] = { "HEAD" }, [2] = { "NECK" }, [3] = { "SHOULDER" }, [5] = { "CHEST" }, [6] = { "WAIST" },
    [7] = { "LEGS" }, [8] = { "FEET" }, [9] = { "WRIST" }, [10] = { "HANDS" },
    [11] = { "FINGER_1", "FINGER_2" }, [13] = { "TRINKET_1", "TRINKET_2" }, [15] = { "BACK" },
    [16] = { "MAIN_HAND", "OFF_HAND" }, [17] = { "OFF_HAND", "MAIN_HAND" },
}

-- Recommended Stats' spec names, by spec ID.
local SPEC_TOKENS = {
    [71] = "ARMS", [72] = "FURY", [73] = "PROTECTION", [65] = "HOLY", [66] = "PROTECTION",
    [70] = "RETRIBUTION", [253] = "BEASTMASTERY", [254] = "MARKSMANSHIP", [255] = "SURVIVAL",
    [259] = "ASSASSINATION", [260] = "OUTLAW", [261] = "SUBTLETY", [256] = "DISCIPLINE",
    [257] = "HOLY", [258] = "SHADOW", [250] = "BLOOD", [251] = "FROST", [252] = "UNHOLY",
    [262] = "ELEMENTAL", [263] = "ENHANCEMENT", [264] = "RESTORATION", [62] = "ARCANE",
    [63] = "FIRE", [64] = "FROST", [265] = "AFFLICTION", [266] = "DEMONOLOGY", [267] = "DESTRUCTION",
    [268] = "BREWMASTER", [269] = "WINDWALKER", [270] = "MISTWEAVER", [102] = "BALANCE",
    [103] = "FERAL", [104] = "GUARDIAN", [105] = "RESTORATION", [577] = "HAVOC", [581] = "VENGEANCE",
    [1480] = "DEVOURER", [1467] = "DEVASTATION", [1468] = "PRESERVATION", [1473] = "AUGMENTATION",
}

-- Armor each class wears (Enum.ItemArmorSubclass: 1 cloth, 2 leather, 3 mail, 4 plate).
local CLASS_ARMOR = {
    WARRIOR = 4, PALADIN = 4, DEATHKNIGHT = 4, HUNTER = 3, SHAMAN = 3, EVOKER = 3,
    ROGUE = 2, DRUID = 2, MONK = 2, DEMONHUNTER = 2, MAGE = 1, PRIEST = 1, WARLOCK = 1,
}
local ARMOR_SLOTS = {
    INVTYPE_HEAD = true, INVTYPE_SHOULDER = true, INVTYPE_CHEST = true, INVTYPE_ROBE = true,
    INVTYPE_WAIST = true, INVTYPE_LEGS = true, INVTYPE_FEET = true, INVTYPE_WRIST = true, INVTYPE_HAND = true,
}

local function ItemLevel(link)
    local getter = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
    local ok, level = pcall(getter, link)
    if ok and type(level) == "number" and level > 0 then
        return math.floor(level + 0.5)
    end
    return nil
end

local function ItemInstant(link)
    local getter = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not getter then
        return nil
    end
    local itemID, _, _, equipLoc, _, classID, subclassID = getter(link)
    return itemID, equipLoc, classID, subclassID
end

-- { [slot] = ilvl } for the unit's equipped gear. For other players, only
-- while their inspect is loaded.
function Loot.ReadSlots(unit)
    if not unit or not UnitExists(unit) then
        return nil
    end
    local slots, any = {}, false
    for slot in pairs(SLOT_NAMES) do
        local link = GetInventoryItemLink(unit, slot)
        local level = link and ItemLevel(link)
        if level then
            slots[slot] = level
            any = true
        end
    end
    return any and slots or nil
end

local function GuidOf(unit)
    local guid = unit and UnitGUID(unit)
    if not guid or Secret(guid) then
        return nil
    end
    return guid
end

-- Called with a player's gear (from an inspect, their own addon, or yours).
function Loot.Remember(guid, slots, entry)
    if not guid or type(slots) ~= "table" or next(slots) == nil then
        return
    end
    local known = Loot.known[guid] or {}
    known.slots = slots
    if entry then
        known.specID = entry.specID or known.specID
        known.classFile = entry.classFile or known.classFile
        known.name = entry.displayName or known.name
    end
    Loot.known[guid] = known
end

function Loot.RememberEntry(entry, slots)
    if entry and entry.unit and slots then
        Loot.Remember(GuidOf(entry.unit), slots, entry)
    end
end

-- "1:678,3:675,..." and back, for sharing.
function Loot.EncodeSlots(slots)
    local parts = {}
    for slot, level in pairs(slots or {}) do
        parts[#parts + 1] = slot .. ":" .. level
    end
    table.sort(parts)
    return table.concat(parts, ",")
end

function Loot.DecodeSlots(text)
    local slots, any = {}, false
    for slot, level in (text or ""):gmatch("(%d+):(%d+)") do
        slot, level = tonumber(slot), tonumber(level)
        if SLOT_NAMES[slot] and level > 0 and level < 2000 then
            slots[slot] = level
            any = true
        end
    end
    return any and slots or nil
end

-- Everyone in the group now: { unit, guid, name, classFile, specID, slots, isPlayer }.
local function GroupMembers()
    local list = {}
    for _, unit in ipairs(ILvlCheck:GetRosterUnits()) do
        if UnitExists(unit) then
            local guid = GuidOf(unit)
            local name = UnitName(unit)
            if guid and name and not Secret(name) then
                local isPlayer = UnitIsUnit(unit, "player")
                local key = ILvlCheck:GetUnitKey(unit)
                local entry = key and ILvlCheck.players[key]
                local known = Loot.known[guid]
                local _, classFile = UnitClass(unit)
                list[#list + 1] = {
                    unit = unit, guid = guid, name = name, isPlayer = isPlayer, classFile = classFile,
                    specID = isPlayer and ILvlCheck:GetPlayerSpecID() or (entry and entry.specID) or (known and known.specID),
                    slots = isPlayer and Loot.ReadSlots("player") or (known and known.slots),
                }
            end
        end
    end
    return list
end

local function LowestIn(slots, slotList)
    if not slots then
        return nil
    end
    local lowest
    for _, slot in ipairs(slotList) do
        local level = slots[slot]
        if not level then
            -- An empty ring or trinket slot: anything is an upgrade.
            if #slotList > 1 then return 0 end
        elseif not lowest or level < lowest then
            lowest = level
        end
    end
    return lowest
end

local function SpecList(link)
    local getter = (C_Item and C_Item.GetItemSpecInfo) or GetItemSpecInfo
    if not getter then
        return nil
    end
    local ok, specs = pcall(getter, link)
    if ok and type(specs) == "table" then
        return specs
    end
    return nil
end

-- Can this spec (and class) use the item?
local function Fits(member, item)
    if not member.specID then
        return false
    end
    if item.specs then
        return ns.TableContains(item.specs, member.specID)
    end
    if ARMOR_SLOTS[item.equipLoc] and item.classID == 4 and item.subclassID and item.subclassID > 0 then
        return CLASS_ARMOR[member.classFile] == item.subclassID
    end
    return true
end

-- "BiS" / "2nd BiS" from Recommended Stats, or nil.
function Loot.BiSLabel(classFile, specID, itemID, slotList)
    local data = RecommendedStatsData_BiS
    local token = specID and SPEC_TOKENS[specID]
    if type(data) ~= "table" or not classFile or not token or not itemID then
        return nil
    end
    local _, instanceType = GetInstanceInfo()
    local content = (instanceType == "raid") and "RAID" or "MYTHICPLUS"
    local list = data[classFile .. "_" .. token .. "_" .. content]
    if type(list) ~= "table" then
        return nil
    end
    local label
    for _, slot in ipairs(slotList or {}) do
        for _, name in ipairs(BIS_SLOTS[slot] or {}) do
            local pick = list[name]
            if type(pick) == "table" then
                if pick.itemID == itemID then
                    return "BiS"
                elseif pick.altItemID == itemID then
                    label = "2nd BiS"
                end
            end
        end
    end
    return label
end

-- Works out who gains from an item one player looted.
-- Returns { tradeable = true/false/nil, upgrades = { { name, gain, bis } } }.
function Loot.Evaluate(item, looterGuid, members)
    local result = { upgrades = {} }
    for _, member in ipairs(members) do
        if member.guid == looterGuid then
            -- Loot that isn't an upgrade for its owner can be traded.
            local equipped = LowestIn(member.slots, item.slots)
            if equipped then
                result.tradeable = item.level <= equipped or not Fits(member, item)
            end
        elseif Fits(member, item) then
            local equipped = LowestIn(member.slots, item.slots)
            if equipped and item.level > equipped then
                result.upgrades[#result.upgrades + 1] = {
                    name = member.name, classFile = member.classFile, gain = item.level - equipped,
                    bis = Loot.BiSLabel(member.classFile, member.specID, item.itemID, item.slots),
                }
            end
        end
    end
    table.sort(result.upgrades, function(a, b)
        if (a.bis ~= nil) ~= (b.bis ~= nil) then return a.bis ~= nil end
        return a.gain > b.gain
    end)
    return result
end

local function ColorName(name, classFile)
    local color = classFile and RAID_CLASS_COLORS[classFile]
    if color and color.colorStr then
        return ("|c%s%s|r"):format(color.colorStr, name)
    end
    return name
end

function Loot.FormatLine(looter, item, result)
    local upgrades = {}
    for _, up in ipairs(result.upgrades) do
        upgrades[#upgrades + 1] = ("%s +%d%s"):format(ColorName(up.name, up.classFile), up.gain,
            up.bis and (" |cffffd100(" .. up.bis .. ")|r") or "")
    end
    local what = ("%s (%s, %d)"):format(item.link, SLOT_NAMES[item.slots[1]] or "?", item.level)
    local trade
    if looter.isPlayer then
        trade = "It isn't an upgrade for you, so you can trade it."
        return ("You looted %s. %s Upgrade for: %s."):format(what, trade, table.concat(upgrades, ", "))
    end
    trade = result.tradeable and "they can trade it" or "they may be able to trade it"
    return ("%s looted %s, %s. Upgrade for: %s."):format(ColorName(looter.name, looter.classFile), what, trade, table.concat(upgrades, ", "))
end

local function Handle(looterName, link)
    local itemID, equipLoc, classID, subclassID = ItemInstant(link)
    local slots = equipLoc and EQUIP_SLOTS[equipLoc]
    local level = slots and ItemLevel(link)
    if not slots or not level then
        return
    end
    local members = GroupMembers()
    local looter
    local short = Ambiguate(looterName, "short")
    for _, member in ipairs(members) do
        if member.name == short then
            looter = member
            break
        end
    end
    if not looter then
        return
    end
    local item = {
        link = link, itemID = itemID, equipLoc = equipLoc, classID = classID, subclassID = subclassID,
        slots = slots, level = level, specs = SpecList(link),
    }
    local result = Loot.Evaluate(item, looter.guid, members)
    -- Not tradeable (an upgrade for the looter), or nobody gains: say nothing.
    if result.tradeable == false or #result.upgrades == 0 then
        return
    end
    if looter.isPlayer and result.tradeable == nil then
        return
    end
    local line = Loot.FormatLine(looter, item, result)
    table.insert(Loot.recent, 1, { time = date("%H:%M"), line = line })
    while #Loot.recent > MAX_RECENT do
        table.remove(Loot.recent)
    end
    print(PREFIX .. line)
end

-- Waits for the item to load so its item level is right.
function Loot.OnLoot(looterName, link)
    if not ns.LootHelperOn() or ns.IS_FOREVER or not IsInGroup() then
        return
    end
    if Secret(looterName) or Secret(link) or type(looterName) ~= "string" or type(link) ~= "string" then
        return
    end
    if not link:find("|Hitem:") then
        return
    end
    local key = Ambiguate(looterName, "short") .. link
    local now = GetTime()
    if seen[key] and now - seen[key] < SAME_DROP_SECONDS then
        return
    end
    seen[key] = now
    if Item and Item.CreateFromItemLink then
        local item = Item:CreateFromItemLink(link)
        if item and not item:IsItemEmpty() then
            item:ContinueOnItemLoad(function() Handle(looterName, link) end)
            return
        end
    end
    Handle(looterName, link)
end

-- "X receives loot: [item]." lines, as a back-up for loot the encounter
-- event doesn't cover (the end of a Mythic+ run).
local lootPatterns
local function Pattern(format)
    if type(format) ~= "string" then
        return nil
    end
    local pattern = format:gsub("([%(%)%.%[%]%*%+%-%?%^%$])", "%%%1")
    pattern = pattern:gsub("%%s", "(.+)"):gsub("%%d", "%%d+")
    return "^" .. pattern .. "$"
end

function Loot.OnChatLoot(text, playerName)
    if Secret(text) or type(text) ~= "string" then
        return
    end
    if not lootPatterns then
        lootPatterns = {}
        for _, format in ipairs({ LOOT_ITEM_MULTIPLE, LOOT_ITEM }) do
            local pattern = Pattern(format)
            if pattern then lootPatterns[#lootPatterns + 1] = pattern end
        end
        lootPatterns.self = {}
        for _, format in ipairs({ LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_SELF }) do
            local pattern = Pattern(format)
            if pattern then lootPatterns.self[#lootPatterns.self + 1] = pattern end
        end
    end
    for _, pattern in ipairs(lootPatterns) do
        local name, link = text:match(pattern)
        if name and link then
            Loot.OnLoot(name, link)
            return
        end
    end
    for _, pattern in ipairs(lootPatterns.self) do
        local link = text:match(pattern)
        if link then
            Loot.OnLoot(UnitName("player"), link)
            return
        end
    end
end

-- /ilvlcheck loot [on|off|test]
function ILvlCheck:LootCommand(arg)
    if arg == "on" or arg == "off" then
        ns.SetLootHelper(arg == "on")
        print(PREFIX .. ("the loot helper is %s."):format(arg))
        return
    end
    if arg == "test" then
        local link = GetInventoryItemLink("player", 13) or GetInventoryItemLink("player", 1)
        if not link then
            print(PREFIX .. "equip a trinket or a helm first, the test uses it.")
            return
        end
        local _, equipLoc = ItemInstant(link)
        local item = { link = link, slots = EQUIP_SLOTS[equipLoc] or { 13 }, level = ItemLevel(link) or 0 }
        local result = { tradeable = true, upgrades = {
            { name = "Barkheal", classFile = "DRUID", gain = 13, bis = "BiS" },
            { name = "Frostbolt", classFile = "MAGE", gain = 6 },
        } }
        print(PREFIX .. Loot.FormatLine({ name = "Ironhide", classFile = "WARRIOR" }, item, result) .. " |cff8c8c94(test)|r")
        return
    end
    print(PREFIX .. ("the loot helper is %s (/ilvlcheck loot on, off or test)."):format(ns.LootHelperOn() and "on" or "off"))
    if #Loot.recent == 0 then
        print("  No tradeable upgrades seen this session yet.")
        return
    end
    for _, drop in ipairs(Loot.recent) do
        print(("  %s  %s"):format(drop.time, drop.line))
    end
end
