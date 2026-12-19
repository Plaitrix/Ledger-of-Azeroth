-- Guide steps that tick themselves. A step can end with a check in square
-- brackets; while the guide runs, Ledger ticks the step when it is met and
-- moves on to the next one:
--   [loot 20 Copper Ore]      loot that many during this step
--   [rep Stormwind Honored]   reach a standing
--   [quest 1234]              turn in that quest
--   [kill Hogger]             kill that mob (your target) or boss
--   [go 45.2 60.8]            get to that spot on the map (x y, in percent)
-- Steps without a check are ticked by hand (the Next step button, or a
-- click on the step number on the guide page).
-- State lives on the guide run: run.step (current), run.ticks[i], run.count[i].
local _, ns = ...
local time, date = ns.Time, ns.Date
local GS = {}
ns.GuideSteps = GS

local GO_RANGE = 1.5 -- percent of the map
local poll -- checks the current step right away (defined below)

-- Parse one step: returns { text, kind, n, item, itemID, faction, standing, quest, name, x, y }.
function GS.Parse(s)
  local out = { text = s or "" }
  if type(s) ~= "string" then return out end
  local body, tok = s:match("^(.-)%s*%[([^%]]+)%]%s*$")
  if not tok then return out end
  local kind, rest = tok:match("^%s*(%a+)%s+(.-)%s*$")
  kind = kind and kind:lower()
  if kind == "loot" then
    local n, item = rest:match("^(%d+)%s+(.+)$")
    if not n then n, item = 1, rest end
    out.kind, out.n, out.item = "loot", tonumber(n), item
    out.itemID = ns.Mailer and ns.Mailer.ItemFromText(item)
  elseif kind == "rep" then
    local names = ns.Reputation and ns.Reputation.NAMES or {}
    for i = #names, 1, -1 do
      local f = rest:match("^(.-)%s+" .. names[i] .. "$")
      if f then out.kind, out.faction, out.standing = "rep", f, i break end
    end
  elseif kind == "quest" and tonumber(rest) then
    out.kind, out.quest = "quest", tonumber(rest)
  elseif kind == "kill" and rest ~= "" then
    out.kind, out.name = "kill", rest
  elseif kind == "go" then
    local x, y = rest:match("^([%d%.]+)[%s,]+([%d%.]+)$")
    if x then out.kind, out.x, out.y = "go", tonumber(x), tonumber(y) end
  end
  if out.kind then
    out.text = body ~= "" and body or GS.Describe(out)
  end
  return out
end

-- Plain words for a check.
function GS.Describe(p)
  if p.kind == "loot" then return "Loot " .. p.n .. " " .. p.item end
  if p.kind == "rep" then return "Reach " .. (ns.Reputation and ns.Reputation.Name(p.standing) or "?") .. " with " .. p.faction end
  if p.kind == "quest" then return "Turn in quest " .. p.quest end
  if p.kind == "kill" then return "Kill " .. p.name end
  if p.kind == "go" then return string.format("Go to %.1f, %.1f", p.x, p.y) end
  return ""
end

-- The running guide, its run, the current step index and the parsed step.
function GS.Current()
  local g, run = ns.Guides.Running()
  if not (g and run and g.steps and #g.steps > 0) then return nil end
  run.step = run.step or 1
  if run.step > #g.steps then return g, run, nil end
  return g, run, run.step, GS.Parse(g.steps[run.step])
end

function GS.IsDone(run, i) return run and run.ticks and run.ticks[i] ~= nil end

local function nextOpen(g, run, from)
  for i = from, #g.steps do if not GS.IsDone(run, i) then return i end end
  return #g.steps + 1
end

-- Tick a step (the current one when i is nil) and move on.
function GS.Done(i, auto)
  local g, run, cur = GS.Current()
  if not (g and run) then return end
  i = i or cur
  if not i or i > #g.steps then return end
  run.ticks = run.ticks or {}
  run.ticks[i] = time()
  if i == cur then run.step = nextOpen(g, run, cur + 1) end
  local p = GS.Parse(g.steps[i])
  if run.step > #g.steps then
    if ns.Toast then ns.Toast(nil, "Guide steps done", g.name .. ": every step is done.") end
    if ns.Tracker then ns.Tracker.Sound("goal") end
  elseif auto and ns.Toast then
    ns.Toast(nil, "Step " .. i .. " done", "Next: " .. GS.Parse(g.steps[run.step]).text)
  end
  if auto then ns.Print("Guide step " .. i .. " done: " .. p.text) end
  ns:Fire("GUIDES")
  -- The next step may already be met (a standing you have, a quest done).
  if run.step <= #g.steps and C_Timer then C_Timer.After(0.5, function() if poll then poll() end end) end
end

-- Untick a step (by hand); the current step goes back to the first open one.
function GS.Undo(i)
  local g, run = ns.Guides.Running()
  if not (g and run and run.ticks) then return end
  run.ticks[i] = nil
  run.step = nextOpen(g, run, 1)
  ns:Fire("GUIDES")
end

function GS.Toggle(i)
  local _, run = ns.Guides.Running()
  if GS.IsDone(run, i) then GS.Undo(i) else GS.Done(i) end
end

-- Progress text of the current step: "12/20" for loot.
function GS.Progress(run, i, p)
  if p and p.kind == "loot" then return ((run.count and run.count[i]) or 0) .. "/" .. p.n end
end

---------------------------------------------------------------------------
-- Checks
---------------------------------------------------------------------------
local function check(kind, fn)
  local g, run, i, p = GS.Current()
  if i and p.kind == kind and fn(p, run, i) then GS.Done(i, true) end
end

ns:Listen("LOOT_ITEM", function(e)
  check("loot", function(p, run, i)
    local match = (p.itemID and e.itemID == p.itemID) or (not p.itemID and e.link and e.link:lower():find("[" .. p.item:lower() .. "]", 1, true))
    if not match then return false end
    run.count = run.count or {}
    run.count[i] = (run.count[i] or 0) + (e.qty or 1)
    ns:Fire("GUIDES")
    return run.count[i] >= p.n
  end)
end)

local function repCheck()
  check("rep", function(p)
    local f = ns.Reputation and ns.Reputation.Find(p.faction)
    return f and (f.reaction or 0) >= p.standing
  end)
end
ns:Listen("REPUTATION", repCheck)

ns:On("QUEST_TURNED_IN", function(_, id)
  check("quest", function(p) return p.quest == id end)
end)

ns:On("ENCOUNTER_END", function(_, _, name, _, _, success)
  if success ~= 1 then return end
  check("kill", function(p) return type(name) == "string" and name:lower() == p.name:lower() end)
end)

-- No combat log for addons in Forever (registering it is forbidden), so a
-- kill counts when your target with that name dies.
local function targetDied(unit)
  if unit ~= "target" then return end
  local _, _, i, p = GS.Current()
  if not (i and p.kind == "kill") then return end
  local name = UnitName("target")
  if type(name) ~= "string" or ns.IsSecret(name) then return end
  local dead = UnitIsDead("target")
  if ns.IsSecret(dead) or not dead then return end
  if name:lower() == p.name:lower() then GS.Done(i, true) end
end
ns:On("UNIT_HEALTH", function(_, unit) targetDied(unit) end)

-- Position and the steps that can already be true when they come up.
function poll()
  local g, run, i, p = GS.Current()
  if not i then return end
  if p.kind == "go" and C_Map and C_Map.GetBestMapForUnit then
    local map = C_Map.GetBestMapForUnit("player")
    if g.map and map ~= g.map then return end
    local pos = map and C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return end
    local x, y = pos:GetXY()
    if not x then return end
    local dx, dy = x * 100 - p.x, y * 100 - p.y
    if dx * dx + dy * dy <= GO_RANGE * GO_RANGE then GS.Done(i, true) end
  elseif p.kind == "rep" then
    repCheck()
  elseif p.kind == "quest" and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
    local ok, done = pcall(C_QuestLog.IsQuestFlaggedCompleted, p.quest)
    if ok and done then GS.Done(i, true) end
  end
end
ns:Listen("READY", function() C_Timer.NewTicker(1, function() if ns.char and ns.char.guideRun then poll() end end) end)
