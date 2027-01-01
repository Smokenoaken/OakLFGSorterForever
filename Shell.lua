local _, Oak = ...
local LOGO = "Interface\\AddOns\\OakLFGSorterForever\\Media\\Logo.tga"
local BUTTON_HEIGHT = 48

-- What surrounds the list. The modern look has the navigation rail and picture header that
-- OAK LFG Sorter has on Retail. The classic look has a plain title bar with buttons.

-- Pages in the rail, from the top down and then from the bottom up.
local NAVIGATION = {
    { key = "browse", icon = "Groups", label = "Browse", tip = "Players and groups looking for others." },
    { key = "listing", icon = "Plus", label = "List", tip = "List yourself or your group, or edit your listing." },
    { key = "ratings", icon = "ThumbUp", label = "Ratings", tip = "People you've grouped with, and the ones you've rated.", iconSize = 18 },
    { key = "options", icon = "Options", label = "Options", tip = "Role icons, saved whispers, and where Oak shows up.", bottom = true },
    { key = "links", icon = "Heart", label = "Links", tip = "Supporters and links.", bottom = true },
    { key = "theme", icon = "Theme", label = "Theme", tip = "Look, colors, and window size.", bottom = true },
    { key = "help", icon = "Help", label = "Help", tip = "Short guides to everything Oak can do.", bottom = true },
}

local function Open(key)
    if key == "help" then Oak.ToggleTutorial()
    elseif key == "links" then Oak.ShowSupporters()
    elseif key == "ratings" then Oak.ToggleRatings()
    elseif key == "browse" then
        for name, drawer in pairs(Oak.frame.drawers) do
            if name ~= "filters" and drawer:IsShown() then Oak.ToggleDrawer(name, false) end
        end
        if Oak.tutorialState then Oak.CloseTutorial() end
    else Oak.ToggleDrawer(key) end
end

local function HasNews() return Oak.db.helpNew and not Oak.db.helpSeen or false end

local function CurrentPage()
    if Oak.tutorialState then return "help" end
    for name, drawer in pairs(Oak.frame.drawers) do
        if name ~= "filters" and drawer:IsShown() then return name end
    end
    return "browse"
end

-- Points people who used an earlier version to the new topics, until they open Help.
local function NewsDot(button, x, y)
    button.dot = button:CreateTexture(nil, "OVERLAY")
    button.dot:SetSize(7, 7)
    button.dot:SetPoint("TOPRIGHT", x, y)
    Oak.Paint(function() button.dot:SetColorTexture(Oak.Color("accent")) end)
end

local function ShowTip(owner, anchor, title, text)
    GameTooltip:SetOwner(owner, anchor)
    GameTooltip:SetText(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
end

local function HelpTip(text) return HasNews() and "Oak has new features. Click to see how they work." or text end

local function MakeDraggable(handle, frame)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function() frame:StartMoving() end)
    handle:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, relativePoint, x, y = frame:GetPoint()
        Oak.db.position = { point, relativePoint, x, y }
    end)
end

local function ColorNavButton(button)
    local picked, hovered = button.picked, button.hovered
    button.shade:SetShown(picked or hovered or false)
    button.bar:SetShown(picked or false)
    button.icon:SetVertexColor(Oak.Color(picked and "accent" or hovered and "text" or "dim"))
    button.label:SetTextColor(Oak.Color((picked or hovered) and "text" or "dim"))
end

local function NavButton(rail, entry, width)
    local button = CreateFrame("Button", nil, rail)
    button:SetSize(width - 2, BUTTON_HEIGHT)
    button.shade = button:CreateTexture(nil, "BACKGROUND")
    button.shade:SetAllPoints()
    button.shade:SetColorTexture(1, 1, 1, 0.06)
    button.bar = button:CreateTexture(nil, "ARTWORK")
    button.bar:SetPoint("TOPLEFT")
    button.bar:SetPoint("BOTTOMLEFT")
    button.bar:SetWidth(2)
    local size = entry.iconSize or 22
    button.icon = Oak.Icon(button, entry.icon, size)
    button.icon:SetPoint("CENTER", button, "TOP", 0, -17)
    button.label = Oak.Text(button, 11, nil, "CENTER")
    button.label:SetPoint("TOP", 0, -30)
    button.label:SetText(entry.label)
    button:SetScript("OnClick", function() Open(entry.key) end)
    button:SetScript("OnEnter", function(self)
        self.hovered = true
        ColorNavButton(self)
        ShowTip(self, "ANCHOR_LEFT", entry.label, entry.key == "help" and HelpTip(entry.tip) or entry.tip)
    end)
    button:SetScript("OnLeave", function(self)
        self.hovered = nil
        ColorNavButton(self)
        GameTooltip:Hide()
    end)
    Oak.Paint(function()
        button.bar:SetColorTexture(Oak.Color("accent"))
        ColorNavButton(button)
    end)
    return button
end

local function BuildRail(frame, width, top)
    local rail = CreateFrame("Frame", nil, frame)
    rail:SetPoint("TOPRIGHT", frame, "TOPLEFT")
    rail:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT")
    rail:SetWidth(width)
    MakeDraggable(rail, frame)
    local shade = rail:CreateTexture(nil, "BACKGROUND")
    shade:SetPoint("TOPLEFT", 1, -1)
    shade:SetPoint("BOTTOMRIGHT", 0, 1)
    shade:SetColorTexture(0, 0, 0, 0.28)
    local edge = rail:CreateTexture(nil, "ARTWORK")
    edge:SetPoint("TOPRIGHT", 0, -1)
    edge:SetPoint("BOTTOMRIGHT", 0, 1)
    edge:SetWidth(1)
    Oak.Paint(function() edge:SetColorTexture(Oak.Color("line")) end)
    local logo = rail:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(LOGO)
    logo:SetSize(44, 44)
    logo:SetPoint("TOP", 0, -6)

    frame.nav = {}
    local above, below = top + 4, 4
    for _, entry in ipairs(NAVIGATION) do
        local button = NavButton(rail, entry, width)
        if entry.bottom then
            button:SetPoint("BOTTOM", 0, below)
            below = below + BUTTON_HEIGHT
        else
            button:SetPoint("TOP", 0, -above)
            above = above + BUTTON_HEIGHT
        end
        frame.nav[entry.key] = button
    end
    NewsDot(frame.nav.help, -12, -6)
    return rail
end

local function BuildHeader(frame, height)
    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(height)
    MakeDraggable(header, frame)
    -- The picture is taller than the header and fades out behind the controls under it.
    Oak.HeaderArt(header, height, 96, 768):SetFrameLevel(frame:GetFrameLevel() + 1)
    local front = CreateFrame("Frame", nil, header)
    front:SetAllPoints()
    front:SetFrameLevel(frame:GetFrameLevel() + 4)
    frame.pageTitle = Oak.Text(front, 19, "text")
    frame.pageTitle:SetPoint("TOPLEFT", 14, -9)
    local brand = Oak.Text(front, 12, "dim")
    brand:SetPoint("TOPLEFT", 14, -33)
    brand:SetText("OAK LFG Sorter - Forever")
    local close = Oak.Button(front, nil, 28, function() frame:Hide() end, { style = "plain", icon = "Close", iconSize = 16 })
    close:SetPoint("TOPRIGHT", -6, -6)
    return header
end

local function BuildTitleBar(frame, height)
    local bar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("TOPRIGHT")
    bar:SetHeight(height)
    Oak.Box(bar, "bar")
    MakeDraggable(bar, frame)
    -- Sits above the bar so the round logo can overlap the toolbar.
    local crest = CreateFrame("Frame", nil, bar)
    crest:SetFrameLevel(bar:GetFrameLevel() + 5)
    crest:SetSize(66, 66)
    crest:SetPoint("TOPLEFT", 2, -2)
    local logo = crest:CreateTexture(nil, "ARTWORK")
    logo:SetAllPoints()
    logo:SetTexture(LOGO)
    local title = Oak.Text(bar, 15, "text")
    title:SetPoint("CENTER")
    title:SetText("|cffff5a3cOAK|r LFG Sorter - Forever")
    frame.close = Oak.Button(bar, nil, 28, function() frame:Hide() end, { style = "plain", icon = "Close", iconSize = 15 })
    frame.close:SetPoint("RIGHT", -6, 0)
    frame.options = Oak.Button(bar, "Options", 82, function() Open("options") end, { style = "plain", icon = "Options" })
    frame.options:SetPoint("RIGHT", frame.close, "LEFT", -4, 0)
    frame.ratings = Oak.Button(bar, "Ratings", 82, function() Open("ratings") end, { style = "plain", icon = "ThumbUp" })
    frame.ratings:SetPoint("RIGHT", frame.options, "LEFT", -4, 0)
    frame.help = Oak.Button(bar, "Help", 66, function() Open("help") end, { style = "plain", icon = "Help" })
    frame.help:SetPoint("RIGHT", frame.ratings, "LEFT", -4, 0)
    NewsDot(frame.help, -1, -3)
    frame.help:SetScript("OnEnter", function(self) ShowTip(self, "ANCHOR_BOTTOM", "Help", HelpTip("Short guides to everything Oak can do.")) end)
    frame.help:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return bar
end

function Oak.BuildShell(frame, railWidth, modernHeader, classicHeader)
    -- The background reaches past the frame to take in the rail.
    local back = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    back:SetFrameLevel(frame:GetFrameLevel())
    back:SetPoint("BOTTOMRIGHT")
    Oak.Box(back, "window")
    local rail, header = BuildRail(frame, railWidth, modernHeader), BuildHeader(frame, modernHeader)
    local bar = BuildTitleBar(frame, classicHeader)
    frame.rail, frame.titleBar = rail, bar
    Oak.Paint(function(current)
        local modern = current == Oak.looks.modern
        back:SetPoint("TOPLEFT", modern and -railWidth or 0, 0)
        rail:SetShown(modern)
        header:SetShown(modern)
        bar:SetShown(not modern)
    end)
end

function Oak.RenderShell(title)
    local frame, page, news = Oak.frame, CurrentPage(), HasNews()
    frame.pageTitle:SetText(title)
    frame.help.dot:SetShown(news)
    frame.nav.help.dot:SetShown(news)
    for key, button in pairs(frame.nav) do
        button.picked = key == page
        ColorNavButton(button)
    end
end
