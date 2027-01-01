local addonName, Oak = ...
BINDING_HEADER_OAKLFGSORTERFOREVER = "Oak LFG Sorter - Forever"
BINDING_NAME_OAKLFGSORTERFOREVER_TOGGLE = "Open / Close Sorter"
local events = {
    "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_RESULT_UPDATED",
    "LFG_LIST_SEARCH_FAILED", "LFG_LIST_ACTIVE_ENTRY_UPDATE",
    "LFG_LIST_AVAILABILITY_UPDATE", "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "ENCOUNTER_START", "ENCOUNTER_END",
    "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
}

-- Read native selections until Oak has its own; never write Blizzard's controls.
function Oak.GetCategory()
    return Oak.category or LFGBrowseFrame.CategoryDropdown:GetValue()
end

function Oak.GetActivities()
    return Oak.activities or LFGBrowseFrame.ActivityDropdown.selectedValues
end

function Oak.SelectCategory(category)
    if Oak.IsSearching() or Oak.retryCooldown or Oak.ListingsLocked() then return end
    Oak.category, Oak.activities = category, {}
    Oak.Search()
end

function Oak.SelectActivity(activity)
    if Oak.IsSearching() or Oak.retryCooldown or Oak.ListingsLocked() then return end
    local selected = {}
    if activity then
        local found = false
        for _, id in ipairs(Oak.GetActivities()) do
            if id == activity then found = true else selected[#selected + 1] = id end
        end
        if not found then selected[#selected + 1] = activity end
    end
    Oak.activities = selected
    Oak.Search()
end

function Oak.SearchActiveEntry()
    if Oak.IsSearching() or Oak.retryCooldown or Oak.ListingsLocked() then return end
    local entry = C_LFGList.GetActiveEntryInfo()
    if not entry then return end
    local category, activities = nil, {}
    for _, id in ipairs(entry.activityIDs) do
        local info = C_LFGList.GetActivityInfoTable(id)
        if info then
            category = category or info.categoryID
            if info.categoryID == category then activities[#activities + 1] = id end
        end
    end
    if not category then return end
    Oak.category, Oak.activities = category, activities
    Oak.Search()
end

-- Languages the game can search in. Forever's finder has no control for this, so the list
-- falls back to every language the search accepts.
function Oak.GetLanguages()
    local available = C_LFGList.GetAvailableLanguageSearchFilter and C_LFGList.GetAvailableLanguageSearchFilter()
    if available and #available > 0 then return available end
    return { "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }
end

function Oak.OwnLanguage()
    local locale = GetLocale()
    return locale == "enGB" and "enUS" or locale
end

-- nil leaves the choice to the game, which shows your own language.
local function SearchLanguages()
    if not next(Oak.char.languages) then return end
    local languages = { [Oak.OwnLanguage()] = true }
    for language in pairs(Oak.char.languages) do languages[language] = true end
    return languages
end

-- Adds or removes a language and searches again. Without one, goes back to your own only.
function Oak.SelectLanguage(language)
    if Oak.IsSearching() or Oak.retryCooldown or Oak.ListingsLocked() then return end
    if language then Oak.char.languages[language] = not Oak.char.languages[language] or nil
    else wipe(Oak.char.languages) end
    Oak.Search()
    Oak.Render()
end

function Oak.HidePlayer(name)
    Oak.db.hidden[Oak.FullName(name)] = time()
    Oak.notice = name .. " is hidden. Undo it in Filters."
    Oak.Refilter(false)
end

-- Without a name, everyone is shown again.
function Oak.ShowPlayer(fullName)
    if fullName then Oak.db.hidden[fullName] = nil else wipe(Oak.db.hidden) end
    Oak.notice = nil
    Oak.Refilter(false)
end

function Oak.IsSearching()
    return Oak.retryPending or (LFGBrowseFrame and LFGBrowseFrame.searching)
end

function Oak.FinishSearch()
    Oak.retryPending = nil
end

function Oak.Search()
    if Oak.retryCooldown or Oak.ListingsLocked() then return end
    local category = Oak.GetCategory()
    if category <= 0 then return end
    local activities, chosen = Oak.GetActivities(), {}
    for index, id in ipairs(activities) do chosen[index] = id end
    if #activities == 0 then activities = LFGUtil_GetFilteredActivities(category) end
    Oak.retryPending, Oak.searchFailed, Oak.notice = true, false, nil
    Oak.char.category, Oak.char.activities = category, chosen
    Oak.retryCooldown = C_Timer.NewTimer(2, function()
        Oak.retryCooldown = nil
        Oak.Render()
    end)
    C_LFGList.Search(category, 0, 0, SearchLanguages(), false, nil, activities)
    Oak.Render()
end

-- The first time the window opens, run the search from last time. Searching needs a click
-- or key press, so this is only called from the slash command, keybinding, and minimap button.
function Oak.ResumeSearch()
    if Oak.resumed or not Oak.char.category or Oak.IsSearching() or Oak.ListingsLocked() then return end
    Oak.resumed = true
    if #LFGUtil_GetFilteredActivities(Oak.GetCategory()) > 0 then Oak.Search() end
end

function Oak.Refilter(resetScroll)
    Oak.char.sortKey, Oak.char.descending = Oak.sortKey, Oak.descending
    Oak.AddRatings(Oak.results)
    Oak.AddGearScores(Oak.results)
    wipe(Oak.visible)
    Oak.groupCount, Oak.playerCount = 0, 0
    Oak.loadedGroups, Oak.loadedPlayers = 0, 0
    for _, result in ipairs(Oak.results) do
        if not result.hasSelf and not Oak.IsHidden(result) then
            if result.kind == "Group" then Oak.loadedGroups = Oak.loadedGroups + 1
            else Oak.loadedPlayers = Oak.loadedPlayers + 1 end
        end
        if Oak.Matches(result, Oak.filters) then
            Oak.visible[#Oak.visible + 1] = result
            if not result.hasSelf then
                if result.kind == "Group" then Oak.groupCount = Oak.groupCount + 1
                else Oak.playerCount = Oak.playerCount + 1 end
            end
        end
    end
    Oak.Sort(Oak.visible, Oak.sortKey, Oak.descending)
    if resetScroll ~= false then Oak.offset = 0 end
    Oak.Render()
end

function Oak.RefreshResults()
    -- Keep the last readable list and catch up once the fight is over.
    Oak.stale = Oak.ListingsLocked()
    if Oak.stale then Oak.Render() return end
    wipe(Oak.results)
    local _, ids = C_LFGList.GetFilteredSearchResults()
    for _, id in ipairs(ids or {}) do
        local result = Oak.ReadResult(id)
        if result then Oak.results[#Oak.results + 1] = result end
    end
    Oak.Refilter(false)
end

function Oak.OnEvent(_, event, id)
    if event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" or event == "ZONE_CHANGED_INDOORS" then
        if Oak.filters.myZone then Oak.Refilter() end
        return
    end
    if event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" or event == "LFG_LIST_SEARCH_FAILED" then
        Oak.FinishSearch()
        Oak.searchFailed = event == "LFG_LIST_SEARCH_FAILED"
    end
    if event == "LFG_LIST_SEARCH_RESULTS_RECEIVED" then
        Oak.RefreshResults()
    elseif event == "PLAYER_REGEN_DISABLED" or event == "ENCOUNTER_START" or event == "ENCOUNTER_END" then
        -- The restrictions change just after these events.
        C_Timer.After(0, function()
            if Oak.stale then Oak.RefreshResults() else Oak.Render() end
        end)
    elseif Oak.stale and not Oak.ListingsLocked() then
        Oak.RefreshResults()
    elseif event == "LFG_LIST_SEARCH_RESULT_UPDATED" then
        if Oak.ListingsLocked() then Oak.stale = true return end
        for index, result in ipairs(Oak.results) do
            if result.id == id then
                local updated = Oak.ReadResult(id)
                if updated then Oak.results[index] = updated else table.remove(Oak.results, index) end
                break
            end
        end
        Oak.Refilter(false)
    elseif (event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ROLES_ASSIGNED") and Oak.filters.fits then
        Oak.Refilter(false)
    else
        Oak.Render()
    end
end

function Oak.OnShow()
    for _, event in ipairs(events) do Oak.frame:RegisterEvent(event) end
    Oak.RestoreFilters()
    Oak.RefreshResults()
    if Oak.db.tutorial then Oak.StartTutorial() end
end

function Oak.OnHide()
    -- Completion events must still clear a pending retry while Oak is hidden.
    Oak.frame:UnregisterAllEvents()
    Oak.frame:RegisterEvent("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    Oak.frame:RegisterEvent("LFG_LIST_SEARCH_FAILED")
    Oak.frame.search:ClearFocus()
    GameTooltip:Hide()
    Oak.notice = nil
    if Oak.tutorialState then Oak.CloseTutorial() end
end

function Oak.ResetPosition()
    Oak.db.position, Oak.db.scale = nil, 1
    if Oak.frame then
        Oak.frame:SetScale(1)
        Oak.frame:ClearAllPoints()
        Oak.frame:SetPoint("CENTER")
        Oak.ApplyLook()
        Oak.Render()
    end
end

function Oak.InstallAutoOpen()
    if not Oak.db.autoOpen or Oak.autoOpenHooked or not LFGBrowseFrame then return end
    Oak.autoOpenHooked = true
    LFGBrowseFrame:HookScript("OnShow", function()
        if Oak.db.autoOpen and not Oak.openingNative then
            if Oak.EnsureUI() then Oak.frame:Show() end
        end
    end)
end

local FINDER = "Blizzard_GroupFinder_VanillaStyle"
local preloader

-- Oak's own window is safe to build in combat. Blizzard's finder is not safe to load then.
function Oak.EnsureUI()
    if Oak.frame then return true end
    if not C_AddOns.IsAddOnLoaded(FINDER) then
        if InCombatLockdown() then
            Oak.openAfterCombat = true
            preloader:RegisterEvent("PLAYER_REGEN_ENABLED")
            print("|cffe03d02OAK|r: The sorter will open when combat ends.")
            return false
        end
        local loaded, reason = C_AddOns.LoadAddOn(FINDER)
        if not loaded then
            print("|cffe03d02OAK|r: Could not load Forever's finder: " .. tostring(reason))
            return false
        end
    end
    if not LFGBrowseFrame or not LFGBrowseUtil_GetInviteActionForResult then
        print("|cffe03d02OAK|r: This addon requires the Forever group finder.")
        return false
    end
    Oak.results, Oak.visible = {}, {}
    -- Filters are the saved table itself, so every change is remembered. Search text is not kept.
    Oak.filters = Oak.char.filters
    Oak.filters.text = ""
    Oak.sortKey, Oak.descending, Oak.offset = Oak.char.sortKey or "age", Oak.char.descending or false, 0
    if Oak.sortKey == "gearScore" and not Oak.GearScoreShown() then Oak.sortKey, Oak.descending = "age", false end
    Oak.category, Oak.activities = Oak.char.category, Oak.char.activities
    Oak.groupCount, Oak.playerCount = 0, 0
    Oak.loadedGroups, Oak.loadedPlayers = 0, 0
    Oak.ApplyLook()
    Oak.BuildUI()
    hooksecurefunc("LFGBrowse_DoSearch", function()
        if Oak.frame:IsShown() then Oak.Render() end
    end)
    -- Run after Blizzard updates its search state, regardless of event dispatch order.
    hooksecurefunc(LFGBrowseFrame, "UpdateResults", function()
        if Oak.frame:IsShown() then Oak.Render() end
    end)
    Oak.InstallAutoOpen()
    C_LFGList.RequestAvailableActivities()
    return true
end

function Oak.OpenNative(tab)
    if InCombatLockdown() then
        print("|cffe03d02OAK|r: Open the Blizzard finder after combat.")
        return
    end
    Oak.openingNative = true
    Oak.frame:Hide()
    if LFGVanilla_ShowFrame then
        LFGVanilla_ShowFrame(tab)
    elseif tab == 1 and LFGListingFrame then
        LFGListingFrame:Show()
    elseif LFGBrowseFrame then
        LFGBrowseFrame:Show()
        if LFGBrowseFrame.Raise then LFGBrowseFrame:Raise() end
    end
    Oak.openingNative = false
    print("|cffe03d02OAK|r: Use /sorter to return to Oak.")
end

local function Slash(message)
    if message == "reset" then Oak.ResetPosition(); return end
    local command, name = message:match("^(%S+)%s*(.-)%s*$")
    if command == "rate" then Oak.RateCommand(name); return end
    if command == "help" then
        if not Oak.EnsureUI() then return end
        Oak.frame:Show()
        Oak.StartTutorial()
        Oak.ResumeSearch()
        return
    end
    if Oak.frame and Oak.frame:IsShown() then Oak.frame:Hide(); return end
    if Oak.EnsureUI() then
        Oak.frame:Show()
        Oak.ResumeSearch()
    end
end

local function LoadCharacter()
    OakLFGSorterForeverCharDB = OakLFGSorterForeverCharDB or {}
    local char = OakLFGSorterForeverCharDB
    Oak.char = char
    for _, key in ipairs({ "filters", "contacts", "listing", "savedListings", "languages" }) do char[key] = char[key] or {} end
    char.filters.kind = char.filters.kind or "All"
    for _, key in ipairs({ "roles", "openRoles", "playerRoles", "classes", "armor", "styles" }) do
        char.filters[key] = char.filters[key] or {}
    end
    char.listing.activities = char.listing.activities or {}
    Oak.PruneContacts()
end

-- Fires for every whisper you send, including ones you finish typing in chat.
local function OnWhisperSent(_, _, _, name)
    if Oak.ListingsLocked() or not Oak.results or not name then return end
    for _, result in ipairs(Oak.results) do
        if Oak.ContactKey(result.name) == Oak.ContactKey(name) then
            Oak.MarkContact(result.name, "Whispered")
            Oak.Render()
            return
        end
    end
end

local loader = CreateFrame("Frame")
preloader = CreateFrame("Frame")
local whispers = CreateFrame("Frame")
whispers:SetScript("OnEvent", OnWhisperSent)
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name == addonName then
        OakLFGSorterForeverDB = OakLFGSorterForeverDB or {}
        Oak.db = OakLFGSorterForeverDB
        Oak.db.scale = math.max(0.8, math.min(1.2, tonumber(Oak.db.scale) or 1))
        if Oak.db.autoOpen == nil then Oak.db.autoOpen = false end
        -- Earlier versions had one message for both kinds of listing.
        Oak.db.whispers = Oak.db.whispers or { Group = Oak.db.customWhisper or "", Player = Oak.db.customWhisper or "" }
        Oak.db.customWhisper = nil
        Oak.db.hidden = Oak.db.hidden or {}
        LoadCharacter()
        Oak.StartRatings()
        whispers:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
        if Oak.db.panelsBeside == nil then Oak.db.panelsBeside = true end
        if Oak.db.openFromEye == nil then Oak.db.openFromEye = true end
        if Oak.db.questLog == nil then Oak.db.questLog = true end
        if Oak.db.questTracker == nil then Oak.db.questTracker = true end
        if Oak.db.look ~= "classic" then Oak.db.look = "modern" end
        -- Accents used to have their own names. Bronze has no match, so it becomes a picked color.
        local renamed = { amber = "GOLD", bronze = "CUSTOM", teal = "EMERALD", sky = "SKY", silver = "LIGHT_GRAY" }
        if Oak.db.accent == "bronze" then Oak.db.customAccent = { 0.863, 0.655, 0.498 } end
        Oak.db.accent = renamed[Oak.db.accent or "amber"] or Oak.db.accent
        if Oak.db.roleIcons ~= "blizzard" then Oak.db.roleIcons = "outline" end
        -- Topics finished in Help. Someone who used an earlier version gets the new ones pointed out.
        if not Oak.db.learned then Oak.db.learned, Oak.db.helpNew = {}, Oak.db.tutorial ~= nil end
        if Oak.db.tutorial == nil then Oak.db.tutorial = true end
        SLASH_OAKLFGFOREVER1 = "/sorter"
        SLASH_OAKLFGFOREVER2 = "/oaklfgforever"
        SlashCmdList.OAKLFGFOREVER = Slash
        if not Oak.db.autoOpen then self:UnregisterAllEvents() end
    end
    if Oak.db and Oak.db.autoOpen and LFGBrowseFrame then
        Oak.InstallAutoOpen()
        self:UnregisterAllEvents()
    end
end)

-- Load Blizzard's finder shortly after login so the sorter can open in combat.
-- The delay lets the game load it first, which it normally does by itself.
local function Preload()
    if not C_AddOns.IsAddOnLoaded(FINDER) then
        if InCombatLockdown() then
            preloader:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        C_AddOns.LoadAddOn(FINDER)
    end
    preloader:UnregisterAllEvents()
    if Oak.openAfterCombat then
        Oak.openAfterCombat = nil
        if Oak.EnsureUI() then Oak.frame:Show() end
    end
end

preloader:RegisterEvent("PLAYER_ENTERING_WORLD")
preloader:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(3, Preload) else Preload() end
end)
