local _, Oak = ...

-- Shared drawing for both looks. Every widget registers a painter, so switching
-- looks repaints the existing frames instead of rebuilding them.
local MEDIA = "Interface\\AddOns\\OakLFGSorterForever\\Media\\"
local FONT = MEDIA .. "OakFont.ttf"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function Hex(hex, alpha)
    return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, alpha or 1 }
end

-- The styles and accents carry the same names and colors as OAK LFG Sorter's on Retail
-- and the OakUI window's. A style is a background, a raised surface, a line, and the tint
-- of the header picture.
Oak.styles = {
    { key = "OAK", label = "Oak", bg = { 0.050, 0.072, 0.070 }, raised = { 0.098, 0.134, 0.128 }, line = { 0.180, 0.235, 0.222 }, art = { 0.58, 0.82, 0.74 } },
    { key = "DUSK", label = "Dusk", bg = { 0.058, 0.066, 0.118 }, raised = { 0.110, 0.124, 0.204 }, line = { 0.196, 0.216, 0.330 }, art = { 0.56, 0.66, 1.00 } },
    { key = "DARK", label = "Dark", bg = { 0.050, 0.050, 0.055 }, raised = { 0.100, 0.100, 0.108 }, line = { 0.195, 0.195, 0.208 }, art = { 0.72, 0.74, 0.80 } },
    { key = "AMBER", label = "Amber", bg = { 0.082, 0.060, 0.045 }, raised = { 0.150, 0.110, 0.082 }, line = { 0.290, 0.205, 0.140 }, art = { 1.00, 0.74, 0.50 } },
    { key = "BLIZZARD", label = "Brown", bg = { 0.165, 0.145, 0.125 }, raised = { 0.235, 0.210, 0.180 }, line = { 0.360, 0.315, 0.255 }, art = { 0.96, 0.93, 0.84 } },
    { key = "BLIZZARD_GRAY", label = "Gray", bg = { 0.145, 0.140, 0.135 }, raised = { 0.210, 0.204, 0.196 }, line = { 0.330, 0.320, 0.305 }, art = { 0.90, 0.90, 0.90 } },
}
Oak.accents = {
    { key = "GOLD", label = "Oak Gold", color = { 0.925, 0.718, 0.345 } },
    { key = "CLASS", label = "Class color" },
    { key = "SKY", label = "Sky Blue", color = { 0.30, 0.76, 0.98 } },
    { key = "MINT", label = "Mint", color = { 0.35, 0.90, 0.66 } },
    { key = "LIGHT_GRAY", label = "Light Gray", color = { 0.741, 0.725, 0.706 } },
    { key = "HORDE", label = "Horde", color = { 0.80, 0.16, 0.16 } },
    { key = "ALLIANCE", label = "Alliance", color = { 0.24, 0.51, 0.96 } },
    { key = "MIDNIGHT", label = "Midnight", color = { 0.52, 0.45, 0.92 } },
    { key = "AMBER", label = "Amber", color = { 0.98, 0.65, 0.18 } },
    { key = "ROSE", label = "Rose", color = { 0.92, 0.43, 0.61 } },
    { key = "EMERALD", label = "Emerald", color = { 0.20, 0.82, 0.58 } },
    { key = "CUSTOM", label = "Pick your own" },
}
Oak.DEFAULT_OPACITY = 0.9

-- Box styles are { fill top, border, fill bottom }. A missing bottom means a flat fill.
Oak.looks = {
    modern = {}, -- filled in by LoadModern from the chosen style and accent
    classic = {
        text = Hex("ffd133"), body = Hex("e0c487"), dim = Hex("cdb88c"), heading = Hex("ffd133"), section = Hex("ffd133"), rowLine = Hex("000000", 0), arrow = Hex("ffd133"), line = Hex("4a3518"), note = Hex("fff8e6"),
        odd = Hex("170f06"), even = Hex("211609"), mine = Hex("33230c"), hollow = Hex("b0925c"), accent = Hex("ffd133"),
        window = { Hex("130b05", 0.98), Hex("a67a38") }, bar = { Hex("3a2712"), Hex("4a3518"), Hex("1d1208") },
        panel = { Hex("1c1208"), Hex("a67a38") }, dock = { Hex("1c1208"), Hex("a67a38") }, list = { Hex("130b05"), Hex("99733a") },
        control = { Hex("2a1c0d"), Hex("99733a"), Hex("170e06") }, controlOn = { Hex("45300f"), Hex("ffc74d") },
        tab = { Hex("2a1c0d"), Hex("99733a"), Hex("170e06") }, tabOn = { Hex("45300f"), Hex("ffc74d") },
        action = { Hex("a3261a"), Hex("d9a441"), Hex("5c0f0a") }, primary = { Hex("a3261a"), Hex("d9a441"), Hex("5c0f0a") },
        filter = { Hex("2a1c0d"), Hex("99733a"), Hex("170e06") }, filterOn = { Hex("a3261a"), Hex("d9a441"), Hex("5c0f0a") },
        callout = { Hex("33230c"), Hex("ffd133"), Hex("1c1208") }, outline = { Hex("000000", 0), Hex("ffd133") },
        input = { Hex("0b0603"), Hex("99733a") }, actionText = Hex("ffe07a"), primaryText = Hex("ffe07a"), check = Hex("1c1208"),
    },
}

local WHITE_COLOR, BLACK, INK = { 1, 1, 1 }, { 0, 0, 0 }, { 0.07, 0.06, 0.04 }

local function Mix(from, to, amount, alpha)
    return { from[1] + (to[1] - from[1]) * amount, from[2] + (to[2] - from[2]) * amount, from[3] + (to[3] - from[3]) * amount, alpha or 1 }
end

local function Find(list, key)
    for _, entry in ipairs(list) do
        if entry.key == key then return entry end
    end
    return list[1]
end

function Oak.AccentColor(key)
    local entry = Find(Oak.accents, key)
    if entry.key == "CUSTOM" then return Oak.db.customAccent or Oak.accents[1].color end
    if entry.key == "CLASS" then
        local _, class = UnitClass("player")
        local color = class and RAID_CLASS_COLORS[class]
        if color then return { color.r, color.g, color.b } end
    end
    return entry.color or Oak.accents[1].color
end

-- Every modern color comes from the style and the accent, mixed as in Oak's other addons.
local function LoadModern()
    local style, accent = Find(Oak.styles, Oak.db.style), Oak.AccentColor(Oak.db.accent)
    local bg, raised, line = style.bg, style.raised, style.line
    local isBright = accent[1] * 0.21 + accent[2] * 0.72 + accent[3] * 0.07 > 0.4
    local opacity = Oak.db.opacity or Oak.DEFAULT_OPACITY
    local modern = Oak.looks.modern
    local pane, edge, outline = Mix(raised, raised, 0), Mix(line, line, 0), Mix(line, WHITE_COLOR, 0.14)
    local picked, sunken, ink = Mix(raised, accent, 0.12), Mix(bg, BLACK, 0.35), isBright and INK or WHITE_COLOR
    modern.accent, modern.art, modern.backing = Mix(accent, accent, 0), style.art, Mix(bg, bg, 0)
    modern.text, modern.body = { 0.94, 0.95, 0.95, 1 }, Mix(line, WHITE_COLOR, 0.76)
    modern.dim, modern.hollow = Mix(line, WHITE_COLOR, 0.52), Mix(line, WHITE_COLOR, 0.38)
    modern.heading, modern.section = modern.dim, Mix(accent, WHITE_COLOR, 0.25)
    modern.actionText, modern.note = modern.section, Mix(accent, WHITE_COLOR, 0.6)
    modern.line, modern.rowLine, modern.primaryText, modern.check = edge, edge, ink, ink
    modern.arrow = modern.accent
    modern.odd, modern.even, modern.mine = Mix(raised, raised, 0, 0), Mix(raised, raised, 0, 0.35), Mix(raised, accent, 0.16)
    modern.window, modern.dock = { Mix(bg, bg, 0, opacity), edge }, { Mix(bg, bg, 0, opacity), edge }
    modern.panel, modern.list = { Mix(bg, bg, 0), edge }, { Mix(bg, bg, 0, 0), Mix(bg, bg, 0, 0) }
    modern.bar = { Mix(bg, bg, 0, 0), Mix(bg, bg, 0, 0) }
    modern.control, modern.controlOn = { pane, outline }, { picked, "accent" }
    modern.tab, modern.tabOn = modern.control, modern.controlOn
    modern.action, modern.primary = { pane, outline }, { "accent", "accent" }
    modern.filter, modern.filterOn = modern.control, modern.primary
    modern.callout, modern.outline = { picked, "accent" }, { Mix(bg, bg, 0, 0), "accent" }
    modern.input = { sunken, outline }
end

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

function Oak.IsModern() return Oak.db.look ~= "classic" end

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
    local modern = Oak.IsModern()
    look = modern and Oak.looks.modern or Oak.looks.classic
    if modern then
        LoadModern()
        modernBackdrop = { edgeFile = WHITE, edgeSize = Hairline() }
    end
    for _, callback in ipairs(painters) do callback(look) end
end

-- Changes one appearance setting and repaints everything.
function Oak.SetTheme(key, value)
    Oak.db[key] = value
    Oak.ApplyLook()
    if key == "look" then Oak.LayoutDrawers() end
    Oak.SyncTutorial()
    Oak.Render()
end

function Oak.ColorBox(frame)
    local style = look[frame.boxStyle .. (frame.active and "On" or "")] or look[frame.boxStyle]
    local top, border, bottom = Resolve(style[1]), Resolve(style[2]), Resolve(style[3] or style[1])
    -- In the modern look, pointing at a control lights its edge up.
    if frame.hovered and look == Oak.looks.modern then border = look.accent end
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

-- The night forest behind a title, shared with Oak's other addons. The picture takes the
-- style's tint, and the leaves and fireflies take the accent. Under it runs a line that
-- starts in the accent color. Only the modern look has it.
function Oak.HeaderArt(parent, height, artHeight, artWidth)
    local art = CreateFrame("Frame", nil, parent)
    art:SetClipsChildren(true)
    art:SetPoint("TOPLEFT", 1, -1)
    art:SetPoint("TOPRIGHT", -1, -1)
    art:SetHeight(artHeight)
    local layers = {}
    for index, name in ipairs({ "HeaderArt", "HeaderGlow" }) do
        local texture = art:CreateTexture(nil, index == 1 and "BACKGROUND" or "BORDER")
        texture:SetTexture(MEDIA .. name .. ".png")
        texture:SetPoint("TOPRIGHT")
        texture:SetSize(artWidth, artWidth / 8)
        layers[index] = texture
    end
    local line, accent = art:CreateTexture(nil, "ARTWORK"), art:CreateTexture(nil, "OVERLAY")
    line:SetPoint("TOPLEFT", 0, 1 - height)
    line:SetPoint("TOPRIGHT", 0, 1 - height)
    accent:SetPoint("TOPLEFT", 0, 1 - height)
    accent:SetWidth(200)
    accent:SetTexture(WHITE)
    Oak.Paint(function(current)
        local modern = current == Oak.looks.modern
        art:SetShown(modern)
        if not modern then return end
        local tint, color, hairline = current.art, current.accent, Hairline()
        layers[1]:SetVertexColor(tint[1], tint[2], tint[3], 1)
        layers[2]:SetVertexColor(color[1], color[2], color[3], 0.9)
        line:SetColorTexture(Oak.Color("line"))
        line:SetHeight(hairline)
        accent:SetHeight(hairline)
        accent:SetGradient("HORIZONTAL", CreateColor(color[1], color[2], color[3], 1), CreateColor(color[1], color[2], color[3], 0))
    end)
    return art
end

-- The title strip of a side panel or small window. Returns the title and the close button.
function Oak.PanelHeader(panel, label, onClose)
    local art = Oak.HeaderArt(panel, 36, 37, 560)
    art:SetFrameLevel(panel:GetFrameLevel() + 1)
    -- Above the picture.
    local front = CreateFrame("Frame", nil, panel)
    front:SetPoint("TOPLEFT")
    front:SetPoint("TOPRIGHT")
    front:SetHeight(36)
    front:SetFrameLevel(panel:GetFrameLevel() + 3)
    local title = Oak.Text(front, 15, "text")
    title:SetPoint("LEFT", 14, 0)
    title:SetText(label)
    local close = Oak.Button(front, nil, 28, onClose, { style = "plain", icon = "Close", iconSize = 15 })
    close:SetPoint("RIGHT", -6, 0)
    return title, close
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
    if style ~= "plain" then
        local function Hover(hovered)
            return function(self)
                self.hovered = hovered
                Oak.ColorBox(self)
            end
        end
        button:SetScript("OnEnter", Hover(true))
        button:SetScript("OnLeave", Hover(nil))
    end
    if options.icon then button.icon = Oak.Icon(button, options.icon, options.iconSize or 16, color) end
    if options.role then button.icon = Oak.RoleIcon(button, options.role, 16) end
    if label then
        button.label = Oak.Text(button, options.size or 13, color, options.arrow and "LEFT" or "CENTER")
        button.label:SetText(label)
        if options.arrow then
            button.label:SetPoint("LEFT", 9, 0)
            button.label:SetPoint("RIGHT", -24, 0)
            button.arrow = Oak.Icon(button, "Down", 14, "arrow")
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
