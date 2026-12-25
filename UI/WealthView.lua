-- Wealth tab as cards: net worth with what it is made of and how your gold
-- changed, net worth per day, one card per character (click one for its
-- most valuable items) and mail waiting.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local V = {}
MW.views.Wealth = V
local open = {} -- character key -> its items are shown
MW.wealthOpen = open

local GAP = 10
local ITEMS_SHOWN = 8
local function S() return ns.db.settings end
local function range() return S().wealthDays or 30 end

local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end

local function pct(part, whole)
  if not whole or whole <= 0 then return "0%" end
  local p = part * 100 / whole
  if p > 0 and p < 1 then return "<1%" end
  return math.floor(p + 0.5) .. "%"
end

-- Tooltip for frames that carry tipTitle and tipText.
local function tipEnter(self)
  if not self.tipTitle then return end
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:AddLine(self.tipTitle, 1, 0.82, 0)
  if self.tipText then GameTooltip:AddLine(self.tipText, 1, 1, 1, true) end
  GameTooltip:Show()
end
local function tipLeave() GameTooltip:Hide() end
local function tipFrame(parent)
  local t = CreateFrame("Frame", nil, parent)
  t:EnableMouse(true)
  t:SetScript("OnEnter", tipEnter)
  t:SetScript("OnLeave", tipLeave)
  return t
end

-- Axis labels: 60g, 1,500g, or 50s under 1 gold.
local function axisText(copper)
  if copper <= 0 then return "0" end
  if copper >= 10000 then return BreakUpLargeNumbers(math.floor(copper / 10000 + 0.5)) .. "g" end
  return math.floor(copper / 100 + 0.5) .. "s"
end

-- A round step so that three steps reach the highest bar.
local function niceStep(max)
  local per = max / 3
  if per <= 100 then return 100 end
  local p = 10 ^ math.floor(math.log10(per))
  for _, m in ipairs({ 1, 2, 5, 10 }) do
    if m * p >= per then return m * p end
  end
  return 10 * p
end

local function dayLabel(key)
  local y, m, d = key:match("^(%d+)-(%d+)-(%d+)$")
  if not y then return key end
  local t = time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
  return date("%a ", t) .. tonumber(d)
end

---------------------------------------------------------------------------
-- Character card
---------------------------------------------------------------------------
local CLASS_TEX = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"

local function newItemRow(parent)
  local r = CreateFrame("Button", nil, parent)
  r:SetHeight(22)
  r.hl = W.Flat(r, "BACKGROUND", 1, 1, 1, 0.05)
  r.hl:SetAllPoints()
  r.hl:Hide()
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(16, 16)
  r.icon:SetPoint("LEFT", r, "LEFT", 2, 0)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  r.value = W.Text(r, 11, C.TEXT[1], C.TEXT[2], C.TEXT[3], "RIGHT")
  r.value:SetPoint("RIGHT", r, "RIGHT", -4, 0)
  r.name = W.Text(r, 11, C.TEXT[1], C.TEXT[2], C.TEXT[3])
  r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
  r.name:SetPoint("RIGHT", r.value, "LEFT", -8, 0)
  r:SetScript("OnEnter", function(self)
    self.hl:Show()
    if self.link then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink(self.link)
      GameTooltip:Show()
    end
  end)
  r:SetScript("OnLeave", function(self) self.hl:Hide() GameTooltip:Hide() end)
  r:SetScript("OnClick", function(self)
    if self.link and IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then ChatEdit_InsertLink(self.link) end
  end)
  return r
end

local function newCharCard(parent)
  local c = C.Card(parent, true)
  c.box = C.IconBox(c, 26)
  c.box:SetPoint("TOPLEFT", c, "TOPLEFT", 14, -12)
  c.name = W.Text(c, 14, 1, 1, 1)
  c.total = W.Text(c, 16, 1, 1, 1, "RIGHT")
  c.total:SetPoint("TOPRIGHT", c, "TOPRIGHT", -14, -16)
  c.tags = { C.Tag(c), C.Tag(c), C.Tag(c) }
  c.bar = C.Bar(c, 6)
  c.leg = { C.Legend(c), C.Legend(c), C.Legend(c) }
  c.share = W.Text(c, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  c.more = W.Text(c, 11, C.GREY[1], C.GREY[2], C.GREY[3], "RIGHT")
  c.chev = c:CreateTexture(nil, "ARTWORK")
  c.chev:SetSize(12, 12)
  c.line = C.Line(c)
  c.heads = { C.Label(c), C.Label(c) }
  c.empties = { C.Para(c, 11, C.DIM), C.Para(c, 11, C.DIM) }
  c.rows = C.Pool(function() return newItemRow(c) end)
  c:SetScript("OnClick", function(self)
    open[self.key] = not open[self.key] or nil
    MW.Refresh()
  end)
  function c.OnHover(_, on)
    c.more:SetTextColor(on and 1 or C.GREY[1], on and 0.85 or C.GREY[2], on and 0.55 or C.GREY[3])
  end
  return c
end

-- Fills a character card; returns its height.
local function fillChar(c, cw, ch, account)
  local rec = ns.db.chars[ch.key] or {}
  c.key = ch.key
  c:SetWidth(cw)
  -- Class icon and color when the game has them, a person otherwise.
  local coords = rec.class and type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[rec.class]
  if not (coords and c.box:SetGameIcon(CLASS_TEX, coords)) then c.box:SetIcon("person") end
  local cc = rec.class and type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[rec.class]
  if cc and cc.r then c.name:SetTextColor(cc.r, cc.g, cc.b) else c.name:SetTextColor(1, 1, 1) end
  c.name:SetText(ns.CharLabel(ch.key))
  c.total:SetText(ns.FormatCoins(ch.total, true))
  -- Name, then tags while they fit left of the total.
  local room = cw - 48 - C.TextWidth(c.total, 60) - 24
  c.name:SetWidth(0)
  local nameW = math.min(C.TextWidth(c.name, 100) + 2, math.max(room, 40))
  place(c.name, c, 48, 17)
  c.name:SetWidth(nameW)
  local tags = {}
  if ch.key == ns.charKey then tags[#tags + 1] = { "you" } end
  if rec.level then tags[#tags + 1] = { "level " .. rec.level } end
  if ns.IsBankAlt(ch.key) then tags[#tags + 1] = { "bank alt", C.BLUE } end
  local x = 48 + nameW + 8
  for i, tag in ipairs(c.tags) do
    local t = tags[i]
    if t then
      local tw = tag:Set(t[1], t[2])
      if x + tw <= 48 + room then
        place(tag, c, x, 14)
        tag:Show()
        x = x + tw + 5
      else
        tag:Hide()
      end
    else
      tag:Hide()
    end
  end
  -- Gold, bags and bank as one bar.
  local inner = cw - 28
  local total = math.max(ch.total, 0)
  place(c.bar, c, 14, 50)
  c.bar:Set(inner, total > 0 and {
    { ch.gold / total, C.GOLD }, { ch.bags / total, C.ITEMS }, { ch.bank / total, C.BANK },
  } or {})
  local lx = 14
  local legs = {
    { C.GOLD, "Gold " .. ns.FormatCoins(ch.gold, true) },
    { C.ITEMS, "Bags " .. ns.FormatCoins(ch.bags, true) },
    { C.BANK, "Bank " .. (ch.bankScanned and ns.FormatCoins(ch.bank, true) or "|cff8d8d96not seen yet|r") },
  }
  for i, l in ipairs(c.leg) do
    local lw = l:Set(legs[i][1], legs[i][2])
    place(l, c, lx, 64)
    lx = lx + lw + 14
  end
  c.share:SetText(pct(ch.total, account) .. " of your account")
  place(c.share, c, 14, 86)
  local isOpen = open[ch.key]
  c.more:SetText(isOpen and "Hide items" or "Top items")
  c.more:ClearAllPoints()
  c.more:SetPoint("TOPRIGHT", c, "TOPRIGHT", -28, -86)
  C.SetIcon(c.chev, "chev", C.GREY, isOpen)
  c.chev:ClearAllPoints()
  c.chev:SetPoint("TOPRIGHT", c, "TOPRIGHT", -12, -86)
  local h = 110
  local n = 0
  if isOpen then
    -- The most valuable items in bags and in the bank, side by side when there is room.
    place(c.line, c, 1, h - 4)
    c.line:SetWidth(cw - 2)
    c.line:Show()
    local lists = {
      { "In bags", rec.bagTop, "Log in on this character to list its items." },
      { "In the bank", rec.bankTop, ch.bankScanned and "Nothing of value." or "Open the bank on this character once." },
    }
    local two = cw >= 520
    local colW = two and math.floor((inner - 16) / 2) or inner
    local y0, bottom = h + 8, h
    for i, l in ipairs(lists) do
      local x0 = (two and i == 2) and (14 + colW + 16) or 14
      local y = (two or i == 1) and y0 or bottom + 10
      c.heads[i]:SetText(l[1]:upper())
      place(c.heads[i], c, x0, y)
      y = y + 16
      local items = l[2] or {}
      if #items == 0 then
        c.empties[i]:SetText(l[3])
        place(c.empties[i], c, x0, y + 2)
        y = y + c.empties[i].Fit(colW) + 6
        c.empties[i]:Show()
      else
        c.empties[i]:Hide()
        for k = 1, math.min(#items, ITEMS_SHOWN) do
          local it = items[k]
          n = n + 1
          local r = c.rows(n)
          place(r, c, x0, y)
          r:SetWidth(colW)
          r.link = it.link
          r.icon:SetTexture(it.link and select(10, ns.GetItemInfo(it.link)) or "Interface\\Icons\\INV_Misc_QuestionMark")
          local name = it.link and it.link:gsub("%[(.-)%]", "%1") or "?"
          r.name:SetText(name .. ((it.qty or 1) > 1 and ("  " .. C.Hex(C.DIM) .. "x" .. it.qty .. "|r") or ""))
          r.value:SetText(ns.FormatCoins(it.value))
          r:Show()
          y = y + 22
        end
      end
      bottom = math.max(bottom, y)
    end
    h = bottom + 10
  else
    c.line:Hide()
    for i = 1, 2 do c.heads[i]:SetText("") c.empties[i]:Hide() end
  end
  c.rows.HideFrom(n + 1)
  c:SetHeight(h)
  return h
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
function V:Build(f)
  self.f = f
  local hero = C.Card(f)
  self.hero = hero
  hero.cap = C.Label(hero)
  hero.big = W.Text(hero, 26, 1, 1, 1)
  hero.cap2 = C.Label(hero)
  hero.mini = {}
  for i = 1, 3 do
    local m = tipFrame(hero)
    m.label = W.Text(m, 11, C.SUB[1], C.SUB[2], C.SUB[3])
    m.label:SetPoint("TOPLEFT", m, "TOPLEFT", 0, 0)
    m.value = W.Text(m, 14, 1, 1, 1)
    m.value:SetPoint("TOPLEFT", m, "TOPLEFT", 0, -17)
    hero.mini[i] = m
  end
  hero.div = C.Line(hero, true)
  hero.hline = C.Line(hero)
  hero.cap3 = C.Label(hero)
  hero.bar = C.Bar(hero, 10)
  hero.leg = {}
  for i = 1, 3 do
    local l = {}
    l.sw = W.Flat(hero, "ARTWORK", 1, 1, 1, 1)
    l.sw:SetSize(9, 9)
    l.name = W.Text(hero, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3])
    l.amt = W.Text(hero, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3], "RIGHT")
    l.pct = W.Text(hero, 11, C.SUB[1], C.SUB[2], C.SUB[3], "RIGHT")
    l.hit = tipFrame(hero)
    hero.leg[i] = l
  end

  local ch = C.Card(f)
  self.chart = ch
  ch.cap = C.Label(ch)
  ch.lg1, ch.lg2 = C.Legend(ch), C.Legend(ch)
  ch.range = C.Switch(ch, { { 7, "7 days" }, { 30, "30 days" }, { 90, "90 days" } }, range,
    function(v) S().wealthDays = (v ~= 30) and v or nil MW.Refresh() end)
  ch.range:SetPoint("TOPRIGHT", ch, "TOPRIGHT", -12, -10)
  ch.grid = {}
  for i = 1, 4 do
    ch.grid[i] = { line = W.Flat(ch, "BORDER", 1, 1, 1, i == 1 and 0.12 or 0.05), label = W.Text(ch, 10, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT") }
  end
  ch.bars = C.Pool(function()
    local b = CreateFrame("Frame", nil, ch)
    b.hl = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.05)
    b.hl:SetAllPoints()
    b.hl:Hide()
    b.gold = W.Flat(b, "ARTWORK", C.GOLD[1], C.GOLD[2], C.GOLD[3], 1)
    b.items = W.Flat(b, "ARTWORK", C.ITEMS[1], C.ITEMS[2], C.ITEMS[3], 1)
    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
      local d = self.day
      if not d then return end
      self.hl:Show()
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:AddLine(C.DayText(d.key), 1, 0.82, 0)
      GameTooltip:AddDoubleLine("Gold", ns.FormatCoins(d.gold), 1, 1, 1, 1, 1, 1)
      GameTooltip:AddDoubleLine("Items", ns.FormatCoins(d.worth - d.gold), 1, 1, 1, 1, 1, 1)
      GameTooltip:AddDoubleLine("Net worth", ns.FormatCoins(d.worth), 1, 0.82, 0, 1, 1, 1)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self.hl:Hide() GameTooltip:Hide() end)
    return b
  end)
  ch.days = C.Pool(function() return W.Text(ch, 10, 0.56, 0.56, 0.6, "CENTER") end)
  ch.vlab = W.Text(ch, 11, 1, 1, 1, "CENTER")
  ch.empty = C.Para(ch, 12, C.DIM)

  self.charCap = C.Label(f)
  self.chars = C.Pool(function() return newCharCard(f) end)

  -- Mail waiting, per character.
  local mail = C.Card(f)
  self.mail = mail
  mail.cap = C.Label(mail)
  mail.cap:SetPoint("TOPLEFT", mail, "TOPLEFT", 14, -13)
  mail.line = C.Line(mail)
  mail.line:SetPoint("TOPLEFT", mail, "TOPLEFT", 1, -34)
  mail.line:SetPoint("TOPRIGHT", mail, "TOPRIGHT", -1, -34)
  mail.rows = C.Pool(function()
    local r = CreateFrame("Frame", nil, mail)
    r:SetHeight(24)
    r.bg = W.Flat(r, "BACKGROUND", 1, 1, 1, 0.025)
    r.bg:SetAllPoints()
    r.box = C.IconBox(r, 18, 12)
    r.box:SetPoint("LEFT", r, "LEFT", 6, 0)
    r.box:SetIcon("mail")
    r.cols = {}
    local x = -10
    for k, cw in ipairs({ 150, 90, 70 }) do
      local t = W.Text(r, 11, C.TEXT[1], C.TEXT[2], C.TEXT[3], "RIGHT")
      t:SetWidth(cw)
      t:SetPoint("RIGHT", r, "RIGHT", x, 0)
      x = x - cw - 10
      r.cols[k] = t
    end
    r.name = W.Text(r, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3])
    r.name:SetPoint("LEFT", r.box, "RIGHT", 8, 0)
    r.name:SetPoint("RIGHT", r.cols[3], "LEFT", -10, 0)
    return r
  end)

  self.foot = C.Para(f, 11, C.DIM)
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------
function V:Hero(w, y, chars)
  local f, hero = self.f, self.hero
  local Wl = ns.Wealth
  local g, b, k = 0, 0, 0
  for _, c in ipairs(chars) do g, b, k = g + c.gold, b + c.bags, k + c.bank end
  local worth = g + b + k
  place(hero, f, 0, y)
  local wide = w >= 700
  local lw = wide and math.floor((w - 36 - 22) * 0.5) or (w - 36)

  hero.cap:SetText(C.Caption("Net worth", { #chars == 1 and "one character" or "all characters" }))
  place(hero.cap, hero, 18, 16)
  hero.cap:SetWidth(lw)
  hero.big:SetText(ns.FormatCoins(worth))
  place(hero.big, hero, 18, 32)
  hero.cap2:SetText(C.Caption("Gold change"))
  place(hero.cap2, hero, 18, 72)
  hero.cap2:SetWidth(lw)
  local periods = {
    { "Today", ns.DayKey(), "today" },
    { "This week", ns.WeekDayKeys()[1], "this week" },
    { "This month", ns.MonthKey() .. "-01", "this month" },
  }
  local mw = math.floor(lw / 3)
  for i, m in ipairs(hero.mini) do
    local p = periods[i]
    local d = Wl.GoldChange(p[2])
    m.label:SetText(p[1])
    m.label:SetWidth(mw - 8)
    m.value:SetText(d and UI.SignedCoins(d) or (C.Hex(C.DIM) .. "-|r"))
    m.value:SetWidth(mw - 8)
    m:SetSize(mw - 8, 34)
    place(m, hero, 18 + (i - 1) * mw, 90)
    m.tipTitle = "Gold change " .. p[3]
    m.tipText = d and ("How much the gold on all your characters went up or down since the start of " .. p[3]
      .. ". It counts everything: loot, sales, purchases, repairs and gold sent to other players.")
      or "Not known yet. Ledger needs to see your gold on an earlier day first."
  end
  local leftBottom = 124

  -- What it is made of: to the right, or under it when the window is narrow.
  local x1, rw, ry
  if wide then
    x1 = 18 + lw + 22
    rw = w - 18 - x1
    ry = 16
    place(hero.div, hero, 18 + lw + 11, 16)
    hero.div:Show()
    hero.hline:Hide()
  else
    x1, rw = 18, w - 36
    ry = leftBottom + 18
    place(hero.hline, hero, 18, ry - 9)
    hero.hline:SetWidth(rw)
    hero.hline:Show()
    hero.div:Hide()
  end
  hero.cap3:SetText(C.Caption("What it is made of"))
  place(hero.cap3, hero, x1, ry)
  place(hero.bar, hero, x1, ry + 18)
  hero.bar:Set(rw, worth > 0 and { { g / worth, C.GOLD }, { b / worth, C.ITEMS }, { k / worth, C.BANK } } or {})
  local dim = C.Hex(C.DIM)
  local legs = {
    { C.GOLD, "Gold on all characters", nil, g,
      "The gold each character had when Ledger last saw it. Log in a character to update it." },
    { C.ITEMS, "Items in bags", "auction or vendor value", b,
      "Each item counts at its TSM or Auctionator price when that beats the vendor price, otherwise at the vendor price. Bind on pickup items count at the vendor price." },
    { C.BANK, "Items in banks", "updated when you open a bank", k,
      "Valued the same way as bags, and updated each time you open the bank on that character." },
  }
  local nw = math.max(rw - 17 - 44 - 90 - 8, 40)
  local ly = ry + 40
  for i, l in ipairs(hero.leg) do
    local d = legs[i]
    l.sw:SetVertexColor(d[1][1], d[1][2], d[1][3], 1)
    place(l.sw, hero, x1, ly + 3)
    l.pct:SetText(pct(d[4], worth))
    l.pct:SetWidth(40)
    l.pct:ClearAllPoints()
    l.pct:SetPoint("TOPRIGHT", hero, "TOPLEFT", x1 + rw, -ly)
    l.amt:SetText(ns.FormatCoins(d[4]))
    l.amt:SetWidth(90)
    l.amt:ClearAllPoints()
    l.amt:SetPoint("TOPRIGHT", hero, "TOPLEFT", x1 + rw - 44, -ly)
    -- The dim hint only when it fits; the tooltip always has the full story.
    local text = d[2]
    if d[3] then
      l.name:SetText(d[2] .. "  " .. dim .. d[3] .. "|r")
      if C.TextWidth(l.name, (#d[2] + #d[3] + 2) * 6) <= nw then text = nil end
    end
    if text then l.name:SetText(text) end
    place(l.name, hero, x1 + 17, ly)
    l.name:SetWidth(nw)
    l.hit.tipTitle, l.hit.tipText = d[2], d[5]
    place(l.hit, hero, x1, ly - 4)
    l.hit:SetSize(rw, 20)
    ly = ly + 22
  end
  local h = math.max(wide and leftBottom or 0, ly - 6) + 16
  if wide then hero.div:SetHeight(h - 32) end
  hero:SetSize(w, h)
  return h
end

function V:Chart(w, y)
  local f, ch = self.f, self.chart
  place(ch, f, 0, y)
  local H, top, PH = 220, 50, 132
  ch:SetSize(w, H)
  ch.range.Refresh()
  -- Days since tracking began; leading days with nothing known are left out.
  local n = range()
  local hist = ns.Wealth.History(n)
  local first
  for i, d in ipairs(hist) do if d.known then first = i break end end
  local days = {}
  if first then for i = first, #hist do days[#days + 1] = hist[i] end end
  local since = first and first > 1 and hist[first].key
  ch.cap:SetText(C.Caption("Net worth", { since and ("since tracking began, " .. C.DayText(since):gsub(", %d+$", "")) or ("last " .. n .. " days") }))
  place(ch.cap, ch, 16, 16)
  local cw = C.TextWidth(ch.cap, 220)
  local lx = 16 + cw + 16
  lx = lx + ch.lg1:Set(C.GOLD, "Gold") + 12
  ch.lg2:Set(C.ITEMS, "Items")
  place(ch.lg1, ch, 16 + cw + 16, 14)
  place(ch.lg2, ch, lx, 14)
  local fits = lx + (ch.lg2.width or 40) < w - (ch.range.width or 200) - 20
  ch.lg1:SetShown(fits)
  ch.lg2:SetShown(fits)

  local left, right = 54, 18
  local plotW = w - left - right
  if #days == 0 then
    for _, gr in ipairs(ch.grid) do gr.line:Hide() gr.label:Hide() end
    ch.bars.HideFrom(1)
    for _, t in ipairs(ch.days.list) do t:Hide() end
    ch.vlab:Hide()
    ch.empty:SetText("Your net worth shows here, one bar per day, from your first day with Ledger.")
    place(ch.empty, ch, left, top + 40)
    ch.empty.Fit(plotW)
    ch.empty:Show()
    return H
  end
  ch.empty:Hide()
  local max = 0
  for _, d in ipairs(days) do if d.worth > max then max = d.worth end end
  local step = niceStep(max)
  local scale = PH / (3 * step)
  for i, gr in ipairs(ch.grid) do
    local gy = top + PH - (i - 1) * step * scale
    gr.line:ClearAllPoints()
    gr.line:SetPoint("TOPLEFT", ch, "TOPLEFT", left, -math.floor(gy + 0.5))
    gr.line:SetSize(plotW, 1)
    gr.line:Show()
    gr.label:SetText(axisText((i - 1) * step))
    gr.label:SetWidth(left - 12)
    gr.label:ClearAllPoints()
    gr.label:SetPoint("RIGHT", ch, "TOPLEFT", left - 8, -math.floor(gy + 0.5))
    gr.label:Show()
  end
  local colW = plotW / #days
  local bw = math.max(math.min(math.floor(colW * 0.62), 56), 2)
  -- Labels every few days so they do not run into each other; always today.
  local every = math.max(1, math.ceil(46 / colW))
  local nLab = 0
  for i, d in ipairs(days) do
    local b = ch.bars(i)
    local cx = left + (i - 0.5) * colW
    b.day = d
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", ch, "TOPLEFT", math.floor(cx - bw / 2 + 0.5), -top)
    b:SetSize(bw, PH)
    local gh = math.floor(math.max(d.gold, 0) * scale + 0.5)
    local ih = math.floor(math.max(d.worth - d.gold, 0) * scale + 0.5)
    b.gold:ClearAllPoints()
    b.gold:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
    b.gold:SetSize(bw, math.max(gh, 1))
    b.gold:SetShown(gh > 0)
    b.items:ClearAllPoints()
    b.items:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, gh)
    b.items:SetSize(bw, math.max(ih, 1))
    b.items:SetShown(ih > 0)
    b:Show()
    local last = i == #days
    if last or ((#days - i) % every == 0 and #days - i >= every) then
      nLab = nLab + 1
      local t = ch.days(nLab)
      t:SetText(last and "Today" or dayLabel(d.key))
      if last then t:SetTextColor(0.92, 0.92, 0.93) else t:SetTextColor(0.56, 0.56, 0.6) end
      t:SetWidth(math.max(colW * every, 46))
      t:ClearAllPoints()
      t:SetPoint("TOP", ch, "TOPLEFT", math.floor(cx + 0.5), -(top + PH + 7))
      t:Show()
    end
  end
  ch.bars.HideFrom(#days + 1)
  for i = nLab + 1, #ch.days.list do ch.days.list[i]:Hide() end
  -- Today's value over its bar, kept inside the card.
  local d = days[#days]
  local cx = left + (#days - 0.5) * colW
  local barTop = top + PH - math.floor(math.max(d.worth, 0) * scale + 0.5)
  ch.vlab:SetText(ns.FormatCoins(d.worth))
  ch.vlab:ClearAllPoints()
  local half = C.TextWidth(ch.vlab, 70) / 2
  if cx + half > w - 8 then
    ch.vlab:SetPoint("BOTTOMRIGHT", ch, "TOPLEFT", w - 8, -(barTop - 4))
  else
    ch.vlab:SetPoint("BOTTOM", ch, "TOPLEFT", math.floor(cx + 0.5), -(barTop - 4))
  end
  ch.vlab:Show()
  return H
end

function V:Characters(w, y, chars, account)
  local f = self.f
  self.charCap:SetText(C.Caption("Characters", { "click one for its most valuable items" }))
  place(self.charCap, f, 2, y)
  self.charCap:SetWidth(w - 4)
  y = y + 18
  local y0 = y - 18
  local cols = w >= 600 and 2 or 1
  local cw = math.floor((w - (cols - 1) * GAP) / cols)
  local heights = {}
  for i, ch in ipairs(chars) do
    local c = self.chars(i)
    local col = (i - 1) % cols
    heights[i] = fillChar(c, (cols == 2 and col == 1) and (w - cw - GAP) or cw, ch, account)
    c:Show()
  end
  -- Cards side by side share the height of the taller one.
  for i = 1, #chars, cols do
    local rowH = heights[i]
    if cols == 2 and heights[i + 1] then rowH = math.max(rowH, heights[i + 1]) end
    for k = i, math.min(i + cols - 1, #chars) do
      local c = self.chars(k)
      place(c, f, (k - i) * (cw + GAP), y)
      c:SetHeight(rowH)
    end
    y = y + rowH + GAP
  end
  if #chars > 0 then y = y - GAP end
  self.chars.HideFrom(#chars + 1)
  return y - y0
end

function V:Mail(w, y)
  local mail = self.mail
  local list = ns.Inventory and ns.Inventory.MailList() or {}
  if #list == 0 then mail:Hide() return 0 end
  place(mail, self.f, 0, y)
  mail.cap:SetText(C.Caption("Mail waiting", { "seen when you last opened that mailbox" }))
  local ry = 40
  for i, m in ipairs(list) do
    local r = mail.rows(i)
    place(r, mail, 8, ry)
    r:SetWidth(w - 16)
    r.bg:SetShown(i % 2 == 1)
    r.name:SetText(ns.CharLabel(m.key) .. (m.incoming > 0 and ("  " .. C.Hex(C.DIM) .. "+" .. m.incoming .. " you sent|r") or ""))
    r.cols[3]:SetText(m.count == 1 and "1 mail" or (m.count .. " mails"))
    r.cols[2]:SetText(m.gold > 0 and ns.FormatCoins(m.gold, true) or (C.Hex(C.DIM) .. "no gold|r"))
    local left = ns.Inventory.DaysText(m.expires)
    r.cols[1]:SetText((m.expires and m.expires > time()) and ("expires in " .. left) or left)
    r:Show()
    ry = ry + 24
  end
  mail.rows.HideFrom(#list + 1)
  local h = ry + 10
  mail:SetSize(w, h)
  mail:Show()
  return h
end

function V:Render(w)
  local chars = ns.Wealth.Characters()
  local account = 0
  for _, c in ipairs(chars) do account = account + c.total end
  local y = 0
  y = y + self:Hero(w, y, chars) + GAP
  y = y + self:Chart(w, y) + 16
  y = y + self:Characters(w, y, chars, account) + 16
  local mh = self:Mail(w, y)
  if mh > 0 then y = y + mh + 12 end
  self.foot:SetText("Characters show up here after you log in on them once. Bank values update when you open the bank on that character.")
  place(self.foot, self.f, 2, y)
  y = y + self.foot.Fit(w - 4) + 6
  return y
end
