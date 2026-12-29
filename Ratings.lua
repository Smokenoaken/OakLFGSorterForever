local _, Oak = ...

-- Private ratings. They are saved on this computer and never sent anywhere. Scores from the
-- ForeverRatings addon are only read, and only when it is installed.
local UP, DOWN = 1, -1
local ROWS, ROW_HEIGHT, MARGIN, WIDTH = 7, 46, 14, 304
local PARTY = 4
local MIN_RUN, STALE_RUN, LEAVE_DELAY, ASK_AGAIN, MET_LIMIT = 300, 1800, 20, 7200, 60
local MEDIA = "Interface\\AddOns\\OakLFGSorterForever\\Media\\"
local colors = { [UP] = { 0.38, 0.83, 0.50 }, [DOWN] = { 1, 0.45, 0.40 } }
local words = { [UP] = "Thumbs up", [DOWN] = "Thumbs down" }
Oak.ratingIcons = { [UP] = "ThumbUp", [DOWN] = "ThumbDown" }
Oak.ratingColors = colors

-- WoW hides some values from addons in certain fights. Those are treated as missing.
local function Plain(value)
    if issecretvalue and issecretvalue(value) then return end
    return value
end

local function Regional()
    return not RegionalUniqueNamesEnabled or RegionalUniqueNamesEnabled()
end

-- Forever names are "First Last" with no realm. Depending on the source they can also arrive as
-- "First-Last", or with a realm added to the end.
function Oak.PlayerName(name)
    name = Plain(name)
    if type(name) ~= "string" or name == "" or name == RETRIEVING_DATA or name == UNKNOWNOBJECT then return end
    if not Regional() then
        if name:find("-", 1, true) then return name end
        local realm = GetNormalizedRealmName and GetNormalizedRealmName()
        return realm and realm ~= "" and name .. "-" .. realm or name
    end
    if name:find(" ", 1, true) then return name:match("^([^%-]+)%-") or name end
    return (name:gsub("%-", " ", 1))
end

local function UnitPlayerName(unit)
    local first, second = (UnitNameUnmodified or UnitName)(unit)
    first, second = Plain(first), Plain(second)
    if not first then return end
    return Oak.PlayerName(second and second ~= "" and first .. "-" .. second or first)
end

local function Key(name)
    name = Oak.PlayerName(name)
    return name and name:lower()
end

function Oak.GetRating(name)
    local key = Key(name)
    return key and Oak.db.ratings[key]
end

function Oak.GetScore(name)
    local rating = Oak.GetRating(name)
    return rating and rating.score
end

-- Keeps an entry only while it has a thumb or a note.
local function Save(person, score, note)
    local key = Key(person.name)
    if not key then return end
    local saved = Oak.db.ratings[key] or {}
    if not score and note == "" then
        Oak.db.ratings[key] = nil
        return
    end
    saved.name, saved.score, saved.note, saved.at = Oak.PlayerName(person.name), score, note, time()
    saved.class, saved.place = person.class or saved.class, person.place or saved.place
    Oak.db.ratings[key] = saved
end

function Oak.RatingsChanged()
    if Oak.frame and Oak.frame:IsShown() then Oak.Refilter(false) end
    Oak.RenderRate()
end

-- Choosing the thumb someone already has takes it back.
function Oak.Rate(person, score)
    local saved = Oak.GetRating(person.name)
    Save(person, (not saved or saved.score ~= score) and score or nil, saved and saved.note or "")
    Oak.RatingsChanged()
end

function Oak.SetRatingNote(person, note)
    Save(person, Oak.GetScore(person.name), note)
end

-- Average stars and number of votes from ForeverRatings, or nil.
function Oak.GetCommunityScore(name)
    local addon = ForeverRatings
    if type(addon) ~= "table" or not addon.db or not addon.Normalize or not addon.Summary then return end
    name = Oak.PlayerName(name)
    if not name then return end
    local ok, average, votes = pcall(function()
        local key = addon:Normalize(name)
        local summary = key and addon:Summary(key)
        if summary then return summary.avg, summary.n end
    end)
    if ok and type(average) == "number" then return average, tonumber(votes) or 0 end
end

-- Your own thumb always outranks the ForeverRatings score, which orders everyone else.
function Oak.AddRatings(results)
    for _, result in ipairs(results) do
        result.score, result.stars = nil, nil
        if not result.hasSelf then
            result.score, result.stars = Oak.GetScore(result.name), Oak.GetCommunityScore(result.name)
        end
        result.rating = (result.score or 0) * 10 + (result.stars and result.stars - 3 or 0)
    end
end

function Oak.ThumbText(score, size)
    local color = colors[score]
    return string.format("|T%sIcon-%s.tga:%d:%d:0:0:64:64:0:64:0:64:%d:%d:%d|t", MEDIA, Oak.ratingIcons[score],
        size, size, color[1] * 255, color[2] * 255, color[3] * 255)
end

function Oak.StarText(stars)
    return string.format("|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:10:10|t %.1f", stars)
end

function Oak.AddRatingTooltip(name, prefix)
    local rating = Oak.GetRating(name)
    if rating then
        local color = colors[rating.score] or { 0.8, 0.8, 0.8 }
        if rating.score then GameTooltip:AddLine(prefix .. "You gave a " .. words[rating.score]:lower(), color[1], color[2], color[3]) end
        if rating.note ~= "" then GameTooltip:AddLine("Your note: " .. rating.note, 1, 1, 1, true) end
    end
    local stars, votes = Oak.GetCommunityScore(name)
    if stars then
        GameTooltip:AddLine(string.format("%sForeverRatings: %.1f of 5 (%d vote%s)", prefix, stars, votes, votes == 1 and "" or "s"), 1, 0.82, 0.2)
    end
end

function Oak.AddRatingMenu(menu, result)
    local person = { name = result.name, class = result.class }
    for _, score in ipairs({ UP, DOWN }) do
        menu:CreateCheckbox(words[score], function() return Oak.GetScore(person.name) == score end,
            function() Oak.Rate(person, score) end)
    end
    menu:CreateButton("Add a note", function() Oak.OpenRate({ person }) end)
end

-- Recent players: the game's own recent allies, plus dungeon groups Oak saw.
local function ClassFile(id)
    if not GetClassInfo or not id then return end
    local _, file = GetClassInfo(id)
    return file
end

local function Remember(person, at)
    local key = Key(person.name)
    if not key then return end
    Oak.db.met[key] = { name = person.name, class = person.class, place = person.place, at = at }
end

local function PruneMet()
    local keys = {}
    for key in pairs(Oak.db.met) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return Oak.db.met[a].at > Oak.db.met[b].at end)
    for index = MET_LIMIT + 1, #keys do Oak.db.met[keys[index]] = nil end
end

function Oak.GetRecentPlayers()
    local list, byKey = {}, {}
    local function Add(person)
        local key = Key(person.name)
        if not key then return end
        local other = byKey[key]
        if other then
            other.class, other.place = other.class or person.class, other.place or person.place
            if person.at > other.at then other.at, other.how, other.place = person.at, person.how, person.place or other.place end
            return
        end
        person.name = Oak.PlayerName(person.name)
        byKey[key], list[#list + 1] = person, person
    end
    local allies = C_RecentAllies and C_RecentAllies.GetRecentAllies and C_RecentAllies.GetRecentAllies()
    for _, ally in ipairs(allies or {}) do
        local character, latest = ally.characterData, nil
        for _, interaction in ipairs(ally.interactionData and ally.interactionData.interactions or {}) do
            if not latest or interaction.timestamp > latest.timestamp then latest = interaction end
        end
        if character then
            Add({ name = character.fullName or character.name, class = ClassFile(character.classID), at = latest and latest.timestamp or 0,
                how = latest and latest.description, place = latest and latest.contextData and latest.contextData.locationName })
        end
    end
    for _, met in pairs(Oak.db.met) do Add({ name = met.name, class = met.class, place = met.place, at = met.at, how = "Dungeon group" }) end
    table.sort(list, function(a, b) if a.at ~= b.at then return a.at > b.at end return a.name < b.name end)
    return list
end

local function RatedPlayers()
    local list = {}
    for _, saved in pairs(Oak.db.ratings) do
        list[#list + 1] = { name = saved.name, class = saved.class, place = saved.place, at = saved.at, how = "Rated" }
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

local function Ago(at)
    local age = math.max(0, time() - at)
    if age < 3600 then return math.floor(age / 60) .. "m ago" end
    if age < 86400 then return math.floor(age / 3600) .. "h ago" end
    return math.floor(age / 86400) .. "d ago"
end

local function Describe(person)
    local parts = {}
    for _, part in ipairs({ person.place or "", person.how or "", person.at and person.at > 0 and Ago(person.at) or "" }) do
        if part ~= "" then parts[#parts + 1] = part end
    end
    return table.concat(parts, ", ")
end

-- The two thumbs beside a name, shared by the panel and the rating window.
local function Thumbs(row)
    row.thumbs = {}
    for index, score in ipairs({ UP, DOWN }) do
        local button = Oak.Button(row, nil, 30, function() if row.person then Oak.Rate(row.person, score) end end,
            { height = 28, icon = Oak.ratingIcons[score], iconSize = 16 })
        button:SetPoint("TOPRIGHT", index == 1 and -34 or 0, -4)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(score == UP and "Happy to group again" or "Rather not group again")
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.thumbs[score] = button
    end
end

local function RenderPerson(row, person)
    row.person = person
    row:SetShown(person ~= nil)
    if not person then return end
    row.name:SetText(person.name)
    local color = person.class and RAID_CLASS_COLORS[person.class]
    if color then row.name:SetTextColor(color.r, color.g, color.b) else row.name:SetTextColor(Oak.Color("text")) end
    local current = Oak.GetScore(person.name)
    for score, button in pairs(row.thumbs) do
        local active = current == score
        Oak.SetActive(button, active)
        if active then button.icon:SetVertexColor(unpack(colors[score])) else button.icon:SetVertexColor(Oak.Color("dim")) end
    end
end

-- The Ratings panel beside the list.
function Oak.BuildRatings(frame)
    local drawer = Oak.Drawer(frame, "Player ratings")
    drawer.name, drawer.mode, drawer.offset, drawer.checks, drawer.tabs, drawer.rows = "ratings", "recent", 0, {}, {}, {}
    for index, mode in ipairs({ "recent", "rated" }) do
        local tab = Oak.Button(drawer, mode == "recent" and "Recent players" or "Rated", 136, function()
            drawer.mode, drawer.offset = mode, 0
            Oak.RenderRatings()
        end, { style = "tab", height = 24, size = 12 })
        tab:SetPoint("TOPLEFT", MARGIN + (index - 1) * 140, -44)
        drawer.tabs[mode] = tab
    end
    for index = 1, ROWS do
        local row = CreateFrame("Button", nil, drawer)
        row:SetSize(WIDTH - MARGIN * 2, ROW_HEIGHT - 4)
        row:SetPoint("TOPLEFT", MARGIN, -76 - (index - 1) * ROW_HEIGHT)
        row.name = Oak.Text(row, 14)
        row.name:SetPoint("TOPLEFT", 0, -4)
        row.name:SetWidth(206)
        row.detail = Oak.Text(row, 11, "dim")
        row.detail:SetPoint("TOPLEFT", 0, -23)
        row.detail:SetWidth(206)
        Thumbs(row)
        row:SetScript("OnClick", function(self) if self.person then Oak.OpenRate({ self.person }) end end)
        row:SetScript("OnEnter", function(self)
            if not self.person then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.person.name)
            Oak.AddRatingTooltip(self.person.name, "")
            GameTooltip:AddLine("Click to add a note", 0.7, 0.7, 0.7)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        drawer.rows[index] = row
    end
    drawer.empty = Oak.Text(drawer, 13, "body")
    drawer.empty:SetPoint("TOPLEFT", MARGIN, -84)
    drawer.empty:SetWidth(WIDTH - MARGIN * 2)
    drawer.empty:SetWordWrap(true)
    drawer.count = Oak.Text(drawer, 11, "dim")
    drawer.count:SetPoint("TOPLEFT", MARGIN, -400)
    drawer:SetScript("OnMouseWheel", function(_, delta)
        drawer.offset = drawer.offset - delta * 3
        Oak.RenderRatings()
    end)
    local function Add(key, label, y, get, toggle)
        local check = Oak.Check(drawer, label, WIDTH - MARGIN * 2, get, toggle)
        check:SetPoint("TOPLEFT", MARGIN, y)
        drawer.checks[key] = check
    end
    Add("best", "Best rated first", -420, function() return Oak.sortKey == "rating" end, function()
        if Oak.sortKey == "rating" then Oak.sortKey, Oak.descending = "age", false
        else Oak.sortKey, Oak.descending = "rating", true end
        Oak.Refilter()
    end)
    Add("hide", "Hide people I gave a thumbs down", -446, function() return Oak.filters.hideDown end, function()
        Oak.filters.hideDown = not Oak.filters.hideDown or nil
        Oak.Refilter()
    end)
    Add("ask", "Ask me after a dungeon", -472, function() return Oak.db.askAfterDungeon end, function()
        Oak.db.askAfterDungeon = not Oak.db.askAfterDungeon
    end)
    return drawer
end

-- Opened by a click, which the game may need before it loads recent allies.
function Oak.ToggleRatings()
    local allies = C_RecentAllies
    if allies and allies.IsRecentAllyDataReady and allies.TryRequestRecentAlliesData and not InCombatLockdown()
        and (not allies.IsSystemEnabled or allies.IsSystemEnabled()) and not allies.IsRecentAllyDataReady() then
        allies.TryRequestRecentAlliesData()
    end
    Oak.ToggleDrawer("ratings")
end

function Oak.RenderRatings()
    local drawer = Oak.frame and Oak.frame.drawers.ratings
    if not drawer or not drawer:IsShown() then return end
    local people = drawer.mode == "recent" and Oak.GetRecentPlayers() or RatedPlayers()
    drawer.offset = math.max(0, math.min(drawer.offset, #people - ROWS))
    for index, row in ipairs(drawer.rows) do
        local person = people[drawer.offset + index]
        RenderPerson(row, person)
        if person then
            local rating = Oak.GetRating(person.name)
            row.detail:SetText(rating and rating.note ~= "" and rating.note or Describe(person))
        end
    end
    for mode, tab in pairs(drawer.tabs) do Oak.SetActive(tab, drawer.mode == mode) end
    drawer.empty:SetShown(#people == 0)
    drawer.empty:SetText(drawer.mode == "recent" and "People you group with show up here."
        or "Nobody yet. Rate people from Recent players, or right-click them in the list.")
    drawer.count:SetText(#people > ROWS and string.format("%d-%d of %d. Scroll for more.", drawer.offset + 1, drawer.offset + ROWS, #people)
        or "Only you can see these.")
    for _, check in pairs(drawer.checks) do check:Refresh() end
end

-- A small window for a dungeon group, or for one person and a note.
local function BuildRate()
    Oak.ApplyLook()
    local window = CreateFrame("Frame", "OakLFGSorterForeverRate", UIParent, "BackdropTemplate")
    Oak.rateWindow = window
    window:Hide()
    window:SetPoint("CENTER", 0, 80)
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function(self) self:StartMoving() end)
    window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    Oak.Box(window, "panel")
    tinsert(UISpecialFrames, "OakLFGSorterForeverRate")
    window.title = Oak.Text(window, 15, "text")
    window.title:SetPoint("TOPLEFT", MARGIN, -13)
    window.detail = Oak.Text(window, 12, "dim")
    window.detail:SetPoint("TOPLEFT", MARGIN, -34)
    window.detail:SetWidth(330)
    local close = Oak.Button(window, nil, 28, function() window:Hide() end, { style = "plain", icon = "Close", iconSize = 13 })
    close:SetPoint("TOPRIGHT", -8, -6)
    window.rows = {}
    for index = 1, PARTY do
        local row = CreateFrame("Frame", nil, window)
        row:SetSize(352, 66)
        row:SetPoint("TOPLEFT", MARGIN, -56 - (index - 1) * 74)
        row.name = Oak.Text(row, 14)
        row.name:SetPoint("TOPLEFT", 0, -10)
        row.name:SetWidth(270)
        Thumbs(row)
        row.note = Oak.Input(row, "Add a note if you like", 100)
        row.note:SetPoint("TOPLEFT", 0, -36)
        row.note:SetPoint("TOPRIGHT", 0, -36)
        row.note:SetScript("OnTextChanged", function(self)
            self.placeholder:SetShown(self:GetText() == "")
            if row.person then Oak.SetRatingNote(row.person, self:GetText()) end
        end)
        window.rows[index] = row
    end
    window.ask = Oak.Check(window, "Ask me after a dungeon", 200, function() return Oak.db.askAfterDungeon end, function()
        Oak.db.askAfterDungeon = not Oak.db.askAfterDungeon
        Oak.RenderRatings()
    end)
    window.ask:SetPoint("BOTTOMLEFT", MARGIN, 16)
    window.done = Oak.Button(window, "Done", 90, function() window:Hide() end, { style = "primary" })
    window.done:SetPoint("BOTTOMRIGHT", -MARGIN, 14)
    window:SetScript("OnHide", function()
        for _, row in ipairs(window.rows) do row.note:ClearFocus() end
        GameTooltip:Hide()
        Oak.RatingsChanged()
    end)
end

function Oak.RenderRate()
    local window = Oak.rateWindow
    if not window or not window:IsShown() then return end
    for index, row in ipairs(window.rows) do RenderPerson(row, window.people[index]) end
    window.ask:Refresh()
end

function Oak.OpenRate(people, place)
    if not people[1] then return end
    if not Oak.rateWindow then BuildRate() end
    local window, count = Oak.rateWindow, math.min(PARTY, #people)
    window.people = people
    window.title:SetText(place and "How was your group?" or "Rate this player")
    window.detail:SetText((place and place .. ". " or "") .. "Only you can see your ratings.")
    window:SetSize(380, 56 + count * 74 + 50)
    window:SetScale(Oak.db.scale)
    window:Show()
    for index, row in ipairs(window.rows) do
        -- Filling the box must not save anything, so the row has no person yet.
        row.person = nil
        local rating = people[index] and Oak.GetRating(people[index].name)
        row.note:SetText(rating and rating.note or "")
    end
    Oak.RenderRate()
end

-- Dungeon groups. A run counts after a boss kill or five minutes, and a groupmate counts once
-- they have been near you inside.
local watcher
local asked, waiting = {}, nil

local function InDungeon()
    local inside, kind = IsInInstance()
    return inside and kind == "party"
end

local function Roster(nearby)
    local people = {}
    for index = 1, IsInRaid() and 0 or GetNumSubgroupMembers() do
        local unit = "party" .. index
        local name = UnitPlayerName(unit)
        if name and (not nearby or Plain(UnitIsVisible(unit))) then
            local _, class = UnitClass(unit)
            people[#people + 1] = { name = name, class = Plain(class) }
        end
    end
    return people
end

local function RunPeople(run)
    local people = {}
    for _, member in pairs(run.members) do people[#people + 1] = { name = member.name, class = member.class, place = run.place } end
    table.sort(people, function(a, b) return a.name < b.name end)
    return people
end

local function Prompt(people, place)
    if InCombatLockdown() then
        waiting = { people, place }
        watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    waiting = nil
    Oak.OpenRate(people, place)
end

local function FinishRun()
    local run = Oak.char.run
    Oak.char.run = nil
    watcher:UnregisterEvent("PLAYER_REGEN_DISABLED")
    if time() - run.seen > STALE_RUN or run.bosses == 0 and run.seen - run.started < MIN_RUN then return end
    local people, unrated = {}, false
    for _, person in ipairs(RunPeople(run)) do
        local key = Key(person.name)
        Remember(person, run.seen)
        if not asked[key] or time() - asked[key] > ASK_AGAIN then
            people[#people + 1] = person
            unrated = unrated or not Oak.GetScore(person.name)
        end
    end
    PruneMet()
    if not Oak.db.askAfterDungeon or not unrated then return end
    for _, person in ipairs(people) do asked[Key(person.name)] = time() end
    Prompt(people, run.place)
end

-- settled: a while has passed since leaving, so it was not a short trip outside.
local function CheckRun(settled)
    local run = Oak.char.run
    if InDungeon() and IsInGroup() and not IsInRaid() then
        local place = Plain((GetInstanceInfo())) or "Dungeon"
        if not run or run.place ~= place or time() - run.seen > STALE_RUN then
            run = { place = place, started = time(), bosses = 0, members = {} }
            Oak.char.run = run
        end
        run.seen = time()
        for _, person in ipairs(Roster(true)) do run.members[Key(person.name)] = person end
        watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    elseif run then
        if not IsInGroup() then FinishRun()
        elseif not settled then C_Timer.After(LEAVE_DELAY, function() CheckRun(true) end)
        -- Someone running back from the graveyard is still doing the dungeon.
        elseif not UnitIsDeadOrGhost("player") then FinishRun() end
    end
end

local function OnEvent(_, event, ...)
    if event == "RECENT_ALLIES_DATA_READY" or event == "RECENT_ALLIES_CACHE_UPDATE" then
        Oak.RenderRatings()
    elseif event == "PLAYER_REGEN_ENABLED" then
        watcher:UnregisterEvent("PLAYER_REGEN_ENABLED")
        if waiting then Prompt(waiting[1], waiting[2]) end
    else
        if event == "ENCOUNTER_END" then
            local success = Plain((select(5, ...)))
            if Oak.char.run and (success == 1 or success == true) then Oak.char.run.bosses = Oak.char.run.bosses + 1 end
        end
        CheckRun()
    end
end

function Oak.StartRatings()
    Oak.db.ratings, Oak.db.met = Oak.db.ratings or {}, Oak.db.met or {}
    if Oak.db.askAfterDungeon == nil then Oak.db.askAfterDungeon = true end
    watcher = CreateFrame("Frame")
    watcher:SetScript("OnEvent", OnEvent)
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "ENCOUNTER_END" }) do watcher:RegisterEvent(event) end
    if C_RecentAllies then
        watcher:RegisterEvent("RECENT_ALLIES_DATA_READY")
        watcher:RegisterEvent("RECENT_ALLIES_CACHE_UPDATE")
    end
end

-- "/sorter rate" opens your dungeon group, and "/sorter rate First Last" opens one person.
function Oak.RateCommand(name)
    local people, place = {}, nil
    if name ~= "" then
        people[1] = { name = Oak.PlayerName(name) }
    elseif Oak.char.run and next(Oak.char.run.members) then
        people, place = RunPeople(Oak.char.run), Oak.char.run.place
    elseif not IsInRaid() then
        people, place = Roster(false), "Your group"
    end
    if people[1] then Oak.OpenRate(people, place)
    else print("|cffe03d02OAK|r: You're not in a party. Try /sorter rate First Last, or open Ratings in the sorter.") end
end
