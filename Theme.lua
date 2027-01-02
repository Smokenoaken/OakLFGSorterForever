local _, Oak = ...
local MARGIN, WIDTH = 14, 276

-- The Theme panel: everything about how Oak looks. Styles, accents, and the see-through
-- background belong to the modern look, so the classic look hides them.

-- A flat area inside a preview.
local function Block(parent, layer, width, height, x, y, color)
    local block = parent:CreateTexture(nil, layer)
    block:SetSize(width, height)
    block:SetPoint("TOPLEFT", x, -y)
    if color then block:SetColorTexture(color[1], color[2], color[3], 1) end
    return block
end

local function Follow(block, name)
    Oak.Paint(function() block:SetColorTexture(Oak.Color(name)) end)
end

local function PreviewCard(parent, label, width, height, onClick)
    local card = Oak.Button(parent, label, width, onClick, { height = height, size = 12 })
    card.label:ClearAllPoints()
    card.label:SetPoint("BOTTOM", 0, 6)
    return card
end

local function LookCard(parent, name, label)
    local card = PreviewCard(parent, label, 134, 78, function() Oak.SetTheme("look", name) end)
    if name == "modern" then
        local style = Oak.styles[1]
        Block(card, "ARTWORK", 118, 46, 8, 8, style.bg)
        Block(card, "OVERLAY", 14, 46, 8, 8, style.raised)
        Block(card, "OVERLAY", 2, 9, 8, 20, Oak.accents[1].color)
        Block(card, "OVERLAY", 44, 5, 28, 14, { 0.94, 0.95, 0.95 })
        Block(card, "OVERLAY", 92, 1, 28, 24, style.line)
        Block(card, "OVERLAY", 58, 13, 28, 33, style.raised)
        Block(card, "OVERLAY", 28, 13, 92, 33, Oak.accents[1].color)
    else
        Block(card, "ARTWORK", 118, 46, 8, 8, { 0.11, 0.07, 0.03 })
        Block(card, "OVERLAY", 118, 11, 8, 8, { 0.23, 0.15, 0.07 })
        Block(card, "OVERLAY", 44, 5, 45, 11, { 1, 0.82, 0.20 })
        Block(card, "OVERLAY", 72, 13, 14, 33, { 0.65, 0.48, 0.22 })
        Block(card, "OVERLAY", 28, 13, 92, 33, { 0.56, 0.12, 0.08 })
    end
    return card
end

local function StyleCard(parent, style)
    local card = PreviewCard(parent, style.label, 88, 54, function() Oak.SetTheme("style", style.key) end)
    Block(card, "ARTWORK", 76, 27, 6, 6, style.bg)
    Block(card, "OVERLAY", 10, 27, 6, 6, style.raised)
    Block(card, "OVERLAY", 30, 4, 20, 11, style.art)
    Block(card, "OVERLAY", 34, 8, 20, 20, style.raised)
    Follow(Block(card, "OVERLAY", 20, 8, 58, 20), "accent")
    return card
end

-- Shows each color on the real window while it is picked. Cancel puts the old one back.
local function PickAccent()
    local before, custom = Oak.db.accent, Oak.db.customAccent
    local color = Oak.AccentColor(before)
    ColorPickerFrame:SetupColorPickerAndShow({
        r = color[1], g = color[2], b = color[3], hasOpacity = false,
        swatchFunc = function()
            Oak.db.customAccent = { ColorPickerFrame:GetColorRGB() }
            Oak.SetTheme("accent", "CUSTOM")
        end,
        cancelFunc = function()
            Oak.db.customAccent = custom
            Oak.SetTheme("accent", before)
        end,
    })
end

local function AccentSwatch(parent, accent)
    local swatch = CreateFrame("Button", nil, parent)
    swatch:SetSize(30, 30)
    swatch.ring = swatch:CreateTexture(nil, "BACKGROUND")
    swatch.ring:SetAllPoints()
    swatch.ring:SetColorTexture(1, 1, 1, 1)
    local gap = swatch:CreateTexture(nil, "BORDER")
    gap:SetPoint("TOPLEFT", 2, -2)
    gap:SetPoint("BOTTOMRIGHT", -2, 2)
    local fill = swatch:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 4, -4)
    fill:SetPoint("BOTTOMRIGHT", -4, 4)
    if accent.key == "CUSTOM" then Oak.Icon(swatch, "Plus", 18, "backing"):SetPoint("CENTER") end
    Oak.Paint(function()
        local color = Oak.AccentColor(accent.key)
        fill:SetColorTexture(color[1], color[2], color[3], 1)
        gap:SetColorTexture(Oak.Color("backing"))
    end)
    swatch:SetScript("OnClick", function()
        if accent.key == "CUSTOM" then PickAccent() else Oak.SetTheme("accent", accent.key) end
    end)
    swatch:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(accent.label)
        GameTooltip:Show()
    end)
    swatch:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return swatch
end

-- A row of five percentages.
local function PercentRow(parent, values, y, onPick)
    local buttons = {}
    for index, value in ipairs(values) do
        local button = Oak.Button(parent, string.format("%d%%", value * 100), 52, function() onPick(value) end)
        button:SetPoint("TOPLEFT", MARGIN + (index - 1) * 56, y)
        buttons[value] = button
    end
    return buttons
end

function Oak.BuildTheme(frame)
    local drawer = Oak.Drawer(frame, "Theme")
    drawer.name = "theme"
    Oak.Heading(drawer, "Look", -48)
    drawer.looks = { modern = LookCard(drawer, "modern", "Modern"), classic = LookCard(drawer, "classic", "Classic") }
    drawer.looks.modern:SetPoint("TOPLEFT", MARGIN, -66)
    drawer.looks.classic:SetPoint("TOPRIGHT", -MARGIN, -66)

    local modern = CreateFrame("Frame", nil, drawer)
    modern:SetPoint("TOPLEFT", 0, -156)
    modern:SetSize(WIDTH + MARGIN * 2, 274)
    Oak.Heading(modern, "Style", 0)
    drawer.styles = {}
    for index, style in ipairs(Oak.styles) do
        local card = StyleCard(modern, style)
        card:SetPoint("TOPLEFT", MARGIN + (index - 1) % 3 * 94, -18 - math.floor((index - 1) / 3) * 60)
        drawer.styles[style.key] = card
    end
    Oak.Heading(modern, "Accent color", -144)
    drawer.accents = {}
    for index, accent in ipairs(Oak.accents) do
        local swatch = AccentSwatch(modern, accent)
        swatch:SetPoint("TOPLEFT", MARGIN + (index - 1) % 6 * 49, -161 - math.floor((index - 1) / 6) * 35)
        drawer.accents[accent.key] = swatch
    end
    Oak.Heading(modern, "Background opacity", -238)
    drawer.opacities = PercentRow(modern, { 0.6, 0.7, 0.8, 0.9, 1 }, -255, function(value) Oak.SetTheme("opacity", value) end)

    -- The window size moves up in the classic look.
    local size = CreateFrame("Frame", nil, drawer)
    size:SetSize(WIDTH + MARGIN * 2, 50)
    Oak.Heading(size, "Window size", 0)
    drawer.scales = PercentRow(size, { 0.8, 0.9, 1, 1.1, 1.2 }, -17, function(value)
        Oak.frame:SetScale(value)
        Oak.SetTheme("scale", value)
    end)
    Oak.Paint(function(current)
        local isModern = current == Oak.looks.modern
        modern:SetShown(isModern)
        size:SetPoint("TOPLEFT", 0, isModern and -450 or -156)
    end)
    return drawer
end

function Oak.RenderTheme()
    local drawer = Oak.frame.drawers.theme
    if not drawer:IsShown() then return end
    for name, card in pairs(drawer.looks) do Oak.SetActive(card, Oak.db.look == name) end
    for key, card in pairs(drawer.styles) do Oak.SetActive(card, (Oak.db.style or "OAK") == key) end
    for key, swatch in pairs(drawer.accents) do swatch.ring:SetAlpha(Oak.db.accent == key and 1 or 0) end
    for value, button in pairs(drawer.opacities) do Oak.SetActive(button, (Oak.db.opacity or Oak.DEFAULT_OPACITY) == value) end
    for value, button in pairs(drawer.scales) do Oak.SetActive(button, Oak.db.scale == value) end
end
