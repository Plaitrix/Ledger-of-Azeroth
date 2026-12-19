-- Guides (beta): gold-making guides inside the addon.
--
-- A guide says where to farm and what to gather: a zone, a route, which
-- nodes to show and which items to watch. Starting one sets all of that up
-- and starts a farm session; stopping it saves what you made under the
-- guide. So every guide carries measured results, never a promised gold
-- per hour, and the estimate always uses today's prices.
--
-- Guides come from three places:
--   * starter gathering guides, made from the known node spawns (one per
--     node type and zone with enough spawn points);
--   * your own, saved from a farm session or written from scratch;
--   * guides other players shared with you as a line of text.
-- Results travel the same way: a tester sends a result line back, the
-- author adds it, and the guide shows what other players made with it.
local _, ns = ...
local time, date = ns.Time, ns.Date
local G = {}
ns.Guides = G

-- Guide types: key, name, plural for the filter, line icon (UI.C.ICONS).
G.KINDS = { { "gather", "Gathering" }, { "kill", "Kill farm" }, { "dungeon", "Dungeon" }, { "rep", "Reputation" },
  { "quest", "Quests" }, { "gear", "Gear" }, { "fish", "Fishing" }, { "farm", "Mixed farm" }, { "other", "Other" } }
G.KIND_PLURAL = { gather = "Gathering", kill = "Kill farms", dungeon = "Dungeons", rep = "Reputation", quest = "Quests",
  gear = "Gear", fish = "Fishing", farm = "Mixed", other = "Other" }
G.KIND_ICON = { gather = "pick", kill = "sword", dungeon = "door", rep = "banner", quest = "quest", gear = "shield",
  fish = "fish", farm = "leaf", other = "map" }
local KIND_OK = {}
for _, k in ipairs(G.KINDS) do KIND_OK[k[1]] = true end
G.STANDINGS = { "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
function G.KindName(k)
  for _, e in ipairs(G.KINDS) do if e[1] == k then return e[2] end end
  return "Other"
end
-- Can you ride a mount on the farm: yes, partly (some of it indoors or in
-- a cave), no; nil when the author did not say.
G.MOUNTS = { { "", "Not said" }, { "yes", "Yes" }, { "partly", "Partly" }, { "no", "No" } }
G.MOUNT_TEXT = { yes = "Yes", partly = "Partly", no = "No" }
local MOUNT_OK = { yes = true, partly = true, no = true }
G.PROFESSIONS = { "Mining", "Herbalism", "Skinning", "Fishing" }
local PROF_OK = { Mining = true, Herbalism = true, Skinning = true, Fishing = true }
local SKILL_LINES = { Mining = 186, Herbalism = 182, Skinning = 393, Fishing = 356 }

local function guides() ns.db.guides = ns.db.guides or {} return ns.db.guides end
local function results() ns.db.guideResults = ns.db.guideResults or {} return ns.db.guideResults end

local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end
G.Copy = copy

local function newId() return string.format("%x%04x", time(), math.random(0, 65535)) end

-- A random id for this install, so a tester's newer result replaces the
-- older one. It says nothing about you.
local function testerId()
  local s = ns.db.settings
  if not s.testerId then s.testerId = string.format("%04x%04x%04x", math.random(0, 65535), math.random(0, 65535), math.random(0, 65535)) end
  return s.testerId
end

local function mapName(mapID)
  local ok, info = pcall(C_Map.GetMapInfo, mapID)
  return ok and type(info) == "table" and info.name or nil
end
G.MapName = mapName

-- The zone's level range, where the client knows it.
function G.MapLevels(mapID)
  if not (mapID and C_Map and C_Map.GetMapLevels) then return nil end
  local ok, lo, hi = pcall(C_Map.GetMapLevels, mapID)
  if ok and type(lo) == "number" and lo > 0 then return lo, hi end
end

-- Your skill in a gathering profession: a number (0 = not learned) or nil
-- when the client does not say.
function G.Skill(prof)
  local pretend = ns.pretend and ns.pretend.skills
  if pretend and pretend[prof] then return pretend[prof] end
  local id = SKILL_LINES[prof]
  if id and C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
    local ok, info = pcall(C_SkillInfo.GetSkillLineInfoByID, id)
    if ok and type(info) == "table" and info.rank ~= nil then return ns.Safe(info.rank) or 0 end
  end
  local list = ns.char and ns.char.professions
  if list then
    for _, p in ipairs(list) do if p.name == prof then return p.level or 0 end end
    return 0
  end
end

-- Lowest skill for a node type, by name (from Data/Nodes.lua).
local nodeSkill
function G.NodeSkill(name)
  if not nodeSkill then
    nodeSkill = {}
    for _, info in pairs(ns.NodeDB or {}) do
      if info[3] and (not nodeSkill[info[2]] or info[3] < nodeSkill[info[2]]) then nodeSkill[info[2]] = info[3] end
    end
  end
  return nodeSkill[name]
end

---------------------------------------------------------------------------
-- Starter gathering guides: every node type in the zones where it has the
-- most known spawn points. Made when first needed; never saved.
---------------------------------------------------------------------------
local STARTER_MIN, STARTER_MAPS = 40, 3
local starters, starterList

local function buildStarters()
  starters, starterList = {}, {}
  if not (ns.SeedNodes and ns.NodeDB) then return end
  local by = {}
  for objectID, maps in pairs(ns.SeedNodes) do
    local info = ns.NodeDB[objectID]
    if info and (info[1] == "Mining" or info[1] == "Herbalism") then
      local e = by[info[2]]
      if not e then
        e = { kind = info[1], skill = info[3] or 1, item = type(info[4]) == "number" and info[4] or nil, maps = {} }
        by[info[2]] = e
      end
      for map, coords in pairs(maps) do e.maps[map] = (e.maps[map] or 0) + math.floor(#coords / 2) end
    end
  end
  for name, e in pairs(by) do
    local arr = {}
    for map, n in pairs(e.maps) do if n >= STARTER_MIN then arr[#arr + 1] = { map = map, n = n } end end
    table.sort(arr, function(a, b) return a.n > b.n end)
    for i = 1, math.min(#arr, STARTER_MAPS) do
      local m = arr[i]
      local zone = mapName(m.map)
      if zone then
        local g = { id = "s:" .. name .. ":" .. m.map, v = 1, starter = true, kind = "gather",
          name = name .. " in " .. zone, prof = e.kind, skill = e.skill, map = m.map, zone = zone,
          nodes = { name }, items = e.item and { e.item } or nil, spawns = m.n, mount = "yes", group = 1,
          steps = { "Travel to " .. zone .. ". The farm session starts when you get there.",
            "Follow the route on your map and minimap, and gather every " .. name .. " that is up.",
            "Keep looping: nodes respawn while you go around.",
            "Stop the guide when you are done. Your gold per hour is saved under it." } }
        starters[g.id] = g
        starterList[#starterList + 1] = g
      end
    end
  end
  table.sort(starterList, function(a, b) if a.skill ~= b.skill then return a.skill < b.skill end return a.spawns > b.spawns end)
end

function G.Starters()
  if not starters then buildStarters() end
  return starterList
end

-- Your own and shared guides, newest first.
function G.Own()
  local out = {}
  for _, g in pairs(guides()) do out[#out + 1] = g end
  table.sort(out, function(a, b) return (a.updated or a.imported or 0) > (b.updated or b.imported or 0) end)
  return out
end

function G.Get(id)
  if not id then return nil end
  if not starters then buildStarters() end
  return guides()[id] or starters[id]
end

-- Can this character run the guide? true, or false and why not.
function G.Fits(g)
  local lvl = ns.MyLevel() or 1
  if g.levelMin and lvl < g.levelMin then return false, "needs level " .. g.levelMin end
  if g.faction and ns.char and ns.char.faction and g.faction ~= ns.char.faction then return false, g.faction .. " only" end
  if g.prof then
    local skill = G.Skill(g.prof)
    if skill == 0 then return false, "needs " .. g.prof end
    if skill and g.skill and skill < g.skill then return false, "needs " .. g.prof .. " " .. g.skill end
  end
  return true
end

---------------------------------------------------------------------------
-- Measured results
---------------------------------------------------------------------------
-- Value of { [itemID] = qty } at today's prices.
local function itemsValue(items)
  local v = 0
  for id, qty in pairs(items or {}) do
    id = tonumber(id)
    if id and type(qty) == "number" and qty > 0 then v = v + (ns.Prices.Value(ns.Prices.LinkFor(id), qty)) end
  end
  return v
end
G.ItemsValue = itemsValue

local function perHour(t)
  if not (t and (t.time or 0) >= 60) then return nil end
  return ns.PerHour((t.coin or 0) + itemsValue(t.items), t.time)
end
G.PerHour = perHour

-- What is known about a guide's gold per hour, all at today's prices:
-- mine (your runs), others (results other players sent), author (the run
-- the guide was made from). best/from = the one to trust most.
function G.Measured(g)
  local r = results()[g.id]
  local out = {}
  if r and r.mine and (r.mine.time or 0) >= 60 then out.mine, out.mineGPH = r.mine, perHour(r.mine) end
  if r and r.others then
    local sum = { time = 0, coin = 0, items = {}, runs = 0, testers = 0 }
    for _, o in pairs(r.others) do
      sum.time, sum.coin = sum.time + (o.t or 0), sum.coin + (o.c or 0)
      sum.runs, sum.testers = sum.runs + (o.runs or 1), sum.testers + 1
      for id, q in pairs(o.i or {}) do sum.items[id] = (sum.items[id] or 0) + q end
    end
    if sum.time >= 60 then out.others, out.othersGPH = sum, perHour(sum) end
  end
  if g.rate and (g.rate.time or 0) >= 60 then out.authorGPH = perHour(g.rate) end
  out.best = out.mineGPH or out.othersGPH or out.authorGPH
  out.from = (out.mineGPH and "you") or (out.othersGPH and "others") or (out.authorGPH and "author") or nil
  return out
end

-- Price of the guide's main item (the first one it tracks).
function G.MainItem(g)
  local id = g.items and g.items[1]
  if not id then return nil end
  local link = ns.Prices.LinkFor(id)
  return id, link, (ns.Prices.Value(link, 1))
end

local function addRun(t, rec)
  t.runs = (t.runs or 0) + 1
  t.time = (t.time or 0) + (rec.duration or 0)
  t.coin = (t.coin or 0) + (rec.coin or 0)
  t.gathers = (t.gathers or 0) + (rec.gathers or 0)
  t.items = t.items or {}
  for id, q in pairs(rec.items or {}) do t.items[id] = (t.items[id] or 0) + q end
  t.last = rec.t
end

-- A farm session that ran for a guide is saved as a result of that guide.
ns:Listen("FARM_ARCHIVED", function(rec)
  if not (rec and rec.guide) then return end
  local r = results()[rec.guide] or {}
  results()[rec.guide] = r
  r.mine = r.mine or {}
  addRun(r.mine, rec)
  ns:Fire("GUIDES")
end)

function G.ClearMine(id)
  local r = results()[id]
  if r then r.mine = nil end
  ns:Fire("GUIDES")
end

---------------------------------------------------------------------------
-- Routes: each guide gets its own copy of its route (marked with the
-- guide's id), shown while the guide runs.
---------------------------------------------------------------------------
local function routeOf(id)
  for _, r in ipairs(ns.Routes.All()) do if r.guide == id then return r end end
end
G.RouteOf = routeOf

-- Spawn points of some node types on a map: known spawns and your own.
local function spawnPoints(map, names)
  local want, pts = {}, {}
  for _, n in ipairs(names or {}) do want[n] = true end
  for objectID, maps in pairs(ns.SeedNodes or {}) do
    local info = ns.NodeDB[objectID]
    local coords = maps[map]
    if info and coords and want[info[2]] then
      for i = 1, #coords - 1, 2 do pts[#pts + 1] = { x = coords[i], y = coords[i + 1] } end
    end
  end
  for _, n in ipairs(ns.db.nodes[map] or {}) do
    if want[n.name] then pts[#pts + 1] = { x = n.x, y = n.y } end
  end
  return pts
end
G.SpawnPoints = spawnPoints

local function playerOn(map)
  local m, x, y = ns.Gathering.PlayerPosition()
  if m == map then return x, y end
end

local function ensureRoute(g)
  local r = routeOf(g.id)
  if r then return r end
  if g.route then
    r = ns.Routes.Import(g.route)
  elseif g.map and g.nodes and #g.nodes > 0 then
    local px, py = playerOn(g.map)
    local path = ns.Routes.Through(spawnPoints(g.map, g.nodes), px, py)
    if path then
      r = ns.Routes.New(g.map, g.name, path)
      r.nodes = copy(g.nodes)
    end
  end
  if r then
    r.guide = g.id
    r.name = (g.name or r.name):sub(1, 40)
  end
  return r
end
G.EnsureRoute = ensureRoute

-- A route through the nodes gathered in a farm session (on its main map),
-- as a route text, or nil.
function G.RouteFromSpots(rec)
  if not (rec and rec.spots and rec.map) then return nil end
  local pts, names, seen = {}, {}, {}
  for _, s in ipairs(rec.spots) do
    if s[1] == rec.map then
      pts[#pts + 1] = { x = s[2], y = s[3] }
      if s[4] and not seen[s[4]] then seen[s[4]] = true names[#names + 1] = s[4] end
    end
  end
  local path = ns.Routes.Through(pts)
  if not path then return nil end
  table.sort(names)
  return ns.Routes.Export({ map = rec.map, loop = true, name = (rec.zone or "Route"):sub(1, 40), nodes = names, pts = path })
end

---------------------------------------------------------------------------
-- Running a guide
---------------------------------------------------------------------------
-- Are you in this zone (or a cave or building inside it)?
local function inZone(map)
  if not (map and C_Map and C_Map.GetBestMapForUnit) then return true end
  local m = ns.Safe(C_Map.GetBestMapForUnit("player"))
  for _ = 1, 6 do
    if not m then return false end
    if m == map then return true end
    local ok, info = pcall(C_Map.GetMapInfo, m)
    if not (ok and type(info) == "table") or (info.mapType and info.mapType <= 3) then return false end
    m = info.parentMapID
  end
  return false
end
G.InZone = inZone

function G.Running()
  local run = ns.char and ns.char.guideRun
  if not run then return nil end
  return G.Get(run.id), run
end

local function finish(run)
  if not run or run.done then return end
  run.done = true
  if ns.char and ns.char.guideRun == run then ns.char.guideRun = nil end
  local s = ns.db.settings
  if run.prevOnly then
    s.nodeOnly = run.prevOnly
    if ns.Pins then ns.Pins.Refresh() end
  end
  local r = routeOf(run.id)
  if r and r.show ~= false then r.show = false ns:Fire("ROUTES") end
  if ns.Tracker then ns.Tracker.RemoveSource(run.id) end
  ns:Fire("GUIDES")
end

-- Sets up the guide (node filter, route, tracked items) and starts a farm
-- session for it.
function G.Start(id)
  local g = G.Get(id)
  if not g or not ns.char then return false end
  if ns.char.guideRun then G.Stop() end
  local s = ns.db.settings
  local run = { id = g.id, started = time() }
  if g.nodes and #g.nodes > 0 then
    run.prevOnly = copy(s.nodeOnly or {})
    s.nodeOnly = {}
    for _, n in ipairs(g.nodes) do s.nodeOnly[n] = true end
    if ns.Pins then ns.Pins.Refresh() end
  end
  local r = ensureRoute(g)
  if r then r.show = true ns:Fire("ROUTES") end
  if ns.Tracker then
    for _, itemID in ipairs(g.items or {}) do ns.Tracker.Add(itemID, nil, g.id) end
  end
  if ns.Segments.Farming() then ns.Segments.StopFarm() end
  ns.char.guideRun = run
  -- Travel time is not farming: away from the guide's zone, the farm
  -- session starts when you get there.
  if g.map and not inZone(g.map) then
    run.waiting = true
    ns.Print("Guide ready: " .. g.name .. ". The farm session starts when you get to " .. (g.zone or mapName(g.map) or "the zone") ..
      ", so travel time does not count." .. (r and " The route is on your map." or ""))
  else
    ns.Segments.StartFarm(g.id)
    ns.Print("Guide started: " .. g.name .. "." .. (r and " Follow the route on your map and minimap." or "") ..
      " Stop the guide when you are done to save your result.")
  end
  ns:Fire("GUIDES")
  return true
end

-- Arriving in the zone of a guide that waits for you starts its farm session.
local function arrived()
  local g, run = G.Running()
  if not (g and run and run.waiting) or not inZone(g.map) then return end
  run.waiting = nil
  if ns.Segments.Farming() then ns.Segments.StopFarm() end
  ns.Segments.StartFarm(g.id)
  ns.Print("You are in " .. (g.zone or "the zone") .. ": the farm session for " .. g.name .. " has started.")
  ns:Fire("GUIDES")
end
G.CheckArrival = arrived
ns:On("ZONE_CHANGED_NEW_AREA", function() C_Timer.After(1, arrived) end)
ns:On("PLAYER_ENTERING_WORLD", function() C_Timer.After(2, arrived) end)

-- Stops the farm session (which saves the result) and puts the node filter,
-- routes and tracked items back the way they were.
function G.Stop()
  local run = ns.char and ns.char.guideRun
  if not run then return nil end
  local rec
  local waiting = run.waiting
  if ns.Segments.Farming() and not waiting then rec = ns.Segments.StopFarm() end
  finish(run)
  local g = G.Get(run.id)
  if waiting then
    ns.Print("Guide stopped before you got to its zone.")
  elseif rec then
    ns.Print("Guide stopped. Saved " .. ns.FormatDuration(rec.duration) .. ", " .. ns.FormatMoney(rec.coin + rec.value, true) ..
      " (" .. ns.FormatMoney(rec.gph, true) .. "/h) under " .. (g and g.name or "the guide") .. ".")
  else
    ns.Print("Guide stopped. It ran under a minute, so no result was saved.")
  end
  return rec
end

function G.Toggle(id)
  local _, run = G.Running()
  if run and run.id == id then G.Stop() return false end
  return G.Start(id)
end

-- Stopping the farm session any other way ends the guide too.
ns:Listen("FARM_SESSION", function(on, _, guideId)
  if on then return end
  local run = ns.char and ns.char.guideRun
  if run and guideId == run.id then finish(run) end
end)

-- After a reload the farm session comes back (Segments), and the guide with
-- it. If the farm session ran out while you were away, end the guide too.
ns:Listen("READY", function()
  local run = ns.char and ns.char.guideRun
  if not run then return end
  run.done = nil
  local fs = ns.Segments.Farm()
  if not G.Get(run.id) or (not run.waiting and not (fs and fs.guide == run.id)) then finish(run) end
end)

---------------------------------------------------------------------------
-- Your own guides
---------------------------------------------------------------------------
function G.Save(g)
  g.id = g.id or newId()
  g.v = (g.v or 0) + 1
  g.created = g.created or time()
  g.updated = time()
  g.mine = true
  if g.map and not g.zone then g.zone = mapName(g.map) end
  guides()[g.id] = g
  -- The guide's route copy is made again from the new text next time,
  -- unless the guide is running right now.
  local _, run = G.Running()
  local r = routeOf(g.id)
  if r and not (run and run.id == g.id) then ns.Routes.Delete(r) end
  ns:Fire("GUIDES")
  return g
end

-- dropResults: forget your results for it as well.
function G.Delete(id, dropResults)
  local _, run = G.Running()
  if run and run.id == id then G.Stop() end
  if ns.Undo then ns.Undo.Keep("Deleted a guide", { guides(), results(), ns.Routes.All() }, { "GUIDES", "ROUTES" }) end
  guides()[id] = nil
  if dropResults then results()[id] = nil end
  local r = routeOf(id)
  if r then
    if ns.Undo then ns.Undo.Inside(function() ns.Routes.Delete(r) end) else ns.Routes.Delete(r) end
  end
  ns:Fire("GUIDES")
end

-- A draft guide from a saved farm session: what you gathered, where, and
-- what it was worth. The editor fills in the rest.
function G.FromFarm(rec)
  local g = { kind = "farm", map = rec.map, zone = rec.zone }
  g.name = (rec.zone or "My") .. " farm"
  if (rec.duration or 0) >= 60 then g.rate = { time = rec.duration, coin = rec.coin or 0, items = copy(rec.items or {}) } end
  -- Gathered nodes make it a gathering guide.
  local counts, kinds = {}, {}
  for _, s in ipairs(rec.spots or {}) do
    if s[4] then counts[s[4]] = (counts[s[4]] or 0) + 1 end
  end
  local names = {}
  for name in pairs(counts) do names[#names + 1] = name end
  table.sort(names, function(a, b) return counts[a] > counts[b] end)
  if #names > 0 then
    g.kind = "gather"
    g.nodes = {}
    for i = 1, math.min(#names, 8) do g.nodes[i] = names[i] end
    local seen = {}
    for _, info in pairs(ns.NodeDB or {}) do
      if counts[info[2]] and not seen[info[2]] then
        seen[info[2]] = true
        kinds[info[1]] = (kinds[info[1]] or 0) + counts[info[2]]
      end
    end
    local bestKind, bestN = nil, 0
    for k, n in pairs(kinds) do if n > bestN and PROF_OK[k] then bestKind, bestN = k, n end end
    g.prof = bestKind
    local low
    for _, name in ipairs(g.nodes) do
      local sk = G.NodeSkill(name)
      if sk and (not low or sk < low) then low = sk end
    end
    g.skill = low
    if #g.nodes <= 2 then g.name = table.concat(g.nodes, " and ") .. " in " .. (rec.zone or "?") end
  end
  -- The most valuable items to track while it runs.
  local list = {}
  for id, q in pairs(rec.items or {}) do list[#list + 1] = { id = id, v = (ns.Prices.Value(ns.Prices.LinkFor(id), q)) } end
  table.sort(list, function(a, b) return a.v > b.v end)
  if #list > 0 then
    g.items = {}
    for i = 1, math.min(#list, 4) do g.items[i] = tonumber(list[i].id) end
  end
  g.fromFarm = rec
  return g
end

---------------------------------------------------------------------------
-- Sharing
---------------------------------------------------------------------------
local SHARE_FIELDS = { "id", "v", "name", "kind", "prof", "skill", "levelMin", "levelMax", "faction", "map", "zone",
  "text", "route", "nodes", "items", "rate", "author", "created", "updated",
  "mount", "group", "loop", "instance", "steps", "mobs", "gear", "rep", "standing" }

function G.Export(g)
  local t = {}
  for _, k in ipairs(SHARE_FIELDS) do t[k] = g[k] end
  return ns.Share.Encode("LOAG1", t)
end

-- Your results for a guide, to send to its author.
function G.ExportResult(id)
  local r = results()[id]
  local m = r and r.mine
  if not (m and (m.time or 0) >= 60) then return nil end
  local g = G.Get(id)
  return ns.Share.Encode("LOAR1", { g = id, gn = g and g.name, v = g and g.v, k = testerId(), runs = m.runs, t = m.time,
    c = m.coin, i = m.items, n = m.gathers, lv = UnitLevel("player"), at = time() })
end

local function num(v, lo, hi)
  v = tonumber(v)
  if v and v >= lo and v <= hi then return math.floor(v) end
end

local function cleanItems(t, max)
  if type(t) ~= "table" then return {} end
  local out, n = {}, 0
  for id, q in pairs(t) do
    id, q = num(id, 1, 1e7), num(q, 1, 1e7)
    if id and q then
      n = n + 1
      if n > (max or 80) then break end
      out[id] = q
    end
  end
  return out
end

local function cleanGuide(t)
  local C = ns.Share.CleanText
  local g = {}
  g.id = type(t.id) == "string" and #t.id <= 64 and t.id:match("^[%w]+$") and t.id or nil
  if not g.id then return nil end
  g.v = num(t.v, 1, 1e6) or 1
  g.name = C(t.name, 60)
  if not g.name or g.name:match("^%s*$") then return nil end
  g.kind = KIND_OK[t.kind] and t.kind or "other"
  g.mount = MOUNT_OK[t.mount] and t.mount or nil
  g.group = num(t.group, 1, 40)
  g.loop = num(t.loop, 1, 600)
  g.instance = C(t.instance, 60)
  if g.instance == "" then g.instance = nil end
  g.rep = C(t.rep, 60)
  if g.rep == "" then g.rep = nil end
  g.standing = nil
  for _, st in ipairs(G.STANDINGS) do if t.standing == st then g.standing = st end end
  local function strings(list, max, len)
    if type(list) ~= "table" then return nil end
    local out = {}
    for i = 1, math.min(#list, max) do
      local v = C(list[i], len)
      if v and not v:match("^%s*$") then out[#out + 1] = v end
    end
    return #out > 0 and out or nil
  end
  g.steps = strings(t.steps, 15, 200)
  g.mobs = strings(t.mobs, 12, 40)
  if type(t.gear) == "table" then
    local list = {}
    for i = 1, math.min(#t.gear, 10) do
      local e = t.gear[i]
      local id = type(e) == "table" and num(e.id, 1, 1e7)
      if id then
        local note = C(e.note, 60)
        list[#list + 1] = { id = id, note = (note and note ~= "") and note or nil }
      end
    end
    g.gear = #list > 0 and list or nil
  end
  g.prof = PROF_OK[t.prof] and t.prof or nil
  g.skill = num(t.skill, 1, 1000)
  g.levelMin = num(t.levelMin, 1, 200)
  g.levelMax = num(t.levelMax, 1, 200)
  g.faction = (t.faction == "Alliance" or t.faction == "Horde") and t.faction or nil
  g.map = num(t.map, 1, 1e6)
  g.zone = C(t.zone, 60)
  g.text = C(t.text, 2000, true)
  g.author = C(t.author, 40)
  if type(t.route) == "string" and #t.route <= 13000 and ns.Routes.Parse(t.route) then g.route = t.route end
  if type(t.nodes) == "table" then
    local list = {}
    for i = 1, math.min(#t.nodes, 20) do
      local n = C(t.nodes[i], 40)
      if n and n ~= "" then list[#list + 1] = (n:gsub(",", "")) end
    end
    g.nodes = #list > 0 and list or nil
  end
  if type(t.items) == "table" then
    local list = {}
    for i = 1, math.min(#t.items, 12) do
      local id = num(t.items[i], 1, 1e7)
      if id then list[#list + 1] = id end
    end
    g.items = #list > 0 and list or nil
  end
  if type(t.rate) == "table" then
    local secs = num(t.rate.time, 60, 1e7)
    if secs then g.rate = { time = secs, coin = num(t.rate.coin, 0, 1e12) or 0, items = cleanItems(t.rate.items) } end
  end
  g.created = num(t.created, 0, 4e9)
  g.updated = num(t.updated, 0, 4e9)
  return g
end

G.CleanGuide = cleanGuide -- the guide checker tries a share round trip

local function cleanResult(t)
  local r = {}
  r.g = type(t.g) == "string" and #t.g <= 80 and t.g or nil
  r.k = type(t.k) == "string" and t.k:match("^%x+$") and #t.k <= 24 and t.k or nil
  r.t = num(t.t, 60, 1e8)
  if not (r.g and r.k and r.t) then return nil end
  r.gn = ns.Share.CleanText(t.gn, 60)
  r.v = num(t.v, 1, 1e6)
  r.runs = num(t.runs, 1, 1e5) or 1
  r.c = num(t.c, 0, 1e13) or 0
  r.i = cleanItems(t.i, 120)
  r.n = num(t.n, 0, 1e7)
  r.lv = num(t.lv, 1, 200)
  r.at = num(t.at, 0, 4e9)
  return r
end

-- Adds a shared guide or a result. Returns ok, message for the player.
function G.ImportText(text)
  text = text or ""
  if text:match("^%s*LOA%d+!") then
    return false, "That is a route, not a guide. Import routes in the Nodes & routes panel on the world map."
  end
  local tag, t = ns.Share.Decode(text)
  if not tag then return false, t end
  if tag == "LOAG1" then
    local g = cleanGuide(t)
    if not g then return false, "That guide is damaged." end
    local old = guides()[g.id]
    if old and old.mine then return false, "You made \"" .. old.name .. "\" yourself, so you already have it." end
    if old and (old.v or 0) > g.v then return false, "You already have a newer version of \"" .. old.name .. "\"." end
    g.imported = time()
    guides()[g.id] = g
    local _, run = G.Running()
    local r = routeOf(g.id)
    if r and not (run and run.id == g.id) then ns.Routes.Delete(r) end
    ns:Fire("GUIDES")
    return true, (old and "Updated" or "Added") .. " the guide \"" .. g.name .. "\".", g
  elseif tag == "LOAR1" then
    local r = cleanResult(t)
    if not r then return false, "That result is damaged." end
    if r.k == testerId() then return false, "That result is your own: it is already counted." end
    local slot = results()[r.g] or {}
    results()[r.g] = slot
    slot.others = slot.others or {}
    local had = slot.others[r.k] ~= nil
    slot.others[r.k] = r
    ns:Fire("GUIDES")
    local g = G.Get(r.g)
    local name = (g and g.name) or r.gn or "a guide"
    return true, (had and "Updated a result for \"" or "Added a result for \"") .. name .. "\": " .. ns.FormatDuration(r.t) ..
      (g and "" or ". You do not have that guide, so the result waits until you add it.")
  elseif tag:match("^LOA[GR]%d+$") then
    return false, "That was made with a newer version of Ledger of Azeroth. Update the addon first."
  end
  return false, "That is not a guide or a guide result."
end

-- Results other players sent for a guide, newest first.
function G.Others(id)
  local out = {}
  local r = results()[id]
  for _, o in pairs(r and r.others or {}) do out[#out + 1] = o end
  table.sort(out, function(a, b) return (a.at or 0) > (b.at or 0) end)
  return out
end

function G.ForgetOther(id, key)
  local r = results()[id]
  if r and r.others then r.others[key] = nil end
  ns:Fire("GUIDES")
end
