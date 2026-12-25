-- Sandbox: a safe place to try things on a copy of your data.
--
-- Demo data (/loa demo), fresh install mode (/loa fresh) and the time
-- machine (/loa time) all run in here. Entering copies your saved data;
-- leaving puts it back exactly. Your real data is also put back before the
-- game writes the saved file (logout, /reload), so nothing made up is ever
-- saved. A banner at the top of the screen shows while the sandbox is on.
--
-- New kinds of pretending (a feature that needs its own playground) use:
--   ns.Sandbox.Enter(kind, label)   -- false when another kind is running
--   ns.Sandbox.Leave()
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local SB = {}
ns.Sandbox = SB

---------------------------------------------------------------------------
-- Copy and put back, keeping every table where it is (modules hold
-- references to parts of the saved data).
---------------------------------------------------------------------------
local function copy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local o = {}
  seen[t] = o
  for k, v in pairs(t) do o[k] = copy(v, seen) end
  return o
end

local function restoreInto(dst, src, seen)
  seen = seen or {}
  if seen[dst] then return end
  seen[dst] = true
  for k in pairs(dst) do if src[k] == nil then dst[k] = nil end end
  for k, v in pairs(src) do
    if type(v) == "table" and type(dst[k]) == "table" then restoreInto(dst[k], v, seen)
    else dst[k] = copy(v) end
  end
end
SB.Copy, SB.Restore = copy, restoreInto

-- Screens drew other numbers meanwhile: draw them again.
local REFRESH = { "SESSION_RESET", "WEALTH", "WISHLIST", "TRACKER", "REPUTATION", "CHARACTERS", "GOALS", "GUIDES",
  "AUCTIONS", "FLIPS", "INVENTORY", "TRENDS", "COOLDOWNS", "CRAFTING_UPDATED", "ALERTS", "ROUTES", "SELLLIST", "QUESTS" }
function SB.RefreshAll()
  for _, msg in ipairs(REFRESH) do pcall(ns.Fire, ns, msg) end
  if ns.MainWindow and ns.MainWindow.Refresh and ns.MainWindow.Frame and ns.MainWindow.Frame() then pcall(ns.MainWindow.Refresh) end
  if ns.HUD and ns.HUD.Update then pcall(ns.HUD.Update) end
end

---------------------------------------------------------------------------
-- Banner
---------------------------------------------------------------------------
local banner
local function showBanner(text)
  if not (CreateFrame and UIParent) then return end
  if not banner then
    banner = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
    banner:SetSize(520, 30)
    banner:SetPoint("TOP", 0, -6)
    banner:SetFrameStrata("FULLSCREEN_DIALOG")
    if banner.SetBackdrop then
      banner:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
      banner:SetBackdropColor(0.45, 0.08, 0.08, 0.95)
      banner:SetBackdropBorderColor(1, 0.75, 0.2, 1)
    end
    banner.text = banner:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    banner.text:SetPoint("CENTER")
    banner.text:SetTextColor(1, 0.95, 0.8)
    banner:SetScript("OnClick", function() SB.Leave() end)
  end
  banner.text:SetText(text .. "  Click here to get your real data back.")
  banner:SetWidth(math.max(420, (banner.text.GetStringWidth and banner.text:GetStringWidth() or 400) + 40))
  banner:Show()
end

---------------------------------------------------------------------------
-- Enter and leave
---------------------------------------------------------------------------
local backup
function SB.Enter(kind, label)
  if not (ns.db and ns.char) then return false, "Ledger is not loaded yet." end
  if SB.active then
    if SB.active.kind == kind then return true end
    return false, "Already in " .. SB.active.label .. ". Leave it first: click the banner or type /loa real."
  end
  if InCombatLockdown and InCombatLockdown() then return false, "Leave combat first." end
  backup = copy(ns.db)
  SB.active = { kind = kind, label = label or kind, t = ns.RealTime() }
  showBanner(SB.active.label .. ".")
  return true
end

function SB.Label(text)
  if not SB.active then return end
  SB.active.label = text
  showBanner(text .. ".")
end

-- quiet: at logout, no chat line and no drawing.
function SB.Leave(quiet)
  if not SB.active then return false end
  local was = SB.active
  SB.active = nil
  ns.timeShift = 0
  ns.pretend = nil
  ns.simulating = false
  restoreInto(ns.db, backup)
  backup = nil
  ns.char = ns.db.chars[ns.charKey]
  if banner then banner:Hide() end
  if quiet then return true end
  if ns.Theme and ns.Theme.Load then pcall(ns.Theme.Load) end
  SB.RefreshAll()
  local NAMES = { time = "the time machine", demo = "demo data", fresh = "fresh install mode", pretend = "pretend character",
    playtest = "guide playtest", replay = "replay" }
  ns.Print("Back to your real data: " .. (NAMES[was.kind] or was.kind) .. " is off.")
  return true
end

---------------------------------------------------------------------------
-- Time machine: /loa time +1d | +1w | +1m | +3h | off
---------------------------------------------------------------------------
local UNIT = { h = 3600, d = 86400, w = 7 * 86400, m = 30 * 86400 }
function SB.TimeTravel(arg)
  arg = (arg or ""):lower():gsub("%s", "")
  if arg == "" then
    ns.Print("Time machine: /loa time +1d (a day), +1w (a week), +1m (a month), +3h (hours); /loa time off to come back." ..
      (ns.timeShift ~= 0 and (" Now at " .. date("%A %d %B %Y %H:%M") .. ".") or ""))
    return
  end
  if arg == "off" or arg == "now" or arg == "0" then
    if SB.active and SB.active.kind == "time" then SB.Leave() else ns.timeShift = 0 ns.Print("Time machine is off.") end
    return
  end
  local sign, n, u = arg:match("^([%+%-]?)(%d+)([hdwm])$")
  if not n then ns.Print("Time machine: did not understand '" .. arg .. "'. Try /loa time +1d.") return end
  local ok, why = true, nil
  if not SB.active then ok, why = SB.Enter("time", "Time machine") end
  if not ok then ns.Print(why) return end
  ns.timeShift = (ns.timeShift or 0) + (sign == "-" and -1 or 1) * tonumber(n) * UNIT[u]
  local text = "Ledger thinks it is " .. date("%A %d %B %Y, %H:%M")
  if SB.active.kind == "time" then SB.Label("Time machine: " .. text) else ns.Print(text .. ".") end
  -- What a new day does when Ledger notices it.
  if ns.Goals and ns.Goals.Check then pcall(ns.Goals.Check) end
  if ns.Characters and ns.Characters.Snapshot then pcall(ns.Characters.Snapshot) end
  SB.RefreshAll()
end

---------------------------------------------------------------------------
-- Fresh install mode: /loa fresh
-- Empties the copy of your data and turns the first-time switches back on:
-- empty tabs, the default look, the welcome tour.
---------------------------------------------------------------------------
local KEEP_CHAR = { server = true, realm = true, class = true, faction = true, fullName = true, level = true, race = true }
-- A character as on its first login: no saved parts at all (modules make
-- them when they need them).
local function emptied() return {} end

-- Empties the copy of your data. firstTime: settings go back to the
-- defaults too, with the welcome tour still to come.
function SB.Empty(firstTime)
  local fresh = ns.FreshDB()
  -- Parts that modules made after a first login stay, but empty.
  for k, v in pairs(ns.db) do
    if fresh[k] == nil and type(v) == "table" then fresh[k] = {} end
  end
  fresh.guidKeys = copy(ns.db.guidKeys or {})
  for _, k in ipairs({ "winPos", "winSize", "optPos", "optSize", "hudPos" }) do fresh[k] = copy(ns.db[k]) end
  if firstTime then
    -- Settings: only the defaults; modules make the rest as on a first login.
    fresh.settings.welcomeShown = false
  else
    fresh.settings = copy(ns.db.settings)
    fresh.settings.viewChar = nil
    fresh.settings.track = {}
  end
  -- This character, as on its first login.
  local c = emptied()
  for k in pairs(KEEP_CHAR) do c[k] = ns.char[k] end
  c.days = {}
  c.gold = ns.char.gold
  fresh.chars = { [ns.charKey] = c }
  restoreInto(ns.db, fresh)
  ns.char = ns.db.chars[ns.charKey]
  if ns.HUD and ns.HUD.Layouts then pcall(ns.HUD.Layouts) end
end

function SB.Fresh()
  local ok, why = SB.Enter("fresh", "Fresh install mode")
  if not ok then ns.Print(why) return false end
  SB.Empty(true)
  if ns.HUD and ns.HUD.Layouts then pcall(ns.HUD.Layouts) end
  if ns.Theme and ns.Theme.Load then pcall(ns.Theme.Load) end
  SB.RefreshAll()
  if ns.MainWindow then pcall(ns.MainWindow.Show) end
  if ns.ShowWelcome then pcall(ns.ShowWelcome) end
  ns.Print("Fresh install mode: this is what a new player sees. Click the banner to get your data back.")
  return true
end

---------------------------------------------------------------------------
-- Pretend character: /loa pretend level 12 | Horde | MAGE | Mining 150 | off
-- Ledger shows guides, best dungeons, gear suggestions and the HUD as for
-- that character. Your saved data is copied first, like the other modes.
---------------------------------------------------------------------------
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID", "DEATHKNIGHT", "MONK", "DEMONHUNTER", "EVOKER" }
local PROFS = { "Mining", "Herbalism", "Skinning", "Fishing", "Alchemy", "Blacksmithing", "Enchanting", "Engineering",
  "Jewelcrafting", "Inscription", "Leatherworking", "Tailoring", "Cooking", "First Aid" }

-- Reads "level 12 horde mage mining 150" in any order. Returns a table or nil, why.
function SB.ParsePretend(arg)
  local p, words = {}, {}
  for w in (arg or ""):gmatch("%S+") do words[#words + 1] = w end
  local i = 1
  while i <= #words do
    local w, low = words[i], words[i]:lower()
    local nextNum = tonumber(words[i + 1])
    if (low == "level" or low == "lvl") and nextNum then p.level = math.max(1, math.min(80, nextNum)) i = i + 1
    elseif tonumber(w) and not p.level then p.level = math.max(1, math.min(80, tonumber(w)))
    elseif low == "horde" or low == "alliance" then p.faction = low == "horde" and "Horde" or "Alliance"
    else
      local hit
      for _, c in ipairs(CLASSES) do if c:lower() == low or (c == "DEATHKNIGHT" and low == "dk") then p.class, hit = c, true end end
      if not hit then
        for _, pr in ipairs(PROFS) do
          if pr:lower():gsub(" ", "") == low then
            p.skills = p.skills or {}
            p.skills[pr] = nextNum or 300
            if nextNum then i = i + 1 end
            hit = true
          end
        end
      end
      if not hit then return nil, "did not understand '" .. w .. "'" end
    end
    i = i + 1
  end
  if not next(p) then return nil, "nothing to pretend" end
  return p
end

function SB.Describe(p)
  local parts = {}
  if p.level then parts[#parts + 1] = "level " .. p.level end
  if p.faction then parts[#parts + 1] = p.faction end
  if p.class then parts[#parts + 1] = p.class:sub(1, 1) .. p.class:sub(2):lower() end
  for prof, n in pairs(p.skills or {}) do parts[#parts + 1] = prof .. " " .. n end
  return table.concat(parts, ", ")
end

function SB.Pretend(arg)
  arg = arg or ""
  if arg == "" then
    ns.Print("Pretend character: /loa pretend level 12 horde mage mining 150 (any of them, any order). /loa pretend off to stop." ..
      (ns.pretend and (" Now: " .. SB.Describe(ns.pretend) .. ".") or ""))
    return
  end
  if arg:lower() == "off" then
    if SB.active and SB.active.kind == "pretend" then SB.Leave() else ns.Print("Not pretending.") end
    return
  end
  local p, why = SB.ParsePretend(arg)
  if not p then ns.Print("Pretend character: " .. why .. ". Try /loa pretend level 12 horde mage.") return false end
  local ok, err = true, nil
  if not SB.active then ok, err = SB.Enter("pretend", "Pretend character") end
  if not ok then ns.Print(err) return false end
  if SB.active.kind ~= "pretend" then ns.Print("Pretend character works on its own: leave " .. SB.active.label .. " first.") return false end
  -- Add to what you already pretend.
  local cur = ns.pretend or {}
  for k, v in pairs(p) do
    if k == "skills" then cur.skills = cur.skills or {} for pr, n in pairs(v) do cur.skills[pr] = n end else cur[k] = v end
  end
  ns.pretend = cur
  if cur.level then ns.char.level = cur.level end
  if cur.faction then ns.char.faction = cur.faction end
  if cur.class then ns.char.class = cur.class end
  if cur.skills then
    ns.char.professions = ns.char.professions or {}
    for prof, n in pairs(cur.skills) do
      local found
      for _, e in ipairs(ns.char.professions) do if e.name == prof then e.level, found = n, true end end
      if not found then table.insert(ns.char.professions, { name = prof, level = n, max = 300 }) end
    end
  end
  SB.Label("Pretend: " .. SB.Describe(cur))
  SB.RefreshAll()
  ns.Print("Ledger now shows everything as for a " .. SB.Describe(cur) .. " character.")
  return true
end
