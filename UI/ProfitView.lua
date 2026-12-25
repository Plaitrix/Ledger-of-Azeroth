-- Profit tab as cards: what you earned and spent per day, week or month as
-- a chart (earned above the line, spent below it). Click a bar to see its
-- numbers and where the money came from and went.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local V = {}
MW.views.Profit = V
local ui = { sel = nil } -- key of the picked bar (nil = the latest)
MW.profitUI = ui

local GAP = 10
local COUNT = { day = 14, week = 12, month = 12 }
local NOUN = { day = { "day", "days" }, week = { "week", "weeks" }, month = { "month", "months" } }
local function S() return ns.db.settings end
local function scopeAll() return S().profitAll == true end
local function unit() return S().profitUnit or "day" end

local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end

-- 1, 2 or 5 times a power of ten, at least v (in copper, from 1 silver).
local function niceCeil(v)
  if v <= 0 then return 0 end
  if v <= 100 then return 100 end
  local p = 10 ^ math.floor(math.log10(v))
  for _, m in ipairs({ 1, 2, 5, 10 }) do
    if m * p >= v then return m * p end
  end
  return 10 * p
end
local function axisText(copper)
  if copper <= 0 then return "0" end
  if copper >= 10000 then return BreakUpLargeNumbers(math.floor(copper / 10000 + 0.5)) .. "g" end
  return math.floor(copper / 100 + 0.5) .. "s"
end

local function keyTime(key)
  local y, m, d = key:match("^(%d+)-(%d+)-?(%d*)")
  return time({ year = tonumber(y), month = tonumber(m), day = tonumber(d) or 1, hour = 12 })
end

-- Label under a bar, and the title for the picked one.
local function barLabel(u, col, last)
  if last then return u == "day" and "Today" or u == "week" and "This week" or "This month" end
  local t = keyTime(col.key)
  if u == "day" then return date("%a ", t) .. tonumber(date("%d", t)) end
  if u == "week" then return date("%b ", t) .. tonumber(date("%d", t)) end
  return date("%b", t)
end
local function title(u, col, last)
  if u == "day" then return last and "Today" or C.DayText(col.key) end
  if u == "week" then
    local t = keyTime(col.key)
    return last and "This week" or ("Week of " .. date("%b ", t) .. tonumber(date("%d", t)))
  end
  return last and "This month" or C.MonthText(col.key)
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
function V:Build(f)
  self.f = f
  self.caption = C.Label(f)
  self.scope = C.Switch(f, { { false, "This character" }, { true, "All characters" } }, scopeAll,
    function(v) S().profitAll = v or nil ui.sel = nil MW.Refresh() end)

  local ch = C.Card(f)
  self.chart = ch
  ch.cap = C.Label(ch)
  ch.lg1, ch.lg2 = C.Legend(ch), C.Legend(ch)
  ch.unit = C.Switch(ch, { { "day", "Days" }, { "week", "Weeks" }, { "month", "Months" } }, unit,
    function(v) S().profitUnit = (v ~= "day") and v or nil ui.sel = nil MW.Refresh() end)
  ch.unit:SetPoint("TOPRIGHT", ch, "TOPRIGHT", -12, -10)
  ch.zero = W.Flat(ch, "BORDER", 1, 1, 1, 0.16)
  ch.top = W.Flat(ch, "BORDER", 1, 1, 1, 0.05)
  ch.bot = W.Flat(ch, "BORDER", 1, 1, 1, 0.05)
  ch.topL = W.Text(ch, 10, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT")
  ch.botL = W.Text(ch, 10, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT")
  ch.zeroL = W.Text(ch, 10, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT")
  ch.empty = C.Para(ch, 12, C.DIM)
  ch.cols = C.Pool(function()
    local b = CreateFrame("Button", nil, ch)
    b.col = false
    b.sel = W.Flat(b, "BACKGROUND", W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.09)
    b.sel:SetAllPoints()
    b.hl = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.04)
    b.hl:SetAllPoints()
    b.hl:Hide()
    b.inc = W.Flat(b, "ARTWORK", C.GOLD[1], C.GOLD[2], C.GOLD[3], 1)
    b.exp = W.Flat(b, "ARTWORK", C.COST[1], C.COST[2], C.COST[3], 1)
    b.label = W.Text(ch, 10, 0.56, 0.56, 0.6, "CENTER")
    b:SetScript("OnEnter", function(self)
      local c = self.col
      if not c then return end
      self.hl:Show()
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:AddLine(self.titleText or "", 1, 0.82, 0)
      GameTooltip:AddDoubleLine("Earned", ns.FormatCoins(c.income), 1, 1, 1, 1, 1, 1)
      GameTooltip:AddDoubleLine("Spent", ns.FormatCoins(c.expense), 1, 1, 1, 1, 1, 1)
      GameTooltip:AddDoubleLine("Net", UI.SignedCoins(c.net), 1, 0.82, 0, 1, 1, 1)
      GameTooltip:AddLine("Click to see where it came from and went.", 0.6, 0.6, 0.64)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self.hl:Hide() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self)
      if not self.col then return end
      ui.sel = self.col.key
      MW.Refresh()
    end)
    return b
  end)

  self.selCap = C.Label(f)
  self.strip = C.Strip(f, 4)
  self.inc = C.Breakdown(f, C.GOLD)
  self.exp = C.Breakdown(f, C.COST)
  self.note = C.Para(f, 11, C.DIM)
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------
local CHART_H = 236
function V:Chart(w, y, u, series, selIndex)
  local f, ch = self.f, self.chart
  place(ch, f, 0, y)
  ch:SetSize(w, CHART_H)
  ch.unit.Refresh()
  local n = #series
  ch.cap:SetText(C.Caption("Earned and spent", { "last " .. n .. " " .. NOUN[u][2] }))
  place(ch.cap, ch, 16, 16)
  local capW = C.TextWidth(ch.cap, 200)
  local lx = 16 + capW + 20
  local w1 = ch.lg1:Set(C.GOLD, "Earned")
  local w2 = ch.lg2:Set(C.COST, "Spent")
  local room = w - 12 - (ch.unit.width or 190) - 12
  if lx + w1 + 14 + w2 <= room then
    place(ch.lg1, ch, lx, 15)
    place(ch.lg2, ch, lx + w1 + 14, 15)
    ch.lg1:Show() ch.lg2:Show()
  else
    ch.lg1:Hide() ch.lg2:Hide()
  end

  local maxInc, maxExp = 0, 0
  for _, c in ipairs(series) do
    if c.income > maxInc then maxInc = c.income end
    if c.expense > maxExp then maxExp = c.expense end
  end
  local up, down = niceCeil(maxInc), niceCeil(maxExp)
  local x0, x1 = 58, w - 16
  local top, bottom = 50, CHART_H - 32
  local ph = bottom - top
  if up + down == 0 then
    for _, t in ipairs({ ch.zero, ch.top, ch.bot, ch.topL, ch.botL, ch.zeroL }) do t:Hide() end
    ch.cols.HideFrom(1)
    for _, b in ipairs(ch.cols.list) do b.label:Hide() end
    ch.empty:SetText("No money came in or went out in the last " .. n .. " " .. NOUN[u][2] .. ".")
    place(ch.empty, ch, 16, 60)
    ch.empty.Fit(w - 32)
    ch.empty:Show()
    return CHART_H
  end
  ch.empty:Hide()
  local zeroY = top + math.floor(ph * up / (up + down) + 0.5)
  local function hline(t, yy, label, text)
    place(t, ch, x0, yy)
    t:SetSize(x1 - x0, 1)
    t:Show()
    label:SetText(text)
    label:SetWidth(40)
    label:ClearAllPoints()
    label:SetPoint("RIGHT", ch, "TOPLEFT", x0 - 6, -yy)
    label:Show()
  end
  hline(ch.zero, zeroY, ch.zeroL, "0")
  if up > 0 then hline(ch.top, top, ch.topL, "+" .. axisText(up)) else ch.top:Hide() ch.topL:Hide() end
  if down > 0 then hline(ch.bot, bottom, ch.botL, "-" .. axisText(down)) else ch.bot:Hide() ch.botL:Hide() end

  local colW = (x1 - x0) / n
  local bw = math.max(math.floor(math.min(colW * 0.56, 34)), 3)
  local every = math.max(math.ceil(46 / colW), 1)
  for i, c in ipairs(series) do
    local b = ch.cols(i)
    b.col = c
    local last = i == n
    b.titleText = title(u, c, last)
    local cx = x0 + (i - 1) * colW
    place(b, ch, math.floor(cx + 1), top - 6)
    b:SetSize(math.max(math.floor(colW - 2), 2), ph + 12)
    local bx = math.floor((colW - 2 - bw) / 2)
    local hi = up > 0 and math.floor((zeroY - top) * c.income / up + 0.5) or 0
    local lo = down > 0 and math.floor((bottom - zeroY) * c.expense / down + 0.5) or 0
    if c.income > 0 and hi < 1 then hi = 1 end
    if c.expense > 0 and lo < 1 then lo = 1 end
    b.inc:ClearAllPoints()
    b.inc:SetPoint("TOPLEFT", b, "TOPLEFT", bx, -(zeroY - top + 6 - hi))
    b.inc:SetSize(bw, math.max(hi, 1))
    b.inc:SetShown(hi > 0)
    b.exp:ClearAllPoints()
    b.exp:SetPoint("TOPLEFT", b, "TOPLEFT", bx, -(zeroY - top + 6 + 1))
    b.exp:SetSize(bw, math.max(lo, 1))
    b.exp:SetShown(lo > 0)
    b.sel:SetShown(i == selIndex)
    b:Show()
    local showLabel = last or ((n - i) % every == 0 and (n - i) >= every)
    b.label:SetText(barLabel(u, c, last))
    b.label:SetWidth(math.max(colW * every, 30))
    b.label:ClearAllPoints()
    b.label:SetPoint("TOP", ch, "TOPLEFT", cx + colW / 2, -(bottom + 10))
    if i == selIndex then b.label:SetTextColor(0.96, 0.8, 0.5)
    elseif last then b.label:SetTextColor(1, 1, 1)
    else b.label:SetTextColor(0.56, 0.56, 0.6) end
    b.label:SetShown(showLabel or i == selIndex)
  end
  ch.cols.HideFrom(n + 1)
  for i = n + 1, #ch.cols.list do ch.cols.list[i].label:Hide() end
  return CHART_H
end

function V:Picked(w, y, u, series, selIndex)
  local f = self.f
  local all = scopeAll()
  local col = series[selIndex]
  local last = selIndex == #series
  local t = ns.Ledger.TotalsFor(col.keys, all)
  self.selCap:SetText(C.Caption(title(u, col, last), all and "All characters" or ns.CharLabel(ns.ViewKey()),
    { last and "click a bar to see another" or "" }))
  place(self.selCap, f, 2, y)
  self.selCap:SetWidth(w - 4)
  y = y + 18

  -- The average over the bars that had money in or out.
  local sum, active = 0, 0
  for _, c in ipairs(series) do
    if c.income > 0 or c.expense > 0 then sum, active = sum + c.net, active + 1 end
  end
  local avg = active > 0 and sum / active or nil
  local inc, exp = C.MoneyEntries(t.byInc), C.MoneyEntries(t.byExp)
  local noun = NOUN[u]
  local vsAvg = ""
  if avg and (t.income > 0 or t.expense > 0) then
    local diff = t.net - avg
    vsAvg = (diff >= 0 and "above" or "below") .. " your average " .. noun[1]
  end
  self.strip:Set(w, {
    { "Earned", ns.FormatCoins(t.income), C.Biggest(inc, t.income) },
    { "Spent", ns.FormatCoins(t.expense), C.Biggest(exp, t.expense) },
    { "Net", UI.SignedCoins(t.net), t.net > 0 and "profit" or t.net < 0 and "loss" or (t.income > 0 and "even" or "nothing yet") },
    { "Average " .. noun[1], avg and UI.SignedCoins(avg) or "-",
      avg and ("over " .. active .. " " .. (active == 1 and noun[1] or noun[2]) .. " with money in or out") or "no money in or out yet",
      tip = vsAvg ~= "" and function(tt)
        tt:AddLine("Average " .. noun[1], 1, 0.82, 0)
        tt:AddLine("The average net of the " .. noun[2] .. " in the chart that had money in or out. "
          .. title(u, col, last) .. " is " .. vsAvg .. ".", 1, 1, 1, true)
      end or nil },
  })
  place(self.strip, f, 0, y)
  y = y + C.STRIP_H + GAP

  local h
  if w >= 600 then
    local bw = math.floor((w - GAP) / 2)
    place(self.inc, f, 0, y)
    place(self.exp, f, bw + GAP, y)
    local h1 = self.inc:Set(bw, "Where it came from", ns.FormatCoins(t.income), inc, "No money came in.")
    local h2 = self.exp:Set(w - bw - GAP, "Where it went", ns.FormatCoins(t.expense), exp, "Nothing spent.")
    h = math.max(h1, h2)
    self.inc:SetHeight(h)
    self.exp:SetHeight(h)
  else
    place(self.inc, f, 0, y)
    local h1 = self.inc:Set(w, "Where it came from", ns.FormatCoins(t.income), inc, "No money came in.")
    place(self.exp, f, 0, y + h1 + GAP)
    h = h1 + GAP + self.exp:Set(w, "Where it went", ns.FormatCoins(t.expense), exp, "Nothing spent.")
  end
  y = y + h
  local note = C.NotCounted(t)
  if note then
    self.note:SetText(note)
    place(self.note, f, 2, y + 8)
    y = y + 8 + self.note.Fit(w - 4)
    self.note:Show()
  else
    self.note:Hide()
  end
  return y
end

function V:Render(w)
  local f = self.f
  local all, u = scopeAll(), unit()
  self.scope.Refresh()
  self.scope:ClearAllPoints()
  self.scope:SetPoint("TOPRIGHT", f, "TOPLEFT", w, 0)
  self.caption:SetText(C.Caption("Profit", all and "All characters" or ns.CharLabel(ns.ViewKey())))
  place(self.caption, f, 2, 7)
  self.caption:SetWidth(math.max(w - (self.scope.width or 190) - 12, 60))
  local y = 32

  local series = ns.Ledger.Series(u, COUNT[u], all)
  local selIndex = #series
  if ui.sel then
    for i, c in ipairs(series) do if c.key == ui.sel then selIndex = i end end
  end
  y = y + self:Chart(w, y, u, series, selIndex) + 14
  y = self:Picked(w, y, u, series, selIndex) + 6
  return y
end
