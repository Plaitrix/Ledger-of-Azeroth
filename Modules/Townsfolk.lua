-- Townsfolk: where the vendors, trainers and other useful people of a town
-- are. Ledger ships no list of them (nobody else's data goes in here), it
-- learns them as you play, from the game itself:
--   talk   you opened a vendor, trainer, bank ... : you stand next to them
--   near   you pointed at or targeted one close by, and the line under the
--          name says what they do ("Mining Trainer"); English clients only
--   guard  you asked a guard for the way: the game marks the exact spot
--
--   db.townBook[key] = { n = name, m = map, x, y, t, q = 1 near | 2 guard | 3 talk,
--                        r = { vendor = true, ... }, s = line under the name }
--   key: the npc's id, or "poi:map:name" and "mail:map:x:y" for spots.
local _, ns = ...
local time = ns.Time
local TF = {}
ns.Townsfolk = TF

local MAX = 1500
local NEAR, GUARD, TALK = 1, 2, 3

local function book()
  ns.db.townBook = ns.db.townBook or {}
  return ns.db.townBook
end
local function call(name, ...) return ns.Game.Call(_G, name, ...) end
local function npcOf(unit)
  local kind, id = ns.ParseGUID(call("UnitGUID", unit))
  if kind == "Creature" then return id end
end

-- What a line under a name (or a guard's marker) says about the job. The
-- first match counts, so "Trainer" wins over the trade in front of it.
TF.JOBS = {
  { "trainer", "trainer" }, { "innkeeper", "inn" }, { "guild bank", "bank" }, { "banker", "bank" }, { "auction", "auction" },
  { "stable", "stable" }, { "mailbox", "mail" }, { "vendor", "vendor" }, { "merchant", "vendor" }, { "suppl", "vendor" },
  { "goods", "vendor" }, { "reagents", "vendor" }, { "armorer", "vendor" }, { "weaponsmith", "vendor" }, { "bowyer", "vendor" },
  { "fletcher", "vendor" }, { "gunsmith", "vendor" }, { "baker", "vendor" }, { "butcher", "vendor" }, { "barkeep", "vendor" },
  { "bartender", "vendor" }, { "fruit", "vendor" }, { "quartermaster", "vendor" },
}
local SPOTS = { { "%f[%a]bank%f[%A]", "bank" }, { "%f[%a]inn%f[%A]", "inn" }, { "tavern", "inn" } }
function TF.Job(text, spot)
  if type(text) ~= "string" then return nil end
  text = text:lower()
  for _, j in ipairs(TF.JOBS) do if text:find(j[1], 1, true) then return j[2] end end
  if spot then for _, j in ipairs(SPOTS) do if text:find(j[1]) then return j[2] end end end
end

-- Keep the newest MAX.
local function trim()
  local b, list = book(), {}
  for k, e in pairs(b) do list[#list + 1] = { k, e.t or 0 } end
  if #list <= MAX then return end
  table.sort(list, function(a, c) return a[2] > c[2] end)
  for i = MAX + 1, #list do b[list[i][1]] = nil end
end
TF.Trim = trim

-- Remember one. A better kind of sighting (talk over guard over near) sets
-- the spot; a worse one only adds what they do.
function TF.Learn(key, name, role, q, map, x, y, sub)
  if not (key and role and map and x and y) then return nil end
  local b = book()
  local e = b[key]
  if not e then e = { q = 0, r = {} } b[key] = e end
  -- "place" only means that nobody said what is there.
  if role ~= "place" then e.r.place = nil e.r[role] = true
  elseif not next(e.r) then e.r.place = true end
  if type(name) == "string" and name ~= "" then e.n = name end
  if type(sub) == "string" and sub ~= "" then e.s = sub end
  if q >= e.q then e.m, e.x, e.y, e.q = map, x, y, q end
  e.t = time()
  return e
end

-- The line under an NPC's name, from its tooltip.
function TF.Subtitle(unit)
  local data = ns.Game.Call(_G["C_TooltipInfo"], "GetUnit", unit)
  local line = type(data) == "table" and type(data.lines) == "table" and data.lines[2]
  local text = type(line) == "table" and ns.Safe(line.leftText) or nil
  if type(text) ~= "string" then return nil end
  return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^<(.*)>$", "%1"))
end

-- You opened someone's window.
function TF.Talk(role)
  local npc = npcOf("npc")
  local map, x, y = ns.WorldBook.Where()
  if not (npc and x) then return nil end
  local sub = TF.Subtitle("npc")
  role = role or TF.Job(sub)
  if not role then return nil end
  local e = TF.Learn(npc, call("UnitName", "npc"), role, TALK, map, x, y, TF.Job(sub) and sub or nil)
  if e and role == "vendor" and call("CanMerchantRepair") then e.r.repair = true end
  return e
end

-- You point at or target someone close by. The distance check is not
-- allowed in combat, and nobody shops in combat.
function TF.See(unit)
  if InCombatLockdown and InCombatLockdown() then return nil end
  local npc = npcOf(unit)
  if not npc then return nil end
  local e = book()[npc]
  if e and e.q > NEAR then return e end
  if call("UnitCanAttack", "player", unit) or not call("CheckInteractDistance", unit, 4) then return nil end
  local sub = TF.Subtitle(unit)
  local role = TF.Job(sub)
  if not role then return nil end
  local map, x, y = ns.WorldBook.Where()
  if not x then return nil end
  return TF.Learn(npc, call("UnitName", unit), role, NEAR, map, x, y, sub)
end

-- What you asked a guard for, page by page: { "A profession trainer",
-- "Fishing" }. The marker itself only has a name ("Traveling Fisherman").
local trail, trailNpc = {}, nil
local function clean(text)
  text = ns.Safe(text)
  if type(text) ~= "string" then return nil end
  return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", ""))
end
function TF.Chose(field, id)
  local options = ns.Game.Call(_G["C_GossipInfo"], "GetOptions")
  if type(options) ~= "table" then return end
  local npc = npcOf("npc")
  if npc ~= trailNpc then trail, trailNpc = {}, npc end
  local here, picked = {}, nil
  for _, o in ipairs(options) do
    local name = clean(o.name)
    if name then
      here[name] = true
      if ns.Safe(o[field]) == id then picked = name end
    end
  end
  -- Back on a page you chose from before: forget what came after it.
  for i, name in ipairs(trail) do
    if here[name] then for k = #trail, i, -1 do trail[k] = nil end break end
  end
  trail[#trail + 1] = picked
end

-- The job and the line under the name, from the marker and what you asked.
function TF.Asked(name)
  local last = trail[#trail]
  for i = #trail, 1, -1 do
    local job = TF.Job(trail[i], true)
    if job == "trainer" and i < #trail then return job, last .. " trainer" end
    if job then return job, last end
  end
  return TF.Job(name, true) or "place", last
end

-- A guard marked a place on your map.
function TF.Guard()
  local GI = _G["C_GossipInfo"]
  local map = ns.Game.MapID()
  local id = map and ns.Game.Call(GI, "GetPoiForUiMapID", map)
  local info = id and ns.Game.Call(GI, "GetPoiInfo", map, id)
  if type(info) ~= "table" then return nil end
  local name, pos = ns.Safe(info.name), info.position
  if type(name) ~= "string" or type(pos) ~= "table" then return nil end
  local x, y = pos.x, pos.y
  if pos.GetXY then
    local ok, px, py = pcall(pos.GetXY, pos)
    if ok then x, y = px, py end
  end
  x, y = ns.Safe(x), ns.Safe(y)
  if type(x) ~= "number" or type(y) ~= "number" then return nil end
  local role, sub = TF.Asked(name)
  return TF.Learn("poi:" .. map .. ":" .. name, name, role, GUARD, map, math.floor(x * 1000 + 0.5) / 1000, math.floor(y * 1000 + 0.5) / 1000, sub)
end

-- A mailbox has no id: one spot per few steps.
function TF.Mailbox()
  local map, x, y = ns.WorldBook.Where()
  if not x then return nil end
  for _, e in pairs(book()) do
    if e.r.mail and e.m == map and math.abs(e.x - x) < 0.012 and math.abs(e.y - y) < 0.012 then e.t = time() return e end
  end
  return TF.Learn("mail:" .. map .. ":" .. x .. ":" .. y, "Mailbox", "mail", TALK, map, x, y)
end

ns:On("MERCHANT_SHOW", function() TF.Talk("vendor") end)
ns:On("TRAINER_SHOW", function()
  local e = TF.Talk("trainer")
  -- Your own class trainer, so the map can say what waits for you there.
  if e and not call("IsTradeskillTrainer") then e.c = ns.WorldBook.ClassLine() end
end)
ns:On("BANKFRAME_OPENED", function() TF.Talk("bank") end)
ns:On("AUCTION_HOUSE_SHOW", function() TF.Talk("auction") end)
ns:On("PET_STABLE_SHOW", function() TF.Talk("stable") end)
ns:On("CONFIRM_BINDER", function() TF.Talk("inn") end)
ns:On("GOSSIP_SHOW", function() TF.Talk() end)
ns:On("MAIL_SHOW", function() TF.Mailbox() end)
do
  local GI = _G["C_GossipInfo"]
  if GI and GI.SelectOption then ns.Hook(GI, "SelectOption", function(id) TF.Chose("gossipOptionID", id) end) end
  if GI and GI.SelectOptionByIndex then ns.Hook(GI, "SelectOptionByIndex", function(i) TF.Chose("orderIndex", i) end) end
end
ns:On("DYNAMIC_GOSSIP_POI_UPDATED", function() TF.Guard() end)
ns:On("UPDATE_MOUSEOVER_UNIT", function() TF.See("mouseover") end)
ns:On("PLAYER_TARGET_CHANGED", function() TF.See("target") end)

-- How many you know, all together and per job.
function TF.Counts()
  local n, by = 0, {}
  for _, e in pairs(book()) do
    n = n + 1
    for r in pairs(e.r) do by[r] = (by[r] or 0) + 1 end
  end
  return n, by
end

-- Everyone on a map with one of these jobs: { { key, entry }, ... }. A
-- guard's marker steps back once you know the person who stands there.
function TF.On(map, roles)
  local out = {}
  local b = book()
  for key, e in pairs(b) do
    if e.m == map and e.x and e.y then
      local role
      for _, r in ipairs(roles) do if e.r[r] then role = r break end end
      if role and e.q == GUARD then
        for _, o in pairs(b) do
          if o ~= e and o.q ~= GUARD and o.m == map and o.r[role] and math.abs(o.x - e.x) < 0.015 and math.abs(o.y - e.y) < 0.015 then role = nil break end
        end
      end
      if role then out[#out + 1] = { key, e, role } end
    end
  end
  table.sort(out, function(a, c) return tostring(a[2].n) < tostring(c[2].n) end)
  return out
end

---------------------------------------------------------------------------
-- Map layers
---------------------------------------------------------------------------
local LABEL = { vendor = "Vendor", trainer = "Trainer", inn = "Innkeeper", bank = "Bank", auction = "Auction house", stable = "Stable master", mail = "Mailbox", place = "A place a guard showed you" }
local ICON = { vendor = "vendor", trainer = "book", inn = "door", bank = "bank", auction = "gavel", stable = "paw", mail = "mail", place = "star" }
local COLOR = { vendor = { 0.84, 0.66, 0.24 }, trainer = { 0.62, 0.55, 0.95 } }

local function pin(key, e, role, sells)
  return { x = e.x, y = e.y, icon = ICON[role], size = 14, dim = e.q == NEAR, color = COLOR[role] or { 0.55, 0.78, 0.86 }, title = e.n or LABEL[role], arrow = true, key = e,
    tip = function(tt)
      tt:AddLine((e.s or LABEL[role]) .. (e.r.repair and ", repairs" or ""), 0.8, 0.8, 0.8)
      if e.q == NEAR then tt:AddLine("About here: you passed them", 0.6, 0.6, 0.64) end
      if role == "trainer" and e.c and e.c == ns.WorldBook.ClassLine() then
        local cost, n = ns.WorldBook.TrainingCost(-1, ns.char and ns.char.level or 1)
        if n > 0 then tt:AddDoubleLine(n .. " skills you can learn now", ns.FormatMoney(cost, true), 0.6, 0.8, 1, 1, 1, 1) end
      end
      local items = sells and sells[key]
      if items then
        tt:AddLine("Sells " .. #items .. " items you have seen", 0.8, 0.8, 0.8)
        for i = 1, math.min(#items, 8) do
          local name = ns.GetItemInfo(items[i]) or (ns.db.itemNamesById and ns.db.itemNamesById[items[i]])
          local price = ns.WorldBook.VendorPrice(items[i])
          if name then tt:AddDoubleLine(name, price and ns.FormatMoney(price, true) or "", 1, 1, 1, 1, 1, 1) end
        end
        if #items > 8 then tt:AddLine("+" .. (#items - 8) .. " more", 0.6, 0.6, 0.64) end
      end
    end }
end
-- { [npc id] = { item ids } } from the vendor price book.
local function wares()
  local by = {}
  for item, e in pairs(ns.db.vendorBook or {}) do
    for npc in pairs(e.v or {}) do
      by[npc] = by[npc] or {}
      table.insert(by[npc], item)
    end
  end
  for _, l in pairs(by) do table.sort(l) end
  return by
end
local function layer(id, name, icon, tip, roles)
  ns.MapLayers.Add({ id = id, name = name, icon = icon, on = true, tip = tip,
    pins = function(map)
      local out, sells = {}, id == "vendors" and wares() or nil
      for _, p in ipairs(TF.On(map, roles)) do out[#out + 1] = pin(p[1], p[2], p[3], sells) end
      return out
    end,
    maps = function()
      local out = {}
      for _, e in pairs(book()) do
        for _, r in ipairs(roles) do if e.r[r] and e.m then out[e.m] = (out[e.m] or 0) + 1 break end end
      end
      return out
    end })
end
local HOW = " Ledger learns them when you open one, pass close by and point at one, or ask a guard for the way."
layer("vendors", "Vendors", "vendor", "Vendors you know, and what they sell." .. HOW, { "vendor" })
layer("trainers", "Trainers", "book", "Class and profession trainers." .. HOW, { "trainer" })
layer("town", "Town services", "bank", "Innkeepers, banks, auction houses, stables, mailboxes and places guards showed you." .. HOW, { "inn", "bank", "auction", "stable", "mail", "place" })

---------------------------------------------------------------------------
-- Start and simulator
---------------------------------------------------------------------------
ns:Listen("READY", function()
  -- Vendors from the price book of before this recorder.
  local b = book()
  for _, e in pairs(ns.db.vendorBook or {}) do
    for npc, v in pairs(e.v or {}) do
      if not b[npc] and v[2] and v[3] and v[4] then b[npc] = { n = v[1], m = v[2], x = v[3], y = v[4], t = v[5], q = TALK, r = { vendor = true } } end
    end
  end
  trim()
  if not ns.Sim or TF.simAdded then return end
  TF.simAdded = true
  ns.Sim.Add("townsfolk", "Vendors, trainers and guard markers show on the map", { "db.townBook" }, function()
    local M = 999901
    TF.Learn(999901, "Sim Vendor", "vendor", TALK, M, 0.2, 0.2)
    TF.Learn(999902, "Sim Trainer", TF.Job("Mining Trainer"), NEAR, M, 0.4, 0.4, "Mining Trainer")
    TF.Learn("poi:sim", "Sim Mining Trainer", "trainer", GUARD, M, 0.405, 0.4)
    TF.Learn("poi:sim2", "Sim Bank", TF.Job("Sim Bank", true), GUARD, M, 0.6, 0.6)
    local _, _, c = ns.MapLayers.Collect(M, {}, { vendors = true, trainers = true, town = true })
    if c.vendors ~= 1 or c.trainers ~= 1 or c.town ~= 1 then
      return false, "vendors " .. tostring(c.vendors) .. ", trainers " .. tostring(c.trainers) .. ", town " .. tostring(c.town) .. ", expected 1 each"
    end
    return true
  end)
end)
