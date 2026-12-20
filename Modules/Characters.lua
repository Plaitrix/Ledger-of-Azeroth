-- Characters: a time ledger (how long you play each day, and doing what),
-- /played totals, instance lockouts, and a snapshot of each character
-- (zone, rested XP, last seen) for the Characters tab.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Ch = {}
ns.Characters = Ch

local TICK = 30
local KEEP_DAYS = 400

-- Time ledger: char.playDays[day] = { t = seconds, farm, instance, afk, world }
local lastTick
local function category()
  if ns.UnitYes(UnitIsAFK, "player") then return "afk" end
  if ns.Segments and ns.Segments.Farming() then return "farm" end
  if IsInInstance and IsInInstance() then return "instance" end
  return "world"
end

function Ch.Tick()
  local c = ns.char
  if not c then return end
  local now = GetTime()
  local dt = lastTick and (now - lastTick) or 0
  lastTick = now
  if dt <= 0 then return end
  dt = math.min(dt, TICK * 2) -- a long gap (loading, sleep) counts as at most two ticks
  c.playDays = c.playDays or {}
  local key = ns.DayKey()
  local d = c.playDays[key] or { t = 0 }
  c.playDays[key] = d
  d.t = d.t + dt
  local cat = category()
  d[cat] = (d[cat] or 0) + dt
  if c.played then c.playedNow = c.played + (time() - (c.playedAt or time())) end
end

-- Snapshot of the character you play.
function Ch.Snapshot()
  local c = ns.char
  if not c then return end
  c.lastSeen = time()
  c.level = UnitLevel("player") or c.level
  c.zone = (GetRealZoneText and GetRealZoneText()) or c.zone
  if UnitXP then c.xp, c.xpMax = UnitXP("player"), UnitXPMax("player") end
  c.rested = GetXPExhaustion and GetXPExhaustion() or nil
  c.resting = ns.UnitYes(function() return IsResting and IsResting() end) or nil
  if UnitRace then c.race = UnitRace("player") end
end

-- Seconds played per day key for a character, and the split.
function Ch.Played(charKey, sinceKey)
  local c = ns.db.chars[charKey]
  local sum = { t = 0, farm = 0, instance = 0, afk = 0, world = 0 }
  for k, d in pairs(c and c.playDays or {}) do
    if not sinceKey or k >= sinceKey then
      for f in pairs(sum) do sum[f] = sum[f] + (d[f] or 0) end
    end
  end
  return sum
end
function Ch.WeekKey() return ns.DayKey(time() - 6 * 86400) end

-- /played: the total from the game, kept up to date between asks.
function Ch.Total(charKey)
  local c = ns.db.chars[charKey]
  if not c or not c.played then return nil end
  if charKey == ns.charKey then return c.played + (time() - (c.playedAt or time())) end
  return c.played
end
function Ch.AskPlayed()
  if RequestTimePlayed then pcall(RequestTimePlayed) end
end
ns:On("TIME_PLAYED_MSG", function(_, total, level)
  local c = ns.char
  if not c or type(total) ~= "number" then return end
  c.played, c.playedLevel, c.playedAt = total, level, time()
  ns:Fire("CHARACTERS")
end)

---------------------------------------------------------------------------
-- Lockouts
---------------------------------------------------------------------------
function Ch.ReadLockouts()
  local c = ns.char
  if not (c and GetNumSavedInstances and GetSavedInstanceInfo) then return end
  local list = {}
  for i = 1, GetNumSavedInstances() or 0 do
    local name, _, reset, _, locked, extended, _, isRaid, _, diffName, total, killed = GetSavedInstanceInfo(i)
    if name and (locked or extended) and (reset or 0) > 0 then
      list[#list + 1] = { name = name, diff = diffName, reset = time() + reset, raid = isRaid or nil, total = total, killed = killed }
    end
  end
  c.lockouts = list
  ns:Fire("CHARACTERS")
end
ns:On("UPDATE_INSTANCE_INFO", function() Ch.ReadLockouts() end)

-- Lockouts on every character that are still running: { key, name, diff, reset, total, killed }.
function Ch.Lockouts()
  local out, now = {}, time()
  for key, c in pairs(ns.db.chars) do
    if not c.legacy then
      for _, l in ipairs(c.lockouts or {}) do
        if l.reset > now then
          local e = { key = key }
          for k, v in pairs(l) do e[k] = v end
          out[#out + 1] = e
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.reset ~= b.reset then return a.reset < b.reset end return a.name < b.name end)
  return out
end

-- Instances entered in the last hour, on the whole account (Classic caps
-- this at five; whether Forever does is not known).
function Ch.InstancesThisHour()
  local n, since = 0, time() - 3600
  for _, r in ipairs(ns.db.runs or {}) do
    if (r.startTime or 0) >= since and r.type ~= "Battleground" and r.type ~= "Arena" then n = n + 1 end
  end
  local cur = ns.Segments and ns.Segments.Current()
  if cur and cur.run and cur.run ~= "Battleground" and cur.run ~= "Arena" and (cur.startTime or 0) >= since then n = n + 1 end
  return n
end

-- Characters, sorted: the one you play first, then by level, then A to Z.
function Ch.List()
  local out = {}
  for key, c in pairs(ns.db.chars) do
    if not c.legacy then out[#out + 1] = { key = key, c = c } end
  end
  table.sort(out, function(a, b)
    if (a.key == ns.charKey) ~= (b.key == ns.charKey) then return a.key == ns.charKey end
    if (a.c.level or 0) ~= (b.c.level or 0) then return (a.c.level or 0) > (b.c.level or 0) end
    return a.key < b.key
  end)
  return out
end

local function prune()
  local cut = ns.DayKey(time() - KEEP_DAYS * 86400)
  for _, c in pairs(ns.db.chars) do
    for k in pairs(c.playDays or {}) do if k < cut then c.playDays[k] = nil end end
  end
end

ns:Listen("READY", function()
  lastTick = GetTime()
  Ch.Snapshot()
  prune()
  if RequestRaidInfo then pcall(RequestRaidInfo) end
  if ns.db.settings.playedAtLogin then ns.After(6, Ch.AskPlayed) end
  ns.Ticker(TICK, function() Ch.Tick() end)
end)
ns:On("PLAYER_LEVEL_UP", function() ns.After(1, Ch.Snapshot) end)
ns:On("ZONE_CHANGED_NEW_AREA", function() Ch.Snapshot() end)
ns:On("PLAYER_LOGOUT", function() Ch.Tick() Ch.Snapshot() end)
ns:On("PLAYER_UPDATE_RESTING", function() Ch.Snapshot() end)
