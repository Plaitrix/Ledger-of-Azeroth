-- Stats tab as cards: what you earned and spent for a character or the
-- account over a period, where the money came from and where it went,
-- records, and WoW's own statistics as a grid of categories.
local _, ns = ...
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local V = {}
MW.views.Stats = V
local ui = { open = nil, search = "" } -- open: name of the open category
MW.statsUI = ui

local GAP = 10
local function S() return ns.db.settings end
local function scopeAll() return S().statsAll == true end
local function period() return S().statsPeriod or "all" end

local CAT_ICON = {
  loot = "loot", vendor = "vendor", ahsale = "gavel", repair = "repair", mail = "mail", auction = "gavel",
  ahdeposit = "deposit", ahrefund = "refund", ahbuy = "cart", ahcancel = "cancel", transfer = "trade",
  taxi = "flight", trainer = "book", trade = "trade", quest = "quest", other = "other",
}

-- Icon for a WoW statistics category, by words in its name (first match).
local STAT_ICONS = {
  { "death", "grave" }, { "boss", "skull" }, { "killing blow", "swords" }, { "honorable", "sword" },
  { "player vs", "swords" }, { "battleground", "swords" }, { "arena", "swords" }, { "pvp", "swords" },
  { "wealth", "coins" }, { "gold", "coins" }, { "consumable", "potion" }, { "secondary", "book" },
  { "skill", "book" }, { "profession", "anvil" }, { "creature", "paw" }, { "reputation", "banner" },
  { "resurrect", "ankh" }, { "dungeon", "door" }, { "raid", "door" }, { "instance", "door" },
  { "gear", "shield" }, { "quest", "quest" }, { "travel", "map" }, { "social", "chat" },
  { "fishing", "fish" }, { "pet", "paw" }, { "world", "globe" }, { "combat", "sword" },
  { "kill", "sword" }, { "character", "person" },
}
local function statIcon(name)
  local n = (name or ""):lower()
  for _, p in ipairs(STAT_ICONS) do
    if n:find(p[1], 1, true) then return p[2] end
  end
  return "chart"
end

local function sorted(map)
  local arr = {}
  for cat, v in pairs(map or {}) do if v > 0 then arr[#arr + 1] = { cat = cat, value = v } end end
  table.sort(arr, function(a, b)
    if a.value ~= b.value then return a.value > b.value end
    return a.cat < b.cat
  end)
  return arr
end

local function catName(cat) return ns.Ledger.CATEGORY_NAMES[cat] or cat end
local function share(part, whole)
  if not whole or whole <= 0 then return "-" end
  local p = part * 100 / whole
  if p > 0 and p < 1 then return "<1%" end
  return math.floor(p + 0.5) .. "%"
end
local function plural(n, one, many) return n .. " " .. (n == 1 and one or many) end

-- "Character: Wealth" -> "Wealth", "Character".
local function splitName(name)
  local parent, child = (name or ""):match("^(.-): (.+)$")
  return child or name or "", parent
end

---------------------------------------------------------------------------
-- Pieces made once
---------------------------------------------------------------------------
local function newCatTile(parent)
  local t = C.Card(parent, true)
  t:SetHeight(50)
  t.box = C.IconBox(t, 30)
  t.box:SetPoint("LEFT", t, "LEFT", 10, 0)
  t.name = W.Text(t, 13, C.TEXT[1], C.TEXT[2], C.TEXT[3])
  t.name:SetPoint("TOPLEFT", t, "TOPLEFT", 50, -10)
  t.name:SetPoint("TOPRIGHT", t, "TOPRIGHT", -26, -10)
  t.sub = W.Text(t, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  t.sub:SetPoint("TOPLEFT", t, "TOPLEFT", 50, -28)
  t.sub:SetPoint("TOPRIGHT", t, "TOPRIGHT", -26, -28)
  t.chev = t:CreateTexture(nil, "ARTWORK")
  C.SetIcon(t.chev, "chev", { 0.45, 0.45, 0.5 })
  t.chev:SetSize(14, 14)
  t.chev:SetPoint("RIGHT", t, "RIGHT", -9, 0)
  t:SetScript("OnClick", function(self)
    ui.open = self.group
    MW.Refresh()
  end)
  return t
end

-- The card for an open category or search results: a back link, a title
-- and the statistics in one or two columns.
local function newPanel(parent)
  local p = C.Card(parent)
  local back = CreateFrame("Button", nil, p)
  back:SetSize(150, 20)
  back:SetPoint("TOPLEFT", p, "TOPLEFT", 10, -9)
  back.icon = back:CreateTexture(nil, "ARTWORK")
  back.icon:SetSize(14, 14)
  back.icon:SetPoint("LEFT", back, "LEFT", 0, 0)
  C.SetIcon(back.icon, "back", C.GREY)
  back.text = W.Text(back, 11, C.GREY[1], C.GREY[2], C.GREY[3])
  back.text:SetPoint("LEFT", back.icon, "RIGHT", 3, 0)
  back:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
  back:SetScript("OnLeave", function(self) self.text:SetTextColor(C.GREY[1], C.GREY[2], C.GREY[3]) end)
  p.back = back
  p.box = C.IconBox(p, 30)
  p.box:SetPoint("TOPLEFT", p, "TOPLEFT", 14, -36)
  p.title = W.Text(p, 14, 1, 1, 1)
  p.title:SetPoint("TOPLEFT", p, "TOPLEFT", 54, -37)
  p.title:SetPoint("TOPRIGHT", p, "TOPRIGHT", -14, -37)
  p.sub = W.Text(p, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  p.sub:SetPoint("TOPLEFT", p, "TOPLEFT", 54, -55)
  p.sub:SetPoint("TOPRIGHT", p, "TOPRIGHT", -14, -55)
  p.line = C.Line(p)
  p.line:SetPoint("TOPLEFT", p, "TOPLEFT", 1, -76)
  p.line:SetPoint("TOPRIGHT", p, "TOPRIGHT", -1, -76)
  p.empty = W.Text(p, 12, C.DIM[1], C.DIM[2], C.DIM[3])
  p.rows = C.Pool(function()
    local r = CreateFrame("Frame", nil, p)
    r.bg = W.Flat(r, "BACKGROUND", 1, 1, 1, 0.025)
    r.bg:SetAllPoints()
    r.value = W.Text(r, 12, 1, 1, 1, "RIGHT")
    r.value:SetPoint("RIGHT", r, "RIGHT", -10, 0)
    r.name = W.Text(r, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3])
    r.name:SetPoint("LEFT", r, "LEFT", 10, 0)
    r.name:SetPoint("RIGHT", r.value, "LEFT", -10, 0)
    return r
  end)
  -- list: { { name, value }, ... }; returns the height.
  function p.Fill(_, width, list, emptyText)
    p:SetWidth(width)
    local two = width >= 640 and #list > 6
    local cols = two and 2 or 1
    local colW = math.floor((width - 28 - (cols - 1) * 12) / cols)
    local perCol = math.ceil(#list / cols)
    local y0 = 84
    for i, e in ipairs(list) do
      local r = p.rows(i)
      local c, k = math.floor((i - 1) / perCol), (i - 1) % perCol
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", p, "TOPLEFT", 14 + c * (colW + 12), -(y0 + k * 24))
      r:SetSize(colW, 24)
      r.bg:SetShown(k % 2 == 0)
      r.name:SetText(e[1])
      r.value:SetText(e[2])
      r:Show()
    end
    p.rows.HideFrom(#list + 1)
    local h = y0 + perCol * 24 + 10
    if #list == 0 then
      p.empty:ClearAllPoints()
      p.empty:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -(y0 + 2))
      p.empty:SetText(emptyText or "")
      p.empty:Show()
      h = y0 + 30
    else
      p.empty:Hide()
    end
    p:SetHeight(h)
    return h
  end
  return p
end

function V:Build(f)
  self.f = f
  self.caption = C.Label(f)
  self.scope = C.Switch(f, { { false, "This character" }, { true, "All characters" } }, scopeAll,
    function(v) S().statsAll = v or nil MW.Refresh() end)
  self.period = C.Switch(f, { { "all", "Lifetime" }, { "year", date("%Y") }, { "month", "This month" } }, period,
    function(v) S().statsPeriod = (v ~= "all") and v or nil MW.Refresh() end)

  -- Summary: earned, spent, net, kept, and the spent / kept bar.
  local sum = C.Card(f)
  self.sum = sum
  sum.cols = {}
  for i = 1, 4 do
    local col = {}
    col.label = C.Label(sum)
    col.value = W.Text(sum, 20, 1, 1, 1)
    col.sub = W.Text(sum, 11, C.SUB[1], C.SUB[2], C.SUB[3])
    if i > 1 then col.div = C.Line(sum, true) end
    sum.cols[i] = col
  end
  sum.bar = C.Bar(sum, 8)
  sum.leg1, sum.leg2 = C.Legend(sum), C.Legend(sum)

  self.inc = C.Breakdown(f, C.GOLD)
  self.exp = C.Breakdown(f, C.COST)
  self.note = C.Para(f, 11, C.DIM)

  self.recCap = C.Label(f)
  self.tiles = C.Pool(function() return C.Tile(f) end)

  self.statCap = C.Label(f)
  self.search = C.Search(f, 200, "Find a statistic", function(t)
    if t ~= ui.search then
      ui.search = t
      MW.Refresh()
    end
  end)
  self.cats = C.Pool(function() return newCatTile(f) end)
  self.panel = newPanel(f)
  self.msg = C.Para(f, 12, C.SUB)
  self.foot = C.Para(f, 11, C.DIM)
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------
local function place(obj, f, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
end

function V:Summary(w, y, t, per)
  local f, sum = self.f, self.sum
  place(sum, f, 0, y)
  sum:SetSize(w, 124)
  local inc, exp = sorted(t.byInc), sorted(t.byExp)
  local kept = t.income > 0 and t.net / t.income or nil
  local netSub = per == "year" and (" in " .. date("%Y")) or per == "month" and " this month" or ""
  local vals = {
    { "Earned", ns.FormatCoins(t.income),
      inc[1] and ("biggest: " .. catName(inc[1].cat) .. ", " .. share(inc[1].value, t.income)) or "nothing yet" },
    { "Spent", ns.FormatCoins(t.expense),
      exp[1] and ("biggest: " .. catName(exp[1].cat) .. ", " .. share(exp[1].value, t.expense)) or "nothing yet" },
    { "Net", UI.SignedCoins(t.net),
      per == "all" and (t.net >= 0 and "lifetime profit" or "lifetime loss") or ((t.net >= 0 and "profit" or "loss") .. netSub) },
    { "You kept", kept and (math.max(0, math.floor(kept * 100 + 0.5)) .. "%") or "-",
      not kept and "nothing earned yet" or kept >= 0 and "of what you earned" or "you spent more than you earned" },
  }
  local inner = w - 36
  local share4 = { 0.24, 0.24, 0.24, 0.28 }
  local x = 18
  for i, col in ipairs(sum.cols) do
    local cw = math.floor(inner * share4[i])
    local pad = i > 1 and 18 or 0
    if col.div then
      place(col.div, sum, x, 14)
      col.div:SetHeight(58)
    end
    place(col.label, sum, x + pad, 14)
    col.label:SetWidth(cw - pad - 4)
    col.label:SetText(vals[i][1]:upper())
    place(col.value, sum, x + pad, 30)
    col.value:SetWidth(cw - pad - 4)
    col.value:SetText(vals[i][2])
    place(col.sub, sum, x + pad, 58)
    col.sub:SetWidth(cw - pad - 4)
    col.sub:SetText(vals[i][3])
    x = x + cw
  end
  local spentF = t.income > 0 and math.min(t.expense / t.income, 1) or (t.expense > 0 and 1 or 0)
  local keptF = t.income > 0 and math.max(t.net / t.income, 0) or 0
  place(sum.bar, sum, 18, 84)
  sum.bar:Set(inner, { { spentF, C.COST }, { keptF, C.KEPT } })
  if t.income > 0 then
    local w1 = sum.leg1:Set(C.COST, "Spent " .. share(t.expense, t.income))
    place(sum.leg1, sum, 18, 100)
    sum.leg2:Set(C.KEPT, "Kept " .. (kept >= 0 and share(t.net, t.income) or "0%"))
    place(sum.leg2, sum, 18 + w1 + 18, 100)
    sum.leg1:Show() sum.leg2:Show()
  else
    sum.leg1:Hide() sum.leg2:Hide()
  end
  return 124
end

function V:Breakdowns(w, y, t)
  local f = self.f
  local function entries(list)
    local out = {}
    for _, e in ipairs(list) do out[#out + 1] = { icon = CAT_ICON[e.cat] or "other", name = catName(e.cat), value = e.value } end
    return out
  end
  local inc, exp = entries(sorted(t.byInc)), entries(sorted(t.byExp))
  local h
  if w >= 600 then
    local bw = math.floor((w - GAP) / 2)
    place(self.inc, f, 0, y)
    place(self.exp, f, bw + GAP, y)
    local h1 = self.inc:Set(bw, "Where it came from", ns.FormatCoins(t.income), inc, "No money came in yet.")
    local h2 = self.exp:Set(w - bw - GAP, "Where it went", ns.FormatCoins(t.expense), exp, "Nothing spent yet.")
    h = math.max(h1, h2)
    self.inc:SetHeight(h)
    self.exp:SetHeight(h)
  else
    place(self.inc, f, 0, y)
    local h1 = self.inc:Set(w, "Where it came from", ns.FormatCoins(t.income), inc, "No money came in yet.")
    place(self.exp, f, 0, y + h1 + GAP)
    h = h1 + GAP + self.exp:Set(w, "Where it went", ns.FormatCoins(t.expense), exp, "Nothing spent yet.")
  end
  -- What the totals leave out.
  local notes = {}
  local cut = t.notes and t.notes.ahcut or 0
  if cut > 0 then notes[#notes + 1] = "the auction house cut of " .. ns.FormatCoins(cut) .. ", taken before the sale money reached you" end
  local moved = math.max(t.notes and t.notes.transferIn or 0, t.notes and t.notes.transferOut or 0)
  if moved > 0 then notes[#notes + 1] = ns.FormatCoins(moved) .. " moved between your own characters" end
  if #notes > 0 then
    self.note:SetText("Not counted: " .. table.concat(notes, ", and ") .. ".")
    place(self.note, f, 2, y + h + 8)
    h = h + 8 + self.note.Fit(w - 4)
    self.note:Show()
  else
    self.note:Hide()
  end
  return h
end

local function saleText(sale)
  local link = sale.link and sale.link:gsub("%[(.-)%]", "%1") or sale.name or "?"
  local icon = sale.link and select(10, ns.GetItemInfo(sale.link))
  return (icon and ("|T" .. icon .. ":0|t ") or "") .. link
end

local function recordTiles(all, rec)
  local life = ns.Ledger.Totals("all", all)
  local crafts, gathered = 0, 0
  for _, r in pairs(ns.db.crafting or {}) do crafts = crafts + (r.crafted or 0) end
  for _, list in pairs(ns.db.nodes or {}) do for _, n in ipairs(list) do gathered = gathered + (n.count or 0) end end
  local sale = ns.Sales.Highest("auction")
  local best = ns.Segments.BestFarm()
  local days = rec.activeDays or 0
  local function dayTip(tt)
    tt:AddLine("Your days", 1, 0.82, 0)
    if rec.bestDay then tt:AddDoubleLine("Best day, " .. C.DayText(rec.bestDay.key), UI.SignedCoins(rec.bestDay.net), 1, 1, 1) end
    if rec.worstDay then tt:AddDoubleLine("Worst day, " .. C.DayText(rec.worstDay.key), UI.SignedCoins(rec.worstDay.net), 1, 1, 1) end
    if rec.first then tt:AddDoubleLine("Tracked since", C.DayText(rec.first), 1, 1, 1, 1, 1, 1) end
    tt:AddDoubleLine("Days with gold in or out", tostring(days), 1, 1, 1, 1, 1, 1)
  end
  return {
    { label = "Best day", icon = "star", tip = dayTip,
      value = rec.bestDay and UI.SignedCoins(rec.bestDay.net) or "-",
      sub = rec.bestDay and C.DayText(rec.bestDay.key) or "no days yet" },
    { label = "Best month", icon = "calendar",
      value = rec.bestMonth and UI.SignedCoins(rec.bestMonth.net) or "-",
      sub = rec.bestMonth and C.MonthText(rec.bestMonth.key) or "no months yet" },
    { label = "Biggest sale", icon = "gavel",
      value = sale and ns.FormatCoins(sale.gross) or "-",
      sub = sale and saleText(sale) or "no auction sold yet",
      tip = sale and sale.link and function(tt) tt:SetHyperlink(sale.link) end or nil },
    { label = "Best farm", icon = "leaf",
      value = best and (ns.FormatCoins(best.gph, true) .. "|cff8d8d96/h|r") or "-",
      sub = best and best.zone or ("farm a zone for " .. (ns.db.settings.minFarmMinutes or 10) .. " minutes") },
    { label = "Daily average", icon = "chart", tip = dayTip,
      value = days > 0 and UI.SignedCoins(life.net / days) or "-",
      sub = days > 0 and ("over " .. plural(days, "tracked day", "tracked days")) or "no days yet" },
    { label = "Items crafted", icon = "anvil", value = BreakUpLargeNumbers(crafts), sub = "all professions" },
    { label = "Nodes gathered", icon = "pick", value = BreakUpLargeNumbers(gathered), sub = "all node types" },
    { label = "Runs", icon = "door", value = BreakUpLargeNumbers(#(ns.db.runs or {})), sub = "dungeons, raids and PvP" },
  }
end

function V:Records(w, y, all, rec)
  local f = self.f
  self.recCap:SetText(C.Caption("Records", { all and "all characters, all time" or "all time" }))
  place(self.recCap, f, 2, y)
  self.recCap:SetWidth(w - 4)
  y = y + 18
  local tiles = recordTiles(all, rec)
  local cols = w >= 4 * 140 + 3 * GAP and 4 or 2
  local tw = (w - (cols - 1) * GAP) / cols
  for i, d in ipairs(tiles) do
    local tile = self.tiles(i)
    local cx, cy = (i - 1) % cols, math.floor((i - 1) / cols)
    local x0 = math.floor(cx * (tw + GAP) + 0.5)
    local x1 = math.floor((cx + 1) * (tw + GAP) - GAP + 0.5)
    place(tile, f, x0, y + cy * (C.TILE_H + GAP))
    tile:SetSize(x1 - x0, C.TILE_H)
    tile:Set(d)
    tile:Show()
  end
  self.tiles.HideFrom(#tiles + 1)
  return 18 + math.ceil(#tiles / cols) * (C.TILE_H + GAP) - GAP
end

local function groupList(g)
  local list = {}
  for _, st in ipairs(g.stats) do list[#list + 1] = { st.name, st.value } end
  return list
end

function V:Statistics(w, y)
  local f = self.f
  local y0 = y
  local ws = ns.ViewChar() and ns.ViewChar().wowStats
  self.statCap:SetText(C.Caption("Character statistics",
    ws and ws.t and { "from WoW, updated " .. date("%b %d, %H:%M", ws.t) } or nil))
  place(self.statCap, f, 2, y + 7)
  self.statCap:SetWidth(math.max(w - 220, 100))
  self.search:ClearAllPoints()
  self.search:SetPoint("TOPRIGHT", f, "TOPLEFT", w, -y)
  self.search:SetShown(ws ~= nil)
  y = y + 24 + 8
  self.panel:Hide()
  self.msg:Hide()
  local shown = 0
  if not ns.Stats.Available() or not ws then
    self.msg:SetText(not ns.Stats.Available() and "This client has no statistics to import."
      or "Your statistics are read from WoW shortly after you log in. Or type /loa stats import.")
    place(self.msg, f, 2, y)
    y = y + self.msg.Fit(w - 4) + 4
    self.msg:Show()
    self.foot:Hide()
    self.cats.HideFrom(1)
    return y - y0
  end
  local p = self.panel
  local open
  for _, g in ipairs(ws.groups) do if g.name == ui.open then open = g end end
  if ui.search ~= "" then
    -- Every statistic whose name or category has the text.
    local list = {}
    for _, g in ipairs(ws.groups) do
      local child = splitName(g.name)
      for _, st in ipairs(g.stats) do
        local name = tostring(st.name or "")
        if #list < 80 and (name:lower():find(ui.search, 1, true) or g.name:lower():find(ui.search, 1, true)) then
          list[#list + 1] = { name .. "  " .. C.Hex(C.DIM) .. child .. "|r", st.value }
        end
      end
    end
    p.back.text:SetText("Clear the search")
    p.back:SetScript("OnClick", function() self.search:SetText("") self.search:ClearFocus() end)
    p.box:SetIcon("search")
    p.title:SetText("Statistics with \"" .. ui.search .. "\"")
    p.sub:SetText(#list >= 80 and "the first 80" or plural(#list, "statistic", "statistics"))
    place(p, f, 0, y)
    y = y + p:Fill(w, list, "No statistic has that in its name. Try another word.")
    p:Show()
    self.cats.HideFrom(1)
  elseif open then
    local child, parent = splitName(open.name)
    p.back.text:SetText("All categories")
    p.back:SetScript("OnClick", function() ui.open = nil MW.Refresh() end)
    p.box:SetIcon(statIcon(open.name))
    p.title:SetText(child)
    p.sub:SetText((parent and (parent .. C.SEP) or "") .. plural(#open.stats, "statistic", "statistics"))
    place(p, f, 0, y)
    y = y + p:Fill(w, groupList(open), "Nothing counted here yet.")
    p:Show()
    self.cats.HideFrom(1)
  else
    ui.open = nil
    local cols = C.Columns(w, 200, GAP, 2, 4)
    local tw = (w - (cols - 1) * GAP) / cols
    for i, g in ipairs(ws.groups) do
      local t = self.cats(i)
      local cx, cy = (i - 1) % cols, math.floor((i - 1) / cols)
      local x0 = math.floor(cx * (tw + GAP) + 0.5)
      local x1 = math.floor((cx + 1) * (tw + GAP) - GAP + 0.5)
      place(t, f, x0, y + cy * (50 + GAP))
      t:SetSize(x1 - x0, 50)
      local child, parent = splitName(g.name)
      t.group = g.name
      t.box:SetIcon(statIcon(g.name))
      t.name:SetText(child)
      t.sub:SetText((parent and (parent .. C.SEP) or "") .. plural(#g.stats, "statistic", "statistics"))
      t:Show()
      shown = i
    end
    self.cats.HideFrom(shown + 1)
    if shown > 0 then y = y + math.ceil(shown / cols) * (50 + GAP) - GAP end
    if shown == 0 then
      self.msg:SetText("WoW has no statistics for this character yet.")
      place(self.msg, f, 2, y)
      y = y + self.msg.Fit(w - 4)
      self.msg:Show()
    end
  end
  self.foot:SetText(open and "Read from WoW when you log in. /loa stats import reads them again."
    or "Click a category to see its statistics, or search for one. Read from WoW when you log in; /loa stats import reads them again.")
  place(self.foot, f, 2, y + 10)
  y = y + 10 + self.foot.Fit(w - 4)
  self.foot:Show()
  return y - y0
end

function V:Render(w)
  local f = self.f
  local all, per = scopeAll(), period()
  local L = ns.Ledger
  local rec = L.Records(all)
  local t = L.Totals(per, all)
  local y = 0

  -- Caption on the left, the two switches on the right.
  self.scope.Refresh()
  self.period.Refresh()
  self.period:ClearAllPoints()
  self.period:SetPoint("TOPRIGHT", f, "TOPLEFT", w, 0)
  self.scope:ClearAllPoints()
  self.scope:SetPoint("TOPRIGHT", self.period, "TOPLEFT", -8, 0)
  local names = { all = "Lifetime", year = date("%Y"), month = "This month" }
  self.caption:SetText(C.Caption(names[per] or "Lifetime",
    all and "All characters" or ns.CharLabel(ns.ViewKey()),
    per == "all" and rec.first and { "since " .. C.DayText(rec.first) } or nil))
  place(self.caption, f, 2, 7)
  self.caption:SetWidth(math.max(w - (self.scope.width or 190) - (self.period.width or 190) - 22, 60))
  y = 24 + 8

  y = y + self:Summary(w, y, t, per) + GAP
  y = y + self:Breakdowns(w, y, t) + 18
  y = y + self:Records(w, y, all, rec) + 20
  y = y + self:Statistics(w, y) + 6
  return y
end
