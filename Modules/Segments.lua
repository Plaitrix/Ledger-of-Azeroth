-- Farms and runs. Play time is split into segments: one per zone visit, or
-- one per dungeon / raid / battleground. Zone visits add up into "farms"
-- (gold per hour per zone, best farm). Instances are saved as "runs".
local _, ns = ...
local Seg = {}
ns.Segments = Seg

local cur

local RUN_TYPES = { party = "Dungeon", raid = "Raid", pvp = "Battleground", arena = "Arena", scenario = "Scenario" }

local function newSegment()
  local zone, mapID = ns.GetZoneName()
  local name, instType, _, difficultyName, _, _, _, instanceID = GetInstanceInfo()
  cur = {
    zone = zone, mapID = mapID,
    start = GetTime(), startTime = time(),
    coin = 0, xp = 0, items = {}, kills = 0, bosses = {},
    bossLoot = {}, -- [boss name] = { at = seconds into the run, guid, items = { [itemID] = { link, qty } } }
  }
  if RUN_TYPES[instType] then
    cur.run = RUN_TYPES[instType]
    cur.instance = name
    cur.instanceID = instanceID
    cur.difficulty = difficultyName
  end
  ns:Fire("SEGMENT_START", cur)
end

local function closeSegment()
  if not cur then return end
  local s = cur
  cur = nil
  local dur = GetTime() - s.start
  local value = ns.Prices.ValueOfItems(s.items)
  if s.run then
    if dur < 60 then return end
    local runs = ns.db.runs
    table.insert(runs, 1, {
      type = s.run, instance = s.instance, difficulty = s.difficulty,
      char = ns.charKey, startTime = s.startTime, duration = dur,
      coin = s.coin, value = value, xp = s.xp, bosses = s.bosses, items = s.items,
      bossLoot = s.bossLoot, zone = s.zone,
    })
    while #runs > 300 do table.remove(runs) end
  else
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

ns:Listen("READY", function()
  ns:On("PLAYER_ENTERING_WORLD", refresh)
  ns:On("ZONE_CHANGED_NEW_AREA", refresh)
  refresh()
end)
ns:On("PLAYER_LOGOUT", closeSegment)

ns:Listen("MONEY", function(delta, cat)
  if cur and cat == "loot" and delta > 0 then cur.coin = cur.coin + delta end
end)
ns:Listen("XP", function(delta) if cur then cur.xp = cur.xp + delta end end)
-- Loot per boss: after a boss dies, the first corpse or chest looted within
-- a few minutes is the boss; everything from that source (and boss loot
-- handed out directly) goes under that boss. The rest is trash.
local lastBoss, encounterNames = nil, {}
local function addTo(items, entry)
  local it = items[entry.itemID]
  if it then it.qty = it.qty + entry.qty else items[entry.itemID] = { link = entry.link, qty = entry.qty } end
end

ns:Listen("LOOT_ITEM", function(entry)
  if not cur or not entry.itemID then return end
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
