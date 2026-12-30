local _, Oak = ...
local Text, Icon, RoleIcon, Button, Check = Oak.Text, Oak.Icon, Oak.RoleIcon, Oak.Button, Oak.Check
local LOGO = "Interface\\AddOns\\OakLFGSorterForever\\Media\\Logo.tga"
local WIDTH, HEIGHT, MARGIN = 800, 594, 14
local ROWS, ROW_HEIGHT, LIST_TOP, HEADER_HEIGHT = 9, 40, 144, 26
local DRAWER_WIDTH = 304
local DOCK_GAP = 4
local MAX_CHIPS = 4
local columns = {
    { key = "name", label = "Name", x = 0, width = 146 },
    { key = "level", label = "Level", x = 146, width = 54, center = true },
    { key = "activity", label = "Activity and note", x = 200, width = 198 },
    { key = "size", label = "Roles", x = 398, width = 106, center = true },
    { key = "gearScore", label = "GS", x = 504, width = 0, center = true },
    { key = "zone", label = "Zone", x = 504, width = 118 },
    { key = "age", label = "Age", x = 622, width = 46, center = true },
}
-- Column widths without and with the GearScore column. Both add up to the same total.
local plainWidths = { name = 146, level = 54, activity = 198, size = 106, gearScore = 0, zone = 118, age = 46 }
local scoreWidths = { name = 146, level = 50, activity = 176, size = 106, gearScore = 50, zone = 98, age = 42 }
local ACTION_X, ACTION_WIDTH = 670, 87
-- A listing's note gets the row's lower line to itself, and everything else moves up.
local NOTED_Y, NOTE_Y = 9, -9
local roleNames = { TANK = "Tank", HEALER = "Healer", DAMAGER = "DPS" }
local classes = { "WARRIOR", "PALADIN", "HUNTER", "SHAMAN", "ROGUE", "DRUID", "PRIEST", "MAGE", "WARLOCK" }
local armors = { "Cloth", "Leather", "Mail", "Plate" }
local languageNames = {
    enUS = "English", deDE = "Deutsch", esES = "Español (EU)", esMX = "Español (Latinoamérica)", frFR = "Français",
    itIT = "Italiano", koKR = "한국어", ptBR = "Português", ruRU = "Русский", zhCN = "简体中文", zhTW = "繁體中文",
}

local function ClassName(class)
    return class and (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class) or ""
end

local function Toggle(set, key)
    set[key] = not set[key] or nil
    Oak.Refilter()
end

local function RoleFilter()
    return Oak.filters.kind == "Player" and Oak.filters.playerRoles or Oak.filters.openRoles
end

function Oak.ClearFilters()
    local filters = Oak.filters
    filters.kind, filters.friendly, filters.zone, filters.myZone = "All", false, nil, nil
    filters.hideDown, filters.fits = nil, nil
    for _, set in ipairs({ filters.roles, filters.openRoles, filters.playerRoles, filters.classes, filters.armor, filters.styles }) do wipe(set) end
    Oak.ClearLevels()
    Oak.frame.search:SetText("")
    Oak.Refilter()
end

-- Clears everything that narrows the list, but stays on the tab you're looking at.
function Oak.ResetFilters()
    local kind = Oak.filters.kind
    Oak.ClearFilters()
    Oak.filters.kind = kind
    Oak.Refilter()
end

-- Everything narrowing the list now, including picked roles and search text.
local function CountFilters(tags)
    local count = #tags + (Oak.filters.text ~= "" and 1 or 0)
    for _ in pairs(RoleFilter()) do count = count + 1 end
    return count
end

-- The boxes are the source of the level filter, so clearing them clears it.
function Oak.ClearLevels()
    for _, box in pairs(Oak.frame.drawers.filters.levels) do box:SetText("") end
end

local function LevelLabel(low, high)
    if low and high then return "Level " .. math.min(low, high) .. "-" .. math.max(low, high) end
    return low and "Level " .. low .. "+" or "Level 1-" .. high
end

-- Filters chosen in the panel, shown as removable tags above the list.
function Oak.GetFilterTags()
    local filters, tags = Oak.filters, {}
    local function Add(label, remove) tags[#tags + 1] = { label = label, remove = remove } end
    if filters.kind ~= "Player" then
        for _, role in ipairs(Oak.roles) do
            if filters.roles[role] then Add("Has " .. roleNames[role], function() filters.roles[role] = nil end) end
        end
    end
    if filters.myZone or filters.zone then
        Add(filters.myZone and "My zone" or filters.zone, function() filters.zone, filters.myZone = nil, nil end)
    end
    if filters.minLevel or filters.maxLevel then Add(LevelLabel(filters.minLevel, filters.maxLevel), Oak.ClearLevels) end
    for _, class in ipairs(classes) do
        if filters.classes[class] then Add(ClassName(class), function() filters.classes[class] = nil end) end
    end
    for _, armor in ipairs(armors) do
        if filters.armor[armor] then Add(armor, function() filters.armor[armor] = nil end) end
    end
    for _, style in ipairs(Oak.playstyles) do
        if filters.styles[style] then Add(GetGeneralPlaystyleString(style), function() filters.styles[style] = nil end) end
    end
    if filters.fits and filters.kind ~= "Player" and IsInGroup(LE_PARTY_CATEGORY_HOME) then
        Add("Fits my group", function() filters.fits = nil end)
    end
    if filters.friendly then Add("New players welcome", function() filters.friendly = false end) end
    if filters.hideDown then Add("No thumbs down", function() filters.hideDown = nil end) end
    return tags
end

function Oak.ShowCategoryMenu(owner)
    if Oak.IsSearching() then return end
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Category")
        if C_LFGList.HasActiveEntryInfo() then
            menu:CreateButton("Your listing", Oak.SearchActiveEntry)
        end
        for _, id in ipairs(C_LFGList.GetAvailableCategories()) do
            if #LFGUtil_GetFilteredActivities(id) > 0 then
                local info = C_LFGList.GetLfgCategoryInfo(id)
                if info then
                    menu:CreateRadio(info.name, function() return Oak.GetCategory() == id end,
                        function()
                            if Oak.IsSearching() then return end
                            Oak.SelectCategory(id)
                        end)
                end
            end
        end
    end)
end

function Oak.ShowActivityMenu(owner)
    if Oak.IsSearching() then return end
    local category = Oak.GetCategory()
    if category <= 0 then return end
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Activities")
        menu:SetScrollMode(360)
        menu:CreateButton("All activities", function()
            if Oak.IsSearching() then return end
            Oak.SelectActivity()
        end)
        for _, id in ipairs(LFGUtil_GetFilteredActivities(category)) do
            local info = C_LFGList.GetActivityInfoTable(id)
            if info then
                menu:CreateCheckbox(LFGUtil_GetActivityInfoName(info), function()
                    for _, selected in ipairs(Oak.GetActivities()) do
                        if selected == id then return true end
                    end
                    return false
                end, function()
                    if Oak.IsSearching() then return end
                    Oak.SelectActivity(id)
                end)
            end
        end
    end)
end

function Oak.ShowZoneMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Player / group leader zone")
        menu:CreateRadio("All zones", function() return not Oak.filters.zone and not Oak.filters.myZone end, function()
            Oak.filters.zone, Oak.filters.myZone = nil, nil
            Oak.Refilter()
        end)
        menu:CreateRadio("My zone", function() return Oak.filters.myZone end, function()
            Oak.filters.zone, Oak.filters.myZone = nil, true
            Oak.Refilter()
        end)
        local zones, seen = {}, {}
        for _, result in ipairs(Oak.results) do
            if result.zone and result.zone ~= "" and not seen[result.zone] then
                seen[result.zone] = true
                zones[#zones + 1] = result.zone
            end
        end
        if Oak.filters.zone and not seen[Oak.filters.zone] then zones[#zones + 1] = Oak.filters.zone end
        table.sort(zones)
        menu:SetScrollMode(360)
        for _, zone in ipairs(zones) do
            menu:CreateRadio(zone, function() return Oak.filters.zone == zone end, function()
                Oak.filters.zone, Oak.filters.myZone = zone, nil
                Oak.Refilter()
            end)
        end
    end)
end

function Oak.ShowLanguageMenu(owner)
    if Oak.IsSearching() then return end
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        local own = Oak.OwnLanguage()
        menu:CreateTitle("Also show listings in")
        menu:CreateButton("Only " .. (languageNames[own] or "my language"), function() Oak.SelectLanguage() end)
        for _, language in ipairs(Oak.GetLanguages()) do
            if language ~= own then
                menu:CreateCheckbox(languageNames[language] or language, function() return Oak.char.languages[language] end,
                    function() Oak.SelectLanguage(language) end)
            end
        end
    end)
end

function Oak.ShowHiddenMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Click a player to show them again")
        menu:SetScrollMode(360)
        local names = {}
        for name in pairs(Oak.db.hidden) do names[#names + 1] = name end
        table.sort(names)
        for _, name in ipairs(names) do menu:CreateButton(name, function() Oak.ShowPlayer(name) end) end
        if #names > 1 then menu:CreateButton("Show everyone", function() Oak.ShowPlayer() end) end
    end)
end

function Oak.ShowSupporters()
    if Oak.supporters then Oak.supporters:Show(); return end
    local panel = CreateFrame("Frame", "OakLFGSorterForeverSupporters", UIParent, "BackdropTemplate")
    Oak.supporters = panel
    panel:SetSize(420, 420)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("TOOLTIP")
    panel:EnableMouse(true)
    Oak.Box(panel, "panel")
    local title = Text(panel, 16, "text", "CENTER")
    title:SetPoint("TOP", 0, -14)
    title:SetText("Oak LFG Sorter supporters")
    local body = Text(panel, 12, "body")
    body:SetPoint("TOPLEFT", 18, -44)
    body:SetPoint("TOPRIGHT", -18, -44)
    body:SetWordWrap(true)
    body:SetText("Thank you to everyone who supports Oak addons and helps test the Forever client.\n\nCurrent supporters:\n"
        .. table.concat(Oak.Patreons or {}, ", ") .. "\n\nSupport Oak with the links below.")
    for index, social in ipairs(Oak.Socials or {}) do
        local button = Button(panel, social.name, 74, function()
            StaticPopup_Show("OAK_LFG_FOREVER_URL", "", "", social.url)
        end)
        button:SetPoint("BOTTOMLEFT", 15 + (index - 1) * 79, 48)
    end
    local close = Button(panel, "Close", 100, function() panel:Hide() end)
    close:SetPoint("BOTTOM", 0, 12)
    panel:Show()
end

StaticPopupDialogs["OAK_LFG_FOREVER_URL"] = {
    text = "Press Ctrl+C to copy the link",
    hasEditBox = 1, button1 = OKAY, timeout = 0, whileDead = 1, hideOnEscape = 1,
    OnShow = function(self, data) local edit = self.editBox or _G[self:GetName() .. "EditBox"]; if edit then edit:SetText(data or ""); edit:HighlightText(); edit:SetFocus() end end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
}

-- Says who you know in a listing, by name when the game gives names.
local function AddKnown(result)
    if not result.known then return end
    local friends, guild = {}, {}
    if C_LFGList.GetSearchResultFriends and not Oak.ListingsLocked() then
        local bnet, characters, guildmates = C_LFGList.GetSearchResultFriends(result.id)
        for _, list in ipairs({ bnet or {}, characters or {} }) do
            for _, name in ipairs(list) do friends[#friends + 1] = name end
        end
        guild = guildmates or guild
    end
    local solo = result.kind == "Player"
    if result.known ~= "guild" then
        GameTooltip:AddLine(#friends > 0 and "Friends: " .. table.concat(friends, ", ") or solo and "On your friends list" or "Has a friend of yours", 0.51, 0.77, 1, true)
    end
    if result.known ~= "friend" then
        GameTooltip:AddLine(#guild > 0 and "Guild: " .. table.concat(guild, ", ") or solo and "In your guild" or "Has a guildmate", 0.25, 1, 0.25, true)
    end
end

local function Tooltip(row)
    local result = row.result
    if not result then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(result.name)
    GameTooltip:AddLine(result.hasSelf and "Your listing" or result.kind, 0.5, 0.8, 1)
    GameTooltip:AddLine(result.activity, 0.8, 0.8, 0.8, true)
    if result.note ~= "" then GameTooltip:AddLine(result.note, 1, 1, 1, true) end
    GameTooltip:AddLine((result.kind == "Group" and "Leader zone: " or "Zone: ") .. (result.zone ~= "" and result.zone or "Unknown"), 0.88, 0.77, 0.53)
    if result.kind == "Group" and result.level > 0 then GameTooltip:AddLine("Leader level: " .. result.level, 0.88, 0.77, 0.53) end
    AddKnown(result)
    if result.style ~= "" then GameTooltip:AddLine(result.style, 0.4, 1, 0.4) end
    if result.friendly then GameTooltip:AddLine("New-player friendly", 0.4, 1, 0.4) end
    if not result.hasSelf then Oak.AddRatingTooltip(result.name, result.kind == "Group" and "Leader: " or "") end
    local saved = not result.hasSelf and Oak.GetGearScore(result.name)
    if saved then GameTooltip:AddLine((result.kind == "Group" and "Leader: " or "") .. Oak.GearScoreText(saved), 0.88, 0.77, 0.53) end
    local needed = {}
    for _, role in ipairs(Oak.roles) do
        if Oak.NeedsRole(result, role) then needed[#needed + 1] = roleNames[role] end
    end
    local contact = not result.hasSelf and Oak.GetContact(result.name)
    if contact then
        GameTooltip:AddLine(string.format("%s %d min ago", contact.how, math.floor((time() - contact.at) / 60)), 0.6, 0.9, 0.6)
    end
    if #needed > 0 then GameTooltip:AddLine("Still needs: " .. table.concat(needed, ", "), 1, 0.82, 0.2) end
    for index = 1, Oak.ListingsLocked() and 0 or result.size do
        local member = C_LFGList.GetSearchResultPlayerInfo(result.id, index)
        if member then
            local memberRoles = {}
            for _, role in ipairs(Oak.roles) do
                if member.lfgRoles and member.lfgRoles[Oak.roleKeys[role]] then
                    memberRoles[#memberRoles + 1] = roleNames[role]
                end
            end
            local className = member.className or member.classFilename or "Unknown class"
            local color = member.classFilename and RAID_CLASS_COLORS[member.classFilename]
            local score = result.kind == "Group" and Oak.GetScore(member.name)
            GameTooltip:AddDoubleLine((score and Oak.ThumbText(score, 12) .. " " or "") .. (member.name or className),
                string.format("%s %s  %s", member.level or "?", className, table.concat(memberRoles, "/")),
                color and color.r or 1, color and color.g or 1, color and color.b or 1, 0.7, 0.7, 0.7)
            if member.areaName and member.areaName ~= "" then GameTooltip:AddLine("  " .. member.areaName, 0.7, 0.7, 0.7) end
            local score = result.kind == "Group" and Oak.GetGearScore(member.name)
            if score then GameTooltip:AddLine("  " .. Oak.GearScoreText(score), 0.88, 0.77, 0.53) end
        end
    end
    if not result.hasSelf then GameTooltip:AddLine("Right-click for more", 0.6, 0.6, 0.6) end
    GameTooltip:Show()
end

local function Whisper(result)
    if Oak.Whisper(result.id) then Oak.notice = "Whisper sent to " .. result.name end
    Oak.Render()
end

local function Invite(result)
    if Oak.Invite(result.id) then
        Oak.notice = "Inviting " .. result.name
        Oak.MarkContact(result.name, "Invited")
    end
    Oak.Render()
end

function Oak.ShowRowMenu(row)
    local result = row.result
    if not result or result.hasSelf then return end
    MenuUtil.CreateContextMenu(row, function(_, menu)
        menu:CreateTitle(result.name)
        if not Oak.IsSearching() and not Oak.ListingsLocked() then
            menu:CreateButton("Whisper", function() Whisper(result) end)
            if result.kind == "Player" and Oak.GetInviteAction(result.id) then
                menu:CreateButton("Invite", function() Invite(result) end)
            end
        end
        Oak.AddRatingMenu(menu, result)
        menu:CreateButton(result.kind == "Group" and "Hide this leader's groups" or "Hide this player", function() Oak.HidePlayer(result.name) end)
    end)
end

-- The list can re-sort under the cursor, so an action only runs when the row
-- still shows the listing that was there when the mouse button went down.
local function RowAction(row, label, width, callback, options)
    local button = Button(row, label, width, function(self)
        local result, pressed = row.result, self.pressed
        self.pressed = nil
        if result and pressed == result.id and not Oak.IsSearching() then callback(result) end
    end, options)
    button:SetScript("OnMouseDown", function(self) self.pressed = row.result and row.result.id end)
    return button
end

-- Puts a row's text in its columns, on one line above the note when there is one.
local function PlaceFields(row)
    for _, text in pairs(row.fields) do
        local col = text.column
        text:ClearAllPoints()
        text:SetPoint("LEFT", col.x + (col.center and 2 or 8), row.noted and NOTED_Y or text.y)
        text:SetWidth(math.max(1, col.width - (col.center and 4 or 12)))
    end
    row.fields.detail:SetPoint("LEFT", columns[1].x + 8, row.fields.detail.y)
    row.note:ClearAllPoints()
    row.note:SetPoint("LEFT", columns[3].x + 8, NOTE_Y)
    row.note:SetWidth(ACTION_X - columns[3].x - 16)
end

local function MakeRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(760, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 1, -HEADER_HEIGHT - (index - 1) * ROW_HEIGHT)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    row:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.07)
    row.fields = {}
    local function Field(key, col, size, color, y)
        local text = Text(row, size, color, col.center and "CENTER" or "LEFT")
        text.column, text.y = col, y
        row.fields[key] = text
    end
    Field("name", columns[1], 14, nil, 7)
    Field("detail", columns[1], 11, "dim", -9)
    Field("level", columns[2], 13, "body", 0)
    Field("activity", columns[3], 13, "body", 7)
    Field("style", columns[3], 11, "dim", -9)
    row.note = Text(row, 14, "note")
    row.note:SetMaxLines(1) -- notes can have line breaks
    Field("gearScore", columns[5], 13, "body", 0)
    Field("zone", columns[6], 13, "body", 0)
    Field("age", columns[7], 13, "dim", 0)
    row.slots, row.roleCounts = {}, {}
    for slot = 1, 5 do
        row.slots[slot] = row:CreateTexture(nil, "ARTWORK")
        row.slots[slot]:SetSize(17, 17)
    end
    for slot = 1, 3 do row.roleCounts[slot] = Text(row, 11, "body") end
    row.known = row:CreateTexture(nil, "ARTWORK")
    row.known:SetPoint("TOPLEFT", 0, -1)
    row.known:SetPoint("BOTTOMLEFT", 0, 1)
    row.known:SetWidth(3)
    row.contacted = Icon(row, "Check", 12, "accent")
    row.contacted:SetPoint("LEFT", columns[1].width - 14, -9)
    row.thumb = Icon(row, "ThumbUp", 14)
    row.thumb:SetPoint("LEFT", columns[1].width - 15, 7)
    local compact = { style = "action", height = 26 }
    row.edit = RowAction(row, "Edit", ACTION_WIDTH, function() Oak.ToggleDrawer("listing", true) end, { height = 26 })
    row.whisper = RowAction(row, "Whisper", ACTION_WIDTH, Whisper, { style = "action", height = 26, icon = "Whisper", iconSize = 14 })
    row.message = RowAction(row, nil, 28, Whisper, { height = 26, icon = "Whisper", iconSize = 14 })
    row.invite = RowAction(row, "Invite", ACTION_WIDTH - 33, Invite, compact)
    row.edit:SetPoint("LEFT", ACTION_X, 0)
    row.whisper:SetPoint("LEFT", ACTION_X, 0)
    row.message:SetPoint("LEFT", ACTION_X, 0)
    row.invite:SetPoint("LEFT", ACTION_X + 33, 0)
    row:SetScript("OnMouseDown", function(self) self.pressed = self.result and self.result.id end)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" and self.result and self.pressed == self.result.id then Oak.ShowRowMenu(self) end
    end)
    row:SetScript("OnDoubleClick", function(self, button)
        local result = self.result
        if button == "RightButton" or not result or result.hasSelf or Oak.IsSearching() then return end
        if self.pressed ~= result.id then return end
        if result.kind == "Group" then Whisper(result) else Invite(result) end
    end)
    row:SetScript("OnEnter", Tooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

-- Picks the side of the window with room for a panel, or nil to open it over the list.
local function PanelSide(frame)
    local need, left, right = DRAWER_WIDTH + DOCK_GAP, frame:GetLeft(), frame:GetRight()
    if not Oak.db.panelsBeside then return end
    if not left or not right then return "right" end
    local screen = UIParent:GetWidth() * UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
    if screen - right >= need then return "right" end
    if left >= need then return "left" end
    -- The game slides the window over to make room.
    if screen >= WIDTH + need then return "right" end
end

local function OpenDrawer()
    for _, drawer in pairs(Oak.frame.drawers) do
        if drawer:IsShown() then return drawer end
    end
end

function Oak.LayoutDrawers()
    local frame = Oak.frame
    -- An open panel keeps its side while the window moves.
    frame:SetClampRectInsets(0, 0, 0, 0)
    local side = PanelSide(frame)
    Oak.panelSide = side
    for _, drawer in pairs(frame.drawers) do
        drawer:ClearAllPoints()
        if side == "right" then
            drawer:SetPoint("TOPLEFT", frame, "TOPRIGHT", DOCK_GAP, 0)
            drawer:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", DOCK_GAP, 0)
        elseif side == "left" then
            drawer:SetPoint("TOPRIGHT", frame, "TOPLEFT", -DOCK_GAP, 0)
            drawer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", -DOCK_GAP, 0)
        else
            drawer:SetPoint("TOPRIGHT", 0, -37)
            drawer:SetPoint("BOTTOMRIGHT")
        end
    end
    -- Keep an open panel on screen together with the window.
    if side and OpenDrawer() then
        local extra = DRAWER_WIDTH + DOCK_GAP
        frame:SetClampRectInsets(side == "left" and -extra or 0, side == "right" and extra or 0, 0, 0)
    end
end

-- Filters left open beside the window come back with it.
function Oak.RestoreFilters()
    if Oak.db.filtersOpen and not OpenDrawer() and PanelSide(Oak.frame) then Oak.frame.drawers.filters:Show() end
    Oak.LayoutDrawers()
end

-- One panel is open at a time. Filters that were open return when another panel closes.
function Oak.ToggleDrawer(name, open)
    local drawers = Oak.frame.drawers
    if open == nil then open = not drawers[name]:IsShown() end
    for key, drawer in pairs(drawers) do
        if key ~= name then drawer:Hide() end
    end
    drawers[name]:SetShown(open)
    if name == "filters" then Oak.db.filtersOpen = open end
    Oak.RestoreFilters()
    Oak.SyncTutorial()
    Oak.Render()
end

function Oak.ShowOptions() Oak.ToggleDrawer("options", true) end

function Oak.Drawer(frame, title)
    local drawer = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    drawer:Hide()
    drawer:SetPoint("TOPRIGHT", 0, -37)
    drawer:SetPoint("BOTTOMRIGHT")
    drawer:SetWidth(DRAWER_WIDTH)
    drawer:SetFrameLevel(frame:GetFrameLevel() + 40)
    drawer:EnableMouse(true)
    drawer:EnableMouseWheel(true)
    drawer:SetScript("OnMouseWheel", function() end)
    Oak.Box(drawer, "panel")
    local heading = Text(drawer, 15, "text")
    heading:SetPoint("TOPLEFT", MARGIN, -13)
    heading:SetText(title)
    drawer.title = heading
    local close = Button(drawer, nil, 28, function() Oak.ToggleDrawer(drawer.name, false) end, { style = "plain", icon = "Close", iconSize = 13 })
    close:SetPoint("TOPRIGHT", -8, -6)
    return drawer
end

function Oak.Heading(parent, label, y)
    local text = Text(parent, 12, "heading")
    text:SetPoint("TOPLEFT", MARGIN, y)
    text:SetText(label)
    return text
end

local Drawer, Heading = Oak.Drawer, Oak.Heading

local function BuildFilters(frame)
    local drawer = Drawer(frame, "Filters")
    drawer.name, drawer.checks = "filters", {}
    -- Everything has to end above the footer in the shorter panel that covers the list.
    Heading(drawer, "Group already has", -44)
    drawer.roles = {}
    for index, role in ipairs(Oak.roles) do
        local button = Button(drawer, roleNames[role], 88, function() Toggle(Oak.filters.roles, role) end, { role = role })
        button:SetPoint("TOPLEFT", MARGIN + (index - 1) * 94, -61)
        drawer.roles[role] = button
    end
    Heading(drawer, "Zone", -98)
    frame.zone = Button(drawer, "All zones", 150, Oak.ShowZoneMenu, { arrow = true })
    frame.zone:SetPoint("TOPLEFT", MARGIN, -115)
    Heading(drawer, "Level", -98):SetPoint("TOPLEFT", MARGIN + 162, -98)
    drawer.levels = {}
    for index, key in ipairs({ "minLevel", "maxLevel" }) do
        local box = Oak.Input(drawer, index == 1 and "Min" or "Max", 2)
        box:SetNumeric(true)
        box:SetWidth(52)
        box:SetPoint("TOPLEFT", MARGIN + 162 + (index - 1) * 62, -115)
        box:SetText(Oak.filters[key] or "")
        box.placeholder:SetShown(not Oak.filters[key])
        box:SetScript("OnTextChanged", function(self)
            local level = tonumber(self:GetText())
            self.placeholder:SetShown(self:GetText() == "")
            Oak.filters[key] = level and level > 0 and level or nil
            Oak.Refilter()
        end)
        drawer.levels[key] = box
    end
    local dash = Text(drawer, 13, "dim", "CENTER")
    dash:SetPoint("TOPLEFT", MARGIN + 215, -122)
    dash:SetText("-")
    local function Add(key, label, width, x, y, get, toggle, color)
        local check = Check(drawer, label, width, get, toggle, color)
        check:SetPoint("TOPLEFT", MARGIN + x, y)
        drawer.checks[key] = check
    end
    Heading(drawer, "Class", -152)
    for index, class in ipairs(classes) do
        Add(class, ClassName(class), 90, (index - 1) % 3 * 93, -168 - math.floor((index - 1) / 3) * 24,
            function() return Oak.filters.classes[class] end, function() Toggle(Oak.filters.classes, class) end, RAID_CLASS_COLORS[class])
    end
    Heading(drawer, "Armor", -246)
    for index, armor in ipairs(armors) do
        Add(armor, armor, 68, (index - 1) * 70, -262,
            function() return Oak.filters.armor[armor] end, function() Toggle(Oak.filters.armor, armor) end)
    end
    Heading(drawer, "Playstyle", -293)
    for index, style in ipairs(Oak.playstyles) do
        Add("style" .. style, GetGeneralPlaystyleString(style), 134, (index - 1) % 2 * 140, -309 - math.floor((index - 1) / 2) * 24,
            function() return Oak.filters.styles[style] end, function() Toggle(Oak.filters.styles, style) end)
    end
    Heading(drawer, "Listing", -365)
    Add("fits", "Has room for my whole group", 270, 0, -405, function() return Oak.filters.fits end, function()
        Oak.filters.fits = not Oak.filters.fits or nil
        Oak.Refilter()
    end)
    drawer.languages = Button(drawer, "", 134, Oak.ShowLanguageMenu, { arrow = true })
    drawer.languages:SetPoint("TOPLEFT", MARGIN, -436)
    drawer.hidden = Button(drawer, "", 134, Oak.ShowHiddenMenu, { arrow = true })
    drawer.hidden:SetPoint("TOPRIGHT", -MARGIN, -436)
    Add("friendly", "New players welcome", 270, 0, -381, function() return Oak.filters.friendly end, function()
        Oak.filters.friendly = not Oak.filters.friendly
        Oak.Refilter()
    end)
    Add("beside", "Open panels beside the window", 270, 0, -473, function() return Oak.db.panelsBeside end, function()
        Oak.db.panelsBeside = not Oak.db.panelsBeside
        Oak.LayoutDrawers()
        Oak.SyncTutorial()
        Oak.Render()
    end)
    drawer.clear = Button(drawer, "Clear all", 134, Oak.ClearFilters)
    drawer.clear:SetPoint("BOTTOMLEFT", MARGIN, 16)
    drawer.done = Button(drawer, "Show", 134, function() Oak.ToggleDrawer("filters", false) end, { style = "primary" })
    drawer.done:SetPoint("BOTTOMRIGHT", -MARGIN, 16)
    return drawer
end

local whisperExamples = {
    Group = "Hi! {level} {class} {role} LFG {activity}",
    Player = "Hey {name}, want to join us for {activity}? We need a {role}.",
}
local previews = {
    modern = { back = { 0.07, 0.09, 0.10 }, line = { 0.81, 0.84, 0.86 }, field = { 0.21, 0.25, 0.29 }, button = { 0.89, 0.68, 0.33 } },
    classic = { back = { 0.11, 0.07, 0.03 }, line = { 1, 0.82, 0.20 }, field = { 0.65, 0.48, 0.22 }, button = { 0.56, 0.12, 0.08 } },
}

local function LookCard(parent, name, label)
    local card = Button(parent, label, 134, function() Oak.SetLook(name) end, { height = 84 })
    card.label:ClearAllPoints()
    card.label:SetPoint("BOTTOM", 0, 8)
    local function Block(layer, color, width, height, x, y)
        local block = card:CreateTexture(nil, layer)
        block:SetColorTexture(color[1], color[2], color[3], 1)
        block:SetSize(width, height)
        block:SetPoint("TOPLEFT", x, y)
    end
    local preview = previews[name]
    Block("ARTWORK", preview.back, 118, 48, 8, -8)
    Block("OVERLAY", preview.line, 50, 5, 15, -16)
    Block("OVERLAY", preview.field, 66, 16, 15, -32)
    Block("OVERLAY", preview.button, 30, 16, 89, -32)
    return card
end

local function BuildOptions(frame)
    local drawer = Drawer(frame, "Options")
    drawer.name, drawer.checks = "options", {}
    Heading(drawer, "Look", -48)
    drawer.looks = { modern = LookCard(drawer, "modern", "Modern"), classic = LookCard(drawer, "classic", "Classic") }
    drawer.looks.modern:SetPoint("TOPLEFT", MARGIN, -66)
    drawer.looks.classic:SetPoint("TOPRIGHT", -MARGIN, -66)

    drawer.accentHeading = Heading(drawer, "Accent color", -164)
    drawer.accents = {}
    for index, accent in ipairs(Oak.accents) do
        local swatch = CreateFrame("Button", nil, drawer)
        swatch:SetSize(32, 32)
        swatch:SetPoint("TOPLEFT", MARGIN + (index - 1) * 40, -180)
        swatch.ring = swatch:CreateTexture(nil, "BACKGROUND")
        swatch.ring:SetAllPoints()
        swatch.ring:SetColorTexture(1, 1, 1, 1)
        local gap = swatch:CreateTexture(nil, "BORDER")
        gap:SetPoint("TOPLEFT", 2, -2)
        gap:SetPoint("BOTTOMRIGHT", -2, 2)
        gap:SetColorTexture(0.1, 0.12, 0.145, 1)
        local fill = swatch:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", 4, -4)
        fill:SetPoint("BOTTOMRIGHT", -4, 4)
        fill:SetColorTexture(accent.color[1], accent.color[2], accent.color[3], 1)
        swatch:SetScript("OnClick", function()
            Oak.db.accent = accent.key
            Oak.ApplyLook()
            Oak.Render()
        end)
        swatch:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(accent.label)
            GameTooltip:Show()
        end)
        swatch:SetScript("OnLeave", function() GameTooltip:Hide() end)
        drawer.accents[accent.key] = swatch
    end

    -- Everything below the accent row moves up in the classic look, which has no accent choice.
    local lower = CreateFrame("Frame", nil, drawer)
    lower:SetSize(DRAWER_WIDTH, 286)
    Oak.Paint(function()
        local modern = Oak.db.look ~= "classic"
        lower:ClearAllPoints()
        lower:SetPoint("TOPLEFT", 0, modern and -218 or -164)
        drawer.accentHeading:SetShown(modern)
        for _, swatch in pairs(drawer.accents) do swatch:SetShown(modern) end
    end)
    Heading(lower, "Window size", 0)
    drawer.scales = {}
    for index, value in ipairs({ 0.8, 0.9, 1, 1.1, 1.2 }) do
        local button = Button(lower, string.format("%d%%", value * 100), 52, function()
            Oak.db.scale = value
            Oak.frame:SetScale(value)
            Oak.ApplyLook()
            Oak.Render()
        end)
        button:SetPoint("TOPLEFT", MARGIN + (index - 1) * 56, -18)
        drawer.scales[value] = button
    end
    Heading(lower, "Role icons", -56)
    drawer.roleIcons = {}
    for index, style in ipairs({ "outline", "blizzard" }) do
        local button = Button(lower, style == "blizzard" and "Blizzard" or "Outline", 134, function()
            Oak.db.roleIcons = style
            Oak.ApplyLook()
            Oak.Render()
        end)
        for position, role in ipairs(Oak.roles) do
            RoleIcon(button, role, 15, style):SetPoint("LEFT", 8 + (position - 1) * 18, 0)
        end
        button.label:SetPoint("LEFT", 62, 0)
        button:SetPoint("TOPLEFT", MARGIN + (index - 1) * 142, -74)
        drawer.roleIcons[style] = button
    end
    Heading(lower, "Whisper to", -117)
    drawer.whisperTabs, drawer.whisperKind = {}, "Group"
    for index, kind in ipairs({ "Group", "Player" }) do
        local tab = Button(lower, kind .. "s", 86, function()
            drawer.whisperKind = kind
            drawer.whisper:SetText(Oak.db.whispers[kind])
            Oak.Render()
        end, { style = "tab", height = 22, size = 12 })
        tab:SetPoint("TOPRIGHT", -MARGIN - (2 - index) * 90, -108)
        drawer.whisperTabs[kind] = tab
    end
    drawer.whisper = Oak.Input(lower, "Leave blank to type your own", 180)
    drawer.whisper:SetPoint("TOPLEFT", MARGIN, -134)
    drawer.whisper:SetPoint("TOPRIGHT", -MARGIN, -134)
    drawer.whisper:SetText(Oak.db.whispers.Group)
    -- Only offered while the box is empty, so it never replaces a message.
    local example = Button(drawer.whisper, "Use example", 86, function()
        drawer.whisper:SetText(whisperExamples[drawer.whisperKind])
        drawer.whisper:SetCursorPosition(0)
    end, { height = 20, size = 11 })
    example:SetPoint("RIGHT", -4, 0)
    drawer.whisperExample = example
    local function ShowEmpty()
        local empty = drawer.whisper:GetText() == ""
        drawer.whisper.placeholder:SetShown(empty)
        example:SetShown(empty)
    end
    ShowEmpty()
    drawer.whisper:SetScript("OnTextChanged", function(self)
        Oak.db.whispers[drawer.whisperKind] = self:GetText()
        ShowEmpty()
    end)
    local help = Text(lower, 11, "dim")
    help:SetPoint("TOPLEFT", MARGIN, -165)
    help:SetWidth(DRAWER_WIDTH - MARGIN * 2)
    help:SetWordWrap(true)
    help:SetText("If filled in, Whisper sends this right away. You can use {role} {activity} {level} {class} {name}.")
    -- The GearScore option only takes up room when that addon is installed.
    local hasScores = Oak.HasGearScore()
    local firstCheck, checkStep = hasScores and -190 or -193, hasScores and 20 or 23
    local function PlaceCheck(check, position) check:SetPoint("TOPLEFT", MARGIN, firstCheck - (position - 1) * checkStep) end
    drawer.checks.openFromEye = Check(lower, "Open Oak from the LFG eye", 276, function() return Oak.db.openFromEye end, function()
        Oak.db.openFromEye = not Oak.db.openFromEye
        Oak.UpdateEyes()
    end)
    PlaceCheck(drawer.checks.openFromEye, 1)
    -- Both quest choices share a row, so they still fit above the buttons with GearScore's.
    local quests = Text(lower, 13, "body")
    quests:SetPoint("TOPLEFT", MARGIN, firstCheck - checkStep - 5)
    quests:SetText("Show Oak in")
    local function QuestCheck(key, label, x, width, title, detail)
        local check = Check(lower, label, width, function() return Oak.db[key] end, function()
            Oak.db[key] = not Oak.db[key]
            Oak.UpdateQuestTracker()
        end)
        check:SetPoint("TOPLEFT", MARGIN + x, firstCheck - checkStep)
        check:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(title)
            GameTooltip:AddLine(detail, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        check:SetScript("OnLeave", function() GameTooltip:Hide() end)
        drawer.checks[key] = check
    end
    QuestCheck("questLog", "Quest log", 78, 84, "Quest log", "Adds List in OAK to the menu when you right-click a quest in your quest log.")
    QuestCheck("questTracker", "Quest tracker", 166, 110, "Quest tracker",
        "Adds List in OAK to the menu when you right-click a tracked quest. In EllesmereUI's tracker, it's the small Oak icon beside each quest.")
    drawer.checks.autoOpen = Check(lower, "Open with Blizzard's browser", 276, function() return Oak.db.autoOpen end, function()
        Oak.db.autoOpen = not Oak.db.autoOpen
        Oak.InstallAutoOpen()
    end)
    PlaceCheck(drawer.checks.autoOpen, 3)
    drawer.checks.levels = Check(lower, "Show activities outside my level", 276, function()
        return GetCVarBool("disableSuggestedLevelActivityFilter")
    end, function()
        if Oak.IsSearching() then return end
        SetCVar("disableSuggestedLevelActivityFilter", not GetCVarBool("disableSuggestedLevelActivityFilter"))
        Oak.Render()
    end)
    PlaceCheck(drawer.checks.levels, 4)
    drawer.checks.tutorial = Check(lower, "Show Help when Oak opens", 170, function() return Oak.db.tutorial end, function()
        Oak.db.tutorial = not Oak.db.tutorial
    end)
    PlaceCheck(drawer.checks.tutorial, 5)
    drawer.checks.gearScore = Check(lower, "Show GearScore column", 276, Oak.GearScoreShown, Oak.ToggleGearScore)
    PlaceCheck(drawer.checks.gearScore, 6)
    drawer.checks.gearScore:SetShown(hasScores)
    drawer.startTutorial = Button(lower, "Open Help", 80, Oak.StartTutorial, { height = 24 })
    drawer.startTutorial:SetPoint("TOPRIGHT", -MARGIN, firstCheck - 4 * checkStep)
    local reset = Button(drawer, "Reset position", 134, Oak.ResetPosition)
    reset:SetPoint("BOTTOMLEFT", MARGIN, 16)
    local supporters = Button(drawer, "Supporters", 134, Oak.ShowSupporters)
    supporters:SetPoint("BOTTOMRIGHT", -MARGIN, 16)
    return drawer
end

local function BuildTitleBar(frame)
    local bar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("TOPRIGHT")
    bar:SetHeight(38)
    Oak.Box(bar, "bar")
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() frame:StartMoving() end)
    bar:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, relativePoint, x, y = frame:GetPoint()
        Oak.db.position = { point, relativePoint, x, y }
    end)
    -- Sits above the bar so the round classic logo can overlap the toolbar.
    local crest = CreateFrame("Frame", nil, frame)
    crest:SetFrameLevel(bar:GetFrameLevel() + 5)
    crest.logo = crest:CreateTexture(nil, "ARTWORK")
    crest.logo:SetAllPoints()
    crest.logo:SetTexture(LOGO)
    local title = Text(bar, 15, "text")
    title:SetText("|cffff5a3cOAK|r LFG Sorter - Forever")
    Oak.Paint(function()
        local modern = Oak.db.look ~= "classic"
        crest:ClearAllPoints()
        crest:SetSize(modern and 28 or 66, modern and 28 or 66)
        crest:SetPoint("TOPLEFT", modern and 12 or 2, modern and -5 or -2)
        title:ClearAllPoints()
        title:SetPoint(modern and "LEFT" or "CENTER", modern and 48 or 0, 0)
    end)
    frame.close = Button(bar, nil, 28, function() frame:Hide() end, { style = "plain", icon = "Close", iconSize = 13 })
    frame.close:SetPoint("RIGHT", -6, 0)
    frame.options = Button(bar, "Options", 82, function() Oak.ToggleDrawer("options") end, { style = "plain", icon = "Options" })
    frame.options:SetPoint("RIGHT", frame.close, "LEFT", -4, 0)
    frame.ratings = Button(bar, "Ratings", 82, Oak.ToggleRatings, { style = "plain", icon = "ThumbUp" })
    frame.ratings:SetPoint("RIGHT", frame.options, "LEFT", -4, 0)
    frame.help = Button(bar, "Help", 66, Oak.ToggleTutorial, { style = "plain", icon = "Help" })
    frame.help:SetPoint("RIGHT", frame.ratings, "LEFT", -4, 0)
    -- Points people who used an earlier version to the new topics, until they open Help.
    frame.help.dot = frame.help:CreateTexture(nil, "OVERLAY")
    frame.help.dot:SetSize(7, 7)
    frame.help.dot:SetPoint("TOPRIGHT", -1, -3)
    Oak.Paint(function() frame.help.dot:SetColorTexture(Oak.Color("accent")) end)
    frame.help:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Help")
        GameTooltip:AddLine(self.dot:IsShown() and "Oak has new features. Click to see how they work." or "Short guides to everything Oak can do.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame.help:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function BuildToolbar(frame)
    frame.category = Button(frame, "Category", 128, Oak.ShowCategoryMenu, { arrow = true })
    Oak.Paint(function()
        frame.category:ClearAllPoints()
        frame.category:SetPoint("TOPLEFT", Oak.db.look == "classic" and 74 or MARGIN, -48)
    end)
    frame.activity = Button(frame, "All activities", 190, Oak.ShowActivityMenu, { arrow = true })
    frame.activity:SetPoint("LEFT", frame.category, "RIGHT", 8, 0)
    frame.refresh = Button(frame, "Refresh", 90, Oak.Search, { icon = "Refresh", iconSize = 15 })
    frame.refresh:SetPoint("TOPRIGHT", -MARGIN, -48)
    frame.search = Oak.Input(frame, "Search name, activity, note or zone", 120)
    frame.search:SetPoint("LEFT", frame.activity, "RIGHT", 8, 0)
    frame.search:SetPoint("RIGHT", frame.refresh, "LEFT", -8, 0)
    frame.search:SetScript("OnTextChanged", function(self)
        Oak.filters.text = self:GetText()
        self.placeholder:SetShown(self:GetText() == "")
        Oak.Refilter()
    end)

    frame.kindButtons = {}
    for index, kind in ipairs({ "All", "Group", "Player" }) do
        local button = Button(frame, kind, 84, function()
            Oak.filters.kind = kind
            Oak.Refilter()
        end, { style = "tab" })
        button:SetPoint("TOPLEFT", MARGIN + (index - 1) * 86, -84)
        frame.kindButtons[kind] = button
    end
    frame.roleLabel = Text(frame, 13, "dim", "RIGHT")
    frame.roleLabel:SetPoint("TOPLEFT", 276, -91)
    frame.roleLabel:SetWidth(66)
    frame.roleButtons = {}
    for index, role in ipairs(Oak.roles) do
        local button = Button(frame, roleNames[role], 82, function() Toggle(RoleFilter(), role) end, { role = role })
        button:SetPoint("TOPLEFT", 350 + (index - 1) * 88, -84)
        frame.roleButtons[role] = button
    end
    frame.filterButton = Button(frame, "Filters", 100, function() Oak.ToggleDrawer("filters") end, { style = "filter", icon = "Filter", iconSize = 14 })
    frame.filterButton:SetPoint("TOPRIGHT", -MARGIN, -84)
    frame.resetFilters = Button(frame.filterButton, nil, 26, Oak.ResetFilters, { style = "plain", icon = "Close", iconSize = 11 })
    frame.resetFilters:SetPoint("RIGHT", -1, 0)
    frame.resetFilters:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Reset filters")
        GameTooltip:Show()
    end)
    frame.resetFilters:SetScript("OnLeave", function() GameTooltip:Hide() end)

    frame.status = Text(frame, 12, "dim")
    frame.status:SetPoint("TOPLEFT", MARGIN + 2, -123)
    frame.chips = {}
    for index = 1, MAX_CHIPS do
        frame.chips[index] = Button(frame, "", 60, function(self)
            self.tag.remove()
            Oak.Refilter()
        end, { height = 22, size = 12, textColor = "body" })
    end
    frame.clearFilters = Button(frame, "Clear all", 62, Oak.ClearFilters, { style = "plain", height = 22, size = 12 })
end

-- Makes room for the GearScore column, or gives its space back.
function Oak.LayoutColumns()
    local frame, x = Oak.frame, 0
    local shown = Oak.GearScoreShown()
    for _, col in ipairs(columns) do
        col.x, col.width = x, (shown and scoreWidths or plainWidths)[col.key]
        x = x + col.width
        local header = frame.headers[col.key]
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", col.x + 1, -1)
        header:SetWidth(col.width)
        header:SetShown(col.width > 0)
    end
    for _, row in ipairs(frame.rows) do
        PlaceFields(row)
        row.fields.gearScore:SetShown(shown)
    end
end

function Oak.ToggleGearScore()
    Oak.db.gearScore = not Oak.GearScoreShown()
    if not Oak.db.gearScore and Oak.sortKey == "gearScore" then Oak.sortKey, Oak.descending = "age", false end
    Oak.LayoutColumns()
    Oak.Refilter(false)
end

local function BuildList(frame)
    local list = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    frame.listing = list
    list:SetPoint("TOPLEFT", MARGIN, -LIST_TOP)
    list:SetSize(WIDTH - MARGIN * 2, HEADER_HEIGHT + ROWS * ROW_HEIGHT + 2)
    Oak.Box(list, "list")
    frame.headers = {}
    for _, col in ipairs(columns) do
        local header = Button(list, col.label, col.width, function()
            if Oak.sortKey == col.key then Oak.descending = not Oak.descending
            else Oak.sortKey, Oak.descending = col.key, col.key == "gearScore" end
            Oak.Refilter()
        end, { style = "plain", height = HEADER_HEIGHT - 2, size = 12, textColor = "heading" })
        header.label:ClearAllPoints()
        header.label:SetPoint(col.center and "CENTER" or "LEFT", col.center and 0 or 7, 0)
        header.sort = Icon(header, "Sort", 10, "accent")
        header.sort:SetPoint("LEFT", header.label, "RIGHT", 2, 0)
        frame.headers[col.key] = header
    end
    frame.headers.gearScore:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("GearScore")
        GameTooltip:AddLine("Scores saved by your GearScore addon. Groups show their leader's score. A dash means that addon has no score for the player yet.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame.headers.gearScore:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.rows = {}
    for index = 1, ROWS do frame.rows[index] = MakeRow(list, index) end
    Oak.LayoutColumns()
    frame.empty = Text(list, 14, "body", "CENTER")
    frame.empty:SetPoint("TOP", 0, -130)
    frame.empty:SetWidth(600)
    frame.empty:SetWordWrap(true)
    frame.emptyReset = Button(list, "Reset filters", 124, Oak.ResetFilters, { style = "primary" })
    frame.emptyReset:SetPoint("TOP", 0, -160)

    local scroll = CreateFrame("Slider", nil, list)
    frame.scroll = scroll
    scroll:SetOrientation("VERTICAL")
    scroll:SetPoint("TOPRIGHT", -2, -HEADER_HEIGHT)
    scroll:SetPoint("BOTTOMRIGHT", -2, 3)
    scroll:SetWidth(8)
    local thumb = scroll:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(6, 60)
    scroll:SetThumbTexture(thumb)
    Oak.Paint(function(current)
        local color = current.control[2]
        thumb:SetColorTexture(color[1], color[2], color[3], 1)
    end)
    scroll:SetMinMaxValues(0, 0)
    scroll:SetValueStep(1)
    scroll:SetObeyStepOnDrag(true)
    scroll:SetScript("OnValueChanged", function(_, value)
        Oak.offset = math.floor(value + 0.5)
        Oak.RenderRows()
    end)
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta)
        scroll:SetValue(math.max(0, math.min(math.max(0, #Oak.visible - ROWS), Oak.offset - delta * 3)))
    end)
end

function Oak.BuildUI()
    local frame = CreateFrame("Frame", "OakLFGSorterForeverFrame", UIParent, "BackdropTemplate")
    Oak.frame = frame
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetScale(Oak.db.scale)
    Oak.Box(frame, "window")
    if Oak.db.position then
        local p = Oak.db.position
        frame:ClearAllPoints()
        frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    end
    tinsert(UISpecialFrames, "OakLFGSorterForeverFrame")
    frame:SetScript("OnShow", Oak.OnShow)
    frame:SetScript("OnHide", Oak.OnHide)
    frame:SetScript("OnEvent", Oak.OnEvent)

    BuildTitleBar(frame)
    BuildToolbar(frame)
    BuildList(frame)
    frame.list = Button(frame, "List yourself", 124, function() Oak.ToggleDrawer("listing") end, { style = "primary" })
    frame.list:SetPoint("BOTTOMLEFT", MARGIN, 16)
    frame.native = Button(frame, "Blizzard's finder", 124, function() Oak.OpenNative(2) end)
    frame.native:SetPoint("LEFT", frame.list, "RIGHT", 8, 0)
    frame.notice = Text(frame, 13, "body", "RIGHT")
    frame.notice:SetPoint("LEFT", frame.native, "RIGHT", 12, 0)
    frame.notice:SetPoint("BOTTOMRIGHT", -MARGIN, 23)
    frame.drawers = { filters = BuildFilters(frame), options = BuildOptions(frame), listing = Oak.BuildListing(frame), ratings = Oak.BuildRatings(frame) }
end

local function RenderRoles(row, result)
    local center = columns[4].x + columns[4].width / 2
    local slots, y = Oak.GetRoleSlots(result), row.noted and NOTED_Y or 0
    for _, count in ipairs(row.roleCounts) do count:SetText("") end
    if slots then
        for index, icon in ipairs(row.slots) do
            local slot = slots[index]
            icon:SetShown(slot ~= nil)
            if slot then
                Oak.SetRoleIcon(icon, slot.role, not slot.filled and "open" or nil)
                icon:ClearAllPoints()
                icon:SetPoint("CENTER", row, "LEFT", center + (index - (#slots + 1) / 2) * 20, y)
            end
        end
        return
    end
    for index, icon in ipairs(row.slots) do
        local role = Oak.roles[index]
        icon:SetShown(role ~= nil)
        if role then
            Oak.SetRoleIcon(icon, role)
            icon:ClearAllPoints()
            icon:SetPoint("CENTER", row, "LEFT", center - 40 + (index - 1) * 34, y)
            row.roleCounts[index]:ClearAllPoints()
            row.roleCounts[index]:SetPoint("LEFT", icon, "RIGHT", 1, 0)
            row.roleCounts[index]:SetText(result.roles[role])
        end
    end
end

-- Battle.net blue for friends and guild chat green for guildmates. A bar at the left edge
-- makes the row stand out while scrolling, and the word under the name says why.
local knownMarks = {
    friend = { label = "Friend", color = { 0.51, 0.77, 1 }, hex = "82c5ff" },
    guild = { label = "Guild", color = { 0.25, 1, 0.25 }, hex = "40ff40" },
    both = { label = "Friend+Guild", color = { 0.51, 0.77, 1 }, hex = "82c5ff" },
}

local function Detail(result)
    if result.known then
        local mark = knownMarks[result.known]
        local label = string.format("|cff%s%s|r", mark.hex, mark.label)
        if result.kind == "Player" then return label end
        return label .. ", " .. (result.maxPlayers and string.format("%d of %d", result.size, result.maxPlayers) or "Group of " .. result.size)
    end
    if result.kind == "Player" then return "" end -- the name's color shows the class
    if result.maxPlayers and result.maxPlayers >= result.size then
        return string.format("Group, %d of %d", result.size, result.maxPlayers)
    end
    return string.format("Group of %d", result.size)
end

function Oak.RenderRows()
    local searching = Oak.IsSearching()
    local locked = Oak.ListingsLocked()
    for index, row in ipairs(Oak.frame.rows) do
        local result = Oak.visible[Oak.offset + index]
        row.result = result
        row:SetShown(result ~= nil)
        if result then
            local noted = result.note ~= ""
            if row.noted ~= noted then
                row.noted = noted
                PlaceFields(row)
            end
            row.bg:SetColorTexture(Oak.Color(result.hasSelf and "mine" or index % 2 == 0 and "even" or "odd"))
            row.fields.name:SetText(result.hasSelf and "Your listing" or result.name)
            local color = result.class and RAID_CLASS_COLORS[result.class]
            if color then row.fields.name:SetTextColor(color.r, color.g, color.b)
            else row.fields.name:SetTextColor(Oak.Color("text")) end
            local detail = Detail(result)
            row.fields.detail:SetText(detail)
            -- A name on its own sits in the middle of the row.
            local nameY = noted and NOTED_Y or detail == "" and 0 or 7
            row.fields.name:ClearAllPoints()
            row.fields.name:SetPoint("LEFT", columns[1].x + 8, nameY)
            row.thumb:ClearAllPoints()
            row.thumb:SetPoint("LEFT", columns[1].width - 15, nameY)
            row.thumb:SetShown(result.score ~= nil)
            row.fields.name:SetWidth(columns[1].width - (result.score and 26 or 12))
            if result.score then
                row.thumb:SetTexture("Interface\\AddOns\\OakLFGSorterForever\\Media\\Icon-" .. Oak.ratingIcons[result.score] .. ".tga")
                row.thumb:SetVertexColor(unpack(Oak.ratingColors[result.score]))
            end
            row.known:SetShown(result.known ~= nil)
            if result.known then
                local mark = knownMarks[result.known].color
                row.known:SetColorTexture(mark[1], mark[2], mark[3], 1)
            end
            row.fields.level:SetText(result.level > 0 and result.level or "-")
            row.fields.activity:SetText(result.activity)
            row.fields.style:SetText(noted and "" or result.style)
            row.note:SetText(result.note)
            row.fields.age:SetText(result.age < 60 and "<1m" or math.floor(result.age / 60) .. "m")
            row.fields.gearScore:SetText(result.gearScore or "-")
            row.fields.zone:SetText(result.zone and result.zone ~= "" and result.zone or "Unknown")
            RenderRoles(row, result)
            local contact = not result.hasSelf and Oak.GetContact(result.name)
            row.contacted:SetShown(contact and true or false)
            for _, set in ipairs({ row.fields, row.slots, row.roleCounts }) do
                for _, region in pairs(set) do region:SetAlpha(contact and 0.5 or 1) end
            end
            row.note:SetAlpha(contact and 0.5 or 1)
            local player = result.kind == "Player" and not result.hasSelf
            local group = result.kind == "Group" and not result.hasSelf
            row.edit:SetShown(result.hasSelf and true or false)
            row.whisper:SetShown(group)
            row.message:SetShown(player)
            row.invite:SetShown(player)
            if group then row.whisper:SetEnabled(not searching and not locked) end
            if player then
                row.message:SetEnabled(not searching and not locked)
                row.invite:SetEnabled(not searching and Oak.GetInviteAction(result.id) ~= nil)
            end
        end
    end
end

local function RenderTags(frame, tags)
    local x = MARGIN + 12 + frame.status:GetStringWidth()
    local limit = WIDTH - MARGIN - 70
    for index, chip in ipairs(frame.chips) do
        local tag = tags[index]
        -- The last tag that fits stands in for the rest and opens the panel.
        local rest = #tags - index + 1
        if tag and rest > 1 and (index == MAX_CHIPS or x > limit - 260) then
            tag = { label = rest .. " more", remove = function() Oak.ToggleDrawer("filters", true) end }
            tags = {}
        end
        chip.tag = tag
        chip:SetShown(tag ~= nil)
        if tag then
            chip.label:SetText(tag.label .. (tags[index] and "  x" or ""))
            chip:SetWidth(chip.label:GetStringWidth() + 16)
            chip:ClearAllPoints()
            chip:SetPoint("TOPLEFT", x, -118)
            x = x + chip.label:GetStringWidth() + 22
        end
    end
    frame.clearFilters:ClearAllPoints()
    frame.clearFilters:SetPoint("TOPLEFT", x, -118)
end

-- Filters stay on between sessions, so the button fills in and offers a reset while any are.
local function RenderFilterButton(frame, count)
    local button, on = frame.filterButton, count > 0
    Oak.SetActive(button, on)
    button:SetWidth(on and 126 or 100)
    button.label:SetText(on and "Filters (" .. count .. ")" or "Filters")
    button.label:SetPoint("RIGHT", on and -26 or -6, 0)
    local color = on and "primaryText" or "text"
    button.label:SetTextColor(Oak.Color(color))
    button.icon:SetVertexColor(Oak.Color(color))
    frame.resetFilters.icon:SetVertexColor(Oak.Color(color))
    frame.resetFilters:SetShown(on)
end

local function Plural(count, word) return string.format("%d %s%s", count, word, count == 1 and "" or "s") end

local LOCKED = "WoW hides listings from addons during this fight."

function Oak.Render()
    local frame = Oak.frame
    if not frame or not frame:IsShown() then return end
    local filters = Oak.filters
    local searching = Oak.IsSearching()
    local locked, combat = Oak.ListingsLocked(), InCombatLockdown()
    local searchFailed = Oak.searchFailed
    if searchFailed == nil then searchFailed = LFGBrowseFrame.searchFailed end
    local category = Oak.GetCategory()
    local info = category > 0 and C_LFGList.GetLfgCategoryInfo(category)
    frame.category.label:SetText(info and info.name or "Choose category")
    local activities = Oak.GetActivities()
    local activity = #activities == 1 and C_LFGList.GetActivityInfoTable(activities[1])
    frame.activity.label:SetText(activity and LFGUtil_GetActivityInfoName(activity) or #activities > 1 and #activities .. " activities" or "All activities")
    frame.category:SetEnabled(not searching and not locked)
    frame.activity:SetEnabled(not searching and not locked and category > 0)
    frame.refresh:SetEnabled(not Oak.retryCooldown and not locked and category > 0)
    frame.refresh.label:SetText(searching and "Retry" or "Refresh")

    frame.kindButtons.All.label:SetText("All " .. Oak.loadedGroups + Oak.loadedPlayers)
    frame.kindButtons.Group.label:SetText("Groups " .. Oak.loadedGroups)
    frame.kindButtons.Player.label:SetText("Players " .. Oak.loadedPlayers)
    for key, button in pairs(frame.kindButtons) do Oak.SetActive(button, filters.kind == key) end
    frame.help.dot:SetShown(Oak.db.helpNew and not Oak.db.helpSeen or false)
    frame.roleLabel:SetText(filters.kind == "Player" and "I need a" or "I can play")
    local roles = RoleFilter()
    for role, button in pairs(frame.roleButtons) do Oak.SetActive(button, roles[role]) end
    for key, header in pairs(frame.headers) do
        header.sort:SetShown(Oak.sortKey == key)
        header.sort:SetTexCoord(0, 1, Oak.descending and 1 or 0, Oak.descending and 0 or 1)
    end

    local status = Plural(Oak.groupCount, "group") .. ", " .. Plural(Oak.playerCount, "player")
    if searching then status = Oak.retryCooldown and "Searching... retry available shortly." or "Searching... click Retry if the search stalls."
    elseif searchFailed then status = "Search failed. Click Refresh to retry." end
    frame.status:SetText(status)
    local tags = Oak.GetFilterTags()
    RenderFilterButton(frame, CountFilters(tags))
    frame.clearFilters:SetShown(#tags > 0 or filters.kind ~= "All" or filters.text ~= "" or next(roles) ~= nil)
    RenderTags(frame, tags)

    if frame.drawers.filters:IsShown() then
        local drawer = frame.drawers.filters
        frame.zone.label:SetText(filters.myZone and "My zone" or filters.zone or "All zones")
        for role, button in pairs(drawer.roles) do
            Oak.SetActive(button, filters.roles[role])
            button:SetEnabled(filters.kind ~= "Player")
        end
        for _, check in pairs(drawer.checks) do check:Refresh() end
        drawer.checks.fits:SetEnabled(filters.kind ~= "Player" and IsInGroup(LE_PARTY_CATEGORY_HOME))
        local languages, hidden = 0, 0
        for _ in pairs(Oak.char.languages) do languages = languages + 1 end
        for _ in pairs(Oak.db.hidden) do hidden = hidden + 1 end
        drawer.languages.label:SetText(languages > 0 and "Languages (" .. languages + 1 .. ")" or "My language")
        drawer.languages:SetEnabled(not searching and not Oak.retryCooldown and not locked)
        drawer.hidden.label:SetText(hidden > 0 and "Hidden (" .. hidden .. ")" or "No one hidden")
        drawer.hidden:SetEnabled(hidden > 0)
        drawer.done:SetShown(not Oak.panelSide)
        drawer.done.label:SetText("Show " .. Oak.groupCount + Oak.playerCount)
    end
    if frame.drawers.options:IsShown() then
        local drawer = frame.drawers.options
        for name, card in pairs(drawer.looks) do Oak.SetActive(card, Oak.db.look == name) end
        for key, swatch in pairs(drawer.accents) do swatch.ring:SetAlpha((Oak.db.accent or "amber") == key and 1 or 0) end
        for style, button in pairs(drawer.roleIcons) do Oak.SetActive(button, Oak.db.roleIcons == style) end
        for kind, tab in pairs(drawer.whisperTabs) do Oak.SetActive(tab, drawer.whisperKind == kind) end
        for value, button in pairs(drawer.scales) do Oak.SetActive(button, Oak.db.scale == value) end
        for _, check in pairs(drawer.checks) do check:Refresh() end
    end

    Oak.RenderListing()
    Oak.RenderRatings()

    local listed = Oak.groupCount + Oak.playerCount
    Oak.offset = math.min(Oak.offset, math.max(0, #Oak.visible - ROWS))
    local offset = Oak.offset
    frame.scroll:SetMinMaxValues(0, math.max(0, #Oak.visible - ROWS))
    frame.scroll:SetValue(offset)
    frame.scroll:SetShown(#Oak.visible > ROWS)
    local kind, loaded = "listing", Oak.loadedGroups + Oak.loadedPlayers
    if filters.kind == "Group" then kind, loaded = "group", Oak.loadedGroups
    elseif filters.kind == "Player" then kind, loaded = "player", Oak.loadedPlayers end
    local filteredOut = listed == 0 and loaded > 0 and not searching and not searchFailed and category > 0
    frame.emptyReset:SetShown(filteredOut)
    frame.empty:SetShown(listed == 0)
    frame.empty:SetText(locked and #Oak.results == 0 and LOCKED or searching and "Searching..." or searchFailed and "Search failed. Click Refresh to try again."
        or category == 0 and "Choose a category to find players and groups."
        or filteredOut and "Your filters are hiding " .. Plural(loaded, kind) .. "."
        or Oak.loadedGroups + Oak.loadedPlayers > 0 and "No " .. kind .. "s listed right now." or "No listings found. Click Refresh to search again.")
    frame.list.label:SetText(C_LFGList.HasActiveEntryInfo() and "Edit my listing" or "List yourself")
    frame.native:SetEnabled(not combat)
    frame.notice:SetText(locked and LOCKED or Oak.notice or combat and "Inviting and posting are off in combat." or "")
    Oak.RenderRows()
end
