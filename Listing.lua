local _, Oak = ...
local Text, Button = Oak.Text, Oak.Button
local MARGIN, WIDTH, HALF = 14, 276, 134
local MAX_ACTIVITIES = 16
local PLAYSTYLES = { 1, 2, 3, 4 } -- Enum.LFGEntryGeneralPlaystyle, without None
local roleNames = { TANK = "Tank", HEALER = "Healer", DAMAGER = "DPS" }

-- The listing being written. It is saved per character, so the next one starts from the last.
local function Form() return Oak.char.listing end

local function Copy(list)
    local copy = {}
    for index, value in ipairs(list or {}) do copy[index] = value end
    return copy
end

local function InParty() return IsInGroup(LE_PARTY_CATEGORY_HOME) end

local function CanEdit()
    return not InParty() or UnitIsGroupLeader("player", LE_PARTY_CATEGORY_HOME)
end

local function VoiceLabel(mode)
    local labels = { [0] = VOICE_CHAT_MODE_NONE, VOICE_CHAT_MODE_LEGACY, VOICE_CHAT_MODE_DISCORD, VOICE_CHAT_MODE_CUSTOM }
    return labels[mode or 0] or "None"
end

-- Some categories, such as Custom, have no list to choose from. They need a note instead.
local function NoteRequired()
    local info = Form().category and C_LFGList.GetLfgCategoryInfo(Form().category)
    return info and info.autoChooseActivity or false
end

-- Activities to choose from: those for your level, plus any already selected, such as a
-- quest's zone that is outside it.
local function OfferedActivities()
    local offered, seen, wanted = LFGUtil_GetFilteredActivities(Form().category), {}, {}
    for _, id in ipairs(offered) do seen[id] = true end
    for _, id in ipairs(Form().activities) do wanted[id] = true end
    for _, id in ipairs(C_LFGList.GetAvailableActivities(Form().category)) do
        if wanted[id] and not seen[id] then offered[#offered + 1] = id end
    end
    return offered, wanted
end

-- Selected activities that the game currently offers this character.
function Oak.GetListingActivities()
    local form, selected = Form(), {}
    if not form.category then return selected end
    if NoteRequired() then return LFGUtil_GetFilteredActivities(form.category) end
    local available, wanted = OfferedActivities()
    for _, id in ipairs(available) do
        if wanted[id] then selected[#selected + 1] = id end
    end
    return selected
end

local function ActivityLabel(ids)
    if #ids ~= 1 then return #ids == 0 and "Choose activities" or #ids .. " activities" end
    local info = C_LFGList.GetActivityInfoTable(ids[1])
    return info and LFGUtil_GetActivityInfoName(info) or "1 activity"
end

-- The game can keep reporting the old roles for a moment after a click. Oak therefore shows
-- what was clicked, and ignores the game's answer until it has had time to catch up.
local ROLE_SETTLE_SECONDS = 2
local soloRoles, partyRole
local roleClickedAt = -ROLE_SETTLE_SECONDS

local function RolesSettling() return GetTime() - roleClickedAt < ROLE_SETTLE_SECONDS end

function Oak.GetMyRoles()
    local roles = {}
    if InParty() then
        local role = RolesSettling() and partyRole or UnitGroupRolesAssigned("player")
        if role and roleNames[role] then roles[role] = true end
        return roles
    end
    if not soloRoles then
        local current = C_LFGListRoles.GetRoles()
        if not current then return roles end
        soloRoles = {}
        for _, role in ipairs(Oak.roles) do soloRoles[role] = current[Oak.roleKeys[role]] or nil end
    end
    for role in pairs(soloRoles) do roles[role] = true end
    return roles
end

local function SetSoloRoles(roles)
    return C_LFGListRoles.SetRoles({ tank = roles.TANK or false, healer = roles.HEALER or false, dps = roles.DAMAGER or false })
end

local function ToggleRole(role)
    Oak.listingMessage = nil
    local roles = Oak.GetMyRoles()
    local previousRole, previousClick = partyRole, roleClickedAt
    roleClickedAt = GetTime()
    if InParty() then
        partyRole = role
        if UnitSetRole("player", role) == false then
            partyRole, roleClickedAt = previousRole, previousClick
            Oak.listingMessage = "The game didn't accept that role."
        end
        -- Show the group's real role again if the change didn't go through.
        C_Timer.After(ROLE_SETTLE_SECONDS, function() Oak.Render() end)
    else
        roles[role] = not roles[role] or nil
        if SetSoloRoles(roles) == false then
            roleClickedAt = previousClick
            Oak.listingMessage = "The game didn't accept that role."
        else
            soloRoles = roles
        end
    end
    Oak.Render()
end

-- The note ---------------------------------------------------------------------------------
-- WoW only accepts a note typed into Blizzard's own box, and blocks addons from filling it.
-- Oak shows that box inside its panel and puts it back whenever the panel closes.

local borderKeys = { "TopLeftTex", "TopRightTex", "TopTex", "BottomLeftTex", "BottomRightTex", "BottomTex", "LeftTex", "RightTex", "MiddleTex" }
local borrowed

local function SetBorder(box, alpha)
    for _, key in ipairs(borderKeys) do
        if box[key] then box[key]:SetAlpha(alpha) end
    end
end

local function SizeNote(box, width, height, editWidth)
    box:SetSize(width, height)
    box.EditBox:SetWidth(editWidth)
    if box.EditBox.Instructions then box.EditBox.Instructions:SetWidth(editWidth) end
end

function Oak.BorrowNote()
    local box, holder = LFGListingComment, Oak.frame.drawers.listing.note
    if borrowed or not box or not LFGListingFrame or LFGListingFrame:IsVisible() then return end
    local point, _, relativePoint, x, y = box:GetPoint()
    borrowed = {
        parent = box:GetParent(), point = point, relativePoint = relativePoint, x = x, y = y,
        width = box:GetWidth(), height = box:GetHeight(), editWidth = box.EditBox:GetWidth(),
    }
    box:SetParent(holder)
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", holder, "TOPLEFT", 8, -7)
    SizeNote(box, WIDTH - 16, 50, WIDTH - 34)
    SetBorder(box, 0)
end

function Oak.ReturnNote()
    if not borrowed then return end
    local box, home = LFGListingComment, borrowed
    borrowed = nil
    -- Blizzard may have placed the box again already. Its own position wins over the saved one.
    local point, _, relativePoint, x, y = box:GetPoint()
    if point ~= "TOPLEFT" then home.point, home.relativePoint, home.x, home.y = point, relativePoint, x, y end
    box.EditBox:ClearFocus()
    box:SetParent(home.parent)
    box:ClearAllPoints()
    box:SetPoint(home.point or "BOTTOM", home.parent, home.relativePoint or "BOTTOM", home.x or 0, home.y or 0)
    SizeNote(box, home.width, home.height, home.editWidth)
    SetBorder(box, 1)
end

local function ReadNote()
    local text = LFGListingComment and LFGListingComment.EditBox:GetText()
    if not text or issecretvalue and issecretvalue(text) then return end
    -- Text copied from a posted listing can be a placeholder that only the game can read.
    if text:find("|K", 1, true) then return end
    return text
end

-- The quest that goes out with the listing, unless it was finished or dropped since.
local function AttachedQuest()
    local quest = Oak.listingQuest
    if quest and C_QuestLog.IsOnQuest(quest.id) and not C_QuestLog.IsComplete(quest.id) then return quest end
end

-- Form -------------------------------------------------------------------------------------

function Oak.LoadActiveListing()
    if Oak.ListingsLocked() or not C_LFGList.HasActiveEntryInfo() then return end
    local entry, form = C_LFGList.GetActiveEntryInfo(), Form()
    local info = entry and entry.activityIDs[1] and C_LFGList.GetActivityInfoTable(entry.activityIDs[1])
    if not info then return end
    form.category, form.activities = info.categoryID, Copy(entry.activityIDs)
    form.friendly, form.voice = entry.newPlayerFriendly or false, entry.voiceMode or 0
    if entry.generalPlaystyle and entry.generalPlaystyle > 0 then form.playstyle = entry.generalPlaystyle end
    local questTitle = Oak.GetQuestTitle(entry.questID)
    Oak.listingQuest = questTitle and { id = entry.questID, title = questTitle } or nil
    return true
end

local function OpenListing()
    Oak.listingMessage = nil
    Oak.BorrowNote()
    if Oak.LoadActiveListing() then
        C_LFGList.CopyActiveEntryInfoToCreationFields()
    elseif not Form().category and Oak.GetCategory() > 0 then
        Form().category, Form().activities = Oak.GetCategory(), Copy(Oak.GetActivities())
    end
end

-- Why the listing cannot be posted yet, in the order the panel is filled in.
function Oak.GetListingProblem()
    if Oak.ListingsLocked() then return "WoW hides listings from addons during this fight." end
    if InCombatLockdown() then return "Posting waits until combat ends." end
    if not CanEdit() then return "Only the group leader can change the listing." end
    local form = Form()
    if not form.category then return "Choose a category." end
    local activities = Oak.GetListingActivities()
    if #activities == 0 then return "Pick at least one activity." end
    if #activities > MAX_ACTIVITIES then return "Pick " .. MAX_ACTIVITIES .. " activities or fewer." end
    if InParty() then
        local size = GetNumGroupMembers(LE_PARTY_CATEGORY_HOME)
        for _, id in ipairs(activities) do
            local info = C_LFGList.GetActivityInfoTable(id)
            if info and (info.maxNumPlayers or 0) > 0 and info.maxNumPlayers <= size then
                return "Your group is already full for " .. LFGUtil_GetActivityInfoName(info) .. "."
            end
        end
    end
    if not form.playstyle then return "Pick a playstyle." end
    if not InParty() and not next(Oak.GetMyRoles()) then return "Pick at least one role." end
    if NoteRequired() and ReadNote() == "" then return "Write a note. This category needs one." end
end

-- Blizzard's window does the same, so the voice option on the listing matches the leader's own.
local function MatchVoiceProvider(mode)
    local provider = Enum.VoiceProviderID and (mode == 2 and Enum.VoiceProviderID.Discord or mode == 1 and Enum.VoiceProviderID.Legacy)
    if provider and tonumber(GetCVar("voiceProvider")) ~= provider then SetCVar("voiceProvider", provider) end
end

-- The game may refuse a quest on some listings. Take it off so the next click posts without it.
local function Refused(attempt, message)
    if not attempt.quest then return message end
    Oak.listingQuest = nil
    return "The game didn't post this with the quest attached, so Oak took the quest off. Click again to post without it."
end

local function Attempt(kind, quest)
    local attempt = { kind = kind, quest = quest }
    Oak.listingAttempt, Oak.listingMessage = attempt, nil
    C_Timer.After(8, function()
        if Oak.listingAttempt ~= attempt then return end
        Oak.listingAttempt = nil
        Oak.listingMessage = Refused(attempt, "The game didn't answer. Try again, or use Blizzard's finder.")
        Oak.Render()
    end)
end

local function Failed(message)
    Oak.listingAttempt, Oak.listingMessage = nil, message
    Oak.Render()
end

-- Must run directly from a click: the game refuses listings posted any other way.
function Oak.PostListing()
    if Oak.listingAttempt or Oak.GetListingProblem() then return end
    local form = Form()
    local active = C_LFGList.HasActiveEntryInfo()
    MatchVoiceProvider(form.voice)
    local quest = AttachedQuest()
    Attempt(active and "update" or "create", quest)
    local success = C_LFGList[active and "UpdateListing" or "CreateListing"]({
        activityIDs = Oak.GetListingActivities(),
        questID = quest and quest.id,
        newPlayerFriendly = form.friendly or false,
        generalPlaystyle = form.playstyle,
        voiceMode = form.voice or 0,
    })
    if success == false then return Failed(Refused(Oak.listingAttempt, "The game refused the listing. Check your choices and note.")) end
    if not InParty() then SetSoloRoles(Oak.GetMyRoles()) end
    Oak.Render()
end

function Oak.RemoveListing()
    if Oak.listingAttempt or InCombatLockdown() or not CanEdit() or not C_LFGList.HasActiveEntryInfo() then return end
    Attempt("remove")
    C_LFGList.RemoveListing()
    Oak.Render()
end

-- Saved listings ---------------------------------------------------------------------------

function Oak.SaveListing()
    local form = Form()
    local activities, note = Oak.GetListingActivities(), ReadNote() or ""
    if #activities == 0 then return end
    local category = C_LFGList.GetLfgCategoryInfo(form.category)
    local label = NoteRequired() and category.name or ActivityLabel(activities)
    if note ~= "" then label = label .. ": " .. (#note > 40 and Oak.CutText(note, 37) .. "..." or note) end
    local saved = { label = label, category = form.category, activities = Copy(activities),
        playstyle = form.playstyle, friendly = form.friendly, voice = form.voice, note = note }
    for index, other in ipairs(Oak.char.savedListings) do
        if other.label == label and other.category == saved.category then table.remove(Oak.char.savedListings, index) break end
    end
    table.insert(Oak.char.savedListings, 1, saved)
    Oak.listingMessage = "Saved. Pick it under Saved listings next time."
    Oak.Render()
end

function Oak.UseSavedListing(saved)
    local form = Form()
    form.category, form.activities, form.playstyle = saved.category, Copy(saved.activities), saved.playstyle
    form.friendly, form.voice = saved.friendly, saved.voice
    Oak.listingMessage, Oak.listingQuest = nil, nil
    if saved.note ~= "" and ReadNote() ~= saved.note then
        Oak.listingMessage = "WoW doesn't let addons fill in the note. Yours was:\n" .. saved.note
    end
    Oak.Render()
end

local function ShowSavedMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Saved listings")
        for _, saved in ipairs(Oak.char.savedListings) do
            menu:CreateButton(saved.label, function() Oak.UseSavedListing(saved) end)
        end
        if #Oak.GetListingActivities() > 0 then menu:CreateButton("Save this listing", Oak.SaveListing) end
        if #Oak.char.savedListings > 0 then
            local remove = menu:CreateButton("Delete a saved listing")
            for index, saved in ipairs(Oak.char.savedListings) do
                remove:CreateButton(saved.label, function()
                    if Oak.char.savedListings[index] == saved then table.remove(Oak.char.savedListings, index) end
                end)
            end
        end
    end)
end

-- Quests -----------------------------------------------------------------------------------
-- Quests are listed under the zone or dungeon the quest log files them in.

function Oak.GetLogQuests()
    local quests, zone = {}, nil
    for index = 1, (C_QuestLog.GetNumQuestLogEntries()) do
        local info = C_QuestLog.GetInfo(index)
        if info and info.isHeader then
            zone = info.title
        elseif info and not info.isHidden and not info.isInternalOnly and not info.isTask and not C_QuestLog.IsComplete(info.questID) then
            quests[#quests + 1] = { id = info.questID, title = info.title, level = info.level, zone = zone or "", group = info.suggestedGroup or 0 }
        end
    end
    -- Quests meant for a group come first. The rest stay in quest log order.
    for index, quest in ipairs(quests) do quest.order = index end
    table.sort(quests, function(a, b)
        if (a.group > 1) ~= (b.group > 1) then return a.group > 1 end
        return a.order < b.order
    end)
    return quests
end

local function PlaceName(name) return ((name or ""):lower():gsub("^the ", "")) end

-- Returns the category and activities named after a zone or dungeon. Dungeons split into
-- wings have one activity per wing, and all of them are returned.
function Oak.FindActivitiesByName(name)
    local place = PlaceName(name)
    if place == "" then return end
    local wingCategory, wings
    for _, category in ipairs(C_LFGList.GetAvailableCategories()) do
        local categoryInfo = C_LFGList.GetLfgCategoryInfo(category)
        if categoryInfo and not categoryInfo.autoChooseActivity then
            local matches = {}
            for _, id in ipairs(C_LFGList.GetAvailableActivities(category)) do
                local info = C_LFGList.GetActivityInfoTable(id)
                local short, full = PlaceName(info and info.shortName), PlaceName(info and info.fullName)
                if short == place or full == place then return category, { id } end
                if short:sub(1, #place) == place or full:sub(1, #place) == place then matches[#matches + 1] = id end
            end
            if not wings and #matches > 0 and #matches <= MAX_ACTIVITIES then wingCategory, wings = category, matches end
        end
    end
    return wingCategory, wings
end

function Oak.UseQuest(quest)
    local form, place = Form(), quest.zone
    Oak.listingQuest = { id = quest.id, title = quest.title }
    local category, activities = Oak.FindActivitiesByName(place)
    if not category then
        place = GetRealZoneText()
        category, activities = Oak.FindActivitiesByName(place)
    end
    local note = ReadNote()
    local message = ""
    if not note or not note:lower():find(quest.title:lower(), 1, true) then
        message = "Oak shows this quest to other Oak users. For everyone else, type it in your note:\n" .. quest.title
    end
    if category then
        form.category, form.activities = category, activities
        if place ~= quest.zone then message = message .. "\nListed under your current zone, " .. place .. "." end
    else
        form.activities = {}
        message = message .. "\nNo activity matches " .. quest.zone .. ". Pick one above."
    end
    form.playstyle = form.playstyle or 2 -- Relaxed
    message = message:gsub("^\n", "")
    Oak.listingMessage = message ~= "" and message or nil
    if borrowed then LFGListingComment.EditBox:SetFocus() end
    Oak.Render()
end

local function ShowQuestMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("List for a quest")
        menu:SetScrollMode(360)
        local attached = AttachedQuest()
        if attached then
            menu:CreateButton("Take off " .. attached.title, function()
                Oak.listingQuest, Oak.listingMessage = nil, nil
                Oak.Render()
            end)
        end
        local quests = Oak.GetLogQuests()
        if #quests == 0 then menu:CreateTitle("No unfinished quests in your log") end
        for _, quest in ipairs(quests) do
            local group = quest.group > 1 and ", group of " .. quest.group or ""
            menu:CreateButton(string.format("%s (%d%s)", quest.title, quest.level, group), function() Oak.UseQuest(quest) end)
        end
    end)
end

local LIST_LABEL = "List in |cffe03d02OAK|r"

local function FindQuest(questID)
    for _, quest in ipairs(Oak.GetLogQuests()) do
        if quest.id == questID then return quest end
    end
end

function Oak.ListQuest(quest)
    if not quest or not Oak.EnsureUI() then return end
    Oak.frame:Show()
    Oak.ToggleDrawer("listing", true)
    Oak.UseQuest(quest)
end

local function AddQuestEntry(questID, menu)
    local quest = questID and FindQuest(questID)
    if quest then menu:CreateButton(LIST_LABEL, function() Oak.ListQuest(quest) end) end
end

-- Adds the entry to the menus Blizzard shows when you right-click a quest. EllesmereUI
-- restyles the quest log but keeps Blizzard's rows and menu, so this covers it as well.
if Menu and Menu.ModifyMenu then
    local function FromOwner(owner, menu) AddQuestEntry(owner and owner.questID, menu) end
    Menu.ModifyMenu("MENU_QUEST_MAP_LOG_TITLE", FromOwner)
    Menu.ModifyMenu("MENU_QUEST_LOG_POPUP_DETAIL_FRAME", FromOwner)
    -- The tracker's menu doesn't say which quest it is for, so remember the one under the mouse.
    if EventRegistry then
        local hovered
        EventRegistry:RegisterCallback("OnQuestBlockHeader.OnEnter", function(_, block) hovered = block end, Oak)
        Menu.ModifyMenu("MENU_QUEST_OBJECTIVE_TRACKER", function(_, menu)
            local header = hovered and hovered.HeaderButton
            if header and header:IsMouseOver() then AddQuestEntry(hovered.id, menu) end
        end)
    end
end

-- EllesmereUI's own quest tracker has its own menu, which other addons can't add to. It does
-- offer them a spot beside each quest title, so Oak puts a small button there.
local TRACKER_ICON = 14
function Oak.InstallQuestTracker()
    if not EllesmereUI or not EllesmereUI.RegisterQuestTrackerRow then return end
    local buttons = {}
    EllesmereUI.RegisterQuestTrackerRow("OakLFGSorterForever", function(slot, questID)
        local button = buttons[slot]
        if not button then
            button = CreateFrame("Button", nil, slot)
            buttons[slot] = button
            button:SetSize(TRACKER_ICON, TRACKER_ICON)
            button:SetPoint("TOPRIGHT")
            button.icon = button:CreateTexture(nil, "ARTWORK")
            button.icon:SetAllPoints()
            button.icon:SetTexture("Interface\\AddOns\\OakLFGSorterForever\\Media\\Logo.tga")
            button:SetAlpha(0.6)
            button:SetScript("OnClick", function(self) Oak.ListQuest(FindQuest(self.questID)) end)
            button:SetScript("OnEnter", function(self)
                self:SetAlpha(1)
                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                GameTooltip:SetText(LIST_LABEL)
                GameTooltip:Show()
            end)
            button:SetScript("OnLeave", function(self)
                self:SetAlpha(0.6)
                GameTooltip:Hide()
            end)
        end
        button.questID = questID
        button:SetShown(not C_QuestLog.IsComplete(questID))
    end, TRACKER_ICON + 2)
end

-- Panel ------------------------------------------------------------------------------------

local function Changed()
    Oak.listingMessage = nil
    Oak.Render()
end

local function ShowCategoryMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Category")
        for _, id in ipairs(C_LFGList.GetAvailableCategories()) do
            local info = C_LFGList.GetLfgCategoryInfo(id)
            if info and #LFGUtil_GetFilteredActivities(id) > 0 then
                menu:CreateRadio(info.name, function() return Form().category == id end, function()
                    if Form().category ~= id then Form().category, Form().activities, Oak.listingQuest = id, {}, nil end
                    Changed()
                end)
            end
        end
    end)
end

local function Levels(info)
    local low, high = info.minLevelSuggestion or 0, info.maxLevelSuggestion or 0
    if low == 0 then return "" end
    return high > low and string.format(" (%d-%d)", low, high) or string.format(" (%d)", low)
end

local function ShowActivityMenu(owner)
    if not Form().category then return end
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Activities")
        menu:SetScrollMode(360)
        for _, id in ipairs((OfferedActivities())) do
            local info = C_LFGList.GetActivityInfoTable(id)
            if info then
                menu:CreateCheckbox(LFGUtil_GetActivityInfoName(info) .. Levels(info), function()
                    for _, selected in ipairs(Form().activities) do if selected == id then return true end end
                    return false
                end, function()
                    local activities = Form().activities
                    local found
                    for index, selected in ipairs(activities) do if selected == id then found = index end end
                    if found then table.remove(activities, found) else activities[#activities + 1] = id end
                    Changed()
                end)
            end
        end
    end)
end

local function ShowPlaystyleMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Playstyle")
        for _, style in ipairs(PLAYSTYLES) do
            menu:CreateRadio(GetGeneralPlaystyleString(style), function() return Form().playstyle == style end, function()
                Form().playstyle = style
                Changed()
            end)
        end
    end)
end

local function ShowVoiceMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Voice chat")
        for _, mode in ipairs({ 0, 2, 1, 3 }) do
            if mode ~= 2 or C_Discord and C_Discord.IsVoiceEnabled() then
                menu:CreateRadio(VoiceLabel(mode), function() return (Form().voice or 0) == mode end, function()
                    Form().voice = mode
                    Changed()
                end)
            end
        end
    end)
end

function Oak.BuildListing(frame)
    local drawer = Oak.Drawer(frame, "List yourself")
    drawer.name = "listing"
    Oak.Heading(drawer, "What for", -48)
    drawer.category = Button(drawer, "", WIDTH, ShowCategoryMenu, { arrow = true })
    drawer.category:SetPoint("TOPLEFT", MARGIN, -66)
    drawer.activity = Button(drawer, "", WIDTH, ShowActivityMenu, { arrow = true })
    drawer.activity:SetPoint("TOPLEFT", MARGIN, -100)
    Oak.Heading(drawer, "Playstyle", -140)
    drawer.playstyle = Button(drawer, "", HALF, ShowPlaystyleMenu, { arrow = true })
    drawer.playstyle:SetPoint("TOPLEFT", MARGIN, -158)
    Oak.Heading(drawer, "Voice chat", -140):SetPoint("TOPLEFT", MARGIN + WIDTH - HALF, -140)
    drawer.voice = Button(drawer, "", HALF, ShowVoiceMenu, { arrow = true })
    drawer.voice:SetPoint("TOPRIGHT", -MARGIN, -158)
    drawer.roleHeading = Oak.Heading(drawer, "Your roles", -198)
    drawer.roles = {}
    for index, role in ipairs(Oak.roles) do
        local button = Button(drawer, roleNames[role], 88, function() ToggleRole(role) end, { role = role })
        button:SetPoint("TOPLEFT", MARGIN + (index - 1) * 94, -216)
        drawer.roles[role] = button
    end
    drawer.noteHeading = Oak.Heading(drawer, "Note", -256)
    drawer.note = CreateFrame("Frame", nil, drawer, "BackdropTemplate")
    drawer.note:SetSize(WIDTH, 64)
    drawer.note:SetPoint("TOPLEFT", MARGIN, -274)
    Oak.Box(drawer.note, "input")
    drawer.noteHelp = Text(drawer.note, 12, "dim")
    drawer.noteHelp:SetPoint("TOPLEFT", 9, -9)
    drawer.noteHelp:SetWidth(WIDTH - 18)
    drawer.noteHelp:SetWordWrap(true)
    drawer.noteHelp:SetText("Close Blizzard's finder to write your note here.")
    drawer.friendly = Oak.Check(drawer, "New players welcome", WIDTH, function() return Form().friendly end, function()
        Form().friendly = not Form().friendly
        Changed()
    end)
    drawer.friendly:SetPoint("TOPLEFT", MARGIN, -350)
    drawer.quest = Button(drawer, "From a quest", HALF, ShowQuestMenu, { arrow = true })
    drawer.quest:SetPoint("TOPRIGHT", -MARGIN, -384)
    drawer.saved = Button(drawer, "Saved listings", HALF, ShowSavedMenu, { arrow = true })
    drawer.saved:SetPoint("TOPLEFT", MARGIN, -384)
    drawer.message = Text(drawer, 12, "body")
    drawer.message:SetPoint("TOPLEFT", MARGIN, -424)
    drawer.message:SetWidth(WIDTH)
    drawer.message:SetWordWrap(true)
    drawer.remove = Button(drawer, "Remove", HALF, Oak.RemoveListing)
    drawer.remove:SetPoint("BOTTOMLEFT", MARGIN, 16)
    drawer.post = Button(drawer, "Post", HALF, Oak.PostListing, { style = "primary" })
    drawer.post:SetPoint("BOTTOMRIGHT", -MARGIN, 16)
    drawer:SetScript("OnShow", OpenListing)
    drawer:SetScript("OnHide", Oak.ReturnNote)

    if LFGListingFrame and LFGListingComment then
        LFGListingFrame:HookScript("OnShow", function()
            Oak.ReturnNote()
            Oak.Render()
        end)
        LFGListingFrame:HookScript("OnHide", function()
            if frame:IsShown() and drawer:IsShown() then
                Oak.BorrowNote()
                Oak.Render()
            end
        end)
        LFGListingComment.EditBox:HookScript("OnTextChanged", function()
            if borrowed then Oak.RenderListing() end
        end)
    end

    local events = CreateFrame("Frame")
    drawer.events = events
    for _, event in ipairs({ "LFG_LIST_ACTIVE_ENTRY_UPDATE", "LFG_LIST_ENTRY_CREATION_FAILED", "LFG_LIST_ROLE_UPDATE",
        "LFG_LIST_ENTRY_EXPIRED_TIMEOUT", "LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS",
        "PLAYER_ROLES_ASSIGNED", "PARTY_LEADER_CHANGED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", Oak.OnListingEvent)
    return drawer
end

function Oak.OnListingEvent(_, event, first, second)
    local attempt = Oak.listingAttempt
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if attempt and first == "OakLFGSorterForever" then
            Failed("WoW blocked this from an addon (" .. tostring(second) .. "). Use Blizzard's finder instead.")
        end
        return
    elseif event == "LFG_LIST_ENTRY_CREATION_FAILED" then
        if attempt then Failed(Refused(attempt, "The game couldn't post your listing. Check your choices and note.")) end
        return
    elseif event == "LFG_LIST_ROLE_UPDATE" then
        -- Changed somewhere else, such as Blizzard's finder.
        if not RolesSettling() then soloRoles = nil end
    elseif event == "LFG_LIST_ENTRY_EXPIRED_TIMEOUT" then
        Oak.listingMessage = "Your listing expired. Post it again to stay listed."
    elseif event == "LFG_LIST_ENTRY_EXPIRED_TOO_MANY_PLAYERS" then
        Oak.listingMessage = "Your listing ended because your group is full."
    elseif event == "LFG_LIST_ACTIVE_ENTRY_UPDATE" then
        Oak.listingAttempt = nil
        if C_LFGList.HasActiveEntryInfo() then
            Oak.LoadActiveListing()
            if first or attempt then
                Oak.listingMessage = attempt and attempt.kind == "update" and "Your listing is updated." or "Your listing is posted."
                if attempt and attempt.quest then
                    local entry = not Oak.ListingsLocked() and C_LFGList.GetActiveEntryInfo()
                    if entry and entry.questID == attempt.quest.id then
                        Oak.listingMessage = Oak.listingMessage .. "\nQuest attached: " .. attempt.quest.title
                    elseif entry then
                        Oak.listingMessage = Oak.listingMessage .. "\nThe game left the quest off, so only your note can name it."
                    end
                end
            end
            -- Blizzard's finder searches for a new listing's activities right away, and both
            -- windows share results. Follow it so Oak's category matches what the list shows.
            if first and Form().category then
                Oak.category, Oak.activities = Form().category, Copy(Form().activities)
            end
        elseif attempt then
            Oak.listingMessage = attempt.kind == "remove" and "Your listing is removed." or "The game didn't keep your listing. Try again."
        end
    end
    Oak.Render()
end

function Oak.RenderListing()
    local drawer = Oak.frame.drawers.listing
    if not drawer:IsShown() then return end
    if Oak.ListingsLocked() then
        for _, control in ipairs({ "category", "activity", "playstyle", "voice", "friendly", "saved", "quest", "post", "remove" }) do
            drawer[control]:SetEnabled(false)
        end
        drawer.message:SetText(Oak.GetListingProblem())
        return
    end
    local form, party, combat = Form(), InParty(), InCombatLockdown()
    local active, editable = C_LFGList.HasActiveEntryInfo(), CanEdit()
    local info = form.category and C_LFGList.GetLfgCategoryInfo(form.category)
    drawer.title:SetText(active and "Edit your listing" or party and "List your group" or "List yourself")
    drawer.category.label:SetText(info and info.name or "Choose category")
    drawer.activity.label:SetText(NoteRequired() and "Described in your note" or ActivityLabel(Oak.GetListingActivities()))
    drawer.playstyle.label:SetText(form.playstyle and GetGeneralPlaystyleString(form.playstyle) or "Choose")
    drawer.voice.label:SetText(VoiceLabel(form.voice))
    local quest = AttachedQuest()
    drawer.quest.label:SetText(quest and quest.title or "From a quest")
    drawer.category:SetEnabled(editable)
    drawer.activity:SetEnabled(editable and form.category ~= nil and not NoteRequired())
    drawer.playstyle:SetEnabled(editable)
    drawer.voice:SetEnabled(editable)
    drawer.friendly:SetEnabled(editable)
    drawer.saved:SetEnabled(editable)
    drawer.quest:SetEnabled(editable)
    drawer.friendly:Refresh()
    drawer.roleHeading:SetText(party and "Your role" or "Your roles")
    local roles = Oak.GetMyRoles()
    for role, button in pairs(drawer.roles) do
        Oak.SetActive(button, roles[role])
        button:SetEnabled(not combat)
    end
    drawer.noteHeading:SetText(NoteRequired() and "Note (needed)" or "Note")
    drawer.noteHelp:SetShown(not borrowed)
    local canWrite = not form.category or C_LFGList.IsPlayerAuthenticatedForLFG(form.category)
    if borrowed then LFGListingComment.EditBox:SetEnabled(canWrite and editable) end

    local problem = Oak.GetListingProblem()
    local waiting = Oak.listingAttempt ~= nil
    local message = Oak.listingMessage
    if message and problem and message ~= problem then message = message .. "\n" .. problem end
    drawer.message:SetText(waiting and "Waiting for the game..." or message or problem
        or not canWrite and "Blizzard needs an authenticator on your account for notes." or "")
    drawer.post.label:SetText(active and "Update" or party and "Post group" or "Post")
    drawer.post:SetEnabled(not problem and not waiting)
    drawer.remove:SetShown(active)
    drawer.remove:SetEnabled(editable and not combat and not waiting)
end
