local Oak, checks = {}, 0
local function check(value, label) assert(value, label); checks = checks + 1 end
local function noop() end
local methods = {}
for _, key in ipairs({ "SetFont", "SetJustifyH", "SetWordWrap", "SetAllPoints", "SetColorTexture", "SetBackdrop", "SetBackdropColor", "SetBackdropBorderColor", "SetVertexColor", "SetFrameStrata", "SetToplevel", "SetMovable", "SetClampedToScreen", "EnableMouse", "SetTitle", "SetTexture", "RegisterForDrag", "StartMoving", "StopMovingOrSizing", "ClearAllPoints", "SetAutoFocus", "SetMaxLetters", "ClearFocus", "EnableMouseWheel", "SetValueStep", "SetObeyStepOnDrag", "SetAtlas", "SetAlpha", "SetGradient", "SetTexCoord", "SetOrientation", "SetThumbTexture", "SetTextInsets", "SetFrameLevel" }) do methods[key] = noop end
local function object()
    return setmetatable({ scripts = {}, events = {}, shown = true, text = "", enabled = true }, { __index = methods })
end
function methods:GetFrameLevel() return 1 end
function methods:GetStringWidth() return #self.text * 6 end
function methods:SetPoint(...) self.point = {...} end
function methods:GetPoint() return unpack(self.point or {"CENTER", UIParent, "CENTER", 0, 0}) end
function methods:SetSize(w,h) self.width,self.height=w,h end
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
local loader, preloader
CreateFrame=function(kind,name,parent,template)
    local frame=object()
    if template=="PortraitFrameTemplate" then
        frame.CloseButton,frame.TitleText,frame.Bg,frame.Inset,frame.TopTileStreaks=object(),object(),object(),object(),object()
        frame.PortraitContainer={portrait=object()}
    end
    if not loader then loader=frame elseif not preloader then preloader=frame end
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
C_AddOns={IsAddOnLoaded=function() return finderLoaded end,LoadAddOn=function() assert(not combat, "finder loaded in combat"); finderLoaded = true; return true end}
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
LFGBrowse_DoSearch=noop
GameTooltip={Hide=noop}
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
for _,name in ipairs({"Data","Skin","UI","Tutorial","Core"}) do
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
check(not Oak.frame.native.enabled and not Oak.frame.list.enabled, "Blizzard's finder is off in combat")
combat = false
Oak.OnEvent(nil, "PLAYER_REGEN_ENABLED")
check(Oak.frame.native.enabled and Oak.frame.list.enabled and Oak.frame.notice.text == "", "Blizzard's finder is back after combat")
check(#Oak.frame.rows==9,"fixed nine-row pool")
check(Oak.frame.width==800 and Oak.frame.height==594,"frame dimensions")
check(Oak.frame.empty.text:find("Choose a category",1,true),"initial empty state")
check(Oak.frame.events.LFG_LIST_SEARCH_RESULTS_RECEIVED,"visible events registered")
local drawers = Oak.frame.drawers
local guide = Oak.tutorialPanel
local function Press(key) guide[key].scripts.OnClick(guide[key]) end
check(guide:IsShown() and guide.groups:IsShown() and guide.players:IsShown() and not guide.next:IsShown(), "tutorial opens with a choice on first use")
Press("groups")
check(guide.count.text == "1 of 6" and Oak.filters.kind == "All", "groups path starts")
Press("next")
check(Oak.filters.kind == "Group" and guide.off:IsShown(), "groups path shows the groups tab")
Oak.ToggleDrawer("filters")
check(not guide:IsShown() and Oak.tutorialState.step == 2, "tutorial steps aside for a drawer")
Oak.ToggleDrawer("filters")
check(guide:IsShown() and guide.count.text == "2 of 6", "tutorial resumes on the same step")
Press("back"); Press("back")
check(guide.groups:IsShown(), "back returns to the choice")
Press("groups")
for _ = 1, 5 do Press("next") end
check(guide.done:IsShown() and guide.again:IsShown() and guide.other:IsShown() and not guide.next:IsShown(), "last step asks about next time")
Press("other")
for _ = 1, 4 do Press("next") end
check(Oak.filters.kind == "Player" and guide.done:IsShown() and not guide.other:IsShown(), "players path follows and ends")
Press("again")
check(Oak.db.tutorial and not guide:IsShown(), "tutorial can be kept for next time")
Oak.frame:Hide(); Oak.frame:Show()
check(guide:IsShown(), "kept tutorial returns on open")
Oak.frame:Hide()
check(not Oak.tutorialState and Oak.db.tutorial, "closing the window keeps the setting")
Oak.frame:Show()
Press("off")
check(Oak.db.tutorial == false and not guide:IsShown(), "tutorial turns off part way")
Oak.frame:Hide(); Oak.frame:Show()
check(not guide:IsShown(), "tutorial stays off")
Oak.ShowOptions()
local tutorialCheck = drawers.options.checks.tutorial
check(not tutorialCheck.checked, "options show tutorial off")
tutorialCheck.scripts.OnClick(tutorialCheck)
check(Oak.db.tutorial and tutorialCheck.checked, "options turn tutorial back on")
tutorialCheck.scripts.OnClick(tutorialCheck)
drawers.options.startTutorial.scripts.OnClick()
check(guide:IsShown() and not drawers.options:IsShown() and Oak.db.tutorial == false, "options replay without changing the setting")
Press("groups"); for _ = 1, 5 do Press("next") end; Press("done")
check(Oak.db.tutorial == false and not guide:IsShown(), "done turns tutorial off")
Oak.ClearFilters()
check(not drawers.filters:IsShown() and not drawers.options:IsShown(), "drawers start closed")
Oak.ShowOptions()
check(drawers.options:IsShown(), "options drawer opens")
Oak.InstallAutoOpen = noop
local autoOpen = drawers.options.checks.autoOpen
autoOpen.scripts.OnClick(autoOpen)
check(Oak.db.autoOpen and autoOpen.checked, "auto-open toggles from options")
drawers.options.scales[1.1].scripts.OnClick()
check(Oak.db.scale == 1.1 and Oak.frame.scale == 1.1 and drawers.options.scales[1.1].active, "window size applies")
drawers.options.whisper:SetText("Hello")
check(Oak.db.customWhisper == "Hello", "whisper message saves as typed")
drawers.options.whisper:SetText("")
local swatch = drawers.options.accents.teal
swatch.scripts.OnClick(swatch)
check(Oak.db.accent == "teal" and select(2, Oak.Color("accent")) > 0.8, "accent applies to modern look")
drawers.options.looks.classic.scripts.OnClick()
check(Oak.db.look == "classic" and drawers.options.looks.classic.active and not drawers.options.looks.modern.active, "classic look selected")
check(not swatch:IsShown() and select(1, Oak.Color("accent")) == 1, "classic look keeps its own gold")
check(Oak.frame.category.point[2] == 74, "classic toolbar clears the round logo")
drawers.options.looks.modern.scripts.OnClick()
check(swatch:IsShown() and Oak.frame.category.point[2] == 14 and select(2, Oak.Color("accent")) > 0.8, "modern look restores accent")
Oak.ToggleDrawer("filters")
check(drawers.filters:IsShown() and not drawers.options:IsShown(), "opening one drawer closes the other")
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
check(Oak.filters.roles.HEALER and hasButtons.HEALER.active and Oak.frame.filterButton.label.text == "Filters (1)", "existing role counted as filter")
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
check(checks_.DRUID.checked and Oak.frame.filterButton.label.text == "Filters (3)", "panel state shown")
for _, class in ipairs({ "MAGE", "PRIEST", "ROGUE" }) do checks_[class].scripts.OnClick(checks_[class]) end
local shownTags, lastTag = 0, nil
for _, chip in ipairs(Oak.frame.chips) do if chip:IsShown() then shownTags, lastTag = shownTags + 1, chip end end
check(lastTag.tag.label == 7 - shownTags .. " more", "extra tags collapse")
Oak.frame.clearFilters.scripts.OnClick()
check(Oak.filters.kind == "All" and not next(Oak.filters.openRoles) and not next(Oak.filters.playerRoles)
    and not next(Oak.filters.classes) and not next(Oak.filters.armor) and not Oak.filters.friendly, "clear all resets every filter")
check(not checks_.DRUID.checked and not Oak.frame.clearFilters:IsShown(), "cleared filters reset visible controls")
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
local invited, whispered
Oak.Invite = function(id) invited = id; return true end
Oak.Whisper = function(id) whispered = id end
row.invite.scripts.OnMouseDown(row.invite)
row.invite.scripts.OnClick(row.invite)
check(invited == 1 and Oak.frame.notice.text == "Inviting Player1", "row invite uses that row's listing")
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
print(string.format("PASS: %d UI startup, menu, scrolling, and state checks (mock frames)",checks))

