-- Farm lots: every stack you loot becomes a lot (item, count, time, and the
-- farm session it came from, if one was running). When an item sells, the
-- oldest lots of it are used first (first in, first out), and the money is
-- credited to the farm those lots came from. 1.6.0 shows this as "real gold
-- per hour"; 1.5.5 only records, so 1.6.0 opens with weeks of data.
--
-- db.farmLots = {
--   open = { [itemID] = { { t, n, farm = "char@startTime" or nil }, ... oldest first } },
--   farms = { [farmKey] = { coin, n, days (sum of n * days to sell), last, items = { [itemID] = { n, coin } } } },
--   since = time the recorder started (loot from before it has no lots),
-- }
-- Items that leave the bags another way (used, mailed away and destroyed,
-- disenchanted) keep their lots; lots older than MAX_DAYS are dropped.
local _, ns = ...
local FL = {}
ns.FarmLots = FL

local MAX_LOTS_PER_ITEM = 200
local MAX_DAYS = 120

local function store()
  local d = ns.db.farmLots
  if not d then
    d = { open = {}, farms = {}, since = ns.Time() }
    ns.db.farmLots = d
  end
  d.open = d.open or {}
  d.farms = d.farms or {}
  return d
end
FL.Store = store

-- The key of a farm session: the character and its start time, the same as
-- the saved record in db.farmSessions ({ t = startTime, char = ... }).
function FL.Key(char, startTime)
  if not (char and startTime) then return nil end
  return char .. "@" .. math.floor(startTime)
end
function FL.KeyOf(rec) return rec and FL.Key(rec.char, rec.t) end

local function currentFarm()
  local Seg = ns.Segments
  local f = Seg and Seg.Farming() and Seg.Farm()
  if not f or f.paused then return nil end
  return FL.Key(ns.charKey, f.startTime)
end

function FL.AddLot(itemID, n, farm, t)
  if not (itemID and n and n > 0) then return end
  local open = store().open
  local lots = open[itemID]
  if not lots then lots = {} open[itemID] = lots end
  local now = t or ns.Time()
  local last = lots[#lots]
  -- Stacks from the same farm a moment apart are one lot.
  if last and last.farm == farm and now - last.t < 300 then
    last.n = last.n + n
  else
    lots[#lots + 1] = { t = now, n = n, farm = farm }
  end
  while #lots > MAX_LOTS_PER_ITEM do table.remove(lots, 1) end
end

ns:Listen("LOOT_ITEM", function(entry)
  if not (entry and entry.itemID and entry.qty) then return end
  FL.AddLot(entry.itemID, entry.qty, currentFarm(), entry.t)
end)

local function itemOf(sale)
  local id = ns.ItemIDFromLink(sale.link)
  if not id and sale.name then id = ns.db.itemNames and ns.db.itemNames[sale.name] end
  return id
end

-- What the sale brought, after the auction house cut.
local function netOf(sale)
  if sale.net then return sale.net end
  return (sale.gross or 0) - (sale.cut or 0)
end

-- Use the oldest lots for a sale. Returns what it used: { { farm, n, t } }.
function FL.Sold(sale)
  local id = itemOf(sale)
  local qty = sale.qty or 1
  if not id or qty <= 0 then return nil end
  local d = store()
  local lots = d.open[id]
  if not lots or #lots == 0 then return nil end
  local unit = netOf(sale) / qty
  local when = sale.t or ns.Time()
  local used, left = {}, qty
  while left > 0 and lots[1] do
    local lot = lots[1]
    local take = math.min(lot.n, left)
    lot.n = lot.n - take
    left = left - take
    used[#used + 1] = { farm = lot.farm, n = take, t = lot.t }
    if lot.farm then
      local f = d.farms[lot.farm]
      if not f then f = { coin = 0, n = 0, days = 0, items = {} } d.farms[lot.farm] = f end
      f.coin = f.coin + unit * take
      f.n = f.n + take
      f.days = f.days + take * math.max(0, (when - lot.t) / 86400)
      f.last = when
      local it = f.items[id]
      if not it then it = { n = 0, coin = 0 } f.items[id] = it end
      it.n, it.coin = it.n + take, it.coin + unit * take
    end
    if lot.n <= 0 then table.remove(lots, 1) end
  end
  if #lots == 0 then d.open[id] = nil end
  sale.lots = used
  return used
end

-- A vendor sale bought back: put its lots back and take the credit away.
function FL.Undo(sale)
  local id = itemOf(sale)
  if not (id and sale.lots) then return end
  local d = store()
  local unit = netOf(sale) / math.max(sale.qty or 1, 1)
  local lots = d.open[id] or {}
  d.open[id] = lots
  for i = #sale.lots, 1, -1 do
    local u = sale.lots[i]
    table.insert(lots, 1, { t = u.t, n = u.n, farm = u.farm })
    local f = u.farm and d.farms[u.farm]
    if f then
      f.coin = math.max(0, f.coin - unit * u.n)
      f.n = math.max(0, f.n - u.n)
      local it = f.items[id]
      if it then it.n, it.coin = math.max(0, it.n - u.n), math.max(0, it.coin - unit * u.n) end
    end
  end
  sale.lots = nil
end

ns:Listen("SALE", function(sale)
  if not sale then return end
  if sale.boughtBack then FL.Undo(sale) else FL.Sold(sale) end
end)

-- Drop lots older than MAX_DAYS (once per login).
function FL.Prune(now)
  now = now or ns.Time()
  local d = store()
  local cut = now - MAX_DAYS * 86400
  for id, lots in pairs(d.open) do
    while lots[1] and lots[1].t < cut do table.remove(lots, 1) end
    if #lots == 0 then d.open[id] = nil end
  end
end
ns:Listen("READY", function() store() FL.Prune() end)

-- What a saved farm session has sold so far: { coin, n, looted, sellThrough,
-- avgDays }, or nil when nothing of it sold yet.
function FL.ForFarm(rec)
  local key = FL.KeyOf(rec)
  local f = key and store().farms[key]
  if not f or f.n <= 0 then return nil end
  local looted = 0
  for _, q in pairs(rec.items or {}) do looted = looted + (type(q) == "table" and (q.qty or 0) or q) end
  return { coin = f.coin, n = f.n, looted = looted, sellThrough = looted > 0 and math.min(f.n / looted, 1) or nil,
    avgDays = f.days / f.n, last = f.last }
end

-- Counts for the data tools and the self test.
function FL.Counts()
  local d = store()
  local items, lots, farms = 0, 0, 0
  for _, l in pairs(d.open) do items = items + 1 lots = lots + #l end
  for _ in pairs(d.farms) do farms = farms + 1 end
  return { items = items, lots = lots, farms = farms, since = d.since }
end

---------------------------------------------------------------------------
-- Simulator scenario
---------------------------------------------------------------------------
ns:Listen("READY", function()
  if not ns.Sim or FL.simAdded then return end
  FL.simAdded = true
  ns.Sim.Add("farmlots", "Loot from a farm sells and the money goes to that farm", { "db.farmLots", "db.farmSessions", "db.sales" }, function()
    local Seg = ns.Segments
    if Seg.Farming() then Seg.StopFarm() end
    Seg.StartFarm()
    Seg.SetPaused(false) -- in a city the session pauses, and a paused farm takes no loot
    local start = Seg.Farm().startTime
    -- An item no other scenario loots, so older lots of it can't come first.
    local link = "|cffffffff|Hitem:99770::::::::1:::::::|h[Sim Ore]|h|r"
    ns.Loot.Record(link, 12, "gather")
    local key = FL.Key(ns.charKey, start)
    -- Pretend the farm ran long enough to be saved.
    ns.db.farmSessions = ns.db.farmSessions or {}
    table.insert(ns.db.farmSessions, 1, { t = start, char = ns.charKey, duration = 1800, zone = "Sim", coin = 0, value = 0, items = { [99770] = 12 } })
    Seg.StopFarm()
    ns.Sales.Add({ t = ns.Time(), kind = "auction", name = "Sim Ore", link = link, qty = 10, gross = 10000, cut = 500, net = 9500, char = ns.charKey })
    local f = store().farms[key]
    if not f then return false, "no credit for the farm" end
    if math.abs(f.coin - 9500) > 1 or f.n ~= 10 then return false, "credited " .. f.coin .. " for " .. f.n end
    local r = FL.ForFarm(ns.db.farmSessions[1])
    if not r or math.abs((r.sellThrough or 0) - 10 / 12) > 0.01 then return false, "sell-through wrong" end
    return true
  end)
end)
