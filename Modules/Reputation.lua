-- Reputation: every faction's standing on every character, what you gained
-- today, this week and this session, rep per hour and time to the next
-- standing, goals per faction, and where the rep came from (quests,
-- instances or the open world).
local _, ns = ...
local time, date = ns.Time, ns.Date
local R = {}
ns.Reputation = R

R.NAMES = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
R.COLORS = {
  { 0.8, 0.13, 0.13 }, { 0.8, 0.25, 0.13 }, { 0.75, 0.4, 0.15 }, { 0.85, 0.7, 0.1 },
  { 0.3, 0.7, 0.25 }, { 0.25, 0.7, 0.45 }, { 0.25, 0.65, 0.7 }, { 0.6, 0.45, 0.85 },
}
local KEEP_DAYS = 120
local QUEST_WINDOW = 3 -- seconds after a quest turn-in that count as quest rep

function R.Name(reaction)
  local n = reaction and _G["FACTION_STANDING_LABEL" .. reaction]
  return (type(n) == "string" and n ~= "") and n or R.NAMES[reaction or 4] or "?"
end
function R.Color(reaction) return R.COLORS[reaction or 4] or R.COLORS[4] end

local function char() return ns.char end
local function store(c)
  c = c or char()
  c.rep = c.rep or {}
  return c.rep
end
local function days(c)
  c = c or char()
  c.repDays = c.repDays or {}
  return c.repDays
end
local function goals()
  local s = ns.db.settings
  s.repGoals = s.repGoals or {}
  s.repGoals[ns.charKey] = s.repGoals[ns.charKey] or {}
  return s.repGoals[ns.charKey]
end

-- One faction as plain fields, from whichever API the client has.
local function read(index)
  if C_Reputation and C_Reputation.GetFactionDataByIndex then
    local ok, d = pcall(C_Reputation.GetFactionDataByIndex, index)
    if ok and type(d) == "table" then
      return { id = d.factionID, name = d.name, reaction = d.reaction, lo = d.currentReactionThreshold,
        hi = d.nextReactionThreshold, value = d.currentStanding, header = d.isHeader, child = d.isChild,
        headerRep = d.isHeaderWithRep, war = d.atWarWith, watched = d.isWatched }
    end
    return nil
  end
  if GetFactionInfo then
    local name, _, reaction, lo, hi, value, war, _, header, _, hasRep, watched, child, id = GetFactionInfo(index)
    if name then
      return { id = id, name = name, reaction = reaction, lo = lo, hi = hi, value = value, header = header,
        child = child, headerRep = hasRep, war = war, watched = watched }
    end
  end
end
local function count()
  if C_Reputation and C_Reputation.GetNumFactions then
    local ok, n = pcall(C_Reputation.GetNumFactions)
    return ok and n or 0
  end
  return GetNumFactions and GetNumFactions() or 0
end
local function byID(id)
  if C_Reputation and C_Reputation.GetFactionDataByID then
    local ok, d = pcall(C_Reputation.GetFactionDataByID, id)
    if ok and type(d) == "table" and d.name then
      return { id = id, name = d.name, reaction = d.reaction, lo = d.currentReactionThreshold, hi = d.nextReactionThreshold,
        value = d.currentStanding, war = d.atWarWith, watched = d.isWatched }
    end
  end
end

-- What a scan found last, to see changes.
local last = {}
local lastQuest = 0
R.session = { start = time(), gains = {} } -- factionID -> rep this session

local function source()
  if GetTime() - lastQuest <= QUEST_WINDOW then return "quest" end
  if IsInInstance then
    local inside = IsInInstance()
    if inside then return "instance" end
  end
  return "world"
end

local function gained(id, delta, name)
  local key = ns.DayKey()
  local d = days()
  d[key] = d[key] or {}
  local e = d[key][id] or { n = 0 }
  d[key][id] = e
  e.n = e.n + delta
  local src = source()
  e[src] = (e[src] or 0) + delta
  R.session.gains[id] = (R.session.gains[id] or 0) + delta
  ns:Fire("REPUTATION", id, delta, name)
end
R.Gained = gained -- the simulator gains reputation through here too

local function standingChanged(f, oldReaction)
  local up = f.reaction > oldReaction
  local text = f.name .. ": " .. R.Name(f.reaction)
  if ns.db.settings.repAlert == false then
    if up and goals()[f.id] and f.reaction >= goals()[f.id] then goals()[f.id] = nil end
    return
  end
  if ns.Toast then ns.Toast("Interface\\Icons\\INV_Misc_Note_02", up and "New standing" or "Standing dropped", text) end
  if up and ns.Tracker then ns.Tracker.Sound("goal") end
  local goal = goals()[f.id]
  if up and goal and f.reaction >= goal then
    ns.Print("Reputation goal reached: " .. f.name .. " is " .. R.Name(f.reaction) .. ".")
    goals()[f.id] = nil
  end
end

-- Read every listed faction (and the ones we know by ID, in case their
-- header is folded in the reputation window).
function R.Scan()
  if not char() then return end
  local rep = store()
  local seen, header = {}, nil
  for i = 1, count() do
    local f = read(i)
    if f and f.name then
      if f.header and not f.child then header = f.name end
      if f.id and f.id > 0 and (not f.header or f.headerRep) then
        f.group = header
        seen[f.id] = f
      end
    end
  end
  for id in pairs(rep) do
    if not seen[id] then
      local f = byID(id)
      if f then f.group = rep[id].group seen[id] = f end
    end
  end
  for id, f in pairs(seen) do
    local old = last[id]
    if old and f.value and old.value and f.value ~= old.value then
      gained(id, f.value - old.value, f.name)
      if f.reaction and old.reaction and f.reaction ~= old.reaction then standingChanged(f, old.reaction) end
    end
    last[id] = { value = f.value, reaction = f.reaction }
    rep[id] = { name = f.name, group = f.group, reaction = f.reaction, lo = f.lo, hi = f.hi, value = f.value, war = f.war or nil,
      watched = f.watched or nil, t = time() }
  end
  char().repScanned = time()
end

-- Trim old days.
local function prune()
  local cut = ns.DayKey(time() - KEEP_DAYS * 86400)
  for k in pairs(days()) do if k < cut then days()[k] = nil end end
end

ns:Listen("READY", function()
  R.session = { start = time(), gains = {} }
  wipe(last)
  R.Scan()
  prune()
end)
ns:On("UPDATE_FACTION", function() R.Scan() end)
ns:On("QUEST_TURNED_IN", function() lastQuest = GetTime() end)
ns:On("FACTION_STANDING_CHANGED", function() R.Scan() end)

---------------------------------------------------------------------------
-- Reading
---------------------------------------------------------------------------
-- Factions of a character (default: the one the window shows), sorted by
-- group then A to Z. Each: { id, name, group, reaction, lo, hi, value, ... }.
function R.List(charKey)
  local c = ns.db.chars[charKey or ns.ViewKey()]
  local out = {}
  for id, f in pairs(c and c.rep or {}) do
    local e = {}
    for k, v in pairs(f) do e[k] = v end
    e.id = id
    out[#out + 1] = e
  end
  table.sort(out, function(a, b)
    if (a.group or "") ~= (b.group or "") then return (a.group or "~") < (b.group or "~") end
    return a.name < b.name
  end)
  return out
end

-- Progress inside the current standing: done, needed, fraction.
function R.Progress(f)
  local lo, hi, v = f.lo or 0, f.hi or 0, f.value or 0
  if hi <= lo then return 0, 0, 1 end
  return v - lo, hi - lo, math.min(math.max((v - lo) / (hi - lo), 0), 1)
end

-- Rep gained since a day key (inclusive), per faction, with sources.
function R.Gains(sinceKey, charKey)
  local c = ns.db.chars[charKey or ns.ViewKey()]
  local out = {}
  for k, list in pairs(c and c.repDays or {}) do
    if k >= sinceKey then
      for id, e in pairs(list) do
        local o = out[id] or { n = 0, quest = 0, instance = 0, world = 0 }
        out[id] = o
        o.n = o.n + (e.n or 0)
        o.quest, o.instance, o.world = o.quest + (e.quest or 0), o.instance + (e.instance or 0), o.world + (e.world or 0)
      end
    end
  end
  return out
end
function R.Today(charKey) return R.Gains(ns.DayKey(), charKey) end
function R.Week(charKey) return R.Gains(ns.DayKey(time() - 6 * 86400), charKey) end

-- Rep per hour this session for a faction (only for the character you play).
function R.PerHour(id)
  local g = R.session.gains[id]
  if not g or g <= 0 then return nil end
  local secs = math.max(time() - (R.session.start or time()), 60)
  return g * 3600 / secs
end
-- Seconds to the next standing at this session's pace.
function R.ETA(f)
  local ph = R.PerHour(f.id)
  if not ph or not f.hi or not f.value or f.hi <= f.value then return nil end
  return (f.hi - f.value) * 3600 / ph
end

-- Goals: a target standing (reaction number) per faction, per character.
function R.Goal(id) return goals()[id] end
function R.SetGoal(id, reaction)
  goals()[id] = (reaction and reaction > 0) and reaction or nil
  ns:Fire("REPUTATION")
end
-- Rep still needed to reach a goal standing, from thresholds we know:
-- the standard ladder (36000 / 21000 / 12000 / 6000 / 3000 per step).
local STEP = { [1] = 36000, [2] = 3000, [3] = 3000, [4] = 3000, [5] = 6000, [6] = 12000, [7] = 21000, [8] = 999 }
function R.ToGoal(f, goal)
  if not goal or not f.reaction or f.reaction >= goal then return 0 end
  local need = (f.hi or 0) - (f.value or 0)
  for r = f.reaction + 1, goal - 1 do need = need + (STEP[r] or 0) end
  return need
end

-- Every character's standing with a faction, best first.
function R.Alts(id)
  local out = {}
  for key, c in pairs(ns.db.chars) do
    local f = not c.legacy and c.rep and c.rep[id]
    if f then out[#out + 1] = { key = key, reaction = f.reaction, value = f.value, lo = f.lo, hi = f.hi } end
  end
  table.sort(out, function(a, b) if (a.value or 0) ~= (b.value or 0) then return (a.value or 0) > (b.value or 0) end return a.key < b.key end)
  return out
end

-- The faction with this name on the character you play (rep guides).
function R.Find(name)
  if not name then return nil end
  local low = name:lower()
  for id, f in pairs(char() and store() or {}) do
    if f.name and f.name:lower() == low then local e = { id = id } for k, v in pairs(f) do e[k] = v end return e end
  end
end

-- Show a faction on the game's reputation bar.
function R.Watch(id)
  if C_Reputation and C_Reputation.SetWatchedFactionByID then pcall(C_Reputation.SetWatchedFactionByID, id)
  elseif SetWatchedFactionIndex then
    for i = 1, count() do local f = read(i) if f and f.id == id then pcall(SetWatchedFactionIndex, i) break end end
  end
  R.Scan()
end
