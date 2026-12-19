-- Quiet recording for later features (planned for 1.6.0 and on): where each
-- item comes from, who gives and takes each quest and where, where quest
-- objectives tick, what quests pay and how long they take, and boss drops
-- and run times. Nothing here shows in the window yet; it only gathers so
-- the later features have history on day one. All counts are small
-- aggregates with caps, so the saved file stays small.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Rec = {}
ns.Recorder = Rec

local MAX_KEYS = 20 -- per item: mobs and zones kept
local MAX_POINTS = 25 -- per quest objective: positions kept

local function db(key)
  ns.db[key] = ns.db[key] or {}
  return ns.db[key]
end

local function npcID(guid)
  guid = ns.Safe and ns.Safe(guid) or guid
  if type(guid) ~= "string" then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid)
  if kind == "Creature" or kind == "Vehicle" or kind == "GameObject" then return tonumber(id), kind end
end
Rec.NpcID = npcID

-- Your position: map id, x, y (0-1), or nil.
local function where()
  if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
  local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
  map = ok and ns.Safe(map) or nil
  if not map then return nil end
  local ok2, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
  if not (ok2 and pos) then return map end
  local x, y = pos:GetXY()
  return map, x and math.floor(x * 10000 + 0.5) / 10000, y and math.floor(y * 10000 + 0.5) / 10000
end
Rec.Where = where

-- Add one to a capped counter table: drops the smallest key when full.
local function bump(t, key, n)
  if key == nil then return end
  if t[key] then t[key] = t[key] + (n or 1) return end
  local count, minK, minV = 0, nil, math.huge
  for k, v in pairs(t) do
    count = count + 1
    if v < minV then minK, minV = k, v end
  end
  if count >= MAX_KEYS and minK ~= nil then t[minK] = nil end
  t[key] = n or 1
end

---------------------------------------------------------------------------
-- Item origin: per item, how many came from each kind of source, mob and zone.
-- db.itemOrigin[itemID] = { n, src = { [kind] = qty }, npc = { [npcID] = qty }, zone = { [name] = qty } }
---------------------------------------------------------------------------
ns:Listen("LOOT_ITEM", function(entry)
  if not (entry and entry.itemID) then return end
  local o = db("itemOrigin")[entry.itemID]
  if not o then o = { n = 0, src = {}, npc = {}, zone = {} } db("itemOrigin")[entry.itemID] = o end
  local q = entry.qty or 1
  o.n = o.n + q
  bump(o.src, entry.src or "?", q)
  bump(o.npc, npcID(entry.guid), q)
  bump(o.zone, entry.zone, q)
  o.last = time()
end)

---------------------------------------------------------------------------
-- Quests: giver and ender with positions, objective spots, pay and time.
-- db.questData[questID] = { name, level, giver = { name, npc, map, x, y }, ender = {...},
--   obj = { [i] = { { map, x, y }, ... } }, done = { n, secs, xp, money, level, reward } }
---------------------------------------------------------------------------
local function quest(id)
  if type(id) ~= "number" or id <= 0 then return nil end
  local q = db("questData")[id]
  if not q then q = {} db("questData")[id] = q end
  return q
end

local function questID()
  local id = GetQuestID and GetQuestID()
  return ns.Safe and ns.Safe(id) or id
end

local function npcHere()
  local name = UnitName and UnitName("npc")
  local guid = UnitGUID and UnitGUID("npc")
  name = ns.Safe and ns.Safe(name) or name
  local map, x, y = where()
  return { name = type(name) == "string" and name or nil, npc = npcID(guid), map = map, x = x, y = y }
end

ns:On("QUEST_DETAIL", function()
  local q = quest(questID())
  if not q then return end
  q.giver = npcHere()
  local title = GetTitleText and GetTitleText()
  if type(title) == "string" and title ~= "" then q.name = title end
  q.seenLevel = UnitLevel("player")
end)

ns:On("QUEST_COMPLETE", function()
  local q = quest(questID())
  if not q then return end
  q.ender = npcHere()
end)

ns:On("QUEST_TURNED_IN", function(_, id, xp, money)
  local q = quest(id)
  if not q then return end
  local d = q.done or { n = 0 }
  q.done = d
  d.n = d.n + 1
  d.xp, d.money, d.level = xp or 0, money or 0, UnitLevel("player")
  -- Minutes taken and the reward come from the leveling journal's record.
  local list = ns.char and ns.char.quests
  local rec = list and list[1]
  if rec and rec.id == id then
    if rec.secs then d.secs = rec.secs end
    if rec.reward then d.reward = rec.reward end
  end
end)

-- Objective spots: remember the objectives' counts; when one goes up, note
-- where you stand.
local counts = {}
local function readObjectives(id)
  if not (C_QuestLog and C_QuestLog.GetQuestObjectives) then return end
  local ok, objs = pcall(C_QuestLog.GetQuestObjectives, id)
  if not (ok and type(objs) == "table") then return end
  local prev = counts[id]
  local now = {}
  for i, o in ipairs(objs) do now[i] = tonumber(o.numFulfilled) or (o.finished and 1 or 0) end
  counts[id] = now
  if not prev then return end
  for i, n in ipairs(now) do
    if n > (prev[i] or 0) then
      local q = quest(id)
      local map, x, y = where()
      if q and map and x then
        q.obj = q.obj or {}
        local pts = q.obj[i] or {}
        q.obj[i] = pts
        if #pts >= MAX_POINTS then table.remove(pts, 1) end
        pts[#pts + 1] = { map, x, y }
      end
    end
  end
end
Rec.ReadObjectives = readObjectives

ns:On("QUEST_ACCEPTED", function(_, a, b)
  local id = b or a
  if type(id) == "number" then C_Timer.After(1, function() readObjectives(id) end) end
end)
-- Every quest in the log is read again shortly after the log changes.
local function questLogIDs()
  local out = {}
  if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return out end
  local ok, n = pcall(C_QuestLog.GetNumQuestLogEntries)
  for i = 1, (ok and tonumber(n)) or 0 do
    local ok2, info = pcall(C_QuestLog.GetInfo, i)
    if ok2 and type(info) == "table" and info.questID and not info.isHeader then out[#out + 1] = info.questID end
  end
  return out
end
local queued = false
local function scanSoon()
  if queued then return end
  queued = true
  C_Timer.After(0.5, function()
    queued = false
    for _, id in ipairs(questLogIDs()) do readObjectives(id) end
  end)
end
ns:On("QUEST_LOG_UPDATE", scanSoon)
ns:Listen("READY", scanSoon)

---------------------------------------------------------------------------
-- Bosses and runs: kills and drop counts per boss, and run times per
-- instance (kept after old runs are trimmed).
-- db.bossDrops[boss] = { kills, items = { [itemID] = n } }
-- db.instanceTimes[instance] = { n, secs, best, bosses }
---------------------------------------------------------------------------
ns:Listen("SEGMENT_END", function(s)
  if not (s and s.run) then return end
  local dur = s.duration or (s.start and (GetTime() - s.start)) or 0
  if dur < 60 then return end
  local name = s.instance or s.zone
  if name then
    local t = db("instanceTimes")[name] or { n = 0, secs = 0 }
    db("instanceTimes")[name] = t
    t.n, t.secs = t.n + 1, t.secs + dur
    if not t.best or dur < t.best then t.best = dur end
    t.bosses = math.max(t.bosses or 0, #(s.bosses or {}))
  end
  for boss, b in pairs(s.bossLoot or {}) do
    local e = db("bossDrops")[boss] or { kills = 0, items = {} }
    db("bossDrops")[boss] = e
    e.kills = e.kills + 1
    e.instance = name
    for id, it in pairs(b.items or {}) do e.items[id] = (e.items[id] or 0) + (it.qty or 1) end
  end
end)
