local addonName, ns = ...
local ILvlCheck = ns.ILvlCheck

-- Key check (1.11): is this key a stretch for someone?
--
-- Item level and score alone don't say much, because some specs do far
-- better in keys than others. So each player's highest timed key this season
-- is compared to the key you're about to run, and the room they get depends
-- on their spec:
--
--   room = 2 levels above their best timed key, plus their spec's strength
--
-- Spec strength (Data/SpecStrength.lua) is how much higher or lower the top
-- Warcraft Logs players of that spec time their keys than the average spec,
-- so a strong spec gets more room and a weak one less. It's a nudge to talk
-- before the pull, never a verdict, so the wording stays soft.

local BASE_ROOM = 2

local KeyCheck = {}
ns.KeyCheck = KeyCheck

function KeyCheck.SpecStrength(specID)
    local data = ns.SPEC_STRENGTH
    return data and specID and data.specs[specID] or nil
end

-- "a strong spec in keys" / "a weaker spec in keys" / nil for the middle.
function KeyCheck.SpecWord(specID)
    local strength = KeyCheck.SpecStrength(specID)
    if not strength then
        return nil
    end
    if strength >= 1.5 then
        return "a strong spec in keys this season"
    elseif strength <= -1.5 then
        return "a weaker spec in keys this season"
    end
    return nil
end

-- The key you're about to run: the running one, then the highest key in the
-- group for the dungeon you're in, then your own key.
function ILvlCheck:GetTargetKeyLevel()
    if ns.IS_FOREVER then
        return nil
    end
    if C_ChallengeMode and C_ChallengeMode.GetActiveKeystoneInfo then
        local level = C_ChallengeMode.GetActiveKeystoneInfo()
        if type(level) == "number" and level > 0 and not (issecretvalue and issecretvalue(level)) then
            return level
        end
    end
    local best
    for index = 1, #self.displayOrder do
        local entry = self.players[self.displayOrder[index]]
        local key = entry and self:GetEntryKeystone(entry)
        if key and key.level and (not self.dungeonMapID or not key.mapID or key.mapID == self.dungeonMapID) then
            best = math.max(best or 0, key.level)
        end
    end
    if best then
        return best
    end
    local own = self:GetOwnKeystone()
    return own and own.level or nil
end

-- The unit's highest timed key this season (any dungeon), 0 for none, nil
-- when it can't be read.
function ILvlCheck:GetBestTimedKey(unit)
    if not unit or not C_PlayerInfo or not C_PlayerInfo.GetPlayerMythicPlusRatingSummary then
        return nil
    end
    local summary = C_PlayerInfo.GetPlayerMythicPlusRatingSummary(unit)
    if not summary or (issecretvalue and issecretvalue(summary)) then
        return nil
    end
    local best = 0
    for _, run in ipairs(summary.runs or {}) do
        if run.finishedSuccess and run.bestRunLevel and run.bestRunLevel > best then
            best = run.bestRunLevel
        end
    end
    return best
end

-- { level, best, room, stretch, specWord } for one player, or nil when
-- there's no key or no data.
function KeyCheck.ForEntry(addon, entry, level)
    if not entry or not level then
        return nil
    end
    local best = entry.testBestTimed
    if best == nil and entry.unit then
        best = addon:GetBestTimedKey(entry.unit)
    end
    if best == nil then
        return nil
    end
    local room = math.max(0, math.floor(BASE_ROOM + (KeyCheck.SpecStrength(entry.specID) or 0) + 0.5))
    return {
        level = level,
        best = best,
        room = room,
        stretch = level > best + room,
        specWord = KeyCheck.SpecWord(entry.specID),
    }
end

function ILvlCheck:UpdateKeyChecks()
    local level = self:GetTargetKeyLevel()
    self.targetKeyLevel = level
    for index = 1, #self.displayOrder do
        local entry = self.players[self.displayOrder[index]]
        if entry then
            entry.keyCheck = KeyCheck.ForEntry(self, entry, level)
        end
    end
end

-- The short marker after the score: only when it's a stretch.
function ns.FormatKeyCheck(check)
    if check and check.stretch then
        return "|cfff2a64dkey stretch|r"
    end
    return nil
end

-- Tooltip lines for a player's key check.
function ILvlCheck:AddKeyCheckTooltip(entry)
    local check = entry and entry.keyCheck
    if not check then
        return false
    end
    GameTooltip:AddLine(("Key check for this +%d"):format(check.level), 1, 0.82, 0)
    if check.best > 0 then
        GameTooltip:AddLine(("Highest timed key this season: +%d"):format(check.best), 1, 1, 1)
    else
        GameTooltip:AddLine("No timed key this season yet", 1, 1, 1)
    end
    if entry.specName and check.specWord then
        GameTooltip:AddLine(("%s is %s."):format(entry.specName, check.specWord), 0.65, 0.65, 0.70, true)
    end
    if check.stretch then
        GameTooltip:AddLine(("This key is %d above their best timed. It may be a stretch, worth a quick chat about the route."):format(check.level - check.best), 0.95, 0.65, 0.30, true)
    else
        GameTooltip:AddLine("Within reach for their spec and past keys.", 0.30, 0.85, 0.35, true)
    end
    GameTooltip:AddLine("Spec strength from top Warcraft Logs keys, " .. ((ns.SPEC_STRENGTH and ns.SPEC_STRENGTH.updated) or "?") .. ".", 0.50, 0.50, 0.55, true)
    return true
end
