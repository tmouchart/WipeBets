-- WipeBets - Core
-- Place bets on what happens next in your group!

local ADDON_PREFIX = "WBET"
local WB = CreateFrame("Frame")

-- Addon state
WB.votes = {}       -- [voterName] = targetName
WB.scores = {}      -- [playerName] = totalPoints
WB.players = {}     -- ordered list of group member names
WB.round = 0
WB.gameActive = false

-- Make it globally accessible for UI
WipeBets = WB

---------------------------------------------------------------
-- Utils
---------------------------------------------------------------
local function GetShortName(fullName)
    return fullName and fullName:match("^([^-]+)") or fullName
end

local function GetPlayerName()
    return GetShortName(UnitName("player"))
end

local function GetGroupMembers()
    local members = {}
    if IsInGroup() then
        local groupType = IsInRaid() and "raid" or "party"
        local count = GetNumGroupMembers()
        for i = 1, count do
            local unit = (groupType == "party") and (i < count and "party" .. i or "player") or "raid" .. i
            local name = GetShortName(UnitName(unit))
            if name then
                members[#members + 1] = name
            end
        end
        -- In party, player is not in "partyN" units, add manually
        if groupType == "party" then
            local me = GetPlayerName()
            local found = false
            for _, n in ipairs(members) do
                if n == me then found = true; break end
            end
            if not found then
                members[#members + 1] = me
            end
        end
    else
        members[1] = GetPlayerName()
    end
    table.sort(members)
    return members
end

---------------------------------------------------------------
-- Communication Protocol
-- Messages: "HELLO", "VOTE:target", "DEAD:name", "SYNC:round:scores:votes"
---------------------------------------------------------------
local function Send(msg)
    if not IsInGroup() then return end
    local channel = IsInRaid() and "RAID" or "PARTY"
    C_ChatInfo.SendAddonMessage(ADDON_PREFIX, msg, channel)
end

local function SerializeScores()
    local parts = {}
    for name, score in pairs(WB.scores) do
        parts[#parts + 1] = name .. "=" .. score
    end
    return table.concat(parts, ",")
end

local function DeserializeScores(str)
    local scores = {}
    if str == "" then return scores end
    for pair in str:gmatch("[^,]+") do
        local name, score = pair:match("^(.+)=(%d+)$")
        if name and score then
            scores[name] = tonumber(score)
        end
    end
    return scores
end

local function SerializeVotes()
    local parts = {}
    for voter, target in pairs(WB.votes) do
        parts[#parts + 1] = voter .. "=" .. target
    end
    return table.concat(parts, ",")
end

local function DeserializeVotes(str)
    local votes = {}
    if str == "" then return votes end
    for pair in str:gmatch("[^,]+") do
        local voter, target = pair:match("^(.+)=(.+)$")
        if voter and target then
            votes[voter] = target
        end
    end
    return votes
end

---------------------------------------------------------------
-- Game Logic
---------------------------------------------------------------
function WB:StartGame()
    self.gameActive = true
    self.round = 1
    self.votes = {}
    self.scores = {}
    self.players = GetGroupMembers()

    -- Init scores
    for _, name in ipairs(self.players) do
        self.scores[name] = 0
    end

    Send("HELLO")
    self:UpdateUI()
    print("|cff00ff00[WipeBets]|r Game started! Vote on who dies next.")
end

function WB:StopGame()
    self.gameActive = false
    self:PrintScoreboard()
    print("|cff00ff00[WipeBets]|r Game over!")
    self:UpdateUI()
end

function WB:CastVote(targetName)
    if not self.gameActive then return end
    local me = GetPlayerName()
    self.votes[me] = targetName
    Send("VOTE:" .. targetName)
    print("|cff00ff00[WipeBets]|r You bet on |cffff6600" .. targetName .. "|r dying next.")
    self:UpdateUI()
end

function WB:OnPlayerDeath(deadName)
    if not self.gameActive then return end

    -- Count correct votes
    local winners = {}
    for voter, target in pairs(self.votes) do
        if target == deadName then
            self.scores[voter] = (self.scores[voter] or 0) + 1
            winners[#winners + 1] = voter
        end
    end

    -- Announce
    if #winners > 0 then
        print("|cff00ff00[WipeBets]|r |cffff0000" .. deadName .. "|r died! Winners: |cffffd700" .. table.concat(winners, ", ") .. "|r (+1 point)")
    else
        print("|cff00ff00[WipeBets]|r |cffff0000" .. deadName .. "|r died! Nobody guessed right.")
    end

    -- Broadcast death so everyone agrees
    Send("DEAD:" .. deadName)

    -- New round
    self.round = self.round + 1
    self.votes = {}
    self:UpdateUI()
end

function WB:SyncState()
    local data = self.round .. ":" .. SerializeScores() .. ":" .. SerializeVotes()
    Send("SYNC:" .. data)
end

function WB:PrintScoreboard()
    print("|cff00ff00[WipeBets]|r === Scoreboard ===")
    -- Sort by score descending
    local sorted = {}
    for name, score in pairs(self.scores) do
        sorted[#sorted + 1] = {name = name, score = score}
    end
    table.sort(sorted, function(a, b) return a.score > b.score end)
    for i, entry in ipairs(sorted) do
        local medal = i == 1 and "|cffffd700" or i == 2 and "|cffc0c0c0" or i == 3 and "|cffcd7f32" or "|cffffffff"
        print("  " .. medal .. i .. ". " .. entry.name .. " - " .. entry.score .. " pts|r")
    end
end

function WB:RefreshPlayers()
    self.players = GetGroupMembers()
    for _, name in ipairs(self.players) do
        if not self.scores[name] then
            self.scores[name] = 0
        end
    end
    self:UpdateUI()
end

-- Placeholder, set by UI.lua
function WB:UpdateUI() end

---------------------------------------------------------------
-- Event Handling
---------------------------------------------------------------
WB:RegisterEvent("PLAYER_LOGIN")
WB:RegisterEvent("CHAT_MSG_ADDON")
WB:RegisterEvent("GROUP_ROSTER_UPDATE")
WB:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")

WB:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then
        C_ChatInfo.RegisterAddonMessagePrefix(ADDON_PREFIX)

        -- Load saved scores
        if WipeBetsDB and WipeBetsDB.scores then
            self.scores = WipeBetsDB.scores
        end

        print("|cff00ff00[WipeBets]|r loaded! Type |cffffd700/wb|r to start.")

    elseif event == "CHAT_MSG_ADDON" then
        local prefix, msg, channel, sender = ...
        if prefix ~= ADDON_PREFIX then return end

        local senderShort = GetShortName(sender)
        local me = GetPlayerName()
        if senderShort == me then return end -- ignore own messages

        if msg == "HELLO" then
            -- New player joined, send them our state
            if self.gameActive then
                self:SyncState()
            end

        elseif msg:match("^VOTE:") then
            local target = msg:match("^VOTE:(.+)$")
            if target then
                self.votes[senderShort] = target
                self:UpdateUI()
            end

        elseif msg:match("^DEAD:") then
            local deadName = msg:match("^DEAD:(.+)$")
            if deadName then
                -- Process death from remote (we might have already processed it)
                -- Just ensure votes are cleared for new round
                self.round = self.round + 1
                self.votes = {}
                self:UpdateUI()
            end

        elseif msg:match("^SYNC:") then
            local data = msg:match("^SYNC:(.+)$")
            if data then
                local round, scoresStr, votesStr = data:match("^(%d+):([^:]*):(.*)$")
                if round then
                    local remoteRound = tonumber(round)
                    -- Accept sync if we're behind
                    if not self.gameActive or remoteRound > self.round then
                        self.gameActive = true
                        self.round = remoteRound
                        self.scores = DeserializeScores(scoresStr)
                        self.votes = DeserializeVotes(votesStr)
                        self:RefreshPlayers()
                        print("|cff00ff00[WipeBets]|r Synced! Round " .. self.round)
                    end
                end
            end
        end

    elseif event == "GROUP_ROSTER_UPDATE" then
        if self.gameActive then
            self:RefreshPlayers()
        end

    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if not self.gameActive then return end

        local _, subevent, _, _, _, _, _, destGUID, destName = CombatLogGetCurrentEventInfo()
        if subevent == "UNIT_DIED" and destGUID and destGUID:match("^Player") then
            local shortName = GetShortName(destName)
            -- Only process if it's a group member
            for _, name in ipairs(self.players) do
                if name == shortName then
                    self:OnPlayerDeath(shortName)
                    break
                end
            end
        end
    end
end)

---------------------------------------------------------------
-- Slash Commands
---------------------------------------------------------------
SLASH_WIPEBETS1 = "/wb"
SLASH_WIPEBETS2 = "/wipebets"
SlashCmdList["WIPEBETS"] = function(msg)
    msg = msg:lower():trim()
    if msg == "start" or msg == "" then
        if not IsInGroup() then
            print("|cff00ff00[WipeBets]|r You need to be in a group!")
            return
        end
        WB:StartGame()
    elseif msg == "stop" then
        WB:StopGame()
    elseif msg == "score" then
        WB:PrintScoreboard()
    elseif msg:match("^test") then
        -- /wb test         → start with fake players
        -- /wb test kill X  → simulate player X dying
        local sub = msg:match("^test%s*(.*)$")
        if sub and sub:match("^kill%s+(.+)$") then
            local target = sub:match("^kill%s+(.+)$")
            -- Find case-insensitive match in players
            for _, name in ipairs(WB.players) do
                if name:lower() == target:lower() then
                    WB:OnPlayerDeath(name)
                    return
                end
            end
            print("|cff00ff00[WipeBets]|r Player '" .. target .. "' not found. Players: " .. table.concat(WB.players, ", "))
        else
            -- Start test mode with fake players
            WB.gameActive = true
            WB.round = 1
            WB.votes = {}
            WB.scores = {}
            local me = GetShortName(UnitName("player"))
            WB.players = {me, "Legolas", "Thrall", "Jaina", "Arthas"}
            table.sort(WB.players)
            for _, name in ipairs(WB.players) do
                WB.scores[name] = 0
            end
            WB:UpdateUI()
            print("|cff00ff00[WipeBets]|r Test mode! Fake group: " .. table.concat(WB.players, ", "))
            print("|cff00ff00[WipeBets]|r Use |cffffd700/wb test kill <name>|r to simulate a death.")
        end
    elseif msg == "help" then
        print("|cff00ff00[WipeBets]|r Commands:")
        print("  |cffffd700/wb|r - Start game")
        print("  |cffffd700/wb stop|r - Stop game")
        print("  |cffffd700/wb score|r - Show scoreboard")
        print("  |cffffd700/wb test|r - Start with fake players (solo testing)")
        print("  |cffffd700/wb test kill <name>|r - Simulate a death")
    end
end

---------------------------------------------------------------
-- Save on logout
---------------------------------------------------------------
local saveFrame = CreateFrame("Frame")
saveFrame:RegisterEvent("PLAYER_LOGOUT")
saveFrame:SetScript("OnEvent", function()
    WipeBetsDB = { scores = WB.scores }
end)
