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
local time = ns.Time
local Up = {}
ns.Upkeep = Up

local function S() return ns.db.settings end
local function call(name, ...) return ns.Game.Call(_G, name, ...) end

-- Addons that repair or sell junk by themselves.
Up.REPAIR_ADDONS = { "AutoRepair", "Repairer", "AutoRepairSell", "Vendomatic", "Vendorer", "AutoVendor", "Peddler" }
Up.JUNK_ADDONS = { "Scrap", "Vendor", "SellJunk", "AutoSell", "AutoVendor", "Vendomatic", "Vendorer", "Peddler", "AutoRepairSell", "Jimmy" }
local function loaded(list)
  for _, name in ipairs(list) do
    local ok, on = pcall(function()
      if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) end
      local f = _G["IsAddOnLoaded"]
      return f and f(name)
    end)
    if ok and on then return name end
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
  local list = ns.char and ns.char.deaths or {}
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
  local other = loaded(Up.REPAIR_ADDONS)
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
  local other = loaded(Up.JUNK_ADDONS)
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
function Up.CollectMail()
  if collecting then return end
  local n = call("GetInboxNumItems") or 0
  if n == 0 then ns.Print("The mailbox is empty.") return end
  collecting = { i = n, money = 0, items = 0 }
  local function step()
    local c = collecting
    if not c then return end
    if c.i < 1 or not (MailFrame and MailFrame:IsShown()) then
      collecting = nil
      ns.Print(string.format("Collected %s and %d item%s from the mail.", ns.FormatMoney(c.money, true), c.items, c.items == 1 and "" or "s"))
      return
    end
    local _, _, _, _, money, cod, _, hasItem = call("GetInboxHeaderInfo", c.i)
    if (cod or 0) > 0 then c.i = c.i - 1 ns.After(0.05, step, "mail") return end
    if (money or 0) > 0 then
      c.money = c.money + money
      pcall(TakeInboxMoney, c.i)
      ns.After(0.4, step, "mail")
      return
    end
    if hasItem then
      if bagsFull() then collecting = nil ns.Print("Your bags are full: stopped collecting mail.") return end
      for a = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
        if call("GetInboxItemLink", c.i, a) then
          c.items = c.items + 1
          pcall(TakeInboxItem, c.i, a)
          ns.After(0.5, step, "mail")
          return
        end
      end
    end
    c.i = c.i - 1
    ns.After(0.05, step, "mail")
  end
  step()
end

local mailButton
ns:On("MAIL_SHOW", function()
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

function Up.AlertMenuItem(link)
  local id = ns.ItemIDFromLink(link)
  if not id then return nil end
  local a = ns.db.priceAlerts and ns.db.priceAlerts[id]
  return { text = a and "Price alert (on): remove" or "Price alert...", fn = function()
    if a then Up.SetAlert(id, nil, nil) ns.Print("Price alert removed.") return end
    ns.Print("Type: /loa pricealert " .. link .. " <5g   (or >20g)")
  end }
end

-- /loa pricealert <item link or id> <5g | >20g | off
function Up.Command(arg)
  local link = arg:match("|H(item:[^|]+)|h") and arg:match("(|c%x+|Hitem:.-|h|r)")
  local id = link and ns.ItemIDFromLink(link) or tonumber(arg:match("^(%d+)"))
  local rest = link and arg:gsub(link:gsub("%p", "%%%0"), "") or arg:gsub("^%d+", "")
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
