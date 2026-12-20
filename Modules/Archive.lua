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
-- The trail on the map, and a route made from it
---------------------------------------------------------------------------
local JUMP = 0.06 -- further than this between two points: a flight, hearth or portal

-- Fewer points, same shape (Douglas-Peucker): a point stays when it is more
-- than tol (map units) off the straight line between its neighbours.
function Ar.Simplify(pts, tol)
  local n = #pts
  if n <= 2 then
    local out = {}
    for i = 1, n do out[i] = pts[i] end
    return out
  end
  tol = tol or 0.004
  local keep = { [1] = true, [n] = true }
  local stack = { { 1, n } }
  while #stack > 0 do
    local seg = table.remove(stack)
    local a, b = seg[1], seg[2]
    local ax, ay, bx, by = pts[a][1], pts[a][2], pts[b][1], pts[b][2]
    local dx, dy = bx - ax, by - ay
    local len2 = dx * dx + dy * dy
    local worst, at = 0, nil
    for i = a + 1, b - 1 do
      local px, py = pts[i][1], pts[i][2]
      local d
      if len2 == 0 then
        d = ((px - ax) ^ 2 + (py - ay) ^ 2) ^ 0.5
      else
        local t = math.max(0, math.min(1, ((px - ax) * dx + (py - ay) * dy) / len2))
        d = ((px - (ax + t * dx)) ^ 2 + (py - (ay + t * dy)) ^ 2) ^ 0.5
      end
      if d > worst then worst, at = d, i end
    end
    if at and worst > tol then
      keep[at] = true
      stack[#stack + 1] = { a, at }
      stack[#stack + 1] = { at, b }
    end
  end
  local out = {}
  for i = 1, n do if keep[i] then out[#out + 1] = pts[i] end end
  return out
end

-- A day's walk on a map as stretches of { x, y } points: a new stretch
-- starts after a jump (a flight, a hearth, a portal), so no line is drawn
-- across the map. Each stretch is simplified.
local stretchKey, stretchOut
function Ar.Stretches(day, map, charKey, tol)
  -- The map draws this on every zoom step: the last answer is kept until
  -- the walk grows.
  local c = charKey and ns.db.chars[charKey] or ns.char
  local raw = c and c.trail and c.trail[day] and c.trail[day][map]
  local key = table.concat({ tostring(day), tostring(map), tostring(charKey), raw and #raw or 0, tol or 0 }, ":")
  if key == stretchKey and stretchOut then return stretchOut end
  local out, cur = {}, nil
  local last
  for _, p in ipairs(Ar.Points(day, map, charKey)) do
    local x, y = p[2], p[3]
    if not last or math.abs(x - last[1]) > JUMP or math.abs(y - last[2]) > JUMP then
      cur = {}
      out[#out + 1] = cur
    end
    cur[#cur + 1] = { x, y }
    last = cur[#cur]
  end
  for i, s in ipairs(out) do out[i] = Ar.Simplify(s, tol) end
  stretchKey, stretchOut = key, out
  return out
end

-- Which day's trail shows on the world map: a day key, or nil for none.
-- settings.trailShow is "today", a day key, or nil.
function Ar.Showing()
  local v = S().trailShow
  if not v then return nil end
  return v == "today" and ns.DayKey() or v
end
function Ar.Show(day)
  S().trailShow = day or nil
  if ns.RoutePanel then
    if ns.RoutePanel.DrawWorld then pcall(ns.RoutePanel.DrawWorld) end
    if ns.RoutePanel.Refresh then pcall(ns.RoutePanel.Refresh) end
  end
end

-- A farming route from where you walked: the longest stretch of the day on
-- that map, with fewer points. Returns the route, or nil and why.
function Ar.ToRoute(day, map, name, charKey)
  if not ns.Routes then return nil, "Routes are not loaded." end
  local best
  for _, s in ipairs(Ar.Stretches(day, map, charKey, 0.006)) do
    if not best or #s > #best then best = s end
  end
  if not best or #best < 3 then return nil, "Not enough of a walk on that map to make a route." end
  local pts = {}
  for _, p in ipairs(best) do pts[#pts + 1] = p[1] pts[#pts + 1] = p[2] end
  local first, last = best[1], best[#best]
  local r = ns.Routes.New(map, name or ("My walk, " .. day), pts)
  -- A loop only when you ended near where you started.
  r.loop = (math.abs(first[1] - last[1]) < 0.05 and math.abs(first[2] - last[2]) < 0.05) and true or false
  ns:Fire("ROUTES")
  return r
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

ns:Listen("READY", function()
  if not ns.Sim or Ar.simAdded then return end
  Ar.simAdded = true
  ns.Sim.Add("walkroute", "A walk becomes a route, without a line across a hearth", { "db.routes" }, function()
    local c = ns.char
    local day = "2001-02-03"
    c.trail = c.trail or {}
    local pts = {}
    for i = 0, 10 do pts[#pts + 1] = Ar.Pack(600 + i, 0.20 + i * 0.01, 0.30) end
    for i = 1, 10 do pts[#pts + 1] = Ar.Pack(611 + i, 0.30, 0.30 + i * 0.01) end
    pts[#pts + 1] = Ar.Pack(640, 0.80, 0.80)
    c.trail[day] = { [1] = pts }
    local st = Ar.Stretches(day, 1)
    if #st ~= 2 then return false, "expected 2 stretches, got " .. #st end
    local r = Ar.ToRoute(day, 1)
    if not r or ns.Routes.Points(r) ~= 3 then return false, "route should have 3 points" end
    if r.loop then return false, "an open walk must not be a loop" end
    return true
  end)
end)
