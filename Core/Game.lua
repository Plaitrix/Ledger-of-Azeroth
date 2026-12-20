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
