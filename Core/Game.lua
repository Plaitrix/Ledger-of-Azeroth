-- One layer between Ledger and the game (ns.Game). New code asks the game
-- for names, realms, bags, items, quests, maps, waypoints and speech through
-- here, so the Retail port (3.0) fills in only this file. Every call is
-- guarded: a function the client lacks gives nil instead of an error, and
-- secret values come back as nil.
--
-- tests/compat_check.lua fails when a file calls these game functions
-- directly more often than it did when this layer was made
-- (tests/compat_baseline.txt), so old code moves over bit by bit and new
-- code starts here.
local _, ns = ...
local G = {}
ns.Game = G

local function call(t, name, ...)
  local fn = t and t[name]
  if not fn then return nil end
  local res = { pcall(fn, ...) }
  if not res[1] then return nil end
  for i = 2, #res do if ns.IsSecret(res[i]) then res[i] = nil end end
  return unpack(res, 2, table.maxn(res))
end
G.Call = call

---------------------------------------------------------------------------
-- Names and realms. Forever: "First Last" names and rulesets, no realms.
---------------------------------------------------------------------------
function G.PlayerName() return (call(_G, "UnitName", "player")) end
function G.Realm()
  if ns.isForever then return nil end
  return (call(_G, "GetRealmName"))
end
-- name-realm, as Ledger keys characters.
function G.CharKey() return ns.charKey end

---------------------------------------------------------------------------
-- Bags
---------------------------------------------------------------------------
local CC = C_Container
function G.BagSlots(bag)
  if CC then return call(CC, "GetContainerNumSlots", bag) or 0 end
  return call(_G, "GetContainerNumSlots", bag) or 0
end
function G.BagFree(bag)
  if CC then return call(CC, "GetContainerNumFreeSlots", bag) end
  return call(_G, "GetContainerNumFreeSlots", bag)
end
-- Free slots in your bags together (nil when the client does not say).
function G.FreeSlots()
  local n, any = 0, false
  for bag = 0, 4 do
    local f = G.BagFree(bag)
    if type(f) == "number" then n, any = n + f, true end
  end
  return any and n or nil
end
-- { link, count, id, quality, locked, bound } or nil.
function G.BagItem(bag, slot)
  if CC and CC.GetContainerItemInfo then
    local info = call(CC, "GetContainerItemInfo", bag, slot)
    if type(info) ~= "table" then return nil end
    return { link = info.hyperlink, count = info.stackCount, id = info.itemID, quality = info.quality,
      locked = info.isLocked, bound = info.isBound }
  end
  local _, count, locked, quality, _, _, link, _, _, id = call(_G, "GetContainerItemInfo", bag, slot)
  if not link then return nil end
  return { link = link, count = count, id = id, quality = quality, locked = locked }
end

-- Right-click a bag item (sells it at a vendor). Returns true when called.
function G.UseBagItem(bag, slot)
  if CC and CC.UseContainerItem then return pcall(CC.UseContainerItem, bag, slot) end
  local use = _G["UseContainerItem"]
  return use and pcall(use, bag, slot) or false
end

---------------------------------------------------------------------------
-- Merchants
---------------------------------------------------------------------------
function G.MerchantCount() return call(_G, "GetMerchantNumItems") or 0 end
-- link, price (for the stack), stack size, has another currency
function G.MerchantItem(i)
  local link = call(_G, "GetMerchantItemLink", i)
  if type(link) ~= "string" then return nil end
  local MF = _G["C_MerchantFrame"]
  if MF and MF.GetItemInfo then
    local r = call(MF, "GetItemInfo", i)
    if type(r) == "table" then return link, ns.Safe(r.price), ns.Safe(r.stackCount) or 1, r.hasExtendedCost and true or false end
  end
  local name, _, price, qty, _, _, _, extended = call(_G, "GetMerchantItemInfo", i)
  if not name then return nil end
  return link, price, qty or 1, extended and true or false
end

-- The vendor you are talking to, or "a vendor" when the game hides the name.
function G.MerchantName()
  local npc = call(_G, "UnitName", "npc")
  return type(npc) == "string" and npc or "a vendor"
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
local CI = C_Item
function G.ItemInfo(item)
  if CI and CI.GetItemInfo then return call(CI, "GetItemInfo", item) end
  return call(_G, "GetItemInfo", item)
end
function G.ItemIcon(id)
  if CI and CI.GetItemIconByID then return call(CI, "GetItemIconByID", id) end
  return select(10, G.ItemInfo(id))
end
function G.IsEquipped(id)
  if CI and CI.IsEquippedItem then return call(CI, "IsEquippedItem", id) and true or false end
  return call(_G, "IsEquippedItem", id) and true or false
end
function G.ItemCount(id, bank)
  if CI and CI.GetItemCount then return call(CI, "GetItemCount", id, bank) or 0 end
  return call(_G, "GetItemCount", id, bank) or 0
end
function G.ItemInstant(item)
  if CI and CI.GetItemInfoInstant then return call(CI, "GetItemInfoInstant", item) end
  return call(_G, "GetItemInfoInstant", item)
end

---------------------------------------------------------------------------
-- Quests
---------------------------------------------------------------------------
local CQ = C_QuestLog
function G.QuestTitle(id) return call(CQ, "GetTitleForQuestID", id) end
function G.QuestDone(id)
  if CQ and CQ.IsQuestFlaggedCompleted then return call(CQ, "IsQuestFlaggedCompleted", id) == true end
  return false
end
function G.QuestLogCount() return call(CQ, "GetNumQuestLogEntries") or 0 end
function G.QuestLogEntry(i) return call(CQ, "GetInfo", i) end
function G.QuestObjectives(id) return call(CQ, "GetQuestObjectives", id) end

---------------------------------------------------------------------------
-- Skills: { [name] = { rank, max, id } } for every skill line you have
-- (professions, weapon skills, languages). Empty when the client lacks it.
---------------------------------------------------------------------------
function G.Skills()
  local SI = _G["C_SkillInfo"]
  local out = {}
  local n = call(SI, "GetNumSkillLines") or 0
  for i = 1, (type(n) == "number" and n or 0) do
    local info = call(SI, "GetSkillLineInfo", i)
    if type(info) == "table" and not info.isHeader then
      local name, rank = ns.Safe(info.name), ns.Safe(info.rank)
      if type(name) == "string" and type(rank) == "number" then
        out[name] = { rank = rank, max = ns.Safe(info.maxRank), id = ns.Safe(info.skillID) }
      end
    end
  end
  return out
end
-- The name of a skill line by its id (186 = Mining), in your language.
function G.SkillName(id)
  local info = call(_G["C_SkillInfo"], "GetSkillLineInfoByID", id)
  local name = type(info) == "table" and ns.Safe(info.name) or nil
  return type(name) == "string" and name ~= "" and name or nil
end

---------------------------------------------------------------------------
-- Maps and the game's own waypoint arrow
---------------------------------------------------------------------------
local CM = C_Map
function G.MapID() return call(CM, "GetBestMapForUnit", "player") end
function G.MapName(id)
  local info = id and call(CM, "GetMapInfo", id)
  return type(info) == "table" and info.name or nil
end
-- mapID, x, y (0-1), from the existing Compat helper.
function G.Position() return ns.GetPlayerMapPosition() end

-- Where you are on a given map (a zone, or the continent it is on): x, y
-- from 0 to 1, or nil when you are not on it.
function G.PositionOn(id)
  local pos = id and call(CM, "GetPlayerMapPosition", id, "player")
  if type(pos) ~= "table" or not pos.GetXY then return nil end
  local ok, x, y = pcall(pos.GetXY, pos)
  if not ok or ns.IsSecret(x) or ns.IsSecret(y) or type(x) ~= "number" or type(y) ~= "number" then return nil end
  if x <= 0 and y <= 0 then return nil end
  return x, y
end
-- A map's details: { mapID, name, mapType, parentMapID }. mapType: 0 cosmic,
-- 1 world, 2 continent, 3 zone, 4 dungeon, 5 micro, 6 orphan.
function G.MapInfo(id)
  local info = id and call(CM, "GetMapInfo", id)
  return type(info) == "table" and info or nil
end
-- The map under a spot of another map (the zone you point at on a continent).
function G.MapAt(id, x, y)
  local info = id and call(CM, "GetMapInfoAtPosition", id, x, y)
  return type(info) == "table" and info or nil
end
function G.MapChildren(id, mapType, all)
  local list = id and call(CM, "GetMapChildrenInfo", id, mapType, all)
  return type(list) == "table" and list or {}
end
-- The picture of a map: its size in map pixels, the size of one tile and
-- the tile files, row by row. nil when the game has no art for the map.
function G.MapArt(id)
  local layers = id and call(CM, "GetMapArtLayers", id)
  local layer = type(layers) == "table" and layers[1]
  if type(layer) ~= "table" or not (layer.layerWidth and layer.tileWidth) then return nil end
  local tiles = call(CM, "GetMapArtLayerTextures", id, 1)
  if type(tiles) ~= "table" or #tiles == 0 then return nil end
  local tw, th = layer.tileWidth, layer.tileHeight or layer.tileWidth
  if tw <= 0 or th <= 0 or layer.layerWidth <= 0 or (layer.layerHeight or 0) <= 0 then return nil end
  return { w = layer.layerWidth, h = layer.layerHeight, tw = tw, th = th, tiles = tiles,
    cols = math.ceil(layer.layerWidth / tw), rows = math.ceil(layer.layerHeight / th) }
end
-- The parts of a map this character has explored, drawn over the picture:
-- { { w, h, x, y, files = {} }, ... } in map pixels.
function G.MapExplored(id)
  local E = _G["C_MapExplorationInfo"]
  local list = id and call(E, "GetExploredMapTextures", id)
  local out = {}
  for _, e in ipairs(type(list) == "table" and list or {}) do
    if type(e) == "table" and type(e.fileDataIDs) == "table" and (e.textureWidth or 0) > 0 and (e.textureHeight or 0) > 0 then
      out[#out + 1] = { w = e.textureWidth, h = e.textureHeight, x = e.offsetX or 0, y = e.offsetY or 0, files = e.fileDataIDs }
    end
  end
  return out
end
-- Flight points on a map: { { name, x, y, known }, ... }.
function G.TaxiNodes(id)
  local T = _G["C_TaxiMap"]
  local list = id and call(T, "GetTaxiNodesForMap", id)
  local out = {}
  for _, n in ipairs(type(list) == "table" and list or {}) do
    local x, y
    if type(n) == "table" and type(n.position) == "table" then
      if n.position.GetXY then
        local ok, px, py = pcall(n.position.GetXY, n.position)
        if ok then x, y = px, py end
      else
        x, y = n.position.x, n.position.y
      end
    end
    if type(x) == "number" and type(y) == "number" and type(n.name) == "string" then
      out[#out + 1] = { name = n.name, x = x, y = y, known = not n.isUndiscovered }
    end
  end
  return out
end

function G.CanWaypoint(mapID)
  if not (CM and CM.SetUserWaypoint) then return false end
  if CM.CanSetUserWaypointOnMap then return call(CM, "CanSetUserWaypointOnMap", mapID) == true end
  return true
end
-- x, y from 0 to 1. Returns true when the arrow was set.
function G.SetWaypoint(mapID, x, y)
  if not (mapID and x and y and G.CanWaypoint(mapID)) then return false end
  local point = UiMapPoint and UiMapPoint.CreateFromCoordinates and UiMapPoint.CreateFromCoordinates(mapID, x, y)
  if not point then return false end
  local ok = pcall(CM.SetUserWaypoint, point)
  if ok and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
  return ok
end
function G.ClearWaypoint() if CM and CM.ClearUserWaypoint then pcall(CM.ClearUserWaypoint) end end
-- Which way you face, in radians counterclockwise from north; nil where the
-- game does not say (instances, a secret value).
function G.Facing()
  local f = call(_G, "GetPlayerFacing")
  return type(f) == "number" and f or nil
end

---------------------------------------------------------------------------
-- Speech (text to speech)
---------------------------------------------------------------------------
function G.Speak(text) return ns.Sound and ns.Sound.Say(text) or false end
