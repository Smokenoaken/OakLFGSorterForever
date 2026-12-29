local _, Oak = ...

-- Reads the scores GearScore (Forever) has already saved. It has no function other addons can
-- call, so this uses its saved table and never writes to it. Each player there has:
-- s = score, i = item level, n = full name, t = when it was saved, h = 1 if shared by the player.
local ADDON = "Gearscore_Forever"
local byName = {}

local function Book()
    local db = C_AddOns and C_AddOns.IsAddOnLoaded(ADDON) and GearscoreForeverDB
    return type(db) == "table" and type(db.players) == "table" and db.players or nil
end

function Oak.HasGearScore()
    return C_AddOns ~= nil and C_AddOns.IsAddOnLoaded(ADDON) and type(GearscoreForeverDB) == "table"
end

-- The column is off until someone asks for it, because most listings have no saved score.
-- Tooltips show the scores there are either way.
function Oak.GearScoreShown()
    return Oak.db.gearScore == true and Oak.HasGearScore()
end

-- Forever names arrive as "First Last" or "First-Last". GearScore saves the first form.
local function NameKey(name)
    if name:find(" ", 1, true) then return name end
    return (name:gsub("^([^%-]+)%-([^%-]+)$", "%1 %2"))
end

-- Saved scores by player name. The newest wins if a name appears twice.
function Oak.IndexGearScores()
    wipe(byName)
    for _, saved in pairs(Book() or {}) do
        if type(saved) == "table" and type(saved.n) == "string" and type(saved.s) == "number" and saved.s > 0 then
            local other = byName[saved.n]
            if not other or (tonumber(saved.t) or 0) > (tonumber(other.t) or 0) then byName[saved.n] = saved end
        end
    end
end

function Oak.GetGearScore(name)
    return name and byName[NameKey(name)]
end

-- A listing uses the score of its player, or of its leader for a group. Unknown stays nil.
function Oak.AddGearScores(results)
    Oak.IndexGearScores()
    for _, result in ipairs(results) do
        local saved = Oak.GetGearScore(result.name)
        result.gearScore = saved and saved.s or nil
    end
end

-- For example "GS 812, item level 58 (shared, 3d ago)".
function Oak.GearScoreText(saved)
    local text = "GS " .. saved.s
    if type(saved.i) == "number" and saved.i > 0 then text = text .. ", item level " .. saved.i end
    local notes, age = {}, type(saved.t) == "number" and time() - saved.t or 0
    if saved.h == 1 then notes[1] = "shared" end
    if age >= 86400 then notes[#notes + 1] = math.floor(age / 86400) .. "d ago"
    elseif age >= 3600 then notes[#notes + 1] = math.floor(age / 3600) .. "h ago" end
    return #notes > 0 and text .. " (" .. table.concat(notes, ", ") .. ")" or text
end
