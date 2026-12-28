local _, Oak = ...
local WIDTH, HEIGHT = 330, 172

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

local pickDungeon = {
    title = "Choose what to run", x = 74, y = -92,
    text = "Pick a category, then the dungeons or activities you want. Refresh searches again for new listings.",
    outline = Around(function(frame) return frame.category end, function(frame) return frame.activity end),
}
local openOak = {
    title = "Open Oak from the LFG eye", x = 440, y = -60,
    text = "Left-click Blizzard's LFG eye, in the game menu or by the minimap, to open Oak. To get Blizzard's finder there instead, turn this off in Options.",
    outline = Around(function(frame) return frame.options end),
}
local listYourself = {
    title = "Let others find you", x = 150, y = -360,
    text = "List yourself or your group so others can contact you too. For help with a quest, right-click it in your quest log and pick List in OAK.",
    outline = Around(function(frame) return frame.list end),
}
local actions = function(outline, frame)
    outline:SetPoint("TOPLEFT", frame.headers.age, "TOPRIGHT", 0, 2)
    outline:SetPoint("BOTTOMRIGHT", frame.listing, "BOTTOMRIGHT", -8, -2)
end

Oak.tutorialPaths = {
    welcome = {
        { title = "Welcome to Oak LFG Sorter", x = 235, y = -200,
            text = "What would you like to do? You can see the other one afterwards." },
    },
    groups = {
        pickDungeon,
        { kind = "Group", title = "Groups that are forming", x = 100, y = -122,
            text = "The Groups tab shows parties that already have members and are looking for more.",
            outline = Around(function(frame) return frame.kindButtons.Group end) },
        { kind = "Group", title = "Say what you can play", x = 350, y = -122,
            text = "Pick your roles. The list then shows only groups with an open spot for at least one of them.",
            outline = Around(function(frame) return frame.roleButtons.TANK end, function(frame) return frame.roleButtons.DAMAGER end) },
        { kind = "Group", title = "Check the open spots", x = 70, y = -200,
            text = "Colored icons are players already in the group. Faded icons are spots it still needs. Point at a row to see who is in it.",
            outline = RolesColumn },
        { kind = "Group", title = "Ask to join", x = 330, y = -200,
            text = "Click Whisper to message the group's leader. If you saved a whisper message in Options, it is sent right away.",
            outline = actions },
        openOak,
        listYourself,
    },
    players = {
        pickDungeon,
        { kind = "Player", title = "Players looking for a group", x = 186, y = -122,
            text = "The Players tab shows people on their own. Use it when you are building a group.",
            outline = Around(function(frame) return frame.kindButtons.Player end) },
        { kind = "Player", title = "Say what you need", x = 350, y = -122,
            text = "Pick the roles your group is missing. The list then shows only players who offer at least one of them.",
            outline = Around(function(frame) return frame.roleButtons.TANK end, function(frame) return frame.roleButtons.DAMAGER end) },
        { kind = "Player", title = "Invite or whisper", x = 330, y = -200,
            text = "Invite asks the player to join your group. The speech bubble whispers them first. In a group, only the leader or an assistant can invite.",
            outline = actions },
        openOak,
        listYourself,
    },
}

local other = { groups = "players", players = "groups" }

local function ShowStep()
    local state, panel, frame = Oak.tutorialState, Oak.tutorialPanel, Oak.frame
    local path = Oak.tutorialPaths[state.path]
    local step = path[state.step]
    local welcome, last = state.path == "welcome", state.step == #path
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
    panel.other:SetShown(last and not welcome and not state.seen[other[state.path]])
    panel.other.label:SetText(state.path == "groups" and "Show finding players" or "Show finding groups")
end

local function Go(path, step)
    local state = Oak.tutorialState
    state.path, state.step = path, step
    if path ~= "welcome" then state.seen[path] = true end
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
    for name, drawer in pairs(drawers) do
        if drawer:IsShown() and not (name == "filters" and Oak.db.dockFilters) then covered = true end
    end
    Oak.tutorialPanel:SetShown(Oak.tutorialState ~= nil and not covered)
end

function Oak.StartTutorial()
    if not Oak.tutorialPanel then BuildPanel() end
    for name, drawer in pairs(Oak.frame.drawers) do
        if name ~= "filters" or not Oak.db.dockFilters then drawer:Hide() end
    end
    Oak.tutorialState = { path = "welcome", step = 1, seen = {} }
    ShowStep()
    Oak.SyncTutorial()
end
