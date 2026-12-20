-- Field notes tab: what the world book and upkeep know (Modules/WorldBook.lua,
-- Modules/Upkeep.lua). Rares, mob drops, flights, fishing, training ahead,
-- deaths, price alerts and map notes, as lists.
local _, ns = ...
local time, date = ns.Time, ns.Date
local UI = ns.UI
local C = UI.C
local MW = ns.MainWindow

local V = {}
MW.views["Field notes"] = V
local GAP = 10
local MAX = 12 -- rows per list

local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
local function ago(t)
  if not t then return "" end
  local s = time() - t
  if s < 3600 then return math.max(1, math.floor(s / 60)) .. "m ago" end
  if s < 86400 then return math.floor(s / 3600) .. "h ago" end
  return date("%d %b", t)
end
local function itemName(id) return ns.GetItemInfo(id) or (ns.db.itemNamesById and ns.db.itemNamesById[id]) or ("item " .. id) end
local function top(rows, n) while #rows > (n or MAX) do table.remove(rows) end return rows end

-- A right-click on a row with a place opens Ledger's map there.
local function onMap(map, x, y)
  local V = MW.views["Map"]
  if V and V.Show then V.Show(map, x, y, 4) end
end

local function rares()
  local rows = {}
  for npc, r in pairs(ns.db.rareBook or {}) do
    local last = r.seen[#r.seen]
    if last and npc ~= 999999 then
      rows[#rows + 1] = { icon = "skull", name = r.name or ("Rare " .. npc),
        sub = (last[2] and ns.Game.MapName(last[2]) or "") .. (last[3] and string.format("  %.1f, %.1f", last[3] * 100, last[4] * 100) or ""),
        vals = { tostring(#r.seen), tostring(r.kills or 0), ago(last[1]) }, t = last[1],
        onClick = (last[2] and last[3]) and function(button)
          if button == "RightButton" then onMap(last[2], last[3], last[4]) else ns.Arrow.Set(last[2], last[3], last[4], "Rare: " .. (r.name or "?")) end
        end or nil }
    end
  end
  table.sort(rows, function(a, b) return a.t > b.t end)
  return top(rows)
end

local function mobs()
  local rows = {}
  for npc, m in pairs(ns.db.mobBook or {}) do
    if m.k >= 3 then
      local drops = ns.WorldBook.Drops(npc, 2)
      local parts = {}
      for _, d in ipairs(drops) do parts[#parts + 1] = itemName(d[1]) .. " " .. math.floor(d[2] * 100 + 0.5) .. "%" end
      rows[#rows + 1] = { icon = "paw", name = m.name or ("Mob " .. npc), sub = table.concat(parts, ",  "), vals = { tostring(m.k), m.zone or "" }, k = m.k }
    end
  end
  table.sort(rows, function(a, b) return a.k > b.k end)
  return top(rows)
end

local function flights()
  local rows = {}
  for from, tos in pairs(ns.db.flightBook or {}) do
    for to, e in pairs(tos) do
      if e.s then
        rows[#rows + 1] = { icon = "flight", name = from .. "  to  " .. to, vals = { ns.FormatDuration(e.s), e.c and ns.FormatMoney(e.c, true) or "", tostring(e.n or 1) }, n = e.n or 1 }
      end
    end
  end
  table.sort(rows, function(a, b) return a.n > b.n end)
  return top(rows)
end

local function fishing()
  local rows = {}
  for zone, f in pairs(ns.db.fishBook or {}) do
    local rate = ns.WorldBook.FishRate(zone)
    local best, bestN
    for id, n in pairs(f.items) do if not bestN or n > bestN then best, bestN = id, n end end
    rows[#rows + 1] = { icon = "fish", name = zone, sub = best and ("Mostly " .. itemName(best)) or "",
      vals = { tostring(f.n), tostring(f.pool), rate and (math.floor(rate + 0.5) .. "/h") or "" }, n = f.n }
  end
  table.sort(rows, function(a, b) return a.n > b.n end)
  return top(rows)
end

local function deaths()
  local rows = {}
  local c = ns.ViewChar()
  local list = c and c.deaths or {}
  for i = #list, math.max(1, #list - MAX + 1), -1 do
    local d = list[i]
    rows[#rows + 1] = { icon = "grave", name = d[5] or "Unknown", sub = d[7] and "in an instance" or (d[3] and string.format("%.1f, %.1f", d[3] * 100, d[4] * 100) or ""),
      vals = { d[6] and ("level " .. d[6]) or "", ago(d[1]) } }
  end
  return rows
end

local function alerts()
  local rows = {}
  for id, a in pairs(ns.db.priceAlerts or {}) do
    local link = select(2, ns.GetItemInfo(id))
    local price = link and ns.Prices.Auction(link)
    rows[#rows + 1] = { link = link, name = itemName(id),
      vals = { a.below and ("< " .. ns.FormatMoney(a.below, true)) or "", a.above and ("> " .. ns.FormatMoney(a.above, true)) or "", price and ns.FormatMoney(price, true) or "?" } }
  end
  return top(rows)
end

local function notes()
  local rows = {}
  for map, l in pairs(ns.db.mapNotes or {}) do
    for _, n in ipairs(l) do
      rows[#rows + 1] = { icon = "note", name = n[3], sub = (ns.Game.MapName(map) or "") .. string.format("  %.1f, %.1f", n[1] * 100, n[2] * 100), vals = { ago(n[4]) }, t = n[4] or 0,
        onClick = function(button)
          if button == "RightButton" then onMap(map, n[1], n[2]) else ns.Arrow.Set(map, n[1], n[2], n[3]) end
        end }
    end
  end
  table.sort(rows, function(a, b) return a.t > b.t end)
  return top(rows)
end

-- Skill points: what gave a profession point, and how often.
local function skillPoints()
  local rows = {}
  for _, r in ipairs(ns.Logbook and ns.Logbook.SkillRows() or {}) do
    rows[#rows + 1] = { icon = r.c and "box" or (r.k == "Skinning" and "paw" or r.k == "Fishing" and "fish" or r.k == "Herbalism" and "leaf" or "pick"),
      name = r.what, sub = r.skill .. "  " .. r.lo .. " to " .. r.hi,
      vals = { tostring(r.n), tostring(r.u), math.floor(r.u / r.n * 100 + 0.5) .. "%" } }
  end
  return top(rows)
end

-- Where you walked: one row a day, the map you walked most first.
local function walks()
  local Ar = ns.Archive
  local rows = {}
  local showing = Ar.Showing()
  for _, d in ipairs(Ar.Days(ns.db.settings.viewChar)) do
    local names, total = {}, 0
    for i, m in ipairs(d.maps) do
      total = total + m.n
      if i <= 3 then names[#names + 1] = ns.Game.MapName(m.map) or ("map " .. m.map) end
    end
    if #d.maps > 3 then names[#names + 1] = "+" .. (#d.maps - 3) .. " more" end
    local day, first = d.day, d.maps[1]
    rows[#rows + 1] = { icon = "boot", iconColor = showing == day and C.GOLD or nil, name = C.DayText(day), sub = table.concat(names, ", "),
      vals = { tostring(total), showing == day and "on the map" or "" },
      tip = function(tt)
        tt:AddLine("Click to draw this day's walk on the world map (click again to take it off).", 0.6, 0.6, 0.64, true)
        tt:AddLine("The Nodes & routes panel on the map can make a farming route from it.", 0.6, 0.6, 0.64, true)
        tt:AddLine("Right-click: this day on Ledger's own map.", 0.6, 0.8, 1, true)
      end,
      onClick = function(button)
        if button == "RightButton" and first then
          local V = MW.views["Map"]
          if V and V.ShowDay then V.ShowDay(day, first.map) end
          return
        end
        if Ar.Showing() == day then Ar.Show(nil) MW.Refresh() return end
        Ar.Show(day)
        if WorldMapFrame and first then
          if not WorldMapFrame:IsShown() and ToggleWorldMap then pcall(ToggleWorldMap) end
          if WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, first.map) end
        end
        MW.Refresh()
      end }
  end
  return rows
end

function V:Build(f)
  self.f = f
  self.caption = C.Label(f)
  self.strip = C.Strip(f, 4)
  self.lists = {}
  for i = 1, 9 do self.lists[i] = C.List(f) end
end

function V:Render(w)
  local f = self.f
  local WB, Up = ns.WorldBook, ns.Upkeep
  self.caption:SetText(C.Caption("Field notes", "what Ledger learned about the world", ns.CharLabel(ns.ViewKey())))
  place(self.caption, f, 2, 7)
  local y = 32

  local count = function(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end
  local lvl = (ns.char and ns.char.level) or 1
  local cost, skills = WB.TrainingCost(lvl, lvl + 5)
  local week = Up.Deaths(7 * 86400)
  place(self.strip, f, 0, y)
  y = y + self.strip:Set(w, {
    { "Vendor prices known", tostring(count(ns.db.vendorBook)), "items, shown on tooltips" },
    { "Training, next 5 levels", skills > 0 and ns.FormatMoney(cost, true) or "?", skills > 0 and (skills .. " skills") or "visit your trainer once" },
    { "Deaths this week", tostring(week), (select(2, Up.Deaths()) and ("most in " .. select(2, Up.Deaths())) or "none recorded") },
    { "Mobs in the book", tostring(count(ns.db.mobBook)), "drops on their tooltips" },
  }) + GAP

  local sets = {
    { { "Rares", "click a row for the arrow, right-click for the map" }, { { "Seen", 50 }, { "Killed", 50 }, { "Last", 70 } }, rares(), "No rares seen yet. Ledger notes every rare on your minimap, target or nameplates.", "skull" },
    { { "What mobs drop", "per looted kill, your own loot" }, { { "Looted", 60 }, { "Zone", 130 } }, mobs(), "Loot a mob three times and its drops show here and on its tooltip.", "paw" },
    { { "Flights", "measured as you fly" }, { { "Time", 70 }, { "Cost", 70 }, { "Flown", 50 } }, flights(), "Take a flight path and its time is kept here.", "flight" },
    { { "Fishing", "by zone" }, { { "Catches", 60 }, { "From pools", 70 }, { "Rate", 60 } }, fishing(), "Nothing caught yet.", "fish" },
    { { "Deaths", "newest first" }, { { "Level", 70 }, { "When", 70 } }, deaths(), "No deaths recorded. Keep it up.", "grave" },
    { { "Price alerts", "/loa pricealert [item] <5g" }, { { "Below", 80 }, { "Above", 80 }, { "Now", 80 } }, alerts(), "No price alerts. Right-click an item in any list, or type /loa pricealert.", "coins" },
    { { "Map notes", "click a row for the arrow, right-click for the map" }, { { "Added", 70 } }, notes(), "No notes. /loa note <text> adds one where you stand.", "note",
      { "Add a note here", function() ns.MapNotes.Command("Note") MW.Refresh() end } },
    { { "Skill points", "which craft or node gave a profession point" }, { { "Tries", 50 }, { "Points", 50 }, { "Chance", 60 } }, skillPoints(),
      "Craft, mine, pick herbs, skin or fish: Ledger notes what gave a skill point and at which skill.", "up" },
    { { "Where you walked", "click a day to draw it on the map" }, { { "Points", 60 }, { "", 80 } }, walks(),
      ns.db.settings.trailRecord == false and "Recording is off (Options > Tracking > World book)." or "Walk around a little: Ledger keeps a light trail of where you go, per day.", "boot" },
  }
  for i, s in ipairs(sets) do
    local list = self.lists[i]
    place(list, f, 0, y)
    y = y + list:Set(w, { caption = s[1], cols = s[2], rows = s[3], empty = s[4], emptyIcon = s[5], emptyButton = s[6] }) + GAP
  end
  return y
end
