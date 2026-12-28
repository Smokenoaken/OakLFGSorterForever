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

function Oak.ReadResult(id)
    local info = C_LFGList.GetSearchResultInfo(id)
    if not info or info.isDelisted then return end
    local leader = C_LFGList.GetSearchResultLeaderInfo(id)
    local solo = info.numMembers <= 1
    local player = solo and C_LFGList.GetSearchResultPlayerInfo(id, 1) or leader
    local counts = C_LFGList.GetSearchResultMemberCounts(id) or {}
    local activities, maxPlayers = {}, nil
    for _, activityID in ipairs(info.activityIDs or {}) do
        local activity = C_LFGList.GetActivityInfoTable(activityID)
        if activity then
            activities[#activities + 1] = LFGUtil_GetActivityInfoName(activity)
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
        level = solo and player and player.level or 0,
        zone = player and player.areaName or "",
        size = info.numMembers, maxPlayers = maxPlayers, kind = solo and "Player" or "Group",
        activity = table.concat(activities, ", "), note = info.comment or "",
        style = style or "", age = info.age or 0, roles = roles, memberCounts = counts,
        hasSelf = info.hasSelf, friendly = info.newPlayerFriendly,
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

function Oak.Matches(result, filters)
    if not result.hasSelf then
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

-- Returns true when a message was sent rather than drafted.
function Oak.Whisper(id)
    local info = Oak.GetActionInfo(id)
    if info then
        if Oak.db and Oak.db.customWhisper ~= "" then
            if C_ChatInfo and C_ChatInfo.SendChatMessage then
                C_ChatInfo.SendChatMessage(Oak.db.customWhisper, "WHISPER", nil, info.leaderName)
            elseif SendChatMessage then
                SendChatMessage(Oak.db.customWhisper, "WHISPER", nil, info.leaderName)
            elseif ChatFrame_OpenChat then
                ChatFrame_OpenChat("/w " .. info.leaderName .. " " .. Oak.db.customWhisper)
            else
                ChatFrameUtil.SendTell(info.leaderName, Oak.db.customWhisper)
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
