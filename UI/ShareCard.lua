-- Share card: a designed summary of today, this week, this month or the
-- current session, made for screenshots. "Take picture" hides the rest of
-- the interface for a moment, takes the screenshot and brings it back.
-- /loa card [today|week|month|session]
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local SC = {}
ns.ShareCard = SC

local ART = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\"
local PERIODS = { { "today", "Today" }, { "week", "This week" }, { "month", "This month" }, { "session", "Session" } }
local CAT_NAMES = {
  loot = "Looted", vendor = "Sold to vendors", auction = "Auction house", quest = "Quests", mail = "Mail",
  trade = "Trades", craft = "Crafting", other = "Other",
}

local card

local function catName(cat)
  return CAT_NAMES[cat] or (tostring(cat):gsub("^%l", string.upper))
end

-- What the card shows for a period: a big number, three small ones and up
-- to three lines.
function SC.Data(period)
  local d = { lines = {} }
  if period == "session" then
    local S = ns.Session
    local value = S.ItemValue()
    d.label = "Made this session"
    d.big = (S.coinLooted or 0) + value
    d.minis = {
      { "Gold per hour", ns.FormatMoney(S.GoldPerHour(), true) },
      { "Time", ns.FormatDuration(S.Elapsed()) },
      { "Items", ns.FormatMoney(value, true) },
    }
    local best = ns.Tracker and ns.Tracker.best
    if best and best.link then d.lines[#d.lines + 1] = { "Best drop", best.link .. ((best.qty or 1) > 1 and (" x" .. best.qty) or ""), ns.FormatMoney(best.value or 0, true) } end
  else
    local key = (period == "today") and "day" or period
    local t = ns.Ledger.Totals(key, nil, true)
    d.label = ({ today = "Earned today", week = "Earned this week", month = "Earned this month" })[period]
    d.big = t.net
    d.minis = {
      { "Income", ns.FormatMoney(t.income, true) },
      { "Spent", ns.FormatMoney(t.expense, true) },
      { "Gold per hour", ns.FormatMoney(ns.Session.GoldPerHour(), true) },
    }
    local list = {}
    for cat, v in pairs(t.byInc or {}) do list[#list + 1] = { cat, v } end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    for i = 1, math.min(3, #list) do
      d.lines[#d.lines + 1] = { i == 1 and "Top source" or "", catName(list[i][1]), ns.FormatMoney(list[i][2], true) }
    end
  end
  return d
end

local function build()
  local W, T = UI.W, ns.Theme
  -- No parent: the card stays on screen while the interface is hidden.
  local f = CreateFrame("Frame", "LedgerOfAzerothShareCard", nil)
  local CW = 480
  f:SetSize(CW, 290)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
  f:SetScale(UIParent:GetScale() or 1)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  W.Box(f, nil, "window")

  T.Logo(f, 34, 18, -16)
  f.who = W.Text(f, 12, 0.92, 0.92, 0.92, "RIGHT")
  f.who:SetPoint("TOPRIGHT", -20, -20)
  f.when = W.Text(f, 11, 0.6, 0.6, 0.64, "RIGHT")
  f.when:SetPoint("TOPRIGHT", f.who, "BOTTOMRIGHT", 0, -3)
  local rule = T.Line(f)
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", 18, -66)
  rule:SetPoint("TOPRIGHT", -18, -66)

  f.label = W.Text(f, 12, 0.66, 0.66, 0.7)
  f.label:SetPoint("TOPLEFT", 20, -80)
  f.big = W.Text(f, 30, 1, 1, 1)
  T.Font(f.big, 30, nil, "display")
  f.big:SetPoint("TOPLEFT", f.label, "BOTTOMLEFT", 0, -4)

  f.minis = {}
  for i = 1, 3 do
    local m = CreateFrame("Frame", nil, f)
    -- Three even boxes across the card, in the calm "box" shape (the
    -- fancier card corners look odd this small).
    local mw = math.floor((CW - 40 - 2 * 10) / 3)
    m:SetSize(mw, 46)
    m:SetPoint("TOPLEFT", 20 + (i - 1) * (mw + 10), -140)
    W.Box(m, nil, "box")
    m.k = W.Text(m, 10, 0.6, 0.6, 0.64)
    m.k:SetPoint("TOPLEFT", 8, -7)
    m.v = W.Text(m, 13, 0.95, 0.95, 0.95)
    m.v:SetPoint("BOTTOMLEFT", 8, 7)
    f.minis[i] = m
  end
  f.lines = {}
  for i = 1, 3 do
    local l = {}
    l.k = W.Text(f, 11, 0.6, 0.6, 0.64)
    l.k:SetPoint("TOPLEFT", 20, -202 - (i - 1) * 18)
    l.k:SetWidth(80)
    l.n = W.Text(f, 12, 0.92, 0.92, 0.92)
    l.n:SetPoint("TOPLEFT", 104, -202 - (i - 1) * 18)
    l.n:SetWidth(240)
    l.k:SetJustifyH("LEFT")
    l.n:SetJustifyH("LEFT")
    l.n:SetWordWrap(false)
    l.v = W.Text(f, 12, 1, 1, 1, "RIGHT")
    l.v:SetPoint("TOPRIGHT", -84, -202 - (i - 1) * 18)
    f.lines[i] = l
  end
  -- A wax seal in the corner: the mark of the ledger.
  f.seal = f:CreateTexture(nil, "OVERLAY")
  f.seal:SetSize(62, 62)
  f.seal:SetPoint("BOTTOMRIGHT", -14, 12)
  f.seal:SetTexture(ART .. "seal")
  if f.seal.SetRotation then pcall(f.seal.SetRotation, f.seal, 0.2) end

  -- Controls, hidden while the picture is taken.
  local bar = CreateFrame("Frame", nil, f)
  bar:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -6)
  f.layoutExtra = bar -- the buttons under the card (the layout check counts them in)
  bar:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -6)
  bar:SetHeight(64)
  f.bar = bar
  -- Row 1: the period, four even buttons across the card's width.
  -- Row 2: the actions, on the right.
  f.tabs = {}
  local gap = 6
  local tw = math.floor((CW - gap * (#PERIODS - 1)) / #PERIODS)
  for i, p in ipairs(PERIODS) do
    local b = W.Button(bar, tw, p[2], function() SC.Show(p[1]) end)
    b:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) * (tw + gap), 0)
    b.period = p[1]
    f.tabs[#f.tabs + 1] = b
  end
  local close = W.Button(bar, 90, "Close", function() f:Hide() end)
  close:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
  local shot = W.Button(bar, 140, "Take picture", function() SC.Picture() end, true)
  shot:SetPoint("RIGHT", close, "LEFT", -gap, 0)
  tinsert(UISpecialFrames, "LedgerOfAzerothShareCard")
  f:Hide()
  card = f
  ns.Theme.OnChange(function() if f:IsShown() then SC.Show(f.period) end end)
end

function SC.Show(period)
  if not card then build() end
  period = period or (card and card.period) or "today"
  card.period = period
  local d = SC.Data(period)
  local f = card
  f.who:SetText(ns.CharLabel and ns.CharLabel(ns.charKey) or (UnitName("player") or ""))
  f.when:SetText(date("%B %d, %Y"))
  f.label:SetText(d.label)
  f.big:SetText(d.big >= 0 and ns.FormatMoney(d.big, true) or UI.SignedMoney(d.big))
  for i, m in ipairs(f.minis) do
    local v = d.minis[i]
    m:SetShown(v ~= nil)
    if v then m.k:SetText(v[1]) m.v:SetText(v[2]) end
  end
  for i, l in ipairs(f.lines) do
    local v = d.lines[i]
    l.k:SetText(v and v[1] or "")
    l.n:SetText(v and v[2] or "")
    l.v:SetText(v and v[3] or "")
  end
  if #d.lines == 0 then f.lines[1].k:SetText("") f.lines[1].n:SetText("") f.lines[1].k:SetWidth(300) f.lines[1].k:SetText("Nothing counted yet.")
  else f.lines[1].k:SetWidth(80) end
  local sc = ns.Theme.C("seal")
  f.seal:SetVertexColor(sc[1], sc[2], sc[3], 1)
  for _, b in ipairs(f.tabs) do
    if b.SetSelected then b:SetSelected(b.period == period) end
    b:SetAlpha(b.period == period and 1 or 0.7)
  end
  f:Show()
end

function SC.Toggle(period)
  if card and card:IsShown() and (not period or period == card.period) then card:Hide() else SC.Show(period) end
end

-- Hide everything else, take the screenshot, bring it all back.
function SC.Picture()
  if not card or not Screenshot then return end
  if InCombatLockdown and InCombatLockdown() then
    ns.Print("Not in combat: the interface can't be hidden for the picture right now.")
    return
  end
  card.bar:Hide()
  local hid = UIParent:IsShown()
  if hid then UIParent:Hide() end
  ns.After(0.1, function()
    pcall(Screenshot)
    ns.After(0.5, function()
      if hid and not UIParent:IsShown() then UIParent:Show() end
      card.bar:Show()
      ns.Print("Picture saved in your World of Warcraft Screenshots folder.")
    end)
  end)
end
