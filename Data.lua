local _, Oak = ...

Oak.roles = { "TANK", "HEALER", "DAMAGER" }
Oak.roleKeys = { TANK = "tank", HEALER = "healer", DAMAGER = "dps" }
Oak.roleAtlases = {
    TANK = "groupfinder-icon-role-micro-tank",
    HEALER = "groupfinder-icon-role-micro-heal",
    DAMAGER = "groupfinder-icon-role-micro-dps",
}
Oak.roleTextures = {
    TANK = "Interface\\AddOns\\OakLFGSorterForever\\Media\\Icon-NeedTank.tga",
    HEALER = "Interface\\AddOns\\OakLFGSorterForever\\Media\\Icon-NeedHealer.tga",
    DAMAGER = "Interface\\AddOns\\OakLFGSorterForever\\Media\\Icon-NeedDamager.tga",
}
Oak.playstyles = { 1, 2, 3, 4 } -- Enum.LFGEntryGeneralPlaystyle, without None
Oak.classArmor = { WARRIOR="Plate", PALADIN="Plate", HUNTER="Mail", SHAMAN="Mail", ROGUE="Leather", DRUID="Leather", PRIEST="Cloth", MAGE="Cloth", WARLOCK="Cloth" }

local function GetPlayerArmor(player)
    if not player then return end
    local class, level = player.classFilename, player.level
    if type(level) == "number" and level > 0 and level < 40 then
        if class == "HUNTER" or class == "SHAMAN" then return "Leather" end
        if class == "WARRIOR" or class == "PALADIN" then return "Mail" end
    end
    return Oak.classArmor[class]
end

-- During boss fights and similar, WoW returns listing details as secret values
-- that addon code cannot read. Nothing below may touch them while this is true.
function Oak.ListingsLocked()
    return C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() or false
end

-- Whether a listing has someone you know in it. The game counts them for the whole
-- listing. The leader is also looked up by name in case it leaves the counts empty.
local function GetKnown(info)
    if info.hasSelf then return end
    local name = info.leaderName and Oak.FullName(info.leaderName)
    local friend = (info.numBNetFriends or 0) + (info.numCharFriends or 0) > 0
        or name and C_FriendList and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(name) ~= nil
    local guild = (info.numGuildMates or 0) > 0
        or name and C_GuildInfo and C_GuildInfo.MemberExistsByName and C_GuildInfo.MemberExistsByName(name)
    return friend and guild and "both" or friend and "friend" or guild and "guild" or nil
end

function Oak.ReadResult(id)
    local info = C_LFGList.GetSearchResultInfo(id)
    if not info or info.isDelisted then return end
    local leader = C_LFGList.GetSearchResultLeaderInfo(id)
    local solo = info.numMembers <= 1
    local player = solo and C_LFGList.GetSearchResultPlayerInfo(id, 1) or leader
    local counts = C_LFGList.GetSearchResultMemberCounts(id) or {}
    local activities, activityIDs, maxPlayers = {}, {}, nil
    for _, activityID in ipairs(info.activityIDs or {}) do
        local activity = C_LFGList.GetActivityInfoTable(activityID)
        if activity then
            activities[#activities + 1] = LFGUtil_GetActivityInfoName(activity)
            activityIDs[#activityIDs + 1] = activityID
            maxPlayers = maxPlayers or activity.maxNumPlayers
        end
    end
    local roles = {}
    for _, role in ipairs(Oak.roles) do
        if solo then
            roles[role] = player and player.lfgRoles and player.lfgRoles[Oak.roleKeys[role]] and 1 or 0
        else
            roles[role] = counts[role] or 0
        end
    end
    local style = info.generalPlaystyle and GetGeneralPlaystyleString(info.generalPlaystyle) or ""
    local result = {
        id = id, name = info.leaderName or RETRIEVING_DATA,
        class = player and player.classFilename,
        armor = GetPlayerArmor(player),
        level = player and player.level or 0, -- a group shows its leader's level
        zone = player and player.areaName or "",
        size = info.numMembers, maxPlayers = maxPlayers, kind = solo and "Player" or "Group",
        activity = table.concat(activities, ", "), activityNames = activities, activityIDs = activityIDs,
        note = info.comment or "",
        style = style or "", styleID = info.generalPlaystyle, age = info.age or 0, roles = roles, memberCounts = counts,
        known = GetKnown(info), hasSelf = info.hasSelf, friendly = info.newPlayerFriendly,
    }
    result.searchText = string.lower(table.concat({ result.name, result.activity, result.note, result.style, result.zone }, " "))
    return result
end

-- Whether a group reports an unfilled spot for the role. Missing data is not an opening.
function Oak.NeedsRole(result, role)
    return result.kind == "Group" and result.memberCounts ~= nil
        and (result.memberCounts[role .. "_REMAINING"] or 0) > 0
end

-- One entry per party spot, filled first within each role. Returns nil when the
-- listing is larger than a party, where role totals are shown instead.
function Oak.GetRoleSlots(result)
    local slots = {}
    for _, role in ipairs(Oak.roles) do
        local filled = result.roles[role] or 0
        local open = result.kind == "Group" and result.memberCounts and result.memberCounts[role .. "_REMAINING"] or 0
        open = math.max(0, open)
        if #slots + filled + open > 5 then return end
        for index = 1, filled + open do slots[#slots + 1] = { role = role, filled = index <= filled } end
    end
    return slots
end

-- Forever's two-part names are unique across a region and have no realm, but the game
-- sometimes adds a realm suffix. Dropping it gives one key for a person everywhere.
function Oak.FullName(name) return name:match("^[^-]+") or name end

function Oak.IsHidden(result)
    return not result.hasSelf and Oak.db.hidden[Oak.FullName(result.name)] ~= nil
end

-- Players in your group and the roles they have picked, or nil when you are alone.
local function GetMyGroup()
    if not IsInGroup(LE_PARTY_CATEGORY_HOME) then return end
    local size, raid, roles = GetNumGroupMembers(LE_PARTY_CATEGORY_HOME), IsInRaid(), {}
    for index = 1, size do
        local unit = raid and "raid" .. index or index == size and "player" or "party" .. index
        local role = UnitGroupRolesAssigned(unit)
        if role and role ~= "NONE" then roles[role] = (roles[role] or 0) + 1 end
    end
    return size, roles
end

-- Whether a group has room for your whole group. Role openings only count for parties,
-- because raids don't have fixed role spots. Unknown sizes don't count as room.
function Oak.FitsMyGroup(result, size, roles)
    if result.kind ~= "Group" then return true end
    if not result.maxPlayers or result.maxPlayers - result.size < size then return false end
    if result.maxPlayers <= 5 then
        for role, count in pairs(roles) do
            if (result.memberCounts and result.memberCounts[role .. "_REMAINING"] or 0) < count then return false end
        end
    end
    return true
end

local function InLevelRange(level, low, high)
    if not low and not high then return true end
    if low and high and low > high then low, high = high, low end
    return level > 0 and level >= (low or 1) and level <= (high or level)
end

function Oak.Matches(result, filters)
    if not result.hasSelf then
        if Oak.IsHidden(result) then return false end
        if not InLevelRange(result.level, filters.minLevel, filters.maxLevel) then return false end
        if filters.styles and next(filters.styles) and not filters.styles[result.styleID] then return false end
        if filters.fits then
            local size, roles = GetMyGroup()
            if size and not Oak.FitsMyGroup(result, size, roles) then return false end
        end
        if filters.kind ~= "All" and filters.kind ~= result.kind then return false end
        if filters.kind == "Player" then
            if filters.playerRoles and next(filters.playerRoles) then
                local matchesRole = false
                for role in pairs(filters.playerRoles) do
                    if (result.roles[role] or 0) > 0 then
                        matchesRole = true
                        break
                    end
                end
                if not matchesRole then return false end
            end
        else
            -- "I can play": any selected role with an opening. "Group already has": every selected role.
            if filters.openRoles and next(filters.openRoles) then
                local hasOpening = false
                for role in pairs(filters.openRoles) do
                    if Oak.NeedsRole(result, role) then
                        hasOpening = true
                        break
                    end
                end
                if not hasOpening then return false end
            end
            for role in pairs(filters.roles or {}) do
                if result.kind ~= "Group" or (result.roles[role] or 0) == 0 then return false end
            end
        end
        if filters.classes and next(filters.classes) and not filters.classes[result.class] then return false end
        if filters.armor and next(filters.armor) and not filters.armor[result.armor] then return false end
        if filters.friendly and not result.friendly then return false end
        if filters.hideDown and result.score == -1 then return false end
        if filters.zone and (not result.zone or result.zone == "" or result.zone ~= filters.zone) then return false end
        if filters.myZone and (not result.zone or result.zone == "" or result.zone ~= GetRealZoneText()) then return false end
        if filters.text ~= "" and not result.searchText:find(string.lower(filters.text), 1, true) then return false end
    end
    return true
end

function Oak.Sort(results, key, descending)
    table.sort(results, function(a, b)
        if a.hasSelf ~= b.hasSelf then return a.hasSelf end
        local av, bv = a[key], b[key]
        -- Unknown values go last in either direction.
        if (av == nil) ~= (bv == nil) then return av ~= nil end
        if type(av) == "string" then av, bv = string.lower(av), string.lower(bv) end
        if av == bv then return a.id < b.id end
        if descending then return av > bv end
        return av < bv
    end)
end

function Oak.GetActionInfo(id)
    if not id or Oak.ListingsLocked() then return end
    local info = C_LFGList.GetSearchResultInfo(id)
    if not info or info.isDelisted or info.hasSelf or not info.leaderName then return end
    return info
end

function Oak.GetInviteAction(id)
    if InCombatLockdown() or not Oak.GetActionInfo(id) or IsInRaid() and GetNumGroupMembers() >= 40
        or not IsInRaid() and GetNumSubgroupMembers() >= 4 then return end
    local _, action = LFGBrowseUtil_GetInviteActionForResult(id)
    return action
end

-- Shortens without splitting a multi-byte character.
function Oak.CutText(text, bytes)
    if #text <= bytes then return text end
    while bytes > 0 and text:byte(bytes + 1) >= 128 and text:byte(bytes + 1) < 192 do bytes = bytes - 1 end
    return text:sub(1, bytes)
end

local roleWords = { TANK = "tank", HEALER = "healer", DAMAGER = "DPS" }

-- For a group, the roles you can play that it still needs. For a player, the roles you want from them.
local function WhisperRoles(result)
    local group = result.kind == "Group"
    local picked = group and Oak.filters.openRoles or Oak.filters.playerRoles or {}
    if group and not next(picked) then picked = Oak.GetMyRoles() end
    local words, fallback = {}, {}
    for _, role in ipairs(Oak.roles) do
        local fits = group and Oak.NeedsRole(result, role) or not group and (result.roles[role] or 0) > 0
        if fits and picked[role] then words[#words + 1] = roleWords[role] end
        if group and picked[role] or not group and fits then fallback[#fallback + 1] = roleWords[role] end
    end
    return table.concat(#words > 0 and words or fallback, "/")
end

-- An activity you picked that the listing also has, or the listing's first one.
local function WhisperActivity(result)
    for _, wanted in ipairs(Oak.GetActivities()) do
        for index, id in ipairs(result.activityIDs) do
            if id == wanted then return result.activityNames[index] end
        end
    end
    return result.activityNames[1] or ""
end

function Oak.FillWhisper(template, result)
    if template:find("{", 1, true) then
        local values = {
            role = WhisperRoles(result), activity = WhisperActivity(result),
            level = tostring(UnitLevel("player")), class = (UnitClass("player")),
            name = Oak.ShortName(result.name),
        }
        template = template:gsub("{(%a+)}", function(key) return values[key:lower()] end):gsub("  +", " ")
    end
    return Oak.CutText(template, 255)
end

function Oak.ShortName(name) return name:match("^[^-]+") or name end

-- People you whispered or invited, so the list can mark them for a while.
local CONTACT_SECONDS = 2 * 60 * 60
-- Drops your own realm from a name and keeps others, so namesakes stay apart.
function Oak.ContactKey(name) return Ambiguate and Ambiguate(name, "none") or name end

function Oak.MarkContact(name, how)
    Oak.char.contacts[Oak.ContactKey(name)] = { how = how, at = time() }
end

function Oak.GetContact(name)
    local contact = Oak.char.contacts[Oak.ContactKey(name)]
    if contact and time() - contact.at < CONTACT_SECONDS then return contact end
end

function Oak.PruneContacts()
    for name, contact in pairs(Oak.char.contacts) do
        if time() - contact.at >= CONTACT_SECONDS then Oak.char.contacts[name] = nil end
    end
end

-- Returns true when a message was sent rather than drafted.
function Oak.Whisper(id)
    local info = Oak.GetActionInfo(id)
    if info then
        local message = Oak.db.whispers[info.numMembers <= 1 and "Player" or "Group"]
        if message ~= "" then
            message = Oak.FillWhisper(message, Oak.ReadResult(id))
            if C_ChatInfo and C_ChatInfo.SendChatMessage then
                C_ChatInfo.SendChatMessage(message, "WHISPER", nil, info.leaderName)
            elseif SendChatMessage then
                SendChatMessage(message, "WHISPER", nil, info.leaderName)
            elseif ChatFrame_OpenChat then
                ChatFrame_OpenChat("/w " .. info.leaderName .. " " .. message)
            else
                ChatFrameUtil.SendTell(info.leaderName, message)
                return
            end
            return not not (C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage)
        else
            ChatFrameUtil.SendTell(info.leaderName)
        end
    end
end

function Oak.Invite(id)
    local action = Oak.GetInviteAction(id)
    if action then
        action()
        return true
    end
end
