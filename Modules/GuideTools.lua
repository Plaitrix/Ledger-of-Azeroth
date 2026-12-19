-- Tools for making guides:
--   /loa record [name]   guide recorder: play the guide once, Ledger writes
--                        the steps (quests, loot, kills, places, your notes)
--   /loa record note X   a step of your own at the spot you stand on
--   /loa record stop     turns the recording into guides (15 steps each)
--   /loa guidecheck [name|all]   finds mistakes in a guide before you share it
--   /loa playtest [name] runs a guide on a copy of your data, step by step,
--                        and says which steps tick by themselves
local _, ns = ...
local time, date = ns.Time, ns.Date
local GT = {}
ns.GuideTools = GT

local MAX_STEPS = 15   -- what a shared guide keeps
local MAX_EVENTS = 600

local function pos()
  if ns.Dev and ns.Dev.Position then return ns.Dev.Position() end
  return {}
end

local function pct(v) return v and math.floor(v * 1000 + 0.5) / 10 end

---------------------------------------------------------------------------
-- Guide recorder
---------------------------------------------------------------------------
local function rec() return ns.char and ns.char.guideRec end

local function add(e)
  local r = rec()
  if not r then return end
  if #r.events >= MAX_EVENTS then
    if not r.full then r.full = true ns.Print("Guide recorder: " .. MAX_EVENTS .. " things recorded, that is the most. Stop with /loa record stop.") end
    return
  end
  local p = pos()
  e.t, e.map, e.zone, e.x, e.y = time(), p.map, p.zone, pct(p.x), pct(p.y)
  r.events[#r.events + 1] = e
end
GT.AddEvent = add

function GT.Recording() return rec() ~= nil end

function GT.Start(name)
  if not ns.char then return end
  if rec() then ns.Print("Guide recorder is already on (" .. rec().name .. "). /loa record stop to finish.") return end
  local p = pos()
  ns.char.guideRec = { name = (name and name ~= "") and name or ("Recorded " .. date("%d %b %H:%M")), started = time(),
    level = ns.MyLevel and ns.MyLevel() or UnitLevel("player"), map = p.map, zone = p.zone, events = {} }
  ns.Print("Guide recorder on: play the guide once. Quests, loot, kills and zones become steps. " ..
    "/loa record note <text> adds a step where you stand, /loa record stop makes the guide.")
  ns:Fire("GUIDES")
end

function GT.Note(text)
  if not rec() then ns.Print("Guide recorder is off: /loa record <name> starts it.") return end
  text = ns.Share and ns.Share.CleanText(text, 150) or text
  if not text or text == "" then ns.Print("/loa record note <what to do here>") return end
  add({ k = "note", text = text })
  local e = rec().events[#rec().events]
  ns.Print("Step noted" .. (e.x and string.format(" at %.1f, %.1f", e.x, e.y) or "") .. ": " .. text)
end

function GT.Cancel()
  if not rec() then return end
  ns.char.guideRec = nil
  ns.Print("Guide recorder off, nothing saved.")
end

-- Quests, loot, kills, levels and zones while recording.
local function questTitle(id)
  if C_QuestLog and C_QuestLog.GetTitleForQuestID then
    local ok, t = pcall(C_QuestLog.GetTitleForQuestID, id)
    if ok and type(t) == "string" and not ns.IsSecret(t) then return t end
  end
end

ns:On("QUEST_ACCEPTED", function(_, a, b)
  if not rec() then return end
  local id = ns.Safe(b) or ns.Safe(a) -- (index, id) on old clients, (id) on new ones
  if b == nil then id = ns.Safe(a) end
  if type(id) == "number" then add({ k = "accept", id = id, name = questTitle(id) }) end
end)

ns:On("QUEST_TURNED_IN", function(_, id)
  id = ns.Safe(id)
  if rec() and type(id) == "number" then add({ k = "turnin", id = id, name = questTitle(id) }) end
end)

ns:Listen("LOOT_ITEM", function(e)
  if not rec() or ns.simulating or not e.itemID then return end
  local name = e.link and e.link:match("%[(.-)%]")
  add({ k = "loot", id = e.itemID, name = name, n = e.qty or 1 })
end)

ns:On("UNIT_HEALTH", function(_, unit)
  if unit ~= "target" or not rec() then return end
  if UnitIsPlayer and ns.Safe(UnitIsPlayer("target")) then return end
  local dead = ns.Safe(UnitIsDead("target"))
  local name = ns.Safe(UnitName("target"))
  local guid = UnitGUID and ns.Safe(UnitGUID("target"))
  if not (dead and type(name) == "string") then return end
  local r = rec()
  if guid and r.lastKill == guid then return end
  r.lastKill = guid
  add({ k = "kill", name = name })
end)

ns:On("PLAYER_LEVEL_UP", function(_, level)
  if rec() then add({ k = "level", n = ns.Safe(level) }) end
end)

ns:On("ZONE_CHANGED_NEW_AREA", function()
  if not rec() then return end
  C_Timer.After(1, function()
    local r = rec()
    if not r then return end
    local p = pos()
    local last = r.lastZone
    if p.zone and p.zone ~= last then
      r.lastZone = p.zone
      if last or p.zone ~= r.zone then add({ k = "zone" }) end
    end
  end)
end)

-- Recorded moments become guide steps. Loot of the same item and kills of
-- the same mob in a row become one step.
local function stepsFrom(events, mainMap)
  local steps, mobs, items = {}, {}, {}
  local i = 1
  while i <= #events do
    local e = events[i]
    local onMap = e.map == mainMap and e.x
    if e.k == "accept" then
      local name = e.name or ("quest " .. e.id)
      steps[#steps + 1] = "Get the quest " .. name .. (onMap and string.format(" [go %.1f %.1f]", e.x, e.y) or "")
    elseif e.k == "turnin" then
      steps[#steps + 1] = "Turn in " .. (e.name or ("quest " .. e.id)) .. " [quest " .. e.id .. "]"
    elseif e.k == "loot" then
      local n, j = e.n, i + 1
      while events[j] and (events[j].k == "loot" and events[j].id == e.id or events[j].k == "kill") do
        if events[j].k == "loot" then n = n + events[j].n end
        j = j + 1
      end
      items[e.id] = (items[e.id] or 0) + n
      if n >= 2 or not e.name then
        steps[#steps + 1] = "Collect " .. n .. " " .. (e.name or ("item " .. e.id)) .. " [loot " .. n .. " " .. e.id .. "]"
      end
      -- kills folded into this loot step still count as mobs
      for k = i + 1, j - 1 do if events[k].k == "kill" then mobs[events[k].name] = (mobs[events[k].name] or 0) + 1 end end
      i = j - 1
    elseif e.k == "kill" then
      local n, j = 1, i + 1
      while events[j] and events[j].k == "kill" and events[j].name == e.name do n, j = n + 1, j + 1 end
      mobs[e.name] = (mobs[e.name] or 0) + n
      if n == 1 then steps[#steps + 1] = "Kill " .. e.name .. " [kill " .. e.name .. "]"
      else steps[#steps + 1] = "Kill " .. e.name .. " (" .. n .. " times)" end
      i = j - 1
    elseif e.k == "zone" then
      steps[#steps + 1] = "Travel to " .. (e.zone or "the next zone")
    elseif e.k == "level" then
      steps[#steps + 1] = "You should be level " .. tostring(e.n) .. " now"
    elseif e.k == "note" then
      steps[#steps + 1] = e.text .. (onMap and string.format(" [go %.1f %.1f]", e.x, e.y) or "")
    end
    i = i + 1
  end
  return steps, mobs, items
end
GT.StepsFrom = stepsFrom

local function topKeys(t, max)
  local list = {}
  for k, n in pairs(t) do list[#list + 1] = { k = k, n = n } end
  table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return tostring(a.k) < tostring(b.k) end)
  local out = {}
  for i = 1, math.min(#list, max) do out[i] = list[i].k end
  return #out > 0 and out or nil
end

-- Builds the guides (one per 15 steps) from a recording. Does not save.
function GT.Build(r)
  local maps = {}
  for _, e in ipairs(r.events) do if e.map then maps[e.map] = (maps[e.map] or 0) + 1 end end
  local mainMap = topKeys(maps, 1)
  mainMap = mainMap and mainMap[1] or r.map
  local steps, mobs, items = stepsFrom(r.events, mainMap)
  local quests, loot, kills = 0, 0, 0
  for _, e in ipairs(r.events) do
    if e.k == "accept" or e.k == "turnin" then quests = quests + 1 elseif e.k == "loot" then loot = loot + 1 elseif e.k == "kill" then kills = kills + 1 end
  end
  local kind = (quests > 0 and quests * 3 >= loot + kills) and "quest" or (kills > loot and "kill" or "farm")
  local zone
  for _, e in ipairs(r.events) do if e.map == mainMap and e.zone then zone = e.zone break end end
  local lvlNow = ns.MyLevel and ns.MyLevel() or UnitLevel("player")
  local parts = math.max(1, math.ceil(#steps / MAX_STEPS))
  local out = {}
  for p = 1, parts do
    local g = {
      name = (r.name .. (parts > 1 and (" (part " .. p .. ")") or "")):sub(1, 60),
      kind = kind, map = mainMap, zone = zone or r.zone,
      levelMin = r.level, levelMax = (lvlNow and lvlNow > (r.level or 0)) and lvlNow or nil,
      faction = ns.char and ns.char.faction,
      steps = {}, mobs = topKeys(mobs, 12), items = topKeys(items, 12),
      text = "Recorded with Ledger's guide recorder on " .. date("%d %B %Y") .. ", in " ..
        ns.FormatDuration(math.max(60, time() - r.started)) .. ". Check every step before you share it.",
      recorded = true,
    }
    for s = (p - 1) * MAX_STEPS + 1, math.min(#steps, p * MAX_STEPS) do g.steps[#g.steps + 1] = steps[s] end
    out[#out + 1] = g
  end
  return out, #steps
end

function GT.Stop()
  local r = rec()
  if not r then ns.Print("Guide recorder is off: /loa record <name> starts it.") return end
  ns.char.guideRec = nil
  if #r.events == 0 then ns.Print("Guide recorder off: nothing was recorded, so no guide was made.") return end
  local list, n = GT.Build(r)
  for _, g in ipairs(list) do ns.Guides.Save(g) end
  ns.Print("Guide recorder made " .. #list .. (#list == 1 and " guide" or " guides") .. " with " .. n .. " steps: " .. list[1].name ..
    ". Check it on the Guides tab, then share it.")
  local problems = GT.Check(list[1])
  if #problems > 0 then ns.Print("The guide checker has " .. #problems .. " notes: /loa guidecheck " .. list[1].name) end
  ns:Fire("GUIDES")
  if ns.GuideEditor and ns.GuideEditor.Open then pcall(ns.GuideEditor.Open, list[1]) end
  return list
end

function GT.Command(arg)
  arg = arg or ""
  local cmd, rest = arg:match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower()
  if cmd == "stop" or cmd == "done" then GT.Stop()
  elseif cmd == "note" or cmd == "step" then GT.Note(rest)
  elseif cmd == "cancel" then GT.Cancel()
  elseif cmd == "" and rec() then
    local r = rec()
    ns.Print("Guide recorder: " .. r.name .. ", " .. #r.events .. " things so far. /loa record note <text>, /loa record stop, /loa record cancel.")
  else GT.Start(arg) end
end

---------------------------------------------------------------------------
-- Guide checker
---------------------------------------------------------------------------
local SITES = { "wowhead", "icy%-veins", "icyveins", "questie", "warcraftdb", "mmo%-champion" }

-- Returns a list of { level = "error"|"warn"|"note", text }.
function GT.Check(g)
  local out = {}
  local function say(level, text) out[#out + 1] = { level = level, text = text } end
  if type(g) ~= "table" then say("error", "no guide") return out end
  if not g.name or g.name:match("^%s*$") then say("error", "the guide has no name") end
  local steps = g.steps or {}
  if #steps == 0 and not g.route and not g.nodes then say("warn", "no steps, route or nodes: players do not know what to do") end
  if #steps > MAX_STEPS then say("error", #steps .. " steps: only " .. MAX_STEPS .. " are kept when you share it") end
  local GS = ns.GuideSteps
  local checks, quests = 0, 0
  for i, s in ipairs(steps) do
    local p = GS.Parse(s)
    local open = s:find("%[")
    if open and not p.kind then
      if s:match("%]%s*$") then say("error", "step " .. i .. ": the check " .. (s:match("%[[^%]]*%]") or "") .. " is not understood (loot, rep, quest, kill or go)")
      else say("warn", "step " .. i .. ": a check in [ ] only works at the end of the step") end
    end
    if p.kind then checks = checks + 1 end
    if p.kind == "loot" and not p.itemID then say("note", "step " .. i .. ": Ledger does not know the item " .. p.item .. " yet, so it matches by name") end
    if p.kind == "go" then
      if p.x < 0 or p.x > 100 or p.y < 0 or p.y > 100 then say("error", "step " .. i .. ": map spot " .. p.x .. ", " .. p.y .. " is off the map (0 to 100)") end
      if not g.map then say("warn", "step " .. i .. ": go steps need the guide's zone") end
    end
    if p.kind == "quest" then
      quests = quests + 1
      if p.quest <= 0 then say("error", "step " .. i .. ": quest number " .. p.quest) end
    end
    if p.kind == "rep" and ns.Reputation and ns.Reputation.Find and not ns.Reputation.Find(p.faction) then
      say("note", "step " .. i .. ": you have not met " .. p.faction .. ", so Ledger cannot check its name")
    end
    if #s > 200 then say("warn", "step " .. i .. " is longer than 200 letters and is cut when shared") end
  end
  if #steps > 0 and checks == 0 then say("note", "no step ticks by itself: add [loot], [quest], [kill], [rep] or [go] checks") end
  if g.kind == "quest" and quests == 0 then say("warn", "a quest guide without [quest N] steps") end
  if g.levelMin and g.levelMax and g.levelMin > g.levelMax then say("error", "level " .. g.levelMin .. " to " .. g.levelMax .. " is the wrong way round") end
  if g.map and ns.Guides.MapLevels then
    local lo, hi = ns.Guides.MapLevels(g.map)
    if lo and g.levelMax and g.levelMax < lo then say("warn", "the zone is level " .. lo .. "-" .. hi .. ", above the guide's levels") end
  end
  if g.route and ns.Routes and ns.Routes.Parse and not ns.Routes.Parse(g.route) then say("error", "the route is damaged") end
  local text = ((g.text or "") .. " " .. table.concat(steps, " ")):lower()
  for _, site in ipairs(SITES) do
    if text:find(site) then say("warn", "mentions " .. site:gsub("%%", "") .. ": guide text must be your own, not copied from a site") break end
  end
  -- What players get when it is shared.
  if ns.Guides.Export and ns.Guides.CleanGuide then
    local g2 = { id = g.id or "check0" }
    for k, v in pairs(g) do g2[k] = v end
    g2.id = (type(g2.id) == "string" and g2.id:match("^[%w]+$")) and g2.id or "check0"
    local ok, line = pcall(ns.Guides.Export, g2)
    local tag, t
    if ok then tag, t = ns.Share.Decode(line) end
    local back = tag and type(t) == "table" and ns.Guides.CleanGuide(t)
    if not back then say("error", "the guide does not survive sharing")
    else
      if #(back.steps or {}) ~= math.min(#steps, MAX_STEPS) then say("error", "sharing keeps " .. #(back.steps or {}) .. " of " .. #steps .. " steps") end
      if g.name and back.name ~= g.name then say("note", "the name changes when shared: " .. tostring(back.name)) end
    end
  end
  return out
end

function GT.CheckText(list)
  local lines, problems = {}, 0
  for _, g in ipairs(list) do
    local found = GT.Check(g)
    local errors = 0
    for _, p in ipairs(found) do if p.level ~= "note" then errors = errors + 1 end end
    problems = problems + errors
    lines[#lines + 1] = (g.name or "?") .. ": " .. (#found == 0 and "fine" or (#found .. " notes"))
    for _, p in ipairs(found) do lines[#lines + 1] = "  " .. p.level:upper() .. " " .. p.text end
  end
  return "Guide checker, " .. #list .. " guides, " .. problems .. " to fix\n" .. table.concat(lines, "\n"), problems
end

local function findGuide(name)
  name = (name or ""):lower()
  local own = ns.Guides.Own and ns.Guides.Own() or {}
  for _, g in ipairs(own) do if (g.name or ""):lower() == name then return g end end
  for _, g in ipairs(own) do if (g.name or ""):lower():find(name, 1, true) then return g end end
  for _, g in pairs(ns.db.guides or {}) do if (g.name or ""):lower():find(name, 1, true) then return g end end
end
GT.Find = findGuide

function GT.CheckCommand(arg)
  arg = arg or ""
  local list
  if arg == "" or arg:lower() == "all" then
    list = {}
    for _, g in pairs(ns.db.guides or {}) do list[#list + 1] = g end
    table.sort(list, function(a, b) return (a.name or "") < (b.name or "") end)
  else
    local g = findGuide(arg)
    if not g then ns.Print("No guide called '" .. arg .. "'.") return end
    list = { g }
  end
  if #list == 0 then ns.Print("You have no guides of your own yet (the starter guides are made by Ledger).") return end
  local text, problems = GT.CheckText(list)
  pcall(ns.SaveReport, "Ledger guide check", text)
  if ns.Debug and ns.Debug.ShowText then ns.Debug.ShowText("Guide checker", problems == 0 and "Nothing to fix." or (problems .. " things to fix."), text)
  else ns.Print(text) end
  return text, problems
end

---------------------------------------------------------------------------
-- Guide playtest: the guide on a copy of your data, every step played
---------------------------------------------------------------------------
local function fakeLink(id, name) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. (name or ("item " .. id)) .. "]|h|r" end

function GT.Playtest(arg)
  local g = type(arg) == "table" and arg or findGuide(arg)
  if not g then ns.Print("Guide playtest: no guide called '" .. tostring(arg) .. "'. /loa playtest <guide name>") return end
  if not (g.steps and #g.steps > 0) then ns.Print("Guide playtest: " .. g.name .. " has no steps.") return end
  local SB = ns.Sandbox
  local ok, why = SB.Enter("playtest", "Guide playtest")
  if not ok then ns.Print(why) return end
  ns.simulating = true
  local lines = { "Guide playtest: " .. g.name .. ", " .. #g.steps .. " steps" }
  local auto, byHand, stuck = 0, 0, 0
  local started = pcall(ns.Guides.Start, g.id)
  local GS = ns.GuideSteps
  if not started or not ns.char.guideRun then
    lines[#lines + 1] = "ERROR the guide did not start"
  else
    local run = ns.char.guideRun
    run.waiting = nil
    for i = 1, #g.steps do
      local p = GS.Parse(g.steps[i])
      local how = "by hand"
      if p.kind == "loot" then
        local id = p.itemID or 2589
        for _ = 1, p.n do ns.Loot.Record(fakeLink(id, p.item), 1, "loot") end
        how = "loot"
      elseif p.kind == "quest" then ns.Dispatch("QUEST_TURNED_IN", p.quest, 0, 0) how = "quest"
      elseif p.kind == "kill" then ns.Dispatch("ENCOUNTER_END", 1, p.name, 1, 5, 1) how = "kill"
      end
      if how ~= "by hand" and GS.IsDone(run, i) then
        auto = auto + 1
        lines[#lines + 1] = "  " .. i .. ". ticks by itself (" .. how .. "): " .. p.text
      else
        if how ~= "by hand" then
          stuck = stuck + 1
          lines[#lines + 1] = "  " .. i .. ". PROBLEM: the " .. how .. " check did not tick: " .. g.steps[i]
        else
          byHand = byHand + 1
          lines[#lines + 1] = "  " .. i .. ". " .. (p.kind and ("ticks in game (" .. p.kind .. "), here by hand") or "by hand") .. ": " .. p.text
        end
        GS.Done(i)
      end
    end
    if (run.step or 0) <= #g.steps then stuck = stuck + 1 lines[#lines + 1] = "PROBLEM: the guide did not reach its end (step " .. tostring(run.step) .. ")" end
    pcall(ns.Guides.Stop)
  end
  lines[#lines + 1] = auto .. " steps ticked by themselves, " .. byHand .. " by hand, " .. stuck .. " problems."
  ns.simulating = false
  SB.Leave(true)
  SB.RefreshAll()
  local text = table.concat(lines, "\n")
  pcall(ns.SaveReport, "Ledger guide playtest", text)
  if ns.Debug and ns.Debug.ShowText then ns.Debug.ShowText("Guide playtest", stuck == 0 and "Every step works. Your data is back as it was." or (stuck .. " problems. Your data is back as it was."), text)
  else ns.Print(text) end
  return text, stuck
end

-- Every guide gets a simulator scenario: record, build, check, playtest.
if ns.Sim and ns.Sim.Add then
  ns.Sim.Add("guiderecorder", "Guide recorder makes a guide that passes the checker", { "db.guides" }, function()
    local r = { name = "Sim recorded", started = time() - 600, level = 10, events = {
      { k = "accept", id = 7, name = "Kobold Camp Cleanup", map = 37, x = 48.1, y = 41.9 },
      { k = "kill", name = "Kobold Vermin", map = 37 }, { k = "kill", name = "Kobold Vermin", map = 37 },
      { k = "loot", id = 2589, name = "Linen Cloth", n = 2, map = 37 },
      { k = "turnin", id = 7, name = "Kobold Camp Cleanup", map = 37 },
      { k = "note", text = "Sell at the vendor", map = 37, x = 42.0, y = 65.5 } } }
    local list = GT.Build(r)
    if #list ~= 1 or #list[1].steps < 4 then return false, "built " .. #list .. " guides" end
    ns.Guides.Save(list[1])
    for _, p in ipairs(GT.Check(list[1])) do if p.level == "error" then return false, p.text end end
  end)
end
