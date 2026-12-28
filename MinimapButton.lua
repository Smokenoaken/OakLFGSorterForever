local _, Oak = ...

local function PositionButton(button)
    local angle = math.rad(Oak.db.minimapAngle or 220)
    local radius = Minimap:GetWidth() * 0.5 + 2
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function CreateButton()
    if Oak.minimapButton or not Minimap then return end
    local button = CreateFrame("Button", "OakLFGSorterForeverMinimapButton", Minimap)
    Oak.minimapButton = button
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetMovable(true)
    button:SetClampedToScreen(true)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local ring = button:CreateTexture(nil, "BACKGROUND")
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetSize(54, 54)
    ring:SetPoint("TOPLEFT")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\AddOns\\OakLFGSorterForever\\Media\\icon.png")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    button.icon = icon

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")
    highlight:SetSize(52, 52)
    highlight:SetPoint("CENTER", 0, 1)

    button:SetScript("OnClick", function(self, mouseButton)
        GameTooltip:Hide()
        if mouseButton == "RightButton" then
            if Oak.EnsureUI() then
                Oak.frame:Show()
                Oak.ShowOptions()
            end
        else
            SlashCmdList.OAKLFGFOREVER("")
        end
    end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:StartMoving()
    end)
    button:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local centerX, centerY = Minimap:GetCenter()
        if centerX and centerY then
            local cursorX, cursorY = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            Oak.db.minimapAngle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX))
        end
        PositionButton(self)
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Oak LFG Sorter - Forever", 1, 1, 1)
        GameTooltip:AddLine("Left-click: open or close the sorter.", 1, 1, 1)
        GameTooltip:AddLine("Right-click: options.", 1, 1, 1)
        GameTooltip:AddLine("Drag: reposition around the minimap.", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    PositionButton(button)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    CreateButton()
    Oak.InstallQuestTracker()
end)

-- Blizzard's LFG eye -----------------------------------------------------------------------
-- A see-through button on top of each eye takes the left click. Blizzard's own buttons stay
-- untouched, still show their tooltips, and still get right-clicks.

local eyes = {}

local function ListingEyeOpensFinder()
    if not C_LFGList.HasActiveEntryInfo() then return false end
    return not (QueueStatus_InActiveBattlefield and QueueStatus_InActiveBattlefield())
end

function Oak.UpdateEyes()
    if eyes.menu then eyes.menu:SetShown(Oak.db.openFromEye) end
    -- In a battleground, or with only a queue running, the eye does other things.
    if eyes.listing then eyes.listing:SetShown(Oak.db.openFromEye and ListingEyeOpensFinder()) end
end

local function CoverEye(eye)
    local cover = CreateFrame("Button", nil, eye)
    cover:SetAllPoints()
    cover:SetFrameLevel(eye:GetFrameLevel() + 20)
    cover:RegisterForClicks("LeftButtonUp")
    cover:SetPassThroughButtons("RightButton", "MiddleButton", "Button4", "Button5")
    cover:SetPropagateMouseMotion(true)
    cover:SetScript("OnClick", function()
        if not eye:IsEnabled() or KeybindFrames_InQuickKeybindMode and KeybindFrames_InQuickKeybindMode() then return end
        SlashCmdList.OAKLFGFOREVER("")
    end)
    return cover
end

local eyeEvents = CreateFrame("Frame")
Oak.eyeEvents, Oak.eyes = eyeEvents, eyes
eyeEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
eyeEvents:SetScript("OnEvent", function(self, event)
    if not eyes.ready then
        -- Mouse pass-through can only be set up outside combat.
        if InCombatLockdown() then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        eyes.ready = true
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
        self:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
        if QueueStatusButton then eyes.listing = CoverEye(QueueStatusButton) end
        if LFDMicroButton then eyes.menu = CoverEye(LFDMicroButton) end
    end
    Oak.UpdateEyes()
end)
