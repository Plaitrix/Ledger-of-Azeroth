-- Profession cooldowns across your characters: transmutes, Mooncloth, the
-- Salt Shaker. Each is saved as the clock time it is ready again, so any
-- character can see it. Shown on the Crafting tab, with one chat line at
-- login for what is ready.
--
-- The cooldown list (Forever's own values) and the way they are read are
-- adapted from AltGlance by bizzal70 (MIT, see Libs/THIRD_PARTY.md).
local _, ns = ...
local time, date = ns.Time, ns.Date
local Cd = {}
ns.Cooldowns = Cd

local KNOWN = {
  [17187] = { name = "Transmute: Arcanite", group = "Transmute" },
  [11479] = { name = "Transmute: Iron to Gold", group = "Transmute" },
  [11480] = { name = "Transmute: Mithril to Truesilver", group = "Transmute" },
  [17559] = { name = "Transmute: Air to Fire", group = "Transmute" },
  [17560] = { name = "Transmute: Fire to Earth", group = "Transmute" },
  [17561] = { name = "Transmute: Earth to Water", group = "Transmute" },
  [17562] = { name = "Transmute: Water to Air", group = "Transmute" },
  [17563] = { name = "Transmute: Undeath to Water", group = "Transmute" },
  [17564] = { name = "Transmute: Water to Undeath", group = "Transmute" },
  [17565] = { name = "Transmute: Life to Earth", group = "Transmute" },
  [17566] = { name = "Transmute: Earth to Life", group = "Transmute" },
  [18560] = { name = "Mooncloth" },
}
local ITEMS = { [15846] = { name = "Salt Shaker" } }
local MIN = 10 * 60      -- shorter waits are not profession cooldowns
local TOGETHER = 5 * 60  -- transmutes ready within this are one line

local function num(v) v = ns.Safe(v) return type(v) == "number" and v or nil end

local function spellLeft(id)
  local start, duration
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, info = pcall(C_Spell.GetSpellCooldown, id)
    if ok and type(info) == "table" then start, duration = num(info.startTime), num(info.duration) end
  elseif GetSpellCooldown then
    local ok, s, d = pcall(GetSpellCooldown, id)
    if ok then start, duration = num(s), num(d) end
  end
  if not (start and duration) then return nil end
  if duration <= 0 or start <= 0 then return 0 end
  return math.max(0, start + duration - GetTime())
end
local function itemLeft(id)
  local get = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
  if not get then return nil end
  local ok, s, d = pcall(get, id)
  s, d = ok and num(s), ok and num(d)
  if not (s and d) then return nil end
  if d <= 0 or s <= 0 then return 0 end
  return math.max(0, s + d - GetTime())
end
local function learned(id)
  for _, check in ipairs({ IsPlayerSpell, IsSpellKnown }) do
    if type(check) == "function" then
      local ok, yes = pcall(check, id)
      if ok and not ns.IsSecret(yes) then return yes and true or false end
    end
  end
end

-- Note a cooldown of the character you are on. has: they have the spell
-- or item, so it shows as Ready too.
local function note(id, name, group, left, has)
  if not (ns.char and left) then return end
  local list = ns.char.cooldowns or {}
  ns.char.cooldowns = list
  local ready = time() + math.floor(left + 0.5)
  local e = list[id]
  if left < MIN then
    if e then if e.ready > ready + 60 then e.ready = ready end
    elseif has then list[id] = { name = name, group = group, ready = ready } end
  else
    list[id] = { name = name, group = group, ready = ready }
  end
end

function Cd.Read()
  if not ns.char or (InCombatLockdown and InCombatLockdown()) then return end
  local extra = ns.db.cooldownSpells or {}
  local mine = ns.char.cooldowns or {}
  for id, k in pairs(KNOWN) do
    local has = learned(id)
    if has or mine[id] then note(id, k.name, k.group, spellLeft(id), has) end
  end
  for id, name in pairs(extra) do
    if not KNOWN[id] then
      local has = learned(id)
      if has or mine[id] then note(id, name, nil, spellLeft(id), has) end
    end
  end
  for id, k in pairs(ITEMS) do
    local count = 0
    if C_Item and C_Item.GetItemCount then
      local ok, n = pcall(C_Item.GetItemCount, id, true)
      count = ok and num(n) or 0
    end
    if count > 0 or mine["item:" .. id] then note("item:" .. id, k.name, nil, itemLeft(id), count > 0) end
  end
  ns:Fire("COOLDOWNS")
end

-- With the profession window open: any learned recipe with a long
-- cooldown, which also teaches us cooldowns not in the list above.
local function readRecipes()
  local T = C_TradeSkillUI
  if not (T and T.GetRecipeCooldown and ns.char) then return end
  ns.db.cooldownSpells = ns.db.cooldownSpells or {}
  for id, r in pairs(ns.db.crafting or {}) do
    if r.known and r.known[ns.charKey] then
      local ok, left = pcall(T.GetRecipeCooldown, id)
      left = ok and num(left)
      if left and left >= MIN then
        ns.db.cooldownSpells[id] = r.name
        note(id, r.name, KNOWN[id] and KNOWN[id].group, left, true)
      end
    end
  end
  ns:Fire("COOLDOWNS")
end

local last, queued = 0, false
local function readSoon()
  if queued then return end
  queued = true
  C_Timer.After(math.max(1, 10 - (GetTime() - last)), function()
    queued = false
    last = GetTime()
    Cd.Read()
  end)
end
ns:On("SPELL_UPDATE_COOLDOWN", readSoon)
ns:On("BAG_UPDATE_COOLDOWN", readSoon)
ns:On("TRADE_SKILL_LIST_UPDATE", function() C_Timer.After(1, readRecipes) end)
ns:Listen("CRAFTED", readSoon)

-- Every character's cooldowns: { key, name, ready (time), left (seconds) },
-- ready ones first. Transmutes that come ready together are one line.
function Cd.List()
  local out = {}
  for key, c in pairs(ns.db.chars) do
    if not c.legacy and c.cooldowns then
      local groups = {}
      for _, e in pairs(c.cooldowns) do
        local merged
        if e.group then
          for _, g in ipairs(groups) do
            if g.group == e.group and math.abs(g.ready - e.ready) <= TOGETHER then
              g.ready = math.max(g.ready, e.ready) g.name = e.group merged = true break
            end
          end
        end
        if not merged then
          local g = { key = key, name = e.name, group = e.group, ready = e.ready }
          groups[#groups + 1] = g
          out[#out + 1] = g
        end
      end
    end
  end
  local now = time()
  for _, e in ipairs(out) do e.left = math.max(0, e.ready - now) end
  table.sort(out, function(a, b) if a.left ~= b.left then return a.left < b.left end return a.name < b.name end)
  return out
end

function Cd.LeftText(left)
  if left <= 0 then return "|cff40ff40Ready|r" end
  if left < 3600 then return "in " .. math.max(1, math.floor(left / 60)) .. " min" end
  if left < 86400 then return "in " .. math.floor(left / 3600) .. " h " .. math.floor((left % 3600) / 60) .. " min" end
  return "in " .. math.floor(left / 86400) .. " d " .. math.floor((left % 86400) / 3600) .. " h"
end

ns:Listen("READY", function()
  C_Timer.After(5, function()
    last = GetTime()
    Cd.Read()
    if ns.db.settings.cooldownChat == false then return end
    local ready = {}
    for _, e in ipairs(Cd.List()) do
      if e.left <= 0 then ready[#ready + 1] = e.name .. " on " .. ns.CharLabel(e.key) end
    end
    if #ready > 0 then ns.Print("Ready: " .. table.concat(ready, ", ") .. ".") end
  end)
end)
