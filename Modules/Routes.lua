-- Farming routes: lines you draw on the world map (or let the addon lay
-- through the nodes you are showing), saved per map, and shared with other
-- players as a line of text.
--
-- A route: { name, map (uiMapID), pts = { x1, y1, x2, y2, ... } (0..1 of the
-- map), loop, show, color (index), nodes = { node names it was made for } }.
local _, ns = ...
local R = {}
ns.Routes = R

R.COLORS = {
  { 1.00, 0.82, 0.20 }, { 0.35, 0.85, 1.00 }, { 0.45, 1.00, 0.45 },
  { 1.00, 0.45, 0.80 }, { 1.00, 0.55, 0.25 }, { 0.75, 0.60, 1.00 },
}

local function all()
  ns.db.routes = ns.db.routes or {}
  return ns.db.routes
end
R.All = all

-- The first color is the theme's route color.
function R.Color(r)
  if (r.color or 1) == 1 and ns.Theme and ns.Theme.C then
    local c = ns.Theme.C("route")
    return c[1], c[2], c[3]
  end
  local c = R.COLORS[r.color or 1] or R.COLORS[1]
  return c[1], c[2], c[3]
end

function R.List(mapID)
  local out = {}
  for _, r in ipairs(all()) do if r.map == mapID then out[#out + 1] = r end end
  return out
end

function R.Points(r) return math.floor(#r.pts / 2) end

function R.New(mapID, name, pts)
  local list = all()
  if not name or name == "" then name = "Route " .. (#R.List(mapID) + 1) end
  local r = { name = name, map = mapID, pts = pts or {}, loop = true, show = true, color = (#list % #R.COLORS) + 1 }
  list[#list + 1] = r
  ns:Fire("ROUTES")
  return r
end

function R.Delete(r)
  local list = all()
  if ns.Undo then ns.Undo.Keep("Deleted a route", { list }, { "ROUTES" }) end
  for i, x in ipairs(list) do if x == r then table.remove(list, i) break end end
  ns:Fire("ROUTES")
end

-- Length in yards (nil when the map size is unknown).
function R.Yards(r)
  local HBD = LibStub and LibStub("HereBeDragons-2.0", true)
  local w, h
  if HBD and HBD.GetZoneSize then w, h = HBD:GetZoneSize(r.map) end
  if not (w and h and w > 0) then return nil end
  local p, n, sum = r.pts, R.Points(r), 0
  local last = r.loop and n or n - 1
  for i = 1, last do
    local j = i % n + 1
    local dx, dy = (p[j * 2 - 1] - p[i * 2 - 1]) * w, (p[j * 2] - p[i * 2]) * h
    sum = sum + math.sqrt(dx * dx + dy * dy)
  end
  return sum
end

---------------------------------------------------------------------------
-- A route through a set of points: nearest neighbour, then 2-opt to take
-- out the crossings. Points closer than MERGE are treated as one stop.
---------------------------------------------------------------------------
local MERGE = 0.012

function R.Through(points, startX, startY)
  -- merge clusters
  local stops = {}
  for _, p in ipairs(points) do
    local hit
    for _, s in ipairs(stops) do
      if math.abs(s.x / s.n - p.x) < MERGE and math.abs(s.y / s.n - p.y) < MERGE then hit = s break end
    end
    if hit then hit.x, hit.y, hit.n = hit.x + p.x, hit.y + p.y, hit.n + 1
    else stops[#stops + 1] = { x = p.x, y = p.y, n = 1 } end
  end
  for _, s in ipairs(stops) do s.x, s.y = s.x / s.n, s.y / s.n end
  local n = #stops
  if n < 2 then return nil end
  local function d(a, b) local dx, dy = a.x - b.x, a.y - b.y return math.sqrt(dx * dx + dy * dy) end

  -- nearest neighbour from the start (you, or the first stop)
  local order, usedN = {}, 0
  local cur = { x = startX or stops[1].x, y = startY or stops[1].y }
  while usedN < n do
    local best, bestD
    for _, s in ipairs(stops) do
      if not s.used then
        local dist = d(cur, s)
        if not bestD or dist < bestD then best, bestD = s, dist end
      end
    end
    best.used = true
    usedN = usedN + 1
    order[usedN] = best
    cur = best
  end

  -- 2-opt on the closed tour
  if n >= 4 and n <= 400 then
    for _ = 1, 40 do
      local improved = false
      for i = 1, n - 2 do
        local a, b = order[i], order[i + 1]
        for j = i + 2, n do
          local c, e = order[j], order[j % n + 1]
          if e ~= a and d(a, b) + d(c, e) > d(a, c) + d(b, e) + 1e-9 then
            local lo, hi = i + 1, j
            while lo < hi do order[lo], order[hi] = order[hi], order[lo] lo, hi = lo + 1, hi - 1 end
            b = order[i + 1]
            improved = true
          end
        end
      end
      if not improved then break end
    end
  end

  local pts = {}
  for _, s in ipairs(order) do
    pts[#pts + 1] = math.floor(s.x * 10000 + 0.5) / 10000
    pts[#pts + 1] = math.floor(s.y * 10000 + 0.5) / 10000
  end
  return pts
end

---------------------------------------------------------------------------
-- Sharing: one line of text.
--   LOA1!map!loop!name!node names (comma separated)!points
-- Every coordinate is 3 base-36 digits of (value x 10000).
---------------------------------------------------------------------------
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local function enc(v)
  v = math.max(0, math.min(10000, math.floor(v * 10000 + 0.5)))
  local a, b, c = math.floor(v / 1296), math.floor(v / 36) % 36, v % 36
  return DIGITS:sub(a + 1, a + 1) .. DIGITS:sub(b + 1, b + 1) .. DIGITS:sub(c + 1, c + 1)
end
local function dec(s)
  local v = tonumber(s, 36)
  if not v or v > 10000 then return nil end
  return v / 10000
end
local function clean(s) return (tostring(s or ""):gsub("[!|%c]", "")) end

function R.Export(r)
  local data = {}
  for i = 1, #r.pts do data[i] = enc(r.pts[i]) end
  local nodes = {}
  for _, n in ipairs(r.nodes or {}) do nodes[#nodes + 1] = (clean(n):gsub(",", "")) end
  return table.concat({ "LOA1", r.map, r.loop and 1 or 0, clean(r.name), table.concat(nodes, ","), table.concat(data) }, "!")
end

-- Reads a route text without adding it: returns { map, loop, name, nodes,
-- pts }, or nil and what is wrong with the text.
function R.Parse(text)
  text = (text or ""):gsub("%s+$", ""):gsub("^%s+", "")
  local tag, map, loop, name, nodes, data = text:match("^(LOA%d+)!(%d+)!([01])!([^!]*)!([^!]*)!(%w+)$")
  if not tag then return nil, "That is not a Ledger of Azeroth route." end
  if tag ~= "LOA1" then return nil, "This route was made with a newer version of the addon." end
  data = data:lower()
  if #data % 6 ~= 0 or #data < 12 then return nil, "The route text is cut off. Copy all of it." end
  if #data > 6 * 2000 then return nil, "That route is too long." end
  local pts = {}
  for i = 1, #data, 3 do
    local v = dec(data:sub(i, i + 2))
    if not v then return nil, "The route text is damaged." end
    pts[#pts + 1] = v
  end
  name = clean(name):sub(1, 40)
  local out = { map = tonumber(map), loop = loop == "1", name = name ~= "" and name or "Imported route", pts = pts }
  if nodes ~= "" then
    out.nodes = {}
    for n in nodes:gmatch("[^,]+") do out.nodes[#out.nodes + 1] = n:sub(1, 40) end
  end
  return out
end

-- Returns the new route, or nil and what is wrong with the text.
function R.Import(text)
  local p, err = R.Parse(text)
  if not p then return nil, err end
  local r = R.New(p.map, p.name, p.pts)
  r.loop = p.loop
  r.nodes = p.nodes
  ns:Fire("ROUTES")
  return r
end

function R.MapName(mapID)
  local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
  return info and info.name or ("map " .. tostring(mapID))
end

---------------------------------------------------------------------------
-- Route stats. While a farm session runs and you follow a route that is
-- showing on your map, the time and loot count toward that route. Coming
-- back to where you joined it, after passing most of its points, is a lap.
---------------------------------------------------------------------------
local ON_ROUTE = 150   -- yards from the line: still following it
local NEAR = 45        -- yards from a point: passed it
local LAP_SHARE = 0.6  -- share of the points to pass for a lap
local follow           -- { r, map, visited = {}, seen, start, lapStart, last }
local lastTotal

local function stats(r)
  r.stats = r.stats or { time = 0, value = 0, laps = 0, lapTime = 0, gathers = 0 }
  return r.stats
end

-- Laps, average and best lap, time and gold per hour on a route (or nil).
function R.Stats(r)
  local s = r and r.stats
  if not (s and (s.time or 0) > 0) then return nil end
  return { time = s.time, value = s.value, gph = ns.PerHour(s.value, s.time), laps = s.laps or 0,
    avgLap = (s.laps or 0) > 0 and (s.lapTime / s.laps) or nil, bestLap = s.best, gathers = s.gathers or 0 }
end

-- The route you are following, how far into the lap (0..1), and lap time so far.
function R.Following()
  if not follow then return nil end
  local n = R.Points(follow.r)
  return follow.r, n > 0 and math.min(follow.seen / math.max(math.ceil(n * LAP_SHARE), 1), 1) or 0, GetTime() - follow.lapStart
end

local function segDist(px, py, ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  local len = dx * dx + dy * dy
  local t = len > 0 and math.max(0, math.min(1, ((px - ax) * dx + (py - ay) * dy) / len)) or 0
  local x, y = ax + t * dx - px, ay + t * dy - py
  return math.sqrt(x * x + y * y)
end

function R.Tick()
  local fs = ns.Segments and ns.Segments.Farm()
  if not fs then follow, lastTotal = nil, nil return end
  local total = fs.coin + fs.value
  local delta = lastTotal and math.max(total - lastTotal, 0) or 0
  lastTotal = total
  if fs.paused then if follow then follow.last = GetTime() end return end
  local HBD = LibStub and LibStub("HereBeDragons-2.0", true)
  if not HBD then return end
  local x, y, map = HBD:GetPlayerZonePosition()
  if not (x and y and map) then return end
  local w, h = HBD:GetZoneSize(map)
  if not (w and h and w > 0 and h > 0) then return end
  local px, py = x * w, y * h
  -- The showing route on this map closest to you, if you are on it.
  local best, bestD
  for _, r in ipairs(R.List(map)) do
    local n = R.Points(r)
    if r.show ~= false and n >= 2 then
      local p, d = r.pts, nil
      local last = (r.loop and n > 2) and n or n - 1
      for i = 1, last do
        local j = i % n + 1
        local dd = segDist(px, py, p[i * 2 - 1] * w, p[i * 2] * h, p[j * 2 - 1] * w, p[j * 2] * h)
        if not d or dd < d then d = dd end
      end
      if d and d <= ON_ROUTE then
        -- Keep the route you are on where two routes overlap.
        if follow and follow.r == r then d = -1 end
        if not bestD or d < bestD then best, bestD = r, d end
      end
    end
  end
  local now = GetTime()
  if not best then
    -- Off the route for a while: the lap starts over when you come back.
    if follow and now - follow.last > 120 then follow = nil end
    return
  end
  if not follow or follow.r ~= best then
    follow = { r = best, map = map, visited = {}, seen = 0, lapStart = now, last = now }
  end
  local st = stats(best)
  st.time = st.time + math.min(now - follow.last, 5)
  st.value = st.value + delta
  follow.last = now
  -- Points passed; the first one you pass is where the lap starts and ends.
  local p, n = best.pts, R.Points(best)
  for i = 1, n do
    local dx, dy = p[i * 2 - 1] * w - px, p[i * 2] * h - py
    if dx * dx + dy * dy <= NEAR * NEAR then
      if not follow.start then follow.start = i end
      if not follow.visited[i] then follow.visited[i] = true follow.seen = follow.seen + 1 end
    end
  end
  local s = follow.start
  if s and follow.seen >= math.max(math.ceil(n * LAP_SHARE), 2) and now - follow.lapStart >= 60 then
    local dx, dy = p[s * 2 - 1] * w - px, p[s * 2] * h - py
    if dx * dx + dy * dy <= NEAR * NEAR then
      local lap = now - follow.lapStart
      st.laps = (st.laps or 0) + 1
      st.lapTime = (st.lapTime or 0) + lap
      if not st.best or lap < st.best then st.best = lap end
      follow.visited, follow.seen, follow.lapStart = { [s] = true }, 1, now
      ns:Fire("ROUTE_LAP", best, lap)
    end
  end
end

ns:Listen("NODE_GATHERED", function()
  if follow and ns.Segments.Farming() then local st = stats(follow.r) st.gathers = (st.gathers or 0) + 1 end
end)
ns:Listen("FARM_SESSION", function() follow, lastTotal = nil, nil end)
ns:Listen("READY", function() C_Timer.NewTicker(1, function()
  local ok, err = pcall(R.Tick)
  if not ok then ns.LogError(err, "route stats") end
end) end)
