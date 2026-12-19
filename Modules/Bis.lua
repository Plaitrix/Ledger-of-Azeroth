-- Suggested gear: for the spec and phase (Pre-Raid, Raid, PvP) you pick,
-- the best item per slot among the gear Ledger has seen (your loot, runs,
-- vendors you visited, recipes your characters know, the auction house),
-- scored with Ledger's own stat weights. Plus BIS lists that players make
-- and share as a line of text (LOAB1). No lists or weights are copied from
-- guide sites; the tab only links to them.
local _, ns = ...
local time, date = ns.Time, ns.Date
local B = {}
ns.Bis = B

B.PHASES = { { "pre", "Pre-Raid" }, { "raid", "Raid" }, { "pvp", "PvP" } }
B.PHASE_NAME = { pre = "Pre-Raid", raid = "Raid", pvp = "PvP" }

---------------------------------------------------------------------------
-- Stat weights (Ledger's own, rough on purpose: they rank, they do not sim)
---------------------------------------------------------------------------
local WEIGHTS = {
  str = { STR = 1, AGI = 0.5, AP = 0.45, STA = 0.1, CRIT = 0.9, HIT = 1, HASTE = 0.6, MASTERY = 0.5, VERS = 0.5, EXP = 0.8, DPS = 4 },
  agi = { AGI = 1, STR = 0.4, AP = 0.45, STA = 0.1, CRIT = 0.9, HIT = 1, HASTE = 0.7, MASTERY = 0.5, VERS = 0.5, EXP = 0.8, DPS = 4 },
  hunter = { AGI = 1, AP = 0.4, RAP = 0.45, INT = 0.1, STA = 0.1, CRIT = 0.9, HIT = 1, HASTE = 0.6, MASTERY = 0.5, VERS = 0.5, DPS = 1, RDPS = 5 },
  caster = { INT = 0.5, SP = 1, SPI = 0.15, STA = 0.05, CRIT = 0.8, HIT = 1, HASTE = 0.8, MASTERY = 0.6, VERS = 0.6 },
  healer = { INT = 0.7, SP = 1, HEAL = 1, MP5 = 2, SPI = 0.5, STA = 0.05, CRIT = 0.6, HASTE = 0.7, MASTERY = 0.5, VERS = 0.5 },
  tank = { STA = 1, STR = 0.5, AGI = 0.4, ARMOR = 0.03, DEF = 1.5, DODGE = 1, PARRY = 0.8, BLOCK = 0.6, BLOCKV = 0.3, HIT = 0.4, EXP = 0.4, MASTERY = 0.6, VERS = 0.7, DPS = 1.5 },
  bear = { STA = 1, AGI = 0.9, STR = 0.3, ARMOR = 0.04, DEF = 1.5, DODGE = 1, HIT = 0.4, EXP = 0.4, MASTERY = 0.6, VERS = 0.7, DPS = 1 },
}
B.WEIGHTS = WEIGHTS

-- Specs per class: { name, weights, dual wield }.
B.SPECS = {
  WARRIOR = { { "Arms", "str" }, { "Fury", "str", true }, { "Protection", "tank" } },
  PALADIN = { { "Holy", "healer" }, { "Protection", "tank" }, { "Retribution", "str" } },
  HUNTER = { { "Beast Mastery", "hunter" }, { "Marksmanship", "hunter" }, { "Survival", "hunter", true } },
  ROGUE = { { "Assassination", "agi", true }, { "Combat", "agi", true }, { "Subtlety", "agi", true } },
  PRIEST = { { "Discipline", "healer" }, { "Holy", "healer" }, { "Shadow", "caster" } },
  SHAMAN = { { "Elemental", "caster" }, { "Enhancement", "agi", true }, { "Restoration", "healer" } },
  MAGE = { { "Arcane", "caster" }, { "Fire", "caster" }, { "Frost", "caster" } },
  WARLOCK = { { "Affliction", "caster" }, { "Demonology", "caster" }, { "Destruction", "caster" } },
  DRUID = { { "Balance", "caster" }, { "Feral (cat)", "agi" }, { "Feral (bear)", "bear" }, { "Restoration", "healer" } },
  DEATHKNIGHT = { { "Blood", "tank" }, { "Frost", "str", true }, { "Unholy", "str" } },
  MONK = { { "Brewmaster", "bear" }, { "Mistweaver", "healer" }, { "Windwalker", "agi", true } },
  DEMONHUNTER = { { "Havoc", "agi", true }, { "Vengeance", "bear", true } },
  EVOKER = { { "Devastation", "caster" }, { "Preservation", "healer" }, { "Augmentation", "caster" } },
}

-- What each class can wear and wield (item subclass IDs).
local ARMOR = { cloth = { [0] = true, [1] = true }, leather = { [0] = true, [1] = true, [2] = true },
  mail = { [0] = true, [1] = true, [2] = true, [3] = true }, plate = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true } }
local CAN = {
  WARRIOR = { armor = "plate", shield = true, w = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 } },
  PALADIN = { armor = "plate", shield = true, relic = 7, w = { 0, 1, 4, 5, 6, 7, 8 } },
  HUNTER = { armor = "mail", w = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 } },
  ROGUE = { armor = "leather", w = { 2, 3, 4, 7, 13, 15, 16, 18 } },
  PRIEST = { armor = "cloth", w = { 4, 10, 15, 19 } },
  SHAMAN = { armor = "mail", shield = true, relic = 9, w = { 0, 1, 4, 5, 10, 13, 15 } },
  MAGE = { armor = "cloth", w = { 7, 10, 15, 19 } },
  WARLOCK = { armor = "cloth", w = { 7, 10, 15, 19 } },
  DRUID = { armor = "leather", relic = 8, w = { 4, 5, 6, 10, 13, 15 } },
  DEATHKNIGHT = { armor = "plate", w = { 0, 1, 4, 5, 6, 7, 8 } },
  MONK = { armor = "leather", w = { 0, 4, 6, 7, 10, 13 } },
  DEMONHUNTER = { armor = "leather", w = { 0, 7, 9, 13, 15 } },
  EVOKER = { armor = "mail", w = { 0, 4, 7, 10, 13, 15 } },
}
for _, c in pairs(CAN) do local s = {} for _, id in ipairs(c.w) do s[id] = true end c.weapons = s end

-- Equip slots: key, inventory slot ID, label.
B.SLOTS = {
  { "HEAD", 1, "Head" }, { "NECK", 2, "Neck" }, { "SHOULDER", 3, "Shoulders" }, { "BACK", 15, "Back" },
  { "CHEST", 5, "Chest" }, { "WRIST", 9, "Wrists" }, { "HANDS", 10, "Hands" }, { "WAIST", 6, "Waist" },
  { "LEGS", 7, "Legs" }, { "FEET", 8, "Feet" }, { "FINGER1", 11, "Ring" }, { "FINGER2", 12, "Ring" },
  { "TRINKET1", 13, "Trinket" }, { "TRINKET2", 14, "Trinket" }, { "MAINHAND", 16, "Main hand" },
  { "OFFHAND", 17, "Off hand" }, { "RANGED", 18, "Ranged" },
}
local LOC = {
  INVTYPE_HEAD = "HEAD", INVTYPE_NECK = "NECK", INVTYPE_SHOULDER = "SHOULDER", INVTYPE_CLOAK = "BACK",
  INVTYPE_CHEST = "CHEST", INVTYPE_ROBE = "CHEST", INVTYPE_WRIST = "WRIST", INVTYPE_HAND = "HANDS",
  INVTYPE_WAIST = "WAIST", INVTYPE_LEGS = "LEGS", INVTYPE_FEET = "FEET", INVTYPE_FINGER = "FINGER",
  INVTYPE_TRINKET = "TRINKET", INVTYPE_WEAPON = "ONEHAND", INVTYPE_WEAPONMAINHAND = "MAINHAND",
  INVTYPE_2HWEAPON = "TWOHAND", INVTYPE_WEAPONOFFHAND = "OFFHAND", INVTYPE_SHIELD = "OFFHAND",
  INVTYPE_HOLDABLE = "OFFHAND", INVTYPE_RANGED = "RANGED", INVTYPE_RANGEDRIGHT = "RANGED",
  INVTYPE_THROWN = "RANGED", INVTYPE_RELIC = "RANGED",
}

---------------------------------------------------------------------------
-- Settings: the spec and phase per character
---------------------------------------------------------------------------
local function charSettings(key)
  local s = ns.db.settings
  s.bis = s.bis or {}
  key = key or ns.ViewKey()
  s.bis[key] = s.bis[key] or {}
  return s.bis[key]
end

function B.Class(key)
  local c = ns.db.chars[key or ns.ViewKey()]
  return c and c.class
end

function B.Specs(key) return B.SPECS[B.Class(key) or ""] or {} end

-- The spec index: picked, else the game's current spec by name, else 1.
function B.SpecIndex(key)
  local cs = charSettings(key)
  if cs.spec then return cs.spec end
  local specs = B.Specs(key)
  if (key or ns.ViewKey()) == ns.charKey and C_SpecializationInfo and C_SpecializationInfo.GetSpecialization then
    local ok, idx = pcall(C_SpecializationInfo.GetSpecialization)
    if ok and type(idx) == "number" and C_SpecializationInfo.GetSpecializationInfo then
      local ok2, _, name = pcall(C_SpecializationInfo.GetSpecializationInfo, idx)
      if ok2 and type(name) == "string" then
        for i, sp in ipairs(specs) do if sp[1]:find(name, 1, true) then return i end end
      end
    end
  end
  return 1
end
function B.SetSpec(i, key) charSettings(key).spec = i B.dirty = true ns:Fire("BIS") end
function B.Phase(key) return charSettings(key).phase or "pre" end
function B.SetPhase(p, key) charSettings(key).phase = p B.dirty = true ns:Fire("BIS") end
function B.Spec(key)
  local specs = B.Specs(key)
  return specs[B.SpecIndex(key)] or specs[1]
end

---------------------------------------------------------------------------
-- Item stats and score
---------------------------------------------------------------------------
local function statKey(k)
  k = k:gsub("^ITEM_MOD_", ""):gsub("_SHORT$", "")
  if k == "RESISTANCE0_NAME" then return "ARMOR" end
  if k:find("^RESISTANCE") then return nil end
  if k:find("RANGED_ATTACK_POWER") then return "RAP" end
  if k:find("ATTACK_POWER") then return "AP" end
  if k:find("HEALING") then return "HEAL" end
  if k:find("SPELL_POWER") or k:find("SPELL_DAMAGE") then return "SP" end
  if k:find("CRIT") then return "CRIT" end
  if k:find("HIT") then return "HIT" end
  if k:find("HASTE") then return "HASTE" end
  if k:find("MASTERY") then return "MASTERY" end
  if k:find("VERSATILITY") then return "VERS" end
  if k:find("EXPERTISE") then return "EXP" end
  if k:find("DEFENSE") then return "DEF" end
  if k:find("DODGE") then return "DODGE" end
  if k:find("PARRY") then return "PARRY" end
  if k:find("BLOCK_VALUE") then return "BLOCKV" end
  if k:find("BLOCK") then return "BLOCK" end
  if k:find("RESILIENCE") then return "RESIL" end
  if k:find("MANA_REGENERATION") or k:find("POWER_REGEN0") then return "MP5" end
  if k:find("DAMAGE_PER_SECOND") then return "DPS" end
  if k == "STRENGTH" then return "STR" end
  if k == "AGILITY" then return "AGI" end
  if k == "STAMINA" then return "STA" end
  if k == "INTELLECT" then return "INT" end
  if k == "SPIRIT" then return "SPI" end
end
-- Percent stats (older items say "+1% chance to hit") count like ratings.
local PERCENT = { CRIT = true, HIT = true, HASTE = true, DODGE = true, PARRY = true, BLOCK = true }

local statCache = {}
function B.Stats(link)
  local id = ns.ItemIDFromLink(link) or link
  if statCache[id] then return statCache[id] end
  local f = (C_Item and C_Item.GetItemStats) or GetItemStats
  if not f then return nil end
  local ok, raw = pcall(f, type(link) == "string" and link or ("item:" .. link))
  if not ok or type(raw) ~= "table" then return nil end
  local out = {}
  for k, v in pairs(raw) do
    local sk = type(k) == "string" and statKey(k)
    if sk and type(v) == "number" then
      if PERCENT[sk] and v <= 5 then v = v * 14 end
      out[sk] = (out[sk] or 0) + v
    end
  end
  statCache[id] = out
  return out
end

function B.Score(stats, wkey, phase, slot)
  if not stats then return 0 end
  local w = WEIGHTS[wkey] or WEIGHTS.str
  local s = 0
  for k, v in pairs(stats) do
    local wt = w[k] or 0
    if k == "DPS" and slot == "RANGED" then wt = w.RDPS or (wkey == "hunter" and 5 or 0) end
    if phase == "pvp" then
      if k == "STA" then wt = wt + 0.6 elseif k == "RESIL" then wt = 1.2 end
    end
    s = s + v * wt
  end
  return s
end

---------------------------------------------------------------------------
-- Vendors: remember the gear vendors sell, and what it costs
---------------------------------------------------------------------------
local function vendors()
  ns.db.vendorGear = ns.db.vendorGear or {}
  return ns.db.vendorGear
end
ns:On("MERCHANT_SHOW", function()
  if not (GetMerchantNumItems and GetMerchantItemLink) then return end
  local npc = UnitName and UnitName("npc")
  if type(npc) ~= "string" or ns.IsSecret(npc) then npc = "a vendor" end
  local zone = ns.GetZoneName()
  for i = 1, GetMerchantNumItems() or 0 do
    local link = GetMerchantItemLink(i)
    local id = ns.ItemIDFromLink(link)
    local loc = id and select(9, ns.GetItemInfo(id))
    if loc and LOC[loc] then
      local e = { npc = npc, zone = zone, price = select(3, GetMerchantItemInfo(i)) }
      if GetMerchantItemCostInfo and GetMerchantItemCostItem then
        local ok, n = pcall(GetMerchantItemCostInfo, i)
        for j = 1, (ok and type(n) == "number" and n or 0) do
          local ok2, _, value, _, name = pcall(GetMerchantItemCostItem, i, j)
          if ok2 and type(name) == "string" then
            e.cost = (value or "") .. " " .. name
            if name:lower():find("honor") or name:lower():find("mark of") or name:lower():find("conquest") then e.pvp = true end
          end
        end
      end
      vendors()[id] = e
    end
  end
  B.dirty = true
end)

---------------------------------------------------------------------------
-- Candidates: every equippable item Ledger knows of
---------------------------------------------------------------------------
local function pool()
  local ids = {}
  for _, id in pairs(ns.db.itemNames or {}) do if type(id) == "number" then ids[id] = true end end
  for id in pairs(ns.db.priceHist or {}) do if type(id) == "number" then ids[id] = true end end
  for id in pairs(vendors()) do ids[id] = true end
  for _, r in pairs(ns.db.crafting or {}) do if type(r) == "table" and r.output then ids[r.output] = true end end
  for _, r in ipairs(ns.db.runs or {}) do for id in pairs(r.items or {}) do ids[id] = true end end
  for _, list in pairs(ns.db.settings.wish or {}) do for id in pairs(list) do ids[id] = true end end
  for _, l in pairs(B.Lists()) do for _, id in pairs(l.items or {}) do ids[id] = true end end
  return ids
end

local raidCache
local function raidItems()
  local out = {}
  for _, r in ipairs(ns.db.runs or {}) do
    if r.type == "Raid" then for id in pairs(r.items or {}) do out[id] = r.instance or "a raid" end end
  end
  return out
end

-- Where an item comes from, in words, and its kind: crafted, boe, vendor, pvp, raid, drop.
function B.Source(id, key)
  key = key or ns.ViewKey()
  local bind = select(14, ns.GetItemInfo(id))
  local v = vendors()[id]
  if v and v.pvp then return "pvp", "PvP vendor " .. v.npc .. (v.cost and (", " .. v.cost) or "") end
  local recipes = ns.Crafting and ns.Crafting.ForOutput(id)
  if recipes then
    local mine
    for _, rid in ipairs(recipes) do
      local r = ns.db.crafting[rid]
      if r and r.known and r.known[key] then mine = true end
    end
    if bind == 1 and not mine then return nil end -- crafted BoP: only for the crafter
    return "crafted", mine and "You can craft it" or ("Crafted by " .. (ns.Crafting.KnownByText and ns.Crafting.KnownByText(recipes[1]) or "an alt"))
  end
  raidCache = raidCache or raidItems()
  if raidCache[id] then return "raid", "Drops in " .. raidCache[id] end
  if v then return "vendor", "Sold by " .. v.npc .. (v.zone and (" in " .. v.zone) or "") .. ((v.price or 0) > 0 and (" for " .. ns.FormatMoney(v.price, true)) or "") end
  if bind == 2 then return "boe", "Binds when equipped: buy it or farm it" end
  local src = ns.WishList and ns.WishList.Sources(id)[1]
  return "drop", src and src.text or "Source not seen yet"
end

local function allowed(id, class)
  local can = CAN[class]
  if not can then return true end
  local _, _, _, _, _, _, _, _, _, _, _, classID, subID = ns.GetItemInfo(id)
  if classID == 4 then -- armor
    if subID == 6 then return can.shield end
    if subID and subID >= 7 then return can.relic == subID end
    return ARMOR[can.armor][subID or 0] or false
  elseif classID == 2 then
    return can.weapons[subID or -1] or false
  end
  return true
end

-- The best items for a character, spec and phase:
-- { [slotKey] = { id, score, kind, source, price, equipped, gain } }, plus a list of runner-ups.
local cache, cacheKey, cacheT = nil, nil, 0
function B.Suggest(key, force)
  key = key or ns.ViewKey()
  local c = ns.db.chars[key]
  local class = c and c.class
  local spec = B.Spec(key)
  if not (class and spec) then return {}, {} end
  local phase = B.Phase(key)
  local ck = key .. phase .. spec[1]
  if not force and not B.dirty and cache and cacheKey == ck and GetTime() - cacheT < 30 then return cache.best, cache.byLoc end
  raidCache = nil
  local level = c.level or 60
  local wkey = spec[2]
  local byLoc = {}
  for id in pairs(pool()) do
    local _, link, _, _, minLevel, _, _, _, loc = ns.GetItemInfo(id)
    local slot = loc and LOC[loc]
    if slot and (minLevel or 0) <= level and allowed(id, class) then
      local kind, src = B.Source(id, key)
      if kind and not (phase == "pre" and kind == "raid") then
        local s = B.Score(B.Stats(link or id), wkey, phase, slot)
        if s > 0 then
          byLoc[slot] = byLoc[slot] or {}
          table.insert(byLoc[slot], { id = id, score = s, kind = kind, source = src })
        end
      end
    end
  end
  for _, l in pairs(byLoc) do table.sort(l, function(a, b) return a.score > b.score end) end
  local best = {}
  local function take(slotKey, list, n)
    local e = list and list[n or 1]
    if e then best[slotKey] = e end
  end
  for _, sl in ipairs(B.SLOTS) do
    local k = sl[1]
    if k:find("^FINGER") then take(k, byLoc.FINGER, k == "FINGER1" and 1 or 2)
    elseif k:find("^TRINKET") then take(k, byLoc.TRINKET, k == "TRINKET1" and 1 or 2)
    elseif k ~= "MAINHAND" and k ~= "OFFHAND" then take(k, byLoc[k]) end
  end
  -- Weapons: the best two-hander against the best main hand plus off hand.
  local one = {}
  for _, e in ipairs(byLoc.MAINHAND or {}) do one[#one + 1] = e end
  for _, e in ipairs(byLoc.ONEHAND or {}) do one[#one + 1] = e end
  table.sort(one, function(a, b) return a.score > b.score end)
  local mh = one[1]
  local oh = (byLoc.OFFHAND or {})[1]
  if spec[3] then
    for _, e in ipairs(byLoc.ONEHAND or {}) do
      if e ~= mh and (not oh or e.score > oh.score) then oh = e break end
    end
  end
  local th = (byLoc.TWOHAND or {})[1]
  if th and th.score >= (mh and mh.score or 0) + (oh and oh.score or 0) then
    best.MAINHAND = th
  else
    best.MAINHAND, best.OFFHAND = mh, oh
  end
  -- Against what you wear (only for the character you play).
  for _, sl in ipairs(B.SLOTS) do
    local e = best[sl[1]]
    if e then
      e.price = (e.kind == "boe") and ns.Prices.Auction(ns.Prices.LinkFor(e.id)) or nil
      if key == ns.charKey and GetInventoryItemLink then
        local link = GetInventoryItemLink("player", sl[2])
        local cur = link and B.Score(B.Stats(link), wkey, phase, sl[1]) or 0
        e.equipped = link and ns.ItemIDFromLink(link) == e.id
        e.gain = cur > 0 and (e.score / cur - 1) or nil
        e.wearing = link
      end
    end
  end
  cache, cacheKey, cacheT, B.dirty = { best = best, byLoc = byLoc }, ck, GetTime(), false
  return best, byLoc
end

-- Put every suggestion that is not worn yet on the wish list, as best in slot.
function B.WishAll(key)
  local best = B.Suggest(key)
  local n = 0
  for _, e in pairs(best) do
    if not e.equipped and ns.WishList and not ns.WishList.Get(e.id, key) then ns.WishList.Add(e.id, "bis", key) n = n + 1 end
  end
  return n
end

---------------------------------------------------------------------------
-- Player lists (LOAB1)
---------------------------------------------------------------------------
function B.Lists()
  ns.db.bisLists = ns.db.bisLists or {}
  return ns.db.bisLists
end
local function newId()
  local t = {}
  for i = 1, 8 do t[i] = string.char(math.random(97, 122)) end
  return table.concat(t)
end

-- Save the current suggestions (or the given items) as a list of your own.
function B.SaveList(name, key, items)
  key = key or ns.ViewKey()
  local spec = B.Spec(key)
  if not items then
    items = {}
    for slot, e in pairs((B.Suggest(key))) do items[slot] = e.id end
  end
  if not next(items) then return nil end
  local l = { id = newId(), v = 1, name = name or ((spec and spec[1] or "") .. " " .. B.PHASE_NAME[B.Phase(key)]), class = B.Class(key),
    spec = spec and spec[1], phase = B.Phase(key), items = items, mine = true, created = time() }
  B.Lists()[l.id] = l
  ns:Fire("BIS")
  return l
end

function B.Delete(id)
  if ns.Undo then ns.Undo.Keep("Deleted a gear list", { B.Lists() }, { "BIS" }) end
  B.Lists()[id] = nil
  ns:Fire("BIS")
end

function B.RemoveItem(id, slot)
  local l = B.Lists()[id]
  if l and l.mine and ns.Undo then ns.Undo.Keep("Took an item off the list", { l.items }, { "BIS" }) end
  if l and l.mine then l.items[slot] = nil l.v = (l.v or 1) + 1 ns:Fire("BIS") end
end

function B.Export(l)
  return ns.Share.Encode("LOAB1", { i = l.id, v = l.v, n = l.name, c = l.class, s = l.spec, p = l.phase, note = l.note, items = l.items })
end

local SLOTKEYS = {}
for _, sl in ipairs(B.SLOTS) do SLOTKEYS[sl[1]] = true end
function B.Import(text)
  local tag, t = ns.Share.Decode(text)
  if tag ~= "LOAB1" or type(t) ~= "table" then return false, "That is not a BIS list (it starts with LOAB1)." end
  if type(t.i) ~= "string" or type(t.items) ~= "table" then return false, "That list is damaged. Ask for it again." end
  local have = B.Lists()[t.i]
  if have and have.mine then return false, "That is your own list." end
  if have and (have.v or 0) >= (tonumber(t.v) or 0) then return false, "You already have this version of that list." end
  local items, n = {}, 0
  for slot, id in pairs(t.items) do
    if SLOTKEYS[slot] and type(id) == "number" and id > 0 and id < 10000000 then items[slot] = id n = n + 1 end
  end
  if n == 0 then return false, "That list has no items." end
  local function str(v, max) return type(v) == "string" and v:sub(1, max) or nil end
  B.Lists()[t.i] = { id = t.i, v = tonumber(t.v) or 1, name = str(t.n, 50) or "BIS list", class = str(t.c, 20), spec = str(t.s, 30),
    phase = B.PHASE_NAME[t.p] and t.p or "pre", note = str(t.note, 200), items = items, imported = time() }
  ns:Fire("BIS")
  return true, "Imported \"" .. (str(t.n, 50) or "BIS list") .. "\" (" .. n .. " items)."
end

function B.WishList(id, key)
  local l = B.Lists()[id]
  if not l then return 0 end
  local n = 0
  for _, itemID in pairs(l.items) do
    if ns.WishList and not ns.WishList.Get(itemID, key) then ns.WishList.Add(itemID, "bis", key) n = n + 1 end
  end
  return n
end

---------------------------------------------------------------------------
-- Guide sites: links only
---------------------------------------------------------------------------
local function enc(s) return (s:gsub("[^%w%-_%.]", function(ch) return ch == " " and "+" or string.format("%%%02X", ch:byte()) end)) end
function B.Links(key)
  local spec = B.Spec(key)
  local class = B.Class(key) or ""
  local cname = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or (class:sub(1, 1) .. class:sub(2):lower())
  local q = (spec and spec[1]:gsub(" %(.*%)", "") .. " " or "") .. cname .. " best in slot " .. B.PHASE_NAME[B.Phase(key)]
  return {
    { "Wowhead", "https://www.wowhead.com/search?q=" .. enc(q) },
    { "Icy Veins", "https://www.icy-veins.com/wow-classic/" },
  }, q
end

ns:Listen("WISHLIST", function() B.dirty = true end)
ns:Listen("CRAFTING_UPDATED", function() B.dirty = true end)
ns:Listen("SEGMENT_END", function() B.dirty = true end)
ns:On("PLAYER_EQUIPMENT_CHANGED", function() B.dirty = true end)
