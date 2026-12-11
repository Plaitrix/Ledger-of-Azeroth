-- Lifetime stats: pulls WoW's own Statistics (Achievements > Statistics)
-- into the ledger, the first time the addon runs and on every login after,
-- so the Stats tab can show numbers from before Ledger was installed.
local _, ns = ...
local St = {}
ns.Stats = St

function St.Available()
  return GetStatisticsCategoryList and GetCategoryNumAchievements and GetAchievementInfo and GetStatistic and true or false
end

local function clean(v)
  if v == nil or ns.IsSecret(v) then return end
  v = tostring(v)
  if v == "" or v == "--" or v == "0" then return end
  return v
end

-- Read every statistic, grouped by category ("Character: Wealth").
function St.Import()
  if not St.Available() or not ns.char then return false end
  local ok, cats = pcall(GetStatisticsCategoryList)
  if not ok or type(cats) ~= "table" then return false end
  local names = {}
  local function catName(id)
    if names[id] ~= nil then return names[id] end
    local okI, title, parent = pcall(GetCategoryInfo, id)
    title = okI and title or tostring(id)
    if okI and parent and parent > 0 and parent ~= id then
      local okP, ptitle, pparent = pcall(GetCategoryInfo, parent)
      -- Skip the root "Statistics" category in the label.
      if okP and ptitle and pparent and pparent > 0 then title = ptitle .. ": " .. title end
    end
    names[id] = title
    return title
  end
  local out, total = {}, 0
  for _, catID in ipairs(cats) do
    local okN, n = pcall(GetCategoryNumAchievements, catID)
    local group = { name = catName(catID), stats = {} }
    for i = 1, (okN and n or 0) do
      local okA, id, name = pcall(GetAchievementInfo, catID, i)
      if okA and id and name then
        local okS, value = pcall(GetStatistic, id)
        value = okS and clean(value)
        if value then group.stats[#group.stats + 1] = { id = id, name = name, value = value } total = total + 1 end
      end
    end
    if #group.stats > 0 then out[#out + 1] = group end
  end
  ns.char.wowStats = { t = time(), groups = out, count = total }
  ns:Fire("STATS_IMPORTED", total)
  return true, total
end

-- First install: import right away and say so. Later logins: refresh quietly.
ns:Listen("READY", function()
  C_Timer.After(8, function()
    local first = not ns.char.wowStats
    local ok, n = St.Import()
    if ok and first then ns.Print("Imported " .. n .. " lifetime statistics from your character. See /loa stats.") end
  end)
end)
