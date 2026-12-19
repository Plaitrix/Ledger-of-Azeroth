-- Price trends: a daily snapshot of the auction price of the items you
-- loot, post, sell or watch, so Ledger can tell when a price is unusually
-- high (a good time to sell) or low.
--
-- Snapshots use your price source (TSM or Auctionator). They are taken a
-- little after login and when you close the auction house, since prices
-- are freshest after a scan. An item is followed for 45 days after you last
-- looted, posted, sold or watched it, with up to 600 items and 60 days each.
-- Until an item has 5 days of snapshots, TSM's 60-day price is used for the
-- comparison when TSM is installed.
local _, ns = ...
local time, date = ns.Time, ns.Date
local T = {}
ns.Trends = T

local KEEP_DAYS, FOLLOW_DAYS, MAX_ITEMS, MIN_POINTS, WINDOW = 60, 45, 600, 5, 30
T.HIGH, T.LOW = 0.20, -0.20
T.WINDOW = WINDOW

local function today() return math.floor(time() / 86400) end
T.Today = today

local function hist()
  ns.db.priceHist = ns.db.priceHist or {}
  return ns.db.priceHist
end
local function followed()
  ns.db.priceWatch = ns.db.priceWatch or {}
  return ns.db.priceWatch
end

-- Follow an item's price from today.
function T.Watch(id)
  if not (id and ns.db) or ns.IsSecret(id) then return end
  followed()[id] = today()
end

ns:Listen("LOOT_ITEM", function(e) if e and e.itemID then T.Watch(e.itemID) end end)
ns:Listen("SALE", function(s) if s then T.Watch(ns.ItemIDFromLink(s.link)) end end)

local lastRun
function T.Snapshot(now)
  if not ns.db then return end
  if not now and lastRun and GetTime() - lastRun < 300 then return end
  lastRun = GetTime()
  local d, H, F = today(), hist(), followed()
  for _, e in ipairs(ns.db.settings.track or {}) do if e.id then F[e.id] = d end end
  local ids = {}
  for id, last in pairs(F) do
    if d - last > FOLLOW_DAYS then F[id], H[id] = nil, nil else ids[#ids + 1] = id end
  end
  if #ids > MAX_ITEMS then
    table.sort(ids, function(a, b) return F[a] > F[b] end)
    for i = #ids, MAX_ITEMS + 1, -1 do F[ids[i]], H[ids[i]] = nil, nil ids[i] = nil end
  end
  for id in pairs(H) do if not F[id] then H[id] = nil end end
  local i = 0
  local function batch()
    for _ = 1, 60 do
      i = i + 1
      local id = ids[i]
      if not id then ns:Fire("TRENDS") return end
      local price = ns.Prices.Auction(ns.Prices.LinkFor(id))
      if type(price) == "number" and price > 0 then
        local h = H[id] or {}
        H[id] = h
        h[d] = math.floor(price + 0.5)
        for day in pairs(h) do if d - day > KEEP_DAYS then h[day] = nil end end
      end
    end
    if now then batch() else C_Timer.After(0.1, batch) end
  end
  batch()
end

ns:Listen("READY", function() C_Timer.After(20, function() T.Snapshot() end) end)
ns:On("AUCTION_HOUSE_CLOSED", function() C_Timer.After(3, function() T.Snapshot() end) end)

local function tsmHistorical(link)
  if not (ns.Prices.HasTSM() and TSM_API.ToItemString) then return end
  local ok, itemString = pcall(TSM_API.ToItemString, link)
  if not ok or not itemString then return end
  local ok2, v = pcall(TSM_API.GetCustomPriceValue, "dbhistorical", itemString)
  if ok2 and type(v) == "number" and v > 0 then return v end
end

-- Today's price against the average of the last 30 days of snapshots.
-- Returns change (0.25 = 25% higher), the average, today's price and where
-- the average came from ("days" or "TSM"); nil without enough data.
function T.Get(id, link)
  link = link or ns.Prices.LinkFor(id)
  local now = ns.Prices.Auction(link)
  if type(now) ~= "number" or now <= 0 then return nil end
  local h = id and hist()[id]
  local d = today()
  local sum, n = 0, 0
  for day, price in pairs(h or {}) do
    if day < d and d - day <= WINDOW then sum, n = sum + price, n + 1 end
  end
  if n >= MIN_POINTS then
    local base = sum / n
    return now / base - 1, base, now, "days", n
  end
  local base = tsmHistorical(link)
  if base then return now / base - 1, base, now, "TSM" end
end

-- Colored "+25%" and "high" / "low" when the change is big.
function T.Describe(change)
  if not change then return nil end
  local p = math.floor(change * 100 + (change >= 0 and 0.5 or -0.5))
  local text = (p >= 0 and "+" or "") .. p .. "%"
  if change >= T.HIGH then return "|cff40ff40" .. text .. "|r", "high" end
  if change <= T.LOW then return "|cffff6060" .. text .. "|r", "low" end
  return "|cffcccccc" .. text .. "|r", nil
end

-- The snapshots of an item, oldest first: { { day, price } }.
function T.Points(id)
  local out = {}
  for day, price in pairs(hist()[id] or {}) do out[#out + 1] = { day, price } end
  table.sort(out, function(a, b) return a[1] < b[1] end)
  return out
end
