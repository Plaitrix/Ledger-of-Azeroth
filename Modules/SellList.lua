-- Sell list: everything in the bags and banks of your characters, sorted by
-- where it sells best (the auction house or a vendor, the same math as the
-- sell hint on tooltips), with what you get after the auction house cut.
-- Items you mark "keep" move to a list of their own. A character's bank is
-- included once you opened it on that character.
local _, ns = ...
local SL = {}
ns.SellList = SL

local function kept()
  local s = ns.db.settings
  s.sellKeep = s.sellKeep or {}
  return s.sellKeep
end

function SL.IsKept(id) return kept()[id] == true end
function SL.Keep(id, on)
  kept()[id] = on and true or nil
  ns:Fire("SELLLIST")
end

local function byTotal(a, b)
  if a.total ~= b.total then return a.total > b.total end
  return (a.name or "") < (b.name or "")
end

-- charKey: one character, or nil for all of them.
-- Returns { ah = {}, vendor = {}, kept = {}, totalAH, totalVendor, loading }
-- with entries { key, id, link, name, icon, qty, by = { { key, bags, bank } },
-- verdict ("ah" | "close" | "vendor"), unit, total, vendor, deposit, bound }.
-- Soulbound copies of an item that sells on the auction house get an entry
-- of their own in the vendor part (bound = true).
function SL.Build(charKey)
  local items = {}
  for key, c in pairs(ns.db.chars) do
    if not c.legacy and c.inv and (not charKey or key == charKey) then
      for _, where in ipairs({ "bags", "bank" }) do
        local bound = c.inv[where .. "Bound"] or {}
        for id, qty in pairs(c.inv[where] or {}) do
          local e = items[id]
          if not e then e = { qty = 0, bound = 0, map = {} } items[id] = e end
          e.qty = e.qty + qty
          e.bound = e.bound + math.min(bound[id] or 0, qty)
          local b = e.map[key]
          if not b then b = { key = key, bags = 0, bank = 0 } e.map[key] = b end
          b[where] = b[where] + qty
        end
      end
    end
  end
  local out = { ah = {}, vendor = {}, kept = {}, totalAH = 0, totalVendor = 0, loading = 0 }
  local keep = kept()
  for id, e in pairs(items) do
    local link = ns.Prices.LinkFor(id)
    local name, _, _, _, _, _, _, _, _, icon = ns.GetItemInfo(link)
    if type(name) ~= "string" then
      out.loading = out.loading + 1 -- not in the item cache yet; shows on a later look
    else
      local verdict, net, deposit, vendor = ns.SellHint.Evaluate(link)
      if verdict then
        local by = {}
        for _, b in pairs(e.map) do by[#by + 1] = b end
        table.sort(by, function(a, b) return (a.bags + a.bank) > (b.bags + b.bank) end)
        local function add(qty, how, bound)
          local unit = (how == "vendor") and vendor or net
          local x = {
            key = bound and (id .. ":bound") or id, id = id, link = link, name = name, icon = icon, qty = qty, by = by,
            verdict = how, unit = unit or 0, deposit = deposit, vendor = vendor, bound = bound,
          }
          x.total = math.floor(x.unit * qty + 0.5)
          if x.total <= 0 then return end
          if keep[id] then
            out.kept[#out.kept + 1] = x
          elseif how == "vendor" then
            out.vendor[#out.vendor + 1] = x
            out.totalVendor = out.totalVendor + x.total
          else
            out.ah[#out.ah + 1] = x
            out.totalAH = out.totalAH + x.total
          end
        end
        if verdict == "vendor" then
          add(e.qty, "vendor")
        else
          if e.qty - e.bound > 0 then add(e.qty - e.bound, verdict) end
          if e.bound > 0 then add(e.bound, "vendor", true) end
        end
      end
    end
  end
  table.sort(out.ah, byTotal)
  table.sort(out.vendor, byTotal)
  table.sort(out.kept, byTotal)
  SL.loading = out.loading > 0
  return out
end

-- Items that were not cached yet arrive a moment later: refresh the window
-- once (at most every half second) while the sell list waits for them.
local queued = false
ns:On("GET_ITEM_INFO_RECEIVED", function()
  if not SL.loading or queued then return end
  queued = true
  C_Timer.After(0.5, function()
    queued = false
    if ns.MainWindow and ns.MainWindow.Refresh then ns.MainWindow.Refresh() end
  end)
end)
