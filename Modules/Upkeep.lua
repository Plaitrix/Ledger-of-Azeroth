-- Upkeep: deaths, durability, repairs, junk, mail and price alerts.
--
-- Auto-repair and selling junk are OFF until you switch them on (Options >
-- Tracking > Upkeep): many addons do the same, and two addons repairing or
-- selling at once fight. Even when on, Ledger stays out of the way when an
-- addon made for that job is loaded.
--
--   char.deaths        = { { t, map, x, y, zone, level, inInstance }, ... }  (newest last, 200 kept)
--   db.priceAlerts[id] = { below = copper, above = copper, state = "below"|"above"|nil }
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time = ns.Time
local Up = {}
ns.Upkeep = Up

local function S() return ns.db.settings end
local function call(name, ...) return ns.Game.Call(_G, name, ...) end

-- Addons that repair or sell junk by themselves.
Up.REPAIR_ADDONS = { "AutoRepair", "Repairer", "AutoRepairSell", "Vendomatic", "Vendorer", "AutoVendor", "Peddler" }
Up.JUNK_ADDONS = { "Scrap", "Vendor", "SellJunk", "AutoSell", "AutoVendor", "Vendomatic", "Vendorer", "Peddler", "AutoRepairSell", "Jimmy", "Dejunk" }
-- Addons that put their own "open all" button on the mailbox.
Up.MAIL_ADDONS = { "Postal", "OpenAll", "EasyMail", "MailOpener" }
-- Big addons that do many things: Ledger steps aside only when their own
-- switch for it is on. Each returns the addon's name, or nil.
Up.SUITES = {
  repair = {
    function() local E = _G["ElvUI"] E = E and E[1] local v = E and E.db and E.db.general and E.db.general.autoRepair return (v and v ~= "NONE") and "ElvUI" or nil end,
    function() local d = _G["LeaPlusDB"] return (type(d) == "table" and d.AutoRepairGear == "On") and "Leatrix Plus" or nil end,
  },
  junk = {
    function() local E = _G["ElvUI"] E = E and E[1] return (E and E.db and E.db.general and E.db.general.vendorGrays) and "ElvUI" or nil end,
    function() local d = _G["LeaPlusDB"] return (type(d) == "table" and d.AutoSellJunk == "On") and "Leatrix Plus" or nil end,
  },
}
local function loaded(list, suite)
  for _, name in ipairs(list) do
    local ok, on = pcall(function()
      if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) end
      local f = _G["IsAddOnLoaded"]
      return f and f(name)
    end)
    if ok and on then return name end
  end
  for _, check in ipairs(suite and Up.SUITES[suite] or {}) do
    local ok, name = pcall(check)
    if ok and name then return name end
  end
end
Up.Other = loaded

---------------------------------------------------------------------------
-- Deaths
---------------------------------------------------------------------------
ns:On("PLAYER_DEAD", function()
  if not ns.char then return end
  local map, x, y = ns.Game.Position()
  local d = ns.char.deaths or {}
  ns.char.deaths = d
  local inInst = select(2, call("IsInInstance"))
  d[#d + 1] = { time(), map, x, y, (ns.GetZoneName()), call("UnitLevel", "player"), inInst and inInst ~= "none" and inInst or nil }
  while #d > 200 do table.remove(d, 1) end
  ns:Fire("ARCHIVE", "death", "Died in " .. tostring((ns.GetZoneName())))
end)

-- Deaths in the last secs (all when nil), and the zone with the most.
function Up.Deaths(secs)
  local c = ns.ViewChar and ns.ViewChar() or ns.char
  local list = c and c.deaths or {}
  local since = secs and (time() - secs) or 0
  local n, byZone = 0, {}
  for _, d in ipairs(list) do
    if d[1] >= since then
      n = n + 1
      if d[5] then byZone[d[5]] = (byZone[d[5]] or 0) + 1 end
    end
  end
  local worst, wn = nil, 0
  for z, c in pairs(byZone) do if c > wn then worst, wn = z, c end end
  return n, worst, wn
end

---------------------------------------------------------------------------
-- Durability: the lowest item, and a warning when it gets low
---------------------------------------------------------------------------
function Up.Durability()
  local low, sumCur, sumMax = nil, 0, 0
  for slot = 1, 19 do
    local cur, max = call("GetInventoryItemDurability", slot)
    if cur and max and max > 0 then
      sumCur, sumMax = sumCur + cur, sumMax + max
      local p = cur / max
      if not low or p < low then low = p end
    end
  end
  if sumMax == 0 then return nil end
  return low, sumCur / sumMax
end

local warned = false
function Up.CheckDurability()
  local low = Up.Durability()
  if not low then return end
  local limit = (S().durabilityWarn or 20) / 100
  if S().durabilityWarn == 0 then return end
  if low <= limit and not warned then
    warned = true
    ns.Toast("Interface\\Icons\\Trade_BlackSmithing", "Gear needs repair", string.format("Your most worn item is at %d%%.", math.floor(low * 100 + 0.5)), "alert")
  elseif low > limit + 0.05 then
    warned = false
  end
end
ns:On("UPDATE_INVENTORY_DURABILITY", function() ns.After(0.5, Up.CheckDurability, "durability") end)

---------------------------------------------------------------------------
-- Auto-repair (off by default)
---------------------------------------------------------------------------
function Up.Repair()
  if not S().autoRepair then return nil, "off" end
  local other = loaded(Up.REPAIR_ADDONS, "repair")
  if other then return nil, other end
  if not call("CanMerchantRepair") then return nil, "no repair here" end
  local cost, can = call("GetRepairAllCost")
  if not (cost and cost > 0 and can ~= false) then return nil, "nothing to repair" end
  local guild = S().repairGuild and call("CanGuildBankRepair")
  if guild then
    pcall(RepairAllItems, true)
  elseif (call("GetMoney") or 0) >= cost then
    pcall(RepairAllItems)
  else
    return nil, "not enough gold"
  end
  -- Something else may have repaired first: check before saying so.
  ns.After(0.6, function()
    local left = call("GetRepairAllCost") or 0
    if left == 0 and S().worldChat ~= false then
      ns.Print("Repaired for " .. ns.FormatMoney(cost, true) .. (guild and " (guild bank)." or "."))
    end
  end, "repair")
  return cost
end

---------------------------------------------------------------------------
-- Sell junk (off by default): grey items, 12 at most each visit so all of
-- them can still be bought back.
---------------------------------------------------------------------------
function Up.JunkList()
  local out = {}
  for bag = 0, 4 do
    for slot = 1, ns.Game.BagSlots(bag) do
      local it = ns.Game.BagItem(bag, slot)
      if it and it.quality == 0 and not it.locked and it.id then
        local keep = S().sellKeep and S().sellKeep[it.id]
        local price = select(11, ns.Game.ItemInfo(it.id)) or 0
        if not keep and price > 0 then out[#out + 1] = { bag = bag, slot = slot, id = it.id, link = it.link, value = price * (it.count or 1) } end
      end
    end
  end
  return out
end

function Up.SellJunk()
  if not S().sellJunk then return nil, "off" end
  local other = loaded(Up.JUNK_ADDONS, "junk")
  if other then return nil, other end
  local list = Up.JunkList()
  local total, n = 0, 0
  for i, it in ipairs(list) do
    if i > 12 then break end
    n, total = n + 1, total + it.value
    ns.After(0.15 * i, function()
      -- Still the same grey item there (another addon may have sold it)?
      local now = ns.Game.BagItem(it.bag, it.slot)
      if not (now and now.id == it.id) then return end
      if MerchantFrame and not MerchantFrame:IsShown() then return end
      ns.Game.UseBagItem(it.bag, it.slot)
    end, "sell junk")
  end
  if n > 0 and S().worldChat ~= false then
    ns.Print(string.format("Selling %d grey item%s for about %s.", n, n == 1 and "" or "s", ns.FormatMoney(total, true)))
  end
  return n, total
end

ns:On("MERCHANT_SHOW", function()
  ns.After(0.2, function() Up.Repair() Up.SellJunk() end, "merchant")
end)

---------------------------------------------------------------------------
-- Collect all mail: money and items, skipping cash on delivery. One letter
-- at a time with a short wait, so the server keeps up; stops when the bags
-- are full or the mailbox closes.
---------------------------------------------------------------------------
local collecting
local function bagsFull()
  local free = 0
  for bag = 0, 4 do free = free + (ns.Game.BagFree(bag) or 0) end
  return free == 0
end
local function mailOpen() return MailFrame and MailFrame:IsShown() end

-- One step of collecting: looks at letter c.i and takes one thing from it.
-- Returns the seconds to wait before the next step, or nil when done.
-- Taking is not instant, so a step that finds the thing it just took still
-- there waits again (up to 8 times) instead of taking and counting it twice.
function Up.CollectStep(c)
  if c.i < 1 or not mailOpen() then return nil end
  local _, _, _, _, money, cod, _, hasItem = call("GetInboxHeaderInfo", c.i)
  local w = c.wait
  if (cod or 0) > 0 then c.i, c.wait = c.i - 1, nil return 0.05 end
  if (money or 0) > 0 then
    if w and w.i == c.i and w.kind == "money" and w.tries < 8 then w.tries = w.tries + 1 return 0.3 end
    if w and w.i == c.i and w.kind == "money" then c.i, c.wait = c.i - 1, nil return 0.05 end -- stuck: leave it
    c.money = c.money + money
    c.wait = { i = c.i, kind = "money", tries = 0 }
    pcall(TakeInboxMoney, c.i)
    return 0.4
  end
  if hasItem then
    for a = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
      if call("GetInboxItemLink", c.i, a) then
        if w and w.i == c.i and w.kind == a and w.tries < 8 then w.tries = w.tries + 1 return 0.3 end
        if w and w.i == c.i and w.kind == a then c.i, c.wait = c.i - 1, nil return 0.05 end
        if bagsFull() then c.full = true return nil end
        c.items = c.items + 1
        c.wait = { i = c.i, kind = a, tries = 0 }
        pcall(TakeInboxItem, c.i, a)
        return 0.5
      end
    end
  end
  c.i, c.wait = c.i - 1, nil
  return 0.05
end

function Up.CollectMail()
  if collecting then return end
  local n = call("GetInboxNumItems") or 0
  if n == 0 then ns.Print("The mailbox is empty.") return end
  collecting = { i = n, money = 0, items = 0 }
  local function step()
    local c = collecting
    if not c then return end
    local wait = Up.CollectStep(c)
    if wait then ns.After(wait, step, "mail") return end
    collecting = nil
    ns.Print(string.format("Collected %s and %d item%s from the mail.%s", ns.FormatMoney(c.money, true), c.items, c.items == 1 and "" or "s",
      c.full and " Your bags are full." or ""))
  end
  step()
end

local mailButton
ns:On("MAIL_SHOW", function()
  -- Clients with their own "Open All" button do not need a second one.
  if _G["OpenAllMail"] or loaded(Up.MAIL_ADDONS) then return end
  if mailButton or not InboxFrame or S().mailCollect == false then
    if mailButton then mailButton:SetShown(S().mailCollect ~= false) end
    return
  end
  mailButton = CreateFrame("Button", nil, InboxFrame, "UIPanelButtonTemplate")
  mailButton:SetSize(110, 22)
  mailButton:SetPoint("TOP", InboxFrame, "TOP", 0, -32)
  mailButton:SetText("Collect all")
  mailButton:SetScript("OnClick", Up.CollectMail)
  mailButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Ledger: collect all mail", 1, 0.82, 0)
    GameTooltip:AddLine("Takes the money and items from every letter. Cash on delivery letters are skipped.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  mailButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
end)
ns:On("MAIL_CLOSED", function() collecting = nil end)

---------------------------------------------------------------------------
-- Price alerts: a popup when an item's auction price goes below or above
-- the price you set. Checked every 5 minutes and when the auction house
-- closes (TSM and Auctionator update their prices there).
---------------------------------------------------------------------------
function Up.SetAlert(id, below, above)
  ns.db.priceAlerts = ns.db.priceAlerts or {}
  if not below and not above then ns.db.priceAlerts[id] = nil return end
  ns.db.priceAlerts[id] = { below = below, above = above }
end

-- "<5g", ">20g 50s", "below 3g" -> "below"|"above", copper
function Up.ParseAlert(text)
  text = (text or ""):lower()
  local dir = (text:find("<") or text:find("below") or text:find("under")) and "below"
    or ((text:find(">") or text:find("above") or text:find("over")) and "above") or nil
  local g = tonumber(text:match("([%d%.]+)%s*g")) or 0
  local s = tonumber(text:match("(%d+)%s*s")) or 0
  local c = tonumber(text:match("(%d+)%s*c")) or 0
  if g == 0 and s == 0 and c == 0 then g = tonumber(text:match("([%d%.]+)")) or 0 end
  local copper = math.floor(g * 10000 + s * 100 + c + 0.5)
  if not dir or copper <= 0 then return nil end
  return dir, copper
end

function Up.CheckAlerts()
  local list = ns.db.priceAlerts
  if not list then return 0 end
  local fired = 0
  for id, a in pairs(list) do
    local link = select(2, ns.Game.ItemInfo(id))
    local price = link and ns.Prices.Auction(link)
    if price then
      local state = (a.below and price <= a.below and "below") or (a.above and price >= a.above and "above") or nil
      if state and state ~= a.state then
        fired = fired + 1
        ns.Toast(ns.Game.ItemIcon(id), "Price alert", string.format("%s is %s %s: now %s", link, state,
          ns.FormatMoney(state == "below" and a.below or a.above, true), ns.FormatMoney(price, true)), "alert")
      end
      a.state = state
    end
  end
  return fired
end
ns:On("AUCTION_HOUSE_CLOSED", function() ns.After(2, Up.CheckAlerts, "price alerts") end)
ns:Listen("READY", function() ns.Ticker(300, function() Up.CheckAlerts() end, nil, "price alerts") end)

function Up.AlertMenuItem(link)
  local id = ns.ItemIDFromLink(link)
  if not id then return nil end
  local a = ns.db.priceAlerts and ns.db.priceAlerts[id]
  return { text = a and "Price alert (on): remove" or "Price alert...", fn = function()
    if a then Up.SetAlert(id, nil, nil) ns.Print("Price alert removed.") return end
    -- Open the chat line with the command ready: type the price and Enter.
    local open = _G["ChatFrame_OpenChat"]
    if open then open("/loa pricealert " .. link .. " <") end
    ns.Print("Type a price after < (below) or > (above), for example <5g, and press Enter.")
  end }
end

-- /loa pricealert <item link or id> <5g | >20g | off
function Up.Command(arg)
  arg = arg or ""
  -- An item link (its color code can be |cffxxxxxx or a named one), or an item id.
  local a, b = arg:find("|c[^|]*|Hitem:.-|h.-|h|r")
  local link = a and arg:sub(a, b) or nil
  local id = link and ns.ItemIDFromLink(link) or tonumber(arg:match("^%s*(%d+)"))
  local rest = link and (arg:sub(1, a - 1) .. arg:sub(b + 1)) or arg:gsub("^%s*%d+", "", 1)
  if not id then
    local n = 0
    for aid, a in pairs(ns.db.priceAlerts or {}) do
      n = n + 1
      ns.Print(string.format("%s: %s%s", select(2, ns.Game.ItemInfo(aid)) or aid,
        a.below and ("below " .. ns.FormatMoney(a.below, true) .. " ") or "", a.above and ("above " .. ns.FormatMoney(a.above, true)) or ""))
    end
    if n == 0 then ns.Print("No price alerts. /loa pricealert [item] <5g  or  >20g  (shift-click an item into the line)") end
    return
  end
  if rest:lower():find("off") then Up.SetAlert(id, nil, nil) ns.Print("Price alert removed.") return end
  local dir, copper = Up.ParseAlert(rest)
  if not dir then ns.Print("Give a price with < or >, for example: <5g or >20g 50s") return end
  local a = ns.db.priceAlerts and ns.db.priceAlerts[id] or {}
  if dir == "below" then a.below = copper else a.above = copper end
  Up.SetAlert(id, a.below, a.above)
  ns.Print("Price alert set: " .. (link or ("item " .. id)) .. " " .. dir .. " " .. ns.FormatMoney(copper, true) .. ".")
end

---------------------------------------------------------------------------
-- Rested XP of characters you are not on, worked out from when they logged
-- out: 5% of a level per 8 hours in an inn or city, a quarter of that
-- outside, up to 150% of a level.
---------------------------------------------------------------------------
function Up.RestedNow(c, now)
  if not (c and c.rested and c.xpMax and c.xpMax > 0) then return c and c.rested end
  if not c.lastSeen or c == ns.char then return c.rested end
  local hours = math.max(0, ((now or time()) - c.lastSeen) / 3600)
  local rate = c.resting and 1 or 0.25
  local gained = c.xpMax * 0.05 * (hours / 8) * rate
  return math.min(c.rested + gained, c.xpMax * 1.5)
end

---------------------------------------------------------------------------
-- Daily and weekly reset (for the HUD)
---------------------------------------------------------------------------
local function num(fn)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn)
  if ok and type(v) == "number" and not ns.IsSecret(v) then return v end
end
-- Seconds to the daily and the weekly reset (nil when the game does not say).
function Up.Resets()
  local CD = C_DateAndTime
  return num(CD and CD.GetSecondsUntilDailyReset), num(CD and CD.GetSecondsUntilWeeklyReset)
end
