local _, Oak = ...
local WIDTH, HEIGHT = 330, 204

-- Each step outlines a part of the window. `kind` switches the list to the tab being
-- explained. The tutorial never searches, whispers, or invites by itself.
local function RolesColumn(outline, frame)
    outline:SetPoint("TOPLEFT", frame.headers.size, "TOPLEFT", -2, 2)
    outline:SetPoint("BOTTOMRIGHT", frame.headers.size, "BOTTOMRIGHT", 2, frame.headers.size:GetHeight() - frame.listing:GetHeight())
end

local function Around(first, last)
    return function(outline, frame)
        first, last = first or last, last or first
        outline:SetPoint("TOPLEFT", first(frame), "TOPLEFT", -4, 4)
        outline:SetPoint("BOTTOMRIGHT", last(frame), "BOTTOMRIGHT", 4, -4)
    end
end

local function Actions(outline, frame)
    outline:SetPoint("TOPLEFT", frame.headers.age, "TOPRIGHT", 0, 2)
    outline:SetPoint("BOTTOMRIGHT", frame.listing, "BOTTOMRIGHT", -8, -2)
end

local lastRole = function(frame) return frame.roleButtons.DAMAGER end
local listButton = Around(function(frame) return frame.list end)

-- Shared steps are left out of the second path when you follow one after the other.
local pickDungeon = {
    shared = true, title = "Choose what to run", x = 74, y = -92,
    text = "Pick a category, then the dungeons or activities you want. Refresh searches again for new listings.",
    outline = Around(function(frame) return frame.category end, function(frame) return frame.activity end),
}
local narrow = {
    shared = true, title = "Narrow the list", x = 440, y = -122,
    text = "Filters has levels, zones, classes, playstyles, and more. Click a column heading to sort by it. Filters and other panels open beside the window. To have them cover the list instead, change that at the bottom of Filters.",
    outline = Around(function(frame) return frame.filterButton end),
}
local listYourself = {
    shared = true, title = "Let others find you", x = 150, y = -336,
    text = "List yourself or your group here. The roles in that panel are your own, so in a group you have just one. For a quest, right-click it in your quest log and pick List in OAK.",
    outline = listButton,
}
local writeNote = {
    shared = true, title = "Type your own note", x = 150, y = -336,
    text = "Say what you need in the note, such as the quest's name. You have to type it, because WoW doesn't let addons fill it in and blocks pasting there.",
    outline = listButton,
}
local openOak = {
    shared = true, title = "Open Oak from the LFG eye", x = 440, y = -60,
    text = "Left-click Blizzard's LFG eye, in the game menu or by the minimap, to open Oak. To get Blizzard's finder there instead, turn this off in Options.",
    outline = Around(function(frame) return frame.options end),
}

Oak.tutorialPaths = {
    welcome = {
        { title = "Welcome to Oak LFG Sorter", x = 235, y = -200,
            text = "What would you like to do? You can see the other one afterwards." },
    },
    groups = {
        pickDungeon,
        { kind = "Group", title = "Find groups that need you", x = 240, y = -122,
            text = "The Groups tab shows parties looking for more players. Pick the roles you can play to see only groups with an open spot for you.",
            outline = Around(function(frame) return frame.kindButtons.Group end, lastRole) },
        { kind = "Group", title = "Check the open spots", x = 70, y = -200,
            text = "Colored icons are players already in the group. Faded icons are spots it still needs. Point at a row to see who is in it, or right-click it for more, such as hiding its leader.",
            outline = RolesColumn },
        { kind = "Group", title = "Ask to join", x = 330, y = -200,
            text = "Whisper messages the group's leader. If you save a message in Options, it sends as soon as you click. Otherwise you type your own. Dimmed rows with a check are people you contacted in the last two hours.",
            outline = Actions },
        narrow, listYourself, writeNote, openOak,
    },
    players = {
        pickDungeon,
        { kind = "Player", title = "Find players you need", x = 240, y = -122,
            text = "The Players tab shows people on their own. Pick the roles your group is missing to see only players who offer one of them.",
            outline = Around(function(frame) return frame.kindButtons.Player end, lastRole) },
        { kind = "Player", title = "Invite or whisper", x = 330, y = -200,
            text = "Invite asks them to join. In a group, only the leader or an assistant can. The speech bubble whispers them, and a message saved in Options sends right away. Dimmed rows with a check are people you contacted in the last two hours.",
            outline = Actions },
        narrow, listYourself, writeNote, openOak,
    },
}

local other = { groups = "players", players = "groups" }

local function Steps(state)
    if not state.finished[other[state.path]] then return Oak.tutorialPaths[state.path] end
    local steps = {}
    for _, step in ipairs(Oak.tutorialPaths[state.path]) do
        if not step.shared then steps[#steps + 1] = step end
    end
    return steps
end

local function ShowStep()
    local state, panel, frame = Oak.tutorialState, Oak.tutorialPanel, Oak.frame
    local path = Steps(state)
    local step = path[state.step]
    local welcome, last = state.path == "welcome", state.step == #path
    if last and not welcome then state.finished[state.path] = true end
    if step.kind and Oak.filters.kind ~= step.kind then
        Oak.filters.kind = step.kind
        Oak.Refilter()
    end
    panel.title:SetText(step.title)
    panel.body:SetText(step.text)
    panel.count:SetText(welcome and "" or state.step .. " of " .. #path)
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", step.x, step.y)
    panel.outline:SetShown(step.outline ~= nil)
    if step.outline then
        panel.outline:ClearAllPoints()
        step.outline(panel.outline, frame)
    end
    panel.groups:SetShown(welcome)
    panel.players:SetShown(welcome)
    panel.off:SetShown(not last or welcome)
    panel.back:SetShown(not welcome)
    panel.back:ClearAllPoints()
    panel.back:SetPoint("BOTTOMRIGHT", last and -14 or -102, last and 46 or 12)
    panel.next:SetShown(not welcome and not last)
    panel.again:SetShown(last and not welcome)
    panel.done:SetShown(last and not welcome)
    panel.other:SetShown(last and not welcome and not state.finished[other[state.path]])
    panel.other.label:SetText(state.path == "groups" and "Show finding players" or "Show finding groups")
end

local function Go(path, step)
    local state = Oak.tutorialState
    state.path, state.step = path, step
    ShowStep()
end

-- Closing leaves the setting alone; keep = false also stops it from opening next time.
function Oak.CloseTutorial(keep)
    if keep ~= nil then Oak.db.tutorial = keep end
    Oak.tutorialState = nil
    if Oak.tutorialPanel then Oak.tutorialPanel:Hide() end
    Oak.Render()
end

local function BuildPanel()
    local frame = Oak.frame
    local panel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    Oak.tutorialPanel = panel
    panel:Hide()
    panel:SetSize(WIDTH, HEIGHT)
    panel:SetFrameLevel(frame:GetFrameLevel() + 60)
    panel:EnableMouse(true)
    Oak.Box(panel, "callout")
    panel.outline = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    panel.outline:SetFrameLevel(frame:GetFrameLevel() + 30)
    Oak.Box(panel.outline, "outline")
    panel.title = Oak.Text(panel, 16, "accent")
    panel.title:SetPoint("TOPLEFT", 14, -13)
    panel.body = Oak.Text(panel, 13, "body")
    panel.body:SetPoint("TOPLEFT", 14, -40)
    panel.body:SetWidth(WIDTH - 28)
    panel.body:SetWordWrap(true)
    panel.count = Oak.Text(panel, 12, "dim", "RIGHT")
    panel.count:SetPoint("TOPRIGHT", -42, -16)
    local close = Oak.Button(panel, nil, 26, function() Oak.CloseTutorial() end, { style = "plain", height = 26, icon = "Close", iconSize = 12 })
    close:SetPoint("TOPRIGHT", -7, -8)

    local function Add(key, label, width, point, x, y, callback, style)
        panel[key] = Oak.Button(panel, label, width, callback, { style = style })
        panel[key]:SetPoint(point, x, y)
    end
    Add("groups", "Find a group", 147, "TOPLEFT", 14, -82, function() Go("groups", 1) end, "primary")
    Add("players", "Find players", 147, "TOPRIGHT", -14, -82, function() Go("players", 1) end, "primary")
    Add("off", "Turn off tutorial", 118, "BOTTOMLEFT", 14, 12, function() Oak.CloseTutorial(false) end)
    Add("next", "Next", 82, "BOTTOMRIGHT", -14, 12, function() Go(Oak.tutorialState.path, Oak.tutorialState.step + 1) end, "primary")
    Add("back", "Back", 70, "BOTTOMRIGHT", -102, 12, function()
        local state = Oak.tutorialState
        if state.step == 1 then Go("welcome", 1) else Go(state.path, state.step - 1) end
    end)
    -- The last step swaps the footer for a clear choice about next time.
    Add("other", "", 147, "BOTTOMLEFT", 14, 46, function() Go(other[Oak.tutorialState.path], 1) end)
    Add("again", "Show again next time", 147, "BOTTOMLEFT", 14, 12, function() Oak.CloseTutorial(true) end)
    Add("done", "Done, turn it off", 147, "BOTTOMRIGHT", -14, 12, function() Oak.CloseTutorial(false) end, "primary")
end

-- Steps aside while a drawer covers the window, then returns to the same step.
function Oak.SyncTutorial()
    if not Oak.tutorialPanel then return end
    local drawers = Oak.frame.drawers
    local covered = false
    for _, drawer in pairs(drawers) do
        if drawer:IsShown() and not Oak.panelSide then covered = true end
    end
    Oak.tutorialPanel:SetShown(Oak.tutorialState ~= nil and not covered)
end

function Oak.StartTutorial()
    if not Oak.tutorialPanel then BuildPanel() end
    for name, drawer in pairs(Oak.frame.drawers) do
        if name ~= "filters" or not Oak.panelSide then drawer:Hide() end
    end
    Oak.tutorialState = { path = "welcome", step = 1, finished = {} }
    ShowStep()
    Oak.SyncTutorial()
end
