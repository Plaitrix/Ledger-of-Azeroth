-- The HUD: a small always-on panel built from widgets. Each widget shows one
-- data source (gold per hour, today, farm, XP, a goal...). You choose the
-- widgets, their order, a line or card look, horizontal or vertical, and a
-- layout per situation (farming, dungeon, questing, PvP) that switches by
-- itself. Layouts can be shared as text (LOAH1).
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local H = {}
ns.HUD = H

local hud, editor
local cells = {}
H.inCombat = false

local function S() return ns.db.settings end

local function isMaxLevel()
  if IsPlayerAtEffectiveMaxLevel then
    local ok, max = pcall(IsPlayerAtEffectiveMaxLevel)
    if ok and max ~= nil then return max end
  end
  if GetMaxPlayerLevel then return ns.MyLevel() >= GetMaxPlayerLevel() end
  return false
end

local function short(n)
  if n >= 1e6 then return string.format("%.1fm", n / 1e6) end
  if n >= 1e3 then return string.format("%.1fk", n / 1e3) end
  return tostring(math.floor(n))
end

local function hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end
local function dim(text) return hex(UI.C and UI.C.DIM or { 0.5, 0.5, 0.5 }) .. text .. "|r" end
local function acc(text) return hex(UI.W.ACCENT) .. text .. "|r" end

---------------------------------------------------------------------------
-- Data sources: get() returns value text (nil hides the widget), and
-- optionally a fraction for a bar. tip says how the number is counted.
---------------------------------------------------------------------------
local function watchedRep()
  local R = C_Reputation
  if R and R.GetWatchedFactionData then
    local ok, d = pcall(R.GetWatchedFactionData)
    if ok and type(d) == "table" and d.name then
      local lo, hi, v = d.currentReactionThreshold or 0, d.nextReactionThreshold or 0, d.currentStanding or 0
      return d.name, hi > lo and (v - lo) / (hi - lo) or 1, v - lo, hi - lo
    end
  end
  if GetWatchedFactionInfo then
    local ok, name, _, lo, hi, v = pcall(GetWatchedFactionInfo)
    if ok and name then return name, (hi or 0) > (lo or 0) and (v - lo) / (hi - lo) or 1, v - lo, hi - lo end
  end
end

H.SOURCES = {
  { id = "gph", name = "Gold per hour", label = "Gold/h",
    tip = "Gold looted plus the value of looted items, per hour of this session. Paused time (AFK, cities, flights) is not counted.",
    get = function() return ns.FormatMoney(ns.Session.GoldPerHour(), true) end },
  { id = "time", name = "Session time", label = "Session",
    tip = "How long this session has run, without paused time.",
    get = function()
      local S2 = ns.Session
      return ns.FormatDuration(S2.Elapsed()) .. (S2.paused and (" |cffff6060(" .. S2.PauseText() .. ")|r") or "")
    end },
  { id = "today", name = "Today", label = "Today",
    tip = "Gold in minus gold out today, from every source the ledger knows (loot, vendors, auctions, quests, mail from other players...). Mail between your own characters is not income.",
    get = function() return UI.SignedMoney(ns.Ledger.Totals("day", nil, true).net) end },
  { id = "week", name = "This week", label = "Week",
    tip = "The same as Today, for the last 7 days.",
    get = function() return UI.SignedMoney(ns.Ledger.Totals("week").net) end },
  { id = "month", name = "This month", label = "Month",
    tip = "The same as Today, for this month.",
    get = function() return UI.SignedMoney(ns.Ledger.Totals("month").net) end },
  { id = "lifetime", name = "Lifetime", label = "Lifetime",
    tip = "Everything since you installed Ledger.",
    get = function() return UI.SignedMoney(ns.Ledger.Totals("all").net) end },
  { id = "gold", name = "Gold on this character", label = "Gold",
    tip = "The gold this character carries.",
    get = function() return ns.FormatMoney(GetMoney(), true) end },
  { id = "farm", name = "Farm session", label = "Farm",
    tip = "The farm session you started (Shift-click the HUD): value per hour, time, and the target if you set one.",
    get = function()
      local farm = ns.Segments.Farm()
      if not farm then return nil end
      local v = ns.FormatMoney(farm.gph, true) .. "/h  " .. dim(ns.FormatDuration(farm.time))
      local pct, text = ns.Tracker.TargetProgress(farm)
      if pct then v = v .. "  " .. (pct >= 1 and "|cff66dd66" or "|cffe8b860") .. text .. "|r" end
      local r, lap = ns.Routes.Following()
      if r then v = v .. "  " .. dim("lap " .. math.floor(lap * 100) .. "%") end
      return v, pct
    end },
  { id = "xp", name = "XP per hour", label = "XP",
    tip = "XP gained this session per hour, and the time to the next level at that rate. Hidden at max level.",
    get = function()
      if isMaxLevel() or (IsXPUserDisabled and IsXPUserDisabled()) then return nil end
      local S2 = ns.Session
      local ttl = S2.TimeToLevel()
      local max = UnitXPMax("player") or 0
      return short(S2.XPPerHour()) .. "/h" .. (ttl and ("  " .. dim(ns.FormatDuration(ttl) .. " to " .. (UnitLevel("player") + 1))) or ""),
        max > 0 and (UnitXP("player") or 0) / max or nil
    end },
  { id = "guide", name = "Guide step", label = "Guide",
    tip = "The step of the guide you run. It ticks itself when you do what it says.",
    get = function()
      local guide, run = ns.Guides.Running()
      if not guide then return nil end
      if run.waiting then return "travel to " .. (guide.zone or "its zone") end
      if not ns.GuideSteps then return guide.name end
      local _, srun, i, p = ns.GuideSteps.Current()
      if not i then return guide.name end
      local text = p.text
      if #text > 48 then text = text:sub(1, 46) .. "..." end
      local prog = ns.GuideSteps.Progress(srun, i, p)
      return acc(i .. "/" .. #guide.steps) .. " " .. text .. (prog and ("  " .. dim(prog)) or ""), i / math.max(#guide.steps, 1)
    end },
  { id = "items", name = "Watched items", label = "", row = true,
    tip = "Items you watch (Alt-click an item in the ledger window): how many you have, of your target, and how many you looted this farm session.",
    get = function()
      local tracked = ns.Tracker.List()
      if #tracked == 0 then return nil end
      local looted = ns.Tracker.Looted()
      local bits = {}
      for _, e in ipairs(tracked) do
        local icon = select(10, ns.GetItemInfo(e.id)) or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id)) or 134400
        local n = ns.Tracker.Count(e.id)
        local done = e.target and n >= e.target
        local got = looted[e.id] or 0
        bits[#bits + 1] = "|T" .. icon .. ":14:14:0:0:64:64:5:59:5:59|t " .. (done and "|cff66dd66" or "") .. n .. (e.target and ("/" .. e.target) or "") ..
          (done and "|r" or "") .. (got > 0 and (" " .. dim("+" .. got)) or "")
      end
      return table.concat(bits, "   ")
    end },
  { id = "rep", name = "Watched reputation", label = "Rep",
    tip = "The faction you watch in the game's reputation panel: progress in the current standing.",
    get = function()
      local name, pct, done, need = watchedRep()
      if not name then return nil end
      return name .. "  " .. dim(short(done) .. "/" .. short(need)), pct
    end },
  { id = "goal", name = "Gold goal", label = "Goal",
    tip = "Your first unfinished gold goal: how far you are, and the time left at your pace of the last 7 days.",
    get = function()
      if not (ns.Goals and ns.Goals.List) then return nil end
      for _, d in ipairs(ns.Goals.List()) do
        if not d.done then
          return (d.goal.note and (d.goal.note .. " ") or "") .. math.floor(d.pct * 100) .. "%" ..
            (d.eta and ("  " .. dim(ns.FormatDuration(d.eta))) or ""), d.pct
        end
      end
    end },
  { id = "bags", name = "Free bag slots", label = "Bags",
    tip = "Free slots in your bags (special bags such as herb bags are not counted).",
    get = function()
      local free = ns.Advisor and ns.Advisor.FreeBagSlots()
      if not free then return nil end
      return (free <= 4 and "|cffff6060" or "") .. free .. " free" .. (free <= 4 and "|r" or "")
    end },
  { id = "move", name = "Best move now", label = "Next",
    tip = "The most useful thing to do right now, from your bags, cooldowns, mail, sell list, gold goals and best farm. Click the HUD with Alt to go there.",
    get = function()
      local m = ns.Advisor and ns.Advisor.Best()
      return m and m.text or nil
    end },
  { id = "cooldown", name = "Next cooldown", label = "Cooldown",
    tip = "The profession cooldown (such as a transmute) that is ready first, on any character.",
    get = function()
      if not (ns.Cooldowns and ns.Cooldowns.List) then return nil end
      local e = ns.Cooldowns.List()[1]
      if not e then return nil end
      return e.name .. " " .. ns.Cooldowns.LeftText(e.left)
    end },
  { id = "alerts", name = "Unread alerts", label = "Alerts",
    tip = "Popups you have not looked at yet. The bell in the ledger window lists them.",
    get = function()
      local n = ns.Advisor and ns.Advisor.Unread() or 0
      if n == 0 then return nil end
      return acc(tostring(n))
    end },
  { id = "reset", name = "Reset timers", label = "Reset",
    tip = "Time to the daily reset, and to the weekly reset (raids and weekly lockouts).",
    get = function()
      if not ns.Upkeep then return nil end
      local d, w = ns.Upkeep.Resets()
      if not d then return nil end
      local function short(s) return s >= 86400 and (math.floor(s / 86400) .. "d " .. math.floor(s % 86400 / 3600) .. "h")
        or (math.floor(s / 3600) .. "h " .. math.floor(s % 3600 / 60) .. "m") end
      return short(d) .. (w and ("  |cff999999week|r " .. short(w)) or "")
    end },
  { id = "durability", name = "Durability", label = "Gear",
    tip = "How worn your most worn item is (red under your warning level, set in Options > Tracking > Upkeep).",
    get = function()
      local low = ns.Upkeep and ns.Upkeep.Durability()
      if not low then return nil end
      local pct = math.floor(low * 100 + 0.5)
      local warn = ns.db.settings.durabilityWarn or 20
      return ((pct <= warn and "|cffff6060") or "") .. pct .. "%" .. ((pct <= warn and "|r") or "")
    end },
  -- Gauges: the same numbers drawn as a dial or a ring.
  { id = "gphdial", name = "Gold per hour dial", label = "Gold/h", gauge = "dial",
    tip = "Gold per hour of this session on a dial. The right end of the dial is your best: your best farm, or your best saved session when that is higher.",
    get = function()
      local g = ns.Session.GoldPerHour() or 0
      local best = H.BestGph()
      return ns.FormatMoney(g, true), best > 0 and math.min(1, g / best) or 0
    end },
  { id = "goalring", name = "Gold goal ring", label = "Goal", gauge = "ring",
    tip = "Your first unfinished gold goal as a ring that fills up.",
    get = function()
      if not (ns.Goals and ns.Goals.List) then return nil end
      for _, d in ipairs(ns.Goals.List()) do
        if not d.done then return (d.goal.note and (d.goal.note .. " ") or "") .. math.floor(d.pct * 100) .. "%", d.pct end
      end
    end },
  { id = "repring", name = "Reputation ring", label = "Rep", gauge = "ring",
    tip = "The faction you watch in the game's reputation panel, as a ring for the current standing.",
    get = function()
      local name, pct = watchedRep()
      if not name then return nil end
      return name .. "  " .. dim(math.floor((pct or 0) * 100) .. "%"), pct or 0
    end },
  { id = "xpring", name = "Level ring", label = "Level", gauge = "ring",
    tip = "How far you are into your level, as a ring. Hidden at max level.",
    get = function()
      if isMaxLevel() or (IsXPUserDisabled and IsXPUserDisabled()) then return nil end
      local max = UnitXPMax("player") or 0
      if max <= 0 then return nil end
      local pct = (UnitXP("player") or 0) / max
      return (UnitLevel("player") or "?") .. "  " .. dim(math.floor(pct * 100) .. "%"), pct
    end },
}
H.BY_ID = {}
for _, s in ipairs(H.SOURCES) do H.BY_ID[s.id] = s end

-- The top of the gold per hour dial: your best farm, or your best saved
-- session of the last 200 when that is higher. Looked up once a minute.
local bestGph, bestAt = 0, -1e9
function H.BestGph()
  local now = GetTime and GetTime() or 0
  if now - bestAt < 60 then return bestGph end
  bestAt = now
  local best = 0
  local farm = ns.Segments and ns.Segments.BestFarm and ns.Segments.BestFarm()
  if farm and (farm.gph or 0) > best then best = farm.gph end
  for _, ps in ipairs(ns.db.sessions or {}) do
    if (ps.gph or 0) > best and (ps.duration or 0) >= 900 then best = ps.gph end
  end
  bestGph = best
  return best
end

-- Where tick i of n sits on a gauge and how it is turned: a ring starts at
-- the top and runs clockwise all the way round; a dial runs from lower left
-- over the top to lower right. Returns the angle (radians, counterclockwise
-- from east) of the middle of the tick.
function H.GaugeAngle(kind, at)
  if kind == "dial" then return math.rad(210 - at * 240) end
  return math.rad(90 - at * 360)
end
-- How many of n ticks are lit at a fraction.
function H.GaugeLit(n, pct)
  pct = math.max(0, math.min(1, tonumber(pct) or 0))
  return math.floor(n * pct + 0.5)
end

---------------------------------------------------------------------------
-- Layouts
---------------------------------------------------------------------------
H.CONTEXTS = {
  { "default", "Everywhere else" }, { "farming", "Farming" }, { "dungeon", "Dungeons and raids" },
  { "questing", "Questing and leveling" }, { "pvp", "Battlegrounds and arenas" },
}

local function defaultLayout()
  local w = { { src = "gph" }, { src = "time" }, { src = "today" }, { src = "farm" }, { src = "guide" } }
  if S().hudXP ~= false then w[#w + 1] = { src = "xp" } end
  w[#w + 1] = { src = "items" }
  return { w = w, orient = "h", style = "line", scale = 1, lock = false, through = false, combat = "show", idle = 1 }
end

function H.Layouts()
  local s = S()
  if not s.hudLayouts then s.hudLayouts = { default = defaultLayout() } end
  if not s.hudLayouts.default then s.hudLayouts.default = defaultLayout() end
  return s.hudLayouts
end

-- Which situation you are in.
function H.Context()
  if H.force then return H.force end -- the test lab shows each situation
  local inInst, kind = false, nil
  if IsInInstance then inInst, kind = IsInInstance() end
  if inInst and (kind == "pvp" or kind == "arena") then return "pvp" end
  if inInst and (kind == "party" or kind == "raid" or kind == "scenario") then return "dungeon" end
  if (ns.Segments and ns.Segments.Farming and ns.Segments.Farming()) or (ns.Guides and ns.Guides.Running and ns.Guides.Running()) then return "farming" end
  if not isMaxLevel() then return "questing" end
  return "default"
end

-- The layout in use now (and its key).
function H.Active()
  local L = H.Layouts()
  if S().hudAuto ~= false then
    local ctx = H.Context()
    if L[ctx] then return L[ctx], ctx end
  end
  return L.default, "default"
end

function H.Has(src, key)
  local lay = key and H.Layouts()[key] or H.Active()
  for _, w in ipairs(lay and lay.w or {}) do if w.src == src then return true end end
  return false
end

-- Pin or unpin a source on the layout in use now.
function H.TogglePin(src)
  local lay = H.Active()
  for i, w in ipairs(lay.w) do
    if w.src == src then table.remove(lay.w, i) H.Update() return false end
  end
  lay.w[#lay.w + 1] = { src = src }
  if not S().hud then ns.SetHUDShown(true) end
  H.Update()
  return true
end

function H.NewLayout(key)
  local L = H.Layouts()
  local base = L.default or defaultLayout()
  local copy = { w = {} }
  for k, v in pairs(base) do if k ~= "w" then copy[k] = v end end
  for _, w in ipairs(base.w) do copy.w[#copy.w + 1] = { src = w.src } end
  L[key] = copy
  return copy
end

function H.Export(key)
  local lay = H.Layouts()[key or "default"]
  if not lay then return nil end
  local w = {}
  for _, x in ipairs(lay.w) do w[#w + 1] = x.src end
  return ns.Share.Encode("LOAH1", { w = w, o = lay.orient, s = lay.style, c = lay.combat, i = lay.idle, sc = lay.scale })
end

function H.Import(text, key)
  local tag, t = ns.Share.Decode(text or "")
  if tag ~= "LOAH1" or type(t) ~= "table" or type(t.w) ~= "table" then return false, "That is not a Ledger HUD layout (it starts with LOAH1)." end
  local lay = { w = {}, lock = false, through = false }
  for _, id in ipairs(t.w) do if type(id) == "string" and H.BY_ID[id] and #lay.w < 30 then lay.w[#lay.w + 1] = { src = id } end end
  lay.orient = (t.o == "v") and "v" or "h"
  lay.style = (t.s == "cards") and "cards" or "line"
  lay.combat = ({ show = true, hide = true, fade = true })[t.c] and t.c or "show"
  lay.idle = math.max(0.1, math.min(1, tonumber(t.i) or 1))
  lay.scale = math.max(0.6, math.min(2, tonumber(t.sc) or 1))
  H.Layouts()[key or "default"] = lay
  H.Update()
  return true, "HUD layout imported."
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local function width(fs)
  local w = (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth()
  return tonumber(w) or 60
end

local function getCell(i)
  local c = cells[i]
  if c then return c end
  local W = UI.W
  c = CreateFrame("Frame", nil, hud)
  -- The theme's own label and text colors (followed on a theme change), so
  -- every cell reads the same on light and dark themes.
  local CL, CT = UI.C and UI.C.LABEL or { 0.62, 0.62, 0.66 }, UI.C and UI.C.TEXT or { 0.92, 0.92, 0.93 }
  c.label = W.Text(c, 10, CL[1], CL[2], CL[3])
  c.value = W.Text(c, 12, CT[1], CT[2], CT[3])
  c.track = c:CreateTexture(nil, "ARTWORK")
  c.track:SetTexture("Interface\\Buttons\\WHITE8x8")
  ns.Theme.Tint(c.track, "line", 0.5)
  c.track:SetHeight(2)
  c.fill = c:CreateTexture(nil, "OVERLAY")
  c.fill:SetTexture("Interface\\Buttons\\WHITE8x8")
  ns.Theme.Tint(c.fill, "accent")
  c.fill:SetHeight(2)
  c.sep = c:CreateTexture(nil, "ARTWORK")
  c.sep:SetTexture("Interface\\Buttons\\WHITE8x8")
  ns.Theme.Tint(c.sep, "line", 1.5)
  c.sep:SetSize(1, 12)
  c:EnableMouse(false)
  c.ticks, c.needle = {}, false -- gauge parts, made when a gauge is drawn
  cells[i] = c
  return c
end

-- Draws a gauge at the left of a cell: ticks round a circle, lit up to the
-- fraction, and a needle for a dial.
local function drawGauge(c, kind, pct, size)
  if not kind then
    for _, t in ipairs(c.ticks) do t:Hide() end
    if c.needle then c.needle:Hide() end
    return
  end
  local big = size >= 30
  local n = big and 24 or 16
  local r = size / 2 - (big and 3 or 2)
  local lit = H.GaugeLit(n, pct)
  local A, L = ns.Theme.C("accent"), ns.Theme.C("line")
  for i = 1, n do
    local t = c.ticks[i]
    if not t then
      t = c:CreateTexture(nil, "ARTWORK")
      t:SetTexture("Interface\\Buttons\\WHITE8x8")
      c.ticks[i] = t
    end
    local a = H.GaugeAngle(kind, (i - 0.5) / n)
    t:SetSize(2, big and 5 or 3)
    t:ClearAllPoints()
    t:SetPoint("CENTER", c, "LEFT", size / 2 + math.cos(a) * r, math.sin(a) * r)
    pcall(t.SetRotation, t, a - math.pi / 2)
    if i <= lit then t:SetVertexColor(A[1], A[2], A[3], 1) else t:SetVertexColor(L[1], L[2], L[3], 0.55) end
    t:Show()
  end
  for i = n + 1, #c.ticks do c.ticks[i]:Hide() end
  if kind == "dial" then
    if not c.needle then
      c.needle = c:CreateTexture(nil, "OVERLAY")
      c.needle:SetTexture("Interface\\Buttons\\WHITE8x8")
    end
    local a = H.GaugeAngle(kind, math.max(0, math.min(1, tonumber(pct) or 0)))
    local len = r * 0.8
    local T = UI.C and UI.C.TEXT or { 0.92, 0.92, 0.93 }
    c.needle:SetSize(big and 2 or 1.5, len)
    c.needle:ClearAllPoints()
    c.needle:SetPoint("CENTER", c, "LEFT", size / 2 + math.cos(a) * len / 2, math.sin(a) * len / 2)
    pcall(c.needle.SetRotation, c.needle, a - math.pi / 2)
    c.needle:SetVertexColor(T[1], T[2], T[3], 1)
    c.needle:Show()
  elseif c.needle then
    c.needle:Hide()
  end
end

local PAD = 8
function H.Update()
  if not hud then return end
  local s = S()
  local lay = H.Active()
  -- Visibility: setting, then combat.
  local show = s.hud and true or false
  if show and H.inCombat and lay.combat == "hide" then show = false end
  if not show then hud:Hide() return end
  hud:Show()
  hud:SetScale(lay.scale or 1)
  hud:EnableMouse(not lay.through)
  -- Gather the widgets that have something to show.
  local items = {}
  for _, w in ipairs(lay.w) do
    local src = H.BY_ID[w.src]
    if src then
      local ok, v, pct = pcall(src.get)
      if ok and v and v ~= "" then items[#items + 1] = { src = src, v = v, pct = pct } end
    end
  end
  local cards = lay.style == "cards"
  local vert = lay.orient == "v"
  local x, y, rowH, maxW = PAD + (cards and 0 or 22), -PAD, 0, 0
  hud.icon:SetShown(not cards)
  local lineH = cards and 34 or 18
  for i, it in ipairs(items) do
    local c = getCell(i)
    c:Show()
    local label = it.src.label or ""
    c.label:SetText(cards and label:upper() or label)
    c.value:SetText(it.v)
    local lw = (label ~= "") and width(c.label) or 0
    local vw = width(c.value)
    local cw
    -- A gauge sits at the left of its cell, as tall as the row.
    local gkind = it.src.gauge
    local gx = gkind and (lineH + 6) or 0
    drawGauge(c, gkind, it.pct, lineH)
    c.label:ClearAllPoints() c.value:ClearAllPoints()
    if cards then
      c.label:SetPoint("TOPLEFT", c, "TOPLEFT", gx, 0)
      c.value:SetPoint("TOPLEFT", c, "TOPLEFT", gx, -13)
      cw = gx + math.max(lw, vw, 50)
    else
      c.label:SetPoint("LEFT", c, "LEFT", gx, 0)
      c.value:SetPoint("LEFT", c, "LEFT", gx + (lw > 0 and (lw + 5) or 0), 0)
      cw = gx + (lw > 0 and (lw + 5) or 0) + vw
    end
    c.label:SetShown(label ~= "")
    -- Bar under the value when the source has a fraction (a gauge shows it itself).
    local bar = it.pct and s.hudBars ~= false and not gkind
    c.track:SetShown(bar) c.fill:SetShown(bar)
    if bar then
      c.track:ClearAllPoints()
      c.track:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 0, cards and 1 or -3)
      c.track:SetWidth(cw)
      c.fill:ClearAllPoints()
      c.fill:SetPoint("BOTTOMLEFT", c.track, "BOTTOMLEFT", 0, 0)
      c.fill:SetWidth(math.max(1, cw * math.max(0, math.min(1, it.pct))))
    end
    -- Place it.
    local newRow = vert or (it.src.row and i > 1)
    if newRow and i > 1 then
      x = PAD + ((cards or vert) and 0 or 22)
      y = y - rowH - (cards and 8 or 4)
      rowH = 0
    end
    c.sep:ClearAllPoints()
    c.sep:SetShown(not vert and not newRow and i > 1 and x > PAD + 22)
    c.sep:SetPoint("RIGHT", c, "LEFT", -8, 0)
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", hud, "TOPLEFT", x, y)
    c:SetSize(cw, lineH)
    x = x + cw + 17
    rowH = math.max(rowH, lineH)
    maxW = math.max(maxW, x - 17)
  end
  for i = #items + 1, #cells do cells[i]:Hide() end
  if #items == 0 then
    local c = getCell(1)
    c:Show()
    c.label:Hide() c.track:Hide() c.fill:Hide() c.sep:Hide()
    drawGauge(c, nil)
    c.value:SetText(dim("Ledger"))
    c.value:ClearAllPoints() c.value:SetPoint("LEFT", c, "LEFT", 0, 0)
    c:ClearAllPoints() c:SetPoint("TOPLEFT", hud, "TOPLEFT", PAD + 22, y)
    c:SetSize(60, lineH)
    rowH, maxW = lineH, PAD + 22 + 60
  end
  hud.icon:ClearAllPoints()
  hud.icon:SetPoint("TOPLEFT", hud, "TOPLEFT", PAD, -PAD + 1)
  hud:SetSize(math.max(math.ceil(maxW + PAD), 80), math.ceil(-y + rowH + PAD))
  -- Fading: in combat, and when the mouse is not over it.
  local alpha = 1
  if H.inCombat and lay.combat == "fade" then alpha = 0.35 end
  local over = ns.MouseOver(hud)
  if not over and (lay.idle or 1) < 1 then alpha = math.min(alpha, lay.idle) end
  hud:SetAlpha(alpha)
end

local function build()
  hud = CreateFrame("Button", "LedgerOfAzerothHUD", UIParent, "BackdropTemplate")
  hud:SetSize(300, 24)
  hud:SetFrameStrata("MEDIUM")
  UI.Panel(hud)
  UI.MakeMovable(hud, "hudPos")
  UI.RestorePos(hud, "hudPos", { "TOP", "TOP", 0, -120 })
  -- Locked: no dragging.
  hud:SetScript("OnDragStart", function(self) if not H.Active().lock then self:StartMoving() end end)

  local icon = hud:CreateTexture(nil, "ARTWORK")
  icon:SetSize(16, 16)
  icon:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  hud.icon = icon

  hud:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  hud:SetScript("OnClick", function(_, button)
    if IsControlKeyDown and IsControlKeyDown() then
      H.OpenEditor()
    elseif IsAltKeyDown and IsAltKeyDown() then
      if ns.Advisor then ns.Advisor.Go(ns.Advisor.Best()) end
    elseif IsShiftKeyDown and IsShiftKeyDown() then
      ns.Segments.ToggleFarm()
    elseif button == "RightButton" then
      local paused = ns.Session.TogglePause()
      ns.Chat.Reply(ns.Print, paused and "Session paused." or "Session resumed.")
    else
      ns.MainWindow.Toggle()
    end
  end)
  hud:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Ledger of Azeroth", 1, 0.82, 0)
    local lay, key = H.Active()
    for _, c in ipairs(H.CONTEXTS) do if c[1] == key then GameTooltip:AddLine("Layout: " .. c[2], 0.7, 0.7, 0.7) end end
    GameTooltip:AddLine("Left-click: open window", 1, 1, 1)
    GameTooltip:AddLine("Right-click: pause / resume session", 1, 1, 1)
    GameTooltip:AddLine("Shift-click: start / stop a farm session", 1, 1, 1)
    GameTooltip:AddLine("Alt-click: go to the best move now", 1, 1, 1)
    GameTooltip:AddLine("Ctrl-click: choose what the HUD shows", 1, 1, 1)
    GameTooltip:AddLine(lay.lock and "Locked (unlock in Ctrl-click)" or "Drag: move", 1, 1, 1)
    -- How each number is counted.
    for _, w in ipairs(lay.w) do
      local src = H.BY_ID[w.src]
      if src and src.tip then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(src.name, UI.W.ACCENT[1], UI.W.ACCENT[2], UI.W.ACCENT[3])
        GameTooltip:AddLine(src.tip, 0.8, 0.8, 0.8, true)
      end
    end
    GameTooltip:Show()
    H.Update()
  end)
  hud:SetScript("OnLeave", function() GameTooltip_Hide() H.Update() end)
end

ns:Listen("TRACKER", function() H.Update() end)
ns:Listen("ALERTS", function() H.Update() end)
ns:On("PLAYER_REGEN_DISABLED", function() H.inCombat = true H.Update() end)
ns:On("PLAYER_REGEN_ENABLED", function() H.inCombat = false H.Update() end)

function ns.SetHUDShown(show)
  ns.db.settings.hud = show
  if show and not hud then build() end
  H.Update()
end

ns:Listen("READY", function()
  H.Layouts()
  if ns.db.settings.hud then build() end
  ns.Ticker(1, H.Update)
  H.Update()
end)

---------------------------------------------------------------------------
-- Editor: a small panel to choose what each layout shows.
---------------------------------------------------------------------------
local editKey = "default"
local ROWS = 10

local function editLayout()
  local L = H.Layouts()
  return L[editKey]
end

local function refreshEditor()
  if not editor then return end
  local lay = editLayout()
  editor.missing:SetShown(lay == nil)
  editor.create:SetShown(lay == nil)
  for i = 1, ROWS do
    local r = editor.rows[i]
    local w = lay and lay.w[i]
    r:SetShown(w ~= nil)
    if w then
      local src = H.BY_ID[w.src]
      r.text:SetText(src and src.name or w.src)
    end
  end
  for _, ctl in ipairs(editor.ctls) do ctl:SetShown(lay ~= nil) if ctl.Refresh and lay then ctl.Refresh() end end
  editor.pick.Refresh()
end

function H.OpenEditor()
  if not hud then ns.SetHUDShown(true) end
  local W = UI.W
  if not editor then
    editor = CreateFrame("Frame", "LedgerOfAzerothHUDEditor", UIParent, "BackdropTemplate")
    editor:SetSize(340, 610)
    editor:SetFrameStrata("DIALOG")
    UI.Panel(editor)
    UI.MakeMovable(editor, "hudEditPos")
    UI.RestorePos(editor, "hudEditPos", { "CENTER", "CENTER", 0, 0 })
    tinsert(UISpecialFrames, "LedgerOfAzerothHUDEditor")
    local title = W.Text(editor, 16, 1, 1, 1)
    title:SetPoint("TOPLEFT", 14, -12)
    ns.Theme.SetText(title, "HUD widgets")
    local close = W.Button(editor, 26, "X", function() editor:Hide() end)
    close:SetHeight(24)
    close:SetPoint("TOPRIGHT", -8, -8)
    local l1 = W.Text(editor, 11, 0.62, 0.62, 0.66)
    l1:SetPoint("TOPLEFT", 14, -42)
    l1:SetText("Layout for")
    editor.pick = W.Dropdown(editor, 200, H.CONTEXTS, function() return editKey end, function(v) editKey = v refreshEditor() end)
    editor.pick:SetPoint("TOPLEFT", 110, -36)
    editor.missing = W.Text(editor, 11, 0.7, 0.7, 0.74)
    editor.missing:SetPoint("TOPLEFT", 14, -76)
    editor.missing:SetWidth(310)
    editor.missing:SetWordWrap(true)
    editor.missing:SetText("No layout of its own yet: the HUD uses the \"Everywhere else\" one here.")
    editor.create = W.Button(editor, 200, "Make one for this", function() H.NewLayout(editKey) refreshEditor() H.Update() end, true)
    editor.create:SetPoint("TOPLEFT", 14, -112)
    editor.ctls = {}
    editor.rows = {}
    for i = 1, ROWS do
      local r = CreateFrame("Frame", nil, editor)
      r:SetSize(312, 22)
      r:SetPoint("TOPLEFT", 14, -72 - (i - 1) * 24)
      local bg = W.Flat(r, "BACKGROUND", 1, 1, 1, 0.03)
      bg:SetAllPoints()
      r.text = W.Text(r, 12, 0.92, 0.92, 0.93)
      r.text:SetPoint("LEFT", 8, 0)
      local function btn(label, x, fn)
        local b = W.Button(r, 22, label, fn)
        b:SetHeight(20)
        b:SetPoint("RIGHT", x, 0)
        return b
      end
      btn("x", -1, function() table.remove(editLayout().w, i) refreshEditor() H.Update() end)
      btn("v", -25, function()
        local w = editLayout().w
        if w[i + 1] then w[i], w[i + 1] = w[i + 1], w[i] end
        refreshEditor() H.Update()
      end)
      btn("^", -49, function()
        local w = editLayout().w
        if i > 1 then w[i], w[i - 1] = w[i - 1], w[i] end
        refreshEditor() H.Update()
      end)
      editor.rows[i] = r
    end
    local y = -72 - ROWS * 24 - 8
    local list = {}
    for _, s in ipairs(H.SOURCES) do list[#list + 1] = { s.id, s.name } end
    local add = W.Dropdown(editor, 200, list, function() return "" end, function(v)
      local lay = editLayout()
      if lay and #lay.w < ROWS then lay.w[#lay.w + 1] = { src = v } end
      refreshEditor() H.Update()
    end)
    add.Refresh = function() end
    local addL = W.Text(editor, 11, 0.62, 0.62, 0.66)
    addL:SetText("Add")
    addL:SetPoint("TOPLEFT", 14, y - 6)
    add:SetPoint("TOPLEFT", 110, y)
    local function opt(label, ctl, yy)
      local t = W.Text(editor, 11, 0.62, 0.62, 0.66)
      t:SetText(label)
      t:SetPoint("TOPLEFT", 14, yy - 6)
      ctl:SetPoint("TOPLEFT", 110, yy)
      editor.ctls[#editor.ctls + 1] = t
      editor.ctls[#editor.ctls + 1] = ctl
    end
    local function get(k, d) return function() local lay = editLayout() return lay and (lay[k] == nil and d or lay[k]) end end
    local function set(k) return function(v) local lay = editLayout() if lay then lay[k] = v end H.Update() end end
    opt("Look", W.Dropdown(editor, 200, { { "line", "One line, compact" }, { "cards", "Cards: label over value" } }, get("style", "line"), set("style")), y - 30)
    opt("Direction", W.Dropdown(editor, 200, { { "h", "Side by side" }, { "v", "Stacked" } }, get("orient", "h"), set("orient")), y - 58)
    opt("In combat", W.Dropdown(editor, 200, { { "show", "Show" }, { "fade", "Fade" }, { "hide", "Hide" } }, get("combat", "show"), set("combat")), y - 86)
    local row = CreateFrame("Frame", nil, editor)
    row:SetSize(310, 24)
    row:SetPoint("TOPLEFT", 14, y - 116)
    local lock = W.Toggle(row, get("lock", false), set("lock"))
    lock:SetPoint("LEFT", 0, 0)
    local lt = W.Text(row, 11, 0.8, 0.8, 0.84) lt:SetText("Lock") lt:SetPoint("LEFT", lock, "RIGHT", 6, 0)
    local thr = W.Toggle(row, get("through", false), set("through"))
    thr:SetPoint("LEFT", 100, 0)
    local tt = W.Text(row, 11, 0.8, 0.8, 0.84) tt:SetText("Click-through") tt:SetPoint("LEFT", thr, "RIGHT", 6, 0)
    row.Refresh = function() lock.Refresh() thr.Refresh() end
    editor.ctls[#editor.ctls + 1] = row
    opt("Size", W.Slider(editor, 60, 200, 10, function() local lay = editLayout() return math.floor(((lay and lay.scale) or 1) * 100 + 0.5) end,
      function(v) local lay = editLayout() if lay then lay.scale = v / 100 end H.Update() end, function(v) return v .. "%" end), y - 150)
    opt("Idle opacity", W.Slider(editor, 10, 100, 5, function() local lay = editLayout() return math.floor(((lay and lay.idle) or 1) * 100 + 0.5) end,
      function(v) local lay = editLayout() if lay then lay.idle = v / 100 end H.Update() end, function(v) return v .. "%" end), y - 178)
    local share = W.Button(editor, 150, "Share layout", function()
      ns.Debug.ShowText("Share a HUD layout", "Press Ctrl+C to copy, then send it to other players.", H.Export(editKey) or "")
    end)
    share:SetPoint("BOTTOMLEFT", 14, 12)
    local imp = W.Button(editor, 150, "Import layout", function()
      ns.Debug.ShowText("Import a HUD layout", "Paste the layout here (Ctrl+V), then press Import. It replaces the layout you are editing.", "",
        { "Import", function(text) local ok, msg = H.Import(text, editKey) refreshEditor() return ok, msg end, "A layout is one line of text that starts with LOAH1." })
    end)
    imp:SetPoint("BOTTOMRIGHT", -14, 12)
    editor:SetScript("OnShow", refreshEditor)
  end
  local _, key = H.Active()
  editKey = key
  editor:Show()
  refreshEditor()
end
