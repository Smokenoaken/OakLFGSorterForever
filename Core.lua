local addonName, Oak = ...
BINDING_HEADER_OAKLFGSORTERFOREVER = "Oak LFG Sorter - Forever"
BINDING_NAME_OAKLFGSORTERFOREVER_TOGGLE = "Open / Close Sorter"
local events = {
    "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_RESULT_UPDATED",
    "LFG_LIST_SEARCH_FAILED", "LFG_LIST_ACTIVE_ENTRY_UPDATE",
    "LFG_LIST_AVAILABILITY_UPDATE", "GROUP_ROSTER_UPDATE",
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
    local activities = Oak.GetActivities()
    if #activities == 0 then activities = LFGUtil_GetFilteredActivities(category) end
    Oak.retryPending, Oak.searchFailed, Oak.notice = true, false, nil
    Oak.retryCooldown = C_Timer.NewTimer(2, function()
        Oak.retryCooldown = nil
        Oak.Render()
    end)
    C_LFGList.Search(category, 0, 0, nil, false, nil, activities)
    Oak.Render()
end

function Oak.Refilter(resetScroll)
    wipe(Oak.visible)
    Oak.groupCount, Oak.playerCount = 0, 0
    Oak.loadedGroups, Oak.loadedPlayers = 0, 0
    for _, result in ipairs(Oak.results) do
        if not result.hasSelf then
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
    else
        Oak.Render()
    end
end

function Oak.OnShow()
    for _, event in ipairs(events) do Oak.frame:RegisterEvent(event) end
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
    Oak.filters = { kind = "All", roles = {}, openRoles = {}, playerRoles = {}, text = "", friendly = false, classes = {}, armor = {} }
    Oak.sortKey, Oak.descending, Oak.offset = "age", false, 0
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
    if Oak.frame and Oak.frame:IsShown() then Oak.frame:Hide(); return end
    if Oak.EnsureUI() then Oak.frame:Show() end
end

local loader = CreateFrame("Frame")
preloader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name == addonName then
        OakLFGSorterForeverDB = OakLFGSorterForeverDB or {}
        Oak.db = OakLFGSorterForeverDB
        Oak.db.scale = math.max(0.8, math.min(1.2, tonumber(Oak.db.scale) or 1))
        if Oak.db.autoOpen == nil then Oak.db.autoOpen = false end
        if Oak.db.customWhisper == nil then Oak.db.customWhisper = "" end
        if Oak.db.look ~= "classic" then Oak.db.look = "modern" end
        if Oak.db.roleIcons ~= "blizzard" then Oak.db.roleIcons = "outline" end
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
