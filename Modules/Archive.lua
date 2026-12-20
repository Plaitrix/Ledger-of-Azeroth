-- The archive, recording side: where you walked and what happened, kept for
-- the archive map and menu (planned for 2.6; the map part comes sooner for
-- guides and node farms). Nothing here shows in the window yet.
--
--   char.trail[day][mapID] = { n1, n2, ... }  one number per point:
--       minute of the day * 2^20 + x (0..1000) * 1024 + y (0..1000)
--   char.timeline = { { t, kind, text, map, x, y }, ... }  newest last
--
-- Kinds: rare, death, flight, level, boss, zone, group, trade, quest.
-- Other players' names (group, trade) stay in your own saved file: they
-- are never put in share cards, reports or data dumps.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Ar = {}
ns.Archive = Ar

local STEP = 5            -- seconds between position checks
local MOVED = 0.004       -- of the map: about 15 to 25 yards in a normal zone
local MAX_DAY = 1500      -- trail points a day
local MAX_TIMELINE = 3000
local function S() return ns.db.settings end

function Ar.Pack(minute, x, y)
  return minute * 1048576 + math.floor(x * 1000 + 0.5) * 1024 + math.floor(y * 1000 + 0.5)
end
function Ar.Unpack(n)
  local minute = math.floor(n / 1048576)
  local rest = n - minute * 1048576
  local xi = math.floor(rest / 1024)
  return minute, xi / 1000, (rest - xi * 1024) / 1000
end

---------------------------------------------------------------------------
-- Trail
---------------------------------------------------------------------------
local lastMap, lastX, lastY
local zoneAt = {} -- map -> when its last "Entered" note was written
local dayCount, dayKey

local function countDay(day)
  local n = 0
  for _, pts in pairs(day or {}) do n = n + #pts end
  return n
end

-- Days older than settings.trailDays (21) are dropped.
function Ar.Trim()
  local c = ns.char
  if not (c and c.trail) then return end
  local keep = S().trailDays or 21
  local cut = ns.DayKey(time() - keep * 86400)
  for day in pairs(c.trail) do if day < cut then c.trail[day] = nil end end
end

function Ar.Sample()
  local c = ns.char
  if not c or S().trailRecord == false or ns.simulating then return false end
  local map, x, y = ns.Game.Position()
  if not (map and x and y) or (x == 0 and y == 0) then return false end
  if map == lastMap and math.abs(x - lastX) < MOVED and math.abs(y - lastY) < MOVED then return false end
  local key = ns.DayKey()
  c.trail = c.trail or {}
  local day = c.trail[key]
  if not day then day = {} c.trail[key] = day Ar.Trim() end
  if key ~= dayKey then dayKey, dayCount = key, countDay(day) end
  if dayCount >= MAX_DAY then return false end
  local d = date("*t")
  day[map] = day[map] or {}
  local pts = day[map]
  pts[#pts + 1] = Ar.Pack(d.hour * 60 + d.min, x, y)
  dayCount = dayCount + 1
  if map ~= lastMap and lastMap and not (zoneAt[map] and GetTime() - zoneAt[map] < 600) then
    zoneAt[map] = GetTime()
    Ar.Note("zone", "Entered " .. (ns.Game.MapName(map) or ("map " .. map)), map, x, y)
  end
  lastMap, lastX, lastY = map, x, y
  return true
end

-- Points of a day on a map: { { minute, x, y }, ... } in walking order.
function Ar.Points(day, map, charKey)
  local c = charKey and ns.db.chars[charKey] or ns.char
  local pts = c and c.trail and c.trail[day] and c.trail[day][map]
  local out = {}
  for i, n in ipairs(pts or {}) do
    local m, x, y = Ar.Unpack(n)
    out[i] = { m, x, y }
  end
  return out
end

-- Days with a trail, newest first, and the maps walked on each.
function Ar.Days(charKey)
  local c = charKey and ns.db.chars[charKey] or ns.char
  local out = {}
  for day, maps in pairs(c and c.trail or {}) do
    local list = {}
    for map, pts in pairs(maps) do list[#list + 1] = { map = map, n = #pts } end
    table.sort(list, function(a, b) return a.n > b.n end)
    out[#out + 1] = { day = day, maps = list }
  end
  table.sort(out, function(a, b) return a.day > b.day end)
  return out
end

---------------------------------------------------------------------------
-- Timeline
---------------------------------------------------------------------------
function Ar.Note(kind, text, map, x, y)
  local c = ns.char
  if not c or ns.simulating then return end
  if not map then map, x, y = ns.Game.Position() end
  c.timeline = c.timeline or {}
  local tl = c.timeline
  tl[#tl + 1] = { time(), kind, text, map, x and math.floor(x * 1000 + 0.5) / 1000, y and math.floor(y * 1000 + 0.5) / 1000 }
  while #tl > MAX_TIMELINE do table.remove(tl, 1) end
end

-- Newest first; kind nil = all.
function Ar.Timeline(kind, max)
  local tl = ns.char and ns.char.timeline or {}
  local out = {}
  for i = #tl, 1, -1 do
    if not kind or tl[i][2] == kind then
      out[#out + 1] = tl[i]
      if max and #out >= max then break end
    end
  end
  return out
end

ns:Listen("ARCHIVE", function(kind, text) Ar.Note(kind, text) end)
ns:On("PLAYER_LEVEL_UP", function(_, level)
  level = tonumber(ns.Safe(level))
  if level then Ar.Note("level", "Reached level " .. level) end
end)
ns:On("ENCOUNTER_END", function(_, _, name, _, _, success)
  name, success = ns.Safe(name), ns.Safe(success)
  if type(name) == "string" and success == 1 then Ar.Note("boss", "Killed " .. name) end
end)
ns:On("QUEST_TURNED_IN", function(_, questID)
  questID = ns.Safe(questID)
  local title = questID and ns.Game.QuestTitle(questID)
  if title then Ar.Note("quest", "Finished " .. title) end
end)

-- Who you grouped with: one note per new group, names kept locally.
local inGroup
local function groupNames()
  local names = {}
  local n = ns.Game.Call(_G, "GetNumGroupMembers") or 0
  local raid = ns.UnitYes(function() return IsInRaid and IsInRaid() end)
  for i = 1, math.min(n, 40) do
    local unit = (raid and "raid" or "party") .. i
    local name = ns.Safe(ns.Game.Call(_G, "UnitName", unit))
    if type(name) == "string" and name ~= "" and name ~= ns.Game.PlayerName() then names[#names + 1] = name end
  end
  return names
end
ns:On("GROUP_ROSTER_UPDATE", function()
  local names = groupNames()
  if #names == 0 then inGroup = nil return end
  if inGroup then return end
  inGroup = true
  -- The roster fills in over a moment: read it again shortly.
  ns.After(3, function()
    local now = groupNames()
    if #now > 0 then Ar.Note("group", "Grouped with " .. table.concat(now, ", ", 1, math.min(#now, 9))) end
  end, "archive group")
end)
ns:On("TRADE_SHOW", function()
  local name = ns.Safe(ns.Game.Call(_G, "UnitName", "npc"))
  if type(name) == "string" and name ~= "" then Ar.Note("trade", "Traded with " .. name) end
end)

ns:Listen("READY", function()
  Ar.Trim()
  ns.Ticker(STEP, Ar.Sample, nil, "archive trail")
end)
