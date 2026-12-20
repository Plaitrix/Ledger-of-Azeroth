-- Gathering: where ore veins, herbs, chests and fishing pools are, and what
-- skinning gives per creature type and zone.
--
-- A gathering cast is tracked from UNIT_SPELLCAST_SENT to UNIT_SPELLCAST_SUCCEEDED
-- by its cast GUID (approach adapted from GatherLite, MIT). The loot window that
-- opens right after a successful cast is that node's loot. The node type comes
-- from the loot source's GameObject ID (Data/Nodes.lua) when known.
local _, ns = ...
local time, date = ns.Time, ns.Date
local G = {}
ns.Gathering = G

local HBD = LibStub and LibStub("HereBeDragons-2.0", true)

-- Base gathering spells. Higher ranks share the localized name, so we match
-- on name too. 2575 (Mining) and 2366 (Herb Gathering) are confirmed for Forever.
local BASE_SPELLS = { [2575] = "Mining", [2366] = "Herbalism", [8613] = "Skinning", [7620] = "Fishing" }
local nameToKind

local function spellKind(spellID)
  if BASE_SPELLS[spellID] then return BASE_SPELLS[spellID] end
  if not nameToKind then
    nameToKind = {}
    for id, kind in pairs(BASE_SPELLS) do
      local n = ns.GetSpellName(id)
      if n then nameToKind[n] = kind end
    end
  end
  local name = ns.GetSpellName(spellID)
  return name and nameToKind[name]
end

local function playerPosition()
  if HBD then
    local x, y, mapID = HBD:GetPlayerZonePosition()
    if x and y and mapID then return mapID, x, y end
  end
  return ns.GetPlayerMapPosition()
end
G.PlayerPosition = playerPosition

-- Creature cache from mouseover/target, so a skinned corpse can be named and
-- typed (Beast, Dragonkin, ...) from its GUID.
local creatures = {}
local function cacheUnit(unit)
  local guid = ns.Safe(UnitGUID(unit))
  if not guid or ns.UnitYes(UnitIsPlayer, unit) then return end
  local unitType, npcID = ns.ParseGUID(guid)
  if unitType ~= "Creature" or not npcID then return end
  local name = ns.Safe(UnitName(unit))
  local ctype = ns.Safe(UnitCreatureType(unit))
  if name then creatures[npcID] = { name = name, type = ctype or "Unknown" } end
end
ns:On("UPDATE_MOUSEOVER_UNIT", function() cacheUnit("mouseover") end)
ns:On("PLAYER_TARGET_CHANGED", function() cacheUnit("target") end)

local cast   -- gathering cast in progress or just finished

ns:On("UNIT_SPELLCAST_SENT", function(_, unit, target, castGUID, spellID)
  if unit ~= "player" then return end
  target, castGUID, spellID = ns.Safe(target), ns.Safe(castGUID), ns.Safe(spellID)
  cast = nil
  if not spellID or not castGUID then return end
  local kind = spellKind(spellID)
  if not kind or kind == "Fishing" then return end
  local mapID, x, y = playerPosition()
  cast = {
    kind = kind, target = target, castGUID = castGUID, spellID = spellID,
    time = GetTime(), mapID = mapID, x = x, y = y, zone = (ns.GetZoneName()),
  }
end)

ns:On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, castGUID)
  if unit ~= "player" or not cast then return end
  if ns.Safe(castGUID) == cast.castGUID then cast.ended = GetTime() end
end)

local function castStopped(_, unit, castGUID)
  if unit == "player" and cast and ns.Safe(castGUID) == cast.castGUID then cast = nil end
end
ns:On("UNIT_SPELLCAST_FAILED", castStopped)
ns:On("UNIT_SPELLCAST_INTERRUPTED", castStopped)

-- Called by the loot module when a loot window opens. `slots` lets us read
-- the loot source GUID (a GameObject for nodes, a Creature for skinning).
function G.ClaimLoot(slots)
  local c = cast
  cast = nil
  local guid
  for _, p in pairs(slots or {}) do guid = guid or p.guid end
  local unitType, objectID = ns.ParseGUID(guid)
  local known = unitType == "GameObject" and objectID and ns.NodeDB[objectID]

  if c and c.ended and GetTime() - c.ended < 2 then
    c.objectID = known and objectID or nil
    if known then c.kind, c.nodeName = known[1], known[2] end
    c.onOpen = G.OnNodeLooted
    return c
  end
  -- Chests and fishing pools: no gathering cast of ours, but a known object.
  if known and (known[1] == "Container" or known[1] == "Fishing") then
    local mapID, x, y = playerPosition()
    return { kind = known[1], objectID = objectID, nodeName = known[2], target = known[2],
      mapID = mapID, x = x, y = y, zone = (ns.GetZoneName()), onOpen = G.OnNodeLooted }
  end
end

local NODE_RADIUS = 0.012 -- ~1% of the map: same spawn point

local function addNode(c)
  if not (c.mapID and c.x and c.y) or IsInInstance() then return end
  local name = c.target or c.nodeName or c.kind
  local list = ns.db.nodes[c.mapID]
  if not list then list = {} ns.db.nodes[c.mapID] = list end
  for _, n in ipairs(list) do
    if n.name == name and math.abs(n.x - c.x) < NODE_RADIUS and math.abs(n.y - c.y) < NODE_RADIUS then
      n.count = n.count + 1
      n.last = time()
      n.objectID = n.objectID or c.objectID
      c.node = n
      return
    end
  end
  local n = { name = name, kind = c.kind, x = c.x, y = c.y, count = 1, last = time(), objectID = c.objectID }
  list[#list + 1] = n
  c.node = n
  ns:Fire("NODE_ADDED", c.mapID, n)
end

function G.OnNodeLooted(c, slots)
  if c.kind == "Skinning" then
    local guid
    for _, p in pairs(slots) do guid = guid or p.guid end
    local _, npcID = ns.ParseGUID(guid)
    local info = npcID and creatures[npcID]
    c.creatureName = (info and info.name) or c.target or "Unknown"
    c.creatureType = (info and info.type) or "Unknown"
    local zone = ns.db.skinning[c.zone] or {}
    ns.db.skinning[c.zone] = zone
    local byType = zone[c.creatureType] or {}
    zone[c.creatureType] = byType
    local rec = byType[c.creatureName] or { count = 0, items = {} }
    byType[c.creatureName] = rec
    rec.count = rec.count + 1
    c.record = rec
    ns:Fire("NODE_GATHERED", { kind = c.kind, name = c.creatureName, zone = c.zone })
  else
    addNode(c)
    -- What one gather of this node type gives on average (Gathering tab,
    -- pin tooltips): count the gathers here, the items as they are looted.
    local name = c.target or c.nodeName or c.kind
    if name then
      ns.db.nodeYield = ns.db.nodeYield or {}
      local y = ns.db.nodeYield[name]
      if not y then y = { kind = c.kind, n = 0, items = {} } ns.db.nodeYield[name] = y end
      y.n = y.n + 1
      c.yield = y
    end
    ns:Fire("NODE_GATHERED", { kind = c.kind, name = name, mapID = c.mapID, x = c.x, y = c.y, zone = c.zone })
  end
end

-- Fishing without a known pool: remember where the player fished.
function G.FishingContext()
  local mapID, x, y = playerPosition()
  return { kind = "Fishing", target = "Fishing spot", mapID = mapID, x = x, y = y,
    zone = (ns.GetZoneName()), onOpen = G.OnNodeLooted }
end

ns:Listen("LOOT_ITEM", function(entry, c)
  if not c then return end
  if c.record then
    local items = c.record.items
    local it = items[entry.itemID]
    if it then it.qty = it.qty + entry.qty else items[entry.itemID] = { link = entry.link, qty = entry.qty } end
  end
  if c.yield and entry.itemID then c.yield.items[entry.itemID] = (c.yield.items[entry.itemID] or 0) + entry.qty end
  -- The first item from a node becomes its map icon.
  if c.node and not c.node.itemID and entry.itemID then
    c.node.itemID = entry.itemID
    if c.objectID and not ns.db.objectItems[c.objectID] then ns.db.objectItems[c.objectID] = entry.itemID end
    ns:Fire("NODE_ADDED")
  end
end)

-- Nodes to show for one map: your own, plus known spawns from SeedNodes that
-- are not already covered by one of yours. Built lazily and cached per map.
local mapCache = {}
ns:Listen("NODE_ADDED", function(mapID) if mapID then mapCache[mapID] = nil else wipe(mapCache) end end)
function G.ClearMapCache() wipe(mapCache) end

function G.NodesForMap(mapID)
  if not mapID then return {} end
  local cached = mapCache[mapID]
  if cached then return cached end
  local own = ns.db.nodes[mapID] or {}
  local out = {}
  for _, n in ipairs(own) do out[#out + 1] = n end
  if ns.db.settings.seedNodes and ns.SeedNodes then
    for objectID, maps in pairs(ns.SeedNodes) do
      local coords = maps[mapID]
      local info = coords and ns.NodeDB[objectID]
      if info then
        for i = 1, #coords - 1, 2 do
          local x, y = coords[i], coords[i + 1]
          local covered = false
          for _, n in ipairs(own) do
            if n.kind == info[1] and math.abs(n.x - x) < NODE_RADIUS and math.abs(n.y - y) < NODE_RADIUS then
              covered = true
              break
            end
          end
          if not covered then
            out[#out + 1] = { name = info[2], kind = info[1], x = x, y = y, count = 0, objectID = objectID, seed = true }
          end
        end
      end
    end
  end
  mapCache[mapID] = out
  return out
end

function G.NodeCounts()
  local out = {}
  for mapID, list in pairs(ns.db.nodes) do
    local info = C_Map.GetMapInfo(mapID)
    local zone = info and info.name or tostring(mapID)
    for _, n in ipairs(list) do
      local key = zone .. "\001" .. n.name
      local row = out[key] or { zone = zone, name = n.name, kind = n.kind, spots = 0, visits = 0 }
      out[key] = row
      row.spots = row.spots + 1
      row.visits = row.visits + n.count
    end
  end
  local arr = {}
  for _, r in pairs(out) do arr[#arr + 1] = r end
  table.sort(arr, function(a, b) if a.zone ~= b.zone then return a.zone < b.zone end return a.visits > b.visits end)
  return arr
end

-- Value per gather by node type, at today's prices: { name, kind, n, value }
-- (value = average per gather), most valuable first.
function G.Yields()
  local out = {}
  for name, y in pairs(ns.db.nodeYield or {}) do
    if y.n > 0 then
      local total = 0
      for id, q in pairs(y.items) do total = total + (ns.Prices.Value(ns.Prices.LinkFor(id), q)) end
      out[#out + 1] = { name = name, kind = y.kind, n = y.n, value = total / y.n, items = y.items }
    end
  end
  table.sort(out, function(a, b) return a.value > b.value end)
  return out
end

function G.Yield(name)
  local y = name and ns.db.nodeYield and ns.db.nodeYield[name]
  if not (y and y.n > 0) then return nil end
  local total = 0
  for id, q in pairs(y.items) do total = total + (ns.Prices.Value(ns.Prices.LinkFor(id), q)) end
  return total / y.n, y.n
end
