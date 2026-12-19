-- Price lookup: TSM (TSM_API), Auctionator (Auctionator.API.v1) and vendor.
local ADDON, ns = ...
local P = {}
ns.Prices = P

local function tsmPrice(link)
  if not (TSM_API and TSM_API.GetCustomPriceValue and TSM_API.ToItemString) then return end
  local ok, itemString = pcall(TSM_API.ToItemString, link)
  if not ok or not itemString then return end
  local ok2, value = pcall(TSM_API.GetCustomPriceValue, ns.db.settings.tsmPriceString or "dbmarket", itemString)
  if ok2 and type(value) == "number" and value > 0 then return value end
end

local function auctionatorPrice(link)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if not (api and api.GetAuctionPriceByItemLink) then return end
  local ok, value = pcall(api.GetAuctionPriceByItemLink, ADDON, link)
  if ok and type(value) == "number" and value > 0 then return value end
  local id = tonumber(link:match("item:(%d+)"))
  if id and api.GetAuctionPriceByItemID then
    ok, value = pcall(api.GetAuctionPriceByItemID, ADDON, id)
    if ok and type(value) == "number" and value > 0 then return value end
  end
end

function P.HasTSM() return TSM_API ~= nil and TSM_API.GetCustomPriceValue ~= nil end
function P.HasAuctionator() return Auctionator ~= nil and Auctionator.API ~= nil and Auctionator.API.v1 ~= nil end

-- Unit auction price for an item link, and which addon it came from.
function P.Auction(link)
  if type(link) ~= "string" then return end
  local src = ns.db.settings.priceSource
  if src == "vendor" then return end
  if src == "auto" or src == "tsm" then
    local v = tsmPrice(link)
    if v then return v, "TSM" end
  end
  if src == "auto" or src == "auctionator" then
    local v = auctionatorPrice(link)
    if v then return v, "Auctionator" end
  end
end

function P.Vendor(link)
  if type(link) ~= "string" then return end
  local sell = select(11, ns.GetItemInfo(link))
  if sell and sell > 0 then return sell end
end

-- True if the item binds on pickup (cannot be sold on the auction house).
function P.IsBoP(link)
  local bindType = select(14, ns.GetItemInfo(link))
  return bindType == 1
end

-- Value of qty x item. Uses the auction price when it is higher than vendor
-- and the item can be traded; otherwise the vendor price.
function P.Value(link, qty)
  qty = qty or 1
  -- Items on your ignore list are worth nothing in loot value.
  if ns.IsIgnored(ns.ItemIDFromLink(link)) then return 0, "Ignored", 0, nil end
  local vendor = P.Vendor(link) or 0
  local ah, source
  if not P.IsBoP(link) then ah, source = P.Auction(link) end
  if ah and ah > vendor then return ah * qty, source, vendor * qty, ah * qty end
  return vendor * qty, (vendor > 0 and "Vendor" or nil), vendor * qty, ah and ah * qty
end

-- Sum the value of an items table { [itemID] = { link, qty } }.
function P.ValueOfItems(items)
  local total = 0
  for _, it in pairs(items or {}) do total = total + (P.Value(it.link, it.qty)) end
  return total
end

-- The AH keeps 5% of every sale.
P.AH_CUT = 0.05

-- What you actually get for qty x item if you sell it: the auction price
-- after the AH cut when that beats the vendor, otherwise the vendor price.
-- Returns value, source ("TSM", "Auctionator", "Vendor" or nil).
function P.SellValue(link, qty)
  qty = qty or 1
  local vendor = P.Vendor(link) or 0
  local ah, source
  if not P.IsBoP(link) then ah, source = P.Auction(link) end
  if ah then ah = ah * (1 - ((ns.db and ns.db.settings.ahNeutral) and 0.15 or P.AH_CUT)) end
  if ah and ah > vendor then return ah * qty, source end
  return vendor * qty, (vendor > 0 and "Vendor" or nil)
end

-- A link (or a plain item string when the item is not cached yet) for an ID.
function P.LinkFor(itemID)
  if not itemID then return end
  local link = select(2, ns.GetItemInfo(itemID))
  if type(link) == "string" and link:find("item:") then return link end
  return "item:" .. itemID
end
