-- Inventory: what every character carries (bags, and the bank once it was
-- opened), so items can be searched across characters. Also the "wanted"
-- list (items a character asks the others to mail) and the mail that is
-- waiting on each character, with a warning before it expires.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Inv = {}
ns.Inventory = Inv

local BAGS = { 0, 1, 2, 3, 4 }
local BANK = { -1, 5, 6, 7, 8, 9, 10, 11 }
do
  local idx = Enum and Enum.BagIndex
  if idx and type(idx.ReagentBag) == "number" then BAGS[#BAGS + 1] = idx.ReagentBag end
end

-- Returns { [itemID] = count } and the soulbound part of it (or nil when
-- nothing is bound): soulbound items can only go to a vendor.
local function count(bags)
  if not (C_Container and C_Container.GetContainerNumSlots) then return nil end
  local out, bound, names = {}, nil, ns.db.itemNamesById
  for _, bag in ipairs(bags) do
    local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
    for slot = 1, (ok and ns.Safe(n)) or 0 do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      local id = info and ns.Safe(info.itemID)
      if id then
        out[id] = (out[id] or 0) + (info.stackCount or 1)
        if ns.Safe(info.isBound) == true then
          bound = bound or {}
          bound[id] = (bound[id] or 0) + (info.stackCount or 1)
        end
        if not names[id] then
          local link = ns.Safe(info.hyperlink)
          local name = type(link) == "string" and link:match("%[(.-)%]")
          if name then names[id] = name end
        end
      end
    end
  end
  return out, bound
end

local function inv(c)
  c.inv = c.inv or { bags = {} }
  return c.inv
end

function Inv.Count(charKey, id)
  local c = ns.db.chars[charKey]
  local i = c and c.inv
  if not i then return 0, 0 end
  return (i.bags and i.bags[id]) or 0, (i.bank and i.bank[id]) or 0
end

function Inv.Name(id)
  return ns.db.itemNamesById[id] or (ns.GetItemInfo(id)) or ("item " .. id)
end

-- Items whose name contains the text: { id, name, total, by = { { key, bags, bank } } },
-- most first. Every character the addon knows is searched.
function Inv.Search(text)
  text = (text or ""):lower()
  local found = {}
  if #text < 2 then return found end
  local hit = {}
  for id, name in pairs(ns.db.itemNamesById) do
    if name:lower():find(text, 1, true) then hit[id] = name end
  end
  local map = {}
  for key, c in pairs(ns.db.chars) do
    if not c.legacy and c.inv then
      for _, where in ipairs({ "bags", "bank" }) do
        for id, qty in pairs(c.inv[where] or {}) do
          if hit[id] then
            local r = map[id]
            if not r then r = { id = id, name = hit[id], total = 0, by = {}, idx = {} } map[id] = r found[#found + 1] = r end
            local e = r.idx[key]
            if not e then e = { key = key, bags = 0, bank = 0 } r.idx[key] = e r.by[#r.by + 1] = e end
            e[where] = e[where] + qty
            r.total = r.total + qty
          end
        end
      end
    end
  end
  for _, r in ipairs(found) do table.sort(r.by, function(a, b) return (a.bags + a.bank) > (b.bags + b.bank) end) end
  table.sort(found, function(a, b) if a.total ~= b.total then return a.total > b.total end return a.name < b.name end)
  return found
end

-- Who has an item (other than one character): "Juns Bank 40, Keith 5".
function Inv.WhoHas(id, except)
  local t = {}
  for key, c in pairs(ns.db.chars) do
    if key ~= except and not c.legacy then
      local a, b = Inv.Count(key, id)
      if a + b > 0 then t[#t + 1] = { key = key, n = a + b, bags = a, bank = b } end
    end
  end
  table.sort(t, function(x, y) return x.n > y.n end)
  return t
end

---------------------------------------------------------------------------
-- Wanted: settings.wanted[charKey][itemID] = { qty, sent, have }
---------------------------------------------------------------------------
local function wanted()
  local s = ns.db.settings
  s.wanted = s.wanted or {}
  return s.wanted
end

-- keep = true: a keep-stocked rule. It stays after it is filled, so the
-- alts top it up again whenever it runs low.
function Inv.Want(id, qty, charKey, keep)
  charKey = charKey or ns.charKey
  local w = wanted()
  w[charKey] = w[charKey] or {}
  if not qty or qty <= 0 then w[charKey][id] = nil else
    local a, b = Inv.Count(charKey, id)
    w[charKey][id] = { qty = qty, sent = 0, have = a + b, keep = keep and true or nil }
  end
  ns:Fire("INVENTORY")
  ns:Fire("MAILER_UPDATE")
end

-- How many are still missing for a want (what they have and what is
-- already in the mail to them taken off).
function Inv.Missing(charKey, id)
  local w = wanted()[charKey]
  local e = w and w[id]
  if not e then return 0 end
  local a, b = Inv.Count(charKey, id)
  return math.max(0, e.qty - (a + b) - (e.sent or 0))
end

-- Every want: { key, id, qty, missing }.
function Inv.Wants()
  local out = {}
  for key, list in pairs(wanted()) do
    if ns.db.chars[key] then
      for id, e in pairs(list) do out[#out + 1] = { key = key, id = id, qty = e.qty, keep = e.keep, missing = Inv.Missing(key, id) } end
    end
  end
  table.sort(out, function(a, b) if a.key ~= b.key then return a.key < b.key end return a.id < b.id end)
  return out
end

-- Mail to a character is on its way.
function Inv.NoteSent(charKey, id, qty)
  local w = wanted()[charKey]
  local e = w and w[id]
  if e then e.sent = (e.sent or 0) + qty end
end

-- After a scan of the character you are on: what arrived comes off "sent",
-- and a want that is covered is done.
local function settleWants()
  local w = wanted()[ns.charKey]
  if not w then return end
  for id, e in pairs(w) do
    local a, b = Inv.Count(ns.charKey, id)
    local have = a + b
    if have > (e.have or 0) then e.sent = math.max(0, (e.sent or 0) - (have - (e.have or 0))) end
    e.have = have
    if e.keep then
      if have >= e.qty then e.sent = 0 end
    elseif have >= e.qty then
      w[id] = nil
      ns.Print("You now have " .. have .. " " .. Inv.Name(id) .. " (wanted " .. e.qty .. "). Removed from the wanted list.")
    end
  end
end

---------------------------------------------------------------------------
-- Scanning
---------------------------------------------------------------------------
local pending
local function scanBags()
  if pending or not ns.char then return end
  pending = true
  C_Timer.After(2, function()
    pending = nil
    local t, bound = count(BAGS)
    if not t then return end
    inv(ns.char).bags, inv(ns.char).bagsBound = t, bound
    settleWants()
    ns:Fire("INVENTORY")
  end)
end
local function scanBank()
  if not ns.char then return end
  local t, bound = count(BANK)
  if not t then return end
  inv(ns.char).bank, inv(ns.char).bankBound = t, bound
  settleWants()
  ns:Fire("INVENTORY")
end

ns:Listen("DB_READY", function() ns.db.itemNamesById = ns.db.itemNamesById or {} end)
ns:Listen("READY", function() ns.db.itemNamesById = ns.db.itemNamesById or {} scanBags() end)
ns:On("BAG_UPDATE_DELAYED", scanBags)
ns:On("BANKFRAME_OPENED", function() C_Timer.After(0.6, scanBank) end)
ns:On("PLAYERBANKSLOTS_CHANGED", function() C_Timer.After(0.6, scanBank) end)

---------------------------------------------------------------------------
-- Mail waiting on each character, and a warning before it expires
---------------------------------------------------------------------------
local function scanInbox()
  if not (ns.char and GetInboxNumItems and GetInboxHeaderInfo) then return end
  local ok, n = pcall(GetInboxNumItems)
  n = ok and ns.Safe(n) or nil
  if not n then return end
  local soonest, gold, withItems = nil, 0, 0
  for i = 1, n do
    local ok2, _, _, _, _, money, _, daysLeft, hasItem = pcall(GetInboxHeaderInfo, i)
    if ok2 then
      daysLeft, money = ns.Safe(daysLeft), ns.Safe(money)
      if type(daysLeft) == "number" and (not soonest or daysLeft < soonest) then soonest = daysLeft end
      if type(money) == "number" then gold = gold + money end
      if ns.Safe(hasItem) then withItems = withItems + 1 end
    end
  end
  ns.char.mail = { count = n, gold = gold, items = withItems, t = time(),
    expires = soonest and (time() + soonest * 86400) or nil }
  ns.char.mailIncoming = nil -- seen now, counted above
  ns:Fire("INVENTORY")
end
ns:On("MAIL_INBOX_UPDATE", scanInbox)

-- Mail you sent to one of your characters waits there for 30 days.
function Inv.NoteMailTo(charKey)
  local c = ns.db.chars[charKey]
  if not c then return end
  c.mailIncoming = c.mailIncoming or { n = 0, first = time() }
  c.mailIncoming.n = c.mailIncoming.n + 1
end

-- Mail per character: { key, count, gold, expires (time or nil), incoming }.
function Inv.MailList()
  local out = {}
  for key, c in pairs(ns.db.chars) do
    if not c.legacy then
      local m, inc = c.mail, c.mailIncoming
      local n = (m and m.count or 0)
      local expires = m and n > 0 and m.expires or nil
      if inc and inc.n > 0 then
        local e = inc.first + 30 * 86400
        if not expires or e < expires then expires = e end
      end
      if n > 0 or (inc and inc.n > 0) then
        out[#out + 1] = { key = key, count = n, gold = m and m.gold or 0, expires = expires, incoming = inc and inc.n or 0 }
      end
    end
  end
  table.sort(out, function(a, b) return (a.expires or math.huge) < (b.expires or math.huge) end)
  return out
end

function Inv.DaysText(expires)
  if not expires then return "?" end
  local d = (expires - time()) / 86400
  if d <= 0 then return "|cffff4040expired or about to|r" end
  if d < 1 then return "|cffff4040" .. math.max(1, math.floor(d * 24)) .. " hours|r" end
  local col = d < 3 and "|cffff8040" or d < 7 and "|cffffd040" or "|cffaaaaaa"
  return col .. math.floor(d) .. " days|r"
end

-- Item tooltips: which of your characters have this item.
ns.OnItemTooltip(function(tt, id)
    if ns.db.settings.altTooltip == false then return end
    local who = Inv.WhoHas(id)
    local others = false
    for _, e in ipairs(who) do if e.key ~= ns.charKey or e.bank > 0 then others = true break end end
    if not others then return end
    local total = 0
    tt:AddLine(" ")
    for i, e in ipairs(who) do
      total = total + e.n
      if i <= 8 then
        local where = e.bank == 0 and "bags" or e.bags == 0 and "bank" or (e.bags .. " bags, " .. e.bank .. " bank")
        tt:AddDoubleLine((i == 1 and "|cffe8b860Ledger:|r " or "  ") .. ns.CharLabel(e.key) .. (e.key == ns.charKey and " |cff777777(you)|r" or ""),
          e.n .. " |cff777777(" .. where .. ")|r", 0.44, 0.66, 0.86, 1, 1, 1)
      end
    end
    if #who > 1 then tt:AddDoubleLine("  Total", total, 0.8, 0.8, 0.8, 1, 1, 1) end
    if tt.Show then tt:Show() end
end)

ns:Listen("READY", function()
  C_Timer.After(8, function()
    local s = ns.db.settings
    if s.mailWarn == false then return end
    local limit = (s.mailWarnDays or 3) * 86400
    for _, m in ipairs(Inv.MailList()) do
      if m.key ~= ns.charKey and m.expires and m.expires - time() < limit then
        ns.Print("|cffff8040Mail on " .. ns.CharLabel(m.key) .. " expires in " .. Inv.DaysText(m.expires) ..
          "|r" .. (m.gold > 0 and (" (" .. ns.FormatMoney(m.gold) .. " in it)") or "") .. ".")
      end
    end
  end)
end)
