-- Gear wish list: items a character wants (best in slot or an upgrade),
-- what they cost on the auction house when they can be bought, which alt
-- already holds one, and where they come from, learned from your own runs,
-- loot and the vendors you visit. No drop tables are shipped.
-- settings.wish[charKey][itemID] = { tag = "bis" | "upgrade", note, added, got, src = { [text] = count } }
local _, ns = ...
local time, date = ns.Time, ns.Date
local Wi = {}
ns.WishList = Wi

Wi.TAGS = { bis = "Best in slot", upgrade = "Upgrade" }

local function all()
  local s = ns.db.settings
  s.wish = s.wish or {}
  return s.wish
end
local function mine(key)
  key = key or ns.charKey
  local a = all()
  a[key] = a[key] or {}
  return a[key]
end

function Wi.Get(id, key) return mine(key)[id] end

function Wi.Add(id, tag, key, note)
  if not id then return end
  local e = mine(key)[id]
  if e then
    e.tag = tag or e.tag
  else
    mine(key)[id] = { tag = tag or "upgrade", added = time(), note = note }
    Wi.Check()
  end
  ns:Fire("WISHLIST")
  return true
end

function Wi.Remove(id, key)
  if ns.Undo then ns.Undo.Keep("Took an item off the wish list", { mine(key) }, { "WISHLIST" }) end
  mine(key)[id] = nil
  ns:Fire("WISHLIST")
end

function Wi.Toggle(link, key)
  local id = ns.ItemIDFromLink(link) or tonumber(link)
  if not id then return end
  if mine(key)[id] then
    Wi.Remove(id, key)
    ns.Print("Taken off your wish list: " .. (select(2, ns.GetItemInfo(id)) or link))
  else
    Wi.Add(id, "upgrade", key)
    ns.Print("On your wish list: " .. (select(2, ns.GetItemInfo(id)) or link) .. " (/loa wish to see it)")
  end
end

function Wi.SetTag(id, tag, key)
  local e = mine(key)[id]
  if e then e.tag = tag ns:Fire("WISHLIST") end
end

function Wi.SetGot(id, got, key)
  local e = mine(key)[id]
  if e then e.got = got and time() or nil ns:Fire("WISHLIST") end
end

-- "/loa wish <item link, name or ID>"
function Wi.AddText(text)
  local id = ns.Mailer.ItemFromText(text)
  if not id then ns.Print("Could not find that item. Shift-click it into the command, or use its ID.") return end
  Wi.Toggle(id)
end

-- Equip slot name and sort order of an item.
local SLOT_ORDER = { INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CLOAK = 4, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5,
  INVTYPE_WRIST = 6, INVTYPE_HAND = 7, INVTYPE_WAIST = 8, INVTYPE_LEGS = 9, INVTYPE_FEET = 10, INVTYPE_FINGER = 11, INVTYPE_TRINKET = 12,
  INVTYPE_WEAPON = 13, INVTYPE_2HWEAPON = 13, INVTYPE_WEAPONMAINHAND = 13, INVTYPE_WEAPONOFFHAND = 14, INVTYPE_SHIELD = 14,
  INVTYPE_HOLDABLE = 14, INVTYPE_RANGED = 15, INVTYPE_RANGEDRIGHT = 15, INVTYPE_THROWN = 15, INVTYPE_RELIC = 15 }
function Wi.Slot(id)
  local loc = select(9, ns.GetItemInfo(id))
  if type(loc) ~= "string" or loc == "" then return "Other", 99 end
  local name = _G[loc]
  return (type(name) == "string" and name) or loc:gsub("^INVTYPE_", ""):lower(), SLOT_ORDER[loc] or 50
end

-- Can it be bought: binds when equipped (or does not bind).
function Wi.Buyable(id)
  local bind = select(14, ns.GetItemInfo(id))
  return bind ~= nil and bind ~= 1 and bind ~= 4
end

-- Where it comes from: learned sources plus boss drops seen in your runs.
-- Returns a list of { text, n }, most seen first.
function Wi.Sources(id)
  local map = {}
  for _, r in ipairs(ns.db.runs or {}) do
    for boss, b in pairs(r.bossLoot or {}) do
      if b.items and b.items[id] then
        local t = boss .. " in " .. (r.instance or "?")
        map[t] = (map[t] or 0) + 1
      end
    end
  end
  for _, list in pairs(all()) do
    local e = list[id]
    for t, n in pairs(e and e.src or {}) do map[t] = math.max(map[t] or 0, n) end
  end
  local out = {}
  for t, n in pairs(map) do out[#out + 1] = { text = t, n = n } end
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.text < b.text end)
  return out
end

local function learn(id, text)
  for _, list in pairs(all()) do
    local e = list[id]
    if e then
      e.src = e.src or {}
      e.src[text] = (e.src[text] or 0) + 1
    end
  end
end

-- Who wants this item: { key, e }.
function Wi.WantedBy(id)
  local out = {}
  for key, list in pairs(all()) do
    if list[id] and not list[id].got and ns.db.chars[key] then out[#out + 1] = { key = key, e = list[id] } end
  end
  return out
end

-- Every open wish of a character as a list, with prices: { id, e, slot, order, buyable, price, src }.
function Wi.List(key)
  local out = {}
  for id, e in pairs(mine(key or ns.ViewKey())) do
    local slot, order = Wi.Slot(id)
    local link = ns.Prices.LinkFor(id)
    local buyable = Wi.Buyable(id)
    local price, src
    if buyable then price, src = ns.Prices.Auction(link) end
    out[#out + 1] = { id = id, e = e, slot = slot, order = order, buyable = buyable, price = price, src = src, link = link,
      name = ns.Inventory.Name(id) }
  end
  table.sort(out, function(a, b)
    if (a.e.got ~= nil) ~= (b.e.got ~= nil) then return a.e.got == nil end
    if a.order ~= b.order then return a.order < b.order end
    return a.name < b.name
  end)
  return out
end

-- Hours of your best farm it takes to pay for a price.
function Wi.FarmHours(price)
  local best = ns.Segments and ns.Segments.BestFarm()
  if not (best and best.gph and best.gph > 0 and price) then return nil, best end
  return price / best.gph, best
end

-- A gold goal for the price, with the item as the note.
function Wi.SaveFor(id)
  local link = ns.Prices.LinkFor(id)
  local price = ns.Prices.Auction(link)
  if not price then ns.Print("No auction price for that item yet.") return end
  local g = ns.Goals.Add(math.ceil(price / 10000), ns.charKey, nil, ns.Inventory.Name(id))
  if g then ns.Print("New gold goal: " .. ns.FormatMoney(g.target, true) .. " for " .. ns.Inventory.Name(id) .. ".") end
end

-- Tick off wishes that are now in your bags, bank or worn.
function Wi.Check()
  if not ns.char then return end
  for id, e in pairs(mine()) do
    if not e.got then
      local a, b = ns.Inventory.Count(ns.charKey, id)
      local equipped = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
      local worn = equipped and equipped(id)
      if (a or 0) + (b or 0) > 0 or worn then
        e.got = time()
        if ns.Toast then ns.Toast(select(10, ns.GetItemInfo(id)), "Wish list", "You got " .. ns.Inventory.Name(id) .. "!") end
      end
    end
  end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
ns:Listen("INVENTORY", function() Wi.Check() end)
ns:On("PLAYER_EQUIPMENT_CHANGED", function() Wi.Check() end)

-- A wished item dropped: say so, and remember where.
ns:Listen("LOOT_ITEM", function(entry)
  local id = entry and entry.itemID
  if not id or ns.IsSecret(id) then return end
  local wanted = Wi.WantedBy(id)
  if #wanted == 0 then return end
  local where = entry.zone or "?"
  local seg = ns.Segments and ns.Segments.Current()
  if seg and seg.run and seg.instance then where = seg.instance end
  learn(id, (entry.src == "quest" and "Quest reward in " or "Looted in ") .. where)
  local names = {}
  for _, w in ipairs(wanted) do names[#names + 1] = ns.CharLabel(w.key) end
  local txt = (entry.link or "") .. " for " .. table.concat(names, ", ")
  if ns.Toast then ns.Toast(select(10, ns.GetItemInfo(id)), "Wish list item!", txt, "wish") end
  if ns.Sound then ns.Sound.Play("wish") ns.Sound.Speak("wish", "Wish list item", txt) end
end)

-- A vendor sells a wished item: remember the vendor and the price.
ns:On("MERCHANT_SHOW", function()
  if not (GetMerchantNumItems and GetMerchantItemLink) then return end
  local npc = UnitName and UnitName("npc") or "a vendor"
  for i = 1, GetMerchantNumItems() or 0 do
    local link, price = ns.MerchantItem(i)
    local id = ns.ItemIDFromLink(link)
    if id and #Wi.WantedBy(id) > 0 then
      learn(id, "Sold by " .. tostring(npc) .. " in " .. (ns.GetZoneName() or "?") .. ((price and price > 0) and (" for " .. ns.FormatMoney(price, true)) or ""))
      ns.Print("This vendor sells " .. link .. " from your wish list.")
    end
  end
end)

-- Ctrl+Alt-click any item (bags, chat links, loot, the character pane) to
-- put it on the wish list or take it off.
if hooksecurefunc and HandleModifiedItemClick then
  hooksecurefunc("HandleModifiedItemClick", ns.Guard(function(link)
    if type(link) == "string" and link:find("item:") and IsControlKeyDown() and IsAltKeyDown() and not IsShiftKeyDown() then
      Wi.Toggle(link)
    end
  end, "wish click"))
end

ns.OnItemTooltip(function(tt, id)
  if not id then return end
  for _, w in ipairs(Wi.WantedBy(id)) do
    local label = Wi.TAGS[w.e.tag] or "Wish"
    tt:AddLine("|cffffd100Wish list|r: " .. label .. " for " .. ns.CharLabel(w.key), 0.8, 0.8, 0.85)
  end
end)

ns:Listen("READY", function() C_Timer.After(5, Wi.Check) end)
