-- Farms, Runs and Gathering tabs as cards. Farms: the farm session, zones
-- ranked by gold per hour, routes and past farm sessions. Runs: totals,
-- instances, the run history and the loot per boss of the picked run.
-- Gathering: value per gather, node spawns and skinning.
local _, ns = ...
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local GAP = 10
local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
local function perHour(copper) return ns.FormatCoins(copper, true) .. "|cff8d8d96/h|r" end
local function plainLink(link) return type(link) == "string" and link:gsub("%[(.-)%]", "%1") or "?" end
local function itemIcon(link) return link and select(10, ns.GetItemInfo(link)) end

local function byValue(items)
  local arr = {}
  for _, it in pairs(items or {}) do
    local v = ns.Prices.Value(it.link, it.qty)
    arr[#arr + 1] = { link = it.link, qty = it.qty, value = v or 0 }
  end
  table.sort(arr, function(a, b) return a.value > b.value end)
  return arr
end
local function itemRow(it, sub)
  return { gameIcon = itemIcon(it.link) or 134400, name = plainLink(it.link) .. (it.qty > 1 and ("  |cff9a9aa0x" .. it.qty .. "|r") or ""),
    sub = sub, vals = { ns.FormatCoins(it.value) }, link = it.link }
end

-- A wide button in the card style.
local function cardButton(parent, width, text, onClick)
  local b = W.Button(parent, width, text, onClick, true)
  b:SetHeight(26)
  return b
end

-- Two cards side by side when there is room, else one under the other.
local function pair(f, w, y, a, b, fillA, fillB)
  if w >= 600 then
    local bw = math.floor((w - GAP) / 2)
    place(a, f, 0, y)
    place(b, f, bw + GAP, y)
    local h = math.max(fillA(bw), fillB(w - bw - GAP))
    a:SetHeight(h) b:SetHeight(h)
    return h
  end
  place(a, f, 0, y)
  local h1 = fillA(w)
  place(b, f, 0, y + h1 + GAP)
  return h1 + GAP + fillB(w)
end

---------------------------------------------------------------------------
-- Farms
---------------------------------------------------------------------------
local Fm = {}
MW.views.Farms = Fm

function Fm:Build(f)
  self.f = f
  local s = C.Card(f)
  self.session = s
  s.box = C.IconBox(s, 30)
  s.box:SetPoint("TOPLEFT", s, "TOPLEFT", 14, -14)
  s.box:SetIcon("leaf")
  s.cap = C.Label(s)
  s.cap:SetPoint("TOPLEFT", s, "TOPLEFT", 54, -14)
  s.title = W.Text(s, 15, 1, 1, 1)
  s.title:SetPoint("TOPLEFT", s, "TOPLEFT", 54, -28)
  s.tag = C.Tag(s)
  s.minis = C.Minis(s, 4)
  s.bar = C.Bar(s, 8)
  s.barText = W.Text(s, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  s.text = C.Para(s, 12, C.SUB)
  s.toggle = cardButton(s, 150, "Start farm session", function() ns.Segments.ToggleFarm() MW.Refresh() end)
  s.target = cardButton(s, 130, "Set a target", function() StaticPopup_Show("LEDGEROFAZEROTH_FARM_TARGET") end)
  s.target:SetBackdropBorderColor(1, 1, 1, 0.14)
  self.mine = C.Breakdown(f, C.GOLD)
  self.all = C.Breakdown(f, C.GOLD)
  self.routes = C.List(f)
  self.past = C.List(f)
end

local function zoneEntries(list)
  local out = {}
  for i, z in ipairs(list) do
    out[#out + 1] = { icon = (i == 1 and z.qualifies) and "star" or "map", iconColor = (i == 1 and z.qualifies) and C.GOLD or nil,
      name = z.zone .. (z.qualifies and "" or "  |cff8d8d96too short|r"), value = z.qualifies and z.gph or 0,
      side = ns.FormatDuration(z.time):gsub(" %d+s$", ""), text = perHour(z.gph) }
    if #out >= 12 then break end
  end
  return out
end

function Fm:Session(w, y)
  local f, s = self.f, self.session
  place(s, f, 0, y)
  s:SetWidth(w)
  local fs = ns.Segments.Farm()
  local h
  s.toggle:ClearAllPoints()
  s.toggle:SetPoint("TOPRIGHT", s, "TOPRIGHT", -14, -14)
  if fs then
    s.cap:SetText(C.Caption("Farm session", { "running since " .. date("%H:%M", fs.startTime or time()) }))
    local g = fs.guide and ns.Guides.Get(fs.guide)
    s.title:SetText((fs.zone or "Farming") .. (g and ("  |cff8d8d96guide: " .. g.name .. "|r") or ""))
    s.title:SetWidth(w - 54 - 300)
    if fs.paused then
      s.tag:Set(ns.Session.PauseText(), C.COST)
      place(s.tag, s, 54 + C.TextWidth(s.title, 120) + 10, 29)
      s.tag:Show()
    else
      s.tag:Hide()
    end
    s.toggle.text:SetText("Stop farm session")
    s.target:ClearAllPoints()
    s.target:SetPoint("TOPRIGHT", s.toggle, "TOPLEFT", -8, 0)
    s.target:Show()
    place(s.minis, s, 16, 62)
    s.minis:Set(w - 32, {
      { "Time farming", ns.FormatDuration(fs.time) },
      { "Gold + items", ns.FormatCoins(fs.coin + fs.value) },
      { "Per hour", perHour(fs.gph) },
      { "Gathered", tostring(fs.gathers or 0) },
    })
    s.minis:Show()
    h = 62 + C.MINI_H + 10
    local pct, text = ns.Tracker.TargetProgress(fs)
    if pct then
      place(s.bar, s, 16, h)
      s.bar:Set(w - 32, { { pct, pct >= 1 and C.KEPT or C.GOLD } })
      s.bar:Show()
      s.barText:SetText("Target: " .. text .. "  " .. math.floor(pct * 100) .. "%")
      place(s.barText, s, 16, h + 14)
      s.barText:Show()
      h = h + 34
    else
      s.bar:Hide() s.barText:Hide()
    end
    s.text:Hide()
  else
    s.cap:SetText(C.Caption("Farm session"))
    s.title:SetText("Not running")
    s.title:SetWidth(w - 54 - 180)
    s.tag:Hide()
    s.toggle.text:SetText("Start farm session")
    s.target:Hide()
    s.minis:Hide() s.bar:Hide() s.barText:Hide()
    s.text:SetText("Only time and loot inside a farm session count toward the zones below, so questing and leveling stay out of your gold per hour.")
    place(s.text, s, 54, 52)
    h = 52 + s.text.Fit(w - 54 - 16) + 14
    s.text:Show()
  end
  s:SetHeight(h)
  return h
end

function Fm:Render(w)
  local f = self.f
  local y = self:Session(w, 0) + GAP
  local mine, all = ns.Segments.FarmList(ns.ViewKey()), ns.Segments.FarmList()
  y = y + pair(f, w, y, self.mine, self.all,
    function(cw) return self.mine:Set(cw, { "Your zones", { ns.CharLabel(ns.ViewKey()) } }, nil, zoneEntries(mine),
      "Run a farm session for a few minutes in a zone to see it here.") end,
    function(cw) return self.all:Set(cw, { "All characters", { "used for best farm" } }, nil, zoneEntries(all), "Nothing yet.") end) + GAP

  local rows = {}
  local routes = {}
  for _, r in ipairs(ns.Routes.All()) do
    local st = ns.Routes.Stats(r)
    if st then routes[#routes + 1] = { r = r, st = st } end
  end
  table.sort(routes, function(a, b) return a.st.gph > b.st.gph end)
  for _, e in ipairs(routes) do
    rows[#rows + 1] = { icon = "map", name = e.r.name, sub = ns.Routes.MapName(e.r.map) .. "  ·  " .. ns.FormatDuration(e.st.time)
      .. (e.st.bestLap and ("  ·  best lap " .. ns.FormatDuration(e.st.bestLap)) or ""),
      vals = { tostring(e.st.laps), e.st.avgLap and ns.FormatDuration(e.st.avgLap) or "-", perHour(e.st.gph) } }
  end
  if #ns.Routes.All() > 0 then
    place(self.routes, f, 0, y)
    y = y + self.routes:Set(w, { caption = { "Routes", { "while you follow one in a farm session" } },
      cols = { { "Laps", 50 }, { "Avg lap", 80 }, { "Gold / h", 90 } }, rows = rows,
      empty = "Follow a route that shows on your map during a farm session: laps, lap times and gold per hour show up here.", emptyIcon = "map",
      emptyButton = { "Open routes", function()
        if WorldMapFrame and not WorldMapFrame:IsShown() and ToggleWorldMap then pcall(ToggleWorldMap) end
        ns.RoutePanel.Toggle(true)
      end } }) + GAP
    self.routes:Show()
  else
    self.routes:Hide()
  end

  local past = {}
  local function lostSecs(ps) return ns.Logbook and ps.lost and ns.Logbook.LostSecs(ps.lost) or 0 end
  for _, ps in ipairs(ns.db.farmSessions or {}) do
    if ps.char == ns.ViewKey() then
      local g = ps.guide and ns.Guides.Get(ps.guide)
      past[#past + 1] = { icon = "clock", name = ps.zone or "?",
        sub = date("%b %d, %H:%M", ps.t) .. (g and ("  ·  guide: " .. g.name) or "") .. ((ps.gathers or 0) > 0 and ("  ·  " .. ps.gathers .. " gathered") or "")
          .. (lostSecs(ps) >= 60 and ("  ·  " .. ns.FormatDuration(lostSecs(ps)) .. " not farming") or ""),
        vals = { ns.FormatDuration(ps.duration), ns.FormatCoins(ps.coin + ps.value, true), perHour(ps.gph) },
        tip = function(tt)
          local LB = ns.Logbook
          local lost = LB and LB.LostText(ps.lost)
          if lost then tt:AddLine(lost, 1, 1, 1, true) end
          local trip = LB and LB.TripGph(ps)
          if trip then tt:AddLine("Over the whole trip, with the time the clock stood still: " .. ns.FormatMoney(trip, true) .. " an hour.", 1, 0.82, 0, true) end
          tt:AddLine("Click to make a guide from this farm session.", 0.6, 0.6, 0.64, true)
        end,
        onClick = function() ns.GuideEditor.FromFarm(ps) end }
      if #past >= 300 then break end
    end
  end
  place(self.past, f, 0, y)
  y = y + self.past:Set(w, { caption = { "Past farm sessions", { "click one to make a guide from it" } },
    cols = { { "Time", 70 }, { "Gold + items", 96 }, { "Gold / h", 90 } }, rows = past,
    empty = "Farm sessions are saved here when you stop them.", emptyIcon = "leaf",
    emptyButton = not ns.Segments.Farming() and { "Start a farm session", function() ns.Segments.ToggleFarm() MW.Refresh() end } or nil })
  return y + 6
end

---------------------------------------------------------------------------
-- Runs
---------------------------------------------------------------------------
local Rn = {}
MW.views.Runs = Rn
local picked = { key = nil }
MW.runsUI = picked

local function runKey(r, i) return (r.startTime or i) .. (r.instance or "") end

function Rn:Build(f)
  self.f = f
  self.strip = C.Strip(f, 4)
  self.inst = C.List(f)
  self.best = C.List(f)
  self.hist = C.List(f)
  local d = C.Card(f)
  self.detail = d
  d.box = C.IconBox(d, 30)
  d.box:SetPoint("TOPLEFT", d, "TOPLEFT", 14, -14)
  d.box:SetIcon("door")
  d.cap = C.Label(d)
  d.cap:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -14)
  d.title = W.Text(d, 15, 1, 1, 1)
  d.title:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -28)
  d.close = W.Button(d, 70, "Close", function() picked.key = nil MW.Refresh() end)
  d.close:SetHeight(24)
  d.close:SetPoint("TOPRIGHT", d, "TOPRIGHT", -14, -14)
  d.minis = C.Minis(d, 5)
  d.loot = C.List(d)
end

local function myRuns()
  local out = {}
  for i, r in ipairs(ns.db.runs) do
    if r.char == ns.ViewKey() or (r.char == nil and not ns.IsViewingOther()) then out[#out + 1] = { r = r, i = i } end
  end
  return out
end

local function fightText(r, boss) return ns.Logbook and ns.Logbook.FightText(r, boss) end

function Rn:Detail(w, y, r)
  local f, d = self.f, self.detail
  place(d, f, 0, y)
  d:SetWidth(w)
  local total = (r.coin or 0) + (r.value or 0)
  d.cap:SetText(C.Caption("Run", { r.startTime and (C.DayText(date("%Y-%m-%d", r.startTime)) .. date(", %H:%M", r.startTime)) or "" }))
  d.title:SetText((r.instance or "?") .. ((r.difficulty and r.difficulty ~= "") and ("  |cff8d8d96" .. r.difficulty .. "|r") or ""))
  d.title:SetWidth(w - 54 - 100)
  place(d.minis, d, 16, 60)
  d.minis:Set(w - 32, {
    { "Time", ns.FormatDuration(r.duration or 0) },
    { "Looted gold", ns.FormatCoins(r.coin or 0) },
    { "Item value", ns.FormatCoins(r.value or 0) },
    { "Gold per hour", perHour(ns.PerHour(total, r.duration or 0)) },
    { "XP", BreakUpLargeNumbers(r.xp or 0) },
  })
  -- Loot per boss, then the rest.
  local rows, inBoss = {}, {}
  for _, name in ipairs(r.bosses or {}) do
    local b = r.bossLoot and r.bossLoot[name]
    local v = b and ns.Prices.ValueOfItems(b.items) or 0
    rows[#rows + 1] = { icon = "skull", name = "|cffffd100" .. name .. "|r", sub = (b and b.at and ("killed at " .. ns.FormatDuration(b.at)) or "boss") .. (fightText(r, name) and ("  ·  " .. fightText(r, name)) or ""), vals = { ns.FormatCoins(v) } }
    if b then
      for _, it in ipairs(byValue(b.items)) do
        local id = ns.ItemIDFromLink(it.link) or 0
        inBoss[id] = (inBoss[id] or 0) + it.qty
        rows[#rows + 1] = itemRow(it, "from " .. name)
      end
    end
  end
  local trash = {}
  for id, it in pairs(r.items or {}) do
    local q = it.qty - (inBoss[id] or 0)
    if q > 0 then trash[id] = { link = it.link, qty = q } end
  end
  local trashItems = byValue(trash)
  if #trashItems > 0 then
    rows[#rows + 1] = { icon = "loot", name = "Trash and other loot", sub = #trashItems .. (#trashItems == 1 and " item" or " items"),
      vals = { ns.FormatCoins(ns.Prices.ValueOfItems(trash)) } }
    for _, it in ipairs(trashItems) do rows[#rows + 1] = itemRow(it, "trash") end
  end
  place(d.loot, d, 8, 60 + C.MINI_H + 10)
  local lh = d.loot:Set(w - 16, { caption = "Loot", cols = { { "Value", 100 } }, rows = rows, empty = "Nothing was looted in this run." })
  local h = 60 + C.MINI_H + 10 + lh + 8
  d:SetHeight(h)
  d:Show()
  return h
end

function Rn:Render(w)
  local f = self.f
  local runs = myRuns()
  local sum = ns.Segments.RunSummary(ns.ViewKey())
  local count, time_, value = 0, 0, 0
  for _, a in ipairs(sum) do count, time_, value = count + a.runs, time_ + a.time, value + a.value end
  local best
  for _, a in ipairs(sum) do if a.runs >= 1 and (not best or a.gph > best.gph) then best = a end end
  self.strip:Set(w, {
    { "Runs", tostring(count), #sum .. (#sum == 1 and " instance" or " instances") },
    { "Time inside", ns.FormatDuration(time_):gsub(" %d+s$", ""), "dungeons, raids and PvP" },
    { "Gold + items", ns.FormatCoins(value, true), count > 0 and (ns.FormatCoins(value / count, true) .. " a run") or "-" },
    { "Best gold / h", best and perHour(best.gph) or "-", best and best.name or "after your first run" },
  })
  place(self.strip, f, 0, 0)
  local y = C.STRIP_H + GAP

  local irows = {}
  for _, a in ipairs(sum) do
    irows[#irows + 1] = { icon = (a.type == "Battleground" or a.type == "Arena") and "swords" or "door", name = a.name, sub = a.type or "",
      vals = { tostring(a.runs), ns.FormatDuration(a.time / a.runs), ns.FormatCoins(a.value / a.runs, true), perHour(a.gph) } }
  end
  place(self.inst, f, 0, y)
  y = y + self.inst:Set(w, { caption = "By instance", cols = { { "Runs", 44 }, { "Avg time", 70 }, { "Avg value", 90 }, { "Gold / h", 90 } },
    rows = irows, empty = "No runs recorded yet. Runs shorter than a minute are not saved.", emptyIcon = "door" }) + GAP

  -- Best instances for the level of the character you look at.
  local vc = ns.ViewChar()
  local level = (not ns.IsViewingOther() and ns.MyLevel()) or (vc and vc.level) or 0
  local maxed = GetMaxPlayerLevel and level >= GetMaxPlayerLevel()
  local brows = {}
  for i, a in ipairs(ns.Segments.BestForLevel(level, maxed)) do
    if i > 6 then break end
    brows[#brows + 1] = { icon = a.type == "Raid" and "skull" or "door", iconColor = i == 1 and C.GOLD or nil, name = a.name,
      sub = "run at level " .. (a.minLevel == a.maxLevel and a.minLevel or (a.minLevel .. "-" .. a.maxLevel)) .. C.SEP .. a.runs .. (a.runs == 1 and " run" or " runs")
        .. C.SEP .. ns.FormatDuration(a.time / a.runs):gsub(" %d+s$", "") .. " a run",
      vals = { a.xph > 0 and BreakUpLargeNumbers(math.floor(a.xph)) or "-", perHour(a.gph) } }
  end
  place(self.best, f, 0, y)
  y = y + self.best:Set(w, { caption = { "Best for level " .. level, { maxed and "by gold per hour" or "by XP per hour", "runs by any of your characters within 3 levels" } },
    cols = { { "XP / h", 70 }, { "Gold / h", 90 } }, rows = brows,
    empty = "No dungeon runs near this level yet. Runs keep the level they were done at from 1.5.0 on, so this fills up as you play." }) + GAP
  self.best:Show()

  local sel
  for _, e in ipairs(runs) do if runKey(e.r, e.i) == picked.key then sel = e.r end end
  if picked.key and not sel then picked.key = nil end
  if sel then
    y = y + self:Detail(w, y, sel) + GAP
  else
    self.detail:Hide()
  end

  local hrows = {}
  for k = 1, math.min(#runs, 500) do
    local e = runs[k]
    local r, key = e.r, runKey(e.r, e.i)
    hrows[#hrows + 1] = { icon = "door", iconColor = key == picked.key and C.GOLD or nil, name = r.instance or "?",
      sub = (r.startTime and (C.DayText(date("%Y-%m-%d", r.startTime)) .. date(", %H:%M", r.startTime)) or "")
        .. ((r.difficulty and r.difficulty ~= "") and ("  ·  " .. r.difficulty) or ""),
      vals = { ns.FormatDuration(r.duration or 0), tostring(#(r.bosses or {})), ns.FormatCoins((r.coin or 0) + (r.value or 0), true) },
      onClick = function() picked.key = (picked.key ~= key) and key or nil MW.Refresh() end }
  end
  place(self.hist, f, 0, y)
  y = y + self.hist:Set(w, { caption = { "Run history", { "click a run for its loot per boss" } }, note = #runs > 500 and "the last 500" or nil, page = 25,
    cols = { { "Time", 70 }, { "Bosses", 50 }, { "Value", 90 } }, rows = hrows, empty = "Your dungeon, raid and battleground runs show up here.", emptyIcon = "door" })
  return y + 6
end

---------------------------------------------------------------------------
-- Gathering
---------------------------------------------------------------------------
local Ga = {}
MW.views.Gathering = Ga

local function kindIcon(kind)
  local k = (kind or ""):lower()
  if k:find("herb") then return "leaf" end
  if k:find("fish") then return "fish" end
  if k:find("skin") then return "paw" end
  return "pick"
end

function Ga:Build(f)
  self.f = f
  self.yield = C.Breakdown(f, C.GOLD)
  self.nodes = C.List(f)
  self.skin = C.List(f)
end

function Ga:Render(w)
  local f = self.f
  local entries = {}
  for _, y in ipairs(ns.Gathering.Yields()) do
    entries[#entries + 1] = { icon = kindIcon(y.kind), name = y.name, value = y.value, side = y.n .. "x", text = ns.FormatCoins(y.value, true) }
    if #entries >= 15 then break end
  end
  place(self.yield, f, 0, 0)
  local y = self.yield:Set(w, { "Value per gather", { "what one node gives on average, at today's prices" } }, nil, entries,
    "Mine, pick herbs or fish and the value of each gather shows here.") + GAP

  local rows = {}
  for _, n in ipairs(ns.Gathering.NodeCounts()) do
    rows[#rows + 1] = { icon = kindIcon(n.kind), name = n.name, sub = n.zone .. "  ·  " .. (n.kind or ""), vals = { tostring(n.spots), tostring(n.visits) } }
    if #rows >= 600 then break end
  end
  place(self.nodes, f, 0, y)
  y = y + self.nodes:Set(w, { caption = { "Node spawns found", { "by zone" } }, cols = { { "Spots", 60 }, { "Gathered", 70 } }, rows = rows,
    empty = "Mine, pick herbs or fish to start mapping where nodes spawn.", emptyIcon = "pick" }) + GAP

  local srows = {}
  for zone, types in pairs(ns.db.skinning or {}) do
    for ctype, mobs in pairs(types) do
      for mob, rec in pairs(mobs) do
        local items = byValue(rec.items)
        srows[#srows + 1] = { icon = "paw", name = mob, sub = zone .. "  ·  " .. ctype .. "  ·  " .. rec.count .. " skinned"
          .. (items[1] and ("  ·  mostly " .. plainLink(items[1].link)) or ""),
          vals = { ns.FormatCoins(ns.Prices.ValueOfItems(rec.items) / math.max(rec.count, 1), true) }, link = items[1] and items[1].link }
      end
    end
  end
  table.sort(srows, function(a, b) return a.name < b.name end)
  place(self.skin, f, 0, y)
  y = y + self.skin:Set(w, { caption = { "Skinning", { "by creature" } }, cols = { { "Each", 90 } }, rows = srows,
    empty = "Skin a creature and what it gives shows up here.", emptyIcon = "paw" })
  return y + 6
end
