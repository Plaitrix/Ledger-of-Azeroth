-- Small comforts: the quick menu (minimap button and data feed right-click),
-- the once-a-day login summary, and a data feed for Titan Panel, ElvUI,
-- Bazooka and other LibDataBroker bars (only when one of them brought the
-- library; Ledger does not ship it).
local _, ns = ...
local Co = {}
ns.Comfort = Co

---------------------------------------------------------------------------
-- Quick menu
---------------------------------------------------------------------------
function Co.QuickItems()
  local S = ns.db.settings
  local items = { { title = "Ledger of Azeroth" } }
  items[#items + 1] = { text = "Open the ledger", fn = function() ns.MainWindow.Toggle() end }
  items[#items + 1] = { text = "Options", fn = function() ns.Options.Open() end }
  items[#items + 1] = { text = "Search everything", fn = function() if ns.Search then ns.Search.Toggle() end end }
  items[#items + 1] = { sep = true }
  local Seg = ns.Segments
  if Seg then
    items[#items + 1] = { text = Seg.Farming() and "Stop the farm session" or "Start a farm session", fn = function()
      Seg.ToggleFarm() ns.SafeRefresh() end }
  end
  items[#items + 1] = { text = "Pause the session", checked = ns.Session.paused and true or false, fn = function()
    ns.Session.TogglePause() ns.SafeRefresh() end }
  items[#items + 1] = { sep = true }
  items[#items + 1] = { text = "HUD bar", checked = S.hud and true or false, fn = function() ns.SetHUDShown(not S.hud) end }
  if ns.HUD and ns.HUD.OpenEditor then
    items[#items + 1] = { text = "Change the HUD", fn = function() ns.HUD.OpenEditor() end }
  end
  local pinsOn = S.pinsWorld or S.pinsMinimap
  items[#items + 1] = { text = "Map pins", checked = pinsOn and true or false, fn = function()
    S.pinsWorld, S.pinsMinimap = not pinsOn, not pinsOn
    if ns.Pins then ns.Pins.Refresh() end
  end }
  local quiet = (S.quietUntil or 0) > ns.Time()
  items[#items + 1] = { text = quiet and "Alerts on again" or "Quiet for 30 minutes", checked = quiet, fn = function()
    ns.Sound.QuietFor(quiet and 0 or 30) ns.Print(ns.Sound.QuietText()) end }
  if ns.Undo and ns.Undo.Has() then
    items[#items + 1] = { sep = true }
    items[#items + 1] = { text = "Undo the last delete", fn = function() ns.Undo.Undo() end }
  end
  return items
end

function Co.QuickMenu(anchor)
  if ns.Menu then ns.Menu.Open(anchor, Co.QuickItems()) end
end

---------------------------------------------------------------------------
-- Login summary: one chat line about yesterday, at the first login of a day
---------------------------------------------------------------------------
local function farmsOn(dayKey)
  local best
  for _, r in ipairs(ns.db.farmSessions or {}) do
    if r.t and ns.DayKey(r.t) == dayKey and (r.duration or 0) >= 600 then
      local gph = ((r.coin or 0) + (r.value or 0)) / r.duration * 3600
      if not best or gph > best.gph then best = { gph = gph, zone = r.zone } end
    end
  end
  return best
end

function Co.SummaryText(now)
  now = now or ns.Time()
  local yKey = ns.DayKey(now - 86400)
  local L = ns.Ledger
  local mine = L.TotalsOf({ yKey }, ns.char)
  local all = L.TotalsOf({ yKey }, nil)
  local farm = farmsOn(yKey)
  if (mine.income or 0) == 0 and (mine.expense or 0) == 0 and (all.income or 0) == 0 and not farm then return nil end
  local parts = { "yesterday " .. ns.UI.SignedMoney(mine.net or 0) }
  local others = 0
  for key in pairs(ns.db.chars) do if key ~= ns.charKey then others = others + 1 end end
  if others > 0 and (all.net or 0) ~= (mine.net or 0) then
    parts[#parts + 1] = "(" .. ns.UI.SignedMoney(all.net or 0) .. " on all characters)"
  end
  local line = table.concat(parts, " ") .. "."
  if farm then
    line = line .. " Best farm: " .. (farm.zone or "unknown zone") .. ", " .. ns.FormatMoney(farm.gph, true) .. "/h."
  end
  return line
end

function Co.LoginSummary(force)
  local S = ns.db.settings
  if not force and S.loginSummary == false then return end
  local today = ns.DayKey(ns.Time())
  if not force and S.summaryDay == today then return end
  local line = Co.SummaryText()
  S.summaryDay = today
  if line then ns.Print(line) elseif force then ns.Print("Nothing was recorded yesterday.") end
end

---------------------------------------------------------------------------
-- Data feed (LibDataBroker)
---------------------------------------------------------------------------
local feed
local function feedText()
  local today = ns.Ledger.Totals("day", nil, true)
  local gph = ns.Session.GoldPerHour()
  local t = ns.UI.SignedMoney(today.net or 0)
  if gph and gph > 0 then t = t .. "  " .. ns.FormatMoney(gph, true) .. "/h" end
  return t
end

function Co.Feed() return feed end

function Co.StartFeed()
  if feed then return feed end
  local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
  if not LDB then return nil end
  feed = LDB:NewDataObject("Ledger of Azeroth", {
    type = "data source",
    label = "Ledger",
    text = "Ledger",
    icon = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon",
    OnClick = function(frame, button)
      if button == "RightButton" then Co.QuickMenu(frame) else ns.MainWindow.Toggle() end
    end,
    OnTooltipShow = function(tt)
      tt:AddLine("Ledger of Azeroth", 1, 0.82, 0)
      local today = ns.Ledger.Totals("day", nil, true)
      tt:AddDoubleLine("Today", ns.UI.SignedMoney(today.net or 0), 0.8, 0.8, 0.8)
      tt:AddDoubleLine("Gold per hour", ns.FormatMoney(ns.Session.GoldPerHour(), true) .. "/h", 0.8, 0.8, 0.8)
      tt:AddLine(" ")
      tt:AddLine("Left-click: open the ledger", 1, 1, 1)
      tt:AddLine("Right-click: quick menu", 1, 1, 1)
    end,
  })
  if not feed then return nil end
  local function tick()
    if not ns.simulating then
      local ok, text = pcall(feedText)
      if ok then feed.text = text end
    end
  end
  tick()
  if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(5, tick) end
  return feed
end

ns:Listen("READY", function()
  C_Timer.After(8, function() pcall(Co.LoginSummary) end)
  Co.StartFeed()
  -- Bars that load their library late still get the feed.
  C_Timer.After(10, Co.StartFeed)
end)

---------------------------------------------------------------------------
-- Checks: a simulator scenario and test lab rows (see CONTRIBUTING.md)
---------------------------------------------------------------------------
ns:Listen("READY", function()
  if ns.Sim and not Co.simAdded then
    Co.simAdded = true
    ns.Sim.Add("undo", "Undo brings back a deleted goal in the same table", { "db.goals" }, function()
      local list = ns.db.goals
      list[#list + 1] = { id = 424242, target = 10000, scope = "account", created = ns.Time() }
      ns.Goals.Remove(424242)
      if not ns.Undo.Undo() then return false, "nothing to undo" end
      if ns.db.goals ~= list or list[#list].id ~= 424242 then return false, "goal not back" end
      return true
    end)
    ns.Sim.Add("ignore", "An ignored item is worth nothing, and counts again after", {}, function()
      local link = "|cffffffff|Hitem:2589::::::::1:::::::|h[Linen Cloth]|h|r"
      ns.SetIgnored(2589, true)
      local v = ns.Prices.Value(link, 5)
      ns.SetIgnored(2589, false)
      if v ~= 0 then return false, "ignored item still worth " .. tostring(v) end
      return true
    end)
  end
  if ns.TestLab and not Co.labAdded then
    Co.labAdded = true
    local L = ns.TestLab
    L.Add("undo", "Undo after a delete", "A test goal is made and deleted; the Undo bar shows for 10 seconds. Press Undo: the goal is back on the Goals tab.", "Delete", function()
      ns.db.goals[#ns.db.goals + 1] = { id = 515151, target = 10000000, scope = "account", created = ns.Time() }
      ns.Goals.Remove(515151)
    end)
    L.Add("itemmenu", "Item right-click menu", "Right-click any item row in the ledger window: link, watch, wish list, sell list, ignore.", "Open", function()
      if ns.MainWindow then ns.MainWindow.Show("Loot") end end)
    L.Add("quickmenu", "Quick menu", "The minimap button's right-click menu opens next to your cursor.", "Open", function() Co.QuickMenu(UIParent) end)
    L.Add("sort", "Sort by a column", "Click a column header on any list: biggest first, smallest first, own order. A small arrow shows it.", nil, nil)
    L.Add("snap", "Windows snap", "Drag the ledger window near the screen edge or the options window: it lines up when you let go.", nil, nil)
    L.Add("quiet", "Quiet mode", "Alerts go quiet for 1 minute: the test alert shows no pop-up and plays no sound, but is in the alert history.", "Quiet", function()
      ns.Sound.QuietFor(1)
      ns.Toast(nil, "Quiet test", "You should not see this pop-up")
      ns.Print(ns.Sound.QuietText())
    end)
    L.Add("yesterday", "Login summary", "One chat line about yesterday (or 'Nothing was recorded yesterday').", "Show", function() Co.LoginSummary(true) end)
    L.Add("feed", "Data feed on your bar", "With Titan Panel, ElvUI or Bazooka: a Ledger entry with today's gold and gold per hour.", nil, nil)
    L.Add("tipowned", "Bag tooltip lines", "Hover an item you sold before: Last sold, and You have with your characters' counts.", nil, nil)
  end
end)
