-- Combat tab as cards: PvP for a period (matches, win rate, honor, kills),
-- maps by win rate, last matches, and what changed in WoW's statistics today,
-- this week and this month.
local _, ns = ...
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local V = {}
MW.views.Combat = V
local GAP = 10
local function S() return ns.db.settings end
local function period() return C.Period({ "day", "week", "month", "all" }, S().combatPeriod or "all") end
local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
local function dayStart() local d = date("*t") return time({ year = d.year, month = d.month, day = d.day, hour = 0 }) end
local function since(p)
  if p == "day" then return dayStart() end
  if p == "week" then local d = date("*t") return dayStart() - ((d.wday + 5) % 7) * 86400 end
  if p == "month" then local d = date("*t") return time({ year = d.year, month = d.month, day = 1, hour = 0 }) end
end
local NAMES = { day = "Today", week = "This week", month = "This month", all = "Lifetime" }
local n = function(v) return BreakUpLargeNumbers(v or 0) end

local STAT_ICONS = {
  { "death", "grave" }, { "boss", "skull" }, { "kill", "sword" }, { "damage", "sword" }, { "heal", "potion" },
  { "consum", "potion" }, { "gold", "coins" }, { "quest", "quest" }, { "dungeon", "door" }, { "raid", "door" },
  { "travel", "map" }, { "fish", "fish" }, { "skill", "book" }, { "profession", "anvil" }, { "creature", "paw" },
}
local function statIcon(name)
  local s = (name or ""):lower()
  for _, p in ipairs(STAT_ICONS) do if s:find(p[1], 1, true) then return p[2] end end
  return "chart"
end

-- Which kind a WoW statistic is: "pvp", "pve" or "other" (auctions,
-- skills, quests, travel...), from its category and name.
local PVP = { "player vs", "honorable", "battleground", "arena", "pvp", "duel", "other players", "opposite faction", "killing blow" }
-- Whole words only ("kill" must not match "skills").
local PVE = { "kills?", "deaths?", "dungeons?", "raids?", "combat", "boss", "creatures?", "damage", "healing", "consumables?", "potions?", "resurrect%a*" }
function V.StatKind(group, name)
  local g, s = (group or ""):lower(), (name or ""):lower()
  for _, k in ipairs(PVP) do if g:find(k, 1, true) or s:find(k, 1, true) then return "pvp" end end
  for _, k in ipairs(PVE) do if g:find("%f[%a]" .. k .. "%f[%A]") then return "pve" end end
  return "other"
end

-- Fill a list with the statistics of one kind that changed today, this
-- week or this month. Returns its height.
function V.StatList(list, w, kind, caption)
  local Cb = ns.Combat
  local rows, empty = {}, nil
  if ns.IsViewingOther() then
    empty = "Daily numbers are only shown for the character you are playing."
  else
    local today, tkey = Cb.StatDeltas("day")
    local week = Cb.StatDeltas("week") or {}
    local month = Cb.StatDeltas("month") or {}
    local ws = ns.char.wowStats
    if not ws or not today then
      empty = "Counting starts after your first statistics import (a few seconds after login)."
    else
      local fmt = function(v) return v and n(v) or "|cff5c5c620|r" end
      for _, g in ipairs(ws.groups) do
        for _, st in ipairs(g.stats) do
          local a, b, c = today[st.id], week[st.id], month[st.id]
          if (a or b or c) and V.StatKind(g.name, st.name) == kind then
            rows[#rows + 1] = { icon = statIcon(st.name .. " " .. g.name), name = st.name, sub = g.name, vals = { fmt(a), fmt(b), fmt(c) }, group = g.name }
          end
        end
      end
      if kind == "other" then
        table.sort(rows, function(x, y) if x.group ~= y.group then return x.group < y.group end return x.name < y.name end)
      end
      empty = kind == "pve" and ("Nothing has changed yet since " .. (tkey or "today") .. ". Kill something!")
        or kind == "pvp" and "No PvP numbers changed this month."
        or "Nothing has changed this month yet."
    end
  end
  return list:Set(w, { caption = caption, cols = { { "Today", 60 }, { "Week", 60 }, { "Month", 60 } }, rows = rows, empty = empty })
end

function V:Build(f)
  self.f = f
  self.caption = C.Label(f)
  self.period = C.Switch(f, { { "day", "Today" }, { "week", "Week" }, { "month", "Month" }, { "all", "Lifetime" } }, period,
    function(v) S().combatPeriod = (v ~= "all") and v or nil C.SetPeriod(v) MW.Refresh() end)
  self.strip = C.Strip(f, 4)
  self.maps = C.Breakdown(f, C.BLUE)
  self.last = C.List(f)
  self.pvp = C.List(f)
  self.pve = C.List(f)
end

function V:Render(w)
  local f, Cb = self.f, ns.Combat
  local p = period()
  self.period.Refresh()
  self.period:ClearAllPoints()
  self.period:SetPoint("TOPRIGHT", f, "TOPLEFT", w, 0)
  self.caption:SetText(C.Caption("PvP", NAMES[p], ns.CharLabel(ns.ViewKey())))
  place(self.caption, f, 2, 7)
  self.caption:SetWidth(math.max(w - (self.period.width or 220) - 12, 60))
  local y = 32

  local t = Cb.PvPTotals(since(p))
  local played = t.wins + t.losses
  self.strip:Set(w, {
    { "Matches", n(t.matches), t.matches > 0 and ("|cff5cc46b" .. t.wins .. " won|r, |cffcc5a50" .. t.losses .. " lost|r") or "play a battleground or arena" },
    { "Win rate", played > 0 and (math.floor(t.wins * 100 / played + 0.5) .. "%") or "-", played > 0 and ("of " .. played .. " with a result") or "no results yet" },
    { "Honor gained", n(t.honor), "from matches" },
    { "Honorable kills", n(t.hk), n(t.kb) .. " killing blows, " .. n(t.deaths) .. " deaths" },
  })
  place(self.strip, f, 0, y)
  y = y + C.STRIP_H + GAP

  local all = Cb.PvPTotals()
  local maps = {}
  for map, b in pairs(all.byMap or {}) do
    maps[#maps + 1] = { icon = "banner", name = map, value = b.matches,
      side = math.floor(b.wins * 100 / math.max(b.matches, 1) + 0.5) .. "% won", text = b.wins .. " of " .. b.matches }
  end
  table.sort(maps, function(a, b) return a.value > b.value end)
  local mapsW = w >= 760 and math.floor((w - GAP) * 0.45) or w
  place(self.maps, f, 0, y)
  local h1 = self.maps:Set(mapsW, { "By map", { "lifetime" } }, nil, maps, "Your battlegrounds and arenas show up here.")

  local rows = {}
  for _, m in ipairs(ns.db.pvp or {}) do
    if m.char == ns.ViewKey() then
      local res = m.won == true and "|cff5cc46bWon|r" or m.won == false and "|cffcc5a50Lost|r" or "|cff8d8d96?|r"
      rows[#rows + 1] = { icon = "swords", iconColor = m.won == true and C.KEPT or m.won == false and C.COST or nil, name = m.map or "?",
        sub = date("%b %d, %H:%M", m.t) .. (m.duration and ("  ·  " .. ns.FormatDuration(m.duration)) or ""),
        vals = { m.kb and tostring(m.kb) or "-", m.hk and tostring(m.hk) or "-", res } }
      if #rows >= 300 then break end
    end
  end
  local lastX = mapsW < w and (mapsW + GAP) or 0
  local lastY = mapsW < w and y or (y + h1 + GAP)
  place(self.last, f, lastX, lastY)
  local h2 = self.last:Set(w - lastX, { caption = "Last matches", cols = { { "KB", 36 }, { "HK", 36 }, { "", 44 } }, rows = rows,
    empty = "No matches yet.", emptyIcon = "swords" })
  if mapsW < w then
    local h = math.max(h1, h2)
    self.maps:SetHeight(h) self.last:SetHeight(h)
    y = y + h + GAP
  else
    y = lastY + h2 + GAP
  end

  -- PvP and PvE from WoW's statistics; everything else is on the Activity tab.
  place(self.pvp, f, 0, y)
  y = y + V.StatList(self.pvp, w, "pvp", { "PvP", { "from WoW statistics" } }) + GAP
  place(self.pve, f, 0, y)
  y = y + V.StatList(self.pve, w, "pve", { "PvE", { "from WoW statistics" } })
  return y + 6
end

---------------------------------------------------------------------------
-- Activity: everything else WoW counts (auctions, skills, quests, travel,
-- social...), today, this week and this month.
---------------------------------------------------------------------------
local A = {}
MW.views.Activity = A
function A:Build(f)
  self.f = f
  self.caption = C.Label(f)
  self.list = C.List(f)
end
function A:Render(w)
  local f = self.f
  self.caption:SetText(C.Caption("Activity", "from WoW statistics", ns.CharLabel(ns.ViewKey())))
  place(self.caption, f, 2, 7)
  place(self.list, f, 0, 32)
  return 32 + V.StatList(self.list, w, "other", { "What changed", { "PvP and PvE are on the Combat tab" } }) + 6
end
