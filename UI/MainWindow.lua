-- Main window: stat cards on top, tabs, and a scrolling list per tab.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local MW = {}
ns.MainWindow = MW

local WIDTH, HEIGHT = 960, 660
local MIN_W, MIN_H = 860, 640
-- Same layout as the options window: a sidebar on the left, a big title
-- with a subtitle, then the content.
local SIDEBAR = 180
local LEFT, RIGHT = SIDEBAR + 16, 16 -- content margins
local TOP = 146                      -- first pixel under the stat cards
local FOOT = 56
local win, list, tabs, cards
local activeTab = "Session"
-- Tabs in the sidebar, grouped by topic and A-Z inside each group.
local TAB_GROUPS = {
  { "Money", { "Characters", "Goals", "Profit", "Stats", "Wealth" } },
  { "Farming", { "Farms", "Gathering", "Guides", "Loot", "Map", "Session" } },
  { "Selling", { "Crafting", "Flips", "Items", "Sales" } },
  { "Adventure", { "Activity", "Combat", "Field notes", "Leveling", "Reputation", "Runs", "Wish list" } },
}
local TAB_ORDER = {}
for _, g in ipairs(TAB_GROUPS) do for _, t in ipairs(g[2]) do TAB_ORDER[#TAB_ORDER + 1] = t end end
-- Every tab is drawn as cards (UI/*View*.lua): view:Build(frame) once,
-- then view:Render(width) lays it out and returns the height.
MW.views = {}
-- name, icon, subtitle (shown under the title)
local NAV = {
  Session = { "Interface\\Icons\\INV_Misc_PocketWatch_01", "Your play session: gold, loot value and XP per hour." },
  Loot = { "Interface\\Icons\\INV_Misc_Bag_08", "Everything you looted this session, by value." },
  Profit = { "Interface\\Icons\\INV_Misc_Coin_01", "Income and spending by source, per day, week and month." },
  Stats = { "Interface\\Icons\\INV_Misc_Book_11", "Lifetime totals, records and your WoW statistics." },
  Wealth = { "Interface\\Icons\\INV_Misc_Coin_17", "Gold and item value on every character." },
  Goals = { "Interface\\Icons\\Ability_Marksmanship", "Gold targets, how far along you are and when you will get there." },
  Flips = { "Interface\\Icons\\INV_Misc_Coin_04", "Items bought on the auction house and sold there again." },
  Items = { "Interface\\Icons\\INV_Box_01", "Search bags and banks on all characters, ask for items, and what to sell where." },
  Sales = { "Interface\\Icons\\INV_Scroll_03", "Your sales, your auctions, and what sells and how fast." },
  Farms = { "Interface\\Icons\\Trade_Herbalism", "Gold per hour by zone, from the farm sessions you start." },
  Guides = { "Interface\\Icons\\INV_Misc_Map_01", "Where to farm, measured in gold per hour at today's prices. Beta." },
  Runs = { "Interface\\Icons\\INV_Misc_Key_03", "Dungeons, raids and battlegrounds, with loot per boss." },
  Gathering = { "Interface\\Icons\\Trade_Mining", "Nodes gathered and skinning by zone." },
  Map = { "Interface\\Icons\\INV_Misc_Map02", "Ledger's own map: routes, paths and patrols, nodes, rares, notes and where you walked." },
  Crafting = { "Interface\\Icons\\Trade_BlackSmithing", "Craft, sell raw, or farm instead." },
  Activity = { "Interface\\Icons\\INV_Misc_Book_09", "What you did today, this week and this month: auctions, skills, quests, travel and more." },
  ["Field notes"] = { "Interface\\Icons\\INV_Misc_Note_01", "Rares, mob drops, flights, fishing, training costs, deaths and your map notes." },
  Combat = { "Interface\\Icons\\INV_Sword_27", "PvP matches, and PvP and PvE numbers from WoW's statistics." },
  Reputation = { "Interface\\Icons\\INV_Misc_Note_02", "Every faction, what you gained, rep per hour and time to the next standing." },
  Characters = { "Interface\\Icons\\INV_Misc_GroupNeedMore", "All your characters: level, gold, time played, professions and lockouts." },
  Leveling = { "Interface\\Icons\\Spell_Holy_SurgeOfLight", "XP per hour, time per level, and what quests pay." },
  ["Wish list"] = { "Interface\\Icons\\INV_Chest_Chain_15", "Gear you want, what it costs on the auction house and where it drops." },
}

---------------------------------------------------------------------------
-- Row data helpers
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Tab state (the tabs themselves are views in UI/*View*.lua)
---------------------------------------------------------------------------
-- Items: search text, the picked search result, and the sell list mode.
MW.itemUI = { search = "", open = false }
MW.SetItemSearch = function(t) MW.itemUI.search = (t or ""):lower() end
local sellUI = { on = false, mine = false, pick = false, showKept = false }
MW.sellUI = sellUI
-- Sales: sales, your auctions or insights, and the insights period.
local salesUI = { mode = "sales", period = "month" }
MW.salesUI = salesUI

---------------------------------------------------------------------------
-- Goals
---------------------------------------------------------------------------


---------------------------------------------------------------------------
-- Flips
---------------------------------------------------------------------------



-- Write or change the note on a gold goal (data = goal id). Empty clears it.
local function goalNoteBox(self) return self.editBox or self.EditBox end
StaticPopupDialogs["LEDGEROFAZEROTH_GOAL_NOTE"] = {
  text = "Note for this gold goal, e.g. Dual spec. Leave it empty to remove the note.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 40,
  OnShow = function(self)
    local goal = ns.Goals.Get(self.data)
    local b = goalNoteBox(self)
    if b then b:SetText(goal and goal.note or "") b:HighlightText() end
  end,
  OnAccept = function(self)
    local b = goalNoteBox(self)
    ns.Goals.SetNote(self.data, b and b:GetText() or "")
  end,
  EditBoxOnEnterPressed = function(self)
    local popup = self:GetParent()
    ns.Goals.SetNote(popup.data, self:GetText() or "")
    popup:Hide()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

StaticPopupDialogs["LEDGEROFAZEROTH_FARM_TARGET"] = {
  text = "Target for this farm session: gold (200 or 200g) or time (45m, 1h30m). Type off to clear it.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 12,
  OnAccept = function(self)
    local b = self.editBox or self.EditBox
    local _, msg = ns.Tracker.SetFarmTarget(b and b:GetText() or "")
    ns.Print(msg)
    MW.Refresh()
  end,
  EditBoxOnEnterPressed = function(self)
    local _, msg = ns.Tracker.SetFarmTarget(self:GetText() or "")
    ns.Print(msg)
    self:GetParent():Hide()
    MW.Refresh()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Guides (beta)
---------------------------------------------------------------------------
local guideUI = { search = "", fits = true, open = false, kind = "all" }
MW.guideFilter = guideUI




-- Crafting tab state: search text, profession filter, collapsed groups.
local craft = { search = "", profession = "All", onlyGood = false, allChars = false, collapsed = {} }
MW.craftFilter = craft

---------------------------------------------------------------------------
-- Frame construction
---------------------------------------------------------------------------
-- The scrollbar only shows, and only takes its room, when the content is
-- longer than the window.
local function fitList(contentHeight)
  -- Worked out from the window size: the list's own height is not known
  -- yet on the first frame.
  local space = (win:GetHeight() or HEIGHT) - (MW.listTop or TOP) - FOOT - 6
  local overflow = contentHeight > space + 1
  local room = overflow and 22 or 0
  list:SetPoint("BOTTOMRIGHT", -(RIGHT + room), FOOT + 6)
  list.child:SetWidth(math.max((win:GetWidth() or WIDTH) - LEFT - RIGHT - room, 1))
  local bar = list.ScrollBar
  if type(bar) == "table" and bar.SetShown then bar:SetShown(overflow) end
  if not overflow then list:SetVerticalScroll(0) end
end

-- A tab: its frame laid out at the list's width. The
-- scrollbar takes room only when the cards are taller than the window.
local function drawView(view)
  if not view.frame then
    view.frame = CreateFrame("Frame", nil, list.child)
    view:Build(view.frame)
  end
  for _, v in pairs(MW.views) do if v ~= view and v.frame then v.frame:Hide() end end
  local f = view.frame
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", list.child, "TOPLEFT", 0, 0)
  f:Show()
  local full = math.max((win:GetWidth() or WIDTH) - LEFT - RIGHT, 1)
  local space = (win:GetHeight() or HEIGHT) - (MW.listTop or TOP) - FOOT - 6
  local room = view.room or 0
  local h = view:Render(full - room)
  local need = h > space + 1 and 22 or 0
  if need ~= room then
    view.room = need
    h = view:Render(full - need)
  end
  f:SetSize(full - need, math.max(h, 1))
  list.child:SetHeight(math.max(h, 1))
  fitList(h)
end

-- A tab that runs into an error says so, with the bug report one click
-- away, instead of staying half drawn. The rest of the window keeps working.
local broken
local function renderView(view)
  if ns.Try("tab " .. activeTab, drawView, view) then
    if broken then broken:Hide() end
    return
  end
  for _, v in pairs(MW.views) do if v.frame then v.frame:Hide() end end
  if not broken then
    broken = CreateFrame("Frame", nil, list.child)
    broken:SetPoint("TOPLEFT", list.child, "TOPLEFT", 0, 0)
    broken.text = UI.W.Text(broken, 13, 0.9, 0.9, 0.92)
    broken.text:SetPoint("TOPLEFT", 4, -24)
    broken.report = UI.W.Button(broken, 150, "Copy the bug report", function() ns.Debug.Show() end, true)
    broken.report:SetPoint("TOPLEFT", 4, -70)
  end
  local w = math.max((win:GetWidth() or WIDTH) - LEFT - RIGHT - 30, 100)
  broken:SetSize(w, 120)
  broken.text:SetWidth(w - 8)
  broken.text:SetText("The " .. activeTab .. " tab ran into an error in Ledger. Your data is safe and the other tabs work.")
  broken:Show()
  list.child:SetHeight(120)
  fitList(120)
end
MW.Broken = function() return broken and broken:IsShown() and true or false end

local function renderCards()
  -- Stat cards
  local S = ns.Session
  local today, week, month = ns.Ledger.Totals("day"), ns.Ledger.Totals("week"), ns.Ledger.Totals("month")
  cards[1].value:SetText(ns.FormatCoins(S.GoldPerHour(), true) .. "|cff8d8d96/h|r")
  cards[2].value:SetText(UI.SignedCoins(today.net))
  cards[3].value:SetText(UI.SignedCoins(week.net))
  cards[4].value:SetText(UI.SignedCoins(month.net))
  cards[5].value:SetText(UI.SignedCoins(ns.Ledger.Totals("all").net))
end

local function render()
  if not win or not win:IsShown() then return end
  if win.pause then win.pause.text:SetText(ns.Session.paused and "Resume" or "Pause") end
  if win.farm then
    local on = ns.Segments.Farming()
    win.farm.text:SetText(on and "Stop farm session" or "Start farm session")
    local A = UI.W.ACCENT
    if on then win.farm:SetBackdropBorderColor(0.4, 0.87, 0.4, 0.9) else win.farm:SetBackdropBorderColor(A[1], A[2], A[3], 0.8) end
  end
  if win.charPick and win.charPick.Refresh then win.charPick.Refresh() end
  renderCards()
  if MW.PaintBell then MW.PaintBell() end
  local view = MW.views[activeTab]
  if view then renderView(view) end
end
MW.Refresh = render

-- Each tab remembers how far down you scrolled (until /reload).
local scrollOf = {}
-- Where you were: the tabs you came from, newest last (Back button, mouse
-- button 4). Going back does not add to it.
local trail, goingBack = {}, false
local function paintBack()
  if not (win and win.back) then return end
  local on = #trail > 0
  win.back:SetAlpha(on and 1 or 0.35)
  win.back:EnableMouse(on)
end
local function selectTab(name)
  if activeTab and list then scrollOf[activeTab] = list:GetVerticalScroll() end
  local back = activeTab ~= name and scrollOf[name] or nil
  if activeTab and activeTab ~= name and not goingBack and not ns.autotesting then
    if trail[#trail] ~= activeTab then trail[#trail + 1] = activeTab end
    if #trail > 30 then table.remove(trail, 1) end
  end
  activeTab = name
  paintBack()
  ns.db.settings.lastTab = name
  for _, t in ipairs(tabs) do
    local on = t.name == name
    ns.Theme.NavPaint(t, on)
  end
  if win.title then
    ns.Theme.SetText(win.title, name)
    win.subtitle:SetText(NAV[name] and NAV[name][2] or "")
  end
  local isCraft = name == "Crafting"
  if MW.toolbar then MW.toolbar:SetShown(isCraft) end
  local tbH = MW.toolbarH or 26
  local isItems = name == "Items"
  local isGoals = name == "Goals"
  local isGuides = name == "Guides"
  local isSales = name == "Sales"
  if MW.itemBar then MW.itemBar:SetShown(isItems) end
  if MW.salesBar then MW.salesBar:SetShown(isSales) end
  if MW.goalBar then MW.goalBar:SetShown(isGoals) end
  if MW.guideBar then MW.guideBar:SetShown(isGuides) end
  MW.listTop = TOP + (isCraft and (tbH + 8) or (isItems or isGoals or isGuides or isSales) and (26 + 8) or 0)
  list:SetPoint("TOPLEFT", LEFT, -MW.listTop)
  list:SetVerticalScroll(0)
  render()
  if back and back > 0 then
    -- The scroll range is known a frame later.
    local function go()
      if activeTab ~= name then return end
      local max = list.GetVerticalScrollRange and list:GetVerticalScrollRange() or back
      pcall(list.SetVerticalScroll, list, math.min(back, max or back))
    end
    go()
    ns.After(0, go)
  end
end

-- A toggle chip for the bars above a list.
local function paintChip(c, on)
  local W = UI.W
  if on then
    c:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
    c:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
    c.text:SetTextColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3])
  else
    c:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
    c:SetBackdropBorderColor(1, 1, 1, 0.14)
    c.text:SetTextColor(0.75, 0.75, 0.75)
  end
end
local function barChip(parent, label, onClick)
  local W = UI.W
  local c = CreateFrame("Button", nil, parent)
  c:SetHeight(26)
  W.Box(c, 0.6, "button")
  c.text = W.Text(c, 11, 0.75, 0.75, 0.75, "CENTER")
  c.text:SetPoint("CENTER")
  c.text:SetText(label)
  c:SetWidth(math.max((tonumber((c.text:GetStringWidth())) or 60) + 22, 60))
  c:SetScript("OnClick", onClick)
  paintChip(c, false)
  return c
end

---------------------------------------------------------------------------
-- Sidebar: pinned tabs on top, hidden tabs left out, a start tab.
---------------------------------------------------------------------------
local function pins() local s = ns.db.settings s.tabPinned = s.tabPinned or {} return s.tabPinned end
local function hidden() local s = ns.db.settings s.tabHidden = s.tabHidden or {} return s.tabHidden end
function MW.IsPinnedTab(name) for _, n in ipairs(pins()) do if n == name then return true end end return false end
function MW.TogglePinTab(name)
  local p = pins()
  for i, n in ipairs(p) do if n == name then table.remove(p, i) MW.LayoutSidebar() return false end end
  p[#p + 1] = name
  MW.LayoutSidebar()
  return true
end
function MW.MovePinnedTab(name, dir)
  local p = pins()
  for i, n in ipairs(p) do
    if n == name and p[i + dir] then p[i], p[i + dir] = p[i + dir], p[i] break end
  end
  MW.LayoutSidebar()
end
function MW.SetTabHidden(name, hide)
  hidden()[name] = hide and true or nil
  MW.LayoutSidebar()
end
function MW.TabNames() return TAB_ORDER end
-- Open the n-th pinned tab (for key bindings).
function MW.OpenPinned(n)
  local name = pins()[n]
  if not name then ns.Print("No pinned tab " .. n .. ". Right-click a tab in the sidebar to pin it.") return end
  MW.Show(name)
end

function MW.LayoutSidebar()
  if not (win and MW.tabByName) then return end
  local ty = 112
  local placed = {}
  local hide = hidden()
  -- Rows shrink a little when there are more tabs than the window is tall.
  local nTabs, nLabels = 0, 0
  for _, grp in ipairs(TAB_GROUPS) do
    local any
    for _, n in ipairs(grp[2]) do if not hide[n] then nTabs, any = nTabs + 1, true end end
    if any then nLabels = nLabels + 1 end
  end
  local pinned = #pins() > 0
  local room = (win:GetHeight() or HEIGHT) - ty - 10 - (nLabels + (pinned and 1 or 0)) * 18 - (pinned and 4 or 0)
  local rowH = math.max(19, math.min(24, math.floor(room / math.max(nTabs, 1))))
  local function place(name)
    local b = MW.tabByName[name]
    if not b or placed[name] then return end
    placed[name] = true
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", win, "TOPLEFT", 1, -ty)
    b:SetHeight(rowH)
    b:Show()
    if ns.Theme.PinMark then ns.Theme.PinMark(b, MW.IsPinnedTab(name)) end
    ty = ty + rowH
  end
  local p = {}
  for _, n in ipairs(pins()) do if MW.tabByName[n] and not hide[n] then p[#p + 1] = n end end
  MW.pinLabel:SetShown(#p > 0)
  if #p > 0 then
    MW.pinLabel:ClearAllPoints()
    MW.pinLabel:SetPoint("TOPLEFT", MW.sideTop, "TOPLEFT", 20, -(ty + 6))
    ty = ty + 18
    for _, n in ipairs(p) do place(n) end
    ty = ty + 4
  end
  for gi, grp in ipairs(TAB_GROUPS) do
    local list = {}
    for _, n in ipairs(grp[2]) do if not hide[n] and not placed[n] then list[#list + 1] = n end end
    local gl = MW.groupLabels[gi]
    gl:SetShown(#list > 0)
    if #list > 0 then
      gl:ClearAllPoints()
      gl:SetPoint("TOPLEFT", MW.sideTop, "TOPLEFT", 20, -(ty + 6))
      ty = ty + 18
      for _, n in ipairs(list) do place(n) end
    end
  end
  for name, b in pairs(MW.tabByName) do if not placed[name] then b:Hide() end end
  -- The window must be tall enough for the sidebar.
  MW.sidebarHeight = ty + 40
end

local function build()
  win = CreateFrame("Frame", "LedgerOfAzerothWindow", UIParent, "BackdropTemplate")
  local W = UI.W
  local size = ns.db.winSize
  win:SetSize(math.max(size and size[1] or WIDTH, MIN_W), math.max(size and size[2] or HEIGHT, MIN_H))
  win:SetFrameStrata("HIGH")
  win:SetToplevel(true)
  W.Box(win, nil, "window")
  UI.MakeMovable(win, "winPos")
  UI.RestorePos(win, "winPos", { "CENTER", "CENTER", 0, 40 })
  tinsert(UISpecialFrames, "LedgerOfAzerothWindow") -- Escape closes it

  -- Sidebar: logo, then one button per tab.
  local T = ns.Theme
  local sideTop = T.Sidebar(win, SIDEBAR)
  T.Logo(sideTop, 40, 16, -16)
  local sideRule = W.Flat(sideTop, "BORDER", 1, 1, 1, 0.08)
  sideRule:SetHeight(1)
  sideRule:SetPoint("TOPLEFT", 1, -72)
  sideRule:SetWidth(SIDEBAR - 1)
  -- Search box: finds tabs, characters, guides and items in the ledger.
  local find = ns.Search.Box(sideTop, "ledger", SIDEBAR - 28)
  find:SetHeight(26)
  find:SetPoint("TOPLEFT", sideTop, "TOPLEFT", 14, -82)
  find.search.frame:ClearAllPoints()
  find.search.frame:SetPoint("TOPLEFT", find, "TOPRIGHT", 8, 0)
  win.search = find

  -- One button per tab; MW.LayoutSidebar places them (pinned tabs first,
  -- hidden tabs left out).
  tabs = {}
  MW.tabByName, MW.groupLabels, MW.sideTop = {}, {}, sideTop
  local i = 0
  for gi, grp in ipairs(TAB_GROUPS) do
   local gl = W.Text(sideTop, 9, 0.5, 0.5, 0.55)
   gl:SetText(grp[1]:upper())
   MW.groupLabels[gi] = gl
   for _, name in ipairs(grp[2]) do
    i = i + 1
    local b = CreateFrame("Button", nil, win)
    b.name = name
    b:SetSize(SIDEBAR - 1, 23)
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetSize(18, 18)
    ic:SetPoint("LEFT", 20, 0)
    ic:SetTexture(NAV[name][1])
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ic:SetDesaturated(true)
    ic:SetAlpha(0.85)
    b.text = W.Text(b, 13)
    b.text:SetPoint("LEFT", ic, "RIGHT", 12, 0)
    T.SetText(b.text, name)
    if name == "Guides" then
      local beta = W.Text(b, 9, 0.6, 0.6, 0.65)
      beta:SetPoint("LEFT", b.text, "RIGHT", 6, 0)
      beta:SetText("BETA")
      b.badge = beta
    end
    b.icon = ic
    T.NavButton(b)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(_, button)
      if button == "RightButton" then MW.TogglePinTab(name) else selectTab(name) end
    end)
    b:HookScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(name, 1, 0.82, 0)
      if NAV[name][2] then GameTooltip:AddLine(NAV[name][2], 1, 1, 1, true) end
      GameTooltip:AddLine(MW.IsPinnedTab(name) and "Right-click: unpin" or "Right-click: pin to the top", 0.6, 0.8, 1)
      GameTooltip:Show()
    end)
    b:HookScript("OnLeave", GameTooltip_Hide)
    tabs[i] = b
    MW.tabByName[name] = b
   end
  end
  MW.pinLabel = W.Text(sideTop, 9, 0.5, 0.5, 0.55)
  MW.pinLabel:SetText("PINNED")
  MW.LayoutSidebar()
  local version = ns.VERSION
  local ver = W.Text(sideTop, 10, 0.5, 0.5, 0.55)
  ver:SetPoint("BOTTOMLEFT", 16, 12)
  ver:SetText("v" .. (version or "?"))

  -- Header: tab name, what the tab shows, and the window controls.
  win.title = W.Text(win, 24, 1, 1, 1)
  win.title:SetPoint("TOPLEFT", SIDEBAR + 20, -20)
  win.subtitle = W.Text(win, 12, 0.7, 0.7, 0.74)
  win.subtitle:SetPoint("TOPLEFT", win.title, "BOTTOMLEFT", 1, -6)
  local headLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  headLine:SetHeight(1)
  headLine:SetPoint("TOPLEFT", SIDEBAR + 1, -78)
  headLine:SetPoint("TOPRIGHT", -1, -78)

  local close = W.Button(win, 30, "X", function() win:Hide() end)
  close:SetPoint("TOPRIGHT", -14, -14)
  local gear = W.Button(win, 84, "Options", function() ns.Options.Open() end)
  gear:SetPoint("RIGHT", close, "LEFT", -6, 0)

  -- Which character's data the window shows.
  win.charPick = W.Dropdown(win, 200, ns.Data.Characters(), function() return ns.ViewKey() end, function(v)
    ns.db.settings.viewChar = (v ~= ns.charKey) and v or nil
    MW.Refresh()
  end)
  win.charPick:SetHeight(30)
  win.charPick:SetPoint("RIGHT", gear, "LEFT", -6, 0)

  -- Notices: the best moves now and the alerts you missed.
  win.bell = W.Button(win, 84, "Alerts", function() MW.ToggleNotices() end)
  win.bell:SetPoint("RIGHT", win.charPick, "LEFT", -6, 0)
  -- Back to the tab you came from.
  win.back = W.Button(win, 30, "", function() MW.Back() end)
  win.back:SetPoint("RIGHT", win.bell, "LEFT", -6, 0)
  win.back.icon = win.back:CreateTexture(nil, "ARTWORK")
  win.back.icon:SetSize(14, 14)
  win.back.icon:SetPoint("CENTER")
  UI.C.SetIcon(win.back.icon, "back")
  win.back:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Back", 1, 0.82, 0)
    GameTooltip:AddLine(#trail > 0 and ("To " .. trail[#trail] .. ". Mouse button 4 on an empty part of the window does the same.") or "Nowhere to go back to yet.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  win.back:HookScript("OnLeave", GameTooltip_Hide)
  win:HookScript("OnMouseUp", function(_, button)
    if button == "Button4" then MW.Back() end
  end)
  paintBack()
  win.bell:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Alerts and best moves", 1, 0.82, 0)
    GameTooltip:AddLine("What to do next, and the last " .. ns.Advisor.MAX_ALERTS .. " popups Ledger showed.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  win.bell:SetScript("OnLeave", GameTooltip_Hide)
  win.charPick:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Character", 1, 0.82, 0)
    GameTooltip:AddLine("Every tab shows this character's data. Account totals and best farm cover all characters.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  win.charPick:SetScript("OnLeave", GameTooltip_Hide)

  -- Stat cards
  cards = {}
  local labels = { "Gold / hour", "Today", "This week", "This month", "Lifetime" }
  for i, label in ipairs(labels) do
    local c = CreateFrame("Frame", nil, win, "BackdropTemplate")
    c:SetHeight(48)
    W.Box(c, nil, "card")
    c.label = W.Text(c, 10, 0.62, 0.62, 0.66)
    c.label:SetPoint("TOPLEFT", 10, -8)
    c.label:SetText(label:upper())
    c.value = W.Text(c, 15, 1, 1, 1)
    c.value:SetPoint("BOTTOMLEFT", 10, 8)
    c.value:SetPoint("RIGHT", -6, 0)
    -- How the number is counted, and pinning it to the HUD.
    local src = ({ "gph", "today", "week", "month", "lifetime" })[i]
    c:EnableMouse(true)
    c:SetScript("OnEnter", function(self)
      local def = ns.HUD and ns.HUD.BY_ID[src]
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
      GameTooltip:AddLine(label, 1, 0.82, 0)
      if def then GameTooltip:AddLine(def.tip, 1, 1, 1, true) end
      GameTooltip:AddLine(ns.HUD and ns.HUD.Has(src) and "Right-click: take it off the HUD" or "Right-click: pin it to the HUD", 0.6, 0.8, 1)
      GameTooltip:Show()
    end)
    c:SetScript("OnLeave", GameTooltip_Hide)
    c:SetScript("OnMouseUp", function(self, button)
      if button == "RightButton" and ns.HUD then
        local on = ns.HUD.TogglePin(src)
        ns.Print(label .. (on and " is on the HUD now." or " is off the HUD."))
        GameTooltip:Hide()
      end
    end)
    cards[i] = c
  end

  -- List
  list = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
  list:SetPoint("TOPLEFT", LEFT, -TOP)
  list:SetPoint("BOTTOMRIGHT", -RIGHT, FOOT + 6)
  list.child = CreateFrame("Frame", nil, list)
  list.child:SetSize(win:GetWidth() - LEFT - RIGHT, 1)
  list:SetScrollChild(list.child)

  -- Items tab: one search box.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.itemBar = bar
    local box = CreateFrame("EditBox", nil, bar)
    ns.Theme.Edit(box)
    box:SetSize(280, 26)
    box:SetPoint("LEFT", 0, 0)
    UI.W.Box(box)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    local hint = UI.Text(box, "GameFontDisableSmall")
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText("Search items on all characters")
    MW.itemBox = box
    box:SetScript("OnTextChanged", function(self)
      local t = self:GetText() or ""
      hint:SetShown(t == "")
      MW.itemUI.search = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
      render()
    end)
    box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    -- Sell list: what to sell where, for all characters or the one you view.
    local sellChip, mineChip
    local function paint()
      paintChip(sellChip, sellUI.on)
      paintChip(mineChip, sellUI.mine)
      mineChip:SetShown(sellUI.on)
      hint:SetText(sellUI.on and "Filter the sell list" or "Search items on all characters")
    end
    sellChip = barChip(bar, "Sell list", function() sellUI.on = not sellUI.on paint() render() end)
    sellChip:SetPoint("LEFT", box, "RIGHT", 8, 0)
    mineChip = barChip(bar, "This character only", function() sellUI.mine = not sellUI.mine paint() render() end)
    mineChip:SetPoint("LEFT", sellChip, "RIGHT", 6, 0)
    MW.SetSellList = function(on) sellUI.on = on and true or false paint() end
    paint()
  end

  -- Sales tab: sales, your auctions, insights.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.salesBar = bar
    local chips, prev = {}, nil
    local function paint() for mode, c in pairs(chips) do paintChip(c, salesUI.mode == mode) end end
    for _, m in ipairs({ { "sales", "Sales" }, { "auctions", "Your auctions" }, { "insights", "Insights" } }) do
      local c = barChip(bar, m[2], function() salesUI.mode = m[1] paint() list:SetVerticalScroll(0) render() end)
      if prev then c:SetPoint("LEFT", prev, "RIGHT", 6, 0) else c:SetPoint("LEFT", 0, 0) end
      chips[m[1]], prev = c, c
    end
    MW.SetSalesMode = function(mode) if chips[mode] then salesUI.mode = mode paint() end end
    paint()
  end

  -- Goals tab: gold amount, optional days, optional note, and two Add buttons.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.goalBar = bar
    local function input(width, hintText, anchor, isText)
      local box = CreateFrame("EditBox", nil, bar)
      ns.Theme.Edit(box)
      box:SetSize(width, 26)
      if anchor then box:SetPoint("LEFT", anchor, "RIGHT", 6, 0) else box:SetPoint("LEFT", 0, 0) end
      W.Box(box)
      box:SetFontObject(GameFontHighlightSmall)
      box:SetTextInsets(8, 8, 0, 0)
      box:SetAutoFocus(false)
      if not isText and box.SetNumeric then box:SetNumeric(true) end
      if box.SetMaxLetters then box:SetMaxLetters(isText and ns.Goals.NOTE_LETTERS or 9) end
      local hint = W.Text(box, 11, 0.5, 0.5, 0.55)
      hint:SetPoint("LEFT", 8, 0)
      hint:SetPoint("RIGHT", -8, 0) -- cut with ... when the box is narrow
      hint:SetText(hintText)
      box:SetScript("OnTextChanged", function(self) hint:SetShown((self:GetText() or "") == "") end)
      box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
      box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
      box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
      box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
      return box
    end
    local amount = input(130, "Gold, e.g. 5000")
    local days = input(100, "Days (optional)", amount)
    local note = input(180, "Note (optional), e.g. Dual spec", days, true)
    MW.goalInputs = { amount = amount, days = days, note = note }
    local function add(scope)
      local n = tonumber(amount:GetText() or "")
      if not n or n <= 0 then ns.Print("Type the gold amount for the goal first.") return end
      ns.Goals.Add(n, scope, tonumber(days:GetText() or ""), note:GetText())
      amount:SetText("") days:SetText("") note:SetText("")
      amount:ClearFocus() days:ClearFocus() note:ClearFocus()
      render()
    end
    MW.AddGoal = add
    local all = W.Button(bar, 160, "Add for all characters", function() add("account") end, true)
    all:SetHeight(26)
    all:SetPoint("LEFT", note, "RIGHT", 6, 0)
    local mine = W.Button(bar, 160, "Add for this character", function() add(ns.charKey) end)
    mine:SetHeight(26)
    mine:SetPoint("LEFT", all, "RIGHT", 6, 0)
    -- The five controls share the row, so they always fit the window: the
    -- buttons fit their labels, the number boxes take a fixed share and the
    -- note gets the rest.
    function MW.LayoutGoalBar()
      local avail = (win:GetWidth() or WIDTH) - LEFT - RIGHT - 4 * 6
      local label = math.max(tonumber((all.text:GetStringWidth())) or 0, tonumber((mine.text:GetStringWidth())) or 0)
      local bw = math.floor(math.min(math.max(label + 24, 150), 190))
      local aw = math.floor(math.min(math.max(avail * 0.17, 90), 160))
      local dw = math.floor(math.min(math.max(avail * 0.13, 80), 120))
      local nw = math.floor(math.min(math.max(avail - aw - dw - 2 * bw, 80), 360))
      amount:SetWidth(aw) days:SetWidth(dw) note:SetWidth(nw) all:SetWidth(bw) mine:SetWidth(bw)
    end
    MW.LayoutGoalBar()
  end

  -- Guides tab: search, "fits this character", New guide, Import.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.guideBar = bar
    local box = CreateFrame("EditBox", nil, bar)
    ns.Theme.Edit(box)
    box:SetSize(220, 26)
    box:SetPoint("LEFT", 0, 0)
    W.Box(box)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    local hint = W.Text(box, 11, 0.5, 0.5, 0.55)
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText("Search guides or zones")
    MW.guideBox = box
    box:SetScript("OnTextChanged", function(self)
      local t = self:GetText() or ""
      hint:SetShown(t == "")
      guideUI.search = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
      render()
    end)
    box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
    box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
    local fits = CreateFrame("Button", nil, bar)
    fits:SetHeight(26)
    W.Box(fits, 0.6, "button")
    fits.text = W.Text(fits, 11, 0.75, 0.75, 0.75, "CENTER")
    fits.text:SetPoint("CENTER")
    fits.text:SetText("Fits this character")
    fits:SetWidth((fits.text:GetStringWidth() or 100) + 22)
    fits:SetPoint("LEFT", box, "RIGHT", 8, 0)
    local function paint()
      if guideUI.fits then
        fits:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
        fits:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
        fits.text:SetTextColor(1, 0.9, 0.7)
      else
        fits:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
        fits:SetBackdropBorderColor(1, 1, 1, 0.14)
        fits.text:SetTextColor(0.75, 0.75, 0.75)
      end
    end
    fits:SetScript("OnClick", function() guideUI.fits = not guideUI.fits paint() render() end)
    paint()
    local import = W.Button(bar, 90, "Import", function() ns.GuideEditor.Import() end)
    import:SetHeight(26)
    import:SetPoint("RIGHT", 0, 0)
    local new = W.Button(bar, 110, "New guide", function()
      local map = C_Map and C_Map.GetBestMapForUnit and ns.Safe(C_Map.GetBestMapForUnit("player"))
      ns.GuideEditor.Open({ kind = "farm", map = map })
    end, true)
    new:SetHeight(26)
    new:SetPoint("RIGHT", import, "LEFT", -6, 0)
  end

  -- Crafting toolbar: search box, profession chips, "worth crafting" chip.
  local tb = CreateFrame("Frame", nil, win)
  tb:SetPoint("TOPLEFT", LEFT, -TOP)
  tb:SetPoint("TOPRIGHT", -RIGHT, -TOP)
  tb:SetHeight(26)
  tb:Hide()
  MW.toolbar = tb
  local search = CreateFrame("EditBox", nil, tb)
  ns.Theme.Edit(search)
  search:SetSize(170, 26)
  search:SetPoint("LEFT", 0, 0)
  W.Box(search)
  search:SetFontObject(GameFontHighlightSmall)
  search:SetTextInsets(22, 8, 0, 0)
  search:SetAutoFocus(false)
  local mag = search:CreateTexture(nil, "OVERLAY")
  mag:SetSize(12, 12)
  mag:SetPoint("LEFT", 6, 0)
  mag:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
  mag:SetVertexColor(0.7, 0.7, 0.7)
  local hintText = UI.Text(search, "GameFontDisableSmall")
  hintText:SetPoint("LEFT", 22, 0)
  hintText:SetText("Search crafts")
  search:SetScript("OnTextChanged", function(self)
    local t = self:GetText() or ""
    hintText:SetShown(t == "")
    craft.search = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
    render()
  end)
  search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  search:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
  search:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)

  local chips, chipKey = {}, nil
  local function styleChip(c, on)
    if on then
      c:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
      c:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
      c.text:SetTextColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3])
    else
      c:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
      c:SetBackdropBorderColor(1, 1, 1, 0.14)
      c.text:SetTextColor(0.75, 0.75, 0.75)
    end
  end
  local function chip(label, onClick)
    local c = CreateFrame("Button", nil, tb)
    c:SetHeight(26)
    W.Box(c, 0.6, "button")
    c.text = W.Text(c, 11, 0.75, 0.75, 0.75, "CENTER")
    c.text:SetPoint("CENTER")
    c.text:SetText(label)
    c:SetWidth(math.max((c.text:GetStringWidth() or 40) + 18, 40))
    c:SetScript("OnClick", onClick)
    return c
  end
  local good = chip("Worth crafting", function(self)
    craft.onlyGood = not craft.onlyGood
    styleChip(self, craft.onlyGood)
    render()
  end)
  styleChip(good, false)
  local everyone = chip("All characters", function(self)
    craft.allChars = not craft.allChars
    styleChip(self, craft.allChars)
    render()
  end)
  styleChip(everyone, false)

  -- Flow layout: search box, then chips; wrap to a new line when full.
  local function layoutToolbar()
    local width = win:GetWidth() - LEFT - RIGHT
    local items = { search }
    for _, c in ipairs(chips) do items[#items + 1] = c end
    items[#items + 1] = good
    items[#items + 1] = everyone
    local x, y = 0, 0
    for i, f in ipairs(items) do
      local w = f:GetWidth()
      if i > 1 and x + w > width then x, y = 0, y - 30 end
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", tb, "TOPLEFT", x, y)
      x = x + w + (i == 1 and 8 or 4)
    end
    MW.toolbarH = -y + 26
    tb:SetHeight(MW.toolbarH)
    if activeTab == "Crafting" then MW.listTop = TOP + MW.toolbarH + 8 list:SetPoint("TOPLEFT", LEFT, -MW.listTop) end
  end
  MW.LayoutToolbar = layoutToolbar

  function MW.SetCraftProfessions(profs)
    local key = table.concat(profs, "|")
    if key == chipKey then
      for _, c in ipairs(chips) do styleChip(c, c.value == craft.profession) end
      return
    end
    chipKey = key
    for _, c in ipairs(chips) do c:Hide() end
    wipe(chips)
    local values = { "All" }
    for _, p in ipairs(profs) do values[#values + 1] = p end
    local prev
    for _, v in ipairs(values) do
      local c = chip(v, function(self) craft.profession = self.value render() end)
      c.value = v
      prev = c
      chips[#chips + 1] = c
    end
    local known = {}
    for _, p in ipairs(profs) do known[p] = true end
    if craft.profession ~= "All" and not known[craft.profession] then craft.profession = "All" end
    for _, c in ipairs(chips) do styleChip(c, c.value == craft.profession) end
    layoutToolbar()
  end

  -- Footer
  local footLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  footLine:SetHeight(1)
  footLine:SetPoint("BOTTOMLEFT", SIDEBAR + 1, FOOT)
  footLine:SetPoint("BOTTOMRIGHT", -1, FOOT)
  local reset = W.Button(win, 120, "New session", function() ns.Session.Reset() render() end)
  reset:SetPoint("BOTTOMLEFT", LEFT, 13)
  local pause = W.Button(win, 100, "Pause", function() ns.Session.TogglePause() render() end)
  pause:SetPoint("LEFT", reset, "RIGHT", 6, 0)
  win.pause = pause
  -- Only time inside a farm session counts toward the Farms tab.
  local farm = W.Button(win, 160, "Start farm session", function() ns.Segments.ToggleFarm() render() end, true)
  farm:SetPoint("LEFT", pause, "RIGHT", 6, 0)
  win.farm = farm
  farm:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Farm session", 1, 0.82, 0)
    GameTooltip:AddLine("Start one when you begin farming and stop it when you are done. Only that time and loot count toward your farms and best farm, so questing and leveling stay out of it.", 1, 1, 1, true)
    GameTooltip:AddLine("Your normal session keeps running either way.", 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end)
  farm:HookScript("OnLeave", GameTooltip_Hide)
  local share = W.Button(win, 110, "Share card", function() ns.ShareCard.Toggle() end)
  share:SetPoint("LEFT", farm, "RIGHT", 6, 0)
  share:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Share card", 1, 0.82, 0)
    GameTooltip:AddLine("A summary of today, this week, this month or this session, made for screenshots. Take picture hides everything else for a moment.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  share:HookScript("OnLeave", GameTooltip_Hide)
  local hint = W.Text(win, 11, 0.5, 0.5, 0.55, "RIGHT")
  local prices = {}
  if ns.Prices.HasTSM() then prices[#prices + 1] = "TSM" end
  if ns.Prices.HasAuctionator() then prices[#prices + 1] = "Auctionator" end
  hint:SetText((#prices > 0 and ("Prices: " .. table.concat(prices, ", ")) or "Prices: vendor only") .. "   /loa help")

  -- Resizing: drag the bottom-right corner.
  local function layoutCards()
    local cardW = (win:GetWidth() - LEFT - RIGHT - (#cards - 1) * 8) / #cards
    for i, c in ipairs(cards) do
      c:SetWidth(cardW)
      c:ClearAllPoints()
      c:SetPoint("TOPLEFT", LEFT + (i - 1) * (cardW + 8), -88)
    end
  end
  win:SetResizable(true)
  if win.SetResizeBounds then win:SetResizeBounds(MIN_W, MIN_H, 1600, 1200)
  elseif win.SetMinResize then win:SetMinResize(MIN_W, MIN_H) win:SetMaxResize(1600, 1200) end
  local grip = CreateFrame("Button", nil, win)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    win:StopMovingOrSizing()
    ns.db.winSize = { math.floor(win:GetWidth() + 0.5), math.floor(win:GetHeight() + 0.5) }
    local point, _, rel, x, y = win:GetPoint()
    ns.db.winPos = { point, rel, x, y }
    render()
  end)
  grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Drag to resize", 1, 0.82, 0)
    GameTooltip:AddLine("Right-click to reset the size", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", GameTooltip_Hide)
  grip:RegisterForClicks("RightButtonUp")
  grip:SetScript("OnClick", function()
    ns.db.winSize = nil
    win:SetSize(WIDTH, HEIGHT)
  end)
  win.ResetSize = function() ns.db.winSize = nil win:SetSize(WIDTH, HEIGHT) end
  win:SetScript("OnSizeChanged", function()
    layoutCards()
    MW.LayoutSidebar()
    if MW.views[activeTab] and win:IsShown() then render() else fitList(list.child:GetHeight() or 0) end
    MW.LayoutGoalBar()
    layoutToolbar()
  end)
  layoutCards()
  layoutToolbar()
  hint:ClearAllPoints()
  hint:SetPoint("BOTTOMRIGHT", -26, 22)
  hint:SetPoint("LEFT", share, "RIGHT", 12, 0) -- cut with ... when the window is narrow
  hint:SetWordWrap(false)

  win:SetScript("OnShow", render)
  win:Hide()
  win:SetScale(ns.FitScale(WIDTH, HEIGHT, ns.db.settings.winScale or 1))
  -- Start tab: a fixed one, or the one you had open last.
  local st = ns.db.settings.startTab
  if st == "last" then st = ns.db.settings.lastTab end
  if st and MW.tabByName[st] and not hidden()[st] then activeTab = st end
  if hidden()[activeTab] then
    for _, n in ipairs(TAB_ORDER) do if not hidden()[n] then activeTab = n break end end
  end
  selectTab(activeTab)
end

function MW.ApplyScale()
  if not win then return end
  local eff = win:GetEffectiveScale()
  local left, top = win:GetLeft(), win:GetTop()
  win:SetScale(ns.FitScale(WIDTH, HEIGHT, ns.db.settings.winScale or 1))
  if left and top then
    local k = eff / win:GetEffectiveScale()
    win:ClearAllPoints()
    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * k, top * k)
  end
end
-- The screen or the game's UI scale changed: fit again.
ns:On("UI_SCALE_CHANGED", function() MW.ApplyScale() if ns.Options and ns.Options.ApplyScale then ns.Options.ApplyScale() end end)
ns:On("DISPLAY_SIZE_CHANGED", function() MW.ApplyScale() if ns.Options and ns.Options.ApplyScale then ns.Options.ApplyScale() end end)

-- See-through while you move, so the window does not hide the world.
local faded = false
ns:Listen("READY", function()
  ns.Ticker(0.2, function()
    if not (win and win:IsShown()) then return end
    local s = ns.db.settings
    local moving = s.fadeMoving and GetUnitSpeed and (GetUnitSpeed("player") or 0) > 0 and not ns.MouseOver(win)
    if moving then win:SetAlpha(s.fadeAlpha or 0.35) faded = true
    elseif faded then win:SetAlpha(1) faded = false end
  end)
end)

---------------------------------------------------------------------------
-- Notices panel (under the Alerts button)
---------------------------------------------------------------------------
local notices
local NROWS = 16
local function ago(t)
  local d = time() - t
  if d < 60 then return "now" end
  if d < 3600 then return math.floor(d / 60) .. "m" end
  if d < 86400 then return math.floor(d / 3600) .. "h" end
  return math.floor(d / 86400) .. "d"
end
local function fillNotices()
  local W, Adv = UI.W, ns.Advisor
  local y = -12
  local rows = notices.rows
  local n = 0
  local function row(icon, a, b, onClick)
    n = n + 1
    local r = rows[n]
    if not r then
      r = CreateFrame("Button", nil, notices)
      r:SetSize(360, 34)
      r.icon = r:CreateTexture(nil, "ARTWORK") r.icon:SetSize(22, 22) r.icon:SetPoint("LEFT", 8, 0)
      r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      r.a = W.Text(r, 12, 0.92, 0.92, 0.93) r.a:SetPoint("TOPLEFT", 38, -3) r.a:SetPoint("RIGHT", -40, 0)
      r.b = W.Text(r, 11, 0.6, 0.6, 0.64) r.b:SetPoint("TOPLEFT", 38, -18) r.b:SetPoint("RIGHT", -8, 0)
      r.t = W.Text(r, 10, 0.46, 0.46, 0.5, "RIGHT") r.t:SetPoint("TOPRIGHT", -8, -4)
      local hl = W.Flat(r, "BACKGROUND", 1, 1, 1, 0.04) hl:SetAllPoints() hl:Hide()
      r:SetScript("OnEnter", function() hl:Show() end)
      r:SetScript("OnLeave", function() hl:Hide() end)
      rows[n] = r
    end
    r.icon:SetTexture(icon or "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
    r.a:SetText(a or "")
    r.b:SetText(b or "")
    r.t:SetText("")
    r:SetScript("OnClick", onClick)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 8, y)
    r:Show()
    y = y - 36
    return r
  end
  local function head(text)
    local h = notices.heads[text]
    if not h then h = W.Text(notices, 10, 0.62, 0.62, 0.66) notices.heads[text] = h h:SetText(text:upper()) end
    h:ClearAllPoints() h:SetPoint("TOPLEFT", 16, y) h:Show()
    y = y - 18
  end
  head("Best moves now")
  local moves = Adv.Moves(true)
  if #moves == 0 then row(nil, "Nothing needs you right now", "Bags, cooldowns, mail, sales and goals all look fine.")
  else for i = 1, math.min(3, #moves) do
    local m = moves[i]
    row(m.icon, m.text, "Click to go there", function() Adv.Go(m) notices:Hide() end)
  end end
  y = y - 6
  head("Alerts")
  local list = Adv.Alerts()
  if #list == 0 then row(nil, "No alerts yet", "Popups such as big drops, goals and new standings show up here.") end
  for i = 1, math.min(#list, NROWS - n) do
    local a = list[i]
    local r = row(a.icon, a.title, a.text)
    r.t:SetText(ago(a.t))
  end
  for i = n + 1, #rows do rows[i]:Hide() end
  notices:SetHeight(-y + 10)
  Adv.MarkRead()
end
function MW.ToggleNotices()
  if not win then return end
  if not notices then
    notices = CreateFrame("Frame", nil, win, "BackdropTemplate")
    notices:SetWidth(376)
    notices:SetFrameStrata("DIALOG")
    UI.Panel(notices)
    notices:SetPoint("TOPRIGHT", win.bell, "BOTTOMRIGHT", 0, -4)
    notices.rows, notices.heads = {}, {}
    notices:Hide()
    notices:SetScript("OnShow", fillNotices)
    local clear = UI.W.Button(notices, 60, "Clear", function() ns.Advisor.Clear() fillNotices() end)
    clear:SetHeight(20)
    clear:SetPoint("TOPRIGHT", -8, -8)
  end
  notices:SetShown(not notices:IsShown())
end
local function paintBell()
  if not (win and win.bell) then return end
  local n = ns.Advisor.Unread()
  win.bell.text:SetText(n > 0 and ("Alerts  " .. n) or "Alerts")
  local A = UI.W.ACCENT
  if n > 0 then win.bell:SetBackdropBorderColor(A[1], A[2], A[3], 0.8) else win.bell:SetBackdropBorderColor(1, 1, 1, 0.14) end
end
MW.PaintBell = paintBell
ns:Listen("ALERTS", paintBell)

-- Open a tab with its search box filled in (Search everything).
function MW.ShowSearch(tab, text)
  MW.Show(tab)
  local box = (tab == "Items" and MW.itemBox) or (tab == "Guides" and MW.guideBox)
  if box then box:SetText(text or "") end
end

function MW.Toggle()
  if not win then build() end
  win:SetShown(not win:IsShown())
end

function MW.Frame() return win end

-- Back to the tab you were on before this one; false when there is none.
function MW.Back()
  local name = table.remove(trail)
  while name and not NAV[name] do name = table.remove(trail) end
  if not name then paintBack() return false end
  goingBack = true
  local ok, err = pcall(selectTab, name)
  goingBack = false
  paintBack()
  if not ok then ns.LogError(err, "back") end
  return ok
end
function MW.Trail() return trail end
function MW.Current() return activeTab end

function MW.Show(tab)
  if not win then build() end
  win:Show()
  if tab then selectTab(tab) end
end

-- Keep the window live without rebuilding on every event.
local dirty = false
local function markDirty() dirty = true end
for _, msg in ipairs({ "MONEY", "LOOT_ITEM", "XP", "SESSION_RESET", "SEGMENT_END", "SALE", "CRAFTED", "CRAFTING_UPDATED", "STATS_IMPORTED", "PVP_MATCH", "WEALTH", "SESSION_PAUSE", "INVENTORY", "COOLDOWNS", "GOALS", "FLIPS", "FARM_SESSION", "GUIDES", "TRACKER", "FARM_TARGET", "AUCTIONS", "SELLLIST", "TRENDS", "REPUTATION", "CHARACTERS", "QUESTS", "WISHLIST", "BIS" }) do ns:Listen(msg, markDirty) end
ns:Listen("READY", function()
  ns.Ticker(1, function()
    if win and win:IsShown() and (dirty or activeTab == "Session") then dirty = false render() end
  end)
end)
