-- Farms and runs. Play time is split into segments: one per zone visit, or
-- one per dungeon / raid / battleground. Instances are saved as "runs".
-- Zone visits add up into "farms" (gold per hour per zone, best farm), but
-- only while a farm session is running: you start and stop that yourself,
-- so questing and leveling never show up as a farm.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Seg = {}
ns.Segments = Seg

local cur
-- The running farm session: { startTime, time, coin, value, zones = { [zone] = seconds },
-- maps = { [mapID] = seconds }, items = { [itemID] = qty }, gathers, spots = { {map, x, y, name} },
-- guide (id of the guide it runs for), target = { gold = copper } or { secs = seconds } }
local farm
local MAX_SPOTS = 400

local RUN_TYPES = { party = "Dungeon", raid = "Raid", pvp = "Battleground", arena = "Arena", scenario = "Scenario" }

local function newSegment()
  local zone, mapID = ns.GetZoneName()
  local name, instType, _, difficultyName, _, _, _, instanceID = GetInstanceInfo()
  cur = {
    zone = zone, mapID = mapID,
    start = GetTime(), startTime = time(),
    coin = 0, xp = 0, items = {}, kills = 0, bosses = {},
    bossLoot = {}, -- [boss name] = { at = seconds into the run, guid, items = { [itemID] = { link, qty } } }
    farm = farm and true or nil,
    pausedTotal = 0,
  }
  -- A farm segment stops its clock while the session is paused.
  if cur.farm and ns.Session and ns.Session.paused then cur.pausedAt = GetTime() end
  if RUN_TYPES[instType] then
    cur.run = RUN_TYPES[instType]
    cur.instance = name
    cur.instanceID = instanceID
    cur.difficulty = difficultyName
    cur.level = UnitLevel("player")
  end
  ns:Fire("SEGMENT_START", cur)
end

-- Seconds a segment has really been running (farm segments skip pauses).
local function activeTime(s)
  local dur = GetTime() - s.start - (s.pausedTotal or 0)
  if s.pausedAt then dur = dur - (GetTime() - s.pausedAt) end
  return math.max(dur, 0)
end

local function closeSegment()
  if not cur then return end
  local s = cur
  cur = nil
  local dur = activeTime(s)
  local value = ns.Prices.ValueOfItems(s.items)
  if s.run then
    if dur < 60 then return end
    local runs = ns.db.runs
    table.insert(runs, 1, {
      type = s.run, instance = s.instance, difficulty = s.difficulty,
      char = ns.charKey, startTime = s.startTime, duration = dur,
      coin = s.coin, value = value, xp = s.xp, bosses = s.bosses, items = s.items,
      bossLoot = s.bossLoot, zone = s.zone, level = s.level,
      fights = s.fights, wipes = s.wipes, deaths = s.deaths, -- Modules/Logbook.lua
    })
    while #runs > 300 do table.remove(runs) end
  elseif s.farm then
    -- The farm session's own totals count every second; a zone needs a
    -- minute before it is written to the farm list.
    if farm then
      farm.time, farm.coin, farm.value = farm.time + dur, farm.coin + s.coin, farm.value + value
      if s.zone then farm.zones[s.zone] = (farm.zones[s.zone] or 0) + dur end
      if s.mapID then farm.maps[s.mapID] = (farm.maps[s.mapID] or 0) + dur end
      for id, it in pairs(s.items) do farm.items[id] = (farm.items[id] or 0) + it.qty end
    end
    if dur < 60 then return end
    local f = ns.db.farms[s.zone]
    if not f then f = { time = 0, coin = 0, value = 0, xp = 0, visits = 0, items = {} } ns.db.farms[s.zone] = f end
    f.time = f.time + dur
    f.coin = f.coin + s.coin
    f.value = f.value + value
    f.xp = f.xp + s.xp
    f.visits = f.visits + 1
    -- Per character too, so each character can see its own farms.
    f.byChar = f.byChar or {}
    local bc = f.byChar[ns.charKey] or { time = 0, coin = 0, value = 0, visits = 0 }
    f.byChar[ns.charKey] = bc
    bc.time, bc.coin, bc.value, bc.visits = bc.time + dur, bc.coin + s.coin, bc.value + value, bc.visits + 1
    for id, it in pairs(s.items) do
      local t = f.items[id]
      if t then t.qty = t.qty + it.qty else f.items[id] = { link = it.link, qty = it.qty } end
    end
  end
  ns:Fire("SEGMENT_END", s)
end

function Seg.Current() return cur end

---------------------------------------------------------------------------
-- Farm sessions
---------------------------------------------------------------------------
function Seg.Farming() return farm ~= nil end
-- The running farm session itself (for recorders that add to it), or nil.
function Seg.FarmLive() return farm end

-- Live totals of the running farm session, or nil.
function Seg.Farm()
  if not farm then return nil end
  local t, coin, value = farm.time, farm.coin, farm.value
  if cur and cur.farm and not cur.run then
    t, coin, value = t + activeTime(cur), coin + cur.coin, value + ns.Prices.ValueOfItems(cur.items)
  end
  return { time = t, coin = coin, value = value, gph = ns.PerHour(coin + value, t), startTime = farm.startTime,
    zone = cur and cur.zone, paused = cur and cur.pausedAt ~= nil, guide = farm.guide, target = farm.target,
    gathers = farm.gathers or 0 }
end

-- Items looted in the running farm session so far: { [itemID] = qty }.
function Seg.FarmItems()
  if not farm then return nil end
  local out = {}
  for id, q in pairs(farm.items) do out[id] = q end
  if cur and cur.farm and not cur.run then
    for id, it in pairs(cur.items) do out[id] = (out[id] or 0) + it.qty end
  end
  return out
end

local function newFarm(guide)
  return { startTime = time(), time = 0, coin = 0, value = 0, zones = {}, maps = {}, items = {}, gathers = 0, spots = {}, guide = guide }
end

-- guide: the id of the guide this farm session runs for (optional).
function Seg.StartFarm(guide)
  if farm then return false end
  closeSegment()
  farm = newFarm(guide)
  newSegment()
  ns:Fire("FARM_SESSION", true, nil, guide)
  return true
end

-- A goal for the running farm session: { gold = copper } or { secs = seconds }, or nil.
function Seg.SetTarget(target)
  if not farm then return false end
  farm.target = target
  ns:Fire("FARM_TARGET", target)
  return true
end

local KEEP_SPOTS = 10 -- only the newest sessions keep where you gathered (for "save as guide")
local function archiveFarm(f)
  if not (f and (f.time or 0) >= 60) then return nil end
  local best, bestT = nil, 0
  for z, t in pairs(f.zones or {}) do if t > bestT then best, bestT = z, t end end
  local map, mapT = nil, 0
  for m, t in pairs(f.maps or {}) do if t > mapT then map, mapT = m, t end end
  local items = {}
  for id, q in pairs(f.items or {}) do items[id] = q end
  local rec = { t = f.startTime or time(), char = f.char or ns.charKey, duration = f.time, zone = best, map = map,
    coin = f.coin or 0, value = f.value or 0, gph = ns.PerHour((f.coin or 0) + (f.value or 0), f.time),
    items = items, gathers = f.gathers or 0, guide = f.guide,
    lost = (f.lost and next(f.lost)) and f.lost or nil, -- seconds not farming (Modules/Logbook.lua)
    spots = (f.spots and #f.spots > 0) and f.spots or nil }
  ns.db.farmSessions = ns.db.farmSessions or {}
  local list = ns.db.farmSessions
  table.insert(list, 1, rec)
  while #list > 200 do table.remove(list) end
  for i = KEEP_SPOTS + 1, #list do list[i].spots = nil end
  ns:Fire("FARM_ARCHIVED", rec)
  return rec
end

-- Returns the saved record (nil when the session was under a minute).
function Seg.StopFarm()
  if not farm then return nil end
  closeSegment()
  local f = farm
  farm = nil
  newSegment()
  local rec = archiveFarm(f)
  ns:Fire("FARM_SESSION", false, rec, f.guide)
  return rec
end

function Seg.ToggleFarm()
  if farm then
    local rec = Seg.StopFarm()
    if rec then
      ns.Print("Farm session ended:", ns.FormatDuration(rec.duration) .. ",", ns.FormatMoney(rec.coin + rec.value, true) .. ",", ns.FormatMoney(rec.gph, true) .. "/h" .. (rec.zone and (" (" .. rec.zone .. ")") or ""))
      local lost = ns.Logbook and ns.Logbook.LostText(rec.lost)
      if lost then ns.Print(lost) end
    else
      ns.Print("Farm session ended. It was under a minute, so nothing was saved.")
    end
    return false
  end
  Seg.StartFarm()
  ns.Print("Farm session started. Time and loot now count toward your farms until you stop it.")
  return true
end

-- The session pausing (by hand, AFK, flight path, city) stops the farm clock.
function Seg.SetPaused(on)
  if not (cur and cur.farm) then return end
  if on and not cur.pausedAt then
    cur.pausedAt = GetTime()
  elseif not on and cur.pausedAt then
    cur.pausedTotal = (cur.pausedTotal or 0) + (GetTime() - cur.pausedAt)
    cur.pausedAt = nil
  end
end

-- Runs grouped by instance (and difficulty): count, average time and value.
function Seg.RunSummary(charKey)
  local map, list = {}, {}
  for _, r in ipairs(ns.db.runs) do
    if not charKey or r.char == charKey then
      local key = (r.instance or "?") .. ((r.difficulty and r.difficulty ~= "") and (" (" .. r.difficulty .. ")") or "")
      local a = map[key]
      if not a then a = { name = key, type = r.type, runs = 0, time = 0, value = 0, best = nil } map[key] = a list[#list + 1] = a end
      local v = (r.coin or 0) + (r.value or 0)
      a.runs, a.time, a.value = a.runs + 1, a.time + (r.duration or 0), a.value + v
      if not a.best or r.duration < a.best then a.best = r.duration end
    end
  end
  for _, a in ipairs(list) do a.gph = ns.PerHour(a.value, a.time) end
  table.sort(list, function(x, y) return x.gph > y.gph end)
  return list
end

-- Dungeons and raids run by any of your characters near a level (runs from
-- 1.5.0 on keep the level they were run at), best first: by XP per hour
-- below the top level, else by gold per hour.
-- Returns { name, type, runs, time, value, xp, gph, xph, minLevel, maxLevel }.
function Seg.BestForLevel(level, byGold, spread)
  spread = spread or 3
  local map, list = {}, {}
  for _, r in ipairs(ns.db.runs) do
    if r.level and math.abs(r.level - level) <= spread and r.type ~= "Battleground" and r.type ~= "Arena" and (r.duration or 0) > 0 then
      local key = r.instance or "?"
      local a = map[key]
      if not a then
        a = { name = key, type = r.type, runs = 0, time = 0, value = 0, xp = 0, minLevel = r.level, maxLevel = r.level }
        map[key] = a list[#list + 1] = a
      end
      a.runs, a.time = a.runs + 1, a.time + r.duration
      a.value, a.xp = a.value + (r.coin or 0) + (r.value or 0), a.xp + (r.xp or 0)
      a.minLevel, a.maxLevel = math.min(a.minLevel, r.level), math.max(a.maxLevel, r.level)
    end
  end
  for _, a in ipairs(list) do a.gph, a.xph = ns.PerHour(a.value, a.time), ns.PerHour(a.xp, a.time) end
  table.sort(list, function(x, y)
    if byGold or x.xph == y.xph then return x.gph > y.gph end
    return x.xph > y.xph
  end)
  return list
end

local function refresh()
  local zone = ns.GetZoneName()
  local name, instType = GetInstanceInfo()
  if cur then
    local sameRun = cur.run and cur.instance == name and RUN_TYPES[instType]
    local sameZone = not cur.run and not RUN_TYPES[instType] and cur.zone == zone
    if sameRun or sameZone then return end
  end
  closeSegment()
  newSegment()
end

-- A farm session survives /reload and short relogs, like the play session.
local RESUME_WINDOW = 15 * 60
ns:Listen("READY", function()
  local saved = ns.char and ns.char.farmSession
  if ns.char then ns.char.farmSession = nil end
  if saved and saved.saved and time() - saved.saved < RESUME_WINDOW then
    farm = newFarm(saved.guide)
    farm.startTime, farm.time, farm.coin, farm.value = saved.startTime, saved.time or 0, saved.coin or 0, saved.value or 0
    farm.zones, farm.maps, farm.items = saved.zones or {}, saved.maps or {}, saved.items or {}
    farm.gathers, farm.spots, farm.target = saved.gathers or 0, saved.spots or {}, saved.target
    farm.lost = saved.lost
  elseif saved then
    archiveFarm(saved)
  end
  ns:On("PLAYER_ENTERING_WORLD", refresh)
  ns:On("ZONE_CHANGED_NEW_AREA", refresh)
  refresh()
end)
ns:On("PLAYER_LOGOUT", function()
  closeSegment()
  if farm and ns.char then
    ns.char.farmSession = { saved = time(), char = ns.charKey, startTime = farm.startTime, time = farm.time, coin = farm.coin, value = farm.value,
      zones = farm.zones, maps = farm.maps, items = farm.items, gathers = farm.gathers, spots = farm.spots, guide = farm.guide, target = farm.target, lost = farm.lost }
  end
end)

-- A paused farm segment ignores loot, like the paused session does.
local function counting() return cur and not (cur.farm and cur.pausedAt) end
ns:Listen("MONEY", function(delta, cat)
  if counting() and cat == "loot" and delta > 0 then cur.coin = cur.coin + delta end
end)
ns:Listen("XP", function(delta) if counting() then cur.xp = cur.xp + delta end end)
-- Nodes gathered in a farm session: how many, and where (a guide's route
-- can be laid through them later).
ns:Listen("NODE_GATHERED", function(c)
  if not (farm and counting() and cur.farm) then return end
  farm.gathers = (farm.gathers or 0) + 1
  if c.kind ~= "Skinning" and c.mapID and c.x and c.y and #farm.spots < MAX_SPOTS then
    farm.spots[#farm.spots + 1] = { c.mapID, math.floor(c.x * 10000 + 0.5) / 10000, math.floor(c.y * 10000 + 0.5) / 10000, c.name }
  end
end)
-- Loot per boss: after a boss dies, the first corpse or chest looted within
-- a few minutes is the boss; everything from that source (and boss loot
-- handed out directly) goes under that boss. The rest is trash.
local lastBoss, encounterNames = nil, {}
local function addTo(items, entry)
  local it = items[entry.itemID]
  if it then it.qty = it.qty + entry.qty else items[entry.itemID] = { link = entry.link, qty = entry.qty } end
end

ns:Listen("LOOT_ITEM", function(entry)
  if not counting() or not entry.itemID then return end
  addTo(cur.items, entry)
  if not cur.run then return end
  local boss
  for name, b in pairs(cur.bossLoot) do
    if b.guid and entry.guid == b.guid then boss = b end
  end
  if not boss and lastBoss and GetTime() - lastBoss.t < 240 then
    local b = cur.bossLoot[lastBoss.name]
    if entry.src == "boss" then boss = b
    elseif not b.guid and entry.guid and (entry.guid:find("^Creature") or entry.guid:find("^GameObject")) then
      b.guid = entry.guid
      boss = b
    end
  end
  if boss then addTo(boss.items, entry) end
end)

-- Boss kills. ENCOUNTER_END may not exist on every client; ns:On skips it then.
ns:On("ENCOUNTER_END", function(_, encounterID, encounterName, _, _, success)
  if not (cur and cur.run) then return end
  encounterName = ns.Safe(encounterName)
  if ns.Safe(success) == 1 and encounterName then
    table.insert(cur.bosses, encounterName)
    cur.bossLoot[encounterName] = cur.bossLoot[encounterName] or { at = GetTime() - cur.start, items = {} }
    lastBoss = { name = encounterName, t = GetTime() }
  end
end)

-- Capital cities are not farms. Map IDs (Classic-era capitals first, then
-- later expansion hubs for the Retail port); names come from the client so
-- they match your language.
local CITY_MAPS = {
  1453, 1454, 1455, 1456, 1457, 1458, -- Stormwind, Orgrimmar, Ironforge, Thunder Bluff, Darnassus, Undercity
  84, 85, 87, 88, 89, 90, 103, 110,   -- the same capitals on modern maps, plus Exodar and Silvermoon
  111, 125, 627, 1161, 1165, 2112, 2339, -- Shattrath, Dalaran, Dalaran (Legion), Boralus, Dazar'alor, Valdrakken, Dornogal
}
local cityNames
function Seg.IsCity(zone)
  if not cityNames then
    cityNames = {}
    for _, id in ipairs(CITY_MAPS) do
      local ok, info = pcall(C_Map.GetMapInfo, id)
      if ok and type(info) == "table" and info.name then cityNames[info.name] = true end
    end
  end
  return cityNames[zone] == true
end

-- Farms ranked by total value per hour (looted gold + item value).
-- Is the character in a capital city right now?
function Seg.InCity()
  local id = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  id = ns.Safe(id)
  if id then for _, c in ipairs(CITY_MAPS) do if c == id then return true end end end
  local zone = GetRealZoneText and GetRealZoneText()
  return type(zone) == "string" and Seg.IsCity(zone) or false
end

-- Capital cities are left out. With charKey: only that character's time.
function Seg.FarmList(charKey)
  local list = {}
  local minTime = (ns.db.settings.minFarmMinutes or 10) * 60
  for zone, f in pairs(ns.db.farms) do
    if charKey then f = f.byChar and f.byChar[charKey] end
    if f and not Seg.IsCity(zone) then list[#list + 1] = {
      zone = zone, time = f.time, coin = f.coin, value = f.value, visits = f.visits,
      gph = ns.PerHour(f.coin + f.value, f.time), qualifies = f.time >= minTime,
    } end
  end
  table.sort(list, function(a, b)
    if a.qualifies ~= b.qualifies then return a.qualifies end
    return a.gph > b.gph
  end)
  return list
end

function Seg.BestFarm()
  local list = Seg.FarmList()
  if list[1] and list[1].qualifies then return list[1] end
end
