-- Gold goals: "reach 5,000g", for the whole account or one character, with
-- an optional deadline. Progress comes from the gold each character holds;
-- the pace is how fast that gold really grew over the last week.
local _, ns = ...
local time, date = ns.Time, ns.Date
local G = {}
ns.Goals = G

local PACE_DAYS = 7

-- Gold right now for a scope ("account" or a character key).
function G.Gold(scope)
  if scope == "account" then
    local sum = 0
    for key, c in pairs(ns.db.chars) do
      if not c.legacy then
        local gold = c.gold or 0
        if key == ns.charKey then
          local now = GetMoney()
          if not ns.IsSecret(now) then gold = now end
        end
        sum = sum + gold
      end
    end
    return sum
  end
  if scope == ns.charKey then
    local now = GetMoney()
    if not ns.IsSecret(now) then return now end
  end
  local c = ns.db.chars[scope]
  return c and c.gold or 0
end

local function noon() return time({ year = tonumber(date("%Y")), month = tonumber(date("%m")), day = tonumber(date("%d")), hour = 12 }) end

-- Gold a character had at the end of a day key (last known value on or
-- before it), or nil when tracking started later.
local function goldAt(c, key)
  local best, bestKey
  for k, v in pairs(c.goldDays or {}) do
    if k <= key and (not bestKey or k > bestKey) then best, bestKey = v, k end
  end
  return best
end

-- Average gold gained per day over the last week (copper per day), and the
-- number of days it is based on. nil when there is under a day of history.
function G.Pace(scope)
  local today = noon()
  local chars = {}
  if scope == "account" then
    for _, c in pairs(ns.db.chars) do if not c.legacy then chars[#chars + 1] = c end end
  elseif ns.db.chars[scope] then
    chars[1] = ns.db.chars[scope]
  end
  for back = PACE_DAYS, 1, -1 do
    local key = date("%Y-%m-%d", today - back * 86400)
    local base, known = 0, false
    for _, c in ipairs(chars) do
      local g = goldAt(c, key)
      if g then base, known = base + g, true end
    end
    if known then return (G.Gold(scope) - base) / back, back end
  end
  return nil
end

-- A short note of your own on a goal, e.g. "Dual spec".
G.NOTE_LETTERS = 40
local function cleanNote(text)
  if type(text) ~= "string" then return nil end
  text = ns.Share.CleanText(text, G.NOTE_LETTERS * 3)
  text = text and text:gsub("^%s+", ""):gsub("%s+$", "")
  if not text or text == "" then return nil end
  return text
end
G.CleanNote = cleanNote

function G.Get(id)
  for _, goal in ipairs(ns.db.goals) do if goal.id == id then return goal end end
end

-- Set, change or clear (empty text) the note on a goal.
function G.SetNote(id, text)
  local goal = G.Get(id)
  if not goal then return nil end
  goal.note = cleanNote(text)
  ns:Fire("GOALS")
  return goal
end

function G.Add(targetGold, scope, days, note)
  targetGold = tonumber(targetGold)
  if not targetGold or targetGold <= 0 then return nil end
  scope = scope or "account"
  days = tonumber(days)
  local list = ns.db.goals
  local goal = {
    id = (ns.db.goalSeq or 0) + 1, target = math.floor(targetGold * 10000 + 0.5), scope = scope,
    created = time(), startGold = G.Gold(scope),
    deadline = (days and days > 0) and (time() + days * 86400) or nil,
    note = cleanNote(note),
  }
  ns.db.goalSeq = goal.id
  list[#list + 1] = goal
  G.Check()
  ns:Fire("GOALS")
  return goal
end

function G.Remove(id)
  local list = ns.db.goals
  if ns.Undo then ns.Undo.Keep("Deleted a gold goal", { list }, { "GOALS" }) end
  for i = #list, 1, -1 do if list[i].id == id then table.remove(list, i) end end
  ns:Fire("GOALS")
end

-- One goal with its numbers worked out.
function G.Describe(goal)
  local now = G.Gold(goal.scope)
  local d = { goal = goal, now = now, left = math.max(goal.target - now, 0) }
  d.pct = goal.target > 0 and math.min(now / goal.target, 1) or 1
  d.done = goal.done ~= nil or now >= goal.target
  local pace, days = G.Pace(goal.scope)
  d.pace, d.paceDays = pace, days
  if not d.done then
    if pace and pace > 0 then d.eta = d.left / pace * 86400 end
    if goal.deadline then
      d.daysLeft = (goal.deadline - time()) / 86400
      if d.daysLeft > 0 then d.needPerDay = d.left / d.daysLeft end
      d.late = d.daysLeft <= 0
      d.onTrack = d.needPerDay ~= nil and pace ~= nil and pace >= d.needPerDay
    end
  end
  return d
end

function G.List()
  local out = {}
  for _, goal in ipairs(ns.db.goals) do out[#out + 1] = G.Describe(goal) end
  return out
end

function G.ScopeLabel(scope)
  if scope == "account" then return "all characters" end
  return ns.CharLabel(scope)
end

-- Marks goals that were reached, once: a popup with a sound (the same as
-- the big drop alert) and a line in chat.
local GOAL_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
function G.Check()
  if not ns.db then return end
  for _, goal in ipairs(ns.db.goals) do
    if not goal.done and G.Gold(goal.scope) >= goal.target then
      goal.done = time()
      local amount, who = ns.FormatMoney(goal.target, true), G.ScopeLabel(goal.scope)
      ns.Print("|cff66dd66Gold goal reached:|r", amount, "(" .. who .. ")." .. (goal.note and ("  Note: " .. goal.note) or ""))
      if ns.Tracker and ns.Tracker.Alert then
        ns.Tracker.Alert(GOAL_ICON, goal.note and ("Gold goal reached: " .. goal.note) or "Gold goal reached", amount .. "  (" .. who .. ")", "goal")
      end
      ns:Fire("GOALS")
    end
  end
end

ns:Listen("WEALTH", G.Check)
ns:Listen("MONEY", G.Check)
ns:Listen("READY", function() C_Timer.After(5, G.Check) end)
