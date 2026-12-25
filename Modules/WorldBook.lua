-- The world book: what Ledger learns about the world as you play. Vendor
-- prices, trainer costs, what mobs drop, flight times, rares, fishing and
-- how fast gathering nodes come back. All aggregates with caps, so the
-- saved file stays small. Shown on item, unit and map pin tooltips, in
-- chat at trainers and flight masters, and on the Field notes tab.
--
--   db.vendorBook[itemID]  = { p = price, q = stack, v = { [npcID] = { name, map, x, y, t } } }
--   db.trainerBook[line]   = { [spell .. " " .. rank] = { cost, level, t } }   (line "class" or a profession)
--   db.mobBook[npcID]      = { name, k = looted kills, items = { [itemID] = kills it dropped on }, zone, t }
--   db.flightBook[from]    = { [to] = { c = cost, s = seconds, n = flights } }
--   db.rareBook[npcID]     = { name, kills, seen = { { t, map, x, y, layer }, ... } }
--   db.fishBook[zone]      = { n, pool, open, secs, items = { [itemID] = qty } }
--   db.respawn[nodeName]   = { gaps in seconds, newest last }
local _, ns = ...
local time = ns.Time
local WB = {}
ns.WorldBook = WB

local MAX_VENDORS, MAX_MOB_ITEMS, MAX_SEEN, MAX_GAPS = 5, 25, 15, 40
local MIN_GAPS = 5 -- respawn hint shows from this many samples

local function db(key)
  ns.db[key] = ns.db[key] or {}
  return ns.db[key]
end
local function S() return ns.db.settings end
local function call(name, ...) return ns.Game.Call(_G, name, ...) end
local function npcOf(guid)
  local kind, id = ns.ParseGUID(ns.Safe(guid))
  if kind == "Creature" or kind == "Vehicle" then return id end
end
local function where()
  local map, x, y = ns.Game.Position()
  return map, x and math.floor(x * 1000 + 0.5) / 1000, y and math.floor(y * 1000 + 0.5) / 1000
end
WB.Where = where

-- Trim a table of { t = ... } or plain entries to the newest max.
local function cap(list, max) while #list > max do table.remove(list, 1) end end

---------------------------------------------------------------------------
-- Layers (rough). A creature GUID carries the zone shard it lives on
-- ("Creature-0-server-instance-zoneUID-npc-spawn"). Creatures you target or
-- mouse over tell which shard you are on; a zone change forgets it.
---------------------------------------------------------------------------
local layer, layerAt
function WB.LayerFromGUID(guid)
  guid = ns.Safe(guid)
  if type(guid) ~= "string" then return nil end
  local kind, _, _, inst, zoneUID = strsplit("-", guid)
  if kind ~= "Creature" or not zoneUID then return nil end
  return inst .. "-" .. zoneUID
end
local function seeUnit(unit)
  local l = WB.LayerFromGUID(call("UnitGUID", unit))
  if l then layer, layerAt = l, time() end
end
-- The layer you are on, or nil when unknown or older than 10 minutes.
function WB.Layer()
  if layer and layerAt and time() - layerAt < 600 then return layer end
  return nil
end
ns:On("ZONE_CHANGED_NEW_AREA", function() layer = nil end)

---------------------------------------------------------------------------
-- Vendors: prices and where to buy
---------------------------------------------------------------------------
function WB.ScanVendor()
  local n = ns.Game.MerchantCount()
  if n == 0 then return 0 end
  local npc = npcOf(call("UnitGUID", "npc"))
  local npcName = call("UnitName", "npc")
  local map, x, y = where()
  local book, count = db("vendorBook"), 0
  for i = 1, n do
    local link, price, qty, extended = ns.Game.MerchantItem(i)
    local id = link and ns.ItemIDFromLink(link)
    if id and price and price > 0 and not extended then
      local e = book[id]
      if not e then e = { v = {} } book[id] = e end
      e.p, e.q = price, qty or 1
      if npc then
        e.v[npc] = { npcName, map, x, y, time() }
        local k, oldK, oldT = 0, nil, math.huge
        for id2, v in pairs(e.v) do k = k + 1 if v[5] < oldT then oldK, oldT = id2, v[5] end end
        if k > MAX_VENDORS then e.v[oldK] = nil end
      end
      count = count + 1
    end
  end
  return count
end
ns:On("MERCHANT_SHOW", function() ns.After(0.3, WB.ScanVendor, "vendor book") end)

-- Unit price at a vendor, and the nearest-known vendor { name, map, x, y }.
function WB.VendorPrice(id)
  local e = id and ns.db.vendorBook and ns.db.vendorBook[id]
  if not e then return nil end
  local here = ns.Game.MapID()
  local best
  for _, v in pairs(e.v or {}) do
    if not best or (v[2] == here and best[2] ~= here) or (v[2] == best[2] and v[5] > best[5]) then best = v end
  end
  return math.floor(e.p / math.max(e.q or 1, 1) + 0.5), best
end

---------------------------------------------------------------------------
-- Trainers: what each skill costs, at which level
---------------------------------------------------------------------------
local CATEGORY = { available = true, unavailable = true, used = true, header = true }
-- GetTrainerServiceInfo gives (name, rank, category) on old clients and
-- (name, category, texture, level) on new ones: find the category by value.
function WB.TrainerService(i)
  local name, a2, a3 = call("GetTrainerServiceInfo", i)
  if not name then return nil end
  local category = (CATEGORY[a2] and a2) or (CATEGORY[a3] and a3) or nil
  local rank = (type(a2) == "string" and not CATEGORY[a2] and a2 ~= "") and a2 or nil
  return name, rank, category
end
function WB.ClassLine()
  local _, class = call("UnitClass", "player")
  return "class:" .. tostring(class or "?")
end
function WB.ScanTrainer()
  local n = call("GetNumTrainerServices") or 0
  local count = 0
  local profession = call("IsTradeskillTrainer")
  for i = 1, n do
    local name, rank, category = WB.TrainerService(i)
    local cost = call("GetTrainerServiceCost", i)
    local level = call("GetTrainerServiceLevelReq", i) or 0
    if name and category ~= "header" and cost then
      local line = profession and ("profession:" .. tostring(call("GetTrainerServiceSkillLine", i) or "?")) or WB.ClassLine()
      local book = db("trainerBook")
      book[line] = book[line] or {}
      book[line][name .. (rank and (" " .. rank) or "")] = { cost, level, time(), category == "used" or nil }
      count = count + 1
    end
  end
  return count
end

-- Class training between two levels (from < level <= to): copper, skills.
function WB.TrainingCost(from, to)
  local book = ns.db.trainerBook and ns.db.trainerBook[WB.ClassLine()]
  if not book then return 0, 0 end
  local sum, n = 0, 0
  for _, e in pairs(book) do
    if e[2] > from and e[2] <= to and not e[4] then sum, n = sum + e[1], n + 1 end
  end
  return sum, n
end

ns:On("TRAINER_SHOW", function()
  ns.After(0.3, function()
    if WB.ScanTrainer() == 0 then return end
    local lvl = call("UnitLevel", "player") or 1
    local cost, n = WB.TrainingCost(lvl, lvl + 5)
    if n > 0 and S().worldChat ~= false then
      ns.Print(string.format("Training in the next 5 levels: %d skills, about %s. Save it up.", n, ns.FormatMoney(cost, true)))
    end
  end, "trainer book")
end)
ns:On("PLAYER_LEVEL_UP", function(_, level)
  level = tonumber(ns.Safe(level))
  if not level then return end
  local cost, n = WB.TrainingCost(level - 1, level)
  if n > 0 and S().worldChat ~= false then
    ns.Print(string.format("New at your trainer: %d skill%s for %s.", n, n == 1 and "" or "s", ns.FormatMoney(cost, true)))
  end
end)

---------------------------------------------------------------------------
-- Mobs: what they drop, per looted kill
---------------------------------------------------------------------------
local counted = {} -- [guid] = { [itemID] = true }, this session
local countedN = 0
ns:Listen("LOOT_ITEM", function(entry)
  if not (entry and entry.guid and entry.itemID) or entry.src ~= "mob" then return end
  local npc = npcOf(entry.guid)
  if not npc then return end
  local book = db("mobBook")
  local m = book[npc]
  if not m then m = { k = 0, items = {} } book[npc] = m end
  local seen = counted[entry.guid]
  if not seen then
    seen = {}
    counted[entry.guid] = seen
    countedN = countedN + 1
    if countedN > 500 then counted, countedN = { [entry.guid] = seen }, 1 end
    m.k = m.k + 1
    m.name = m.name or WB.npcNames[entry.guid]
    m.zone, m.t = entry.zone, time()
    local r = ns.db.rareBook and ns.db.rareBook[npc]
    if r then
      r.kills = (r.kills or 0) + 1
      ns:Fire("ARCHIVE", "rare", "Killed " .. (r.name or "a rare"))
    end
  end
  if not seen[entry.itemID] then
    seen[entry.itemID] = true
    if m.items[entry.itemID] then
      m.items[entry.itemID] = m.items[entry.itemID] + 1
    else
      local k, minK, minV = 0, nil, math.huge
      for id, v in pairs(m.items) do k = k + 1 if v < minV then minK, minV = id, v end end
      if k >= MAX_MOB_ITEMS then m.items[minK] = nil end
      m.items[entry.itemID] = 1
    end
  end
end)
-- Names of mobs you looted, by GUID, from the target/mouseover you saw.
WB.npcNames = {}
local nNames = 0
local function noteName(unit)
  local guid = ns.Safe(call("UnitGUID", unit))
  local name = ns.Safe(call("UnitName", unit))
  if type(guid) ~= "string" or type(name) ~= "string" or WB.npcNames[guid] then return end
  if nNames >= 400 then WB.npcNames, nNames = {}, 0 end
  WB.npcNames[guid] = name
  nNames = nNames + 1
end

-- Top drops of a mob: { { itemID, chance 0..1 }, ... }, looted kills.
function WB.Drops(npc, max)
  local m = ns.db.mobBook and ns.db.mobBook[npc]
  if not m or m.k == 0 then return {}, 0 end
  local out = {}
  for id, n in pairs(m.items) do out[#out + 1] = { id, math.min(n / m.k, 1) } end
  table.sort(out, function(a, b) return a[2] > b[2] end)
  while #out > (max or 3) do table.remove(out) end
  return out, m.k
end

---------------------------------------------------------------------------
-- Flight paths: costs and how long each flight takes
---------------------------------------------------------------------------
local flight -- { from, to, t, up }
local function taxiNodes()
  local out, here = {}, nil
  for i = 1, call("NumTaxiNodes") or 0 do
    local name = call("TaxiNodeName", i)
    local kind = call("TaxiNodeGetType", i)
    if name then
      if kind == "CURRENT" then here = name end
      out[i] = { name = name, kind = kind, cost = call("TaxiNodeCost", i) }
    end
  end
  return out, here
end
ns:On("TAXIMAP_OPENED", function()
  local nodes, here = taxiNodes()
  if not here then return end
  local book = db("flightBook")
  book[here] = book[here] or {}
  for _, n in pairs(nodes) do
    if n.kind == "REACHABLE" then
      local e = book[here][n.name] or {}
      e.c = n.cost
      book[here][n.name] = e
    end
  end
end)
-- secs, cost of a flight you took before
function WB.Flight(from, to)
  local e = ns.db.flightBook and ns.db.flightBook[from] and ns.db.flightBook[from][to]
  if not e then return nil end
  return e.s, e.c
end
if TakeTaxiNode then
  ns.Hook("TakeTaxiNode", function(i)
    local nodes, here = taxiNodes()
    local to = nodes[i] and nodes[i].name
    if not (here and to) then return end
    flight = { from = here, to = to, t = GetTime() }
    local secs = WB.Flight(here, to)
    if secs and S().worldChat ~= false then
      ns.Print(string.format("Flight to %s: about %s.", to, ns.FormatDuration(secs)))
    end
  end)
end
function WB.TickFlight(onTaxi, now)
  if not flight then return end
  if onTaxi then flight.up = true return end
  if not flight.up then
    if now - flight.t > 20 then flight = nil end
    return
  end
  local secs = now - flight.t
  if secs > 10 and secs < 3600 then
    local book = db("flightBook")
    book[flight.from] = book[flight.from] or {}
    local e = book[flight.from][flight.to] or {}
    e.n = (e.n or 0) + 1
    e.s = e.s and math.floor((e.s * (e.n - 1) + secs) / e.n + 0.5) or math.floor(secs + 0.5)
    book[flight.from][flight.to] = e
    ns:Fire("ARCHIVE", "flight", "Flew from " .. flight.from .. " to " .. flight.to)
  end
  flight = nil
end

---------------------------------------------------------------------------
-- Rares: where and when you saw them, kills; an alert when one is near
---------------------------------------------------------------------------
local RARE = { rare = true, rareelite = true }
local alerted = {} -- npcID -> time of the last alert

local function rareSeen(npc, name, map, x, y, key)
  local book = db("rareBook")
  local r = book[npc]
  if not r then r = { seen = {}, kills = 0 } book[npc] = r end
  r.name = name or r.name
  local last = r.seen[#r.seen]
  -- The same sighting (within 10 minutes) is kept once.
  if not (last and time() - last[1] < 600) then
    r.seen[#r.seen + 1] = { time(), map, x, y, WB.Layer() }
    cap(r.seen, MAX_SEEN)
  end
  if key and not (alerted[npc] and time() - alerted[npc] < 300) then
    alerted[npc] = time()
    if S().rareAlert ~= false and not ns.simulating then
      ns.Toast(nil, "Rare nearby", (name or "A rare") .. ((x and y) and string.format("  (%.1f, %.1f)", x * 100, y * 100) or ""), "alert")
      if S().rareArrow and ns.Arrow and map and x then ns.Arrow.Set(map, x, y, "Rare: " .. (name or "?"), { source = "rare", radius = 20 }) end
    end
    ns:Fire("ARCHIVE", "rare", "Saw " .. (name or "a rare"))
  end
  return r
end
WB.RareSeen = rareSeen

local function checkUnit(unit)
  noteName(unit)
  seeUnit(unit)
  local class = ns.Safe(call("UnitClassification", unit))
  if not RARE[class] then return end
  -- Rare elites are ordinary pulls in dungeons and raids: no notes there.
  if call("IsInInstance") then return end
  if ns.UnitYes(UnitIsDead, unit) then return end
  local guid = ns.Safe(call("UnitGUID", unit))
  local npc = npcOf(guid)
  if not npc then return end
  local map, x, y = where()
  rareSeen(npc, ns.Safe(call("UnitName", unit)), map, x, y, guid)
end
ns:On("PLAYER_TARGET_CHANGED", function() checkUnit("target") end)
ns:On("UPDATE_MOUSEOVER_UNIT", function() checkUnit("mouseover") end)
ns:On("NAME_PLATE_UNIT_ADDED", function(_, unit) if type(unit) == "string" then checkUnit(unit) end end)

-- Vignettes (the minimap's rare and treasure markers).
function WB.ScanVignettes()
  local VI = C_VignetteInfo
  if not (VI and VI.GetVignettes) then return end
  local ok, list = pcall(VI.GetVignettes)
  if not (ok and type(list) == "table") then return end
  local map = ns.Game.MapID()
  for _, vg in ipairs(list) do
    local okI, info = pcall(VI.GetVignetteInfo, vg)
    if okI and type(info) == "table" and not ns.IsSecret(info.name) then
      local npc = npcOf(info.objectGUID)
      local atlas = type(info.atlasName) == "string" and info.atlasName:lower() or ""
      if npc and (atlas:find("rare") or atlas:find("elite") or atlas == "") then
        local x, y
        if map and VI.GetVignettePosition then
          local okP, pos = pcall(VI.GetVignettePosition, vg, map)
          if okP and pos and pos.GetXY then x, y = pos:GetXY() end
        end
        rareSeen(npc, info.name, map, x, y, vg)
      end
    end
  end
end
ns:On("VIGNETTES_UPDATED", function() WB.ScanVignettes() end)
ns:On("VIGNETTE_MINIMAP_UPDATED", function() WB.ScanVignettes() end)

---------------------------------------------------------------------------
-- Fishing: catches per zone, pools against open water, catches per hour
---------------------------------------------------------------------------
local fishLast = {} -- zone -> GetTime() of the last catch
ns:Listen("NODE_GATHERED", function(info)
  if not (info and info.kind == "Fishing" and info.zone) then return end
  local f = db("fishBook")[info.zone]
  if not f then f = { n = 0, pool = 0, open = 0, secs = 0, items = {} } ns.db.fishBook[info.zone] = f end
  f.n = f.n + 1
  if info.name and info.name ~= "Fishing spot" then f.pool = f.pool + 1 else f.open = f.open + 1 end
  local now = GetTime()
  local last = fishLast[info.zone]
  -- Time between catches counts as fishing time when it is under two minutes.
  if last and now - last < 120 then f.secs = f.secs + (now - last) end
  fishLast[info.zone] = now
  f.t = time()
end)
ns:Listen("LOOT_ITEM", function(entry, c)
  if not (c and c.kind == "Fishing" and entry and entry.itemID and c.zone) then return end
  local f = ns.db.fishBook and ns.db.fishBook[c.zone]
  if f then f.items[entry.itemID] = (f.items[entry.itemID] or 0) + (entry.qty or 1) end
end)
-- catches per hour in a zone (nil until 10 catches)
function WB.FishRate(zone)
  local f = ns.db.fishBook and ns.db.fishBook[zone]
  if not (f and f.n >= 10 and f.secs > 60) then return nil end
  return f.n * 3600 / f.secs
end

---------------------------------------------------------------------------
-- Node respawns (rough: layers make this unreliable). For each node spot,
-- the times it was gathered and on which layer; the gaps between two
-- gathers of the same spot on the same layer within an hour are samples.
-- The "probably back" time is a low quantile of the samples, shown only
-- once there are MIN_GAPS of them.
---------------------------------------------------------------------------
ns:Listen("NODE_GATHERED", function(info)
  if not (info and info.mapID and info.x and info.name) or info.kind == "Fishing" then return end
  local list = ns.db.nodes and ns.db.nodes[info.mapID]
  if not list then return end
  local node
  for _, n in ipairs(list) do
    if n.name == info.name and math.abs(n.x - info.x) < 0.012 and math.abs(n.y - info.y) < 0.012 then node = n break end
  end
  if not node then return end
  local now, l = time(), WB.Layer()
  local prev = node.seenAt
  if prev and prev[2] and l == prev[2] then
    local gap = now - prev[1]
    if gap > 30 and gap < 3600 then
      local gaps = db("respawn")[info.name] or {}
      gaps[#gaps + 1] = gap
      cap(gaps, MAX_GAPS)
      ns.db.respawn[info.name] = gaps
    end
  end
  node.seenAt = { now, l }
end)

-- Seconds after which this kind of node is probably back, or nil.
function WB.Respawn(name)
  local gaps = ns.db.respawn and ns.db.respawn[name]
  if not gaps or #gaps < MIN_GAPS then return nil end
  local s = {}
  for i, g in ipairs(gaps) do s[i] = g end
  table.sort(s)
  return s[math.max(1, math.floor(#s * 0.25 + 0.5))]
end
-- A line for a node's map tooltip, or nil.
function WB.NodeLine(n)
  if not (n and n.seenAt) then return nil end
  local back = WB.Respawn(n.name)
  if not back then return nil end
  local ago = time() - n.seenAt[1]
  local sameLayer = n.seenAt[2] and n.seenAt[2] == WB.Layer()
  if ago >= back then
    return "Probably back by now (rough guess" .. (sameLayer and ")" or ", maybe another layer)"), 0.5, 0.9, 0.5
  end
  return string.format("Gathered %s ago, usually back after about %s (rough guess)", ns.FormatDuration(ago), ns.FormatDuration(back)), 0.9, 0.8, 0.5
end

---------------------------------------------------------------------------
-- Tooltips
---------------------------------------------------------------------------
ns.OnItemTooltip(function(tt, id)
  if S().worldTips == false then return end
  if MerchantFrame and MerchantFrame:IsShown() then return end
  local price, v = WB.VendorPrice(id)
  if price then
    local at = v and v[1] and (" (" .. v[1] .. (v[2] and ns.Game.MapName(v[2]) and (", " .. ns.Game.MapName(v[2])) or "") .. ")") or ""
    tt:AddDoubleLine("Vendor sells it" .. at, ns.FormatMoney(price, true), 0.7, 0.7, 0.7, 1, 1, 1)
  end
end)

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, ns.Guard(function(tt, data)
    if tt ~= GameTooltip or S().worldTips == false then return end
    local guid = ns.Safe(type(data) == "table" and data.guid or nil) or ns.Safe(call("UnitGUID", "mouseover"))
    local npc = npcOf(guid)
    if not npc then return end
    local drops, kills = WB.Drops(npc, 3)
    if kills >= 3 and #drops > 0 then
      local parts = {}
      for _, d in ipairs(drops) do
        local name = ns.GetItemInfo(d[1]) or ns.db.itemNamesById[d[1]] or ("item " .. d[1])
        parts[#parts + 1] = name .. " " .. math.floor(d[2] * 100 + 0.5) .. "%"
      end
      tt:AddLine("Drops (" .. kills .. " looted): " .. table.concat(parts, ", "), 0.7, 0.7, 0.7, true)
    end
    local r = ns.db.rareBook and ns.db.rareBook[npc]
    if r and #r.seen > 0 then
      tt:AddLine(string.format("Rare: seen %d time%s, killed %d", #r.seen, #r.seen == 1 and "" or "s", r.kills or 0), 1, 0.6, 0.9)
    end
  end, "unit tooltip"))
end

---------------------------------------------------------------------------
-- Ticking and checks
---------------------------------------------------------------------------
ns:Listen("READY", function()
  ns.Ticker(1, function() WB.TickFlight(ns.UnitYes(UnitOnTaxi, "player"), GetTime()) end, nil, "flight timer")
  if ns.Sim and not WB.simAdded then
    WB.simAdded = true
    ns.Sim.Add("mobbook", "Mob drops count once per looted kill", { "db.mobBook", "db.itemOrigin" }, function()
      -- New corpses each run: a corpse counts only once per login.
      WB.simRun = (WB.simRun or 0) + 1
      local g1, g2 = "Creature-0-1-0-77-99901-000001" .. WB.simRun, "Creature-0-1-0-77-99901-000002" .. WB.simRun
      local link = "|cffffffff|Hitem:2589::::::::1:::::::|h[Linen Cloth]|h|r"
      ns.Loot.Record(link, 2, "mob", g1)
      ns.Loot.Record(link, 1, "mob", g2)
      local m = ns.db.mobBook[99901]
      if not (m and m.k == 2 and m.items[2589] == 2) then return false, "kills or drops not counted" end
      return true
    end)
    ns.Sim.Add("respawn", "Node respawn hint needs enough samples", {}, function()
      if WB.Respawn("Sim node that does not exist") ~= nil then return false, "hint without samples" end
      return true
    end)
  end
end)
