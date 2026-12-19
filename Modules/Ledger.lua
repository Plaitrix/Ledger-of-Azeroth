-- Gold ledger: every change in the player's money is sorted into a category
-- by what was open at the time, and stored per character per day.
-- Daily / weekly / monthly profit and loss are sums over these day buckets.
local _, ns = ...
local time, date = ns.Time, ns.Date
local L = {}
ns.Ledger = L

local lastMoney
local ctx = {}            -- currently open interactions
local lootGraceUntil = 0  -- money from auto-loot can land just after the window closes
local repairing = false

local function open(name) return function() ctx[name] = true end end
local function close(name) return function() ctx[name] = nil end end

-- Only one NPC window (vendor, mailbox, auction house, flight map, trainer)
-- can be open at a time. Opening one clears the others, so a window whose
-- close event never arrived cannot claim later spending (a trainer bill was
-- once filed under Mail this way).
local NPC = { "vendor", "mail", "auction", "taxi", "trainer" }
local function openNPC(name)
  return function()
    for i = 1, #NPC do ctx[NPC[i]] = nil end
    ctx[name] = true
  end
end

ns:On("MERCHANT_SHOW", openNPC("vendor"))
ns:On("MERCHANT_CLOSED", close("vendor"))
ns:On("MAIL_SHOW", openNPC("mail"))
ns:On("MAIL_CLOSED", close("mail"))
ns:On("AUCTION_HOUSE_SHOW", openNPC("auction"))
ns:On("AUCTION_HOUSE_CLOSED", close("auction"))
ns:On("TAXIMAP_OPENED", openNPC("taxi"))
ns:On("TAXIMAP_CLOSED", function() C_Timer.After(1, function() ctx.taxi = nil end) end)
ns:On("TRAINER_SHOW", openNPC("trainer"))
ns:On("TRAINER_CLOSED", close("trainer"))

-- Second way to hear that a window closed, for clients where the old close
-- event is skipped.
do
  local T = Enum and Enum.PlayerInteractionType
  local byType = {}
  if T then
    if T.Merchant then byType[T.Merchant] = "vendor" end
    if T.MailInfo then byType[T.MailInfo] = "mail" end
    if T.Auctioneer then byType[T.Auctioneer] = "auction" end
    if T.Trainer then byType[T.Trainer] = "trainer" end
  end
  ns:On("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(_, kind)
    local name = byType[kind]
    if name then ctx[name] = nil end
  end)
end

-- A context only counts while its Blizzard window is really on screen.
local FRAMES = { mail = "MailFrame", vendor = "MerchantFrame", auction = "AuctionHouseFrame", trainer = "ClassTrainerFrame" }
local function live(name)
  if not ctx[name] then return false end
  local f = FRAMES[name] and _G[FRAMES[name]]
  if f and f.IsShown and not f:IsShown() then ctx[name] = nil return false end
  return true
end

ns:On("TRADE_SHOW", function()
  ctx.trade = true
  ctx.tradeAlt = ns.IsMyChar(ns.Safe(UnitName("NPC")))
end)
ns:On("TRADE_CLOSED", function() C_Timer.After(2, function() ctx.trade = nil end) end)
ns:On("QUEST_COMPLETE", open("quest"))
ns:On("QUEST_FINISHED", function() C_Timer.After(1, function() ctx.quest = nil end) end)
ns:On("LOOT_OPENED", open("loot"))
ns:On("LOOT_READY", open("loot"))
ns:On("LOOT_CLOSED", function() ctx.loot = nil lootGraceUntil = GetTime() + 1.5 end)

-- Gold moved between your own characters is a transfer, not profit.
if TakeInboxMoney and GetInboxHeaderInfo then
  local function fromAlt(index)
    local invoice = GetInboxInvoiceInfo and GetInboxInvoiceInfo(index)
    if invoice then return end
    local sender = select(3, GetInboxHeaderInfo(index))
    if ns.IsMyChar(ns.Safe(sender)) then L.ExpectGain("transfer", 5) end
  end
  ns.Hook("TakeInboxMoney", fromAlt)
  if AutoLootMailItem then ns.Hook("AutoLootMailItem", fromAlt) end
end
if SendMail then
  ns.Hook("SendMail", function(recipient)
    -- Gold to your own character is a transfer; postage alone is not.
    local ok, money = pcall(GetSendMailMoney or function() return 0 end)
    if ok and (ns.Safe(money) or 0) > 0 and ns.IsMyChar(ns.Safe(recipient)) then L.ExpectLoss("transfer", 5) end
  end)
end

if RepairAllItems then
  ns.Hook("RepairAllItems", function() repairing = true C_Timer.After(1, function() repairing = false end) end)
end

-- Auction house spending: posting costs a deposit, buying costs the price.
if C_AuctionHouse then
  local function hook(name, cat)
    if C_AuctionHouse[name] then ns.Hook(C_AuctionHouse, name, function() L.ExpectLoss(cat, 5) end) end
  end
  hook("PostItem", "ahdeposit")
  hook("PostCommodity", "ahdeposit")
  hook("PlaceBid", "ahbuy")
  hook("ConfirmCommoditiesPurchase", "ahbuy")
  hook("CancelAuction", "ahcancel") -- cancelling costs a fee (C_AuctionHouse.GetCancelCost)
end

local CATEGORY_NAMES = {
  loot = "Looted gold", vendor = "Vendor", ahsale = "Auction sales", repair = "Repairs", mail = "Mail",
  auction = "Auction house (other)", ahdeposit = "AH deposits", ahrefund = "AH deposits returned", ahbuy = "AH purchases", ahcancel = "AH cancel fees", transfer = "Transfers between your characters", taxi = "Flight paths", trainer = "Training", trade = "Trades",
  quest = "Quests", other = "Other",
}
L.CATEGORY_NAMES = CATEGORY_NAMES

-- Another module can say "the next +X copper is category Y" (e.g. an AH sale
-- taken from mail).
local expected = {}
-- split (optional): { [cat] = copper, ... } to book one change under several
-- categories, e.g. an AH sale mail = sale money + returned deposit.
function L.Expect(amount, cat, split)
  expected[#expected + 1] = { amount = amount, cat = cat, split = split, until_ = GetTime() + 10 }
end

function L.ExpectLoss(cat, seconds)
  expected[#expected + 1] = { loss = true, cat = cat, until_ = GetTime() + (seconds or 5) }
end

-- "The next money gain within `seconds` is category Y", for when the
-- amount is not known (e.g. a coin slot taken from the loot window).
function L.ExpectGain(cat, seconds)
  expected[#expected + 1] = { gain = true, cat = cat, until_ = GetTime() + (seconds or 3) }
end

local function categorize(delta)
  for i = #expected, 1, -1 do
    local e = expected[i]
    if GetTime() > e.until_ then table.remove(expected, i)
    elseif e.amount == delta or (e.gain and delta > 0) or (e.loss and delta < 0) then
      table.remove(expected, i)
      return e.cat, e.split
    end
  end
  if ctx.loot then return "loot" end
  if live("vendor") then
    if delta < 0 and repairing then return "repair" end
    return "vendor"
  end
  if live("auction") then return "auction" end
  if live("mail") then return "mail" end
  if ctx.taxi then return "taxi" end
  if live("trainer") then return "trainer" end
  if ctx.trade then return ctx.tradeAlt and "transfer" or "trade" end
  if ctx.quest then return "quest" end
  if GetTime() < lootGraceUntil then return "loot" end
  return "other"
end

local function bucket(key)
  local days = ns.char.days
  local b = days[key]
  if not b then b = { inc = {}, exp = {} } days[key] = b end
  return b
end

-- Informational amounts that are not money changes, e.g. the AH cut that was
-- taken out of a sale before the mail arrived.
function L.Note(key, amount)
  if not amount or amount == 0 then return end
  local b = bucket(ns.DayKey())
  b.notes = b.notes or {}
  b.notes[key] = (b.notes[key] or 0) + amount
end

function L.Record(delta, cat)
  if delta == 0 then return end
  local b = bucket(ns.DayKey())
  if delta > 0 then b.inc[cat] = (b.inc[cat] or 0) + delta
  else b.exp[cat] = (b.exp[cat] or 0) - delta end
  ns:Fire("MONEY", delta, cat)
end

ns:Listen("READY", function()
  lastMoney = GetMoney()
end)

ns:On("PLAYER_MONEY", function()
  if not lastMoney or not ns.char then return end
  local now = GetMoney()
  if ns.IsSecret(now) then return end
  local delta = now - lastMoney
  lastMoney = now
  local cat, split = categorize(delta)
  if split then
    for c, v in pairs(split) do if v ~= 0 then L.Record(v, c) end end
  else
    L.Record(delta, cat)
  end
end)

-- Totals over a set of day keys: income, expenses, per-category tables.
local function sumDays(keys, char)
  local inc, exp, byInc, byExp, notes = 0, 0, {}, {}, {}
  local chars = char and { char } or {}
  if not char then for _, c in pairs(ns.db.chars) do chars[#chars + 1] = c end end
  for _, c in ipairs(chars) do
    for _, key in ipairs(keys) do
      local b = c.days[key]
      if b then
        -- Transfers between your own characters are not income or expenses.
        for cat, v in pairs(b.inc) do
          if cat == "transfer" then notes.transferIn = (notes.transferIn or 0) + v
          else inc = inc + v byInc[cat] = (byInc[cat] or 0) + v end
        end
        for cat, v in pairs(b.exp) do
          if cat == "transfer" then notes.transferOut = (notes.transferOut or 0) + v
          else exp = exp + v byExp[cat] = (byExp[cat] or 0) + v end
        end
        for k, v in pairs(b.notes or {}) do notes[k] = (notes[k] or 0) + v end
      end
    end
  end
  return { income = inc, expense = exp, net = inc - exp, byInc = byInc, byExp = byExp, notes = notes }
end

-- period: "day" | "week" | "month"; allChars: sum every character on the account
-- own: always the character you are playing (HUD, minimap tooltip)
function L.Totals(period, allChars, own)
  local char = (not allChars) and (own and ns.char or ns.ViewChar()) or nil
  local keys
  if period == "day" then
    keys = { ns.DayKey() }
  elseif period == "week" then
    keys = ns.WeekDayKeys()
  else
    keys = {}
    -- month (default), year, or all time
    local prefix = period == "year" and date("%Y") or period == "all" and "" or ns.MonthKey()
    local seen = {}
    local src = char and { char } or ns.db.chars
    for _, c in pairs(src) do
      for key in pairs(c.days) do
        if key:sub(1, #prefix) == prefix and not seen[key] then seen[key] = true keys[#keys + 1] = key end
      end
    end
  end
  return sumDays(keys, char)
end

-- Totals over day keys for one character table (nil = all characters).
function L.TotalsOf(keys, char) return sumDays(keys, char) end

-- Totals over the given day keys (see L.Totals).
function L.TotalsFor(keys, allChars)
  return sumDays(keys, (not allChars) and ns.ViewChar() or nil)
end

-- Money in and out per day key, without transfers between your characters.
local function perDay(char)
  local out = {}
  local src = char and { char } or ns.db.chars
  for _, c in pairs(src) do
    for key, b in pairs(c.days or {}) do
      local d = out[key] or { 0, 0 }
      for cat, v in pairs(b.inc or {}) do if cat ~= "transfer" then d[1] = d[1] + v end end
      for cat, v in pairs(b.exp or {}) do if cat ~= "transfer" then d[2] = d[2] + v end end
      out[key] = d
    end
  end
  return out
end

-- The last n days, weeks or months, oldest first:
-- { key, keys (day keys), income, expense, net }.
function L.Series(unit, n, allChars)
  local days = perDay((not allChars) and ns.ViewChar() or nil)
  local d = date("*t")
  local noon = time({ year = d.year, month = d.month, day = d.day, hour = 12 })
  local out = {}
  for i = n - 1, 0, -1 do
    local col = { income = 0, expense = 0 }
    if unit == "week" then
      col.keys = ns.WeekDayKeys(noon - i * 7 * 86400)
      col.key = col.keys[1]
    elseif unit == "month" then
      local y, m = d.year, d.month - i
      while m < 1 do m, y = m + 12, y - 1 end
      col.key = string.format("%04d-%02d", y, m)
      col.keys = {}
      for k in pairs(days) do if k:sub(1, 7) == col.key then col.keys[#col.keys + 1] = k end end
      table.sort(col.keys)
    else
      col.key = date("%Y-%m-%d", noon - i * 86400)
      col.keys = { col.key }
    end
    for _, k in ipairs(col.keys) do
      local v = days[k]
      if v then col.income, col.expense = col.income + v[1], col.expense + v[2] end
    end
    col.net = col.income - col.expense
    out[#out + 1] = col
  end
  return out
end

-- Best and worst single day / month by net, and the first tracked day.
function L.Records(allChars)
  local src = allChars and ns.db.chars or { ns.ViewChar() }
  local days, months = {}, {}
  for _, c in pairs(src) do
    for key, d in pairs(c.days) do
      local net = 0
      for cat, v in pairs(d.inc or {}) do if cat ~= "transfer" then net = net + v end end
      for cat, v in pairs(d.exp or {}) do if cat ~= "transfer" then net = net - v end end
      days[key] = (days[key] or 0) + net
      local m = key:sub(1, 7)
      months[m] = (months[m] or 0) + net
    end
  end
  local r = { activeDays = 0 }
  for key, net in pairs(days) do
    r.activeDays = r.activeDays + 1
    if not r.first or key < r.first then r.first = key end
    if not r.bestDay or net > r.bestDay.net then r.bestDay = { key = key, net = net } end
    if not r.worstDay or net < r.worstDay.net then r.worstDay = { key = key, net = net } end
  end
  for key, net in pairs(months) do
    if not r.bestMonth or net > r.bestMonth.net then r.bestMonth = { key = key, net = net } end
  end
  return r
end
