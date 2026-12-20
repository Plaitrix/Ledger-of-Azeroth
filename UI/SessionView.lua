-- Session and Loot tabs as cards. Session: this play session at a glance,
-- where you are now, the farm session, experience, the best loot and past
-- sessions. Loot: everything looted this session by value, and the log.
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

-- Items table { [id] = { link, qty } } -> list by value, biggest first.
local function byValue(items)
  local arr = {}
  for _, it in pairs(items or {}) do
    local v, src = ns.Prices.Value(it.link, it.qty)
    arr[#arr + 1] = { link = it.link, qty = it.qty, value = v or 0, src = src }
  end
  table.sort(arr, function(a, b) return a.value > b.value end)
  return arr
end

-- Alt-click watches an item on the HUD (as on the old rows).
local function watchClick(link)
  return function()
    if not (IsAltKeyDown and IsAltKeyDown() and ns.Tracker) then return end
    local id = ns.ItemIDFromLink(link)
    if not id then return end
    local on = ns.Tracker.Toggle(id)
    if on ~= nil then ns.Print((on and "Watching " or "Stopped watching ") .. link .. (on and " on the HUD bar." or ".")) end
    MW.Refresh()
  end
end

local function itemRow(it, sub)
  return {
    gameIcon = itemIcon(it.link) or 134400, name = plainLink(it.link) .. (it.qty > 1 and ("  |cff9a9aa0x" .. it.qty .. "|r") or ""),
    sub = sub, vals = { ns.FormatCoins(it.value), it.src and ("|cff8d8d96" .. it.src .. "|r") or "" },
    link = it.link, onClick = watchClick(it.link),
  }
end

-- A card with a title, a line under it and three values, for "Right now",
-- "Farm session" and "Experience".
local function newPanel(parent)
  local p = C.Card(parent)
  p.box = C.IconBox(p, 26)
  p.box:SetPoint("TOPLEFT", p, "TOPLEFT", 14, -14)
  p.cap = C.Label(p)
  p.title = W.Text(p, 14, 1, 1, 1)
  p.minis = C.Minis(p, 3)
  p.bar = C.Bar(p, 6)
  p.text = C.Para(p, 11, C.SUB)
  -- d = { icon, caption, title, minis = { ... } or nil, text, bar = { frac, color } }
  function p.Fill(_, width, d)
    p:SetWidth(width)
    p.box:SetIcon(d.icon)
    p.cap:SetText(C.Caption(d.caption))
    place(p.cap, p, 50, 14)
    p.cap:SetWidth(width - 64)
    p.title:SetText(d.title or "")
    place(p.title, p, 50, 28)
    p.title:SetWidth(width - 64)
    local y = 56
    if d.bar then
      place(p.bar, p, 14, y)
      p.bar:Set(width - 28, { d.bar })
      p.bar:Show()
      y = y + 14
    else
      p.bar:Hide()
    end
    if d.minis then
      place(p.minis, p, 14, y)
      p.minis:Set(width - 28, d.minis)
      p.minis:Show()
      y = y + C.MINI_H + 6
    else
      p.minis:Hide()
    end
    if d.text then
      p.text:SetText(d.text)
      place(p.text, p, 14, y)
      y = y + p.text.Fit(width - 28) + 4
      p.text:Show()
    else
      p.text:Hide()
    end
    local h = y + 10
    p:SetHeight(h)
    return h
  end
  return p
end

---------------------------------------------------------------------------
-- Session
---------------------------------------------------------------------------
local V = {}
MW.views.Session = V

function V:Build(f)
  self.f = f
  self.caption = C.Label(f)
  self.tag = C.Tag(f)
  self.strip = C.Strip(f, 4)
  self.now = newPanel(f)
  self.farm = newPanel(f)
  self.xp = newPanel(f)
  self.top = C.List(f)
  self.past = C.List(f)
end

local function maxLevel()
  if type(GetMaxLevelForPlayerExpansion) == "function" then
    local ok, v = pcall(GetMaxLevelForPlayerExpansion)
    if ok and tonumber(v) and v > 0 then return v end
  end
  return tonumber(MAX_PLAYER_LEVEL) or 60
end

function V:Render(w)
  local f, Ss = self.f, ns.Session
  local elapsed = Ss.Elapsed()
  local value = Ss.ItemValue()
  local y = 0

  self.caption:SetText(C.Caption("This session", { "started " .. date("%H:%M", Ss.startTime or time()) }))
  place(self.caption, f, 2, 7)
  if Ss.paused then
    local tw = self.tag:Set(Ss.PauseText(), C.COST)
    self.tag:ClearAllPoints()
    self.tag:SetPoint("TOPRIGHT", f, "TOPLEFT", w, -2)
    self.tag:Show()
    self.caption:SetWidth(math.max(w - tw - 12, 60))
  else
    self.tag:Hide()
    self.caption:SetWidth(w - 4)
  end
  y = 28

  self.strip:Set(w, {
    { "Time played", ns.FormatDuration(elapsed), Ss.paused and Ss.PauseText() or "pauses when you are AFK" },
    { "Gold per hour", perHour(Ss.GoldPerHour()), "looted gold + item value",
      tip = function(tt)
        tt:AddLine("Gold per hour", 1, 0.82, 0)
        tt:AddLine("Gold you looted plus what your loot is worth, per hour played this session.", 1, 1, 1, true)
      end },
    { "Looted", ns.FormatCoins(Ss.coinLooted + value), ns.FormatCoins(Ss.coinLooted, true) .. " gold, " .. ns.FormatCoins(value, true) .. " in items" },
    { "Gold change", UI.SignedCoins(Ss.moneyNet), (Ss.moneyNet >= 0 and "+" or "") .. ns.FormatCoins(Ss.CashPerHour(), true) .. "/h, every source",
      tip = function(tt)
        tt:AddLine("Gold change", 1, 0.82, 0)
        tt:AddLine("How much your gold went up or down this session from every source: loot, sales, mail, repairs and purchases.", 1, 1, 1, true)
      end },
  }, { 0.22, 0.26, 0.26, 0.26 })
  place(self.strip, f, 0, y)
  y = y + C.STRIP_H + GAP

  -- Right now and the farm session, side by side when there is room.
  local seg = ns.Segments.Current()
  local nowD
  if seg then
    local dur = GetTime() - seg.start
    local segValue = ns.Prices.ValueOfItems(seg.items)
    nowD = { icon = seg.run and "door" or "map", caption = seg.run and "Run" or "Right now",
      title = seg.run and (seg.run .. ": " .. (seg.instance or "?")) or (seg.zone or "?"),
      minis = { { "Time here", ns.FormatDuration(dur) }, { "Gold + items", ns.FormatCoins(seg.coin + segValue) },
        { "Per hour", perHour(ns.PerHour(seg.coin + segValue, dur)) } } }
  else
    nowD = { icon = "map", caption = "Right now", title = GetZoneText and GetZoneText() or "",
      text = "Nothing counted here yet." }
  end
  local fs = ns.Segments.Farm()
  local best = ns.Segments.BestFarm()
  local bestText = best and ("Your best farm: " .. (best.zone or "?") .. ", " .. perHour(best.gph) .. ".") or nil
  local farmD
  if fs then
    farmD = { icon = "leaf", caption = fs.paused and "Farm session, paused" or "Farm session", title = fs.zone or "Farming",
      minis = { { "Time farming", ns.FormatDuration(fs.time) }, { "Gold + items", ns.FormatCoins(fs.coin + fs.value) },
        { "Per hour", perHour(fs.gph) } }, text = bestText }
  else
    farmD = { icon = "leaf", caption = "Farm session", title = "Not running",
      text = "Start one with the button below or /loa farm to measure a farm on its own." .. (bestText and ("\n" .. bestText) or "") }
  end
  if w >= 600 then
    local bw = math.floor((w - GAP) / 2)
    place(self.now, f, 0, y)
    place(self.farm, f, bw + GAP, y)
    local h = math.max(self.now:Fill(bw, nowD), self.farm:Fill(w - bw - GAP, farmD))
    self.now:SetHeight(h)
    self.farm:SetHeight(h)
    y = y + h + GAP
  else
    place(self.now, f, 0, y)
    y = y + self.now:Fill(w, nowD) + GAP
    place(self.farm, f, 0, y)
    y = y + self.farm:Fill(w, farmD) + GAP
  end

  -- Experience, unless at the top level with nothing gained.
  local level = ns.MyLevel() or 0
  local cur, max = UnitXP("player") or 0, UnitXPMax("player") or 0
  if (Ss.xp or 0) > 0 or (level < maxLevel() and max > 0) then
    local ttl = Ss.TimeToLevel()
    local frac = max > 0 and cur / max or 0
    place(self.xp, f, 0, y)
    y = y + self.xp:Fill(w, { icon = "up", caption = "Experience",
      title = "Level " .. level .. "  |cff8d8d96" .. math.floor(frac * 100) .. "% to level " .. (level + 1) .. "|r",
      bar = { frac, C.BLUE },
      minis = { { "XP gained", BreakUpLargeNumbers(Ss.xp or 0) .. ((Ss.levelsGained or 0) > 0 and ("  |cff8d8d96+" .. Ss.levelsGained .. (Ss.levelsGained == 1 and " level|r" or " levels|r")) or "") },
        { "XP per hour", BreakUpLargeNumbers(math.floor(Ss.XPPerHour())) },
        { "Time to level", ttl and ns.FormatDuration(ttl) or "-" } } }) + GAP
    self.xp:Show()
  else
    self.xp:Hide()
  end

  -- Best loot of the session.
  local items = byValue(Ss.items)
  local rows = {}
  for i = 1, math.min(5, #items) do rows[i] = itemRow(items[i]) end
  place(self.top, f, 0, y)
  y = y + self.top:Set(w, { caption = { "Best loot", { "this session" } }, note = #items > 5 and ("all " .. #items .. " on the Loot tab") or nil,
    cols = { { "", 100 }, { "", 70 } }, rows = rows, empty = "Nothing looted yet this session." }) + GAP

  -- Past sessions.
  local past = {}
  for _, ps in ipairs(ns.db.sessions) do
    if ps.char == ns.ViewKey() then
      local top = ps.top and ps.top[1]
      past[#past + 1] = { icon = "clock", name = ps.zone or "?",
        sub = date("%b %d, %H:%M", ps.t) .. (top and ("  ·  best: " .. plainLink(top.link)) or ""),
        vals = { ns.FormatDuration(ps.duration), ns.FormatCoins(ps.coin + ps.value, true), perHour(ps.gph) },
        link = top and top.link }
      if #past >= 300 then break end
    end
  end
  place(self.past, f, 0, y)
  y = y + self.past:Set(w, { caption = { "Past sessions", { "5 minutes or longer" } }, note = #past >= 300 and "the last 300" or nil, page = 20,
    cols = { { "Time", 70 }, { "Gold + items", 96 }, { "Gold / h", 90 } }, rows = past,
    empty = "Sessions are saved here when you start a new one.", emptyIcon = "clock" })
  return y + 6
end

---------------------------------------------------------------------------
-- Loot
---------------------------------------------------------------------------
local L = {}
MW.views.Loot = L

function L:Build(f)
  self.f = f
  self.all = C.List(f)
  self.log = C.List(f)
end

function L:Render(w)
  local f, Ss = self.f, ns.Session
  local items = byValue(Ss.items)
  local total = 0
  for _, it in ipairs(items) do total = total + it.value end
  local rows = {}
  for i, it in ipairs(items) do rows[i] = itemRow(it) end
  place(self.all, f, 0, 0)
  local y = self.all:Set(w, { caption = { "Looted this session", { "by value" } }, note = #items > 0 and ns.FormatCoins(total) or nil,
    cols = { { "Value", 100 }, { "Price", 70 } }, rows = rows, empty = "Nothing looted yet.",
    foot = #items > 0 and "Alt-click an item to watch it on the HUD. Shift-click links it in chat." or nil }) + GAP

  local log = {}
  for i = 1, math.min(#Ss.lootLog, 500) do
    local e = Ss.lootLog[i]
    local v, src = ns.Prices.Value(e.link, e.qty)
    log[i] = itemRow({ link = e.link, qty = e.qty or 1, value = v or 0, src = src },
      date("%H:%M", e.t) .. ((e.src and e.src ~= "") and ("  ·  " .. e.src) or "") .. ((e.zone and e.zone ~= "") and ("  ·  " .. e.zone) or ""))
  end
  place(self.log, f, 0, y)
  y = y + self.log:Set(w, { caption = { "Recent loot", { "newest first" } }, note = #Ss.lootLog > 500 and "the last 500" or nil,
    cols = { { "Value", 100 }, { "Price", 70 } }, rows = log, empty = "Your loot shows up here as you pick it up.", emptyIcon = "bag" })
  return y + 6
end
