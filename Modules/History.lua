-- Item history on tooltips: how many you looted and sold, your average
-- auction sale and when you last sold one, how your auctions of it went,
-- and the price trend. Looted counts start with this version; sales go
-- back as far as the sales list does.
local _, ns = ...
local time, date = ns.Time, ns.Date
local H = {}
ns.History = H

local function log()
  ns.db.itemLog = ns.db.itemLog or {}
  return ns.db.itemLog
end

ns:Listen("LOOT_ITEM", function(e)
  if not (e and e.itemID and ns.db) or ns.IsSecret(e.itemID) then return end
  local L = log()
  local r = L[e.itemID]
  if not r then r = {} L[e.itemID] = r end
  r.l = (r.l or 0) + (tonumber(e.qty) or 1)
  r.lt = time()
end)

function H.Looted(id)
  local r = id and log()[id]
  return r and r.l or 0, r and r.lt
end

-- Sales per item name, all characters (rebuilt after each new sale).
local index
ns:Listen("SALE", function() index = nil end)
function H.Sold(name)
  if not name then return nil end
  if not index then
    index = {}
    for _, s in ipairs(ns.db.sales) do
      local key = s.name or (type(s.link) == "string" and s.link:match("%[(.-)%]"))
      if key then
        local e = index[key]
        if not e then e = { qty = 0, ahQty = 0, ahNet = 0, vendorQty = 0, vendorGross = 0, last = 0 } index[key] = e end
        local qty = s.qty or 1
        e.qty = e.qty + qty
        if s.kind == "auction" then
          e.ahQty, e.ahNet = e.ahQty + qty, e.ahNet + ((s.gross or 0) - (s.cut or 0))
        else
          e.vendorQty, e.vendorGross = e.vendorQty + qty, e.vendorGross + (s.gross or 0)
        end
        if (s.t or 0) >= e.last then
          e.last = s.t or e.last
          local net = s.kind == "auction" and ((s.gross or 0) - (s.cut or 0)) or (s.gross or 0)
          e.lastUnit, e.lastKind = net / math.max(qty, 1), s.kind
        end
      end
    end
  end
  return index[name]
end
function H.Reset() index = nil end

-- "3 days ago", "5h ago", "just now".
function H.Ago(t)
  local d = time() - (t or time())
  if d < 3600 then return "just now" end
  if d < 86400 then return math.floor(d / 3600) .. "h ago" end
  local days = math.floor(d / 86400)
  return days == 1 and "yesterday" or (days .. " days ago")
end

-- "1d 4h", "6h 05m", "45m".
function H.Span(sec)
  sec = math.max(math.floor(sec or 0), 0)
  if sec >= 86400 then return string.format("%dd %dh", math.floor(sec / 86400), math.floor((sec % 86400) / 3600)) end
  if sec >= 3600 then return string.format("%dh %02dm", math.floor(sec / 3600), math.floor((sec % 3600) / 60)) end
  return math.max(math.floor(sec / 60), 1) .. "m"
end

-- The lines for an item: { { label, value } }.
function H.Lines(id, link)
  local S = ns.db.settings
  local out = {}
  link = link or ns.Prices.LinkFor(id)
  if S.tipHistory ~= false then
    local name = ns.GetItemInfo(link) or ns.db.itemNamesById[id]
    if ns.IsSecret(name) then name = nil end
    local looted = H.Looted(id)
    local sold = H.Sold(name)
    local soldQty = sold and sold.qty or 0
    -- Looted counts only start with 1.4.0, so items you sold but looted
    -- before then show just the sold count instead of "0 looted".
    if looted > 0 and soldQty > 0 then out[#out + 1] = { "Looted / sold", looted .. " / " .. soldQty }
    elseif looted > 0 then out[#out + 1] = { "Looted", tostring(looted) }
    elseif soldQty > 0 then out[#out + 1] = { "Sold", tostring(soldQty) } end
    if sold and sold.ahQty > 0 then
      out[#out + 1] = { "Average auction sale", ns.FormatMoney(sold.ahNet / sold.ahQty) .. " each, " .. H.Ago(sold.last) }
    elseif sold and sold.vendorQty > 0 then
      out[#out + 1] = { "Sold to vendors", sold.vendorQty .. ", " .. H.Ago(sold.last) }
    end
    if sold and sold.lastUnit and (sold.ahQty > 0 or sold.vendorQty > 0) then
      out[#out + 1] = { "Last sold", ns.FormatMoney(sold.lastUnit) .. " each"
        .. (sold.lastKind == "auction" and " at auction, " or " to a vendor, ") .. H.Ago(sold.last) }
    end
    -- How many you have, on every character you play.
    if id and ns.Inventory then
      local who = ns.Inventory.WhoHas(id)
      local total, names = 0, {}
      for i, h in ipairs(who) do
        total = total + h.n
        if i <= 3 then names[#names + 1] = (ns.CharLabel(h.key):match("^(%S+)") or h.key) .. " " .. h.n end
      end
      if total > 0 then
        out[#out + 1] = { "You have", total .. ((#who > 1 or who[1].key ~= ns.charKey) and ("  (" .. table.concat(names, ", ") .. (#who > 3 and ", ..." or "") .. ")") or "") }
      end
    end
    local sum = ns.Auctions and ns.Auctions.ForItem(id, name)
    if sum and sum.rate then
      out[#out + 1] = { "Your auctions", math.floor(sum.rate * 100 + 0.5) .. "% sold"
        .. (sum.avgSecs and (", about " .. H.Span(sum.avgSecs) .. " to sell") or "") }
    end
  end
  if S.tipTrend ~= false and ns.Trends then
    local change, _, _, src = ns.Trends.Get(id, link)
    if change then
      local text, kind = ns.Trends.Describe(change)
      out[#out + 1] = { "Price trend", text .. (src == "TSM" and " vs TSM 60 days" or " vs 30 days")
        .. (kind == "high" and "  |cff40ff40good time to sell|r" or kind == "low" and "  |cffff6060low right now|r" or "") }
    end
  end
  return out
end

ns.OnItemTooltip(function(tt, id, link)
  local lines = H.Lines(id, link)
  if #lines == 0 then return end
  tt:AddLine(" ")
  for i, l in ipairs(lines) do
    tt:AddDoubleLine((i == 1 and "|cffe8b860Ledger:|r " or "  ") .. l[1], l[2], 0.8, 0.8, 0.8, 1, 1, 1)
  end
  if tt.Show then tt:Show() end
end)
