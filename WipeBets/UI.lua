-- WipeBets - UI
-- Vote panel + scoreboard

local WB = WipeBets

local FRAME_WIDTH = 200
local ROW_HEIGHT = 28
local HEADER_HEIGHT = 40
local FOOTER_HEIGHT = 50
local COLORS = {
    bg = {0.1, 0.1, 0.1, 0.85},
    header = {0.15, 0.15, 0.15, 1},
    row = {0.2, 0.2, 0.2, 0.6},
    rowHover = {0.3, 0.3, 0.3, 0.8},
    voted = {0.4, 0.2, 0.0, 0.8},
    gold = {1, 0.84, 0},
    red = {1, 0.2, 0.2},
    green = {0, 1, 0},
    white = {1, 1, 1},
    gray = {0.6, 0.6, 0.6},
}

---------------------------------------------------------------
-- Main Frame
---------------------------------------------------------------
local main = CreateFrame("Frame", "WipeBetsFrame", UIParent, "BackdropTemplate")
main:SetSize(FRAME_WIDTH, 200)
main:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
main:SetMovable(true)
main:EnableMouse(true)
main:RegisterForDrag("LeftButton")
main:SetScript("OnDragStart", main.StartMoving)
main:SetScript("OnDragStop", main.StopMovingOrSizing)
main:SetClampedToScreen(true)
main:SetFrameStrata("MEDIUM")
main:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
})
main:SetBackdropColor(unpack(COLORS.bg))
main:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
main:Hide()

-- Header
local header = CreateFrame("Frame", nil, main, "BackdropTemplate")
header:SetHeight(HEADER_HEIGHT)
header:SetPoint("TOPLEFT", main, "TOPLEFT", 0, 0)
header:SetPoint("TOPRIGHT", main, "TOPRIGHT", 0, 0)
header:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8"})
header:SetBackdropColor(unpack(COLORS.header))

local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("LEFT", header, "LEFT", 10, 0)
title:SetText("|cffff6600WIPEBETS|r")
title:SetFont(title:GetFont(), 13, "OUTLINE")

-- Round counter
local roundText = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
roundText:SetPoint("RIGHT", header, "RIGHT", -10, 0)
roundText:SetTextColor(unpack(COLORS.gray))

-- Close button
local closeBtn = CreateFrame("Button", nil, header)
closeBtn:SetSize(16, 16)
closeBtn:SetPoint("TOPRIGHT", header, "TOPRIGHT", -4, -4)
local closeFontStr = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
closeFontStr:SetPoint("CENTER")
closeFontStr:SetText("|cffff4444X|r")
closeBtn:SetScript("OnClick", function() main:Hide() end)

---------------------------------------------------------------
-- Player Rows (vote buttons)
---------------------------------------------------------------
local rows = {}

local function CreateRow(index)
    local row = CreateFrame("Button", nil, main, "BackdropTemplate")
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", main, "TOPLEFT", 1, -(HEADER_HEIGHT + (index - 1) * ROW_HEIGHT))
    row:SetPoint("TOPRIGHT", main, "TOPRIGHT", -1, -(HEADER_HEIGHT + (index - 1) * ROW_HEIGHT))
    row:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8"})
    row:SetBackdropColor(unpack(COLORS.row))

    -- Skull icon for vote
    local skull = row:CreateTexture(nil, "OVERLAY")
    skull:SetSize(16, 16)
    skull:SetPoint("LEFT", row, "LEFT", 8, 0)
    skull:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
    skull:Hide()

    -- Player name
    local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    nameText:SetPoint("LEFT", row, "LEFT", 28, 0)
    nameText:SetTextColor(unpack(COLORS.white))

    -- Score
    local scoreText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    scoreText:SetPoint("RIGHT", row, "RIGHT", -30, 0)
    scoreText:SetTextColor(unpack(COLORS.gold))

    -- Vote count (how many voted for this person)
    local voteCount = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    voteCount:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    voteCount:SetTextColor(unpack(COLORS.red))

    -- Hover effect
    row:SetScript("OnEnter", function(self)
        if not self.isVoted then
            self:SetBackdropColor(unpack(COLORS.rowHover))
        end
    end)
    row:SetScript("OnLeave", function(self)
        if not self.isVoted then
            self:SetBackdropColor(unpack(COLORS.row))
        end
    end)

    row.skull = skull
    row.nameText = nameText
    row.scoreText = scoreText
    row.voteCount = voteCount
    row.isVoted = false
    row.playerName = nil

    row:SetScript("OnClick", function(self)
        if self.playerName and WB.gameActive then
            WB:CastVote(self.playerName)
        end
    end)

    rows[index] = row
    return row
end

-- Pre-create 5 rows (max party size)
for i = 1, 5 do
    CreateRow(i)
end

---------------------------------------------------------------
-- Footer (status bar)
---------------------------------------------------------------
local footer = CreateFrame("Frame", nil, main, "BackdropTemplate")
footer:SetHeight(FOOTER_HEIGHT)
footer:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8"})
footer:SetBackdropColor(unpack(COLORS.header))

local statusText = footer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
statusText:SetPoint("CENTER", footer, "CENTER", 0, 12)
statusText:SetTextColor(unpack(COLORS.gray))

-- Stop button
local stopBtn = CreateFrame("Button", nil, footer, "BackdropTemplate")
stopBtn:SetSize(80, 20)
stopBtn:SetPoint("CENTER", footer, "CENTER", 0, -8)
stopBtn:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
})
stopBtn:SetBackdropColor(0.4, 0.1, 0.1, 1)
stopBtn:SetBackdropBorderColor(0.6, 0.2, 0.2, 1)
local stopBtnText = stopBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
stopBtnText:SetPoint("CENTER")
stopBtnText:SetText("|cffff4444End Game|r")
stopBtn:SetScript("OnClick", function()
    WB:StopGame()
end)
stopBtn:SetScript("OnEnter", function(self)
    self:SetBackdropColor(0.6, 0.15, 0.15, 1)
end)
stopBtn:SetScript("OnLeave", function(self)
    self:SetBackdropColor(0.4, 0.1, 0.1, 1)
end)

---------------------------------------------------------------
-- Update UI
---------------------------------------------------------------
function WB:UpdateUI()
    if not self.gameActive then
        main:Hide()
        return
    end

    main:Show()
    roundText:SetText("Round " .. self.round)

    local me = UnitName("player")
    if me then me = me:match("^([^-]+)") end
    local myVote = self.votes[me]

    -- Count votes per target
    local votesFor = {}
    for _, target in pairs(self.votes) do
        votesFor[target] = (votesFor[target] or 0) + 1
    end

    -- Update rows
    local numPlayers = #self.players
    for i = 1, 5 do
        local row = rows[i]
        if i <= numPlayers then
            local name = self.players[i]
            row.playerName = name
            row.nameText:SetText(name)
            row.scoreText:SetText((self.scores[name] or 0) .. " pts")

            -- Show vote count
            local vc = votesFor[name] or 0
            if vc > 0 then
                row.voteCount:SetText(vc .. "x|TInterface\\TargetingFrame\\UI-TargetingFrame-Skull:14:14|t")
            else
                row.voteCount:SetText("")
            end

            -- Highlight if this is our vote
            if myVote == name then
                row:SetBackdropColor(unpack(COLORS.voted))
                row.skull:Show()
                row.isVoted = true
            else
                row:SetBackdropColor(unpack(COLORS.row))
                row.skull:Hide()
                row.isVoted = false
            end

            row:Show()
        else
            row:Hide()
        end
    end

    -- Resize frame
    local totalHeight = HEADER_HEIGHT + (numPlayers * ROW_HEIGHT) + FOOTER_HEIGHT
    main:SetHeight(totalHeight)

    -- Reposition footer
    footer:ClearAllPoints()
    footer:SetPoint("BOTTOMLEFT", main, "BOTTOMLEFT", 0, 0)
    footer:SetPoint("BOTTOMRIGHT", main, "BOTTOMRIGHT", 0, 0)

    -- Status text
    local totalVotes = 0
    for _ in pairs(self.votes) do totalVotes = totalVotes + 1 end
    statusText:SetText(totalVotes .. "/" .. numPlayers .. " voted")
end

---------------------------------------------------------------
-- Minimap button (simple toggle)
---------------------------------------------------------------
local ldb = CreateFrame("Button", "WipeBetsMinimapBtn", Minimap)
ldb:SetSize(28, 28)
ldb:SetFrameStrata("MEDIUM")
ldb:SetFrameLevel(8)
ldb:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 2, -2)
ldb:SetMovable(false)

local ldbIcon = ldb:CreateTexture(nil, "ARTWORK")
ldbIcon:SetSize(20, 20)
ldbIcon:SetPoint("CENTER")
ldbIcon:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")

local ldbBg = ldb:CreateTexture(nil, "BACKGROUND")
ldbBg:SetSize(28, 28)
ldbBg:SetPoint("CENTER")
ldbBg:SetTexture("Interface\\Buttons\\WHITE8x8")
ldbBg:SetVertexColor(0.1, 0.1, 0.1, 0.7)

ldb:SetScript("OnClick", function()
    if WB.gameActive then
        if main:IsShown() then
            main:Hide()
        else
            main:Show()
        end
    else
        if IsInGroup() then
            WB:StartGame()
        else
            print("|cff00ff00[WipeBets]|r Join a group first!")
        end
    end
end)

ldb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("|cffff6600WipeBets|r")
    if WB.gameActive then
        GameTooltip:AddLine("Click to toggle window", 1, 1, 1)
    else
        GameTooltip:AddLine("Click to start game", 1, 1, 1)
    end
    GameTooltip:Show()
end)
ldb:SetScript("OnLeave", function() GameTooltip:Hide() end)
