-- Crafting: learns your recipes when a profession window opens, counts your
-- crafts and measures how long each craft really takes, and answers the
-- question "craft it, or sell the mats raw?".
--
-- The verdict weighs time, not only gold. Crafting only pays if the extra
-- gold it makes, per hour of crafting, beats what you earn farming in that
-- same hour. Example: 30 minutes of crafting for 1g more than selling the
-- mats raw is 2g/h, so with a 5g/h farm you are better off farming.
local _, ns = ...
local C = {}
ns.Crafting = C

local DEFAULT_GAP = 0.5   -- seconds lost between casts until we have measured it
local BATCH_GAP = 4       -- a craft within cast time + this many seconds is the same batch
local MIN_MEASURED = 3    -- crafts we need to measure before trusting the real time

local function db() return ns.db.crafting end

---------------------------------------------------------------------------
-- Learning recipes
---------------------------------------------------------------------------
local function castSeconds(spellID)
  if C_Spell and C_Spell.GetSpellInfo then
    local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
    if ok and type(info) == "table" and info.castTime then return info.castTime / 1000 end
  end
  if GetSpellInfo then
    local ok, _, _, _, castTime = pcall(GetSpellInfo, spellID)
    if ok and castTime then return castTime / 1000 end
  end
end

local function store(recipeID, name, output, qMin, qMax, reagents, profession)
  if not (recipeID and output and #reagents > 0) then return end
  local r = db()[recipeID] or { crafted = 0, mCount = 0, mSecs = 0, known = {} }
  r.name, r.output, r.qtyMin, r.qtyMax, r.reagents = name, output, qMin or 1, qMax or qMin or 1, reagents
  if profession == "" then profession = nil end
  r.profession = profession or r.profession
  r.castSecs = castSeconds(recipeID) or r.castSecs or 2
  r.known = r.known or {}
  r.known[ns.charKey] = true
  db()[recipeID] = r
  return true
end

local function basicSlot(slot)
  if slot.required == false then return false end
  local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
  return slot.reagentType == nil or basic == nil or slot.reagentType == basic
end

-- Modern client (C_TradeSkillUI with recipe schematics). Store one recipe.
-- The profession's name. Forever sometimes gives an empty name from
-- GetBaseProfessionInfo, so the recipe's own profession and the child
-- profession are asked as well.
local function named(v) if type(v) == "string" and v ~= "" and not ns.IsSecret(v) then return v end end
local function professionName(recipeID)
  local T = C_TradeSkillUI
  if not T then return nil end
  if recipeID and T.GetProfessionInfoByRecipeID then
    local ok, info = pcall(T.GetProfessionInfoByRecipeID, recipeID)
    if ok and type(info) == "table" then
      local n = named(info.parentProfessionName) or named(info.professionName)
      if n then return n end
    end
  end
  for _, fn in ipairs({ "GetBaseProfessionInfo", "GetChildProfessionInfo" }) do
    if T[fn] then
      local ok, info = pcall(T[fn])
      if ok and type(info) == "table" then
        local n = named(info.parentProfessionName) or named(info.professionName)
        if n then return n end
      end
    end
  end
  if GetTradeSkillLine then
    local ok, n = pcall(GetTradeSkillLine)
    if ok and named(n) and n ~= "UNKNOWN" then return n end
  end
end

-- Every recipe name a character knows, per profession (also enchants and
-- other recipes without an item), so recipe items they already know are
-- not mailed to them.
local function remember(name, profession)
  if not (ns.char and type(name) == "string" and type(profession) == "string") or ns.IsSecret(name) then return end
  ns.char.knownRecipes = ns.char.knownRecipes or {}
  local list = ns.char.knownRecipes[profession] or {}
  ns.char.knownRecipes[profession] = list
  list[name:lower()] = true
end

local function learnRecipe(id, profession)
  if profession == "" then profession = nil end
  local T = C_TradeSkillUI
  if not (T and T.GetRecipeSchematic and T.GetRecipeInfo) or ns.IsSecret(id) then return end
  local ok, info = pcall(T.GetRecipeInfo, id)
  if not ok or type(info) ~= "table" or info.learned == false then return end
  remember(info.name, profession or professionName(id))
  local ok2, sch = pcall(T.GetRecipeSchematic, id, false)
  if not ok2 or type(sch) ~= "table" or not sch.outputItemID then return end
  local reagents = {}
  for _, slot in ipairs(sch.reagentSlotSchematics or {}) do
    local first = slot.reagents and slot.reagents[1]
    if basicSlot(slot) and first and first.itemID and (slot.quantityRequired or 0) > 0 then
      reagents[#reagents + 1] = { itemID = first.itemID, qty = slot.quantityRequired }
    end
  end
  return store(id, info.name or sch.name, sch.outputItemID, sch.quantityMin, sch.quantityMax, reagents, profession or professionName(id))
end
C.LearnRecipe = learnRecipe

-- Whole recipe list. GetAllRecipeIDs is not in the documented API dump, so
-- it may be missing; recipes are then learned one by one when you select or
-- craft them (see below).
local function scanModern()
  local T = C_TradeSkillUI
  if not (T and T.GetAllRecipeIDs) then return end
  local okIDs, ids = pcall(T.GetAllRecipeIDs)
  if not okIDs or type(ids) ~= "table" then return end
  local profession, n = professionName(), 0
  for _, id in ipairs(ids) do
    if learnRecipe(id, profession) then n = n + 1 end
  end
  return n
end

-- Older trade skill API, in case this client still uses it.
local function scanClassic()
  if not (GetNumTradeSkills and GetTradeSkillInfo and GetTradeSkillRecipeLink and GetTradeSkillReagentItemLink
    and GetTradeSkillReagentInfo) then return end
  local profession = GetTradeSkillLine and (GetTradeSkillLine())
  local n = 0
  for i = 1, GetNumTradeSkills() or 0 do
    local name, kind = GetTradeSkillInfo(i)
    if kind ~= "header" and kind ~= "subheader" then
      remember(name, profession)
      local id = tonumber((GetTradeSkillRecipeLink(i) or ""):match("enchant:(%d+)"))
      local output = ns.ItemIDFromLink(GetTradeSkillItemLink and GetTradeSkillItemLink(i))
      local qMin, qMax = 1, 1
      if GetTradeSkillNumMade then qMin, qMax = GetTradeSkillNumMade(i) end
      local reagents = {}
      for j = 1, (GetTradeSkillNumReagents and GetTradeSkillNumReagents(i) or 0) do
        local itemID = ns.ItemIDFromLink(GetTradeSkillReagentItemLink(i, j))
        local count = select(3, GetTradeSkillReagentInfo(i, j))
        if itemID and count then reagents[#reagents + 1] = { itemID = itemID, qty = count } end
      end
      if store(id, name, output, qMin, qMax, reagents, profession) then n = n + 1 end
    end
  end
  return n
end

function C.Scan()
  local n = scanModern() or scanClassic()
  if n and n > 0 then ns:Fire("CRAFTING_UPDATED") end
  return n
end

local scanPending
local function scanSoon()
  if scanPending then return end
  scanPending = true
  ns.After(0.5, function() scanPending = nil C.Scan() end)
end
ns:On("TRADE_SKILL_SHOW", scanSoon)
ns:On("TRADE_SKILL_LIST_UPDATE", scanSoon)
ns:On("TRADE_SKILL_DATA_SOURCE_CHANGED", scanSoon)

-- Learn a recipe when you click it in the profession window.
ns:Listen("READY", function()
  if EventRegistry and EventRegistry.RegisterCallback then
    pcall(EventRegistry.RegisterCallback, EventRegistry, "ProfessionsRecipeListMixin.Event.OnRecipeSelected", function(_, info)
      local id = type(info) == "table" and info.recipeID
      if id and learnRecipe(id) then ns:Fire("CRAFTING_UPDATED") end
    end, C)
  end
end)

---------------------------------------------------------------------------
-- Counting crafts and measuring craft time
---------------------------------------------------------------------------
C.session = { crafts = 0, secs = 0, gain = 0, byRecipe = {} }
local last -- { id, t }
local notRecipe = {} -- spells we already checked that are not recipes

ns:Listen("SESSION_RESET", function() C.session = { crafts = 0, secs = 0, gain = 0, byRecipe = {} } last = nil end)

ns:On("UNIT_SPELLCAST_SUCCEEDED", function(_, unit, _, spellID)
  if unit ~= "player" or not ns.db then return end
  if ns.IsSecret(spellID) then return end
  local r = db()[spellID]
  if not r and not notRecipe[spellID] then
    if learnRecipe(spellID) then r = db()[spellID] else notRecipe[spellID] = true end
  end
  if not r then return end
  local now = GetTime()
  r.crafted = (r.crafted or 0) + 1
  local spent = r.castSecs + DEFAULT_GAP
  -- Back-to-back crafts of a batch give us the real time per craft,
  -- including the gap between casts.
  if last and last.id == spellID then
    local gap = now - last.t
    if gap > 0 and gap <= r.castSecs + BATCH_GAP then
      r.mCount, r.mSecs = (r.mCount or 0) + 1, (r.mSecs or 0) + gap
      spent = gap
    end
  end
  last = { id = spellID, t = now }
  local S = ns.Session
  if S.start and not S.paused then
    local s = C.session
    s.crafts, s.secs = s.crafts + 1, s.secs + spent
    local e = C.Evaluate(spellID)
    if e then s.gain = s.gain + e.gain end
    s.byRecipe[spellID] = (s.byRecipe[spellID] or 0) + 1
  end
  ns:Fire("CRAFTED", spellID)
end)

---------------------------------------------------------------------------
-- Craft or sell raw?
---------------------------------------------------------------------------
-- Seconds per craft: measured when we have enough data, otherwise cast time.
function C.SecondsPerCraft(r)
  if (r.mCount or 0) >= MIN_MEASURED then return r.mSecs / r.mCount, true end
  return (r.castSecs or 2) + DEFAULT_GAP, false
end

-- The gold per hour your crafting time must beat, and where it came from.
function C.Benchmark()
  local s = ns.db.settings
  if s.craftBenchmark == "none" then return nil end
  if s.craftBenchmark == "custom" then return (s.craftCustomGPH or 0) * 10000, "your target" end
  local best = ns.Segments.BestFarm()
  if best and best.gph > 0 then return best.gph, "best farm: " .. best.zone end
  local S = ns.Session
  if S.Elapsed() >= 600 and S.GoldPerHour() > 0 then return S.GoldPerHour(), "this session" end
end

local function bagCount(itemID)
  if C_Item and C_Item.GetItemCount then
    local ok, n = pcall(C_Item.GetItemCount, itemID, true)
    if ok and n then return n end
  end
  if GetItemCount then return GetItemCount(itemID, true) or 0 end
  return 0
end

-- Full numbers for one recipe. Values are what you would get selling, after
-- the AH cut. Returns nil when there is no price for the crafted item.
function C.Evaluate(recipeID)
  local r = db()[recipeID]
  if not r then return end
  local P = ns.Prices
  local outLink = P.LinkFor(r.output)
  local made = ((r.qtyMin or 1) + (r.qtyMax or 1)) / 2
  local outValue, outSource = P.SellValue(outLink, made)
  if not outValue or outValue <= 0 then return end
  local raw, missing, canMake = 0, false, math.huge
  for _, rg in ipairs(r.reagents) do
    local v = P.SellValue(P.LinkFor(rg.itemID), rg.qty)
    if not v or v <= 0 then missing = true end
    raw = raw + (v or 0)
    canMake = math.min(canMake, math.floor(bagCount(rg.itemID) / rg.qty))
  end
  if canMake == math.huge then canMake = 0 end
  local secs, measured = C.SecondsPerCraft(r)
  local gain = outValue - raw
  local gph = gain * 3600 / secs
  local bench, benchFrom = C.Benchmark()
  local verdict
  if gain <= 0 then verdict = "raw"
  elseif bench and gph < bench then verdict = "farm"
  else verdict = "craft" end
  return {
    id = recipeID, name = r.name, outLink = outLink, made = made, outValue = outValue, outSource = outSource,
    raw = raw, missingPrice = missing, gain = gain, secs = secs, measured = measured, gph = gph,
    bench = bench, benchFrom = benchFrom, verdict = verdict, canMake = canMake,
    batchGain = gain * canMake, batchSecs = secs * canMake, crafted = r.crafted or 0, profession = r.profession,
  }
end

C.VERDICT = {
  craft = "|cff40ff40Craft|r",
  raw = "|cffff6060Sell raw|r",
  farm = "|cffffb030Farm instead|r",
}

function C.VerdictText(e)
  if e.verdict == "craft" then
    return "Craft: " .. ns.FormatMoney(e.gain) .. " more than the raw mats, " .. ns.FormatMoney(e.gph, true) .. "/h of crafting"
  elseif e.verdict == "raw" then
    return "Sell the mats raw: they are worth " .. ns.FormatMoney(-e.gain) .. " more than the crafted item"
  end
  return "Farm instead: crafting earns " .. ns.FormatMoney(e.gph, true) .. "/h, less than " .. ns.FormatMoney(e.bench, true) .. "/h (" .. e.benchFrom .. ")"
end

-- Every recipe a character knows (default: the one the window shows),
-- with numbers, best first. charKey "*": every character's recipes, each
-- with e.knownBy = { character keys }.
function C.List(charKey)
  local out, who = {}, charKey or ns.ViewKey()
  for id, r in pairs(db()) do
    local by
    if r.known then
      for k in pairs(r.known) do
        local c = ns.db.chars[k]
        if c and not c.legacy and (who == "*" or k == who) then by = by or {} by[#by + 1] = k end
      end
    end
    if by then
      local e = C.Evaluate(id)
      if e then table.sort(by) e.knownBy = by out[#out + 1] = e end
    end
  end
  local order = { craft = 1, farm = 2, raw = 3 }
  table.sort(out, function(a, b)
    if order[a.verdict] ~= order[b.verdict] then return order[a.verdict] < order[b.verdict] end
    return a.gph > b.gph
  end)
  return out
end

-- Recipes (any of your characters') that make this item.
function C.ForOutput(itemID)
  local found
  for id, r in pairs(db()) do
    if r.output == itemID and r.known then
      for k in pairs(r.known) do
        local c = ns.db.chars[k]
        if c and not c.legacy then found = found or {} found[#found + 1] = id break end
      end
    end
  end
  return found
end
-- "Juns Bank, Juns Thewise" for the characters that know a recipe.
function C.KnownByText(recipeID)
  local r, t = db()[recipeID], {}
  for k in pairs(r and r.known or {}) do
    local c = ns.db.chars[k]
    if c and not c.legacy then t[#t + 1] = ns.CharLabel(k) end
  end
  table.sort(t)
  return table.concat(t, ", ")
end

---------------------------------------------------------------------------
-- Professions per character (read at login and when skills change), so the
-- addon can say which character has which profession.
---------------------------------------------------------------------------
local function readProfessions()
  if not (ns.char and GetProfessions and GetProfessionInfo) then return end
  local ok, a, b, c, d, e = pcall(GetProfessions)
  if not ok then return end
  local list, slots = {}, { a, b, c, d, e }
  for i = 1, 5 do
    local index = slots[i] -- slots can be empty (nil) in the middle
    if index and not ns.IsSecret(index) then
      local ok2, name, _, level, maxLevel = pcall(GetProfessionInfo, index)
      if ok2 and type(name) == "string" and not ns.IsSecret(name) then
        list[#list + 1] = { name = name, level = ns.Safe(level), max = ns.Safe(maxLevel) }
      end
    end
  end
  table.sort(list, function(x, y) return x.name < y.name end)
  ns.char.professions = list
end
ns:Listen("READY", function() ns.After(3, readProfessions) end)
-- Recipes saved with an empty profession name (Forever, before 1.5.0):
-- ask the game again for each one.
function C.RepairProfessions()
  local fixed = 0
  for id, r in pairs(db()) do
    if r.profession == nil or r.profession == "" then
      local n = professionName(id)
      if n then r.profession = n fixed = fixed + 1 end
    end
  end
  return fixed
end
ns:Listen("READY", function() ns.After(12, function() pcall(C.RepairProfessions) end) end)
ns:On("SKILL_LINES_CHANGED", function() if ns.char then readProfessions() end end)
C.ReadProfessions = readProfessions

-- Characters that have this profession: from the professions read above,
-- else from the recipes they know.
function C.WhoHas(profession)
  local out, seen = {}, {}
  for key, c in pairs(ns.db.chars) do
    if not c.legacy then
      for _, p in ipairs(c.professions or {}) do
        if p.name == profession and not seen[key] then seen[key] = true out[#out + 1] = key end
      end
    end
  end
  for _, r in pairs(db()) do
    if r.profession == profession and r.known then
      for k in pairs(r.known) do
        local c = ns.db.chars[k]
        if c and not c.legacy and not seen[k] then seen[k] = true out[#out + 1] = k end
      end
    end
  end
  table.sort(out)
  return out
end

---------------------------------------------------------------------------
-- Tooltip line on crafted items
---------------------------------------------------------------------------
local function addTooltip(tt, itemID)
  if not (ns.db and ns.db.settings.craftTooltip and itemID) then return end
  local ids = C.ForOutput(itemID)
  if not ids then return end
  for _, id in ipairs(ids) do
    local e = C.Evaluate(id)
    if e then
      tt:AddLine(" ")
      tt:AddDoubleLine("|cffe8b860Ledger:|r craft vs sell raw", C.VERDICT[e.verdict])
      tt:AddDoubleLine("  Crafted value (after AH cut)", ns.FormatMoney(e.outValue), 0.8, 0.8, 0.8)
      tt:AddDoubleLine("  Raw mats value", ns.FormatMoney(e.raw), 0.8, 0.8, 0.8)
      if ns.db.settings.craftShowPerHour then
        tt:AddDoubleLine("  Crafting time / gold per hour", string.format("%.1fs  ", e.secs) .. ns.FormatMoney(e.gph, true) .. "/h", 0.8, 0.8, 0.8)
      else
        tt:AddDoubleLine("  Crafting time", string.format("%.1fs", e.secs), 0.8, 0.8, 0.8)
      end
      if e.bench then tt:AddDoubleLine("  Your farming", ns.FormatMoney(e.bench, true) .. "/h", 0.8, 0.8, 0.8) end
      tt:AddDoubleLine("  Crafted by", C.KnownByText(id), 0.8, 0.8, 0.8, 0.44, 0.66, 0.86)
    end
  end
end

ns.OnItemTooltip(function(tt, id) addTooltip(tt, id) end)
