-- Logbook: three quiet recorders whose numbers later releases build on.
--
-- 1. Skill points: which recipe, node or skinned mob gave a profession
--    point, and at which skill. Real chances per recipe for crafting guides
--    (the cheapest way to level a profession).
--      db.skillUps[skill][what] = { c = recipe spell id | k = gather kind,
--        t = last time, b = { [skill, rounded down to 5] = { n = tries, u = points } } }
-- 2. Boss fights: how long each boss took, and the tries that failed.
--      run.fights[boss] = { secs, at, wipes, wipeSecs }, run.wipes, run.deaths
--      db.bossTimes[boss] = { kills, secs, best, wipes, inst }
-- 3. Lost time in a farm session: seconds dead, at vendors, mail, the bank
--    or the auction house, on flights, in a city, AFK or paused by hand, and
--    seconds with full bags. For honest gold per hour (1.6.0).
--      farm.lost = { dead, vendor, travel, city, afk, paused, bags, off }
--      (off = seconds the farm clock stood still; bags overlaps the rest)
local _, ns = ...
local time = ns.Time
local LB = {}
ns.Logbook = LB

local function db(key)
  ns.db[key] = ns.db[key] or {}
  return ns.db[key]
end

---------------------------------------------------------------------------
-- 1. Skill points
---------------------------------------------------------------------------
LB.STEP = 5
LB.WINDOW = 4 -- seconds between the thing you did and its skill point
-- Skill lines of the gathering kinds Ledger knows, and every profession
-- (a weapon skill going up never counts as a profession point).
local KIND_LINE = { Mining = 186, Herbalism = 182, Skinning = 393, Fishing = 356 }
local PROFESSION = { [171] = true, [164] = true, [333] = true, [202] = true, [182] = true, [773] = true, [755] = true,
  [165] = true, [186] = true, [393] = true, [197] = true, [185] = true, [129] = true, [356] = true }

local ranks      -- { [skill] = { rank, max, id } }, as last read
local last       -- the last thing you did: { t, what, skill, c, k, counted = bucket }
local pending    -- a point that came before its action: { t, skill, rank }

local function bucket(rank) return math.floor(math.max(rank, 0) / LB.STEP) * LB.STEP end
local function entry(skill, a)
  local s = db("skillUps")
  s[skill] = s[skill] or {}
  local e = s[skill][a.what]
  if not e then e = { c = a.c, k = a.k, b = {} } s[skill][a.what] = e end
  e.t = time()
  return e
end
local function cell(e, b)
  e.b[b] = e.b[b] or { n = 0, u = 0 }
  return e.b[b]
end

local function credit(a, skill, rank)
  local b = bucket(rank - 1)
  local e = entry(skill, a)
  if a.counted ~= b then
    -- The try was counted under another skill level (or not yet): move it.
    if a.counted and a.skill == skill then
      local old = cell(e, a.counted)
      old.n = math.max(0, old.n - 1)
      if old.n == 0 and old.u == 0 then e.b[a.counted] = nil end
    end
    local c = cell(e, b)
    c.n = c.n + 1
  end
  local c = cell(e, b)
  c.u = c.u + 1
  a.skill, a.counted, a.up = skill, b, true
  ns:Fire("SKILL_POINT", skill, rank, a.what)
end

-- Something that can give a point: { what = name, skill = name or nil,
-- c = recipe spell id, k = gather kind }.
function LB.Action(a, now)
  if not (ns.db and type(a) == "table" and type(a.what) == "string" and a.what ~= "") then return end
  if ns.db.settings.skillBook == false then return end
  now = now or GetTime()
  a.t = now
  ranks = ranks or ns.Game.Skills()
  if a.skill and not ranks[a.skill] then a.skill = nil end
  last = a
  -- A point that arrived just before (gathering: the point comes with the
  -- cast, the loot a moment later).
  if pending and now - pending.t <= LB.WINDOW and (a.skill == nil or a.skill == pending.skill) then
    local p = pending
    pending = nil
    credit(a, p.skill, p.rank)
    return
  end
  if a.skill then
    local b = bucket(ranks[a.skill].rank)
    local c = cell(entry(a.skill, a), b)
    c.n = c.n + 1
    a.counted = b
  end
end

-- A skill went up by one.
function LB.Point(skill, rank, now)
  now = now or GetTime()
  if last and not last.up and now - last.t <= LB.WINDOW and (last.skill == nil or last.skill == skill) then
    credit(last, skill, rank)
  else
    pending = { t = now, skill = skill, rank = rank }
  end
end

-- Reads your skills again and reports every profession that went up by one.
function LB.Scan(skills, now)
  skills = skills or ns.Game.Skills()
  local old = ranks
  ranks = skills
  if not old then return 0 end
  local n = 0
  for name, s in pairs(skills) do
    local o = old[name]
    if o and s.rank == o.rank + 1 and (s.id == nil or PROFESSION[s.id]) then
      LB.Point(name, s.rank, now)
      n = n + 1
    end
  end
  return n
end

-- Chance of a point: points and tries at a skill level (its step of 5),
-- or over every level when rank is nil. nil when never tried.
function LB.SkillChance(skill, what, rank)
  local e = ns.db.skillUps and ns.db.skillUps[skill] and ns.db.skillUps[skill][what]
  if not e then return nil end
  local n, u = 0, 0
  for b, c in pairs(e.b) do
    if rank == nil or b == bucket(rank) then n, u = n + c.n, u + c.u end
  end
  if n == 0 then return nil end
  return u / n, u, n
end

-- Rows for a list: { skill, what, n, u, lo, hi, t, c, k }, newest first.
function LB.SkillRows()
  local out = {}
  for skill, list in pairs(ns.db.skillUps or {}) do
    for what, e in pairs(list) do
      local n, u, lo, hi = 0, 0, nil, nil
      for b, c in pairs(e.b) do
        n, u = n + c.n, u + c.u
        if not lo or b < lo then lo = b end
        if not hi or b > hi then hi = b end
      end
      if n > 0 then out[#out + 1] = { skill = skill, what = what, n = n, u = u, lo = lo, hi = hi + LB.STEP - 1, t = e.t or 0, c = e.c, k = e.k } end
    end
  end
  table.sort(out, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.what < b.what end)
  return out
end

local function scanSoon() ns.After(0.6, function() LB.Scan() end, "skill points") end
ns:Listen("CRAFTED", function(spellID)
  local r = ns.db and ns.db.crafting and ns.db.crafting[spellID]
  if not (r and r.name) then return end
  LB.Action({ what = r.name, skill = r.profession, c = spellID })
  scanSoon()
end)
ns:Listen("NODE_GATHERED", function(c)
  if type(c) ~= "table" or type(c.name) ~= "string" then return end
  local line = KIND_LINE[c.kind]
  LB.Action({ what = c.name, skill = line and ns.Game.SkillName(line) or nil, k = c.kind })
  scanSoon()
end)
ns:On("SKILL_LINES_CHANGED", function() if ns.db then LB.Scan() end end)
ns:On("CHAT_MSG_SKILL", function() if ns.db then scanSoon() end end)

---------------------------------------------------------------------------
-- 2. Boss fights
---------------------------------------------------------------------------
local fight -- { name, t }
function LB.FightStart(name, now)
  if type(name) ~= "string" then fight = nil return end
  fight = { name = name, t = now or GetTime() }
end
-- seg = the running dungeon or raid segment (ns.Segments.Current()).
function LB.FightEnd(seg, name, won, now)
  now = now or GetTime()
  local secs = (fight and fight.name == name) and math.max(0, now - fight.t) or nil
  fight = nil
  if not (seg and seg.run and type(name) == "string") then return nil end
  seg.fights = seg.fights or {}
  local f = seg.fights[name] or { wipes = 0 }
  seg.fights[name] = f
  if won then
    f.secs = secs and math.floor(secs + 0.5) or nil
    f.at = math.floor(now - (seg.start or now) + 0.5)
  else
    f.wipes = f.wipes + 1
    f.wipeSecs = (f.wipeSecs or 0) + (secs and math.floor(secs + 0.5) or 0)
    seg.wipes = (seg.wipes or 0) + 1
  end
  return f
end
-- A finished run: its fights go into the lasting numbers per boss.
function LB.RunDone(seg)
  if not (seg and seg.run and seg.fights) then return end
  local t = db("bossTimes")
  for boss, f in pairs(seg.fights) do
    local e = t[boss] or { kills = 0, secs = 0, wipes = 0 }
    t[boss] = e
    e.inst = seg.instance or seg.zone or e.inst
    e.wipes = e.wipes + (f.wipes or 0)
    if f.secs then
      e.kills, e.secs = e.kills + 1, e.secs + f.secs
      if not e.best or f.secs < e.best then e.best = f.secs end
    end
  end
end
-- "fight 1m 20s, 2 wipes" for a run's boss, or nil.
function LB.FightText(run, boss)
  local f = run and run.fights and run.fights[boss]
  if not f then return nil end
  local parts = {}
  if f.secs then parts[#parts + 1] = "fight " .. ns.FormatDuration(f.secs) end
  if (f.wipes or 0) > 0 then parts[#parts + 1] = f.wipes .. (f.wipes == 1 and " wipe" or " wipes") end
  return #parts > 0 and table.concat(parts, ", ") or nil
end
-- Your usual and best time on a boss: avg, best, kills, wipes (nil: none).
function LB.BossTime(boss)
  local e = ns.db.bossTimes and ns.db.bossTimes[boss]
  if not e or (e.kills or 0) == 0 then return nil end
  return e.secs / e.kills, e.best, e.kills, e.wipes or 0
end

ns:On("ENCOUNTER_START", function(_, _, name) LB.FightStart(ns.Safe(name)) end)
ns:On("ENCOUNTER_END", function(_, _, name, _, _, success)
  LB.FightEnd(ns.Segments and ns.Segments.Current(), ns.Safe(name), ns.Safe(success) == 1)
end)
ns:On("PLAYER_DEAD", function()
  local seg = ns.Segments and ns.Segments.Current()
  if seg and seg.run then seg.deaths = (seg.deaths or 0) + 1 end
end)
ns:Listen("SEGMENT_END", function(seg) LB.RunDone(seg) end)

---------------------------------------------------------------------------
-- 3. Lost time in a farm session
---------------------------------------------------------------------------
LB.LOST = { -- in the order they are told
  { "vendor", "at vendors, mail, bank or auction house" },
  { "travel", "on flights" },
  { "city", "in a city" },
  { "dead", "dead" },
  { "afk", "AFK" },
  { "paused", "paused by hand" },
}
local open = {}   -- windows that are open now: merchant, mail, auction, bank, trainer
local bagsFull = false

-- What you are doing instead of farming right now (nil: farming), and
-- whether the farm clock runs.
function LB.State()
  local S = ns.Session
  local clock = not (S and S.paused)
  if ns.UnitYes(UnitIsDeadOrGhost, "player") then return "dead", clock end
  if next(open) then return "vendor", clock end
  if ns.UnitYes(UnitOnTaxi, "player") then return "travel", clock end
  if ns.Segments.InCity and ns.Segments.InCity() then return "city", clock end
  if ns.UnitYes(UnitIsAFK, "player") then return "afk", clock end
  if not clock then return "paused", clock end
  return nil, clock
end

-- Adds dt seconds to a farm session's lost time.
function LB.Tick(farm, dt, state, clock, full)
  if not farm or not dt or dt <= 0 then return end
  local l = farm.lost
  if not l then l = {} farm.lost = l end
  if state then l[state] = (l[state] or 0) + dt end
  if clock == false then l.off = (l.off or 0) + dt end
  if full then l.bags = (l.bags or 0) + dt end
end

-- Seconds not farming in a saved farm session (or a live one).
function LB.LostSecs(lost)
  local n = 0
  for _, k in ipairs(LB.LOST) do n = n + ((lost and lost[k[1]]) or 0) end
  return n
end
-- "12m 00s not farming: 5m 10s at vendors..., 4m 00s on flights. Bags full
-- for 2m 00s." or nil when under a minute was lost.
function LB.LostText(lost)
  if type(lost) ~= "table" then return nil end
  local total = LB.LostSecs(lost)
  local parts = {}
  for _, k in ipairs(LB.LOST) do
    local s = lost[k[1]] or 0
    if s >= 30 then parts[#parts + 1] = ns.FormatDuration(s) .. " " .. k[2] end
  end
  local text
  if total >= 60 and #parts > 0 then text = ns.FormatDuration(total) .. " not farming: " .. table.concat(parts, ", ") .. "." end
  if (lost.bags or 0) >= 30 then text = (text and (text .. " ") or "") .. "Bags full for " .. ns.FormatDuration(lost.bags) .. "." end
  return text
end
-- Gold per hour over the whole trip: the farm clock's time plus the time
-- it stood still. nil when nothing stood still.
function LB.TripGph(rec)
  local off = rec and rec.lost and rec.lost.off or 0
  if off < 60 then return nil end
  return ns.PerHour((rec.coin or 0) + (rec.value or 0), (rec.duration or 0) + off)
end

local WINDOWS = {
  MERCHANT_SHOW = { "merchant", true }, MERCHANT_CLOSED = { "merchant" },
  MAIL_SHOW = { "mail", true }, MAIL_CLOSED = { "mail" },
  AUCTION_HOUSE_SHOW = { "auction", true }, AUCTION_HOUSE_CLOSED = { "auction" },
  BANKFRAME_OPENED = { "bank", true }, BANKFRAME_CLOSED = { "bank" },
  TRAINER_SHOW = { "trainer", true }, TRAINER_CLOSED = { "trainer" },
}
for event, w in pairs(WINDOWS) do
  ns:On(event, function() open[w[1]] = w[2] end)
end
local function readBags()
  local free = ns.Game.FreeSlots()
  bagsFull = free == 0
end
ns:On("BAG_UPDATE_DELAYED", readBags)

ns:Listen("READY", function()
  ns.After(5, function() ranks = ns.Game.Skills() readBags() end, "logbook")
  local lastTick = GetTime()
  ns.Ticker(1, function()
    local now = GetTime()
    local dt = math.min(now - lastTick, 5)
    lastTick = now
    local farm = ns.Segments and ns.Segments.FarmLive and ns.Segments.FarmLive()
    if not farm or ns.simulating then return end
    local state, clock = LB.State()
    LB.Tick(farm, dt, state, clock, bagsFull)
  end, nil, "farm lost time")

  if not ns.Sim or LB.simAdded then return end
  LB.simAdded = true
  ns.Sim.Add("skillpoint", "A craft that gives a skill point is counted with its skill level", { "db.skillUps" }, function()
    local keepRanks, keepLast, keepPending = ranks, last, pending
    ranks, last, pending = { ["Sim smithing"] = { rank = 52, id = 164 } }, nil, nil
    LB.Action({ what = "Sim bar", skill = "Sim smithing", c = 1 }, 100)
    LB.Action({ what = "Sim bar", skill = "Sim smithing", c = 1 }, 103)
    LB.Scan({ ["Sim smithing"] = { rank = 53, id = 164 } }, 103.5)
    local chance, u, n = LB.SkillChance("Sim smithing", "Sim bar", 52)
    -- A gather: the point comes first, the loot after.
    LB.Scan({ ["Sim smithing"] = { rank = 53, id = 164 }, ["Sim mining"] = { rank = 10, id = 186 } }, 200)
    LB.Scan({ ["Sim smithing"] = { rank = 53, id = 164 }, ["Sim mining"] = { rank = 11, id = 186 } }, 201)
    LB.Action({ what = "Sim vein", skill = "Sim mining", k = "Mining" }, 202)
    local _, gu, gn = LB.SkillChance("Sim mining", "Sim vein", 10)
    ranks, last, pending = keepRanks, keepLast, keepPending
    if not (chance == 0.5 and u == 1 and n == 2) then return false, "craft: " .. tostring(u) .. " of " .. tostring(n) end
    if not (gu == 1 and gn == 1) then return false, "gather: " .. tostring(gu) .. " of " .. tostring(gn) end
    return true
  end)
  ns.Sim.Add("bossfight", "A wipe and a kill are timed per boss", { "db.bossTimes" }, function()
    local keep = fight
    local seg = { run = "Dungeon", instance = "Sim Keep", start = 0 }
    LB.FightStart("Sim Lord", 100)
    LB.FightEnd(seg, "Sim Lord", false, 160)
    LB.FightStart("Sim Lord", 300)
    LB.FightEnd(seg, "Sim Lord", true, 390)
    LB.RunDone(seg)
    fight = keep
    local f = seg.fights["Sim Lord"]
    if not (f.secs == 90 and f.wipes == 1 and f.wipeSecs == 60 and f.at == 390 and seg.wipes == 1) then return false, "fight not timed" end
    local avg, best, kills, wipes = LB.BossTime("Sim Lord")
    if not (avg == 90 and best == 90 and kills == 1 and wipes == 1) then return false, "boss numbers wrong" end
    if LB.FightText(seg, "Sim Lord") ~= "fight 1m 30s, 1 wipe" then return false, tostring(LB.FightText(seg, "Sim Lord")) end
    return true
  end)
  ns.Sim.Add("losttime", "Time at a vendor, on a flight and with full bags is kept per farm session", {}, function()
    local farm = {}
    LB.Tick(farm, 200, "vendor", true, false)
    LB.Tick(farm, 120, "travel", false, false)
    LB.Tick(farm, 40, nil, true, true)
    LB.Tick(farm, 10, "dead", true, true)
    local l = farm.lost
    if not (l.vendor == 200 and l.travel == 120 and l.off == 120 and l.bags == 50 and l.dead == 10) then return false, "seconds wrong" end
    if LB.LostSecs(l) ~= 330 then return false, "total " .. LB.LostSecs(l) end
    local text = LB.LostText(l)
    if not (text and text:find("5m 30s not farming") and text:find("on flights") and text:find("Bags full for 0m 50s") and not text:find("dead")) then return false, tostring(text) end
    local gph = LB.TripGph({ coin = 36000, value = 0, duration = 3480, lost = l })
    if gph ~= 36000 then return false, "trip gold per hour " .. tostring(gph) end
    if LB.LostText({ vendor = 10 }) ~= nil then return false, "a few seconds are not worth a line" end
    return true
  end)
end)
