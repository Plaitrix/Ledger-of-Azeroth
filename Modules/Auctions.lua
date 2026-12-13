-- Auctions: every auction you post and how it ended (sold, expired or
-- cancelled). Feeds the posting history, the auction insights (how much of
-- what you post sells, how fast, the deposits you lose and which auction
-- length works best) and the history lines on item tooltips.
--
-- Posting: C_AuctionHouse.PostItem / PostCommodity (and their Confirm
-- versions, used after a price warning) are hooked. The item, amount,
-- price, length and deposit wait in a short queue until the game says the
-- auction was created (AUCTION_HOUSE_AUCTION_CREATED, with its auction ID).
-- A post the game never confirms (it failed, or the warning was declined)
-- drops out of the queue after a minute.
--
-- Endings:
--   sold       the "Auction successful" mail (the Sales module fires SALE),
--              matched to your oldest open auctions of that item; while you
--              are online the game's "sold" notice gives the exact time
--   expired    AUCTION_HOUSE_AUCTIONS_EXPIRED while online, the "Auction
--              expired" mail, or the auction's time running out
--   cancelled  AUCTION_CANCELED, or the CancelAuction call
local _, ns = ...
local A = {}
ns.Auctions = A

-- Auction length in hours by the game's duration index (Forever: 2, 8, 24).
A.HOURS = { 2, 8, 24 }
local KEEP = 3000          -- records kept (oldest dropped first)
local GRACE = 10 * 60      -- after an auction's time is up, wait this long before calling it expired
local QUEUE_SECS = 60      -- unconfirmed posts are dropped after this long
local DEPOSIT = { [2] = 0.05, [8] = 0.20, [24] = 0.60 }

local function store()
  ns.db.auctions = ns.db.auctions or {}
  return ns.db.auctions
end

function A.All() return store() end

local function hoursOf(duration)
  return A.HOURS[tonumber(duration) or 0] or 24
end

-- Forever's deposit when the game cannot tell us: a share of the vendor
-- price per item, at least 1 copper.
local function depositGuess(link, hours, qty)
  local vendor = ns.Prices.Vendor(link) or 0
  if vendor <= 0 then return 0 end
  return math.max(1, math.floor(vendor * (DEPOSIT[hours] or 0.20))) * qty
end

local function itemFrom(loc)
  if not (loc and C_Item) then return end
  local id, link
  if C_Item.GetItemID then
    local ok, v = pcall(C_Item.GetItemID, loc)
    if ok and type(v) == "number" and not ns.IsSecret(v) then id = v end
  end
  if C_Item.GetItemLink then
    local ok, v = pcall(C_Item.GetItemLink, loc)
    if ok and type(v) == "string" and not ns.IsSecret(v) then link = v end
  end
  id = id or ns.ItemIDFromLink(link)
  return id, link
end

---------------------------------------------------------------------------
-- Posting
---------------------------------------------------------------------------
local queue = {}
A.queue = queue

local function prune()
  local now = GetTime()
  for i = #queue, 1, -1 do
    if now - queue[i].at > QUEUE_SECS then table.remove(queue, i) end
  end
end

-- One call to post. Items (gear and the like) are posted as one auction per
-- item; commodities (ore, herbs, cloth...) as one auction for the amount.
local function queuePost(loc, duration, quantity, unit, bid, commodity)
  if ns.db and ns.db.settings.auctionTrack == false then return end
  local id, link = itemFrom(loc)
  if not id then return end
  quantity = math.max(math.floor(tonumber(quantity) or 1), 1)
  unit = tonumber(unit) or 0
  local hours = hoursOf(duration)
  prune()
  -- A confirm after the game's price warning repeats the same post.
  for _, p in ipairs(queue) do
    if p.item == id and p.total == quantity and p.unit == unit and p.hours == hours then p.at = GetTime() return end
  end
  local deposit
  if C_AuctionHouse then
    local ok, v
    if commodity and C_AuctionHouse.CalculateCommodityDeposit then
      ok, v = pcall(C_AuctionHouse.CalculateCommodityDeposit, id, duration, quantity)
    elseif not commodity and C_AuctionHouse.CalculateItemDeposit then
      ok, v = pcall(C_AuctionHouse.CalculateItemDeposit, loc, duration, quantity)
    end
    if ok and type(v) == "number" and not ns.IsSecret(v) then deposit = v end
  end
  link = link or ns.Prices.LinkFor(id)
  deposit = deposit or depositGuess(link, hours, quantity)
  local name = ns.GetItemInfo(link)
  local count = commodity and 1 or quantity
  queue[#queue + 1] = {
    item = id, link = link, name = type(name) == "string" and not ns.IsSecret(name) and name or nil,
    total = quantity, per = commodity and quantity or 1, count = count,
    unit = unit, bid = (tonumber(bid) or 0) > 0 and tonumber(bid) or nil,
    hours = hours, depositEach = deposit / count, at = GetTime(), commodity = commodity and true or nil,
  }
  if ns.Trends then ns.Trends.Watch(id) end
end

if C_AuctionHouse then
  local function item(loc, duration, quantity, bid, buyout) queuePost(loc, duration, quantity, buyout, bid, false) end
  local function commodity(loc, duration, quantity, unitPrice) queuePost(loc, duration, quantity, unitPrice, nil, true) end
  if C_AuctionHouse.PostItem then ns.Hook(C_AuctionHouse, "PostItem", item) end
  if C_AuctionHouse.ConfirmPostItem then ns.Hook(C_AuctionHouse, "ConfirmPostItem", item) end
  if C_AuctionHouse.PostCommodity then ns.Hook(C_AuctionHouse, "PostCommodity", commodity) end
  if C_AuctionHouse.ConfirmPostCommodity then ns.Hook(C_AuctionHouse, "ConfirmPostCommodity", commodity) end
end

local function nextId()
  ns.db.auctionSeq = (ns.db.auctionSeq or 0) + 1
  return ns.db.auctionSeq
end

local function byAid(aid)
  if not aid then return end
  for _, r in ipairs(store()) do if r.aid == aid then return r end end
end

-- The game created an auction: the oldest waiting post becomes a record.
function A.Created(aid)
  prune()
  local p = queue[1]
  if not p then return end
  local known = aid and byAid(aid)
  if known and not known.imported then return end
  local rec = {
    id = nextId(), aid = aid, char = ns.charKey, item = p.item, name = p.name, link = p.link,
    qty = p.per, left = p.per, sold = 0, net = 0, unit = p.unit, bid = p.bid, hours = p.hours,
    deposit = math.floor(p.depositEach + 0.5), t = time(), status = "active",
  }
  local list = store()
  if known then
    -- Seen in your auction list first: fill in what the post told us.
    for k, v in pairs(rec) do if k ~= "id" then known[k] = v end end
    known.imported, known.ends = nil, nil
    rec = known
  else
    table.insert(list, 1, rec)
    while #list > KEEP do table.remove(list) end
  end
  p.count = p.count - 1
  if p.count <= 0 then table.remove(queue, 1) end
  ns:Fire("AUCTIONS", rec)
  return rec
end

local sawCreated = false
ns:On("AUCTION_HOUSE_AUCTION_CREATED", function(_, aid)
  sawCreated = true
  A.Created(ns.Safe(aid))
end)
-- Backup in case the game never sends the event above: its "Auction
-- created." system message. Only used while the event has not been seen.
if type(ERR_AUCTION_STARTED) == "string" then
  ns:On("CHAT_MSG_SYSTEM", function(_, msg)
    if sawCreated or #queue == 0 or ns.IsSecret(msg) or msg ~= ERR_AUCTION_STARTED then return end
    C_Timer.After(0.5, function() if not sawCreated then A.Created(nil) end end)
  end)
end
-- A failed post: forget the newest one that is still waiting.
ns:On("AUCTION_HOUSE_POST_ERROR", function()
  local p = queue[#queue]
  if p and GetTime() - p.at < 5 then table.remove(queue) end
end)
ns:On("AUCTION_MULTISELL_FAILURE", function()
  for i = #queue, 1, -1 do if queue[i].count > 1 then table.remove(queue, i) break end end
end)

---------------------------------------------------------------------------
-- Endings
---------------------------------------------------------------------------
local function endOf(r) return r.ends or (r.t + (r.hours or 24) * 3600) end
A.EndOf = endOf

local function finish(r, status, when)
  r.status, r.guess = status, nil
  r.ended = when or time()
  ns:Fire("AUCTIONS", r)
end

-- Auctions whose time ran out are called expired (a sale mail can still
-- turn them into sold later, if the item sold just before the end).
function A.Refresh()
  local now = time()
  for _, r in ipairs(store()) do
    if r.status == "active" and now > endOf(r) + GRACE then
      r.status, r.guess, r.ended = "expired", true, endOf(r)
    end
  end
end

local function sameItem(r, name, id)
  if id and r.item then return r.item == id end
  return name ~= nil and r.name == name
end

-- A sale (from the Sales module): use up the oldest open auctions of that
-- item on that character. Returns how many items were matched.
function A.Sold(sale)
  if not sale or sale.kind ~= "auction" then return 0 end
  local qty = sale.qty or 1
  local each = ((sale.gross or 0) - (sale.cut or 0)) / math.max(qty, 1)
  local id = ns.ItemIDFromLink(sale.link)
  local char = sale.char or ns.charKey
  local when = sale.soldAt or sale.t or time()
  local list = store()
  local matched = 0
  -- First auctions the game told us sold (while you were online), then
  -- auctions that were up when it sold, then any open one.
  for pass = 0, 2 do
    for i = #list, 1, -1 do
      if qty <= 0 then break end
      local r = list[i]
      -- (An auction found in your list was posted before we saw it: any
      -- time before its end fits.)
      if r.char == char and r.left > 0 and (r.status == "active" or (r.status == "expired" and r.guess))
        and sameItem(r, sale.name, id)
        and ((pass == 0 and r.liveSold ~= nil)
          or (pass == 1 and (r.imported or r.t <= when + 300) and when <= endOf(r) + 7200)
          or (pass == 2 and (r.imported or r.t <= when + 86400))) then
        local take = math.min(r.left, qty)
        r.left, r.sold, qty, matched = r.left - take, r.sold + take, qty - take, matched + take
        r.net = (r.net or 0) + math.floor(each * take + 0.5)
        -- Sold time: the game's notice when you were online, else the mail's date.
        r.soldAt = r.liveSold or math.min(math.max(when, r.t), endOf(r))
        r.liveSold = nil
        if r.left == 0 then r.status, r.guess, r.ended = "sold", nil, r.soldAt end
      end
    end
  end
  if matched > 0 then ns:Fire("AUCTIONS") end
  return matched
end
ns:Listen("SALE", function(sale) A.Sold(sale) end)

-- The mail for an auction that ended without selling (the rest of it, for
-- a partly sold one). An auction already marked as ended that way takes
-- the mail first, so another open auction of the same item is not touched.
function A.Ended(name, status, when, id)
  local list = store()
  for i = #list, 1, -1 do
    local r = list[i]
    if r.char == ns.charKey and r.status == status and not r.mailed and sameItem(r, name, id) then
      r.mailed, r.guess = true, nil
      ns:Fire("AUCTIONS", r)
      return r
    end
  end
  for i = #list, 1, -1 do
    local r = list[i]
    if r.char == ns.charKey and r.status == "active" and r.left > 0 and sameItem(r, name, id) then
      finish(r, status, when and math.min(when, time()) or nil)
      r.mailed = true
      return r
    end
  end
end

ns:On("AUCTION_HOUSE_AUCTIONS_EXPIRED", function(_, aid)
  local r = byAid(ns.Safe(aid))
  if r and r.left > 0 and (r.status == "active" or r.guess) then finish(r, "expired") end
end)
ns:On("AUCTION_CANCELED", function(_, aid)
  local r = byAid(ns.Safe(aid))
  if r and r.status ~= "sold" and r.status ~= "cancelled" then finish(r, "cancelled") end
end)
if C_AuctionHouse and C_AuctionHouse.CancelAuction then
  ns.Hook(C_AuctionHouse, "CancelAuction", function(aid)
    local r = byAid(aid)
    if not r then return end
    if C_AuctionHouse.GetCancelCost then
      local ok, cost = pcall(C_AuctionHouse.GetCancelCost, aid)
      if ok and type(cost) == "number" and not ns.IsSecret(cost) and cost > 0 then r.fee = cost end
    end
  end)
end

-- The game's notices while you are online: "sold" gives the exact time.
ns:On("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", function(_, notice, _, aid)
  local N = Enum and Enum.AuctionHouseNotification
  local r = byAid(ns.Safe(aid))
  if not r then return end
  if notice == ((N and N.AuctionSold) or 4) then
    r.liveSold = time()
  elseif notice == ((N and N.AuctionExpired) or 5) and r.left > 0 and (r.status == "active" or r.guess) then
    finish(r, "expired")
  end
end)

-- "Auction expired: X" and "Auction cancelled: X" mails bring the item back.
local function subjectPattern(fmt, fallback)
  fmt = type(fmt) == "string" and fmt:find("%%s") and fmt or fallback
  local p = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)")
  return "^" .. p .. "$"
end
local EXPIRED = subjectPattern(AUCTION_EXPIRED_MAIL_SUBJECT, "Auction expired: %s")
local CANCELLED = subjectPattern(AUCTION_REMOVED_MAIL_SUBJECT, "Auction cancelled: %s")
A.EXPIRED, A.CANCELLED = EXPIRED, CANCELLED

local seen = {}
local function onTakeItem(index)
  if not GetInboxHeaderInfo then return end
  local _, _, _, subject, _, _, daysLeft = GetInboxHeaderInfo(index)
  if type(subject) ~= "string" or ns.IsSecret(subject) then return end
  local status, name = "expired", subject:match(EXPIRED)
  if not name then status, name = "cancelled", subject:match(CANCELLED) end
  if not name then return end
  name = name:gsub("%s*%(%d+%)%s*$", "")
  local key = subject .. ":" .. tostring(daysLeft)
  if seen[key] and GetTime() - seen[key] < 30 then return end
  seen[key] = GetTime()
  A.Refresh()
  -- The mail is dated when the auction ended (mail from the auction house
  -- lasts 30 days).
  local when
  if type(daysLeft) == "number" and daysLeft >= 0 and daysLeft <= 30 then when = time() - math.floor((30 - daysLeft) * 86400) end
  A.Ended(name, status, when)
end
if TakeInboxItem then ns.Hook("TakeInboxItem", onTakeItem) end
if AutoLootMailItem then ns.Hook("AutoLootMailItem", onTakeItem) end

-- Your auction list at the auction house. An auction we saw posted but
-- without its ID (when the created event did not come) gets its ID here.
-- Auctions we never saw posted (from before this version) are kept
-- quietly, so their sales are not matched to newer auctions. They stay out
-- of the history and insights.
local function withoutId(id, qty)
  local list = store()
  for i = #list, 1, -1 do
    local r = list[i]
    if not r.aid and r.char == ns.charKey and r.item == id and r.left == qty
      and (r.status == "active" or (r.status == "expired" and r.guess)) then return r end
  end
end

ns:On("OWNED_AUCTIONS_UPDATED", function()
  if not (ns.db and C_AuctionHouse and C_AuctionHouse.GetOwnedAuctions) then return end
  local ok, owned = pcall(C_AuctionHouse.GetOwnedAuctions)
  if not ok or type(owned) ~= "table" then return end
  local now, list, added = time(), store(), false
  for _, a in ipairs(owned) do
    local aid = type(a) == "table" and ns.Safe(a.auctionID)
    local status = type(a) == "table" and ns.Safe(a.status)
    -- Up (0) or sold and waiting in the mail (1).
    if aid and (status == 0 or status == 1) and not byAid(aid) then
      local id = a.itemKey and ns.Safe(a.itemKey.itemID)
      local qty = ns.Safe(a.quantity) or 1
      local seen = withoutId(id, qty)
      if seen then
        seen.aid = aid
      else
        local link = ns.Safe(a.itemLink)
        link = type(link) == "string" and link or (id and ns.Prices.LinkFor(id))
        local name = link and ns.GetItemInfo(link)
        table.insert(list, 1, {
          id = nextId(), aid = aid, char = ns.charKey, item = id, link = link,
          name = type(name) == "string" and not ns.IsSecret(name) and name or nil,
          qty = qty, left = qty, sold = 0, net = 0, hours = 24, t = now,
          ends = now + (ns.Safe(a.timeLeftSeconds) or 0), status = "active", imported = true,
        })
      end
      added = true
    end
  end
  while #list > KEEP do table.remove(list) end
  if added then ns:Fire("AUCTIONS") end
end)

ns:Listen("READY", function() A.Refresh() end)
ns:On("AUCTION_HOUSE_SHOW", function() A.Refresh() end)

---------------------------------------------------------------------------
-- Views and insights
---------------------------------------------------------------------------
-- Records of a character (nil = all), newest first; optional since.
function A.List(char, since)
  A.Refresh()
  local out = {}
  for _, r in ipairs(store()) do
    if not r.imported and (not char or r.char == char) and (not since or r.t >= since) then out[#out + 1] = r end
  end
  return out
end

function A.Active(char)
  local out = {}
  for _, r in ipairs(A.List(char)) do if r.status == "active" then out[#out + 1] = r end end
  return out
end

-- Deposit lost on an auction: all of it unless it sold, in proportion for
-- a partly sold one, nothing while it is still up.
function A.DepositLost(r)
  if r.status == "active" or r.status == "sold" then return 0 end
  return math.floor((r.deposit or 0) * (r.left or 0) / math.max(r.qty or 1, 1) + 0.5)
end

-- Totals over a set of records.
function A.Sum(recs)
  local s = { posts = 0, active = 0, ended = 0, sold = 0, expired = 0, cancelled = 0, partly = 0,
    qty = 0, soldQty = 0, endedQty = 0, net = 0, deposits = 0, lost = 0, fees = 0, sellSecs = 0, sellN = 0 }
  for _, r in ipairs(recs) do
    s.posts = s.posts + 1
    s.deposits = s.deposits + (r.deposit or 0)
    s.fees = s.fees + (r.fee or 0)
    s.net = s.net + (r.net or 0)
    s.soldQty = s.soldQty + (r.sold or 0)
    s.qty = s.qty + (r.qty or 0)
    if r.status == "active" then s.active = s.active + 1 else
      s.ended = s.ended + 1
      s.endedQty = s.endedQty + (r.qty or 0)
      s[r.status] = (s[r.status] or 0) + 1
      if r.status ~= "sold" and (r.sold or 0) > 0 then s.partly = s.partly + 1 end
      s.lost = s.lost + A.DepositLost(r)
    end
    if r.soldAt and (r.sold or 0) > 0 then
      s.sellSecs, s.sellN = s.sellSecs + math.max(r.soldAt - r.t, 0), s.sellN + 1
    end
  end
  -- Share of the items in finished auctions that sold.
  local endedSold = 0
  for _, r in ipairs(recs) do if r.status ~= "active" then endedSold = endedSold + (r.sold or 0) end end
  s.rate = s.endedQty > 0 and endedSold / s.endedQty or nil
  s.avgSecs = s.sellN > 0 and s.sellSecs / s.sellN or nil
  return s
end

-- Per auction length: { hours, sum } for the lengths you used.
function A.ByHours(recs)
  local by = {}
  for _, r in ipairs(recs) do
    by[r.hours] = by[r.hours] or {}
    table.insert(by[r.hours], r)
  end
  local out = {}
  for _, h in ipairs(A.HOURS) do
    if by[h] then out[#out + 1] = { hours = h, sum = A.Sum(by[h]) } end
  end
  return out
end

-- The auction length that brought in the most per item listed, once each
-- length has at least `min` finished auctions: what sells, after the
-- deposits lost on what did not.
function A.BestHours(recs, min)
  min = min or 3
  local best, bestValue
  for _, b in ipairs(A.ByHours(recs)) do
    local s = b.sum
    if s.ended >= min and s.endedQty > 0 then
      local value = (s.net - s.lost - s.fees) / s.endedQty
      if not bestValue or value > bestValue then best, bestValue = b.hours, value end
    end
  end
  return best
end

-- Per item: { key, name, link, item, recs, sum }, most posted first.
function A.ByItem(recs)
  local map, out = {}, {}
  for _, r in ipairs(recs) do
    local key = r.item or r.name or "?"
    local e = map[key]
    if not e then
      e = { key = key, name = r.name, link = r.link, item = r.item, recs = {} }
      map[key] = e
      out[#out + 1] = e
    end
    e.recs[#e.recs + 1] = r
  end
  for _, e in ipairs(out) do e.sum = A.Sum(e.recs) end
  table.sort(out, function(a, b)
    if a.sum.posts ~= b.sum.posts then return a.sum.posts > b.sum.posts end
    return (a.name or "") < (b.name or "")
  end)
  return out
end

-- Account-wide numbers for one item (tooltips).
function A.ForItem(id, name)
  local recs = {}
  for _, r in ipairs(store()) do
    if not r.imported and ((id and r.item == id) or (not id and name and r.name == name)) then recs[#recs + 1] = r end
  end
  if #recs == 0 then return nil end
  A.Refresh()
  return A.Sum(recs), recs
end

-- Short text for an auction's result.
function A.ResultText(r)
  if r.status == "active" then
    local left = endOf(r) - time()
    return "|cff6fa8dcup|r" .. (left > 0 and (", " .. ns.FormatDuration(left) .. " left") or "")
  elseif r.status == "sold" then
    return "|cff66dd66sold|r"
  elseif r.status == "cancelled" then
    return "|cffaaaaaacancelled|r"
  end
  if (r.sold or 0) > 0 then return "|cffffd040" .. r.sold .. " of " .. r.qty .. " sold|r" end
  return "|cffff8060expired|r"
end

function A.Forget(char)
  local list = store()
  for i = #list, 1, -1 do if not char or list[i].char == char then table.remove(list, i) end end
  wipe(queue)
  ns:Fire("AUCTIONS")
end
