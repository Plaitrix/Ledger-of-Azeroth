-- "Best move now": the most useful thing to do next, worked out from what
-- Ledger already knows (bags, cooldowns, mail, the sell list, gold goals,
-- your best farm). And the alert history: every popup Ledger showed, so a
-- missed one can be read later.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Adv = {}
ns.Advisor = Adv

local CACHE_SECS = 20
local cache, cachedAt

local function freeBagSlots()
  if not (C_Container and C_Container.GetContainerNumFreeSlots) then return nil end
  local free = 0
  for bag = 0, 4 do
    local ok, n, family = pcall(C_Container.GetContainerNumFreeSlots, bag)
    if ok and type(n) == "number" and (family == 0 or family == nil) then free = free + n end
  end
  return free
end
Adv.FreeBagSlots = freeBagSlots

-- Each move: { score (higher first), icon, text, tab (ledger tab to open) }.
local function build()
  local moves = {}
  local function add(score, icon, text, tab) moves[#moves + 1] = { score = score, icon = icon, text = text, tab = tab } end
  local money = function(c) return ns.FormatMoney(c, true) end

  -- Bags.
  local free = freeBagSlots()
  if free and free <= 4 then
    add(90 - free * 5, "Interface\\Icons\\INV_Misc_Bag_08", free == 0 and "Bags are full: sell or mail something" or ("Bags almost full (" .. free .. " free)"), "sell")
  end

  -- Profession cooldowns ready.
  if ns.Cooldowns and ns.Cooldowns.List then
    local ok, list = pcall(ns.Cooldowns.List)
    if ok then
      for _, e in ipairs(list) do
        if e.left <= 0 then
          local who = (e.key == ns.charKey) and "" or (" on " .. ns.CharLabel(e.key))
          add(70, "Interface\\Icons\\Trade_Alchemy", e.name .. " is ready" .. who, "Crafting")
          break
        end
      end
    end
  end

  -- Mail about to expire.
  if ns.Inventory and ns.Inventory.MailList then
    local ok, list = pcall(ns.Inventory.MailList)
    if ok then
      for _, m in ipairs(list) do
        if m.expires and m.expires - time() < 3 * 86400 then
          local d = math.max(0, math.floor((m.expires - time()) / 86400))
          add(80, "Interface\\Icons\\INV_Letter_15", "Mail on " .. ns.CharLabel(m.key) .. " expires in " .. (d == 0 and "under a day" or (d .. (d == 1 and " day" or " days"))), "Characters")
          break
        end
      end
    end
  end

  -- Things worth selling.
  if ns.SellList and ns.SellList.Build then
    local ok, sl = pcall(ns.SellList.Build, ns.charKey)
    if ok and sl then
      if (sl.totalAH or 0) >= 500000 then
        add(50 + math.min(20, sl.totalAH / 1000000), "Interface\\Icons\\INV_Misc_Coin_02",
          #sl.ah .. " items to sell on the auction house, about " .. money(sl.totalAH), "sell")
      elseif (sl.totalVendor or 0) >= 100000 then
        add(30, "Interface\\Icons\\INV_Misc_Coin_04", "Vendor " .. #sl.vendor .. " items for " .. money(sl.totalVendor), "sell")
      end
    end
  end

  -- Gold goals behind pace.
  if ns.Goals and ns.Goals.List then
    local ok, list = pcall(ns.Goals.List)
    if ok then
      for _, d in ipairs(list) do
        if not d.done and d.needPerDay and not d.onTrack then
          local what = d.goal.note or money(d.goal.target)
          add(60, "Interface\\Icons\\INV_Misc_Coin_01", "Goal " .. what .. ": needs " .. money(d.needPerDay) .. " a day" ..
            (d.pace and d.pace > 0 and (", you make " .. money(d.pace)) or ""), "Goals")
          break
        end
      end
    end
  end

  -- Otherwise: go to your best farm.
  if ns.Segments and ns.Segments.BestFarm then
    local ok, best = pcall(ns.Segments.BestFarm)
    if ok and best then
      add(20, "Interface\\Icons\\INV_Pick_02", "Best farm: " .. best.zone .. " at " .. money(best.gph) .. "/h", "Farms")
    end
  end

  table.sort(moves, function(a, b) return a.score > b.score end)
  return moves
end

function Adv.Moves(fresh)
  if fresh or not cache or GetTime() - (cachedAt or 0) > CACHE_SECS then
    local ok, list = pcall(build)
    cache, cachedAt = ok and list or {}, GetTime()
  end
  return cache
end

function Adv.Best() return Adv.Moves()[1] end

-- Open the place in the ledger window where you act on a move.
function Adv.Go(move)
  local MW = ns.MainWindow
  if not (move and MW) then return end
  if move.tab == "sell" then
    MW.Show("Items")
    if MW.SetSellList then MW.SetSellList(true) MW.Refresh() end
  elseif move.tab then
    MW.Show(move.tab)
  end
end

---------------------------------------------------------------------------
-- Alert history
---------------------------------------------------------------------------
Adv.MAX_ALERTS = 50

function Adv.Record(icon, title, text)
  if not ns.db then return end
  local list = ns.db.alerts or {}
  ns.db.alerts = list
  table.insert(list, 1, { t = time(), icon = icon, title = title, text = text })
  for i = #list, Adv.MAX_ALERTS + 1, -1 do list[i] = nil end
  ns:Fire("ALERTS")
end

function Adv.Alerts() return (ns.db and ns.db.alerts) or {} end

function Adv.Unread()
  local seen = ns.db and ns.db.alertsSeen or 0
  local n = 0
  for _, a in ipairs(Adv.Alerts()) do if a.t > seen then n = n + 1 end end
  return n
end

function Adv.MarkRead()
  if not ns.db then return end
  ns.db.alertsSeen = time()
  ns:Fire("ALERTS")
end

function Adv.Clear()
  if not ns.db then return end
  ns.db.alerts = {}
  ns:Fire("ALERTS")
end
