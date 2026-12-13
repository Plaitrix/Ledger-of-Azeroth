-- Watching while you farm: items you track on the HUD (with an optional
-- target count), an alert for big drops, and a target for the farm session
-- (gold or time).
local _, ns = ...
local T = {}
ns.Tracker = T

local MAX_TRACKED = 8

local function list()
  ns.db.settings.track = ns.db.settings.track or {}
  return ns.db.settings.track
end
T.List = list

function T.Find(id)
  for i, e in ipairs(list()) do if e.id == id then return e, i end end
end

-- How many you have in your bags.
function T.Count(id)
  local n
  if C_Item and C_Item.GetItemCount then
    local ok, c = pcall(C_Item.GetItemCount, id)
    if ok then n = c end
  elseif GetItemCount then
    local ok, c = pcall(GetItemCount, id)
    if ok then n = c end
  end
  n = ns.Safe(n)
  return type(n) == "number" and n or 0
end

-- src: who added it (a guide id); those go away when the guide stops.
-- Returns true when the item was added.
function T.Add(id, target, src)
  id = tonumber(id)
  if not id then return false end
  local e = T.Find(id)
  if e then
    if target then e.target, e.reached = target, nil ns:Fire("TRACKER") end
    return false
  end
  if #list() >= MAX_TRACKED then
    ns.Print("You can track up to " .. MAX_TRACKED .. " items. Remove one first (/loa untrack).")
    return false
  end
  list()[#list() + 1] = { id = id, target = target, src = src }
  ns:Fire("TRACKER")
  return true
end

function T.Remove(id)
  local _, i = T.Find(tonumber(id))
  if i then table.remove(list(), i) ns:Fire("TRACKER") end
end

function T.RemoveSource(src)
  local l, changed = list(), false
  for i = #l, 1, -1 do
    if l[i].src == src then table.remove(l, i) changed = true end
  end
  if changed then ns:Fire("TRACKER") end
end

function T.Clear() wipe(list()) ns:Fire("TRACKER") end

-- Track or stop tracking (Alt-click on an item row).
function T.Toggle(id)
  id = tonumber(id)
  if not id then return end
  if T.Find(id) then T.Remove(id) return false end
  return T.Add(id)
end

-- Looted in the running farm session (or this play session): { [itemID] = qty }.
function T.Looted()
  local farm = ns.Segments.FarmItems()
  if farm then return farm end
  local out = {}
  for id, it in pairs(ns.Session.items or {}) do out[id] = it.qty end
  return out
end

---------------------------------------------------------------------------
-- Alerts
---------------------------------------------------------------------------
function T.Sound(kind)
  if ns.db.settings.alertSound == false or not PlaySound then return end
  local id = 8959 -- raid warning
  if SOUNDKIT then
    if kind == "drop" or kind == "goal" then id = SOUNDKIT.UI_EPICLOOT_TOAST or SOUNDKIT.RAID_WARNING or id
    else id = SOUNDKIT.RAID_WARNING or id end
  end
  pcall(PlaySound, id, "Master")
end

local function alert(icon, title, text, kind)
  if ns.Toast then ns.Toast(icon, title, text) else ns.Print(title, text or "") end
  T.Sound(kind)
end
T.Alert = alert

local function checkTargets()
  for _, e in ipairs(list()) do
    if e.target and not e.reached and T.Count(e.id) >= e.target then
      e.reached = true
      local link = ns.Prices.LinkFor(e.id)
      local name, _, _, _, _, _, _, _, _, icon = ns.GetItemInfo(link)
      alert(icon, "Target reached", e.target .. " x " .. (name or link))
    end
  end
end
T.CheckTargets = checkTargets

-- Best drop of the play session, and the big drop alert.
T.best = nil
ns:Listen("LOOT_ITEM", function(entry)
  if not (entry and entry.link) then return end
  local value = ns.Prices.Value(entry.link, entry.qty or 1)
  if not T.best or value > T.best.value then
    T.best = { link = entry.link, qty = entry.qty or 1, value = value, t = time() }
  end
  local th = (ns.db.settings.dropAlert or 0) * 10000
  if th > 0 and value >= th then
    local icon = select(10, ns.GetItemInfo(entry.link))
    alert(icon, "Big drop: " .. ns.FormatMoney(value, true), entry.link .. ((entry.qty or 1) > 1 and (" x" .. entry.qty) or ""), "drop")
  end
  if #list() > 0 then C_Timer.After(0.5, checkTargets) end
end)
ns:Listen("SESSION_RESET", function() T.best = nil end)

---------------------------------------------------------------------------
-- Farm session target: "200g", "200", "90m", "1h", "1h30m" or "off".
---------------------------------------------------------------------------
function T.ParseTarget(text)
  text = (text or ""):lower():gsub("%s+", "")
  if text == "" or text == "off" or text == "none" or text == "0" then return false end
  local h, m = text:match("^(%d+)h(%d*)m?$")
  if h then return { secs = tonumber(h) * 3600 + (tonumber(m) or 0) * 60 } end
  m = text:match("^(%d+)m$") or text:match("^(%d+)min$")
  if m then return { secs = tonumber(m) * 60 } end
  local g = text:match("^(%d+)g?$")
  if g and tonumber(g) > 0 then return { gold = tonumber(g) * 10000 } end
  return nil
end

-- Returns ok, message.
function T.SetFarmTarget(text)
  local target = T.ParseTarget(text)
  if target == nil then return false, "Use a gold amount (200 or 200g) or a time (45m, 1h, 1h30m), or off." end
  if not ns.Segments.Farming() then return false, "Start a farm session first, then set its target." end
  ns.Segments.SetTarget(target or nil)
  if not target then return true, "Farm target cleared." end
  return true, "Farm target: " .. (target.gold and ns.FormatMoney(target.gold, true) or ns.FormatDuration(target.secs)) .. "."
end

-- Progress of the farm target: done (0..1), text for the HUD.
function T.TargetProgress(fs)
  local t = fs and fs.target
  if not t then return nil end
  if t.gold then
    local made = fs.coin + fs.value
    return math.min(made / t.gold, 1), ns.FormatMoney(made, true) .. " / " .. ns.FormatMoney(t.gold, true)
  elseif t.secs then
    return math.min(fs.time / t.secs, 1), math.floor(fs.time / 60) .. " / " .. math.floor(t.secs / 60) .. "m"
  end
end

local function checkFarm()
  local fs = ns.Segments.Farm()
  local t = fs and fs.target
  if not t or t.done then return end
  if t.gold and fs.coin + fs.value >= t.gold then
    t.done = true
    alert("Interface\\Icons\\INV_Misc_Coin_01", "Farm target reached",
      ns.FormatMoney(fs.coin + fs.value, true) .. " in " .. ns.FormatDuration(fs.time) .. " (" .. ns.FormatMoney(fs.gph, true) .. "/h)")
  elseif t.secs and fs.time >= t.secs then
    t.done = true
    alert("Interface\\Icons\\INV_Misc_PocketWatch_01", "Farm time is up",
      ns.FormatDuration(fs.time) .. ": " .. ns.FormatMoney(fs.coin + fs.value, true) .. " (" .. ns.FormatMoney(fs.gph, true) .. "/h)")
  end
end

ns:Listen("READY", function()
  ns:On("BAG_UPDATE_DELAYED", function() if #list() > 0 then checkTargets() end end)
  C_Timer.NewTicker(2, function()
    local ok, err = pcall(checkFarm)
    if not ok then ns.LogError(err, "farm target") end
  end)
end)

-- A finished lap on a route.
ns:Listen("ROUTE_LAP", function(r, secs)
  if ns.db.settings.lapAlert == false then return end
  local st = ns.Routes.Stats(r)
  ns.Print("Lap " .. (st and st.laps or 1) .. " on " .. r.name .. ": " .. ns.FormatDuration(secs) ..
    ((st and st.bestLap == secs and st.laps > 1) and " (best so far)" or "") .. ".")
end)
