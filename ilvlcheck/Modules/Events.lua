local addonName, ns = ...
local ILvlCheck = ns.ILvlCheck

local GetMinimumItemLevel = ns.GetMinimumItemLevel

function ILvlCheck:GROUP_ROSTER_UPDATE()
    if self:IsKeystoneTimerRunning() then
        self:HideForActiveKeystone()
        return
    end

    -- Raids fire this constantly (subgroup moves, people zoning), and every
    -- rescan starts the inspect queue again, so wait for it to settle.
    if self.frame and self:IsDisplaying() and not self.rosterRefreshQueued then
        self.rosterRefreshQueued = true
        C_Timer.After(IsInRaid() and 2 or 0.5, function()
            ILvlCheck.rosterRefreshQueued = false
            if ILvlCheck:IsDisplaying() and not ILvlCheck.testMode then
                ILvlCheck:RefreshPartyScan(true)
            end
        end)
    end
end

-- Entering a dungeon only opens the window when the popup setting says so
-- (1.6: ready checks by default, Modules/ReadyCheck.lua).
function ILvlCheck:PLAYER_ENTERING_WORLD()
    if ns.PopsUpInDungeons() then
        self:AutoShowForPartyInstance(true)
    end
end

function ILvlCheck:IsFivePlayerPartyInstance()
    local _, instanceType, _, _, maxPlayers = GetInstanceInfo()
    return instanceType == "party" and maxPlayers == 5
end

function ILvlCheck:IsKeystoneTimerRunning()
    return C_ChallengeMode and C_ChallengeMode.IsChallengeModeActive and C_ChallengeMode.IsChallengeModeActive() == true
end

function ILvlCheck:CancelActiveScan()
    self.scanToken = self.scanToken + 1
    self:ResetInspectState()
end

function ILvlCheck:HideForActiveKeystone()
    self:CancelActiveScan()
    self:HideMini(true)

    if self.frame and self.frame:IsShown() then
        self.frame:Hide()
    end
end

function ILvlCheck:AutoShowForPartyInstance(fromEnteringWorld)

    local function showAndScan()
        if not ILvlCheck:IsFivePlayerPartyInstance() or ILvlCheck:IsKeystoneTimerRunning() then
            return
        end

        if not ILvlCheck.frame then
            ILvlCheck:CreateUI()
        end

        if ILvlCheck.frame.minEditBox then
            ILvlCheck.frame.minEditBox:SetText(GetMinimumItemLevel() or "")
        end

        if ILvlCheck.frame:IsShown() then
            ILvlCheck:RefreshPartyScan()
        else
            ILvlCheck.frame:Show()
        end
    end

    if fromEnteringWorld then
        C_Timer.After(self.autoShowDelay, function()
            showAndScan()
        end)
    else
        showAndScan()
    end
end

function ILvlCheck:ToggleWindow()
    if not self.frame then
        self:CreateUI()
    end

    if self.frame:IsShown() then
        self.frame:Hide()
    elseif self:IsKeystoneTimerRunning() then
        print("|cffffd100ILvlCheck:|r Hidden while the Mythic+ keystone timer is running.")
    else
        self.frame:Show()
    end
end

function ILvlCheck:ADDON_LOADED(loadedAddonName)
    if loadedAddonName ~= addonName then
        return
    end

    self:UnregisterEvent("ADDON_LOADED")
    ILvlCheckDB = ILvlCheckDB or {}
    self:CreateUI()
    self:CreateMinimapButton()
    ns.Share:Init()
    self:HookGroupFinder()

    SLASH_ILVLCHECK1 = "/ilvlcheck"
    SlashCmdList.ILVLCHECK = function(msg)
        msg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if msg == "testraid" or msg == "test raid" then
            if not ILvlCheck.frame:IsShown() then
                ILvlCheck.testMode, ILvlCheck.testRaid = true, true
                ILvlCheck.frame:Show()
            else
                ILvlCheck:SetTestMode("raid")
            end
            return
        elseif msg == "mini" then
            ILvlCheck:ShowMini(30)
            print("|cff66ccffParty iLvl Check:|r here's the ready check window: drag it where you want it. It fades out in 30 seconds. /ilvlcheck mini reset puts it back.")
            return
        elseif msg == "mini reset" then
            ILvlCheck:ResetMiniPosition()
            print("|cff66ccffParty iLvl Check:|r the ready check window is back in its normal spot.")
            return
        elseif msg:match("^raidpopup") then
            local value = msg:match("^raidpopup%s+(%S+)")
            if value == "on" or value == "off" then
                ns.SetMiniInRaid(value == "on")
            end
            print(("|cff66ccffParty iLvl Check:|r the ready check window %s in raids. /ilvlcheck raidpopup on or off."):format(ns.MiniInRaid() and "pops up" or "doesn't pop up"))
            return
        elseif msg:match("^popup") then
            local mode = msg:match("^popup%s+(%S+)")
            if mode == "ready" then mode = "readycheck" end
            if mode and not ns.SetPopupMode(mode) then
                mode = nil
            end
            local labels = { readycheck = "on a ready check", dungeon = "entering a dungeon", both = "on a ready check and entering a dungeon", off = "never (open it yourself)" }
            print(("|cff66ccffParty iLvl Check:|r opens by itself %s. /ilvlcheck popup readycheck, dungeon, both or off."):format(labels[ns.GetPopupMode()]))
            return
        elseif msg == "runs" or msg:match("^runs%s") then
            ILvlCheck:RunsCommand(msg:match("^runs%s+(.*)$"))
            return
        elseif msg == "loot" or msg:match("^loot%s") then
            ILvlCheck:LootCommand(msg:match("^loot%s+(%S+)"))
            return
        elseif msg == "post" then
            ILvlCheck:PostSummary()
            return
        elseif msg:match("^scale") then
            local value = msg:match("^scale%s+(%S+)")
            if value == "reset" then
                ILvlCheck:SetWindowScale(1)
            elseif tonumber(value) then
                ILvlCheck:SetWindowScale(tonumber(value))
            end
            print(string.format("|cff66ccffParty iLvl Check:|r window size %d%%. /ilvlcheck scale 0.8, or drag the corner (scale reset for normal).", math.floor(ILvlCheck:GetWindowScale() * 100 + 0.5)))
            return
        end
        ILvlCheck:ToggleWindow()
    end

    -- pcall: an event this client doesn't have (Mythic+ ones on WoW Forever)
    -- would otherwise stop the rest from registering.
    for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "INSPECT_READY", "PLAYER_ENTERING_WORLD",
                             "CHALLENGE_MODE_START", "CHALLENGE_MODE_COMPLETED", "READY_CHECK",
                             "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED", "UPDATE_INVENTORY_DURABILITY",
                             "START_PLAYER_COUNTDOWN", "CANCEL_PLAYER_COUNTDOWN", "PLAYER_REGEN_DISABLED",
                             "CHAT_MSG_ADDON", "PLAYER_EQUIPMENT_CHANGED", "ENCOUNTER_LOOT_RECEIVED",
                             "CHAT_MSG_LOOT" }) do
        pcall(self.RegisterEvent, self, event)
    end
end

function ILvlCheck:CHAT_MSG_ADDON(prefix, message, channel, sender)
    ns.Share:OnMessage(prefix, message, channel, sender)
end

-- Loot helper (1.11, Modules/Loot.lua).
function ILvlCheck:ENCOUNTER_LOOT_RECEIVED(_, _, itemLink, _, playerName)
    ns.Loot.OnLoot(playerName, itemLink)
end

function ILvlCheck:CHAT_MSG_LOOT(text)
    ns.Loot.OnChatLoot(text)
end

function ILvlCheck:UPDATE_INVENTORY_DURABILITY()
    ns.Share:DurabilityChanged()
    if self:IsDisplaying() then
        self:UpdateUI()
    end
end

function ILvlCheck:PLAYER_EQUIPMENT_CHANGED()
    ns.Share:GearChanged()
end

ILvlCheck:SetScript("OnEvent", function(self, event, ...)
    if self[event] then
        self[event](self, ...)
    end
end)

ILvlCheck:RegisterEvent("ADDON_LOADED")
