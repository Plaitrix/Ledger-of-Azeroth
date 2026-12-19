-- Demo data (/loa demo [days]): fills a copy of your saved data with months
-- of made-up play, so every tab has something to show. Runs in the sandbox
-- (Core/Sandbox.lua): click the banner, type /loa real or /reload and your
-- real data is back, untouched.
--
-- The made-up moments go through Ledger's real code on made-up days (the
-- time machine), so a new feature fills its own screens by adding a part:
--   ns.Demo.Add(id, fn)
--     fn(c) runs once per made-up day, oldest first.
--       c.day   = days ago (0 = today), c.days = how many days in all
--       c.rnd(a, b) = whole number from a to b (the same numbers every time)
--       c.chance(p) = true p% of the time
--       c.item()    = a made-up-safe item: { id, name, link, price }
--       c.played    = false on days the pretend player was offline
local _, ns = ...
local time, date = ns.Time, ns.Date
local Demo = {}
ns.Demo = Demo

Demo.PARTS = {}
function Demo.Add(id, fn) Demo.PARTS[#Demo.PARTS + 1] = { id = id, fn = fn } end

-- Things every client of the old world knows: { id, name, vendor price in copper, auction price }.
local ITEMS = {
  { 2589, "Linen Cloth", 13, 60 }, { 2592, "Wool Cloth", 33, 180 }, { 4306, "Silk Cloth", 150, 420 },
  { 4338, "Mageweave Cloth", 250, 900 }, { 14047, "Runecloth", 400, 1500 }, { 2770, "Copper Ore", 5, 90 },
  { 2771, "Tin Ore", 25, 260 }, { 2772, "Iron Ore", 150, 700 }, { 3858, "Mithril Ore", 250, 1100 },
  { 10620, "Thorium Ore", 250, 2100 }, { 2447, "Peacebloom", 10, 70 }, { 2450, "Briarthorn", 25, 240 },
  { 3820, "Stranglekelp", 100, 1300 }, { 8838, "Sungrass", 190, 1900 }, { 2318, "Light Leather", 15, 110 },
  { 4234, "Heavy Leather", 150, 480 }, { 4304, "Thick Leather", 300, 900 }, { 8170, "Rugged Leather", 500, 1700 },
  { 7909, "Aquamarine", 1000, 6400 }, { 7910, "Star Ruby", 2500, 15000 },
}
local ZONES = { "Elwynn Forest", "Westfall", "Duskwood", "Stranglethorn Vale", "Arathi Highlands", "Tanaris", "Un'Goro Crater" }
local DUNGEONS = { "The Deadmines", "Scarlet Monastery", "Uldaman", "Zul'Farrak", "Maraudon" }
local FACTIONS = { { 72, "Stormwind" }, { 47, "Ironforge" }, { 69, "Darnassus" }, { 54, "Gnomeregan" } }

local function link(it) return "|cffffffff|Hitem:" .. it[1] .. "::::::::1:::::::::|h[" .. it[2] .. "]|h|r" end

-- The same "random" numbers every time, so two demo screenshots match.
local seed = 1
local function rnd(a, b)
  seed = (seed * 1103515245 + 12345) % 2147483648
  return a + math.floor(seed / 2147483648 * (b - a + 1))
end

---------------------------------------------------------------------------
-- Parts for what Ledger has today
---------------------------------------------------------------------------
Demo.Add("money", function(c)
  if not c.played then return end
  ns.Ledger.Record(c.rnd(4, 38) * 10000 + c.rnd(0, 9999), "loot")
  if c.chance(70) then ns.Ledger.Record(c.rnd(2, 20) * 10000, "quest") end
  if c.chance(60) then ns.Ledger.Record(c.rnd(1, 9) * 10000, "vendor") end
  if c.chance(55) then ns.Ledger.Record(-c.rnd(1, 6) * 10000, "repair") end
  if c.chance(30) then ns.Ledger.Record(-c.rnd(1, 12) * 10000, "vendor") end
  if c.chance(8) then ns.Ledger.Record(-c.rnd(10, 60) * 10000, "trainer") end
  if c.chance(25) then ns.Ledger.Record(-c.rnd(5, 40) * 100, "taxi") end
end)

Demo.Add("loot", function(c)
  if not c.played then return end
  for _ = 1, c.rnd(2, 5) do
    local it = c.item()
    ns.Loot.Record(it.link, c.rnd(1, 12), "mob", "Creature-0-0-0-0-" .. (1500 + c.rnd(1, 40)) .. "-00000000" .. c.rnd(10, 99))
  end
end)

Demo.Add("sales", function(c)
  if not c.played then return end
  for _ = 1, c.rnd(0, 3) do
    local it, qty = c.item(), c.rnd(1, 20)
    local gross = it.price * qty
    local cut = math.floor(gross * 0.05)
    ns.Sales.Add({ t = time(), kind = "auction", char = ns.charKey, name = it.name, link = it.link, qty = qty, gross = gross, net = gross - cut, cut = cut })
    ns.Ledger.Record(gross - cut, "ahsale")
    ns.Ledger.Record(-math.max(1, math.floor(it.vendor * qty * 0.15)), "ahdeposit")
  end
  if c.chance(50) then
    local it, qty = c.item(), c.rnd(2, 20)
    ns.Sales.Add({ t = time(), kind = "vendor", char = ns.charKey, name = it.name, link = it.link, qty = qty, gross = it.vendor * qty, net = it.vendor * qty })
  end
end)

Demo.Add("auctions", function(c)
  if not (c.played and c.chance(45)) then return end
  local it, qty = c.item(), c.rnd(1, 20)
  local id = (ns.db.auctionSeq or 0) + 1
  ns.db.auctionSeq = id
  local status = c.day < 1 and "active" or (c.chance(70) and "sold" or "expired")
  local sold = status == "sold" and qty or 0
  table.insert(ns.db.auctions, 1, {
    id = id, item = it.id, name = it.name, link = it.link, qty = qty, unit = it.price, hours = 24, t = time(), ends = time() + 86400,
    status = status, left = qty - sold, sold = sold, char = ns.charKey, deposit = math.max(1, math.floor(it.vendor * qty * 0.15)),
    net = sold > 0 and math.floor(it.price * sold * 0.95) or 0,
    ended = status ~= "active" and (time() + c.rnd(600, 80000)) or nil,
    soldAt = status == "sold" and (time() + c.rnd(600, 80000)) or nil,
    mailed = status == "expired" or nil,
  })
end)

Demo.Add("xp and reputation", function(c)
  if not c.played then return end
  for _ = 1, c.rnd(2, 6) do ns:Fire("XP", c.rnd(150, 900)) end
  if c.chance(60) and ns.Reputation and ns.Reputation.Gained then
    local f = FACTIONS[c.rnd(1, #FACTIONS)]
    ns.Reputation.Gained(f[1], c.rnd(2, 12) * 25, f[2])
  end
end)

Demo.Add("gathering", function(c)
  if not (c.played and c.chance(50)) then return end
  local nodes = { { "Copper Vein", 2770 }, { "Tin Vein", 2771 }, { "Iron Deposit", 2772 }, { "Mithril Deposit", 3858 }, { "Rich Thorium Vein", 10620 } }
  local n = nodes[c.rnd(1, #nodes)]
  local y = ns.db.nodeYield[n[1]] or { kind = "Mining", n = 0, items = {} }
  ns.db.nodeYield[n[1]] = y
  local hits = c.rnd(3, 14)
  y.n = y.n + hits
  y.items[n[2]] = (y.items[n[2]] or 0) + hits * c.rnd(1, 3)
end)

Demo.Add("farms and sessions", function(c)
  if not c.played then return end
  local zone = ZONES[c.rnd(1, #ZONES)]
  local dur = c.rnd(25, 150) * 60
  local coin = c.rnd(3, 30) * 10000
  local items, value, top = {}, 0, {}
  for _ = 1, c.rnd(2, 5) do
    local it, qty = c.item(), c.rnd(3, 30)
    items[it.id] = (items[it.id] or 0) + qty
    value = value + it.price * qty
    top[#top + 1] = { link = it.link, qty = qty, v = it.price * qty }
  end
  table.sort(top, function(a, b) return a.v > b.v end)
  table.insert(ns.db.sessions, 1, { t = time() - dur, char = ns.charKey, duration = dur, zone = zone, coin = coin, value = value,
    xp = c.rnd(2000, 30000), net = coin + c.rnd(-40000, 90000), gph = ns.PerHour(coin + value, dur), top = top, kinds = #top })
  if c.chance(55) then
    table.insert(ns.db.farmSessions, 1, { t = time() - dur, char = ns.charKey, duration = dur, zone = zone, coin = coin, value = value,
      gph = ns.PerHour(coin + value, dur), items = items, gathers = c.rnd(0, 40) })
    local f = ns.db.farms[zone] or { time = 0, coin = 0, value = 0, xp = 0, visits = 0, items = {}, byChar = {} }
    ns.db.farms[zone] = f
    f.time, f.coin, f.value, f.visits = f.time + dur, f.coin + coin, f.value + value, f.visits + 1
    local bc = f.byChar[ns.charKey] or { time = 0, coin = 0, value = 0, visits = 0 }
    f.byChar[ns.charKey] = bc
    bc.time, bc.coin, bc.value, bc.visits = bc.time + dur, bc.coin + coin, bc.value + value, bc.visits + 1
    for id, q in pairs(items) do
      local t = f.items[id]
      if t then t.qty = t.qty + q else f.items[id] = { link = c.linkOf(id), qty = q } end
    end
  end
end)

Demo.Add("dungeon runs", function(c)
  if not (c.played and c.chance(30)) then return end
  local items, value = {}, 0
  for _ = 1, c.rnd(3, 7) do
    local it, qty = c.item(), c.rnd(1, 10)
    items[it.id] = { link = it.link, qty = (items[it.id] and items[it.id].qty or 0) + qty }
    value = value + it.price * qty
  end
  table.insert(ns.db.runs, 1, { type = "Dungeon", instance = DUNGEONS[c.rnd(1, #DUNGEONS)], difficulty = "", char = ns.charKey,
    startTime = time() - 3000, duration = c.rnd(18, 55) * 60, coin = c.rnd(1, 9) * 10000, value = value, xp = c.rnd(8000, 40000),
    bosses = {}, items = items, bossLoot = {}, zone = ZONES[c.rnd(1, #ZONES)], level = UnitLevel and UnitLevel("player") or 60 })
end)

Demo.Add("gold over time", function(c)
  local ch = ns.char
  ch.goldDays, ch.worthDays, ch.playDays = ch.goldDays or {}, ch.worthDays or {}, ch.playDays or {}
  local key = ns.DayKey()
  c.gold = (c.gold or 1200000) + (c.played and c.rnd(-60000, 260000) or 0)
  ch.goldDays[key] = c.gold
  ch.worthDays[key] = c.gold + 900000 + c.rnd(0, 250000)
  if c.played then
    local t = c.rnd(40, 240) * 60
    ch.playDays[key] = { t = t, afk = math.floor(t * 0.12), world = math.floor(t * 0.7) }
  end
  if c.day == 0 then ch.gold = c.gold end
end)

-- Once, on the last made-up day: goals, a wish, two alts.
Demo.Add("goals and alts", function(c)
  if c.day ~= 0 then return end
  if ns.Goals and ns.Goals.Add then
    ns.Goals.Add(1000, nil, 30, "Epic mount")
    ns.Goals.Add(250, ns.charKey, nil, "Profession recipes")
  end
  if ns.WishList and ns.WishList.Add then pcall(ns.WishList.Add, 7910) end
  local me = ns.char
  for i, name in ipairs({ "Demo Banker", "Demo Miner" }) do
    local days, goldDays, worthDays = {}, {}, {}
    for k, d in pairs(me.days) do
      if (#k + i) % 2 == 0 then days[k] = { inc = { loot = math.floor(((d.inc or {}).loot or 0) * 0.4) }, exp = { repair = math.floor(((d.exp or {}).repair or 0) * 0.5) } } end
    end
    for k, v in pairs(me.goldDays or {}) do goldDays[k] = math.floor(v * (0.3 + i * 0.2)) worthDays[k] = math.floor(v * (0.5 + i * 0.2)) end
    ns.db.chars[name .. "-Demo"] = { days = days, goldDays = goldDays, worthDays = worthDays, gold = math.floor((me.gold or 0) * (0.3 + i * 0.2)),
      class = i == 1 and "MAGE" or "WARRIOR", faction = me.faction, fullName = name, level = i == 1 and 12 or 48, realm = "Demo",
      lastSeen = time() - i * 86400, bagValue = 350000 * i, bankValue = 800000 * i }
  end
end)

---------------------------------------------------------------------------
-- Filling
---------------------------------------------------------------------------
function Demo.Fill(days)
  days = math.max(7, math.min(365, tonumber(days) or 90))
  local ok, why = ns.Sandbox.Enter("demo", "Demo data")
  if not ok then return false, why end
  ns.Sandbox.Empty(false)
  seed = 20261219
  local errBefore = ns.errors[1]
  local c = { days = days, rnd = rnd }
  c.chance = function(p) return rnd(1, 100) <= p end
  c.item = function() local it = ITEMS[rnd(1, #ITEMS)] return { id = it[1], name = it[2], vendor = it[3], price = it[4], link = link(it) } end
  c.linkOf = function(id) for _, it in ipairs(ITEMS) do if it[1] == id then return link(it) end end end
  -- Noon of each made-up day; today never lies in the future.
  local d = ns.RealDate("*t")
  local noon = ns.RealTime({ year = d.year, month = d.month, day = d.day, hour = 12 })
  ns.simulating, ns.simulated = true, 0
  local failed = {}
  for day = days - 1, 0, -1 do
    ns.timeShift = math.min(0, noon - day * 86400 - ns.RealTime())
    c.day = day
    c.played = day == 0 or rnd(1, 100) <= 78
    for _, part in ipairs(Demo.PARTS) do
      local good, err = pcall(part.fn, c)
      if not good and not failed[part.id] then failed[part.id] = tostring(err) end
    end
  end
  ns.timeShift = 0
  ns.simulating = false
  local lines = { "Ledger of Azeroth " .. tostring(ns.VERSION) .. " demo data: " .. days .. " days, " .. #Demo.PARTS .. " parts." }
  for id, err in pairs(failed) do lines[#lines + 1] = "FAIL " .. id .. ": " .. err end
  for _, e in ipairs(ns.errors) do
    if e == errBefore then break end
    lines[#lines + 1] = "ERROR " .. tostring(e.where) .. ": " .. tostring(e.err)
  end
  if #lines == 1 then lines[2] = "Every part filled without errors." end
  local text = table.concat(lines, "\n")
  pcall(ns.SaveReport, "Ledger demo data", text)
  ns.Sandbox.RefreshAll()
  return true, text, #lines - 1 - (lines[2] == "Every part filled without errors." and 1 or 0)
end

function Demo.Show(days)
  local ok, text, problems = Demo.Fill(days)
  if not ok then ns.Print(text) return end
  if ns.MainWindow then pcall(ns.MainWindow.Show) end
  if problems and problems > 0 then
    ns.Debug.ShowText("Ledger demo data", "Press Ctrl+C to copy it, then paste it to the developer.", text)
  else
    ns.Print("Demo data is on: every tab now shows made-up play. Click the banner at the top (or /loa real) to get your data back.")
  end
end
