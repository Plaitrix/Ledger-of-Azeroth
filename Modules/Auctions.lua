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
--   sold       right away from the game's notice while you are online ("A
--              buyer has been found for your auction of X"), or "sold" in
--              your auction list; its gold then waits in the mail. Sales
--              made while you were offline come from the "Auction
--              successful" mail (the Sales module fires SALE), matched to
--              your oldest open auctions of that item.
--   expired    AUCTION_HOUSE_AUCTIONS_EXPIRED or the expired notice while
--              online, the "Auction expired" mail, or the auction's time
--              running out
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

local function isOpen(r) return r.left > 0 and (r.status == "active" or (r.status == "expired" and r.guess)) end

---------------------------------------------------------------------------
-- Sold, gold on its way. The game's notice while you are online ("A buyer
-- has been found for your auction of X") or your auction list says an
-- auction sold before its gold reaches the mail. Those items count as sold
-- right away: pend of them, pendNet about what they bring after the cut.
-- The sale mail then brings the real amount. When the notice cannot say
-- how many of a stack sold, all of it is counted (pendGuess) and the mail,
-- the expired mail or your auction list settles it.
---------------------------------------------------------------------------
local function cut() return ns.SellHint and ns.SellHint.Cut() or 0.05 end

-- n items of auction r sold (nil: all that is left).
local function addPend(r, n)
  n = math.min(n or r.left, r.left)
  if n <= 0 then return 0 end
  r.left, r.sold = r.left - n, (r.sold or 0) + n
  r.pend = (r.pend or 0) + n
  r.pendNet = (r.pendNet or 0) + math.floor((r.unit or 0) * n * (1 - cut()) + 0.5)
  return n
end

-- n of those items (nil: all) did not sell after all: they are still up,
-- or came back in an expired mail. Only items whose gold has not come yet
-- can go back.
local function putBack(r, n)
  local pend = r.pend or 0
  n = math.min(n or pend, pend)
  if n <= 0 then return 0 end
  r.pendNet = math.max(math.floor((r.pendNet or 0) * (pend - n) / pend + 0.5), 0)
  r.pend = pend - n
  if r.pend <= 0 then r.pend, r.pendNet, r.pendGuess = nil, nil, nil end
  r.left, r.sold = r.left + n, math.max((r.sold or 0) - n, 0)
  return n
end

-- After items went back: up again, or expired once its time is over (a
-- sale mail can still claim those).
local function reopen(r)
  if r.left <= 0 then return end
  if time() > endOf(r) + GRACE then
    r.status, r.guess, r.ended = "expired", true, endOf(r)
  else
    r.status, r.guess, r.ended = "active", nil, nil
  end
end

-- The game says n items of auction r sold (nil: it did not say how many).
local function markSold(r, n)
  local guessed = not n and r.left > 1
  if addPend(r, n) <= 0 then return end
  r.soldAt, r.guess = time(), nil
  if guessed then r.pendGuess = true end
  if r.left == 0 then
    r.status, r.ended = "sold", r.soldAt
  elseif r.status == "expired" then
    r.status, r.ended = "active", nil -- still up after all
  end
  ns:Fire("AUCTIONS", r)
  return r
end

-- A sale (from the Sales module, when you take the gold from the mail).
-- Auctions the game already said sold get their gold first (one waiting
-- for exactly this amount before the oldest); then the oldest open
-- auctions of that item on that character are used up.
-- Returns how many items were matched.
function A.Sold(sale)
  if not sale or sale.kind ~= "auction" then return 0 end
  local qty = sale.qty or 1
  local each = ((sale.gross or 0) - (sale.cut or 0)) / math.max(qty, 1)
  local id = ns.ItemIDFromLink(sale.link)
  local char = sale.char or ns.charKey
  local when = sale.soldAt or sale.t or time()
  local list = store()
  local matched = 0
  for exact = 1, 2 do
    for i = #list, 1, -1 do
      if qty <= 0 then break end
      local r = list[i]
      if r.char == char and (r.pend or 0) > 0 and sameItem(r, sale.name, id) and (exact == 2 or r.pend == qty) then
        local take = math.min(r.pend, qty)
        r.pendNet = math.max(math.floor((r.pendNet or 0) * (r.pend - take) / r.pend + 0.5), 0)
        r.pend = r.pend - take
        if r.pend <= 0 then r.pend, r.pendNet = nil, nil end
        r.net = (r.net or 0) + math.floor(each * take + 0.5)
        r.soldAt = r.soldAt or math.min(math.max(when, r.t), endOf(r))
        qty, matched = qty - take, matched + take
        if r.pendGuess then
          -- The notice could not say how many sold: this mail is what sold.
          r.pendGuess = nil
          if putBack(r) > 0 then reopen(r) end
        end
      end
    end
  end
  -- Then auctions that were up when it sold, then any open one. (An
  -- auction found in your list was posted before we saw it: any time
  -- before its end fits.)
  for pass = 1, 2 do
    for i = #list, 1, -1 do
      if qty <= 0 then break end
      local r = list[i]
      if r.char == char and isOpen(r) and sameItem(r, sale.name, id)
        and ((pass == 1 and (r.imported or r.t <= when + 300) and when <= endOf(r) + 7200)
          or (pass == 2 and (r.imported or r.t <= when + 86400))) then
        local take = math.min(r.left, qty)
        r.left, r.sold, qty, matched = r.left - take, r.sold + take, qty - take, matched + take
        r.net = (r.net or 0) + math.floor(each * take + 0.5)
        r.soldAt = math.min(math.max(when, r.t), endOf(r))
        if r.left == 0 then r.status, r.guess, r.ended = "sold", nil, r.soldAt end
      end
    end
  end
  if matched > 0 then ns:Fire("AUCTIONS") end
  return matched
end
ns:Listen("SALE", function(sale) A.Sold(sale) end)

-- The mail for an auction that ended without selling (the rest of it, for
-- a partly sold one). n is how many items came back, when the mail says.
-- Which auction: one already ended that way, then one still up, each with
-- exactly n items left first; for an expired mail, a stack the game's
-- notice called sold without saying how many comes next; then the oldest
-- one ended that way, then the oldest one still up.
function A.Ended(name, status, when, id, n)
  local list = store()
  when = when and math.min(when, time()) or nil
  local function find(test)
    for i = #list, 1, -1 do
      local r = list[i]
      if r.char == ns.charKey and not r.mailed and sameItem(r, name, id) and test(r) then return r end
    end
  end
  local function ended(r) return r.status == status end
  local function up(r) return r.status == "active" and r.left > 0 end
  local function exact(r) return not n or r.left == n end
  local r = find(function(x) return ended(x) and exact(x) end)
    or find(function(x) return up(x) and exact(x) end)
    or (status == "expired" and find(function(x) return x.status == "sold" and x.pendGuess and (not n or x.pend >= n) end))
    or find(ended) or find(up)
  if not r then return end
  if r.status == "sold" then
    -- Only part of the stack sold: what came back did not. Without a
    -- number all of it comes back, and a sale mail can still claim some.
    putBack(r, n)
    r.pendGuess = nil
    finish(r, status, when)
    r.guess = not n or nil
  else
    -- Fewer came back than were left: the others sold, their gold is on its way.
    if n and n > r.left then
      putBack(r, n - r.left)
    elseif n and n < r.left and addPend(r, r.left - n) > 0 then
      r.soldAt = r.soldAt or when or time()
    end
    if r.status == "active" then finish(r, status, when) else ns:Fire("AUCTIONS", r) end
    r.guess = nil
  end
  r.mailed = true
  return r
end

---------------------------------------------------------------------------
-- The game's notices while you are online: sold and expired, from its
-- event (AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION: the item's name and,
-- not in Forever so far, the auction ID) and from chat lines.
---------------------------------------------------------------------------
-- An auction ran out. Items counted as sold whose gold never came are put
-- back first; a sale mail can still claim them.
local function expire(r)
  local back = r.left == 0 and putBack(r) or 0
  if r.left > 0 and (r.status == "active" or r.guess or back > 0) then
    finish(r, "expired")
    r.guess = back > 0 or nil
  end
end

-- "Silk Cloth", "Silk Cloth (20)", "Silk Cloth x20" or an item link:
-- name, item ID (when known) and the number, if the text has one.
local function parseItem(text)
  if type(text) ~= "string" or ns.IsSecret(text) or text == "" then return end
  local id = ns.ItemIDFromLink(text)
  local name = (text:match("%[(.-)%]") or text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  local n = tonumber(name:match("%((%d+)%)%s*$") or name:match("%s[xX](%d+)%s*$") or "")
  name = name:gsub("%s*%(%d+%)%s*$", ""):gsub("%s+[xX]%d+%s*$", ""):match("^%s*(.-)%s*$")
  if name == "" then name = nil end
  return name, id or (name and ns.db.itemNames[name]), n
end

-- Your open auction of an item: the oldest one (sold notices), or the one
-- whose time is closest to running out (expired notices).
local function openOf(name, id, closestEnd)
  local best, bestGap
  local now, list = time(), store()
  for pass = 1, 2 do
    for i = #list, 1, -1 do
      local r = list[i]
      if r.char == ns.charKey and r.left > 0 and sameItem(r, name, id)
        and (r.status == "active" or (pass == 2 and r.status == "expired" and r.guess)) then
        if not closestEnd then return r end
        local gap = math.abs(endOf(r) - now)
        if not bestGap or gap < bestGap then best, bestGap = r, gap end
      end
    end
    if best then return best end
  end
end

-- A stack the game's notice called sold without saying how many.
local function guessedOf(name, id)
  local list = store()
  for i = #list, 1, -1 do
    local r = list[i]
    if r.char == ns.charKey and r.status == "sold" and r.pendGuess and sameItem(r, name, id) then return r end
  end
end

-- One sale can bring the same notice twice (the game's event and a chat
-- line): a notice from another source for the same item within 10 seconds
-- is the same sale.
local recent = {}
local function sameNotice(kind, key, src)
  local now = GetTime()
  for i = #recent, 1, -1 do
    local e = recent[i]
    if now - e.t > 10 then
      table.remove(recent, i)
    elseif e.kind == kind and e.key == key and not e.srcs[src] then
      e.srcs[src] = true
      return true
    end
  end
  recent[#recent + 1] = { kind = kind, key = key, t = now, srcs = { [src] = true } }
end

-- The last notices, for /loa debug.
local log = {}
A.log = log
local function remember(kind, src, text, aid, r, dup)
  table.insert(log, 1, { t = time(), kind = kind, src = src, text = type(text) == "string" and not ns.IsSecret(text) and text or "?",
    aid = aid, found = r and (r.name or r.item) or nil, dup = dup })
  while #log > 12 do table.remove(log) end
end

local function notice(kind, text, aid, src)
  local name, id, n = parseItem(text)
  local r = aid and byAid(aid)
  local key = (r and r.name) or name or tostring(aid)
  if sameNotice(kind, key, src) then remember(kind, src, text, aid, nil, true) return end
  if kind == "sold" then
    if r then
      if not isOpen(r) then r = nil end -- already counted
    else
      r = openOf(name, id)
    end
    if r then markSold(r, n) end
  else
    r = r or openOf(name, id, true) or guessedOf(name, id)
    if r then expire(r) end
  end
  remember(kind, src, text, aid, r)
  return r
end
function A.SoldNotice(text, aid, src) return notice("sold", text, aid, src or "?") end
function A.ExpiredNotice(text, aid, src) return notice("expired", text, aid, src or "?") end

ns:On("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", function(_, kind, text, aid)
  local N = Enum and Enum.AuctionHouseNotification
  kind, aid = ns.Safe(kind), ns.Safe(aid)
  if kind == ((N and N.AuctionSold) or 4) then
    A.SoldNotice(text, aid, "event")
  elseif kind == ((N and N.AuctionExpired) or 5) then
    A.ExpiredNotice(text, aid, "event")
  end
end)
ns:On("AUCTION_HOUSE_AUCTIONS_EXPIRED", function(_, aid)
  local r = byAid(ns.Safe(aid))
  if r then expire(r) end
end)
ns:On("AUCTION_CANCELED", function(_, aid)
  local r = byAid(ns.Safe(aid))
  if not r then return end
  -- A stack called sold without a number that you cancel: part of it was still up.
  if r.pendGuess and putBack(r) > 0 then r.status = "active" end
  if r.status ~= "sold" and r.status ~= "cancelled" then finish(r, "cancelled") end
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

-- A game text with %s (or the English fallback) as a pattern that captures it.
local function textPattern(fmt, fallback)
  fmt = type(fmt) == "string" and fmt:find("%%s") and fmt or fallback
  local p = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)")
  return "^" .. p .. "$"
end
A.TextPattern = textPattern

-- Chat lines: "A buyer has been found for your auction of X.", "Your
-- auction of X has sold!", "Your auction of X has expired." and, as a
-- backup for the created event, "Auction created.". Each kind of line is
-- its own source, so the same sale told twice counts once.
local SOLD_LINES, EXPIRED_LINES = {}, {}
local function addLine(list, p) for _, q in ipairs(list) do if q == p then return end end list[#list + 1] = p end
addLine(SOLD_LINES, textPattern(ERR_AUCTION_SOLD_S, "A buyer has been found for your auction of %s."))
addLine(SOLD_LINES, textPattern(nil, "A buyer has been found for your auction of %s."))
addLine(SOLD_LINES, textPattern(nil, "Your auction of %s has sold!"))
addLine(EXPIRED_LINES, textPattern(ERR_AUCTION_EXPIRED_S, "Your auction of %s has expired."))
addLine(EXPIRED_LINES, textPattern(nil, "Your auction of %s has expired."))
A.SOLD_LINES, A.EXPIRED_LINES = SOLD_LINES, EXPIRED_LINES

ns:On("CHAT_MSG_SYSTEM", function(_, msg)
  if type(msg) ~= "string" or ns.IsSecret(msg) then return end
  if msg == ERR_AUCTION_STARTED then
    if not sawCreated and #queue > 0 then
      C_Timer.After(0.5, function() if not sawCreated then A.Created(nil) end end)
    end
    return
  end
  for i, p in ipairs(SOLD_LINES) do
    local item = msg:match(p)
    if item then A.SoldNotice(item, nil, "chat" .. i) return end
  end
  for i, p in ipairs(EXPIRED_LINES) do
    local item = msg:match(p)
    if item then A.ExpiredNotice(item, nil, "chat" .. i) return end
  end
end)

function A.Status()
  return "created event " .. (sawCreated and "seen" or "not seen yet") .. ", " .. #store() .. " auctions"
end

-- "Auction expired: X" and "Auction cancelled: X" mails bring the item back.
local EXPIRED = textPattern(AUCTION_EXPIRED_MAIL_SUBJECT, "Auction expired: %s")
local CANCELLED = textPattern(AUCTION_REMOVED_MAIL_SUBJECT, "Auction cancelled: %s")
A.EXPIRED, A.CANCELLED = EXPIRED, CANCELLED

local seen = {}
local function onTakeItem(index)
  if not GetInboxHeaderInfo then return end
  local _, _, _, subject, _, _, daysLeft = GetInboxHeaderInfo(index)
  if type(subject) ~= "string" or ns.IsSecret(subject) then return end
  local status, name = "expired", subject:match(EXPIRED)
  if not name then status, name = "cancelled", subject:match(CANCELLED) end
  if not name then return end
  local n = tonumber(name:match("%((%d+)%)%s*$") or "")
  name = name:gsub("%s*%(%d+%)%s*$", "")
  local key = subject .. ":" .. tostring(daysLeft)
  if seen[key] and GetTime() - seen[key] < 30 then return end
  seen[key] = GetTime()
  A.Refresh()
  -- The mail is dated when the auction ended (mail from the auction house
  -- lasts 30 days).
  local when
  if type(daysLeft) == "number" and daysLeft >= 0 and daysLeft <= 30 then when = time() - math.floor((30 - daysLeft) * 86400) end
  A.Ended(name, status, when, nil, n)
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
    local id = type(a) == "table" and a.itemKey and ns.Safe(a.itemKey.itemID)
    local q = type(a) == "table" and ns.Safe(a.quantity)
    local qty = type(q) == "number" and q or 1
    -- Status 0: still up (quantity: what is left); 1: sold, the gold is on
    -- its way in the mail.
    local known = aid and (byAid(aid) or ((status == 0 or status == 1) and withoutId(id, qty)))
    if known then
      known.aid = aid
      local left = ns.Safe(a.timeLeftSeconds)
      if status == 1 then
        if isOpen(known) then
          markSold(known, type(q) == "number" and q or nil)
        elseif known.pendGuess and known.pend == qty then
          known.pendGuess = nil -- the whole stack did sell
        end
      elseif status == 0 then
        if type(left) == "number" and left > 0 then known.ends = now + left end
        if qty > known.left then
          -- Items a notice counted as sold are still up: part of the stack sold.
          putBack(known, qty - known.left)
          known.pendGuess = nil
        elseif qty < known.left and type(q) == "number" and q > 0 then
          -- Part of it sold since we last looked: its gold is on its way.
          addPend(known, known.left - qty)
          known.soldAt = known.soldAt or now
        end
        if known.left > 0 and (known.status == "sold" or (known.status == "expired" and known.guess)) then
          known.status, known.guess, known.ended = "active", nil, nil
        end
      end
      added = true
    elseif aid and (status == 0 or status == 1) then
      local link = ns.Safe(a.itemLink)
      link = type(link) == "string" and link or (id and ns.Prices.LinkFor(id))
      local name = link and ns.GetItemInfo(link)
      table.insert(list, 1, {
        id = nextId(), aid = aid, char = ns.charKey, item = id, link = link,
        name = type(name) == "string" and not ns.IsSecret(name) and name or nil,
        qty = qty, left = qty, sold = 0, net = 0, hours = 24, t = now,
        ends = now + (ns.Safe(a.timeLeftSeconds) or 0), status = "active", imported = true,
      })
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
    qty = 0, soldQty = 0, endedQty = 0, net = 0, mail = 0, deposits = 0, lost = 0, fees = 0, sellSecs = 0, sellN = 0 }
  for _, r in ipairs(recs) do
    s.posts = s.posts + 1
    s.deposits = s.deposits + (r.deposit or 0)
    s.fees = s.fees + (r.fee or 0)
    -- net: gold collected plus about what the sold items waiting in the mail bring
    s.net = s.net + (r.net or 0) + (r.pendNet or 0)
    s.mail = s.mail + (r.pendNet or 0)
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
    return "|cff66dd66sold|r" .. ((r.pend or 0) > 0 and " |cff888888(mail)|r" or "")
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
