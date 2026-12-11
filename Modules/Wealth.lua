-- Wealth: gold on every character at the end of each day, plus what the
-- items in your bags and bank are worth (net worth = gold + items).
local _, ns = ...
local Wl = {}
ns.Wealth = Wl

local function itemsValue(bags)
  if not (C_Container and C_Container.GetContainerNumSlots) then return nil end
  local total = 0
  for _, bag in ipairs(bags) do
    local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
    for slot = 1, (ok and n or 0) do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if info and info.hyperlink and not info.hasNoValue then
        total = total + (ns.Prices.Value(info.hyperlink, info.stackCount or 1) or 0)
      end
    end
  end
  return total
end

local BAGS = { 0, 1, 2, 3, 4 }
local BANK = { -1, 5, 6, 7, 8, 9, 10, 11 }

local function snapshot()
  local c = ns.char
  if not c then return end
  local gold = GetMoney()
  if ns.IsSecret(gold) then return end
  c.gold = gold
  c.goldDays = c.goldDays or {}
  c.worthDays = c.worthDays or {}
  local day = ns.DayKey()
  c.goldDays[day] = gold
  c.worthDays[day] = gold + (c.bagValue or 0) + (c.bankValue or 0)
  c.lastSeen = time()
end

local bagPending
local function scanBags()
  if bagPending then return end
  bagPending = true
  C_Timer.After(3, function()
    bagPending = nil
    local v = itemsValue(BAGS)
    if v and ns.char then ns.char.bagValue = v snapshot() ns:Fire("WEALTH") end
  end)
end

local function scanBank()
  local v = itemsValue(BANK)
  if v and ns.char then ns.char.bankValue = v ns.char.bankScanned = time() snapshot() ns:Fire("WEALTH") end
end

ns:Listen("READY", function() snapshot() scanBags() end)
ns:On("PLAYER_MONEY", snapshot)
ns:On("BAG_UPDATE_DELAYED", scanBags)
ns:On("BANKFRAME_OPENED", function() C_Timer.After(0.5, scanBank) end)
ns:On("PLAYERBANKSLOTS_CHANGED", function() C_Timer.After(0.5, scanBank) end)

-- Every character right now: { key, gold, bags, bank, total }.
function Wl.Characters()
  local out = {}
  for key, c in pairs(ns.db.chars) do
    if c.gold and not c.legacy then
      local bags, bank = c.bagValue or 0, c.bankValue or 0
      out[#out + 1] = { key = key, gold = c.gold, bags = bags, bank = bank, total = c.gold + bags + bank, bankScanned = c.bankScanned }
    end
  end
  table.sort(out, function(a, b) return a.total > b.total end)
  return out
end

-- Account total per day for the last n days (each character's last known
-- value carried forward). Returns array of { key, gold, worth }.
function Wl.History(n)
  n = n or 30
  local noon = time({ year = tonumber(date("%Y")), month = tonumber(date("%m")), day = tonumber(date("%d")), hour = 12 })
  local days = {}
  for i = n - 1, 0, -1 do days[#days + 1] = date("%Y-%m-%d", noon - i * 86400) end
  local out = {}
  for i, key in ipairs(days) do out[i] = { key = key, gold = 0, worth = 0, known = false } end
  for _, c in pairs(ns.db.chars) do
    local lastG, lastW
    -- value before the window starts
    for k, v in pairs(c.goldDays or {}) do if k < days[1] and (not lastG or k > lastG[1]) then lastG = { k, v } end end
    for k, v in pairs(c.worthDays or {}) do if k < days[1] and (not lastW or k > lastW[1]) then lastW = { k, v } end end
    local g, w = lastG and lastG[2], lastW and lastW[2]
    for i, key in ipairs(days) do
      if c.goldDays and c.goldDays[key] then g = c.goldDays[key] end
      if c.worthDays and c.worthDays[key] then w = c.worthDays[key] end
      if g then out[i].gold = out[i].gold + g out[i].known = true end
      if w or g then out[i].worth = out[i].worth + (w or g) end
    end
  end
  return out
end

-- Change in account gold since the start of a day key (nil if unknown).
function Wl.GoldChange(sinceKey)
  local h = Wl.History(40)
  -- Balance at the end of the day before the period; if tracking started
  -- later, the first day we know of.
  local base
  for _, d in ipairs(h) do
    if d.key < sinceKey and d.known then base = d end
  end
  if not base then for _, d in ipairs(h) do if d.known then base = d break end end end
  if not base then return end
  return h[#h].gold - base.gold
end
