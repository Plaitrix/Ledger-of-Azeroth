-- Event simulator (/loa simulate): plays made-up game moments (loot, money,
-- sales, XP, reputation, gathering, crafting) through Ledger's real code and
-- checks that each one lands where it should. Your saved data is copied
-- first and put back exactly afterwards, so nothing made up stays.
--
-- Every feature adds its own scenarios with Sim.Add, so the simulator grows
-- with Ledger:
--   Sim.Add(id, name, expect, run)
--     expect = list of saved-data parts that must change, e.g.
--              { "db.itemOrigin", "char.days" } (db = account, char = this character)
--     run    = function(ctx) that plays the moment; ctx.item is a test item link.
--              It may return false, "why" to fail with a reason.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Sim = {}
ns.Sim = Sim

Sim.SCENARIOS = {}
function Sim.Add(id, name, expect, run)
  Sim.SCENARIOS[#Sim.SCENARIOS + 1] = { id = id, name = name, expect = expect or {}, run = run }
end

---------------------------------------------------------------------------
-- Copy and put back, keeping every table where it is (modules hold
-- references to parts of the saved data).
---------------------------------------------------------------------------
local function copy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local o = {}
  seen[t] = o
  for k, v in pairs(t) do o[k] = copy(v, seen) end
  return o
end

local function restoreInto(dst, src, seen)
  seen = seen or {}
  if seen[dst] then return end
  seen[dst] = true
  for k in pairs(dst) do if src[k] == nil then dst[k] = nil end end
  for k, v in pairs(src) do
    if type(v) == "table" and type(dst[k]) == "table" then restoreInto(dst[k], v, seen)
    else dst[k] = copy(v) end
  end
end

-- A small fingerprint of a part of the data, to see what changed.
local function sig(t, depth, seen)
  if type(t) ~= "table" then
    if type(t) == "number" then return t end
    if type(t) == "string" then return #t end
    return t and 1 or 0
  end
  seen = seen or {}
  if seen[t] or depth > 12 then return 0 end
  seen[t] = true
  local n = 0
  for k, v in pairs(t) do n = n + 1 + (type(k) == "string" and #k or 0) + sig(v, depth + 1, seen) end
  return n
end
function Sim.Sig(t) return sig(t, 0) end

local function fingerprints()
  local out = {}
  for k, v in pairs(ns.db) do if k ~= "chars" then out["db." .. k] = sig(v, 0) end end
  for k, v in pairs(ns.char or {}) do out["char." .. k] = sig(v, 0) end
  return out
end

local function changed(before, after)
  local list = {}
  for k, v in pairs(after) do if before[k] ~= v then list[#list + 1] = k end end
  table.sort(list)
  return list
end

---------------------------------------------------------------------------
-- Running
---------------------------------------------------------------------------
-- A common item every client knows: Linen Cloth.
local TEST_ITEM = "|cffffffff|Hitem:2589::::::::1:::::::::|h[Linen Cloth]|h|r"

function Sim.Run(only)
  if not (ns.db and ns.char) then return "Ledger is not loaded yet." end
  if InCombatLockdown and InCombatLockdown() then return "Leave combat first." end
  if ns.Segments and ns.Segments.Farming() then return "Stop your farm session first: the simulator starts and stops its own." end
  local backup = copy(ns.db)
  local errBefore = ns.errors[1]
  local lines, pass, fail = {}, 0, 0
  ns.simulating, ns.simulated = true, 0
  for _, sc in ipairs(Sim.SCENARIOS) do
    if not only or only == sc.id then
      local before = fingerprints()
      local ctx = { item = TEST_ITEM, itemID = 2589 }
      local ok, res, why = pcall(sc.run, ctx)
      local after = fingerprints()
      local diff = changed(before, after)
      local missing = {}
      local set = {}
      for _, k in ipairs(diff) do set[k] = true end
      for _, k in ipairs(sc.expect) do if not set[k] then missing[#missing + 1] = k end end
      local good = ok and res ~= false and #missing == 0
      if good then pass = pass + 1 else fail = fail + 1 end
      local line = (good and "PASS " or "FAIL ") .. sc.name
      if not ok then line = line .. ": error " .. tostring(res)
      elseif res == false then line = line .. ": " .. tostring(why)
      elseif #missing > 0 then line = line .. ": did not change " .. table.concat(missing, ", ") end
      lines[#lines + 1] = line
      lines[#lines + 1] = "     changed: " .. (#diff > 0 and table.concat(diff, ", ") or "nothing")
    end
  end
  ns.simulating = false
  -- Put everything back.
  restoreInto(ns.db, backup)
  ns.char = ns.db.chars[ns.charKey]
  local errs = {}
  for _, e in ipairs(ns.errors) do
    if e == errBefore then break end
    errs[#errs + 1] = "ERROR " .. tostring(e.where) .. ": " .. tostring(e.err)
  end
  table.insert(lines, 1, "Ledger of Azeroth " .. tostring(ns.VERSION) .. " simulator: " .. pass .. " passed, " .. fail .. " failed, " ..
    #errs .. " errors, " .. (ns.simulated or 0) .. " popups held back. Your data was put back.")
  for i, e in ipairs(errs) do table.insert(lines, 1 + i, e) end
  -- Screens drew made-up numbers meanwhile: draw them again.
  for _, msg in ipairs({ "SESSION_RESET", "WEALTH", "WISHLIST", "TRACKER", "REPUTATION", "CHARACTERS", "GOALS" }) do pcall(ns.Fire, ns, msg) end
  return table.concat(lines, "\n"), fail + #errs
end

function Sim.Show(only)
  local text = Sim.Run(only)
  ns.Debug.ShowText("Ledger simulator", "Press Ctrl+C to copy it, then paste it to the developer.", text)
end

---------------------------------------------------------------------------
-- Scenarios for what Ledger does today. New features add theirs here or in
-- their own file with ns.Sim.Add.
---------------------------------------------------------------------------
Sim.Add("loot", "Loot from a mob", { "db.itemOrigin", "db.itemLog" }, function(c)
  ns.Loot.Record(c.item, 5, "mob", "Creature-0-0-0-0-1501-0000000001")
end)

Sim.Add("money", "Gold looted", { "char.days" }, function()
  ns.Ledger.Record(12345, "loot")
end)

Sim.Add("spend", "Gold spent at a vendor", { "char.days" }, function()
  ns.Ledger.Record(-2500, "vendor")
end)

Sim.Add("vendorsale", "Item sold to a vendor", { "db.sales" }, function(c)
  ns.Sales.Add({ t = time(), kind = "vendor", char = ns.charKey, name = "Linen Cloth", link = c.item, qty = 5, gross = 65, net = 65 })
end)

Sim.Add("vendorvisit", "Vendor visited (prices, gear, wish list)", { "db.vendorBook", "db.settings" }, function(c)
  local G = ns.Game
  local count, item, name = G.MerchantCount, G.MerchantItem, G.MerchantName
  G.MerchantCount = function() return 1 end
  G.MerchantItem = function() return c.item, 25, 1, false end
  G.MerchantName = function() return "Test Vendor" end
  local ok, err = pcall(function()
    ns.WishList.Add(c.itemID)
    ns.WorldBook.ScanVendor()
    ns.Bis.ScanVendor()
    ns.WishList.ScanVendor()
  end)
  G.MerchantCount, G.MerchantItem, G.MerchantName = count, item, name
  if not ok then return false, tostring(err) end
  -- And the real calls, which find no vendor unless you stand at one.
  G.MerchantItem(1)
  local src = ns.WishList.Sources(c.itemID)[1]
  if not (src and src.text:find("Test Vendor", 1, true)) then return false, "the vendor was not remembered for the wish" end
end)

Sim.Add("auctionsale", "Auction sold", { "db.sales" }, function(c)
  ns.Sales.Add({ t = time(), kind = "auction", char = ns.charKey, name = "Linen Cloth", link = c.item, qty = 20, gross = 2000, net = 1900, cut = 100 })
end)

Sim.Add("xp", "Experience gained", { "char.levels" }, function()
  ns:Fire("XP", 450)
end)

Sim.Add("rep", "Reputation gained", { "char.repDays" }, function()
  ns.Reputation.Gained(72, 250, "Stormwind")
end)

Sim.Add("node", "Ore vein mined", { "db.nodeYield" }, function()
  local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or 1429
  ns.Gathering.OnNodeLooted({ kind = "Mining", target = "Copper Vein", mapID = map, x = 0.5, y = 0.5,
    zone = ns.GetZoneName and ns.GetZoneName() or "Test" }, {})
end)

Sim.Add("wish", "Wish list item got", { "db.settings", "db.itemOrigin" }, function(c)
  if not (ns.WishList and ns.WishList.Add) then return false, "no wish list" end
  ns.WishList.Add(c.itemID)
  ns.Loot.Record(c.item, 1, "mob", "Creature-0-0-0-0-1502-0000000002")
end)

Sim.Add("goal", "Gold goal reached", { "db.goals" }, function()
  if not (ns.Goals and ns.Goals.Add) then return false, "no goals" end
  ns.Goals.Add(1, nil, nil, "Simulator goal")
  ns.Ledger.Record(50000, "loot")
end)
