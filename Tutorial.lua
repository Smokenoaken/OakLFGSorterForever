local _, Oak = ...
local WIDTH, HEIGHT, MARGIN = 330, 156, 14
local ROW_HEIGHT, ROW_GAP = 30, 34
local FRAME_WIDTH, DRAWER_WIDTH = 800, 304

-- The tutorial is a menu of short topics. A step outlines the thing it explains:
--   outline  places the outline around it
--   drawer   opens that panel for the step, and closes it again afterwards
--   kind     switches the list to that tab
--   when     leaves the step out unless it returns true
--   x, y     where the text goes. Steps with a drawer sit beside it and only need y.
-- It never searches, posts, whispers, or invites by itself.
local function Around(first, last, gap)
    last, gap = last or first, gap or 4
    return function(outline, frame)
        outline:SetPoint("TOPLEFT", first(frame), "TOPLEFT", -gap, gap)
        outline:SetPoint("BOTTOMRIGHT", last(frame), "BOTTOMRIGHT", gap, -gap)
    end
end

-- A whole column of the list, from its heading down.
local function Column(key)
    return function(outline, frame)
        local header = frame.headers[key]
        outline:SetPoint("TOPLEFT", header, "TOPLEFT", -2, 2)
        outline:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 2, header:GetHeight() - frame.listing:GetHeight())
    end
end

local function Actions(outline, frame)
    outline:SetPoint("TOPLEFT", frame.headers.age, "TOPRIGHT", 0, 2)
    outline:SetPoint("BOTTOMRIGHT", frame.listing, "BOTTOMRIGHT", -8, -2)
end

local function Tags(outline, frame)
    outline:SetPoint("TOPLEFT", frame.body, "TOPLEFT", 10, -115)
    outline:SetPoint("BOTTOMRIGHT", frame.body, "TOPRIGHT", -10, -143)
end

local function Drawer(name) return function(frame) return frame.drawers[name] end end
local filters, listing, ratings, options, theme = Drawer("filters"), Drawer("listing"), Drawer("ratings"), Drawer("options"), Drawer("theme")

local pickDungeon = {
    title = "Choose what to run", x = 74, y = -92,
    text = "Pick a category, then one or more dungeons or activities. Refresh looks for new listings.",
    outline = Around(function(frame) return frame.category end, function(frame) return frame.activity end),
}
local lastRole = function(frame) return frame.roleButtons.DAMAGER end

Oak.tutorialTopics = {
    { key = "groups", label = "Find a group", steps = {
        pickDungeon,
        { kind = "Group", title = "Say what you can play", x = 240, y = -122,
            text = "The Groups tab shows parties looking for more players. Pick your roles to see only groups with an open spot for you.",
            outline = Around(function(frame) return frame.kindButtons.Group end, lastRole) },
        { kind = "Group", title = "Check the open spots", x = 60, y = -200,
            text = "Colored icons are players already in the group. Faded icons are the spots it still needs.",
            outline = Column("size") },
        { kind = "Group", title = "Ask to join", x = 330, y = -200,
            text = "Whisper starts a message to the leader, or sends the one you saved in Options. The row then fades for two hours, so you know who you've asked.",
            outline = Actions },
    } },
    { key = "players", label = "Find players", steps = {
        pickDungeon,
        { kind = "Player", title = "Say who you need", x = 240, y = -122,
            text = "The Players tab shows people on their own. Pick the roles your group is missing to see only players who offer one.",
            outline = Around(function(frame) return frame.kindButtons.Player end, lastRole) },
        { kind = "Player", title = "Invite or whisper", x = 330, y = -200,
            text = "Invite asks them to join you. In a group, only the leader or an assistant can invite. The speech bubble sends a whisper instead.",
            outline = Actions },
    } },
    { key = "listing", label = "List yourself or your group", steps = {
        { drawer = "listing", title = "Say what you want to do", y = -52,
            text = "List yourself at the bottom opens this panel. Pick the dungeon or activity here, then a playstyle, so others know what to expect.",
            outline = Around(function(frame) return listing(frame).category end, function(frame) return listing(frame).voice end) },
        { drawer = "listing", title = "Pick your roles", y = -170,
            text = "These are the roles you can play yourself. On your own you can pick several. In a group you have just one.",
            outline = Around(function(frame) return listing(frame).roles.TANK end, function(frame) return listing(frame).roles.DAMAGER end) },
        { drawer = "listing", title = "Type a note", y = -230,
            text = "Say what you need, such as the quest's name. You have to type it yourself, because WoW doesn't let addons fill it in or let you paste here.",
            outline = Around(function(frame) return listing(frame).note end) },
        { drawer = "listing", title = "Save time", y = -330,
            text = "Save a listing you post often, or start from a quest. You can also right-click a quest in your quest log and pick List in OAK.",
            outline = Around(function(frame) return listing(frame).saved end, function(frame) return listing(frame).quest end) },
        { drawer = "listing", title = "Post it", y = -400,
            text = "Nobody sees your listing until you click Post. It then stays at the top of your list, where you can edit it. Remove takes it down.",
            outline = Around(function(frame) return listing(frame).post end) },
    } },
    { key = "read", label = "Read and sort the list", new = true, steps = {
        { title = "Sort by any column", x = 235, y = -184,
            text = "Click a heading to sort by it. Click it again to turn the order around.",
            outline = Around(function(frame) return frame.headers.name end, function(frame) return frame.headers.age end) },
        { when = Oak.GearScoreShown, title = "Compare GearScore", x = 165, y = -200,
            text = "GS shows scores saved by your GearScore addon. Groups show their leader's. A dash means that addon has no score for them yet.",
            outline = Column("gearScore") },
        { title = "Spot people you know", x = 180, y = -200,
            text = "A name's color is the player's class. A blue bar marks a friend and a green bar a guildmate. A thumb is a rating you gave.",
            outline = Column("name") },
        { title = "See more about a row", x = 235, y = -226,
            text = "Notes run along the bottom of a row. Point at it for the full note and who is in it. Right-click to whisper, rate, or hide someone.",
            outline = Around(function(frame) return frame.rows[1] end) },
        { when = function() return Oak.HasGearScore() and not Oak.GearScoreShown() end, title = "Check GearScore", x = 235, y = -226,
            text = "Point at a row to see any score your GearScore addon has saved. To sort by score, turn on the GearScore column in Options.",
            outline = Around(function(frame) return frame.rows[1] end) },
    } },
    { key = "filters", label = "Narrow the list down", new = true, steps = {
        { drawer = "filters", title = "Choose who you see", y = -92,
            text = "Filters opens this panel. Set a zone or a level range here, and pick classes or armor below. Groups go by their leader's level.",
            outline = Around(function(frame) return frame.zone end, function(frame) return filters(frame).levels.maxLevel end) },
        { drawer = "filters", title = "Find your kind of group", y = -270,
            text = "Pick the playstyles you like. When you're in a group, Has room for my whole group hides the ones that can't fit all of you.",
            outline = Around(function(frame) return filters(frame).checks["style" .. Oak.playstyles[1]] end, function(frame) return filters(frame).checks.fits end, 1) },
        { drawer = "filters", title = "Languages and hidden people", y = -330,
            text = "You can also search in other languages. Anyone you hide by right-clicking their row is kept in the Hidden list, so you can bring them back.",
            outline = Around(function(frame) return filters(frame).languages end, function(frame) return filters(frame).hidden end) },
        { title = "Too few listings?", x = 60, y = -152,
            text = "Filters you've turned on show up here. Click one to remove it. To reset them all, click the x on the Filters button.",
            outline = Tags },
    } },
    { key = "ratings", label = "Remember good players", new = true, steps = {
        { drawer = "ratings", title = "Give a thumbs up or down", y = -92,
            text = "Ratings shows people you've grouped with lately. Click a thumb to rate them, or a name to add a note. Only you can see this.",
            outline = Around(function(frame) return ratings(frame).rows[1] end, function(frame) return ratings(frame).rows[7] end) },
        { drawer = "ratings", title = "Rate right after a dungeon", y = -390,
            text = "When you leave a dungeon, Oak asks how your group was. Rate who you like and skip the rest. Turn it off here if you'd rather not be asked.",
            outline = Around(function(frame) return ratings(frame).checks.ask end, nil, 1) },
        { drawer = "ratings", title = "Use your ratings", y = -340,
            text = "Rated players get a thumb beside their name in the list. These put your favorites first and hide people you'd rather avoid.",
            outline = Around(function(frame) return ratings(frame).checks.best end, function(frame) return ratings(frame).checks.hide end) },
    } },
    { key = "options", label = "Make Oak your own", steps = {
        { drawer = "theme", title = "Pick a look", y = -52,
            text = "Choose Modern or Classic. The window size is at the bottom. Modern also has styles, accent colors, and a see-through background.",
            outline = Around(function(frame) return theme(frame).looks.modern end, function(frame) return theme(frame).looks.classic end) },
        { drawer = "options", title = "Save a whisper", y = -270,
            text = "Write your usual message once and Whisper sends it right away. Leave this empty to type your own each time. Use example gives you a start.",
            outline = Around(function(frame) return options(frame).whisper end) },
        { drawer = "options", title = "Open Oak faster", y = -330,
            text = "Left-click Blizzard's LFG eye to open Oak. Turn this off if you'd rather have Blizzard's finder there.",
            outline = Around(function(frame) return options(frame).checks.openFromEye end, nil, 0) },
        { drawer = "options", title = "Oak on your quests", y = -350,
            text = "Oak can help you list a quest from your quest log or quest tracker. Turn either one off here if you'd rather not see Oak there.",
            outline = Around(function(frame) return options(frame).checks.questLog end, function(frame) return options(frame).checks.questTracker end, 0) },
    } },
}

local function FindTopic(key)
    for _, topic in ipairs(Oak.tutorialTopics) do
        if topic.key == key then return topic end
    end
end

function Oak.TutorialSteps(topic)
    local steps = {}
    for _, step in ipairs(topic.steps) do
        if not step.when or step.when() then steps[#steps + 1] = step end
    end
    return steps
end

-- Closes a panel only if the tutorial was the one that opened it.
local function CloseOpened(state, keep)
    local name = state.opened
    if not name or name == keep then return end
    state.opened = nil
    if Oak.frame.drawers[name]:IsShown() then Oak.ToggleDrawer(name, false) end
end

local function RenderMenu(panel)
    local saved = Oak.db
    for _, row in ipairs(panel.topics) do
        local topic = row.topic
        local learned = saved.learned[topic.key]
        local isNew = topic.new and saved.helpNew and not learned
        row.done:SetShown(learned and true or false)
        row.info:SetShown(not learned)
        row.info:SetText(isNew and "New" or #Oak.TutorialSteps(topic) .. " steps")
        row.info:SetTextColor(Oak.Color(isNew and "accent" or "dim"))
    end
    panel.auto:Refresh()
end

local function ShowMenu()
    local panel = Oak.tutorialPanel
    Oak.tutorialState.topic, Oak.tutorialState.step, Oak.tutorialState.steps = nil, nil, nil
    CloseOpened(Oak.tutorialState)
    panel.title:SetText("What would you like to learn?")
    panel.body:SetText("Pick a topic. Each one is a few short steps.")
    panel.count:SetText("")
    RenderMenu(panel)
    Oak.SyncTutorial()
end

local function ShowStep()
    local state, panel = Oak.tutorialState, Oak.tutorialPanel
    local step = state.steps[state.step]
    CloseOpened(state, step.drawer)
    if state.step == #state.steps then Oak.db.learned[state.topic.key] = true end
    if step.kind and Oak.filters.kind ~= step.kind then
        Oak.filters.kind = step.kind
        Oak.Refilter()
    end
    if step.drawer and not Oak.frame.drawers[step.drawer]:IsShown() then
        state.opened = step.drawer
        if step.drawer == "ratings" then Oak.RequestRecentPlayers() end
        Oak.ToggleDrawer(step.drawer, true)
    end
    panel.title:SetText(step.title)
    panel.body:SetText(step.text)
    panel.count:SetText(state.step .. " of " .. #state.steps)
    Oak.SyncTutorial()
end

local function Go(step)
    Oak.tutorialState.step = step
    ShowStep()
end

function Oak.ShowTopic(key)
    local state, topic = Oak.tutorialState, FindTopic(key)
    state.topic, state.steps = topic, Oak.TutorialSteps(topic)
    Go(1)
end

function Oak.CloseTutorial()
    local state = Oak.tutorialState
    Oak.tutorialState = nil
    if Oak.tutorialPanel then Oak.tutorialPanel:Hide() end
    if state then CloseOpened(state) end
    Oak.Render()
end

local function BuildPanel()
    local frame = Oak.frame
    local panel = CreateFrame("Frame", nil, frame.body, "BackdropTemplate")
    Oak.tutorialPanel = panel
    panel:Hide()
    panel:SetFrameLevel(frame:GetFrameLevel() + 60)
    panel:EnableMouse(true)
    Oak.Box(panel, "callout")
    -- Above the panels, which sit at 40, so it can outline what is inside them.
    panel.outline = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    panel.outline:SetFrameLevel(frame:GetFrameLevel() + 55)
    Oak.Box(panel.outline, "outline")
    panel.title = Oak.Text(panel, 16, "accent")
    panel.title:SetPoint("TOPLEFT", MARGIN, -13)
    panel.body = Oak.Text(panel, 13, "body")
    panel.body:SetPoint("TOPLEFT", MARGIN, -40)
    panel.body:SetWidth(WIDTH - MARGIN * 2)
    panel.body:SetWordWrap(true)
    panel.count = Oak.Text(panel, 12, "dim", "RIGHT")
    panel.count:SetPoint("TOPRIGHT", -42, -16)
    local close = Oak.Button(panel, nil, 26, function() Oak.CloseTutorial() end, { style = "plain", height = 26, icon = "Close", iconSize = 12 })
    close:SetPoint("TOPRIGHT", -7, -8)

    panel.topics = {}
    for index, topic in ipairs(Oak.tutorialTopics) do
        local row = Oak.Button(panel, topic.label, WIDTH - MARGIN * 2, function() Oak.ShowTopic(topic.key) end, { height = ROW_HEIGHT })
        row.topic = topic
        row:SetPoint("TOPLEFT", MARGIN, -66 - (index - 1) * ROW_GAP)
        row.label:SetJustifyH("LEFT")
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", 11, 0)
        row.info = Oak.Text(row, 12, nil, "RIGHT")
        row.info:SetPoint("RIGHT", -11, 0)
        row.done = Oak.Icon(row, "Check", 13, "accent")
        row.done:SetPoint("RIGHT", -11, 0)
        panel.topics[index], panel.topics[topic.key] = row, row
    end
    panel.auto = Oak.Check(panel, "Show this when Oak opens", WIDTH - MARGIN * 2, function() return Oak.db.tutorial end, function()
        Oak.db.tutorial = not Oak.db.tutorial
        Oak.Render()
    end)
    panel.auto:SetPoint("BOTTOMLEFT", MARGIN, 11)

    local function Add(key, label, width, x, callback, style)
        panel[key] = Oak.Button(panel, label, width, callback, { style = style })
        panel[key]:SetPoint(x > 0 and "BOTTOMLEFT" or "BOTTOMRIGHT", x, 12)
    end
    Add("all", "All topics", 92, MARGIN, ShowMenu)
    Add("back", "Back", 70, -102, function() Go(Oak.tutorialState.step - 1) end)
    Add("next", "Next", 82, -MARGIN, function() Go(Oak.tutorialState.step + 1) end, "primary")
    -- Finishing a topic stops the tutorial from opening by itself. Help is always there.
    Add("done", "Done", 82, -MARGIN, function()
        Oak.db.tutorial = false
        Oak.notice = "Click Help for more topics."
        Oak.CloseTutorial()
    end, "primary")
end

-- Puts the text beside the open panel, wherever that panel is.
local function DrawerX()
    if Oak.panelSide == "left" then return MARGIN end
    if Oak.panelSide == "right" then return FRAME_WIDTH - WIDTH - MARGIN end
    return FRAME_WIDTH - DRAWER_WIDTH - WIDTH - 10
end

-- Places the text and outline, and steps aside while another panel covers the window.
function Oak.SyncTutorial()
    local panel, state = Oak.tutorialPanel, Oak.tutorialState
    if not panel then return end
    if not state then panel:Hide(); return end
    local step = state.steps and state.steps[state.step]
    local wanted = step and step.drawer
    local covered = false
    for name, drawer in pairs(Oak.frame.drawers) do
        if drawer:IsShown() and not Oak.panelSide and name ~= wanted then covered = true end
    end
    for _, row in ipairs(panel.topics) do row:SetShown(not step) end
    panel.auto:SetShown(not step)
    local last = step and state.step == #state.steps
    panel.all:SetShown(step ~= nil)
    panel.back:SetShown(step ~= nil and state.step > 1)
    panel.next:SetShown(step ~= nil and not last)
    panel.done:SetShown(last or false)
    panel:SetSize(WIDTH, step and HEIGHT or 66 + #panel.topics * ROW_GAP + 40)
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", not step and (FRAME_WIDTH - WIDTH) / 2 or wanted and DrawerX() or step.x, step and step.y or -110)
    -- Without its panel, a step has nothing to outline.
    local outlined = step ~= nil and (not wanted or Oak.frame.drawers[wanted]:IsShown())
    panel.outline:SetShown(outlined)
    if outlined then
        panel.outline:ClearAllPoints()
        step.outline(panel.outline, Oak.frame)
    end
    panel:SetShown(not covered)
end

function Oak.StartTutorial()
    if not Oak.tutorialPanel then BuildPanel() end
    for name, drawer in pairs(Oak.frame.drawers) do
        if name ~= "filters" or not Oak.panelSide then drawer:Hide() end
    end
    Oak.tutorialState = {}
    Oak.db.helpSeen = true
    Oak.notice = nil
    ShowMenu()
    Oak.Render()
end

function Oak.ToggleTutorial()
    if Oak.tutorialState then Oak.CloseTutorial() else Oak.StartTutorial() end
end
