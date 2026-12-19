-- PvP and PvE stats.
--
-- PvP: every battleground or arena match is saved when it ends (win or
-- loss, killing blows, honorable kills, deaths, honor, damage, healing).
-- Scores can be secret while PvP restrictions are on; then only what we can
-- read is saved.
--
-- PvE: addons cannot see the combat log any more, so kills, deaths, quests
-- and the rest come from WoW's own Statistics. We keep a copy of them at the
-- start of each day; today / this week / this month is the difference
-- between now and that copy.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Cb = {}
ns.Combat = Cb

local function S(v) return ns.Safe(v) end

---------------------------------------------------------------------------
-- PvP matches
---------------------------------------------------------------------------
local recorded = false
ns:On("PVP_MATCH_ACTIVE", function() recorded = false end)

local function recordMatch(winner, duration)
  if recorded or not ns.char then return end
  recorded = true
  local P = C_PvP
  local m = { t = time(), char = ns.charKey }
  m.map = S((GetInstanceInfo())) or GetRealZoneText()
  m.kind = (P.IsArena and P.IsArena()) and "Arena" or "Battleground"
  if P.IsRatedBattleground and P.IsRatedBattleground() then m.kind = "Rated battleground" end
  if P.IsInBrawl and P.IsInBrawl() then m.kind = "Brawl" end
  m.duration = S(duration) or (P.GetActiveMatchDuration and S(P.GetActiveMatchDuration()))
  local ok, score = pcall(P.GetScoreInfoByPlayerGuid, UnitGUID("player"))
  score = ok and type(score) == "table" and score or {}
  m.kb, m.hk, m.deaths = S(score.killingBlows), S(score.honorableKills), S(score.deaths)
  m.honor, m.damage, m.healing = S(score.honorGained), S(score.damageDone), S(score.healingDone)
  m.ratingChange = S(score.ratingChange)
  winner = S(winner)
  if winner == nil and P.GetActiveMatchWinner then winner = S(P.GetActiveMatchWinner()) end
  local faction = S(score.faction)
  if winner ~= nil and faction ~= nil then m.won = (winner == faction) end
  ns.db.pvp = ns.db.pvp or {}
  table.insert(ns.db.pvp, 1, m)
  while #ns.db.pvp > 1000 do table.remove(ns.db.pvp) end
  ns:Fire("PVP_MATCH", m)
end

if C_PvP then
  ns:On("PVP_MATCH_COMPLETE", function(_, winner, duration) recordMatch(winner, duration) end)
end

-- Totals for matches since time t (nil = all), this character unless all.
function Cb.PvPTotals(since, allChars)
  local t = { matches = 0, wins = 0, losses = 0, kb = 0, hk = 0, deaths = 0, honor = 0, byMap = {} }
  for _, m in ipairs(ns.db.pvp or {}) do
    if (allChars or m.char == ns.ViewKey()) and (not since or m.t >= since) then
      t.matches = t.matches + 1
      if m.won == true then t.wins = t.wins + 1 elseif m.won == false then t.losses = t.losses + 1 end
      t.kb, t.hk = t.kb + (m.kb or 0), t.hk + (m.hk or 0)
      t.deaths, t.honor = t.deaths + (m.deaths or 0), t.honor + (m.honor or 0)
      local b = t.byMap[m.map or "?"] or { matches = 0, wins = 0 }
      b.matches = b.matches + 1
      if m.won then b.wins = b.wins + 1 end
      t.byMap[m.map or "?"] = b
    end
  end
  return t
end

---------------------------------------------------------------------------
-- Statistics over time (PvE and everything else WoW counts)
---------------------------------------------------------------------------
-- "1,234" -> 1234. Money and text values are skipped.
local function number(v)
  if type(v) ~= "string" or v:find("|", 1, true) then return end
  local digits = v:gsub("[,%.%s]", "")
  return tonumber(digits:match("^%d+$"))
end

-- Called after every statistics import: keep the first numbers of each day.
ns:Listen("STATS_IMPORTED", function()
  local ws = ns.char and ns.char.wowStats
  if not ws then return end
  ns.char.statDays = ns.char.statDays or {}
  local day = ns.DayKey()
  local cur = {}
  for _, g in ipairs(ws.groups) do
    for _, st in ipairs(g.stats) do
      local n = number(st.value)
      if n then cur[st.id] = n end
    end
  end
  Cb.current = cur
  if not ns.char.statDays[day] then ns.char.statDays[day] = cur end
  -- Keep about 400 days.
  local cutoff = ns.DayKey(time() - 400 * 86400)
  for key in pairs(ns.char.statDays) do if key < cutoff then ns.char.statDays[key] = nil end end
end)

-- The baseline for a period: the earliest daily copy on or after its start.
local function baseline(startKey)
  local best, bestKey
  for key, snap in pairs(ns.char.statDays or {}) do
    if key >= startKey and (not bestKey or key < bestKey) then best, bestKey = snap, key end
  end
  return best, bestKey
end

local function periodStart(period)
  if period == "day" then return ns.DayKey() end
  if period == "week" then return ns.WeekDayKeys()[1] end
  return ns.MonthKey() .. "-01"
end

-- Change of every numeric statistic over a period: { [id] = delta }.
function Cb.StatDeltas(period)
  local cur = Cb.current
  if not cur then return nil end
  local base, key = baseline(periodStart(period))
  if not base then return nil end
  local out = {}
  for id, n in pairs(cur) do
    local d = n - (base[id] or n)
    if d ~= 0 then out[id] = d end
  end
  return out, key
end

-- Refresh statistics when the numbers move, at most once a minute.
local lastImport = 0
local function refreshSoon()
  if GetTime() - lastImport < 60 then return end
  lastImport = GetTime()
  C_Timer.After(2, function() if ns.Stats then ns.Stats.Import() end end)
end
for _, e in ipairs({ "PLAYER_DEAD", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP", "ENCOUNTER_END", "PVP_MATCH_COMPLETE", "PLAYER_REGEN_ENABLED" }) do
  ns:On(e, refreshSoon)
end
