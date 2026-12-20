-- The current play session: gold, loot value, XP and per-hour rates.
local _, ns = ...
local time, date = ns.Time, ns.Date
local S = {}
ns.Session = S

-- Past sessions (5 minutes or longer) are kept in a history. A session in
-- which nothing happened (no loot, gold change, XP or crafts: standing
-- around AFK) is not saved.
local function archive(d)
  if not (ns.db and d and (d.elapsed or 0) >= 300) then return end
  local crafts = d.crafting and d.crafting.crafts or 0
  if (d.coinLooted or 0) == 0 and (d.moneyNet or 0) == 0 and (d.xp or 0) == 0 and crafts == 0 and not next(d.items or {}) then return end
  local best, bestT = nil, 0
  for z, t in pairs(d.zones or {}) do if t > bestT then best, bestT = z, t end end
  local items = {}
  for _, it in pairs(d.items or {}) do items[#items + 1] = { link = it.link, qty = it.qty, v = (ns.Prices.Value(it.link, it.qty)) or 0 } end
  table.sort(items, function(a, b) return a.v > b.v end)
  local top = {}
  for i = 1, math.min(5, #items) do top[i] = { link = items[i].link, qty = items[i].qty, v = items[i].v } end
  local value = ns.Prices.ValueOfItems(d.items)
  local rec = {
    t = d.startTime or time(), char = ns.charKey, duration = d.elapsed, zone = best,
    coin = d.coinLooted or 0, value = value, xp = d.xp or 0, net = d.moneyNet or 0,
    gph = ns.PerHour((d.coinLooted or 0) + value, d.elapsed), top = top,
    levels = d.levelsGained, crafts = crafts > 0 and crafts or nil, kinds = #items,
  }
  table.insert(ns.db.sessions, 1, rec)
  while #ns.db.sessions > 200 do table.remove(ns.db.sessions) end
  return rec
end

local function current()
  local zones = {}
  for z, t in pairs(S.zones or {}) do zones[z] = t end
  local seg = ns.Segments and ns.Segments.Current()
  if seg and not seg.run and seg.zone then zones[seg.zone] = (zones[seg.zone] or 0) + (GetTime() - seg.start) end
  return { startTime = S.startTime, elapsed = S.Elapsed(), coinLooted = S.coinLooted, moneyNet = S.moneyNet,
    items = S.items, xp = S.xp, zones = zones, levelsGained = S.levelsGained,
    crafting = ns.Crafting and ns.Crafting.session }
end

-- quiet: no summary window (used at login).
function S.Reset(quiet)
  local rec = S.start and archive(current())
  if rec and not quiet and ns.db.settings.sessionSummary ~= false and ns.ShowSessionSummary then
    ns.ShowSessionSummary(rec)
  end
  S.autoPaused = nil
  S.zones = {}
  S.start = GetTime()
  S.startTime = time()
  S.paused = nil
  if ns.Segments and ns.Segments.SetPaused then ns.Segments.SetPaused(false) end
  S.pausedTotal = 0
  S.coinLooted = 0      -- raw gold picked up from loot
  S.moneyNet = 0        -- every money change, all sources
  S.items = {}          -- [itemID] = { link, qty }
  S.lootLog = {}        -- newest first: { t, link, qty, src, zone }
  S.xp = 0
  S.lastXP = UnitXP("player")
  S.lastMaxXP = UnitXPMax("player")
  S.lastLevel = UnitLevel("player")
  S.levelsGained = 0
  ns:Fire("SESSION_RESET")
end

function S.Elapsed()
  if not S.start then return 0 end
  local now = S.paused or GetTime()
  return now - S.start - (S.pausedTotal or 0)
end

local function setPaused(on)
  if on and not S.paused then
    S.paused = GetTime()
  elseif not on and S.paused then
    S.pausedTotal = S.pausedTotal + (GetTime() - S.paused)
    S.paused = nil
  end
  if ns.Segments and ns.Segments.SetPaused then ns.Segments.SetPaused(S.paused ~= nil) end
end

-- Why the session should pause by itself right now: "afk", "taxi" (on a
-- flight path), "city" (in a capital city), or nil. Each has its own option.
function S.AutoReason()
  local st = ns.db and ns.db.settings
  if not st then return nil end
  if st.pauseOnAFK ~= false and ns.UnitYes(UnitIsAFK, "player") then return "afk" end
  if st.pauseOnTaxi ~= false and ns.UnitYes(UnitOnTaxi, "player") then return "taxi" end
  if st.pauseInCity ~= false and ns.Segments and ns.Segments.InCity and ns.Segments.InCity() then return "city" end
  return nil
end

-- You pausing or resuming by hand always wins: a hand pause is never
-- resumed for you, and resuming by hand in a city (or on a flight) keeps
-- the session running until you have left it.
function S.TogglePause()
  S.autoPaused = nil
  setPaused(not S.paused)
  S.autoHold = (not S.paused and S.AutoReason()) and true or nil
  return S.paused ~= nil
end

-- AFK, a flight path or a capital city pauses the session, and it resumes
-- by itself afterwards, so that time does not drag gold per hour down.
function S.CheckAuto()
  if not S.start or not ns.db then return end
  local why = S.AutoReason()
  if not why then S.autoHold = nil end
  if why and not S.paused and not S.autoHold then
    setPaused(true)
    S.autoPaused = why
    ns:Fire("SESSION_PAUSE")
  elseif why and S.paused and S.autoPaused then
    S.autoPaused = why
  elseif not why and S.paused and S.autoPaused then
    setPaused(false)
    S.autoPaused = nil
    ns:Fire("SESSION_PAUSE")
  end
end
ns:On("PLAYER_FLAGS_CHANGED", function(_, unit) if unit == "player" then S.CheckAuto() end end)
local function soon() C_Timer.After(1.5, S.CheckAuto) end
for _, e in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED" }) do
  ns:On(e, soon)
end

local WHY = { afk = "paused, AFK", taxi = "paused on the flight", city = "paused in the city" }
function S.PauseText()
  if not S.paused then return "" end
  return WHY[S.autoPaused] or "paused"
end

function S.ItemValue() return ns.Prices.ValueOfItems(S.items) end

-- Gold per hour counts looted gold plus the value of looted items.
function S.GoldPerHour()
  return ns.PerHour(S.coinLooted + S.ItemValue(), S.Elapsed())
end

-- Net change in your gold from every source, per hour.
function S.CashPerHour()
  return ns.PerHour(S.moneyNet, S.Elapsed())
end

function S.XPPerHour() return ns.PerHour(S.xp, S.Elapsed()) end

function S.TimeToLevel()
  local rate = S.XPPerHour()
  if rate <= 0 then return nil end
  local remaining = UnitXPMax("player") - UnitXP("player")
  return remaining / rate * 3600
end

-- A session survives /reload and short relogs: it is saved on logout and
-- picked up again if you are back within 15 minutes.
local RESUME_WINDOW = 15 * 60
ns:On("PLAYER_LOGOUT", function()
  if not (S.start and ns.char) then return end
  local log = {}
  for i = 1, math.min(#S.lootLog, 100) do log[i] = S.lootLog[i] end
  ns.char.session = {
    saved = time(), startTime = S.startTime, elapsed = S.Elapsed(), paused = S.paused ~= nil, autoPaused = S.autoPaused, autoHold = S.autoHold,
    coinLooted = S.coinLooted, moneyNet = S.moneyNet, items = S.items, lootLog = log,
    xp = S.xp, levelsGained = S.levelsGained, zones = S.zones,
    crafting = ns.Crafting and ns.Crafting.session,
  }
end)

ns:Listen("READY", function()
  local saved = ns.char and ns.char.session
  ns.char.session = nil
  if not (saved and saved.saved and time() - saved.saved < RESUME_WINDOW) then
    archive(saved)
    return S.Reset(true)
  end
  S.zones = saved.zones or {}
  S.start = GetTime() - (saved.elapsed or 0)
  S.startTime = saved.startTime or time()
  S.pausedTotal = 0
  S.paused = saved.paused and GetTime() or nil
  -- A pause Ledger made by itself (city, flight, AFK) stays one after a
  -- reload, so it still resumes by itself once you leave. Before, it came
  -- back as a hand pause and stayed paused for good.
  S.autoPaused = S.paused and saved.autoPaused or nil
  S.autoHold = saved.autoHold
  if ns.Segments and ns.Segments.SetPaused then ns.Segments.SetPaused(S.paused ~= nil) end
  S.coinLooted, S.moneyNet = saved.coinLooted or 0, saved.moneyNet or 0
  S.items, S.lootLog = saved.items or {}, saved.lootLog or {}
  S.xp, S.levelsGained = saved.xp or 0, saved.levelsGained or 0
  S.lastXP, S.lastMaxXP, S.lastLevel = UnitXP("player"), UnitXPMax("player"), UnitLevel("player")
  if saved.crafting and ns.Crafting then ns.Crafting.session = saved.crafting end
  ns:Fire("SESSION_RESUMED")
  C_Timer.After(2, S.CheckAuto)
end)

-- While paused the session ignores everything (the daily/weekly/monthly
-- ledger keeps counting regardless).
ns:Listen("MONEY", function(delta, cat)
  if not S.start or S.paused then return end
  S.moneyNet = S.moneyNet + delta
  if cat == "loot" and delta > 0 then S.coinLooted = S.coinLooted + delta end
end)

ns:Listen("LOOT_ITEM", function(entry)
  if not S.start or S.paused then return end
  local id = entry.itemID
  if id then
    local it = S.items[id]
    if it then it.qty = it.qty + entry.qty else S.items[id] = { link = entry.link, qty = entry.qty } end
  end
  table.insert(S.lootLog, 1, entry)
  local max = ns.db.settings.maxLootLog or 500
  if #S.lootLog > max then table.remove(S.lootLog) end
end)

local function onXP()
  if not S.start then return end
  local cur, max, level = UnitXP("player"), UnitXPMax("player"), UnitLevel("player")
  if ns.IsSecret(cur) or ns.IsSecret(max) then return end
  local delta
  if level > S.lastLevel then
    delta = (S.lastMaxXP - S.lastXP) + cur
    S.levelsGained = S.levelsGained + (level - S.lastLevel)
  else
    delta = cur - S.lastXP
  end
  if delta > 0 and not S.paused then
    S.xp = S.xp + delta
    ns:Fire("XP", delta)
  end
  S.lastXP, S.lastMaxXP, S.lastLevel = cur, max, level
end
ns:On("PLAYER_XP_UPDATE", onXP)

-- Time per zone in this session (for the history's main zone).
ns:Listen("SEGMENT_END", function(seg)
  if not S.start or S.paused or seg.run or not seg.zone then return end
  S.zones = S.zones or {}
  S.zones[seg.zone] = (S.zones[seg.zone] or 0) + (GetTime() - seg.start)
end)
