-- Leveling journal and quest income.
--   * Per level: when you reached it, time played at it, XP from quests,
--     kills and other things, and gold made while at that level.
--   * Quests: XP, gold and the value of the reward you picked for every
--     quest you turn in, and how long it took from accepting it.
--   * The best reward on a quest's reward screen, by value at today's
--     prices, and what the quests in your log are worth.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local L = {}
ns.Leveling = L

local QUEST_WINDOW = 3
local KILL_WINDOW = 2
local MAX_QUESTS = 400

local function char() return ns.char end
local function levels(c)
  c = c or char()
  c.levels = c.levels or {}
  return c.levels
end
local function quests()
  local c = char()
  c.quests = c.quests or {}
  return c.quests
end
local function lvlEntry(level)
  local l = levels()
  local e = l[level]
  if not e then e = { start = time(), quest = 0, kill = 0, other = 0, secs = 0, gold = 0 } l[level] = e end
  return e
end

local lastQuest, lastKill = 0, 0
local accepted = {}
local pendingReward -- { questID, choices = { { link, value } }, chosen }

-- XP by source, on the level you are.
ns:Listen("XP", function(delta)
  if not char() or not delta or delta <= 0 then return end
  local now = GetTime()
  local src = (now - lastQuest <= QUEST_WINDOW) and "quest" or (now - lastKill <= KILL_WINDOW) and "kill" or "other"
  local e = lvlEntry(UnitLevel("player"))
  e[src] = e[src] + delta
end)
ns:On("CHAT_MSG_COMBAT_XP_GAIN", function() lastKill = GetTime() end)

ns:On("PLAYER_LEVEL_UP", function(_, level)
  if not char() or not level then return end
  local e = lvlEntry(level)
  e.start = time()
  local prev = levels()[level - 1]
  if prev then prev.done = time() end
  if ns.Toast then
    local p = prev and prev.secs and prev.secs > 0 and (" in " .. ns.FormatDuration(prev.secs):gsub(" %d+s$", "")) or ""
    ns.Toast(nil, "Level " .. level, "Level " .. (level - 1) .. " took" .. (p ~= "" and p or " a while") .. ".")
  end
end)

-- Time and gold at the current level (ticks with the time ledger).
local lastT
ns.Ticker(30, function()
  if not char() then return end
  local now = GetTime()
  if lastT and not ns.UnitYes(UnitIsAFK, "player") then
    local e = lvlEntry(UnitLevel("player"))
    e.secs = e.secs + math.min(now - lastT, 60)
  end
  lastT = now
end)
ns:Listen("MONEY", function(amount, cat)
  -- Mail is mostly gold moved between your own characters, so it does not count here.
  if not char() or type(amount) ~= "number" or amount <= 0 or cat == "mail" then return end
  local e = lvlEntry(UnitLevel("player"))
  e.gold = e.gold + amount
end)

---------------------------------------------------------------------------
-- Quests
---------------------------------------------------------------------------
local function questTitle(id)
  if C_QuestLog and C_QuestLog.GetTitleForQuestID then
    local ok, t = pcall(C_QuestLog.GetTitleForQuestID, id)
    if ok and t then return t end
  end
end

ns:On("QUEST_ACCEPTED", function(_, a, b)
  local id = b or a -- (questLogIndex, questID) on old clients, (questID) on new ones
  if type(id) == "number" then accepted[id] = time() end
  local c = char()
  if c then c.questAccepted = c.questAccepted or {} c.questAccepted[id] = time() end
end)

-- Values of the reward choices on the quest reward screen.
local function itemValue(link)
  if not link then return 0, nil end
  local v, src = ns.Prices.Value(link, 1)
  local vendor = select(11, ns.GetItemInfo(link)) or 0
  if not v or v <= 0 then return vendor, "vendor" end
  return v, src
end
function L.RewardChoices()
  local out = {}
  local n = GetNumQuestChoices and GetNumQuestChoices() or 0
  for i = 1, n do
    local link = GetQuestItemLink and GetQuestItemLink("choice", i)
    local _, _, count = GetQuestItemInfo and GetQuestItemInfo("choice", i)
    local v, src = itemValue(link)
    out[i] = { index = i, link = link, value = v * (count or 1), src = src }
  end
  return out
end
function L.Best(choices)
  local best
  for _, c in ipairs(choices) do if c.value > 0 and (not best or c.value > best.value) then best = c end end
  return best
end

-- A small coin marker on the best reward button, and a line in chat.
local marker
local function rewardButton(i)
  local f = QuestInfoRewardsFrame
  if f and f.RewardButtons and f.RewardButtons[i] then return f.RewardButtons[i] end
  return _G["QuestInfoRewardsFrameQuestInfoItem" .. i] or _G["QuestInfoItem" .. i]
end
ns:On("QUEST_COMPLETE", function()
  local choices = L.RewardChoices()
  pendingReward = { questID = GetQuestID and GetQuestID() or nil, choices = choices }
  if marker then marker:Hide() end
  if #choices < 2 or ns.db.settings.questBest == false then return end
  local best = L.Best(choices)
  if not best then return end
  local btn = rewardButton(best.index)
  if btn then
    marker = marker or CreateFrame("Frame", nil, UIParent)
    marker:SetFrameStrata("DIALOG")
    marker:SetSize(18, 18)
    marker.t = marker.t or marker:CreateTexture(nil, "OVERLAY")
    marker.t:SetAllPoints()
    marker.t:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
    marker:ClearAllPoints()
    marker:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
    marker:Show()
  end
  ns.Print("Best reward by value: " .. (best.link or "?") .. " " .. ns.FormatMoney(best.value) .. (best.src and (" (" .. best.src .. ")") or ""))
end)
local function hideMarker() if marker then marker:Hide() end end
ns:On("QUEST_FINISHED", hideMarker)
ns:On("QUEST_DETAIL", hideMarker)

if GetQuestReward then
  ns.Hook("GetQuestReward", function(choice)
    if pendingReward then pendingReward.chosen = choice end
    hideMarker()
  end)
end

ns:On("QUEST_TURNED_IN", function(_, questID, xp, money)
  lastQuest = GetTime()
  local c = char()
  if not c then return end
  local rec = { id = questID, t = time(), xp = xp or 0, money = money or 0, level = UnitLevel("player"), zone = (ns.GetZoneName()) }
  rec.name = questTitle(questID)
  local at = accepted[questID] or (c.questAccepted and c.questAccepted[questID])
  if at then rec.secs = time() - at end
  if c.questAccepted then c.questAccepted[questID] = nil end
  local p = pendingReward
  if p and (not p.questID or p.questID == questID) then
    local pick = p.chosen and p.choices[p.chosen]
    if pick then rec.reward, rec.rewardValue = pick.link, pick.value end
    local best = L.Best(p.choices)
    if best and pick and best.index ~= pick.index then rec.bestValue = best.value end
  end
  pendingReward = nil
  local q = quests()
  table.insert(q, 1, rec)
  while #q > MAX_QUESTS do table.remove(q) end
  ns:Fire("QUESTS")
end)

-- Quest totals since a time for a character: { n, xp, money, reward, secs, timed }.
function L.QuestTotals(since, charKey)
  local c = ns.db.chars[charKey or ns.ViewKey()]
  local s = { n = 0, xp = 0, money = 0, reward = 0, secs = 0, timed = 0 }
  for _, q in ipairs(c and c.quests or {}) do
    if not since or q.t >= since then
      s.n = s.n + 1
      s.xp, s.money, s.reward = s.xp + (q.xp or 0), s.money + (q.money or 0), s.reward + (q.rewardValue or 0)
      if q.secs and q.secs < 4 * 3600 then s.secs, s.timed = s.secs + q.secs, s.timed + 1 end
    end
  end
  return s
end
function L.Quests(charKey)
  local c = ns.db.chars[charKey or ns.ViewKey()]
  return c and c.quests or {}
end

-- What the quests in your log pay: gold, and the best reward choice.
function L.LogValue()
  local out = { n = 0, money = 0, items = 0, list = {} }
  if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return out end
  local ok, num = pcall(C_QuestLog.GetNumQuestLogEntries)
  if not ok then return out end
  for i = 1, num or 0 do
    local ok2, info = pcall(C_QuestLog.GetInfo, i)
    if ok2 and info and not info.isHeader and info.questID then
      local id = info.questID
      local money = GetQuestLogRewardMoney and (select(2, pcall(GetQuestLogRewardMoney, id)) or 0) or 0
      if type(money) ~= "number" then money = 0 end
      local best = 0
      local nChoices = GetNumQuestLogChoices and select(2, pcall(GetNumQuestLogChoices, id)) or 0
      if type(nChoices) ~= "number" then nChoices = 0 end
      for k = 1, nChoices do
        local okL, link = pcall(GetQuestLogItemLink, "choice", k, id)
        if okL and link then best = math.max(best, (itemValue(link))) end
      end
      local nRewards = GetNumQuestLogRewards and select(2, pcall(GetNumQuestLogRewards, id)) or 0
      if type(nRewards) ~= "number" then nRewards = 0 end
      for k = 1, nRewards do
        local okL, link = pcall(GetQuestLogItemLink, "reward", k, id)
        if okL and link then best = best + (itemValue(link)) end
      end
      out.n = out.n + 1
      out.money, out.items = out.money + money, out.items + best
      out.list[#out.list + 1] = { id = id, name = info.title, level = info.level, money = money, items = best }
    end
  end
  table.sort(out.list, function(a, b) return (a.money + a.items) > (b.money + b.items) end)
  return out
end

-- Levels of a character, newest first: { level, start, secs, quest, kill, other, gold }.
function L.Levels(charKey)
  local c = ns.db.chars[charKey or ns.ViewKey()]
  local out = {}
  for lvl, e in pairs(c and c.levels or {}) do
    local r = { level = lvl }
    for k, v in pairs(e) do r[k] = v end
    out[#out + 1] = r
  end
  table.sort(out, function(a, b) return a.level > b.level end)
  return out
end

ns:Listen("READY", function()
  lvlEntry(UnitLevel("player"))
  lastT = GetTime()
end)
