local _, Oak = ...

-- Shared drawing for both looks. Every widget registers a painter, so switching
-- looks repaints the existing frames instead of rebuilding them.
local MEDIA = "Interface\\AddOns\\OakLFGSorterForever\\Media\\"
local FONT = MEDIA .. "OakFont.ttf"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function Hex(hex, alpha)
    return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, alpha or 1 }
end

Oak.accents = {
    { key = "amber", label = "Oak amber", color = Hex("e2ae55") },
    { key = "bronze", label = "Bronze", color = Hex("dca77f") },
    { key = "teal", label = "Teal", color = Hex("2fd0a2") },
    { key = "sky", label = "Sky", color = Hex("7ab8ff") },
    { key = "silver", label = "Silver", color = Hex("d5dbe0") },
}

-- Box styles are { fill top, border, fill bottom }. A missing bottom means a flat fill.
Oak.looks = {
    modern = {
        text = Hex("f1f4f6"), body = Hex("cfd6dc"), dim = Hex("a3aeb8"), heading = Hex("a3aeb8"), line = Hex("262e36"), note = Hex("ffe9bd"),
        odd = Hex("12161a"), even = Hex("161b20"), mine = Hex("1f262d"), hollow = Hex("8d99a4"),
        window = { Hex("12161a", 0.98), Hex("36404b") }, bar = { Hex("171c21"), Hex("262e36") },
        panel = { Hex("191f25"), Hex("36404b") }, list = { Hex("12161a"), Hex("262e36") },
        control = { Hex("212830"), Hex("36404b") }, controlOn = { Hex("2b333c"), "accent" },
        tab = { Hex("212830"), Hex("36404b") }, tabOn = { Hex("2b333c"), "accent" },
        action = { Hex("212830"), Hex("4a5663") }, primary = { "accent", "accent" },
        filter = { Hex("212830"), Hex("36404b") }, filterOn = { "accent", "accent" },
        callout = { Hex("212830"), "accent" }, outline = { Hex("000000", 0), "accent" },
        input = { Hex("0c0f12"), Hex("36404b") }, actionText = "accent", primaryText = Hex("14100a"), check = Hex("14100a"),
    },
    classic = {
        text = Hex("ffd133"), body = Hex("e0c487"), dim = Hex("cdb88c"), heading = Hex("ffd133"), line = Hex("4a3518"), note = Hex("fff8e6"),
        odd = Hex("170f06"), even = Hex("211609"), mine = Hex("33230c"), hollow = Hex("b0925c"), accent = Hex("ffd133"),
        window = { Hex("130b05", 0.98), Hex("a67a38") }, bar = { Hex("3a2712"), Hex("4a3518"), Hex("1d1208") },
        panel = { Hex("1c1208"), Hex("a67a38") }, list = { Hex("130b05"), Hex("99733a") },
        control = { Hex("2a1c0d"), Hex("99733a"), Hex("170e06") }, controlOn = { Hex("45300f"), Hex("ffc74d") },
        tab = { Hex("2a1c0d"), Hex("99733a"), Hex("170e06") }, tabOn = { Hex("45300f"), Hex("ffc74d") },
        action = { Hex("a3261a"), Hex("d9a441"), Hex("5c0f0a") }, primary = { Hex("a3261a"), Hex("d9a441"), Hex("5c0f0a") },
        filter = { Hex("2a1c0d"), Hex("99733a"), Hex("170e06") }, filterOn = { Hex("a3261a"), Hex("d9a441"), Hex("5c0f0a") },
        callout = { Hex("33230c"), Hex("ffd133"), Hex("1c1208") }, outline = { Hex("000000", 0), Hex("ffd133") },
        input = { Hex("0b0603"), Hex("99733a") }, actionText = Hex("ffe07a"), primaryText = Hex("ffe07a"), check = Hex("1c1208"),
    },
}

local painters = {}
local look = Oak.looks.modern

function Oak.Paint(callback)
    painters[#painters + 1] = callback
    callback(look)
end

-- Colors are looked up by name so painters follow the current look and accent.
function Oak.Color(name)
    local color = look[name] or look.body
    if color == "accent" or name == "accent" then color = look.accent end
    return color[1], color[2], color[3], color[4]
end

local function Resolve(color)
    return color == "accent" and look.accent or color
end

local modernBackdrop
local classicBackdrop = { edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 }

-- One screen pixel at the window's current scale, so thin borders never vanish.
local function Hairline()
    if not GetPhysicalScreenSize or not UIParent.GetEffectiveScale then return 1 end
    local _, height = GetPhysicalScreenSize()
    local scale = UIParent:GetEffectiveScale() * (Oak.db.scale or 1)
    if not height or height <= 0 or scale <= 0 then return 1 end
    local pixel = 768 / height / scale
    return pixel * math.max(1, math.floor(1 / pixel + 0.5))
end

function Oak.ApplyLook()
    local modern = Oak.db.look ~= "classic"
    look = modern and Oak.looks.modern or Oak.looks.classic
    if modern then
        look.accent = Oak.accents[1].color
        for _, accent in ipairs(Oak.accents) do
            if accent.key == Oak.db.accent then look.accent = accent.color end
        end
        modernBackdrop = { edgeFile = WHITE, edgeSize = Hairline() }
    end
    for _, callback in ipairs(painters) do callback(look) end
end

function Oak.SetLook(name)
    Oak.db.look = name
    Oak.ApplyLook()
    Oak.Render()
end

function Oak.ColorBox(frame)
    local style = look[frame.boxStyle .. (frame.active and "On" or "")] or look[frame.boxStyle]
    local top, border, bottom = Resolve(style[1]), Resolve(style[2]), Resolve(style[3] or style[1])
    frame.fill:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], bottom[4]), CreateColor(top[1], top[2], top[3], top[4]))
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
end

function Oak.Box(frame, style)
    frame.boxStyle = style
    frame.fill = frame:CreateTexture(nil, "BACKGROUND")
    frame.fill:SetTexture(WHITE)
    Oak.Paint(function(current)
        local modern = current == Oak.looks.modern
        local inset = modern and 0 or 3
        frame:SetBackdrop(modern and modernBackdrop or classicBackdrop)
        frame.fill:ClearAllPoints()
        frame.fill:SetPoint("TOPLEFT", inset, -inset)
        frame.fill:SetPoint("BOTTOMRIGHT", -inset, inset)
        Oak.ColorBox(frame)
    end)
    return frame
end

function Oak.SetActive(frame, active)
    active = active and true or false
    if frame.active == active then return end
    frame.active = active
    Oak.ColorBox(frame)
end

function Oak.Text(parent, size, color, justify)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont(FONT, size or 13, "")
    text:SetJustifyH(justify or "LEFT")
    text:SetWordWrap(false)
    if color then Oak.Paint(function() text:SetTextColor(Oak.Color(color)) end) end
    return text
end

function Oak.Icon(parent, name, size, color)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. "Icon-" .. name .. ".tga")
    icon:SetSize(size, size)
    if color then Oak.Paint(function() icon:SetVertexColor(Oak.Color(color)) end) end
    return icon
end

local roleColors = { TANK = Hex("7db1ff"), HEALER = Hex("62d493"), DAMAGER = Hex("ff8d7c") }

-- style is "blizzard", "outline", or "open" for a spot a group still needs.
-- Without one, the icon follows the choice in Options.
function Oak.SetRoleIcon(icon, role, style)
    style = style or Oak.db.roleIcons
    if style == "outline" or style == "open" then
        icon:SetTexture(Oak.roleTextures[role])
        icon:SetTexCoord(0, 1, 0, 1)
        if style == "open" then icon:SetVertexColor(Oak.Color("hollow"))
        else icon:SetVertexColor(unpack(roleColors[role])) end
    else
        icon:SetVertexColor(1, 1, 1, 1)
        icon:SetAtlas(Oak.roleAtlases[role])
    end
end

function Oak.RoleIcon(parent, role, size, style)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    Oak.Paint(function() Oak.SetRoleIcon(icon, role, style) end)
    return icon
end

local function Highlight(button)
    button:SetHighlightTexture(WHITE)
    button:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.08)
end

-- options: style, icon, role, arrow (dropdown), size, textColor
function Oak.Button(parent, label, width, callback, options)
    options = options or {}
    local style = options.style or "control"
    local color = options.textColor or style == "primary" and "primaryText" or style == "action" and "actionText" or "text"
    local button = CreateFrame("Button", nil, parent, style ~= "plain" and "BackdropTemplate" or nil)
    button:SetSize(width, options.height or 28)
    if style ~= "plain" then Oak.Box(button, style) end
    Highlight(button)
    if options.icon then button.icon = Oak.Icon(button, options.icon, options.iconSize or 16, color) end
    if options.role then button.icon = Oak.RoleIcon(button, options.role, 16) end
    if label then
        button.label = Oak.Text(button, options.size or 13, color, options.arrow and "LEFT" or "CENTER")
        button.label:SetText(label)
        if options.arrow then
            button.label:SetPoint("LEFT", 9, 0)
            button.label:SetPoint("RIGHT", -24, 0)
            button.arrow = Oak.Icon(button, "Down", 13, color)
            button.arrow:SetPoint("RIGHT", -7, 0)
        elseif button.icon then
            button.icon:SetPoint("LEFT", 9, 0)
            button.label:SetPoint("LEFT", button.icon, "RIGHT", 4, 0)
            button.label:SetPoint("RIGHT", -6, 0)
        else
            button.label:SetPoint("LEFT", 4, 0)
            button.label:SetPoint("RIGHT", -4, 0)
        end
    elseif button.icon then
        button.icon:SetPoint("CENTER")
    end
    button:SetScript("OnClick", callback)
    button:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    button:SetScript("OnDisable", function(self) self:SetAlpha(0.4) end)
    return button
end

function Oak.Input(parent, placeholder, maxLetters)
    local input = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    input:SetHeight(28)
    input:SetAutoFocus(false)
    input:SetFont(FONT, 13, "")
    input:SetMaxLetters(maxLetters)
    input:SetTextInsets(9, 9, 0, 0)
    Oak.Box(input, "input")
    Oak.Paint(function() input:SetTextColor(Oak.Color("body")) end)
    input.placeholder = Oak.Text(input, 13, "dim")
    input.placeholder:SetPoint("LEFT", 9, 0)
    input.placeholder:SetPoint("RIGHT", -9, 0)
    input.placeholder:SetText(placeholder)
    input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    input:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return input
end

-- A checkbox row. get() is the single source of truth and is read on every render.
function Oak.Check(parent, label, width, get, toggle, color)
    local check = CreateFrame("Button", nil, parent)
    check:SetSize(width, 24)
    check.box = CreateFrame("Frame", nil, check, "BackdropTemplate")
    check.box:SetSize(17, 17)
    check.box:SetPoint("LEFT")
    Oak.Box(check.box, "input")
    check.mark = Oak.Icon(check.box, "Check", 13, "check")
    check.mark:SetPoint("CENTER")
    check.label = Oak.Text(check, 13, not color and "body" or nil)
    check.label:SetPoint("LEFT", check.box, "RIGHT", 7, 0)
    check.label:SetPoint("RIGHT")
    check.label:SetText(label)
    if color then check.label:SetTextColor(color.r, color.g, color.b) end
    function check:Refresh()
        self.checked = get() and true or false
        self.mark:SetShown(self.checked)
        Oak.ColorBox(self.box)
        if self.checked then
            local r, g, b = Oak.Color("accent")
            self.box.fill:SetGradient("VERTICAL", CreateColor(r, g, b, 1), CreateColor(r, g, b, 1))
        end
    end
    check:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    check:SetScript("OnDisable", function(self) self:SetAlpha(0.4) end)
    check:SetScript("OnClick", function(self)
        toggle()
        self:Refresh()
    end)
    return check
end
