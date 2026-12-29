local Oak = {}
local function load(name) assert(loadfile("" .. name .. ".lua"))("OakLFGSorterForever", Oak) end
local checks = 0
local function check(value, label)
    assert(value, label)
    checks = checks + 1
end
local info, players, leaders, counts, ids = {}, {}, {}, {}, {}
local invited, whispered, combat, raid, members, partyMembers, canInvite = nil, nil, false, false, 0, 0, true
RETRIEVING_DATA = "Retrieving"
C_LFGList = {
    GetSearchResultInfo = function(id) return info[id] end,
    GetSearchResultLeaderInfo = function(id) return leaders[id] end,
    GetSearchResultPlayerInfo = function(id) return players[id] end,
    GetSearchResultMemberCounts = function(id) return counts[id] end,
    GetActivityInfoTable = function(id) return id == 7 and { name = "Blackfathom Deeps" } or nil end,
    GetFilteredSearchResults = function() return #ids, ids end,
    RequestAvailableActivities = function() end,
}
LFGUtil_GetActivityInfoName = function(activity) return activity.name end
GetGeneralPlaystyleString = function() return "Relaxed" end
InCombatLockdown = function() return combat end
IsInRaid = function() return raid end
GetNumGroupMembers = function() return members end
GetNumSubgroupMembers = function() return partyMembers end
LFGBrowseUtil_GetInviteActionForResult = function(id)
    if info[id] and info[id].numMembers == 1 and canInvite then
        return "Invite", function() invited = info[id].leaderName end
    end
end
ChatFrameUtil = { SendTell = function(name) whispered = name end }
wipe = function(t) for k in pairs(t) do t[k] = nil end end
SlashCmdList = {}
time = function() return 10000 end
GetTime = function() return 100 end
UnitLevel = function() return 60 end
UnitClass = function() return "Druid", "DRUID" end
local loader
CreateFrame = function()
    local frame = { events = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:UnregisterEvent(event) self.events[event] = nil end
    function frame:UnregisterAllEvents() wipe(self.events) end
    function frame:SetScript(_, callback) self.callback = callback end
    loader = loader or frame
    return frame
end
load("Data")
load("GearScore")
load("Ratings")
load("Core")
loader:callback("ADDON_LOADED", "OakLFGSorterForever")
check(Oak.db.look == "modern" and Oak.db.tutorial == true and Oak.db.autoOpen == false and next(loader.events) == nil, "default off unregisters loader")
check(Oak.frame == nil, "no UI built at login")
check(SlashCmdList.OAKLFGFOREVER ~= nil, "slash command available")
info[1] = { leaderName = "Solo", numMembers = 1, activityIDs = {7}, comment = "A 100% relaxed run", generalPlaystyle = 1, age = 35, hasSelf = false }
players[1] = { classFilename = "DRUID", level = 25, areaName = "Ashenvale", lfgRoles = { tank = true, healer = true } }
info[2] = { leaderName = "Group", numMembers = 3, activityIDs = {7}, comment = "", hasSelf = false }
leaders[2] = { classFilename = "WARRIOR", level = 30, areaName = "Orgrimmar" }
counts[2] = { TANK = 1, HEALER = 0, DAMAGER = 2 }
info[3] = { leaderName = "Me", numMembers = 1, activityIDs = {7}, hasSelf = true }
info[4] = { leaderName = "Gone", numMembers = 1, isDelisted = true }
local solo, group, self = Oak.ReadResult(1), Oak.ReadResult(2), Oak.ReadResult(3)
GetRealZoneText = function() return "Ashenvale" end
local zoneFilters = { kind = "All", roles = {}, text = "", myZone = true }
check(solo.zone == "Ashenvale" and group.zone == "Orgrimmar" and self.zone == "", "zones use player or leader with unknown fallback")
check(Oak.Matches(solo, zoneFilters) and not Oak.Matches(group, zoneFilters), "my zone filters by reported location")
local unknownZone = Oak.ReadResult(1)
unknownZone.zone = ""
check(not Oak.Matches(unknownZone, zoneFilters), "unknown location excluded from zone filter")
zoneFilters.myZone, zoneFilters.zone = nil, "Orgrimmar"
check(Oak.Matches(group, zoneFilters) and not Oak.Matches(solo, zoneFilters), "specific zone filter")
check(Oak.Matches(self, zoneFilters), "own listing retained with zone filter")
zoneFilters.zone, zoneFilters.text = nil, "ashenvale"
check(Oak.Matches(solo, zoneFilters), "zone included in text search")
local zoneResults = {group, solo}
Oak.Sort(zoneResults, "zone", false)
check(zoneResults[1] == solo, "zone sort")
check(solo.kind == "Player" and solo.level == 25, "solo listing data")
check(solo.roles.TANK == 1 and solo.roles.HEALER == 1 and solo.roles.DAMAGER == 0, "multi-role solo preserved")
check(group.kind == "Group" and group.roles.DAMAGER == 2 and group.level == 30, "group composition and leader level")
check(solo.activity == "Blackfathom Deeps" and solo.style == "Relaxed", "native activity and style")
check(self.level == 0 and self.class == nil, "missing player info accepted")
check(Oak.ReadResult(4) == nil and Oak.ReadResult(999) == nil, "delisted and missing results excluded")
local filters = { kind = "All", roles = {}, text = "100%", friendly = false }
check(Oak.Matches(solo, filters), "literal search accepts percent")
filters.text = "BLACKFATHOM"
check(Oak.Matches(solo, filters), "search case-insensitive")
filters.text, filters.kind = "", "Group"
check(not Oak.Matches(solo, filters) and Oak.Matches(group, filters), "mixed listing type filter")
filters.kind, filters.roles = "All", { HEALER = true }
check(not Oak.Matches(solo, filters) and not Oak.Matches(group, filters), "existing role filter requires a group with that role")
filters.roles = {}
counts[2].TANK_REMAINING, counts[2].HEALER_REMAINING, counts[2].DAMAGER_REMAINING = 0, 1, 1
for _, role in ipairs({"TANK", "HEALER", "DAMAGER"}) do
    filters.openRoles = { [role] = true }
    check(Oak.Matches(group, filters) == (role ~= "TANK"), "open spot for " .. role)
    check(not Oak.Matches(solo, filters), "open role excludes solo " .. role)
    check(Oak.Matches(self, filters), "open role preserves own listing " .. role)
end
filters.openRoles = { TANK = true, DAMAGER = true }
check(Oak.Matches(group, filters), "any selected role with an opening matches")
filters.openRoles = { HEALER = true }
counts[2].HEALER_REMAINING = 0
check(not Oak.Matches(Oak.ReadResult(2), filters), "filled vacancy excluded even when existing healer count is zero")
counts[2].HEALER_REMAINING = nil
check(not Oak.Matches(Oak.ReadResult(2), filters), "missing vacancy excluded")
local savedCounts = counts[2]
counts[2] = nil
check(not Oak.Matches(Oak.ReadResult(2), filters), "missing member data excluded")
check(#Oak.GetRoleSlots(Oak.ReadResult(2)) == 0, "missing member data draws no role spots")
counts[2] = savedCounts
counts[2].HEALER_REMAINING = 1
filters.roles = { TANK = true }
check(Oak.Matches(group, filters), "has tank and open healer match together")
filters.roles.HEALER = true
check(not Oak.Matches(group, filters), "every existing role must be present")
local ranged = { kind = "All", text = "", minLevel = 26 }
check(Oak.Matches(group, ranged) and not Oak.Matches(solo, ranged) and Oak.Matches(self, ranged), "lowest level, own listing kept")
ranged.minLevel, ranged.maxLevel = 30, 20
check(Oak.Matches(group, ranged) and Oak.Matches(solo, ranged), "levels typed in either order")
ranged.minLevel = nil
check(Oak.Matches(solo, { kind = "All", text = "", maxLevel = 25 }) and not Oak.Matches(group, { kind = "All", text = "", maxLevel = 25 }), "highest level")
local unleveled = Oak.ReadResult(2)
unleveled.level = 0
check(not Oak.Matches(unleveled, ranged), "unknown level excluded from a range")
check(Oak.Matches(solo, { kind = "All", text = "", styles = { [1] = true } }) and not Oak.Matches(group, { kind = "All", text = "", styles = { [1] = true } }), "playstyle filter")
-- Room for a whole group
local grouped, myRoles = false, { "TANK", "HEALER" }
IsInGroup = function() return grouped end
UnitGroupRolesAssigned = function(unit) return unit == "player" and myRoles[1] or myRoles[2] end
local fitting = { kind = "All", text = "", fits = true }
local open = Oak.ReadResult(2)
open.maxPlayers, open.memberCounts = 5, { TANK_REMAINING = 1, HEALER_REMAINING = 1, DAMAGER_REMAINING = 0 }
check(Oak.Matches(group, fitting), "group room ignored while alone")
grouped, members = true, 2
check(Oak.Matches(open, fitting) and Oak.Matches(solo, fitting), "group with both openings fits, players stay")
myRoles[2] = "DAMAGER"
check(not Oak.Matches(open, fitting), "a role without an opening does not fit")
myRoles[2] = "NONE"
check(Oak.Matches(open, fitting), "members without a role only need a spot")
members = 3
check(not Oak.Matches(open, fitting), "too few spots")
open.maxPlayers = nil
members = 2
check(not Oak.Matches(open, fitting), "unknown size is not room")
open.maxPlayers, open.memberCounts = 40, {}
check(Oak.Matches(open, fitting), "raids count spots only")
grouped, members = false, 0
check(Oak.FullName("Mira Vale") == "Mira Vale" and Oak.FullName("Mira Vale-Realm") == "Mira Vale", "realm suffix does not change who is hidden")
Oak.db.hidden = { [Oak.FullName("Ann-Oak")] = 1 }
check(Oak.IsHidden({ name = "Ann Oak" }) and not Oak.IsHidden({ name = "Ann-Elm" }), "hiding keeps the surname in every name form")
Oak.db.hidden = {}
Oak.db.hidden["Solo"] = 1
check(not Oak.Matches(solo, { kind = "All", text = "" }), "hidden player excluded")
Oak.db.hidden["Solo"] = nil
check(group.known == nil, "strangers are not marked")
info[2].numGuildMates = 1
check(Oak.ReadResult(2).known == "guild", "guildmate anywhere in the group")
info[2].numCharFriends = 1
check(Oak.ReadResult(2).known == "both", "friend and guildmate")
info[2].numGuildMates, info[2].numCharFriends, info[2].numBNetFriends = 0, 0, 1
check(Oak.ReadResult(2).known == "friend", "Battle.net friend")
info[2].numBNetFriends = 0
C_FriendList = { GetFriendInfo = function(name) return name == "Solo" and {} or nil end }
C_GuildInfo = { MemberExistsByName = function(name) return name == "Group" end }
check(Oak.ReadResult(1).known == "friend" and Oak.ReadResult(2).known == "guild" and not Oak.ReadResult(3).known, "leader is looked up by name, never yourself")
C_FriendList, C_GuildInfo = nil, nil
local slots = Oak.GetRoleSlots(group)
check(#slots == 5 and slots[1].role == "TANK" and slots[1].filled and slots[2].role == "HEALER" and not slots[2].filled
    and slots[4].filled and not slots[5].filled, "party spots list filled and open roles")
slots = Oak.GetRoleSlots(solo)
check(#slots == 2 and slots[1].filled and slots[2].filled, "solo spots show offered roles only")
check(Oak.GetRoleSlots({ kind = "Group", roles = { TANK = 2, HEALER = 3, DAMAGER = 14 },
    memberCounts = { TANK_REMAINING = -1, HEALER_REMAINING = -2, DAMAGER_REMAINING = -11 } }) == nil, "negative openings never hide raid members")
check(Oak.GetRoleSlots({ kind = "Group", roles = { TANK = 2, HEALER = 3, DAMAGER = 8 } }) == nil, "raids fall back to role totals")
local opposite = Oak.ReadResult(2)
opposite.roles = { TANK = 0, HEALER = 1, DAMAGER = 2 }
opposite.memberCounts = { TANK_REMAINING = 1, HEALER_REMAINING = 0 }
filters.roles, filters.openRoles = { HEALER = true }, { TANK = true }
check(Oak.Matches(opposite, filters) and not Oak.Matches(group, filters), "has healer and open tank")
check(Oak.Matches(self, filters), "own listing preserved with combined filters")
filters.kind, filters.playerRoles = "Player", { TANK = true }
check(Oak.Matches(solo, filters), "player tank ignores group need and has filters")
filters.playerRoles = { HEALER = true }
check(Oak.Matches(solo, filters), "player healer uses advertised roles")
filters.playerRoles = { DAMAGER = true }
check(not Oak.Matches(solo, filters), "player DPS excludes non-DPS")
local dps = Oak.ReadResult(1)
dps.roles = { TANK = 0, HEALER = 0, DAMAGER = 1 }
check(Oak.Matches(dps, filters), "player DPS matches despite retained group conditions")
check(not Oak.Matches(group, filters), "player mode excludes groups")
filters.playerRoles.HEALER = true
check(Oak.Matches(solo, filters) and Oak.Matches(dps, filters), "healer or DPS matches either advertised role")
local tank = Oak.ReadResult(1)
tank.roles = { TANK = 1, HEALER = 0, DAMAGER = 0 }
check(not Oak.Matches(tank, filters), "healer or DPS excludes tank-only players")
check(Oak.Matches(self, filters), "combined player roles preserve own listing")
filters.playerRoles.HEALER = nil
check(not Oak.Matches(solo, filters) and Oak.Matches(dps, filters), "removing healer retains DPS filter")
filters.playerRoles = {}
check(Oak.Matches(solo, filters) and Oak.Matches(dps, filters), "any player role")
filters.kind = "Group"
check(Oak.Matches(opposite, filters) and not Oak.Matches(group, filters), "returning to groups restores combined conditions")
filters.kind = "All"
filters.roles, filters.openRoles = {}, {}
filters.text, filters.friendly = "nonmatching", true
check(Oak.Matches(self, filters), "own listing always visible")
check(not Oak.Matches(solo, filters), "friendly filter excludes other listings")
local sorted = { solo, group, self }
Oak.Sort(sorted, "name", false)
check(sorted[1] == self and sorted[2] == group, "own listing first and ascending")
Oak.Sort(sorted, "name", true)
check(sorted[1] == self and sorted[2] == solo, "own listing first and descending")
check(Oak.GetInviteAction(1) ~= nil and Oak.GetInviteAction(2) == nil, "only solo invitations")
check(Oak.GetInviteAction(3) == nil and Oak.GetInviteAction(4) == nil, "no self or delisted actions")
canInvite = false
check(Oak.GetInviteAction(1) == nil, "native permission enforced")
canInvite, combat = true, true
check(Oak.GetInviteAction(1) == nil, "no invitations in combat")
combat, partyMembers = false, 4
check(Oak.GetInviteAction(1) == nil, "party full")
partyMembers, raid, members = 0, true, 40
check(Oak.GetInviteAction(1) == nil, "raid full")
raid, members = false, 0
check(Oak.Invite(1), "invite reports success")
check(invited == "Solo", "explicit invite resolves selected result")
check(not Oak.Whisper(2), "blank message only drafts")
check(whispered == "Group", "group leader whisper draft")
info[2].isDelisted = true
whispered = nil
Oak.Whisper(2)
check(whispered == nil, "revalidate target at click")
info[2].isDelisted = false
local sent
C_ChatInfo = { SendChatMessage = function(text, _, _, name) sent = text .. ">" .. name end }
Oak.db.whispers.Group = "LFG"
check(Oak.Whisper(2) and sent == "LFG>Group", "saved message is sent and reported")
Oak.filters = { openRoles = {}, playerRoles = {} }
Oak.activities = {8}
Oak.GetMyRoles = function() return { TANK = true, HEALER = true } end
info[2].activityIDs = {7, 8}
local activityInfo = C_LFGList.GetActivityInfoTable
C_LFGList.GetActivityInfoTable = function(id) return { name = id == 8 and "Stockade" or "Blackfathom Deeps" } end
counts[2].HEALER_REMAINING, counts[2].TANK_REMAINING = 1, 0
Oak.db.whispers.Group = "Hi {name}, {level} {class} {role} for {activity} {other}"
Oak.Whisper(2)
check(sent == "Hi Group, 60 Druid healer for Stockade {other}>Group", "joining message names the open role and chosen activity")
Oak.filters.openRoles = { TANK = true }
Oak.Whisper(2)
check(sent:find("Druid tank for", 1, true), "picked role is used even if the group reports no opening")
Oak.db.whispers.Player = "Need {role} for {activity}?"
Oak.Whisper(1)
check(sent == "Need tank/healer for Blackfathom Deeps?>Solo", "recruiting message has its own text and offered roles")
Oak.filters.playerRoles = { HEALER = true, DAMAGER = true }
Oak.Whisper(1)
check(sent == "Need healer for Blackfathom Deeps?>Solo", "recruiting message asks for the role you picked")
check(Oak.CutText("abcd\195\169", 5) == "abcd" and Oak.CutText("abcd\195\169", 6) == "abcd\195\169", "long messages keep characters whole")
C_LFGList.GetActivityInfoTable = activityInfo
info[2].activityIDs, Oak.activities = {7}, nil
Oak.db.whispers, C_ChatInfo = { Group = "", Player = "" }, nil
Oak.MarkContact("Solo", "Invited")
check(Oak.GetContact("Solo").how == "Invited" and not Oak.GetContact("Group"), "contacted player is marked")
time = function() return 10000 + 7200 end
Oak.PruneContacts()
check(not Oak.GetContact("Solo") and next(Oak.char.contacts) == nil, "contact marks expire")
Oak.Render = function() end
Oak.results, Oak.visible = {}, {}
Oak.filters = { kind = "All", roles = {}, text = "", friendly = false }
Oak.sortKey, Oak.descending, Oak.offset = "name", false, 0
ids = {1,2,3,4}
Oak.RefreshResults()
check(#Oak.results == 3 and #Oak.visible == 3, "mixed native result refresh")
check(Oak.groupCount == 1 and Oak.playerCount == 1, "counts exclude own listing")
check(Oak.loadedGroups == 1 and Oak.loadedPlayers == 1, "loaded totals exclude own listing")
Oak.filters.openRoles = { HEALER = true }
Oak.Refilter()
check(Oak.groupCount == 1 and Oak.playerCount == 0, "need healer filters refreshed listings")
check(Oak.loadedPlayers == 1, "loaded totals ignore filters")
counts[2].HEALER_REMAINING = 0
Oak.OnEvent(nil, "LFG_LIST_SEARCH_RESULT_UPDATED", 2)
check(Oak.groupCount == 0, "filled role update removes group")
counts[2].HEALER_REMAINING = 1
Oak.OnEvent(nil, "LFG_LIST_SEARCH_RESULT_UPDATED", 2)
check(Oak.groupCount == 1, "reopened vacancy returns group")
Oak.filters.openRoles = {}
Oak.filters.kind = "Player"
Oak.Refilter()
check(#Oak.visible == 2, "player filter keeps own listing")
info[1].isDelisted = true
Oak.OnEvent(nil, "LFG_LIST_SEARCH_RESULT_UPDATED", 1)
check(#Oak.results == 2, "delist event removes result")
local registered, focusCleared = {}, false
Oak.frame = {
    RegisterEvent = function(_, name) registered[name] = true end,
    UnregisterAllEvents = function() wipe(registered) end,
    search = { ClearFocus = function() focusCleared = true end },
}
GameTooltip = { Hide = function() end }
Oak.RestoreFilters = function() end
Oak.db.tutorial = false
Oak.OnShow()
check(registered.LFG_LIST_SEARCH_RESULT_UPDATED and registered.PLAYER_REGEN_ENABLED, "events active while shown")
Oak.OnHide()
check(registered.LFG_LIST_SEARCH_RESULTS_RECEIVED and registered.LFG_LIST_SEARCH_FAILED
    and not registered.LFG_LIST_SEARCH_RESULT_UPDATED and focusCleared,
    "hidden window retains completion events and clears focus")
local timerCallback, searchCalls = nil, 0
C_Timer = { NewTimer = function(delay, callback)
    check(delay == 2, "retry cooldown is two seconds")
    timerCallback = callback
    return { Cancel = function() timerCallback = nil end }
end }
LFGBrowseFrame = { searching = true, CategoryDropdown = { GetValue = function() return 2 end },
    ActivityDropdown = { selectedValues = {7} } }
C_LFGList.Search = function(category, _, _, languages, _, _, activities)
    Oak.sentLanguages = languages
    check(category == 2 and activities[1] == 7, "retry preserves search selection")
    searchCalls = searchCalls + 1
end
check(Oak.IsSearching() and not Oak.retryCooldown, "first retry available immediately")
Oak.Search()
Oak.Search()
check(searchCalls == 1 and Oak.IsSearching() and LFGBrowseFrame.searching, "retry blocks duplicate clicks without mutating Blizzard")
timerCallback()
Oak.Search()
check(searchCalls == 2, "retry available again after cooldown")
check(Oak.sentLanguages == nil, "the game picks the language by default")
timerCallback()
GetLocale = function() return "enGB" end
Oak.retryPending, LFGBrowseFrame.searching = nil, false
Oak.SelectLanguage("deDE")
check(searchCalls == 3 and Oak.sentLanguages.deDE and Oak.sentLanguages.enUS and not Oak.sentLanguages.enGB, "chosen languages are added to your own")
Oak.SelectLanguage("frFR")
check(searchCalls == 3 and not Oak.char.languages.frFR, "no language change while searching")
wipe(Oak.char.languages)
searchCalls, LFGBrowseFrame.searching = 2, true
LFGBrowseFrame.searching = false
Oak.OnEvent(nil, "LFG_LIST_SEARCH_FAILED")
check(not Oak.IsSearching() and Oak.retryCooldown, "failure clears pending search but preserves click cooldown")
timerCallback()
check(not Oak.retryCooldown, "cooldown expires after completion")
-- Native search helpers and dropdown writes would taint subsequent Blizzard updates.
local function nativeWrite() error("Oak must not mutate Blizzard search state") end
LFGBrowse_DoSearch = nativeWrite
LFGBrowseCategoryButton_OnClick = nativeWrite
LFGBrowseFrame.SearchActiveEntry = nativeWrite
LFGBrowseFrame.CategoryDropdown.SetValue = nativeWrite
LFGBrowseFrame.ActivityDropdown.ValueReset = nativeWrite
LFGBrowseFrame.ActivityDropdown.ValueToggleSelected = nativeWrite
local lastCategory, lastActivities
C_LFGList.Search = function(category, _, _, _, _, _, activities)
    lastCategory, lastActivities = category, activities
    searchCalls = searchCalls + 1
end
LFGUtil_GetFilteredActivities = function() return {7, 8} end
local function completeSearch()
    Oak.OnEvent(nil, "LFG_LIST_SEARCH_RESULTS_RECEIVED")
    timerCallback()
end
Oak.notice = "old"
Oak.Search()
check(searchCalls == 3 and Oak.retryPending and not LFGBrowseFrame.searching,
    "idle refresh submits directly without writing native searching flag")
check(Oak.notice == nil and Oak.searchFailed == false, "new search clears notice and prior failure")
completeSearch()
Oak.SelectCategory(3)
check(lastCategory == 3 and #lastActivities == 2 and #Oak.GetActivities() == 0,
    "category selection searches all available activities")
check(LFGBrowseFrame.CategoryDropdown:GetValue() == 2
    and LFGBrowseFrame.ActivityDropdown.selectedValues[1] == 7, "native dropdowns stay unchanged")
completeSearch()
Oak.SelectActivity(8)
check(#lastActivities == 1 and lastActivities[1] == 8, "activity selection searches chosen activity")
Oak.SelectActivity(7)
check(#Oak.GetActivities() == 1, "pending search locks activity selection")
completeSearch()
Oak.SelectActivity(8)
check(#Oak.GetActivities() == 0 and #lastActivities == 2, "last activity toggles back to all")
completeSearch()
C_LFGList.GetActiveEntryInfo = function() return {activityIDs = {7, 8, 9}} end
C_LFGList.GetActivityInfoTable = function(id) return {categoryID = id == 9 and 4 or 3} end
Oak.SearchActiveEntry()
check(lastCategory == 3 and #lastActivities == 2, "own listing searches its first category")
check(LFGBrowseFrame.ActivityDropdown.selectedValues[1] == 7
    and #LFGBrowseFrame.ActivityDropdown.selectedValues == 1, "own listing does not modify native activities")
completeSearch()
check(Oak.char.category == 3 and #Oak.char.activities == 2, "last search is saved for this character")
-- GearScore (Forever)
local scored = { { id = 1, name = "Ann Oak" }, { id = 2, name = "Bob-Elm" }, { id = 3, name = "Cy Ash" }, { id = 4, name = "Dee Fir" } }
Oak.AddGearScores(scored)
check(not Oak.HasGearScore() and scored[1].gearScore == nil, "nothing is read without the addon")
local gearLoaded = false
C_AddOns = { IsAddOnLoaded = function(name) return gearLoaded and name == "Gearscore_Forever" end }
GearscoreForeverDB = { players = {
    a = { s = 700, i = 55, n = "Ann Oak", t = 20 }, a2 = { s = 400, i = 40, n = "Ann Oak", t = 10 },
    b = { s = 900, i = 60, n = "Bob Elm", t = time() - 7200, h = 1 }, c = { s = "bad", n = "Cy Ash" }, d = "bad",
} }
Oak.AddGearScores(scored)
check(scored[1].gearScore == nil, "leftover data is ignored while the addon is off")
gearLoaded = true
Oak.AddGearScores(scored)
check(scored[1].gearScore == 700 and scored[2].gearScore == 900 and scored[3].gearScore == nil, "scores match both name forms, newest wins, bad data is skipped")
local function Order() local text = ""; for _, r in ipairs(scored) do text = text .. r.id end; return text end
Oak.Sort(scored, "gearScore", true)
check(Order() == "2134", "highest score first, unknown last")
Oak.Sort(scored, "gearScore", false)
check(Order() == "1234", "lowest score first, unknown still last")
check(Oak.GearScoreText(Oak.GetGearScore("Bob-Elm")) == "GS 900, item level 60 (shared, 2h ago)", "score shows where it came from")
GearscoreForeverDB = { players = "bad" }
Oak.AddGearScores(scored)
check(Oak.HasGearScore() and scored[1].gearScore == nil, "unexpected data gives no scores")
-- Ratings
Oak.frame = nil
local now, names, timers, opened = 20000, {}, {}, nil
time = function() return now end
RAID_CLASS_COLORS = {}
local inside, grouped, ghost, near = false, false, false, true
IsInInstance = function() return inside, inside and "party" or "none" end
IsInGroup = function() return grouped end
GetInstanceInfo = function() return "Stockade" end
UnitName = function(unit) local index = tonumber(unit:match("%d")); return names[index][1], names[index][2] end
UnitIsVisible = function() return near end
UnitIsDeadOrGhost = function() return ghost end
C_Timer.After = function(_, callback) timers[#timers + 1] = callback end
local function Due() local due = timers; timers = {}; for _, callback in ipairs(due) do callback() end end
local watcher
CreateFrame = (function(create) return function() watcher = create(); return watcher end end)(CreateFrame)
Oak.StartRatings()
Oak.OpenRate = function(people, place) if place then Oak.MarkAsked(people) end; opened = { people = people, place = place } end
check(Oak.db.askAfterDungeon, "asking after a dungeon is on by default")
check(Oak.PlayerName("Ann Oak") == "Ann Oak" and Oak.PlayerName("Ann-Oak") == "Ann Oak" and Oak.PlayerName("Ann Oak-Realm") == "Ann Oak"
    and Oak.PlayerName("Ann") == "Ann" and Oak.PlayerName("Retrieving") == nil and Oak.PlayerName(nil) == nil, "every name form gives one name")
RegionalUniqueNamesEnabled = function() return false end
GetNormalizedRealmName = function() return "Home" end
check(Oak.PlayerName("Ann") == "Ann-Home" and Oak.PlayerName("Ann-Away") == "Ann-Away", "realms keep namesakes apart where names are not unique")
RegionalUniqueNamesEnabled = nil
Oak.Rate({ name = "Ann Oak" }, 1)
check(Oak.GetScore("ann-oak") == 1, "a rating is found under another form of the name")
Oak.SetRatingNote({ name = "Ann Oak" }, "Great tank")
Oak.Rate({ name = "Ann Oak" }, 1)
check(Oak.GetScore("Ann Oak") == nil and Oak.GetRating("Ann Oak").note == "Great tank", "the same thumb again takes it back and keeps the note")
Oak.SetRatingNote({ name = "Ann Oak" }, "")
check(next(Oak.db.ratings) == nil, "an empty rating is removed")
Oak.Rate({ name = "Ann Oak" }, 1); Oak.Rate({ name = "Bob Elm" }, -1)
local rated = { { id = 1, name = "Bob Elm" }, { id = 2, name = "Cy Ash" }, { id = 3, name = "Ann Oak" }, { id = 4, name = "Dee Fir" }, { id = 5, name = "Ann Oak", hasSelf = true } }
Oak.AddRatings(rated)
check(rated[5].score == nil, "own listing is not rated")
Oak.Sort(rated, "rating", true)
check(rated[1].hasSelf and rated[2].name == "Ann Oak" and rated[3].name == "Cy Ash" and rated[4].name == "Dee Fir" and rated[5].name == "Bob Elm",
    "thumbs up first, thumbs down last")
local hide = { kind = "All", text = "", hideDown = true }
for _, r in ipairs(rated) do r.kind = "Player" end
check(not Oak.Matches(rated[5], hide) and Oak.Matches(rated[4], hide) and Oak.Matches(rated[1], hide), "thumbs down can be hidden")
-- Dungeon runs
local function Event(name, ...) watcher:callback(name, ...) end
names, partyMembers = { { "Ann", "Oak" }, { "Cy", "Ash" }, { "Eve Yew" } }, 3
grouped, inside, near = true, true, false
Event("PLAYER_ENTERING_WORLD")
check(next(Oak.char.run.members) == nil, "someone who never arrived is not listed")
near = true
Event("PLAYER_REGEN_DISABLED")
inside, now = false, now + 60
Event("PLAYER_ENTERING_WORLD"); Due()
check(not opened and Oak.char.run == nil, "a short visit without a boss does not ask")
inside = true
Event("PLAYER_ENTERING_WORLD"); Event("ENCOUNTER_END", 1, "Boss", 1, 5, 0)
check(Oak.char.run.bosses == 0, "a wipe is not a kill")
Event("ENCOUNTER_END", 1, "Boss", 1, 5, 1)
inside, ghost = false, true
Event("PLAYER_ENTERING_WORLD"); Due()
check(not opened and Oak.char.run, "running back after dying does not ask")
inside, ghost = true, false
Event("PLAYER_ENTERING_WORLD")
inside = false
Event("PLAYER_ENTERING_WORLD")
inside = true
Due()
check(not opened, "stepping out and back in does not ask")
inside, combat = false, true
Event("PLAYER_ENTERING_WORLD"); Due()
check(not opened and watcher.events.PLAYER_REGEN_ENABLED, "nothing opens in combat")
combat = false
Event("PLAYER_REGEN_ENABLED")
check(opened.place == "Stockade" and #opened.people == 3 and opened.people[1].name == "Cy Ash" and opened.people[2].name == "Eve Yew" and opened.people[3].name == "Ann Oak", "the group is asked about after combat")
opened, inside = nil, true
Event("PLAYER_ENTERING_WORLD"); Event("ENCOUNTER_END", 1, "Boss", 1, 5, 1)
grouped = false
Event("GROUP_ROSTER_UPDATE")
check(not opened and not Oak.char.run, "the same people are not asked about twice in a row")
now, grouped = now + 8000, true
Event("PLAYER_ENTERING_WORLD"); Event("ENCOUNTER_END", 1, "Boss", 1, 5, 1)
Oak.db.askAfterDungeon, grouped = false, false
Event("GROUP_ROSTER_UPDATE")
check(not opened, "asking can be turned off")
Oak.db.askAfterDungeon, grouped, opened = true, true, nil
now = now + 8000
Event("PLAYER_ENTERING_WORLD"); now = now + 240; Event("PLAYER_REGEN_DISABLED"); now, inside = now + 130, false
Event("PLAYER_ENTERING_WORLD"); Due()
check(opened, "a run without a boss is timed to when you leave")
opened, grouped = nil, false
Oak.char.run = { place = "Stockade", started = 0, seen = 100, bosses = 3, members = {} }
Oak.db.askAfterDungeon = true
Event("PLAYER_ENTERING_WORLD")
check(not opened and not Oak.char.run, "an old run is dropped at login")
GetClassInfo = function() return "Druid", "DRUID" end
C_RecentAllies = { GetRecentAllies = function() return {
    { characterData = { fullName = "Cy Ash", classID = 11 }, interactionData = { interactions = {
        { timestamp = 5, description = "Traded" }, { timestamp = now + 5, description = "Grouped Together", contextData = { locationName = "Ashenvale" } } } } },
    { characterData = { fullName = "Zed Oak", classID = 11 }, interactionData = { interactions = {} } } } end }
local recent = Oak.GetRecentPlayers()
check(#recent == 4 and recent[1].name == "Cy Ash" and recent[1].how == "Grouped Together" and recent[1].class == "DRUID" and recent[4].name == "Zed Oak",
    "recent allies and dungeon groups share one list, newest first")
Oak.RateCommand("fay-ivy")
check(opened.people[1].name == "fay ivy", "one person can be rated by name")
print(string.format("PASS: %d Forever model, action, and lifecycle checks", checks))

