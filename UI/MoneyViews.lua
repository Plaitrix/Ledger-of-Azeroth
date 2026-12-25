-- Goals and Flips tabs as cards. Goals: one card per gold goal with its
-- progress bar, pace and deadline. Flips: totals, completed flips and
-- items bought but not sold yet.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local GAP = 10
local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
local function plainLink(link) return type(link) == "string" and link:gsub("%[(.-)%]", "%1") or nil end
local function itemIcon(link) return link and select(10, ns.GetItemInfo(link)) end

-- A small text button, such as "Remove"; Set(text) returns its width.
local function linkButton(parent, onClick)
  local b = CreateFrame("Button", nil, parent)
  b.text = W.Text(b, 11, C.GREY[1], C.GREY[2], C.GREY[3])
  b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
  b:SetScript("OnEnter", function(self) self.text:SetTextColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3]) end)
  b:SetScript("OnLeave", function(self) self.text:SetTextColor(C.GREY[1], C.GREY[2], C.GREY[3]) end)
  b:SetScript("OnClick", function(self) onClick(self) end)
  function b.Set(_, text)
    b.text:SetText(text)
    local w = math.floor(C.TextWidth(b.text, 60) + 2)
    b:SetSize(w, 16)
    return w
  end
  return b
end

---------------------------------------------------------------------------
-- Goals
---------------------------------------------------------------------------
local G = {}
MW.views.Goals = G

local function editNote(id) StaticPopup_Show("LEDGEROFAZEROTH_GOAL_NOTE", nil, nil, id) end

local function newGoalCard(parent)
  local c = C.Card(parent)
  c.goalId = false
  c.box = C.IconBox(c, 30)
  c.box:SetPoint("TOPLEFT", c, "TOPLEFT", 14, -14)
  -- A wax seal pressed on goals you reached.
  c.seal = c:CreateTexture(nil, "OVERLAY")
  c.seal:SetSize(54, 54)
  c.seal:SetPoint("TOPRIGHT", c, "TOPRIGHT", -58, -2)
  c.seal:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\seal")
  if c.seal.SetRotation then pcall(c.seal.SetRotation, c.seal, -0.25) end
  c.seal:Hide()
  c.title = W.Text(c, 16, 1, 1, 1)
  c.title:SetPoint("TOPLEFT", c, "TOPLEFT", 54, -14)
  c.tag = C.Tag(c)
  c.note = W.Text(c, 12, 0.91, 0.72, 0.38)
  c.note:SetPoint("TOPLEFT", c, "TOPLEFT", 54, -35)
  c.pct = W.Text(c, 22, 1, 1, 1, "RIGHT")
  c.pct:SetPoint("TOPRIGHT", c, "TOPRIGHT", -16, -14)
  c.bar = C.Bar(c, 10)
  c.minis = C.Minis(c, 4)
  c.status = W.Text(c, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  c.noteBtn = linkButton(c, function() if c.goalId then editNote(c.goalId) end end)
  c.rmBtn = linkButton(c, function() if c.goalId then ns.Goals.Remove(c.goalId) MW.Refresh() end end)
  return c
end

local function perDay(copper) return ns.FormatCoins(copper, true) .. "|cff8d8d96 a day|r" end

local function fillGoal(c, w, d)
  local g = d.goal
  c.goalId = g.id
  c:SetWidth(w)
  c.box:SetIcon(d.done and "check" or "coins", d.done and C.KEPT or nil)
  c.seal:SetShown(d.done and true or false)
  if d.done then local sc = ns.Theme.C("seal") c.seal:SetVertexColor(sc[1], sc[2], sc[3], 1) end
  c.title:SetText("Reach " .. ns.FormatCoins(g.target, true))
  local tw = C.TextWidth(c.title, 120)
  c.tag:Set(ns.Goals.ScopeLabel(g.scope))
  place(c.tag, c, 54 + tw + 10, 15)
  c.note:SetText(g.note or "")
  c.note:SetWidth(w - 54 - 90)
  c.pct:SetText(math.floor(d.pct * 100) .. "%")
  if d.done then c.pct:SetTextColor(C.KEPT[1], C.KEPT[2], C.KEPT[3]) else c.pct:SetTextColor(1, 1, 1) end
  local y = g.note and 58 or 52
  place(c.bar, c, 16, y)
  c.bar:Set(w - 32, { { d.pct, d.done and C.KEPT or C.GOLD } })
  y = y + 20

  local items
  if d.done then
    items = { { "Now", ns.FormatCoins(d.now, true) }, { "Goal", ns.FormatCoins(g.target, true) },
      { "Reached", g.done and C.DayText(date("%Y-%m-%d", g.done)) or "today" }, { "", "" } }
  else
    local pace, eta
    if d.pace == nil then
      pace = "|cff8d8d96-|r"
      eta = "|cff8d8d96-|r"
    elseif d.pace <= 0 then
      pace = UI.SignedCoins(d.pace) .. "|cff8d8d96 a day|r"
      eta = "|cff8d8d96no progress|r"
    else
      pace = "+" .. perDay(d.pace)
      eta = ns.FormatDuration(d.eta):gsub(" %d+m$", "") .. "  |cff8d8d96" .. date("%b %d", time() + d.eta) .. "|r"
    end
    items = {
      { "Now", ns.FormatCoins(d.now, true) },
      { "To go", ns.FormatCoins(d.left, true) },
      { "Your pace", pace, "Your pace", d.pace == nil and "Ledger needs a day of gold history first."
        or ("How much your gold grew per day over the last " .. (d.paceDays or 0) .. " days.") },
      { "At this pace", eta },
    }
  end
  place(c.minis, c, 16, y)
  c.minis:Set(w - 32, items)
  y = y + C.MINI_H + 8

  local status
  if not d.done and g.deadline then
    if d.late then
      status = "|cffcc5a50Deadline passed on " .. date("%b %d", g.deadline) .. ".|r"
    else
      status = "Deadline " .. date("%b %d", g.deadline) .. ", " .. math.ceil(d.daysLeft) .. " days left: needs " .. perDay(d.needPerDay) .. ".  "
        .. (d.onTrack and "|cff5cc46bOn track.|r" or "|cffcc5a50Behind.|r")
    end
  end
  if status then
    c.status:SetText(status)
    c.status:SetWidth(w - 32)
    place(c.status, c, 16, y)
    c.status:Show()
    y = y + 18
  else
    c.status:Hide()
  end
  local bw = c.noteBtn:Set(g.note and "Change the note" or "Add a note")
  place(c.noteBtn, c, 16, y)
  c.rmBtn:Set("Remove this goal")
  place(c.rmBtn, c, 16 + bw + 18, y)
  y = y + 26
  c:SetHeight(y)
  return y
end

function G:Build(f)
  self.f = f
  self.cards = C.Pool(function() return newGoalCard(f) end)
  self.empty = C.Card(f)
  self.empty.box = C.IconBox(self.empty, 30)
  self.empty.box:SetPoint("TOPLEFT", self.empty, "TOPLEFT", 14, -14)
  self.empty.box:SetIcon("coins")
  self.empty.title = W.Text(self.empty, 14, 1, 1, 1)
  self.empty.title:SetPoint("TOPLEFT", self.empty, "TOPLEFT", 54, -15)
  self.empty.title:SetText("No gold goals yet")
  self.empty.text = C.Para(self.empty, 12, C.SUB)
  self.empty.text:SetPoint("TOPLEFT", self.empty, "TOPLEFT", 54, -36)
  self.empty.text:SetText("Type a gold amount in the bar above, then press one of the Add buttons. Days and a note are optional: "
    .. "5000, 30 and Epic mount means reach 5,000g within 30 days for an epic mount.")
end

function G:Render(w)
  local f = self.f
  local list = ns.Goals.List()
  if #list == 0 then
    self.cards.HideFrom(1)
    place(self.empty, f, 0, 0)
    local h = 36 + self.empty.text.Fit(w - 54 - 16) + 16
    self.empty:SetSize(w, h)
    self.empty:Show()
    return h
  end
  self.empty:Hide()
  local y = 0
  for i, d in ipairs(list) do
    local c = self.cards(i)
    place(c, f, 0, y)
    y = y + fillGoal(c, w, d) + GAP
    c:Show()
  end
  self.cards.HideFrom(#list + 1)
  return y
end

---------------------------------------------------------------------------
-- Flips
---------------------------------------------------------------------------
local F = {}
MW.views.Flips = F

function F:Build(f)
  self.f = f
  self.strip = C.Strip(f, 4)
  self.done = C.List(f)
  self.open = C.List(f)
end

function F:Render(w)
  local f, Fl = self.f, ns.Flips
  local monthStart = time({ year = tonumber(date("%Y")), month = tonumber(date("%m")), day = 1, hour = 0 })
  local all, month = Fl.Summary(), Fl.Summary(monthStart)
  self.strip:Set(w, {
    { "This month", UI.SignedCoins(month.profit), month.count .. (month.count == 1 and " flip" or " flips") },
    { "All time", UI.SignedCoins(all.profit), all.count .. (all.count == 1 and " flip, " or " flips, ") .. all.wins .. " with a profit" },
    { "Win rate", all.count > 0 and (math.floor(all.wins * 100 / all.count + 0.5) .. "%") or "-", "flips that made money" },
    { "Tied up", ns.FormatCoins(all.open, true), "in items not sold yet" },
  })
  place(self.strip, f, 0, 0)
  local y = C.STRIP_H + GAP

  local rows = {}
  local done = Fl.Done()
  for i = 1, math.min(#done, 500) do
    local d = done[i]
    local link = d.link or (ns.Sales.Resolve(d.name))
    rows[#rows + 1] = { gameIcon = itemIcon(link) or 134400, name = (plainLink(link) or d.name or "?") .. (d.qty > 1 and ("  |cff9a9aa0x" .. d.qty .. "|r") or ""),
      sub = C.DayText(date("%Y-%m-%d", d.t)), vals = { ns.FormatCoins(d.cost, true), ns.FormatCoins(d.sold, true), UI.SignedCoins(d.profit) }, link = link }
  end
  place(self.done, f, 0, y)
  y = y + self.done:Set(w, { caption = "Completed flips", note = #done > 500 and "the last 500" or nil, page = 25,
    cols = { { "Bought", 80 }, { "Sold", 80 }, { "Profit", 90 } }, rows = rows,
    empty = "Buy an item on the auction house and sell it there again, and the profit shows up here. Buys are read when you take the item out of the Auction won mail, sales when you collect the gold.", emptyIcon = "gavel" }) + GAP

  local orows = {}
  local open = Fl.Open()
  for i = 1, math.min(#open, 500) do
    local o = open[i]
    orows[#orows + 1] = { gameIcon = itemIcon(o.link) or 134400, name = (plainLink(o.link) or o.name or "?") .. (o.qty > 1 and ("  |cff9a9aa0x" .. o.qty .. "|r") or ""),
      sub = "since " .. C.DayText(date("%Y-%m-%d", o.t)), vals = { ns.FormatCoins(o.cost, true), "|cff8d8d96forget|r" }, link = o.link,
      tip = function(tt) tt:AddLine("Click to drop it from the list (for example if you kept it).", 0.6, 0.6, 0.64, true) end,
      onClick = function() ns.Flips.Forget(o.name) MW.Refresh() end }
  end
  place(self.open, f, 0, y)
  y = y + self.open:Set(w, { caption = { "Bought, not sold yet", { "click one to drop it" } },
    cols = { { "Paid", 90 }, { "", 50 } }, rows = orows, empty = "Nothing waiting." })
  return y + 6
end
