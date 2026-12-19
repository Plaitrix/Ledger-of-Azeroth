-- Sales: auction house sales (from "Auction successful" mail invoices) and
-- items sold to vendors. Feeds "highest sold item" and the Sales tab.
--
-- The mail functions used here (GetInboxInvoiceInfo, TakeInboxMoney,
-- AutoLootMailItem) are older globals that /api does not list. C_Mail only
-- holds a few newer helpers, so we hook the globals and skip them if absent.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Sales = {}
ns.Sales = Sales

---------------------------------------------------------------------------
-- Item names -> item IDs. AH sale mail only gives the item's name, so we
-- remember the ID of every item we see (loot, bags, posted and owned
-- auctions) to show the icon and tooltip for those sales.
---------------------------------------------------------------------------
function Sales.Learn(link)
  if type(link) ~= "string" or not ns.db then return end
  local id = ns.ItemIDFromLink(link)
  local name = id and ns.GetItemInfo(link)
  if type(name) == "string" and not ns.IsSecret(name) then ns.db.itemNames[name] = id end
end

function Sales.Resolve(name)
  if type(name) ~= "string" or not ns.db then return end
  local id = ns.db.itemNames[name]
  if id then return ns.Prices.LinkFor(id) end
  local link = select(2, ns.GetItemInfo(name)) -- works when the item is cached
  if type(link) == "string" and link:find("item:") then
    Sales.Learn(link)
    return link
  end
end

-- Fill in a missing link on a saved sale.
local function withLink(sale)
  if not sale.link and sale.name then sale.link = Sales.Resolve(sale.name) end
  return sale
end

local function scanBags()
  if not (C_Container and C_Container.GetContainerNumSlots) then return end
  for bag = 0, 4 do
    for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if info and info.hyperlink then Sales.Learn(info.hyperlink) end
    end
  end
end
ns:On("MAIL_SHOW", scanBags)
ns:On("AUCTION_HOUSE_SHOW", scanBags)
ns:Listen("LOOT_ITEM", function(entry) Sales.Learn(entry.link) end)

-- Items you post, and the auctions you already own.
if C_AuctionHouse then
  local function fromLocation(loc)
    if loc and C_Item and C_Item.GetItemLink then
      local ok, link = pcall(C_Item.GetItemLink, loc)
      if ok then Sales.Learn(link) end
    end
  end
  if C_AuctionHouse.PostItem then ns.Hook(C_AuctionHouse, "PostItem", fromLocation) end
  if C_AuctionHouse.PostCommodity then ns.Hook(C_AuctionHouse, "PostCommodity", fromLocation) end
end
ns:On("OWNED_AUCTIONS_UPDATED", function()
  if not (C_AuctionHouse and C_AuctionHouse.GetOwnedAuctions) then return end
  local ok, list = pcall(C_AuctionHouse.GetOwnedAuctions)
  if not ok or type(list) ~= "table" then return end
  for _, a in ipairs(list) do Sales.Learn(a.itemLink) end
end)

local function addSale(sale)
  local list = ns.db.sales
  table.insert(list, 1, sale)
  while #list > 2000 do table.remove(list) end
  ns:Fire("SALE", sale)
end
Sales.Add = addSale -- the simulator sells through here too

-- Called after the player takes money from mail #index (the mail's data is
-- still readable right after the call; the server removes it later).
local handled = {}
local function onTakeMail(index)
  if not GetInboxInvoiceInfo then return end
  -- invoiceType, itemName, playerName, bid, buyout, deposit, consignment, moneyDelay, etaHour, etaMin, count, commerceAuction
  local invoiceType, itemName, buyer, bid, _, deposit, consignment, _, _, _, count = GetInboxInvoiceInfo(index)
  if invoiceType ~= "seller" or not itemName then return end
  local _, _, sender, subject, money, _, daysLeft = GetInboxHeaderInfo(index)
  if type(count) ~= "number" or count < 1 then
    -- fallback: the subject reads "Auction successful: Copper Ore (35)"
    count = type(subject) == "string" and tonumber(subject:match("%((%d+)%)%s*$")) or 1
  end
  -- The same mail can be taken twice in a moment (money, then the item, or
  -- by a mail addon). Two sales of the same item at the same price are two
  -- mails, though: they were sent at different times, or sit at another
  -- place in the inbox.
  local key = tostring(subject) .. tostring(money) .. tostring(itemName)
  local sent = (type(daysLeft) == "number" and not ns.IsSecret(daysLeft)) and (daysLeft * 86400) or nil
  local now = GetTime()
  local last = handled[key]
  if last and now - last.at < 5 and last.index == index and (not sent or not last.sent or math.abs(sent - last.sent) < 6) then return end
  handled[key] = { at = now, index = index, sent = sent }
  if money and money > 0 and ns.Ledger then
    deposit = math.min(deposit or 0, money)
    ns.Ledger.Expect(money, "ahsale", { ahsale = money - deposit, ahrefund = deposit })
    ns.Ledger.Note("ahcut", consignment)
  end
  -- When it sold: auction house mail is sent at the sale and lasts 30 days.
  local soldAt
  if type(daysLeft) == "number" and not ns.IsSecret(daysLeft) and daysLeft >= 0 and daysLeft <= 30 then
    soldAt = time() - math.floor((30 - daysLeft) * 86400)
  end
  addSale({
    t = time(), kind = "auction", char = ns.charKey,
    name = itemName, link = Sales.Resolve(itemName), qty = count, gross = bid or money or 0, net = money or 0,
    cut = consignment or 0, buyer = buyer, soldAt = soldAt,
  })
end

if TakeInboxMoney then ns.Hook("TakeInboxMoney", onTakeMail) end
if AutoLootMailItem then ns.Hook("AutoLootMailItem", onTakeMail) end

-- Vendor sales: an item used from the bags while a merchant is open is sold.
-- (GUESS: the bag slot still holds the item right after the call, since the
-- server confirms the sale a moment later.)
local merchantOpen = false
ns:On("MERCHANT_SHOW", function() merchantOpen = true end)
ns:On("MERCHANT_CLOSED", function() merchantOpen = false end)

local function onUseItem(bag, slot)
  if not merchantOpen or not C_Container then return end
  local info = C_Container.GetContainerItemInfo(bag, slot)
  if not info or not info.hyperlink or info.hasNoValue then return end
  local sell = ns.Prices.Vendor(info.hyperlink)
  if not sell then return end
  Sales.Learn(info.hyperlink)
  local qty = info.stackCount or 1
  addSale({
    t = time(), kind = "vendor", char = ns.charKey,
    link = info.hyperlink, name = (ns.GetItemInfo(info.hyperlink)), qty = qty,
    gross = sell * qty, net = sell * qty,
  })
end
if C_Container and C_Container.UseContainerItem then
  ns.Hook(C_Container, "UseContainerItem", onUseItem)
end

-- Buying an item back from the vendor undoes its sale.
local function onBuyback(index)
  if not GetBuybackItemLink then return end
  local link = GetBuybackItemLink(index)
  local id = ns.ItemIDFromLink(link)
  if not id then return end
  local list = ns.db.sales
  for i = 1, math.min(#list, 50) do
    local s = list[i]
    if s.kind == "vendor" and ns.ItemIDFromLink(s.link) == id then
      table.remove(list, i)
      s.boughtBack = true -- listeners take it back out (see FarmLots)
      ns:Fire("SALE", s)
      return
    end
  end
end
if BuybackItem then ns.Hook("BuybackItem", onBuyback) end

-- Highest single sale, optionally only since time t.
function Sales.Highest(kind, since)
  local best
  local who = ns.ViewKey()
  for _, s in ipairs(ns.db.sales) do
    if s.char == who and (not kind or s.kind == kind) and (not since or s.t >= since) then
      if not best or s.gross > best.gross then best = s end
    end
  end
  return best and withLink(best)
end

-- Totals per item name: { name, link, qty, gross, count } sorted by gross.
function Sales.ByItem(since)
  local map = {}
  local who = ns.ViewKey()
  for _, s in ipairs(ns.db.sales) do
    if s.char == who and (not since or s.t >= since) then
      withLink(s)
      local r = map[s.name or "?"]
      if not r then r = { name = s.name or "?", link = s.link, qty = 0, gross = 0, count = 0 } map[r.name] = r end
      r.qty = r.qty + (s.qty or 1)
      r.gross = r.gross + (s.gross or 0)
      r.count = r.count + 1
      r.link = r.link or s.link
    end
  end
  local arr = {}
  for _, r in pairs(map) do arr[#arr + 1] = r end
  table.sort(arr, function(a, b) return a.gross > b.gross end)
  return arr
end
