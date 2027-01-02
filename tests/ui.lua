local Oak, checks = {}, 0
local function check(value, label) assert(value, label); checks = checks + 1 end
local function noop() end
local methods = {}
for _, key in ipairs({ "SetFont", "SetJustifyH", "SetWordWrap", "SetMaxLines", "SetAllPoints", "SetColorTexture", "SetBackdrop", "SetBackdropColor", "SetBackdropBorderColor", "SetVertexColor", "SetFrameStrata", "SetToplevel", "SetMovable", "SetClampedToScreen", "EnableMouse", "SetTitle", "SetTexture", "RegisterForDrag", "StartMoving", "StopMovingOrSizing", "ClearAllPoints", "SetAutoFocus", "SetMaxLetters", "ClearFocus", "EnableMouseWheel", "SetValueStep", "SetObeyStepOnDrag", "SetAtlas", "SetAlpha", "SetGradient", "SetTexCoord", "SetOrientation", "SetThumbTexture", "SetTextInsets", "SetFrameLevel", "SetClampRectInsets", "RegisterForClicks", "SetNumeric", "SetClipsChildren" }) do methods[key] = noop end
local function object()
    return setmetatable({ scripts = {}, events = {}, shown = true, text = "", enabled = true }, { __index = methods })
end
function methods:GetFrameLevel() return 1 end
function methods:GetStringWidth() return #self.text * 6 end
function methods:SetPoint(...) self.point = {...} end
function methods:GetPoint() return unpack(self.point or {"CENTER", UIParent, "CENTER", 0, 0}) end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:GetWidth() return self.width or 0 end
function methods:SetParent(p) self.parent=p end
function methods:GetParent() return self.parent end
function methods:GetLeft() end
function methods:GetRight() end
function methods:IsVisible() return self.shown end
function methods:SetWidth(w) self.width=w end
function methods:SetHeight(h) self.height=h end
function methods:GetHeight() return self.height or 0 end
function methods:SetScale(scale) self.scale=scale end
function methods:SetScript(key, callback) self.scripts[key]=callback end
function methods:HookScript(key, callback)
    local old=self.scripts[key]
    self.scripts[key]=function(...) if old then old(...) end; callback(...) end
end
function methods:RegisterEvent(event) self.events[event]=true end
function methods:UnregisterEvent(event) self.events[event]=nil end
function methods:UnregisterAllEvents() self.events={} end
function methods:Show()
    local was=self.shown; self.shown=true
    if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:Hide()
    local was=self.shown; self.shown=false
    if was and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:IsShown() return self.shown end
function methods:SetShown(value) if value then self:Show() else self:Hide() end end
function methods:SetEnabled(value) self.enabled=value end
function methods:SetText(value)
    self.text=tostring(value)
    if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function methods:GetText() return self.text end
function methods:SetTextColor(...) self.color={...} end
function methods:SetJustifyH(value) self.justifyH=value end
function methods:SetChecked(value) self.checked=value end
function methods:GetChecked() return self.checked end
function methods:CreateFontString() return object() end
function methods:CreateTexture() return object() end
function methods:SetHighlightTexture() self.highlight=object() end
function methods:GetHighlightTexture() return self.highlight end
function methods:SetMinMaxValues(a,b) self.min,self.max=a,b end
function methods:SetValue(value)
    if self.value==value then return end
    self.value=value
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,value) end
end
local loader, preloader, whispers
CreateFrame=function(kind,name,parent,template)
    local frame=object()
    if template=="PortraitFrameTemplate" then
        frame.CloseButton,frame.TitleText,frame.Bg,frame.Inset,frame.TopTileStreaks=object(),object(),object(),object(),object()
        frame.PortraitContainer={portrait=object()}
    end
    if not loader then loader=frame elseif not preloader then preloader=frame elseif not whispers then whispers=frame end
    return frame
end
UIParent=object()
UISpecialFrames={}
StaticPopupDialogs={}
tinsert=table.insert
wipe=function(t) for k in pairs(t) do t[k]=nil end end
SlashCmdList={}
RAID_CLASS_COLORS={ DRUID={r=1,g=0.5,b=0} }
local combat, locked, finderLoaded, timers = false, false, false, {}
InCombatLockdown=function() return combat end
C_ChatInfo={InChatMessagingLockdown=function() return locked end}
C_Timer={After=function(_, callback) timers[#timers + 1] = callback end}
local function RunTimers() local due = timers; timers = {}; for _, callback in ipairs(due) do callback() end end
IsInRaid=function() return false end
GetNumSubgroupMembers=function() return 0 end
C_AddOns={IsAddOnLoaded=function() return finderLoaded end,GetAddOnMetadata=function(name, field) return name == "OakLFGSorterForever" and field == "Version" and "9.8.7" or nil end,LoadAddOn=function() assert(not combat, "finder loaded in combat"); finderLoaded = true; return true end}
C_LFGList={
    GetFilteredSearchResults=function() return 0,{} end,
    GetSearchResultInfo=function() return nil end,
    HasActiveEntryInfo=function() return false end,
    RequestAvailableActivities=noop,
    GetAvailableCategories=function() return {2} end,
    GetLfgCategoryInfo=function() return {name="Dungeons"} end,
    GetActivityInfoTable=function() return {name="Blackfathom Deeps"} end,
}
LFGUtil_GetFilteredActivities=function() return {7} end
LFGUtil_GetActivityInfoName=function(info) return info.name end
LFGBrowseUtil_GetInviteActionForResult=function() return "Invite",nil end
LFGBrowseFrame=object()
LFGBrowseFrame.CategoryDropdown={GetValue=function() return 0 end}
LFGBrowseFrame.ActivityDropdown={selectedValues={}}
LFGBrowseFrame.UpdateResults=noop
C_LFGList.GetAvailableActivities=function() return {7,8} end
local questMenus, hoverHeader = {}, nil
Menu={ModifyMenu=function(tag,callback) questMenus[tag]=callback end}
EventRegistry={RegisterCallback=function(_,event,callback,owner) hoverHeader=function(...) callback(owner,...) end end}
LFGBrowse_DoSearch=noop
LFGListingFrame=object()
LFGListingFrame.shown=false
local noteHome=object()
LFGListingComment=object()
LFGListingComment.parent, LFGListingComment.width, LFGListingComment.height = noteHome, 394, 47
LFGListingComment:SetPoint("BOTTOM", noteHome, "BOTTOM", 0, 55)
LFGListingComment.EditBox=object()
LFGListingComment.EditBox.width=376
LFGListingComment.EditBox.SetText=function() error("addons cannot write the note") end
GameTooltip={Hide=noop}
time=function() return 5000 end
local clock=100
GetTime=function() return clock end
local inGroup, isLeader = false, false
GetLocale=function() return "enUS" end
IsInGroup=function() return inGroup end
UnitIsGroupLeader=function() return isLeader end
GetNumGroupMembers=function() return 3 end
UnitGroupRolesAssigned=function() return "HEALER" end
UnitLevel=function() return 60 end
UnitClass=function() return "Druid","DRUID" end
Enum={}
GetGeneralPlaystyleString=function(style) return "Style"..style end
local myRoles={tank=false,healer=false,dps=false}
C_LFGListRoles={GetRoles=function() return myRoles end,SetRoles=function(roles) myRoles=roles; return true end}
C_LFGList.IsPlayerAuthenticatedForLFG=function() return true end
hooksecurefunc=function(target,key,callback)
    if type(target)=="string" then callback=key; key=target; target=_G end
    local old=target[key]
    target[key]=function(...) local result=old(...); callback(...); return result end
end
local menuItems={}
local menu={}
function menu:CreateTitle() end
function menu:SetScrollMode() end
function menu:CreateButton(label,callback) menuItems[label]=callback; return self end
function menu:CreateCheckbox(label,selected,callback) menuItems[label]=callback; return self end
function menu:CreateRadio(label,selected,callback) menuItems[label]=callback; return self end
MenuUtil={CreateContextMenu=function(owner, callback) callback(owner,menu) end}
CreateColor=function(...) return {...} end
GetCVarBool=function() return false end
for _,name in ipairs({"Data","GearScore","Skin","Shell","UI","Theme","Listing","Ratings","Tutorial","Core","MinimapButton"}) do
    assert(loadfile(""..name..".lua"))("OakLFGSorterForever",Oak)
end
loader.scripts.OnEvent(loader,"ADDON_LOADED","OakLFGSorterForever")
check(Oak.frame==nil,"lazy login")
local function Fire(event)
    if preloader.events[event] then preloader.scripts.OnEvent(preloader, event) end
end
combat = true
Fire("PLAYER_ENTERING_WORLD")
RunTimers()
check(not finderLoaded and preloader.events.PLAYER_REGEN_ENABLED, "finder waits for combat to end")
SlashCmdList.OAKLFGFOREVER("")
check(Oak.frame == nil and Oak.openAfterCombat, "opening is remembered while the finder is not loaded")
combat = false
Fire("PLAYER_REGEN_ENABLED")
check(finderLoaded and Oak.frame and Oak.frame:IsShown() and not Oak.openAfterCombat, "sorter opens when combat ends")
check(next(preloader.events) == nil, "preload stops listening")
Oak.frame:Hide()
Oak.frame = nil
combat = true
SlashCmdList.OAKLFGFOREVER("")
check(Oak.frame and Oak.frame:IsShown(),"slash builds and opens UI in combat")
check(not Oak.frame.native.enabled and Oak.frame.list.enabled, "Blizzard's finder is off in combat, Oak's listing panel is not")
combat = false
Oak.OnEvent(nil, "PLAYER_REGEN_ENABLED")
check(Oak.frame.native.enabled and Oak.frame.list.enabled and Oak.frame.notice.text == "", "Blizzard's finder is back after combat")
check(#Oak.frame.rows==9,"fixed nine-row pool")
check(Oak.frame.width==800 and Oak.frame.height==610,"frame dimensions")
check(Oak.frame.version.text == "v9.8.7", "version comes from the addon's own number")
check(Oak.db.accent == "GOLD" and Oak.frame.rail:IsShown() and not Oak.frame.titleBar:IsShown(), "modern look starts gold with the navigation rail")
check(Oak.frame.empty.text:find("Choose a category",1,true),"initial empty state")
check(Oak.frame.events.LFG_LIST_SEARCH_RESULTS_RECEIVED,"visible events registered")
check(Oak.db.panelsBeside and Oak.panelSide == "right" and not Oak.frame.drawers.filters:IsShown(), "panels open beside the window by default, filters start closed")
Oak.db.panelsBeside = false
Oak.LayoutDrawers()
local drawers = Oak.frame.drawers
local guide = Oak.tutorialPanel
local function Press(key) guide[key].scripts.OnClick(guide[key]) end
local function Pick(topic) guide.topics[topic].scripts.OnClick(guide.topics[topic]) end
local function Finish() while guide.next:IsShown() do Press("next") end end
check(guide:IsShown() and guide.topics.groups:IsShown() and guide.auto.checked and not guide.next:IsShown(), "help opens with a menu on first use")
check(not Oak.db.helpNew and not Oak.frame.help.dot:IsShown() and guide.topics.ratings.info.text == "3 steps", "nothing is marked new for a new user")
Pick("groups")
check(guide.count.text == "1 of 4" and Oak.filters.kind == "All" and not guide.topics.groups:IsShown() and not guide.back:IsShown(), "a topic starts")
Press("next")
check(Oak.filters.kind == "Group" and guide.back:IsShown(), "groups topic shows the groups tab")
Oak.ToggleDrawer("filters")
check(not guide:IsShown() and Oak.tutorialState.step == 2, "help steps aside for a panel that covers the list")
Oak.ToggleDrawer("filters")
check(guide:IsShown() and guide.count.text == "2 of 4", "help resumes on the same step")
Oak.db.panelsBeside = true
Oak.LayoutDrawers(); Oak.SyncTutorial()
Press("back")
check(guide.count.text == "1 of 4", "back goes one step back")
Press("all")
check(guide.topics.groups:IsShown() and not guide.topics.groups.done:IsShown(), "an unfinished topic is not checked off")
Pick("groups"); Finish()
check(guide.done:IsShown() and guide.count.text == "4 of 4", "the last step offers Done")
Press("all")
check(guide.topics.groups.done:IsShown() and not guide.topics.groups.info:IsShown() and Oak.db.tutorial, "a finished topic is checked off")
for _, topic in ipairs(Oak.tutorialTopics) do
    local steps = Oak.TutorialSteps(topic)
    Pick(topic.key)
    for index, step in ipairs(steps) do
        local open
        for name, drawer in pairs(drawers) do if drawer:IsShown() then open = name end end
        check(guide.title.text == step.title and guide.count.text == index .. " of " .. #steps, topic.key .. " step " .. index)
        check(open == step.drawer and guide:IsShown() and guide.outline:IsShown(), topic.key .. " step " .. index .. " shows its panel")
        check(#step.text <= 150, topic.key .. " step " .. index .. " stays short")
        if index < #steps then Press("next") end
    end
    Press("all")
    for _, drawer in pairs(drawers) do check(not drawer:IsShown(), topic.key .. " closes the panel it opened") end
end
check(not Oak.db.filtersOpen, "help does not leave filters open")
-- Panels that cover the list still show for their own step.
Oak.db.panelsBeside = false
Oak.LayoutDrawers()
Pick("ratings")
check(not Oak.panelSide and drawers.ratings:IsShown() and guide:IsShown() and guide.point[2] == 156 and guide.point[3] == -92, "help sits left of a panel that covers the list")
Oak.db.panelsBeside = true
Oak.LayoutDrawers(); Oak.SyncTutorial()
check(guide.point[2] == 456, "help sits beside a panel on the right")
Oak.ToggleDrawer("ratings", false)
check(guide:IsShown() and not guide.outline:IsShown(), "closing the panel hides its outline")
Press("next")
check(drawers.ratings:IsShown() and guide.outline:IsShown(), "the next step opens it again")
Finish(); Press("done")
check(Oak.db.tutorial == false and not guide:IsShown() and not drawers.ratings:IsShown() and Oak.frame.notice.text:find("Help"), "done stops it from opening and says where to find it")
-- Filters someone already had open stay open.
Oak.ToggleDrawer("filters", true)
Oak.frame.help.scripts.OnClick(Oak.frame.help)
Pick("filters"); Finish()
check(drawers.filters:IsShown() and Oak.db.filtersOpen, "filters that were open stay open")
Oak.frame.help.scripts.OnClick(Oak.frame.help)
check(not guide:IsShown() and drawers.filters:IsShown(), "help button closes help")
Oak.ToggleDrawer("filters", false)
Oak.frame:Hide(); Oak.frame:Show()
check(not guide:IsShown(), "help stays off")
Oak.ShowOptions()
local tutorialCheck = drawers.options.checks.tutorial
check(not tutorialCheck.checked, "options show it off")
tutorialCheck.scripts.OnClick(tutorialCheck)
check(Oak.db.tutorial and tutorialCheck.checked, "options turn it back on")
Oak.frame:Hide(); drawers.options:Hide(); Oak.frame:Show()
check(guide:IsShown() and guide.auto.checked, "help returns on open")
Oak.frame:Hide()
check(not Oak.tutorialState and Oak.db.tutorial, "closing the window keeps the setting")
Oak.frame:Show()
guide.auto.scripts.OnClick(guide.auto)
check(Oak.db.tutorial == false and guide:IsShown(), "it can be turned off from the menu without closing")
Oak.CloseTutorial(); Oak.ShowOptions()
drawers.options.startTutorial.scripts.OnClick()
check(guide:IsShown() and not drawers.options:IsShown() and Oak.db.tutorial == false, "options open help without changing the setting")
Oak.CloseTutorial()
-- Someone coming from an earlier version
Oak.db.learned, Oak.db.helpNew, Oak.db.helpSeen = {}, true, nil
Oak.Render()
check(Oak.frame.help.dot:IsShown(), "help points out new features after an update")
SlashCmdList.OAKLFGFOREVER("help")
check(guide:IsShown() and not Oak.frame.help.dot:IsShown() and guide.topics.ratings.info.text == "New" and guide.topics.groups.info.text == "4 steps", "new topics are marked")
Pick("ratings"); Finish(); Press("all")
check(guide.topics.ratings.done:IsShown(), "a finished new topic loses its mark")
Oak.CloseTutorial()
Oak.db.panelsBeside = false
Oak.LayoutDrawers()
Oak.ClearFilters()
check(not drawers.filters:IsShown() and not drawers.options:IsShown(), "drawers start closed")
Oak.ShowOptions()
check(drawers.options:IsShown(), "options drawer opens")
Oak.InstallAutoOpen = noop
local autoOpen = drawers.options.checks.autoOpen
autoOpen.scripts.OnClick(autoOpen)
check(Oak.db.autoOpen and autoOpen.checked, "auto-open toggles from options")
drawers.options.theme.scripts.OnClick()
local theme = drawers.theme
check(theme:IsShown() and not drawers.options:IsShown(), "options lead to the theme panel")
theme.scales[1.1].scripts.OnClick()
check(Oak.db.scale == 1.1 and Oak.frame.scale == 1.1 and theme.scales[1.1].active, "window size applies")
Oak.ShowOptions()
local whisperBox, example = drawers.options.whisper, drawers.options.whisperExample
whisperBox.SetCursorPosition = noop
check(example:IsShown() and Oak.db.whispers.Group == "" and Oak.db.whispers.Player == "", "whispers start blank with an example on offer")
example.scripts.OnClick(example)
check(Oak.db.whispers.Group == "Hi! {level} {class} {role} LFG {activity}" and Oak.db.whispers.Player == "" and not example:IsShown(), "example fills the groups message")
drawers.options.whisperTabs.Player.scripts.OnClick()
check(example:IsShown(), "example is offered for players too")
example.scripts.OnClick(example)
check(Oak.db.whispers.Player == "Hey {name}, want to join us for {activity}? We need a {role}." and not example:IsShown(), "example fills the players message")
whisperBox:SetText("")
drawers.options.whisperTabs.Group.scripts.OnClick()
drawers.options.whisper:SetText("Hello")
check(Oak.db.whispers.Group == "Hello", "whisper message saves as typed")
drawers.options.whisperTabs.Player.scripts.OnClick()
check(drawers.options.whisper.text == "" and Oak.db.whispers.Group == "Hello" and drawers.options.whisperTabs.Player.active, "recruiting message is separate")
drawers.options.whisper:SetText("Join us")
drawers.options.whisperTabs.Group.scripts.OnClick()
check(drawers.options.whisper.text == "Hello" and Oak.db.whispers.Player == "Join us", "switching keeps both messages")
Oak.db.whispers = { Group = "", Player = "" }
Oak.ToggleDrawer("theme", true)
local swatch = theme.accents.EMERALD
swatch.scripts.OnClick(swatch)
check(Oak.db.accent == "EMERALD" and select(2, Oak.Color("accent")) > 0.8, "accent applies to modern look")
theme.accents.CLASS.scripts.OnClick()
check(select(1, Oak.Color("accent")) == 1 and select(2, Oak.Color("accent")) == 0.5, "class color follows your class")
local picker
ColorPickerFrame = { SetupColorPickerAndShow = function(_, info) picker = info end, GetColorRGB = function() return 0.1, 0.2, 0.9 end }
theme.accents.CUSTOM.scripts.OnClick()
picker.swatchFunc()
check(Oak.db.accent == "CUSTOM" and select(3, Oak.Color("accent")) == 0.9 and Oak.Color("primaryText") == 1, "picked color applies, with light text on a dark color")
picker.cancelFunc()
check(Oak.db.accent == "CLASS" and not Oak.db.customAccent, "canceling puts the old color back")
swatch.scripts.OnClick(swatch)
theme.styles.DUSK.scripts.OnClick()
check(Oak.db.style == "DUSK" and theme.styles.DUSK.active and not theme.styles.OAK.active and select(3, Oak.Color("backing")) > 0.1, "style applies")
theme.opacities[0.6].scripts.OnClick()
check(Oak.looks.modern.window[1][4] == 0.6 and Oak.looks.modern.panel[1][4] == 1 and theme.opacities[0.6].active, "see-through background leaves panels over the list solid")
check(drawers.theme.boxStyle == "panel", "a panel over the list is solid")
theme.looks.classic.scripts.OnClick()
check(Oak.db.look == "classic" and theme.looks.classic.active and not theme.looks.modern.active, "classic look selected")
check(select(1, Oak.Color("accent")) == 1 and Oak.frame.height == 594 and Oak.frame.titleBar:IsShown() and not Oak.frame.rail:IsShown(), "classic look keeps its own gold and title bar")
check(Oak.frame.category.point[2] == 74, "classic toolbar clears the round logo")
theme.looks.modern.scripts.OnClick()
check(Oak.frame.height == 610 and Oak.frame.category.point[2] == 14 and select(2, Oak.Color("accent")) > 0.8, "modern look restores accent")
-- The rail shows which page is open.
local nav = Oak.frame.nav
check(nav.theme.picked and not nav.browse.picked, "rail marks the open panel")
nav.ratings.scripts.OnClick()
check(nav.ratings.picked and drawers.ratings:IsShown() and not theme:IsShown(), "rail opens ratings")
nav.help.scripts.OnClick()
check(nav.help.picked and guide:IsShown(), "rail opens help")
nav.browse.scripts.OnClick()
check(nav.browse.picked and not guide:IsShown() and not drawers.ratings:IsShown(), "browse goes back to the list")
nav.listing.scripts.OnClick()
check(nav.listing.picked and drawers.listing:IsShown(), "rail opens the listing panel")
nav.listing.scripts.OnClick()
check(nav.browse.picked, "clicking it again closes the panel")
Oak.ToggleDrawer("filters")
check(drawers.filters:IsShown() and nav.browse.picked and not drawers.options:IsShown(), "opening one drawer closes the other")
local beside = drawers.filters.checks.beside
beside.scripts.OnClick(beside)
check(Oak.db.panelsBeside and drawers.filters.point[3] == "BOTTOMRIGHT" and not drawers.filters.done:IsShown(), "panels open beside the window")
Oak.ToggleDrawer("options", true)
check(not drawers.filters:IsShown() and drawers.options:IsShown() and drawers.options.point[3] == "BOTTOMRIGHT", "other panels take the same place")
Oak.ToggleDrawer("options", false)
check(drawers.filters:IsShown(), "filters return when another panel closes")
Oak.StartTutorial()
check(guide:IsShown() and drawers.filters:IsShown(), "panels beside the window do not hide the tutorial")
Oak.CloseTutorial()
Oak.ToggleDrawer("filters")
Oak.frame:Hide(); Oak.frame:Show()
check(not drawers.filters:IsShown(), "closed filters stay closed")
Oak.ToggleDrawer("filters")
Oak.frame:Hide(); Oak.frame:Show()
check(drawers.filters:IsShown(), "open filters return with the window")
for _, check_ in pairs(drawers.filters.checks) do
    check(-check_.point[3] + check_.height <= 594 - 37 - 16 - 28, "filters end above the footer when the panel covers the list")
end
-- Where the panel goes depends on the room around the window.
local insets
Oak.frame.SetClampRectInsets = function(_, ...) insets = { ... } end
local function At(left, right, screen)
    Oak.frame.GetLeft, Oak.frame.GetRight = function() return left end, function() return right end
    Oak.frame.GetEffectiveScale = function() return 1 end
    UIParent.GetEffectiveScale, UIParent.GetWidth = function() return 1 end, function() return screen end
    Oak.LayoutDrawers()
end
for _, check_ in pairs(drawers.options.checks) do
    check(-check_.point[3] + 56 + check_.height <= 594 - 37 - 16 - 28, "options end above the footer when the panel covers the list")
end
At(200, 1000, 1366)
check(Oak.panelSide == "right" and insets[2] == 308, "panel opens on the right when it fits")
At(560, 1360, 1366)
check(Oak.panelSide == "left" and drawers.filters.point[3] == "BOTTOMLEFT" and insets[1] == -372, "panel opens on the left near the right edge")
At(280, 1080, 1366)
check(Oak.panelSide == "right", "window slides over when neither side has room yet")
At(100, 900, 1024)
check(not Oak.panelSide and drawers.filters.point[1] == "BOTTOMRIGHT" and insets[2] == 0, "panel covers the list when the screen is too narrow")
Oak.frame:Hide(); drawers.filters:Hide(); Oak.frame:Show()
check(Oak.db.filtersOpen and not drawers.filters:IsShown(), "filters do not reopen over the list")
Oak.ToggleDrawer("filters", true)
Oak.frame.GetLeft, Oak.frame.GetRight, Oak.frame.GetEffectiveScale, Oak.frame.SetClampRectInsets = nil, nil, nil, nil
Oak.LayoutDrawers()
beside.scripts.OnClick(beside)
check(not Oak.db.panelsBeside and drawers.filters.point[1] == "BOTTOMRIGHT" and not drawers.filters.point[2], "panels return over the window")
Oak.ShowCategoryMenu(Oak.frame)
check(menuItems.Dungeons~=nil,"native categories available")
local selectedCategory, selectedActivity, ownSearch
Oak.SelectCategory = function(id) selectedCategory = id end
Oak.SelectActivity = function(id) selectedActivity = id or "all" end
Oak.SearchActiveEntry = function() ownSearch = true end
menuItems.Dungeons()
check(selectedCategory == 2, "category menu uses Oak selection")
LFGBrowseFrame.CategoryDropdown.GetValue = function() return 2 end
Oak.ShowActivityMenu(Oak.frame)
menuItems["Blackfathom Deeps"]()
check(selectedActivity == 7, "activity menu uses Oak selection")
menuItems["All activities"]()
check(selectedActivity == "all", "all activities uses Oak selection")
C_LFGList.HasActiveEntryInfo = function() return true end
Oak.ShowCategoryMenu(Oak.frame)
menuItems["Your listing"]()
check(ownSearch, "own listing menu uses Oak search")
C_LFGList.HasActiveEntryInfo = function() return false end
Oak.ShowZoneMenu(Oak.frame.zone)
check(menuItems["All zones"] and menuItems["My zone"], "zone menu constructed")
menuItems["My zone"]()
check(Oak.filters.myZone and Oak.frame.zone.label.text == "My zone", "my zone selection updates control")
menuItems["All zones"]()
check(not Oak.filters.myZone and not Oak.filters.zone, "all zones clears location filter")
local roleButtons, hasButtons = Oak.frame.roleButtons, drawers.filters.roles
check(Oak.frame.roleLabel.text == "I can play", "group role question")
roleButtons.TANK.scripts.OnClick()
check(Oak.filters.openRoles.TANK and roleButtons.TANK.active and Oak.frame.clearFilters:IsShown(), "open role toggles on")
hasButtons.HEALER.scripts.OnClick()
check(Oak.filters.roles.HEALER and hasButtons.HEALER.active and Oak.frame.filterButton.label.text == "Filters (2)", "existing role counted as filter")
check(Oak.frame.chips[1].tag.label == "Has Healer" and not Oak.frame.chips[2]:IsShown(), "filter shown as tag")
Oak.frame.kindButtons.Player.scripts.OnClick()
check(Oak.frame.roleLabel.text == "I need a" and not roleButtons.TANK.active, "players have independent roles")
check(#Oak.GetFilterTags() == 0 and not hasButtons.HEALER.enabled, "group-only filters pause in players view")
roleButtons.DAMAGER.scripts.OnClick()
roleButtons.HEALER.scripts.OnClick()
check(Oak.filters.playerRoles.DAMAGER and Oak.filters.playerRoles.HEALER, "player roles allow multiple selections")
Oak.frame.kindButtons.Group.scripts.OnClick()
check(roleButtons.TANK.active and not roleButtons.DAMAGER.active and hasButtons.HEALER.enabled, "group selections survive player view")
Oak.frame.chips[1].scripts.OnClick(Oak.frame.chips[1])
check(not Oak.filters.roles.HEALER and not Oak.frame.chips[1]:IsShown(), "clicking a tag removes its filter")
local checks_ = drawers.filters.checks
for _, key in ipairs({ "DRUID", "Leather", "friendly" }) do checks_[key].scripts.OnClick(checks_[key]) end
check(Oak.filters.classes.DRUID and Oak.filters.armor.Leather and Oak.filters.friendly, "panel checkboxes update filters")
check(checks_.DRUID.checked and Oak.frame.filterButton.label.text == "Filters (4)", "panel state shown")
for _, class in ipairs({ "MAGE", "PRIEST", "ROGUE" }) do checks_[class].scripts.OnClick(checks_[class]) end
check(#Oak.GetFilterTags() == 6, "six tags so far")
local levelBoxes = drawers.filters.levels
levelBoxes.minLevel:SetText("40")
check(Oak.filters.minLevel == 40 and Oak.GetFilterTags()[1].label == "Level 40+", "lowest level alone")
levelBoxes.maxLevel:SetText("35")
check(Oak.GetFilterTags()[1].label == "Level 35-40", "level range reads low to high")
Oak.GetFilterTags()[1].remove()
check(not Oak.filters.minLevel and not Oak.filters.maxLevel and levelBoxes.maxLevel.text == "", "level tag empties both boxes")
checks_.style2.scripts.OnClick(checks_.style2)
check(Oak.filters.styles[2] and Oak.GetFilterTags()[6].label == "Style2", "playstyle filter")
Oak.filters.styles[2] = nil
checks_.fits.scripts.OnClick(checks_.fits)
check(Oak.filters.fits and #Oak.GetFilterTags() == 6 and not checks_.fits.enabled, "group room waits until you are in a group")
inGroup = true
Oak.Render()
check(Oak.GetFilterTags()[6].label == "Fits my group" and checks_.fits.enabled, "group room applies in a group")
inGroup = false
checks_.style3.scripts.OnClick(checks_.style3)
levelBoxes.minLevel:SetText("12")
Oak.filters.styles[3] = nil
Oak.ClearLevels()
Oak.filters.fits = nil
Oak.Refilter()
local shownTags, lastTag = 0, nil
for _, chip in ipairs(Oak.frame.chips) do if chip:IsShown() then shownTags, lastTag = shownTags + 1, chip end end
check(lastTag.tag.label == 7 - shownTags .. " more", "extra tags collapse")
Oak.frame.clearFilters.scripts.OnClick()
check(Oak.filters.kind == "All" and not next(Oak.filters.openRoles) and not next(Oak.filters.playerRoles)
    and not next(Oak.filters.classes) and not next(Oak.filters.armor) and not next(Oak.filters.styles) and not Oak.filters.minLevel
    and levelBoxes.minLevel.text == "" and not Oak.filters.fits and not Oak.filters.friendly, "clear all resets every filter")
check(not checks_.DRUID.checked and not Oak.frame.clearFilters:IsShown(), "cleared filters reset visible controls")
check(not Oak.frame.filterButton.active and not Oak.frame.resetFilters:IsShown(), "Filters button is plain with nothing set")
Oak.ToggleDrawer("filters")
Oak.results={}
for index=1,20 do
    Oak.results[index]={id=index,name="Player"..index,kind="Player",class="DRUID",level=25,
        activity="Blackfathom Deeps",zone="Ashenvale",note="",style="Relaxed",age=30,roles={TANK=1,HEALER=0,DAMAGER=1},hasSelf=false,searchText="player"}
end
Oak.Refilter()
check(Oak.frame.rows[1].fields.name.text=="Player1","row binding")
check(Oak.frame.rows[1].fields.zone.text == "Ashenvale", "zone column binding")
check(Oak.frame.status.text == "0 groups, 20 players" and Oak.frame.kindButtons.All.label.text == "All 20", "result totals")
local row = Oak.frame.rows[1]
check(row.invite:IsShown() and row.message:IsShown() and not row.whisper:IsShown() and not row.edit:IsShown(), "player row actions")
check(row.slots[1]:IsShown() and row.slots[2]:IsShown() and not row.slots[3]:IsShown(), "offered roles drawn")
-- Filters left on from last time
Oak.category = 2
Oak.frame.kindButtons.Player.scripts.OnClick()
check(not Oak.frame.resetFilters:IsShown(), "a tab alone is not a filter")
Oak.frame.search:SetText("nobody")
check(Oak.frame.filterButton.active and Oak.frame.filterButton.label.text == "Filters (1)" and Oak.frame.resetFilters:IsShown(), "search text lights the Filters button")
check(Oak.frame.empty.text == "Your filters are hiding 20 players." and Oak.frame.emptyReset:IsShown(), "empty list blames the filters")
Oak.filters.playerRoles.TANK, Oak.filters.classes.MAGE = true, true
Oak.Refilter()
check(Oak.frame.filterButton.label.text == "Filters (3)", "roles, search, and panel filters all count")
Oak.frame.resetFilters.scripts.OnClick(Oak.frame.resetFilters)
check(Oak.filters.kind == "Player" and Oak.frame.search.text == "" and Oak.playerCount == 20 and not Oak.frame.filterButton.active
    and not Oak.frame.emptyReset:IsShown() and not Oak.frame.resetFilters:IsShown(), "x resets everything but the tab")
Oak.frame.kindButtons.Group.scripts.OnClick()
check(Oak.frame.empty.text == "No groups listed right now." and not Oak.frame.emptyReset:IsShown(), "an empty tab does not blame filters")
Oak.frame.kindButtons.All.scripts.OnClick()
Oak.category = nil
-- Friends and guildmates
Oak.results[1].known, Oak.results[2].known = "friend", "both"
Oak.Refilter()
check(row.known:IsShown() and row.fields.detail.text == "|cff82c5ffFriend|r" and not Oak.frame.rows[3].known:IsShown(), "friend is marked")
check(Oak.frame.rows[2].fields.detail.text:find("Friend+Guild", 1, true), "friend and guildmate are both named")
local lines = {}
GameTooltip.SetOwner, GameTooltip.SetText, GameTooltip.Show = noop, noop, noop
GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
GameTooltip.AddDoubleLine = noop
C_LFGList.GetSearchResultPlayerInfo = noop
Oak.results[1].size = 1
C_LFGList.GetSearchResultFriends = function() return {}, { "Mira Vale" }, {} end
row.scripts.OnEnter(row)
check(table.concat(lines, "\n"):find("Friends: Mira Vale", 1, true), "tooltip names friends")
C_LFGList.GetSearchResultFriends, lines = nil, {}
row.scripts.OnEnter(row)
check(table.concat(lines, "\n"):find("On your friends list", 1, true), "tooltip works without names")
Oak.results[1].known, Oak.results[2].known, Oak.results[1].size = nil, nil, nil
Oak.Refilter()
-- Notes get a line of their own along the bottom of the row
check(row.note.text == "" and row.fields.style.text == "Relaxed" and row.fields.zone.point[3] == 0, "without a note the row is one centered line and the playstyle")
Oak.results[1].note = "Need one more healer, full clear"
Oak.Refilter()
check(row.note.text == "Need one more healer, full clear" and row.fields.style.text == "", "note is shown in full brightness on its own line")
check(row.fields.zone.point[3] == 9 and row.slots[1].point[5] == 9 and row.fields.name.point[3] == 9 and row.note.point[3] == -9, "everything else moves up")
check(row.note.point[2] + row.note.width == 662 and row.note.width > 450, "note runs to the buttons")
lines, Oak.results[1].size = {}, 1
row.scripts.OnEnter(row)
check(lines[3] == Oak.results[1].note, "tooltip has the full note near the top")
Oak.results[1].note, Oak.results[1].size = "", nil
Oak.Refilter()
check(row.fields.zone.point[3] == 0 and row.fields.style.point[3] == -9, "the row goes back when its listing has no note")
-- Hiding players from the row menu
local searches, realSearch = 0, Oak.Search
Oak.Search = function() searches = searches + 1 end
check(not drawers.filters.hidden.enabled, "nobody hidden at first")
row.scripts.OnMouseDown(row)
row.scripts.OnClick(row, "LeftButton")
check(not menuItems["Hide this player"], "left click opens no menu")
row.scripts.OnClick(row, "RightButton")
menuItems["Hide this player"]()
check(Oak.db.hidden.Player1 and Oak.visible[1].name == "Player2" and Oak.playerCount == 19 and Oak.loadedPlayers == 19, "hidden player leaves the list and totals")
check(Oak.frame.notice.text:find("Undo it in Filters", 1, true), "hiding says how to undo it")
Oak.ToggleDrawer("filters", true)
check(drawers.filters.hidden.enabled and drawers.filters.hidden.label.text == "Hidden (1)", "filters count hidden players")
Oak.ShowHiddenMenu(row)
menuItems.Player1()
check(not next(Oak.db.hidden) and Oak.playerCount == 20, "hidden player can be shown again")
Oak.HidePlayer("Player1"); Oak.HidePlayer("Player2")
Oak.ShowHiddenMenu(row)
menuItems["Show everyone"]()
check(not next(Oak.db.hidden) and Oak.playerCount == 20, "everyone can be shown again")
Oak.ShowLanguageMenu(row)
check(menuItems["Deutsch"] and not menuItems["English"], "other languages offered")
menuItems["Deutsch"]()
check(Oak.char.languages.deDE and searches == 1 and drawers.filters.languages.label.text == "Languages (2)", "another language searches again")
menuItems["Only English"]()
check(not next(Oak.char.languages) and searches == 2 and drawers.filters.languages.label.text == "My language", "back to your own language")
Oak.Search = realSearch
Oak.ToggleDrawer("filters", false)
row = Oak.frame.rows[1]
local invited, whispered
Oak.Invite = function(id) invited = id; return true end
Oak.Whisper = function(id) whispered = id end
row.invite.scripts.OnMouseDown(row.invite)
row.invite.scripts.OnClick(row.invite)
check(invited == 1 and Oak.frame.notice.text == "Inviting Player1", "row invite uses that row's listing")
check(Oak.GetContact("Player1").how == "Invited" and row.contacted:IsShown() and not Oak.frame.rows[2].contacted:IsShown(), "invited player is marked")
invited = nil
row.invite.scripts.OnMouseDown(row.invite)
row.result = Oak.results[2]
row.invite.scripts.OnClick(row.invite)
check(invited == nil, "row that changed mid-click does not act")
Oak.results[1].kind, Oak.results[1].size = "Group", 3
Oak.results[1].roles = { TANK = 1, HEALER = 0, DAMAGER = 2 }
Oak.results[1].memberCounts = { TANK_REMAINING = 0, HEALER_REMAINING = 1, DAMAGER_REMAINING = 1 }
Oak.results[1].maxPlayers = 5
Oak.Refilter()
row = Oak.frame.rows[1]
check(row.whisper:IsShown() and not row.invite:IsShown() and row.slots[5]:IsShown(), "group row actions and spots")
check(row.fields.detail.text == "Group, 3 of 5", "group size detail")
row.whisper.scripts.OnMouseDown(row.whisper)
row.whisper.scripts.OnClick(row.whisper)
check(whispered == 1, "row whisper uses that row's listing")
Ambiguate = function(name) return (name:gsub("%-Realm$", "")) end
whispers.scripts.OnEvent(whispers, "CHAT_MSG_WHISPER_INFORM", "hi", "Player3-Elsewhere")
check(not Oak.GetContact("Player3") and not Oak.GetContact("Player3-Elsewhere"), "a namesake from another realm is not marked")
whispers.scripts.OnEvent(whispers, "CHAT_MSG_WHISPER_INFORM", "hi", "Player3-Realm")
check(Oak.GetContact("Player3").how == "Whispered" and Oak.frame.rows[3].contacted:IsShown(), "sent whispers mark the listing")
whispers.scripts.OnEvent(whispers, "CHAT_MSG_WHISPER_INFORM", "hi", "Friend")
check(not Oak.GetContact("Friend"), "whispers to others are not recorded")
local drawn, slot = {}, row.slots[1]
slot.SetTexture = function(_, file) drawn.file, drawn.atlas = file, nil end
slot.SetAtlas = function(_, atlas) drawn.atlas, drawn.file = atlas, nil end
check(Oak.db.roleIcons == "outline", "outlined role icons by default")
Oak.ShowOptions()
local iconStyles = Oak.frame.drawers.options.roleIcons
iconStyles.blizzard.scripts.OnClick(iconStyles.blizzard)
check(Oak.db.roleIcons == "blizzard" and drawn.atlas == Oak.roleAtlases.TANK and iconStyles.blizzard.active, "Blizzard role icons redraw at once")
iconStyles.outline.scripts.OnClick(iconStyles.outline)
check(Oak.db.roleIcons == "outline" and drawn.file == Oak.roleTextures.TANK and iconStyles.outline.active, "outlined role icons redraw at once")
Oak.ToggleDrawer("options", false)
-- Blizzard's LFG eye
Oak.frame:Show()
QueueStatusButton, LFDMicroButton = object(), object()
function methods:IsEnabled() return self.enabled end
function methods:SetPassThroughButtons(...) assert(not combat, "protected in combat"); self.pass = {...} end
function methods:SetPropagateMouseMotion(value) assert(not combat, "protected in combat"); self.motion = value end
local function EyeEvent(event) if Oak.eyeEvents.events[event] then Oak.eyeEvents.scripts.OnEvent(Oak.eyeEvents, event) end end
combat = true
EyeEvent("PLAYER_ENTERING_WORLD")
check(not Oak.eyes.menu, "eye waits for combat to end")
combat = false
EyeEvent("PLAYER_REGEN_ENABLED")
local menuEye, listingEye = Oak.eyes.menu, Oak.eyes.listing
check(Oak.db.openFromEye and menuEye:IsShown() and menuEye.motion and menuEye.pass[1] == "RightButton", "menu eye opens Oak by default and keeps right-click and tooltip")
check(not listingEye:IsShown(), "minimap eye is Blizzard's without a listing")
C_LFGList.HasActiveEntryInfo = function() return true end
EyeEvent("LFG_LIST_ACTIVE_ENTRY_UPDATE")
check(listingEye:IsShown(), "minimap eye opens Oak while listed")
QueueStatus_InActiveBattlefield = function() return true end
EyeEvent("UPDATE_BATTLEFIELD_STATUS")
check(not listingEye:IsShown(), "minimap eye keeps the battleground scoreboard")
QueueStatus_InActiveBattlefield = nil
menuEye.scripts.OnClick(menuEye)
check(not Oak.frame:IsShown(), "eye closes an open window")
local listed = Oak.results
Oak.results = {}
menuEye.scripts.OnClick(menuEye)
check(Oak.frame:IsShown(), "eye opens the window")
Oak.results = listed
Oak.Refilter()
LFDMicroButton.enabled = false
menuEye.scripts.OnClick(menuEye)
check(Oak.frame:IsShown(), "a disabled menu button does nothing")
local eyeOption = drawers.options.checks.openFromEye
eyeOption.scripts.OnClick(eyeOption)
check(not Oak.db.openFromEye and not menuEye:IsShown() and not listingEye:IsShown(), "option gives the eye back to Blizzard")
eyeOption.scripts.OnClick(eyeOption)
C_LFGList.HasActiveEntryInfo = function() return false end
Oak.UpdateEyes()
-- Listing panel
timers = {}
Oak.char.listing = { activities = {} }
local realPanel = drawers.listing
local function Listed(event, ...) realPanel.events.scripts.OnEvent(realPanel.events, event, ...) end
local function Click(control) realPanel[control].scripts.OnClick(realPanel[control]) end
local entry, posted, postedHow
C_LFGList.HasActiveEntryInfo = function() return entry ~= nil end
C_LFGList.GetActiveEntryInfo = function() return entry end
C_LFGList.CopyActiveEntryInfoToCreationFields = noop
C_LFGList.CreateListing = function(data) posted, postedHow = data, "create"; return true end
C_LFGList.UpdateListing = function(data) posted, postedHow = data, "update"; return true end
C_LFGList.RemoveListing = function() postedHow = "remove" end
C_LFGList.GetActivityInfoTable = function() return { name = "Blackfathom Deeps", categoryID = 2, maxNumPlayers = 5 } end
LFGUtil_GetFilteredActivities = function() return {7, 8} end
Oak.category, Oak.activities = 2, {7}
Oak.frame.list.scripts.OnClick()
check(realPanel:IsShown() and LFGListingComment.parent == realPanel.note and not realPanel.noteHelp:IsShown(), "panel borrows Blizzard's note box")
check(Oak.char.listing.category == 2 and realPanel.activity.label.text == "Blackfathom Deeps", "panel starts from the current search")
check(realPanel.message.text == "Pick a playstyle." and not realPanel.post.enabled, "missing choice is explained")
realPanel.playstyle.scripts.OnClick(realPanel.playstyle)
menuItems.Style2()
check(realPanel.message.text == "Pick at least one role.", "role is required alone")
realPanel.roles.TANK.scripts.OnClick()
check(myRoles.tank and realPanel.roles.TANK.active and realPanel.post.enabled and realPanel.message.text == "", "ready to post")
-- The game answers late: GetRoles keeps returning the roles from before the click.
local late = myRoles
C_LFGListRoles.GetRoles = function() return late end
local function ShownRoles()
    local shown = ""
    for _, role in ipairs(Oak.roles) do if realPanel.roles[role].active then shown = shown .. role .. " " end end
    return shown
end
realPanel.roles.DAMAGER.scripts.OnClick()
check(ShownRoles() == "TANK DAMAGER " and myRoles.dps and myRoles.tank, "clicked role shows at once")
realPanel.roles.HEALER.scripts.OnClick()
Listed("LFG_LIST_ROLE_UPDATE")
check(ShownRoles() == "TANK HEALER DAMAGER " and myRoles.healer and myRoles.dps, "a late answer does not undo a click")
realPanel.roles.HEALER.scripts.OnClick()
realPanel.roles.DAMAGER.scripts.OnClick()
check(ShownRoles() == "TANK " and not myRoles.healer and not myRoles.dps, "deselecting affects only the clicked role")
clock, late = clock + 10, { tank = false, healer = true, dps = false }
Listed("LFG_LIST_ROLE_UPDATE")
check(ShownRoles() == "HEALER ", "roles changed in Blizzard's finder are followed")
late = myRoles
Listed("LFG_LIST_ROLE_UPDATE")
C_LFGListRoles.GetRoles = function() return myRoles end
RunTimers()
combat = true
Oak.Render()
check(not realPanel.post.enabled and realPanel.message.text:find("combat ends", 1, true), "no posting in combat")
combat = false
Oak.Render()
Click("post")
check(postedHow == "create" and posted.activityIDs[1] == 7 and posted.generalPlaystyle == 2 and #posted.activityIDs == 1, "listing is posted")
posted = nil
Click("post")
check(posted == nil and not realPanel.post.enabled, "one attempt at a time")
Listed("ADDON_ACTION_BLOCKED", "SomeoneElse", "X()")
check(Oak.listingAttempt, "other addons' blocks are ignored")
Listed("ADDON_ACTION_BLOCKED", "OakLFGSorterForever", "CreateListing()")
check(not Oak.listingAttempt and realPanel.message.text:find("CreateListing", 1, true) and realPanel.post.enabled, "a blocked post is explained")
Click("post")
RunTimers()
check(realPanel.message.text:find("didn't answer", 1, true), "silence is reported")
Click("post")
entry = { activityIDs = {7, 8}, newPlayerFriendly = true, voiceMode = 0, generalPlaystyle = 3 }
Listed("LFG_LIST_ACTIVE_ENTRY_UPDATE", true)
check(realPanel.message.text == "Your listing is posted." and realPanel.remove:IsShown() and realPanel.post.label.text == "Update", "posted listing can be edited")
check(Oak.char.listing.playstyle == 3 and Oak.char.listing.friendly and #Oak.activities == 2, "form and search follow the posted listing")
RunTimers()
check(realPanel.message.text == "Your listing is posted.", "answered attempts do not time out")
Click("post")
check(postedHow == "update", "active listing is updated")
Listed("LFG_LIST_ACTIVE_ENTRY_UPDATE", false)
check(realPanel.message.text == "Your listing is updated.", "update is confirmed")
Click("remove")
entry = nil
Listed("LFG_LIST_ACTIVE_ENTRY_UPDATE")
check(postedHow == "remove" and realPanel.message.text == "Your listing is removed." and not realPanel.remove:IsShown(), "listing is removed")
inGroup = true
Oak.Render()
check(realPanel.message.text ~= "" and Oak.GetListingProblem():find("group leader", 1, true) and not realPanel.post.enabled, "only the leader posts for a group")
isLeader = true
Oak.Render()
check(realPanel.post.enabled and realPanel.roles.HEALER.active and realPanel.title.text == "List your group", "leader lists the group")
local asked
UnitSetRole = function(_, role) asked = role; return true end
realPanel.roles.DAMAGER.scripts.OnClick()
check(asked == "DAMAGER" and ShownRoles() == "DAMAGER ", "group role shows at once")
clock = clock + 10
RunTimers()
check(ShownRoles() == "HEALER ", "group role follows the game if the change did not go through")
inGroup, isLeader = false, false
LFGListingComment.EditBox.text = "LF tank, chill run"
Oak.SaveListing()
Oak.SaveListing()
check(#Oak.char.savedListings == 1 and Oak.char.savedListings[1].label == "2 activities: LF tank, chill run", "saving twice keeps one copy")
Oak.char.listing.activities, Oak.char.listing.playstyle = {}, nil
LFGListingComment.EditBox.text = ""
realPanel.saved.scripts.OnClick(realPanel.saved)
Oak.UseSavedListing(Oak.char.savedListings[1])
check(#Oak.char.listing.activities == 2 and Oak.char.listing.playstyle == 3 and realPanel.message.text:find("LF tank, chill run", 1, true), "saved listing returns with a reminder of its note")
-- Listing for a quest
local questLog = {
    { isHeader = true, title = "Hillsbrad Foothills" },
    { questID = 1, title = "Battle of Hillsbrad", level = 26, suggestedGroup = 0 },
    { questID = 2, title = "Finished", level = 26, suggestedGroup = 0, done = true },
    { isHeader = true, title = "Scarlet Monastery" },
    { questID = 3, title = "Into the Scarlet Monastery", level = 42, suggestedGroup = 5 },
    { isHeader = true, title = "Druid" },
    { questID = 4, title = "Class Quest", level = 30, suggestedGroup = 0 },
}
C_QuestLog = { GetNumQuestLogEntries = function() return #questLog, 4 end, GetInfo = function(i) return questLog[i] end,
    IsComplete = function(id) return id == 2 end }
local places = { [7] = "Scarlet Monastery - Library", [8] = "Scarlet Monastery - Armory", [20] = "Hillsbrad Foothills", [21] = "The Barrens" }
C_LFGList.GetAvailableCategories = function() return {2, 116} end
C_LFGList.GetAvailableActivities = function(category) return category == 2 and {7, 8} or {20, 21} end
C_LFGList.GetActivityInfoTable = function(id) return { name = places[id], shortName = "", fullName = places[id], categoryID = id < 20 and 2 or 116, maxNumPlayers = 5 } end
LFGUtil_GetFilteredActivities = function(category) return category == 2 and {7, 8} or {21} end
GetRealZoneText = function() return "The Barrens" end
local focused
LFGListingComment.EditBox.SetFocus = function() focused = true end
local quests = Oak.GetLogQuests()
check(#quests == 3 and quests[1].id == 3 and quests[2].zone == "Hillsbrad Foothills", "unfinished quests, group quests first")
realPanel.quest.scripts.OnClick(realPanel.quest)
menuItems["Into the Scarlet Monastery (42, group of 5)"]()
check(Oak.char.listing.category == 2 and #Oak.GetListingActivities() == 2, "dungeon quest selects every wing")
check(focused and realPanel.message.text:find("Into the Scarlet Monastery", 1, true) and realPanel.post.enabled, "quest name is shown for the note and the listing is ready")
menuItems["Battle of Hillsbrad (26)"]()
check(Oak.char.listing.category == 116 and Oak.GetListingActivities()[1] == 20 and realPanel.activity.label.text == "Hillsbrad Foothills", "zone outside the level filter still works")
menuItems["Class Quest (30)"]()
check(Oak.GetListingActivities()[1] == 21 and realPanel.message.text:find("current zone", 1, true), "class quests use the current zone")
GetRealZoneText = function() return "Nowhere" end
menuItems["Class Quest (30)"]()
check(not realPanel.post.enabled and realPanel.message.text:find("No activity matches", 1, true) and realPanel.message.text:find("Pick at least one", 1, true), "unmatched quest asks for an activity")
LFGListingComment.EditBox.text = "LF2M battle of hillsbrad"
menuItems["Battle of Hillsbrad (26)"]()
check(realPanel.message.text == "", "no reminder when the note already names the quest")
LFGListingComment.EditBox.text = ""
-- A quest listing without the quest's name in its note says so after posting.
entry = nil
menuItems["Into the Scarlet Monastery (42, group of 5)"]()
Click("post")
check(postedHow == "create" and posted.questID == nil, "the quest's ID is never sent")
entry = { activityIDs = {7, 8}, generalPlaystyle = 2 }
Listed("LFG_LIST_ACTIVE_ENTRY_UPDATE", true)
check(realPanel.message.text:find("click Update:\nInto the Scarlet Monastery", 1, true), "posting without the quest's name explains how to add it")
LFGListingComment.EditBox.text = "Into the Scarlet Monastery"
Click("post")
Listed("LFG_LIST_ACTIVE_ENTRY_UPDATE")
check(postedHow == "update" and realPanel.message.text == "Your listing is updated.", "no reminder once the note names the quest")
LFGListingComment.EditBox.text, entry = "", nil
listed, Oak.results = Oak.results, {}
Oak.frame:Hide()
local questItems, questMenu = {}, questMenus.MENU_QUEST_MAP_LOG_TITLE
questMenu({ questID = 3 }, { CreateButton = function(_, label, callback) questItems[1] = callback end })
questItems[1]()
check(Oak.frame:IsShown() and realPanel:IsShown() and Oak.char.listing.category == 2, "quest log menu opens the filled panel")
Oak.results = listed
Oak.Refilter()
questItems[1] = nil
questMenu({}, { CreateButton = function() questItems[1] = true end })
questMenu({ questID = 2 }, { CreateButton = function() questItems[1] = true end })
check(not questItems[1], "waypoints and finished quests get no entry")
local over = true
hoverHeader({ id = 3, HeaderButton = { IsMouseOver = function() return over end } }, 3, true)
local function TrackerMenu() questItems[1] = nil; questMenus.MENU_QUEST_OBJECTIVE_TRACKER(nil, { CreateButton = function() questItems[1] = true end }) end
TrackerMenu()
check(questItems[1], "Blizzard's tracker menu lists the hovered quest")
over = false
TrackerMenu()
check(not questItems[1], "tracker menu ignores a quest the mouse has left")
Oak.UpdateQuestTracker()
local rowHook
EllesmereUI = { RegisterQuestTrackerRow = function(id, callback, width) assert(id == "OakLFGSorterForever" and width <= 64); rowHook = callback; return true end }
local logOption, trackerOption = drawers.options.checks.questLog, drawers.options.checks.questTracker
check(Oak.db.questLog and Oak.db.questTracker, "quest options start on")
Oak.db.questTracker = false
Oak.UpdateQuestTracker()
check(not rowHook, "turned off at login, Oak takes no room in EllesmereUI's tracker")
Oak.db.questTracker = true
Oak.UpdateQuestTracker()
local trackerSlot, made, RealCreate = object(), nil, CreateFrame
CreateFrame = function(...) made = RealCreate(...); return made end
rowHook(trackerSlot, 1)
CreateFrame = RealCreate
local trackerButton = made
trackerOption.scripts.OnClick(trackerOption)
check(not Oak.db.questTracker and not trackerButton:IsShown(), "tracker option hides the icon at once")
rowHook(trackerSlot, 1)
check(not trackerButton:IsShown(), "the icon stays hidden when the tracker redraws")
over = true
TrackerMenu()
check(not questItems[1], "tracker option removes the entry from Blizzard's tracker menu")
questMenu({ questID = 3 }, { CreateButton = function() questItems[1] = true end })
check(questItems[1], "tracker option leaves the quest log alone")
logOption.scripts.OnClick(logOption)
trackerOption.scripts.OnClick(trackerOption)
check(trackerButton:IsShown(), "turning the tracker option on brings the icon back")
questItems[1] = nil
questMenu({ questID = 3 }, { CreateButton = function() questItems[1] = true end })
check(not questItems[1], "quest log option removes the entry from the quest log menu")
TrackerMenu()
check(questItems[1], "quest log option leaves the tracker alone")
logOption.scripts.OnClick(logOption)
over = false
Oak.ToggleDrawer("listing", false)
trackerButton.scripts.OnClick(trackerButton)
check(realPanel:IsShown() and Oak.char.listing.category == 116, "EllesmereUI's tracker button lists that quest")
rowHook(trackerSlot, 2)
check(made == trackerButton and not trackerButton:IsShown(), "reused tracker row hides the button for a finished quest")
C_LFGList.GetAvailableCategories = function() return {2} end
LFGListingFrame:Show()
check(LFGListingComment.parent == noteHome and LFGListingComment.width == 394 and LFGListingComment.EditBox.width == 376
    and LFGListingComment.point[1] == "BOTTOM" and LFGListingComment.point[5] == 55 and realPanel.noteHelp:IsShown(), "Blizzard's window gets its note box back")
LFGListingFrame:Hide()
check(LFGListingComment.parent == realPanel.note, "note box returns when Blizzard's window closes")
Oak.ToggleDrawer("listing", false)
check(LFGListingComment.parent == noteHome, "closing the panel returns the note box")
LFGUtil_GetFilteredActivities = function() return {7} end
C_LFGList.GetActivityInfoTable = function() return { name = "Blackfathom Deeps" } end
Oak.category, Oak.activities = nil, nil
local reads, ReadResult = 0, Oak.ReadResult
Oak.ReadResult = function(id) reads = reads + 1; return ReadResult(id) end
locked = true
Oak.OnEvent(nil, "LFG_LIST_SEARCH_RESULT_UPDATED", 1)
Oak.OnEvent(nil, "LFG_LIST_SEARCH_RESULTS_RECEIVED")
Oak.OnEvent(nil, "ENCOUNTER_START")
RunTimers()
check(reads == 0 and #Oak.results == 20 and Oak.stale, "hidden listing details are never read")
check(not row.whisper.enabled and not Oak.frame.refresh.enabled and Oak.frame.notice.text:find("during this fight", 1, true), "locked state is explained")
local kept, refreshed = Oak.RefreshResults, false
Oak.RefreshResults = function() refreshed = true; Oak.stale = false end
locked = false
Oak.OnEvent(nil, "PLAYER_REGEN_ENABLED")
check(refreshed, "list catches up after the fight")
Oak.RefreshResults, Oak.ReadResult, Oak.searchFailed = kept, ReadResult, nil
Oak.Render()
check(row.whisper.enabled, "whisper returns after the fight")
Oak.results[1].roles = { TANK = 2, HEALER = 5, DAMAGER = 12 }
Oak.Refilter()
check(row.roleCounts[3].text == "12" and not row.slots[4]:IsShown(), "raid rows show role totals")
Oak.ShowZoneMenu(Oak.frame.zone)
check(menuItems.Ashenvale ~= nil, "zone menu includes loaded locations")
check(Oak.frame.scroll:IsShown() and Oak.frame.scroll.max==11,"scroll range")
Oak.frame.scripts.OnMouseWheel(Oak.frame,-1)
check(Oak.offset==3,"mouse wheel advances pooled list")
Oak.frame.search:SetText("nonmatching")
check(#Oak.visible==0 and Oak.frame.empty:IsShown(),"text filter redraw")
LFGBrowseFrame.searching=true
LFGBrowseFrame.CategoryDropdown.GetValue = function() return 2 end
Oak.Render()
check(not Oak.frame.category.enabled and Oak.frame.refresh.enabled and Oak.frame.refresh.label.text == "Retry", "search offers immediate retry while locking category")
Oak.retryCooldown = true
Oak.Render()
check(not Oak.frame.refresh.enabled, "retry button disabled during cooldown")
Oak.retryCooldown = nil
Oak.Render()
check(Oak.frame.refresh.enabled, "retry button reenabled after cooldown")
LFGBrowseFrame.searching=false
LFGBrowseFrame.searchFailed=true
Oak.Render()
check(Oak.frame.status.text:find("Search failed",1,true),"search failure state")
SlashCmdList.OAKLFGFOREVER("")
check(not Oak.frame:IsShown() and Oak.frame.events.LFG_LIST_SEARCH_RESULTS_RECEIVED
    and not Oak.frame.events.GROUP_ROSTER_UPDATE,"slash closes but retains search completion events")
Oak.char.sortKey, Oak.char.category, Oak.char.activities = "zone", 2, {7}
Oak.char.filters.openRoles.TANK, Oak.char.filters.text = true, "old"
Oak.frame, Oak.resumed, LFGBrowseFrame.searching = nil, nil, false
local resumed
C_Timer.NewTimer = noop
C_LFGList.Search = function(category, _, _, _, _, _, activities) resumed = category .. ":" .. activities[1] end
SlashCmdList.OAKLFGFOREVER("")
check(Oak.sortKey == "zone" and Oak.filters.openRoles.TANK and Oak.filters.text == "" and Oak.frame.roleButtons.TANK.active, "filters and sorting return, search text does not")
check(resumed == "2:7", "last search runs on first open")
resumed = nil
SlashCmdList.OAKLFGFOREVER(""); SlashCmdList.OAKLFGFOREVER("")
check(resumed == nil, "later opens do not search again")
-- GearScore column
local headers, option = Oak.frame.headers, Oak.frame.drawers.options.checks.gearScore
check(not headers.gearScore:IsShown() and not option:IsShown() and headers.zone.width == 118, "no GearScore column or option without the addon")
GearscoreForeverDB = { players = { x = { s = 500, i = 50, n = "Player2", t = 4000 }, y = { s = 800, i = 60, n = "Player3", t = 4000 } } }
C_AddOns.IsAddOnLoaded = function() return true end
Oak.frame, Oak.resumed = nil, true
SlashCmdList.OAKLFGFOREVER("")
headers, option = Oak.frame.headers, Oak.frame.drawers.options.checks.gearScore
check(not headers.gearScore:IsShown() and option:IsShown() and not option.checked, "with the addon the column is offered but starts off")
local last = headers.age
check(last.point[2] + last.width == 669, "columns still end where the buttons start")
Oak.results = {}
for index = 1, 3 do
    Oak.results[index] = { id = index, name = "Player" .. index, kind = "Player", class = "DRUID", level = 25, activity = "", zone = "",
        note = "", style = "", age = 30, roles = { TANK = 1, HEALER = 0, DAMAGER = 0 }, hasSelf = false, searchText = "" }
end
wipe(Oak.filters.openRoles); Oak.filters.zone, Oak.filters.myZone, Oak.filters.kind = nil, nil, "All"
Oak.AddGearScores(Oak.results)
Oak.Refilter()
lines, Oak.results[2].size = {}, 1
Oak.frame.rows[2].scripts.OnEnter(Oak.frame.rows[2])
check(table.concat(lines, "\n"):find("GS 500", 1, true), "tooltip shows a known score while the column is off")
option.scripts.OnClick(option)
check(headers.gearScore:IsShown() and last.point[2] + last.width == 669, "Options turns the column on")
headers.gearScore.scripts.OnClick(headers.gearScore)
local shownRows = Oak.frame.rows
check(shownRows[1].fields.gearScore.text == "800" and shownRows[2].fields.gearScore.text == "500" and shownRows[3].fields.gearScore.text == "-", "first click puts the highest score on top")
option.scripts.OnClick(option)
check(not headers.gearScore:IsShown() and not shownRows[1].fields.gearScore:IsShown() and Oak.sortKey == "age" and headers.zone.width == 118, "turning it off restores the columns and sort")
option.scripts.OnClick(option)
check(headers.gearScore:IsShown() and shownRows[1].fields.gearScore:IsShown(), "it can be turned back on")
Oak.char.sortKey, Oak.db.gearScore, Oak.frame = "gearScore", false, nil
SlashCmdList.OAKLFGFOREVER("")
check(Oak.sortKey == "age", "a saved GearScore sort falls back when the column is gone")
-- Ratings
RAID_CLASS_COLORS.DRUID = { r = 1, g = 0.5, b = 0 }
Oak.results = {}
for index = 1, 3 do
    Oak.results[index] = { id = index, name = "Player " .. index, kind = "Player", class = "DRUID", level = 25, activity = "", zone = "",
        note = "", style = "", age = 30 * index, roles = { TANK = 1, HEALER = 0, DAMAGER = 0 }, hasSelf = false, searchText = "" }
end
wipe(Oak.filters.openRoles); Oak.filters.kind, Oak.sortKey, Oak.descending = "All", "age", false
Oak.Refilter()
local rows, ratings = Oak.frame.rows, Oak.frame.drawers.ratings
check(not rows[1].thumb:IsShown() and rows[1].fields.name.width == 134, "unrated players show no thumb")
check(rows[1].fields.detail.text == "" and rows[1].fields.name.point[3] == 0, "a player's row shows the name alone, without the class")
rows[2].scripts.OnMouseDown(rows[2])
rows[2].scripts.OnClick(rows[2], "RightButton")
menuItems["Thumbs up"]()
check(rows[2].thumb:IsShown() and rows[2].fields.name.width == 120 and Oak.db.ratings["player 2"].class == "DRUID", "right-click rates a listing")
Oak.frame.ratings.scripts.OnClick()
check(ratings:IsShown() and ratings.empty:IsShown(), "ratings panel opens without recent players")
ratings.tabs.rated.scripts.OnClick()
check(ratings.rows[1].name.text == "Player 2" and ratings.rows[1].thumbs[1].active and not ratings.rows[2]:IsShown(), "rated players are listed")
ratings.checks.best.scripts.OnClick(ratings.checks.best)
check(rows[1].result.name == "Player 2" and Oak.sortKey == "rating" and ratings.checks.best.checked, "best rated first")
ratings.rows[1].thumbs[-1].scripts.OnClick()
check(rows[3].result.name == "Player 2" and ratings.rows[1].thumbs[-1].active, "changing a thumb re-sorts the list")
ratings.checks.hide.scripts.OnClick(ratings.checks.hide)
check(#Oak.visible == 2 and Oak.GetFilterTags()[1].label == "No thumbs down", "thumbs down are hidden and shown as a filter")
Oak.ClearFilters()
check(#Oak.visible == 3 and not ratings.checks.hide.checked, "clearing filters brings them back")
ratings.checks.best.scripts.OnClick(ratings.checks.best)
check(Oak.sortKey == "age", "best rated first turns off")
ratings.rows[1].scripts.OnClick(ratings.rows[1])
local window = Oak.rateWindow
check(window:IsShown() and window.rows[1].name.text == "Player 2" and not window.rows[2]:IsShown() and window.height == 180, "one person opens with a note box")
window.rows[1].note:SetText("Left early")
check(Oak.GetRating("Player 2").note == "Left early", "notes are saved")
Oak.OpenRate({ { name = "Player 1" }, { name = "Player 2" } }, "Stockade")
check(window.rows[1].note.text == "" and window.rows[2].note.text == "Left early" and not Oak.GetRating("Player 1") and window.title.text == "How was your group?", "opening a group saves nothing")
local many = {}
for index = 1, 6 do many[index] = { name = "Guest " .. index } end
Oak.OpenRate(many, "Stockade")
check(window.rows[4].name.text == "Guest 4" and window.done.label.text == "Next", "a larger group starts with four people")
window.done.scripts.OnClick()
check(window:IsShown() and window.rows[2].name.text == "Guest 6" and not window.rows[3]:IsShown() and window.done.label.text == "Done", "the rest are on the next page")
window.done.scripts.OnClick()
check(not window:IsShown() and ratings.rows[1].detail.text == "Left early", "closing shows the note in the panel")
Oak.ToggleDrawer("ratings", false)
print(string.format("PASS: %d UI startup, menu, scrolling, and state checks (mock frames)",checks))

