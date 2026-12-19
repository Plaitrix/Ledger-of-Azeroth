-- Flips: items bought on the auction house and sold there again.
--
-- Buys are read from the "Auction won" mail (its invoice gives the item,
-- the amount and the price paid) when you take the item out. Sales come
-- from the Sales module. A sale uses up the oldest buys of that item first,
-- and the difference is the flip's profit. Buys that are never sold on the
-- auction house simply stay in the "not sold yet" list until you drop them.
local _, ns = ...
local time, date = ns.Time, ns.Date
local F = {}
ns.Flips = F

local function store()
  local f = ns.db.flips
  f.lots = f.lots or {}   -- [item name] = array of { t, qty, unit (copper each), char }, oldest first
  f.done = f.done or {}   -- newest first: { t, name, link, qty, cost, sold, profit, char, days }
  return f
end

local function enabled() return ns.db and ns.db.settings.flipTrack ~= false end

-- A buy: qty of an item for a total price (copper).
function F.Bought(name, qty, total, when)
  if not enabled() or type(name) ~= "string" or not total or total <= 0 then return end
  qty = (type(qty) == "number" and qty >= 1) and qty or 1
  local lots = store().lots
  lots[name] = lots[name] or {}
  table.insert(lots[name], { t = when or time(), qty = qty, unit = total / qty, char = ns.charKey })
  ns:Fire("FLIPS")
end

-- An auction sale: match it against the oldest buys of the same item.
function F.Sold(sale)
  if not enabled() or not sale or sale.kind ~= "auction" or not sale.name then return end
  local f = store()
  local lots = f.lots[sale.name]
  if not lots or #lots == 0 then return end
  local qty = sale.qty or 1
  local each = ((sale.gross or 0) - (sale.cut or 0)) / qty -- what one item brought in, after the AH cut
  local used, cost, first = 0, 0, nil
  while used < qty and lots[1] do
    local lot = lots[1]
    local take = math.min(lot.qty, qty - used)
    used, cost = used + take, cost + take * lot.unit
    first = first or lot.t
    lot.qty = lot.qty - take
    if lot.qty <= 0 then table.remove(lots, 1) end
  end
  if #lots == 0 then f.lots[sale.name] = nil end
  if used == 0 then return end
  local sold = each * used
  table.insert(f.done, 1, {
    t = sale.t or time(), name = sale.name, link = sale.link, qty = used,
    cost = math.floor(cost + 0.5), sold = math.floor(sold + 0.5), profit = math.floor(sold - cost + 0.5),
    char = sale.char or ns.charKey, days = first and math.max(((sale.t or time()) - first) / 86400, 0) or nil,
  })
  while #f.done > 1000 do table.remove(f.done) end
  ns:Fire("FLIPS")
end
ns:Listen("SALE", function(sale) F.Sold(sale) end)

-- Buys still waiting for a sale: { name, link, qty, cost, t (oldest) }, biggest first.
function F.Open()
  local out = {}
  for name, lots in pairs(store().lots) do
    local qty, cost, oldest = 0, 0, nil
    for _, lot in ipairs(lots) do
      qty, cost = qty + lot.qty, cost + lot.qty * lot.unit
      if not oldest or lot.t < oldest then oldest = lot.t end
    end
    if qty > 0 then
      out[#out + 1] = { name = name, link = ns.Sales and ns.Sales.Resolve(name), qty = qty, cost = math.floor(cost + 0.5), t = oldest }
    end
  end
  table.sort(out, function(a, b) return a.cost > b.cost end)
  return out
end

-- Drop the open buys of an item (you used it, or it was never a flip).
function F.Forget(name)
  if ns.Undo then ns.Undo.Keep("Forgot a flip", { store().lots }, { "FLIPS" }) end
  store().lots[name] = nil
  ns:Fire("FLIPS")
end

function F.Done() return store().done end

-- Totals: all time and since a timestamp.
function F.Summary(since)
  local s = { count = 0, profit = 0, cost = 0, sold = 0, open = 0, wins = 0 }
  for _, d in ipairs(store().done) do
    if not since or d.t >= since then
      s.count, s.profit, s.cost, s.sold = s.count + 1, s.profit + d.profit, s.cost + d.cost, s.sold + d.sold
      if d.profit > 0 then s.wins = s.wins + 1 end
    end
  end
  for _, o in ipairs(F.Open()) do s.open = s.open + o.cost end
  return s
end

---------------------------------------------------------------------------
-- Reading buys from mail
---------------------------------------------------------------------------
local handled = {}
local function onTakeItem(index)
  if not (GetInboxInvoiceInfo and enabled()) then return end
  -- invoiceType, itemName, playerName, bid, buyout, deposit, consignment, moneyDelay, etaHour, etaMin, count
  local invoiceType, itemName, _, bid, _, _, _, _, _, _, count = GetInboxInvoiceInfo(index)
  if invoiceType ~= "buyer" or type(itemName) ~= "string" then return end
  if ns.IsSecret(bid) or type(bid) ~= "number" or bid <= 0 then return end
  local subject, daysLeft
  if GetInboxHeaderInfo then
    local h = { GetInboxHeaderInfo(index) }
    subject, daysLeft = h[4], h[7]
  end
  if type(count) ~= "number" or count < 1 then
    count = type(subject) == "string" and tonumber(subject:match("%((%d+)%)%s*$")) or 1
  end
  -- The same mail can be clicked more than once (full bags, double click).
  local key = itemName .. ":" .. bid .. ":" .. count .. ":" .. tostring(daysLeft)
  if handled[key] and GetTime() - handled[key] < 30 then return end
  handled[key] = GetTime()
  F.Bought(itemName, count, bid)
end
if TakeInboxItem then ns.Hook("TakeInboxItem", onTakeItem) end
if AutoLootMailItem then ns.Hook("AutoLootMailItem", onTakeItem) end
