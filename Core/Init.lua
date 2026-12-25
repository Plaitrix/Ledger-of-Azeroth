-- Ledger of Azeroth: core namespace, event bus, saved variables, helpers.
local ADDON, ns = ...
_G.LedgerOfAzeroth = ns

ns.name = ADDON
-- Kept here as well as in the TOC: the game can keep showing the old TOC
-- version until the client restarts, a /reload always loads this line.
ns.VERSION = "1.5.5"

-- Ledger's clock. Every file reads the time through these two (each file
-- starts with "local time, date = ns.Time, ns.Date"), so the time machine
-- (Core/Sandbox.lua) can pretend it is another day without touching the
-- game's own time and date functions.
-- The game's own functions are looked up on each call (test tools may
-- stand in for them).
local G = _G
ns.timeShift = 0
function ns.RealTime(t) return G.time(t) end
function ns.RealDate(fmt, t) return G.date(fmt, t) end
function ns.Time(t) if t then return G.time(t) end return G.time() + (ns.timeShift or 0) end
function ns.Date(fmt, t) return G.date(fmt, t or ns.Time()) end
-- Your level, or the pretend one (/loa pretend) while you try Ledger as
-- another character.
function ns.MyLevel()
  local p = ns.pretend
  if p and p.level then return p.level end
  return G.UnitLevel("player")
end
local time, date = ns.Time, ns.Date

---------------------------------------------------------------------------
-- Frames. Every file starts with "local CreateFrame = ns.CreateFrame or
-- CreateFrame": the frame is the game's own, but each script set on it
-- (clicks, tooltips, OnUpdate) runs guarded, so an error in it reaches
-- /loa debug. Ledger cannot rely on the game's error handler for that: an
-- error addon such as BugGrabber takes it over and lets nobody else in.
---------------------------------------------------------------------------
function ns.CreateFrame(...)
  local f = G.CreateFrame(...)
  local set, hook = f.SetScript, f.HookScript
  if set then
    f.SetScript = function(self, name, fn)
      return set(self, name, type(fn) == "function" and ns.Guard(fn, name) or fn)
    end
  end
  if hook then
    f.HookScript = function(self, name, fn)
      return hook(self, name, type(fn) == "function" and ns.Guard(fn, name) or fn)
    end
  end
  return f
end

---------------------------------------------------------------------------
-- Event bus (game events) and internal messages
---------------------------------------------------------------------------
local frame = CreateFrame("Frame")
local handlers = {}

-- Register a handler for a game event. Unknown events (an API that does not
-- exist on this client, e.g. Forever vs Retail) are skipped quietly.
function ns:On(event, fn)
  if not handlers[event] then
    local ok = pcall(frame.RegisterEvent, frame, event)
    if not ok then return false end
    handlers[event] = {}
  end
  table.insert(handlers[event], fn)
  return true
end

-- Runs Ledger's handlers for a game event. The dev tools play events through
-- here too (guide playtest, replay). ns.perf (the speed meter) times each
-- handler and ns.recording (record and replay) keeps the event.
local debugprofilestop = debugprofilestop
local function dispatch(event, ...)
  local list = handlers[event]
  if not list then return end
  if ns.recording then pcall(ns.recording, event, ...) end
  local perf = ns.perf
  for i = 1, #list do
    local t0 = perf and debugprofilestop and debugprofilestop()
    ns.Try(event, list[i], event, ...)
    if t0 then perf(event, i, debugprofilestop() - t0) end
  end
end
ns.Dispatch = dispatch
function ns.Handles(event) return handlers[event] ~= nil end

frame:SetScript("OnEvent", function(_, event, ...)
  -- Demo data, fresh install mode and the time machine never reach the saved
  -- file: your real data is put back before anything is written.
  if event == "PLAYER_LOGOUT" and ns.Sandbox and ns.Sandbox.active then pcall(ns.Sandbox.Leave, true) end
  dispatch(event, ...)
end)

-- Errors inside our handlers are kept (last 30) for /loa debug and still
-- passed to the game's error handler.
ns.errors = {}
local passing = false
-- The lines of a stack that are Ledger's own, without the error plumbing.
local function ownStack()
  if not debugstack then return nil end
  local ok, st = pcall(debugstack, 3)
  if not ok or type(st) ~= "string" then return nil end
  local out = {}
  for line in st:gmatch("[^\n]+") do
    if line:find("LedgerOfAzeroth", 1, true) and not line:find("Core/Init.lua", 1, true) and #out < 8 then out[#out + 1] = line end
  end
  return #out > 0 and table.concat(out, "\n") or nil
end
local function keep(err, where, stack)
  local text = tostring(err)
  -- The same error again within a minute is counted, not listed again.
  for _, e in ipairs(ns.errors) do
    if e.err == text and time() - (e.last or e.t) < 60 then
      e.n, e.last = (e.n or 1) + 1, time()
      return true
    end
  end
  table.insert(ns.errors, 1, { t = time(), where = where, err = text, stack = stack or ownStack() })
  if #ns.errors > 30 then table.remove(ns.errors) end
  if ns.OnError then pcall(ns.OnError, err, where) end
end
function ns.LogError(err, where)
  -- A ticker that fails every second is logged once a minute, not 60 times.
  if keep(err, where) then return end
  passing = true
  pcall(geterrorhandler(), err)
  passing = false
end

-- ns.Try(where, fn, ...): runs fn; an error in it is logged and cannot stop
-- anything else. Returns true when it went well. The error is handled while
-- the stack still stands, so the report (and BugSack) says where it was.
local running = "?"
local function onError(err) ns.LogError(err, running) return err end
-- The game's xpcall hands arguments on, plain Lua 5.1's does not.
local passesArgs = select(2, xpcall(function(a) return a end, function() end, 1)) == 1
function ns.Try(where, fn, ...)
  local before = running
  running = where or "?"
  local ok
  if passesArgs then
    ok = xpcall(fn, onError, ...)
  else
    local n, args = select("#", ...), { ... }
    ok = xpcall(function() return fn(unpack(args, 1, n)) end, onError)
  end
  running = before
  return ok
end

-- Wraps a function that way: used for frame scripts, timers, hooks on game
-- functions and tooltip lines.
function ns.Guard(fn, where)
  return function(...) ns.Try(where or "hook", fn, ...) end
end
-- Timers through these, for the same reason.
function ns.After(sec, fn, where)
  return C_Timer.After(sec, ns.Guard(fn, where or "timer"))
end
function ns.Ticker(sec, fn, iterations, where)
  return C_Timer.NewTicker(sec, ns.Guard(fn, where or "ticker"), iterations)
end
function ns.Hook(a, b, c)
  if type(a) == "table" then hooksecurefunc(a, b, ns.Guard(c, b)) else hooksecurefunc(a, ns.Guard(b, a)) end
end

-- Lines on item tooltips: fn(tooltip, itemID, link). One hook for the whole
-- addon, each feature guarded on its own.
local tipFns, tipHooked = {}, false
local function runTips(tt, id, link)
  if not ns.db then return end
  for i = 1, #tipFns do tipFns[i](tt, id, link) end
end
function ns.OnItemTooltip(fn)
  tipFns[#tipFns + 1] = ns.Guard(fn, "tooltip")
  if tipHooked then return end
  tipHooked = true
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
      local id = data and data.id
      if not id or ns.IsSecret(id) then return end
      local link
      if tt.GetItem then
        local ok, _, l = pcall(tt.GetItem, tt)
        if ok and type(l) == "string" and not ns.IsSecret(l) then link = l end
      end
      runTips(tt, id, link)
    end)
  elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetItem", ns.Guard(function(tt)
      local ok, _, link = pcall(tt.GetItem, tt)
      if not ok or type(link) ~= "string" then return end
      local id = tonumber(link:match("item:(%d+)"))
      if id then runTips(tt, id, link) end
    end, "item tooltip"))
  end
end

-- Also catch errors that happen outside our handlers (e.g. a file that fails
-- to load, or a frame script): any Lua error or warning that names our folder.
local function ours(msg) return type(msg) == "string" and msg:find("LedgerOfAzeroth", 1, true) end
if geterrorhandler and seterrorhandler then
  local previous = geterrorhandler()
  seterrorhandler(function(msg, ...)
    if not passing and ours(msg) then keep(msg, "lua error") end
    if previous then return previous(msg, ...) end
  end)
end
-- With BugGrabber (BugSack) loaded the lines above do nothing: it owns the
-- error handler. It keeps a list and tells others about each new error, so
-- what no guard of ours can catch (a file that fails to load) still reaches
-- the report. Only Ledger's own errors of this session are read.
local BG = _G["BugGrabber"]
local readCount = {}
local function plain(msg) return (tostring(msg):gsub("^.-LedgerOfAzeroth", "LedgerOfAzeroth")) end
function ns.ReadBugGrabber()
  if type(BG) ~= "table" or type(BG.GetDB) ~= "function" then return false end
  local ok, list = pcall(BG.GetDB, BG)
  if not ok or type(list) ~= "table" then return false end
  local _, session = pcall(BG.GetSessionId, BG)
  for _, e in ipairs(list) do
    if type(e) == "table" and e.session == session and ours(e.message) and readCount[e] ~= (e.counter or 1) then
      readCount[e] = e.counter or 1
      local known = false
      for _, k in ipairs(ns.errors) do if plain(k.err) == plain(e.message) then known = true break end end
      if not known then keep(e.message, "caught by BugGrabber", type(e.stack) == "string" and e.stack or nil) end
    end
  end
  return true
end
do
  local function heard()
    if not passing then ns.After(0, ns.ReadBugGrabber, "BugGrabber") end
  end
  if type(BG) == "table" and type(BG.GetDB) == "function" then
    ns.bugGrabber = true
    if EventRegistry and EventRegistry.RegisterCallback then
      pcall(EventRegistry.RegisterCallback, EventRegistry, "BugGrabber.BugGrabbed", heard, {})
    end
    -- Older versions tell through their own callbacks.
    if BG.RegisterCallback then pcall(BG.RegisterCallback, ns, "BugGrabber_BugGrabbed", heard) end
  end
end
for _, e in ipairs({ "LUA_WARNING", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do pcall(frame.RegisterEvent, frame, e) end
handlers.LUA_WARNING = { function(_, _, msg) if ours(msg) then keep(msg, "lua warning") end end }
handlers.ADDON_ACTION_BLOCKED = { function(_, addon, func) if addon == ADDON then keep("blocked: " .. tostring(func), "action blocked") end end }
handlers.ADDON_ACTION_FORBIDDEN = { function(_, addon, func) if addon == ADDON then keep("forbidden: " .. tostring(func), "action forbidden") end end }

local listeners = {}
function ns:Listen(msg, fn)
  listeners[msg] = listeners[msg] or {}
  table.insert(listeners[msg], fn)
end

function ns:Fire(msg, ...)
  local list = listeners[msg]
  if not list then return end
  local perf = ns.perf
  for i = 1, #list do
    local t0 = perf and debugprofilestop and debugprofilestop()
    ns.Try(msg, list[i], ...)
    if t0 then perf("msg " .. msg, i, debugprofilestop() - t0) end
  end
end

---------------------------------------------------------------------------
-- Saved variables
---------------------------------------------------------------------------
local DEFAULTS = {
  version = 2,
  settings = {
    priceSource = "auto",       -- auto | tsm | auctionator | vendor
    tsmPriceString = "dbmarket",-- any TSM custom price string
    hud = true,
    hudXP = true,
    welcomeShown = false,       -- first-install welcome page               -- XP per hour and time to level on the HUD (hidden at max level)
    minimapButton = true,
    minimapAngle = 200,
    optionsScale = 1,         -- degrees around the minimap
    minFarmMinutes = 10,        -- shortest zone visit that counts toward "best farm"
    maxLootLog = 500,
    pinsWorld = true,
    pinsMinimap = true,
    pinsOnlyMyProfessions = true, -- hide mining/herb/fishing pins for professions this character lacks
    pinSizeWorld = 8,
    pinSizeMinimap = 8,
    pinHideYards = 60,          -- minimap pins this close to you fade out (0 = never)
    pinAlpha = 0.85,            -- known spawns are drawn at 75% of this
    seedNodes = true,           -- show known spawns (Wowhead data) as well as your own
    pinFilter = { Mining = true, Herbalism = true, Fishing = true, Container = true },
    bankAlts = {},              -- ["name-realm"] = display name: your bank alts (also on other accounts)
    craftBenchmark = "auto",    -- auto (best farm, else this session) | custom | none
    craftCustomGPH = 10,        -- gold per hour, used when craftBenchmark = custom
    craftTooltip = true,
    craftShowPerHour = false,   -- "Per hour" column on the Crafting tab        -- craft vs sell raw line on item tooltips
    dropAlert = 25,             -- gold: alert for a drop worth at least this much (0 = off)
    alertSound = true,          -- play a sound with alerts
    lapAlert = true,            -- chat line for each finished lap of a route
    track = {},                 -- items watched on the HUD: { id, target, src }
    auctionTrack = true,        -- remember every auction you post and how it ended
    tipHistory = true,          -- looted / sold / your auctions lines on item tooltips
    tipTrend = true,            -- price trend line on item tooltips
    vendorDeals = true,         -- highlight merchant items that sell for more on the AH
    vendorDealMin = 1,          -- gold: smallest profit per item for a vendor deal
    vendorDealChat = true,      -- one chat line per merchant visit with its deals
    sellKeep = {},              -- [itemID] = true: kept out of the sell list
    ignoreItems = {},           -- [itemID] = true: worth nothing in loot value (right-click an item row)
    shortNumbers = false,       -- 12.4k gold instead of 12,431g 22s 5c
    loginSummary = true,        -- one chat line about yesterday when you log in
    snapWindows = true,         -- windows snap to the screen edges and to each other
    quietInstances = false,     -- no alert pop-ups, sounds or speech inside dungeons and raids
  },
  chars = {},     -- [Name-Realm] = { days = { ["YYYY-MM-DD"] = { inc = {cat=copper}, exp = {cat=copper} } } }
  farms = {},     -- [zoneName] = { time, coin, value, xp, visits, items = { [itemID] = { link, qty } } }
  runs = {},      -- array of finished dungeon / raid / pvp runs
  nodes = {},     -- [mapID] = array of { name, kind, x, y, count, last }
  objectItems = {}, -- [GameObject ID] = item ID first looted from that node type (pin icon)
  sales = {},     -- newest first: { t, kind = auction|vendor, name, link, qty, gross, net, char }
  crafting = {},  -- [recipeID] = { name, profession, output, qtyMin, qtyMax, reagents = {{itemID, qty}}, castSecs, crafted, mCount, mSecs }
  pvp = {},
  goals = {},        -- gold goals: { id, target, scope = "account" | char key, created, startGold, deadline, done }
  flips = {},        -- { lots = { [item name] = { { t, qty, unit, char } } }, done = { newest first } }
  farmSessions = {}, -- newest first: farm sessions you started and stopped
  guides = {},       -- [id] = guide (your own and shared ones; starter guides are not saved)
  guideResults = {}, -- [guide id] = { mine = { runs, time, coin, items, gathers }, others = { [tester] = result } }
  nodeYield = {},    -- [node name] = { kind, n = gathers, items = { [itemID] = qty } }
  auctions = {},     -- newest first: auctions you posted and how they ended (Modules/Auctions.lua)
  itemLog = {},      -- [itemID] = { l = looted, lt = last looted }
  priceHist = {},    -- [itemID] = { [day] = auction price }: daily price snapshots
  priceWatch = {},   -- [itemID] = day the item was last looted, posted, sold or watched
  sessions = {},  -- newest first: past farming sessions      -- newest first: battleground / arena matches
  itemNames = {}, -- [item name] = itemID, to link AH sales (mail only gives the name)
  itemNamesById = {}, -- [itemID] = name, for searching every character's items
  skinning = {},  -- [zone] = { [creatureType] = { [creatureName] = { count, items = { [itemID] = {link, qty} } } } }
  hudPos = nil,
  winPos = nil,
}

local applyDefaults
-- A brand new saved file, as a first install gets it.
function ns.FreshDB() local d = {} applyDefaults(d, DEFAULTS) return d end
function applyDefaults(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then
      if type(v) == "table" then dst[k] = {} applyDefaults(dst[k], v) else dst[k] = v end
    elseif type(v) == "table" and type(dst[k]) == "table" then
      applyDefaults(dst[k], v)
    end
  end
end

ns:On("ADDON_LOADED", function(_, name)
  if name ~= ADDON then return end
  LedgerOfAzerothDB = LedgerOfAzerothDB or {}
  applyDefaults(LedgerOfAzerothDB, DEFAULTS)
  -- v2: default pin size changed from 10 to 8.
  local db = LedgerOfAzerothDB
  if (db.version or 1) < 2 then
    if db.settings.pinSizeWorld == 10 then db.settings.pinSizeWorld = 8 end
    if db.settings.pinSizeMinimap == 10 then db.settings.pinSizeMinimap = 8 end
    db.version = 2
  end
  ns.db = LedgerOfAzerothDB
  ns:Fire("DB_READY")
end)

ns:On("PLAYER_LOGIN", function()
  local realm = GetRealmName() or "?"
  local first = UnitName("player") or "?"
  -- Forever: UnitName gives the first name, GetUnitName(..., true) the full
  -- "First Last" name. Two of your characters can share a first name
  -- ("Juns Thewise" and "Juns Bank"), so the key uses the full name there.
  local full = GetUnitName and GetUnitName("player", true)
  if type(full) ~= "string" or ns.IsSecret(full) then full = nil else full = full:match("^([^%-]+)") end
  local name = (full and full:find(" ")) and full or first
  -- Forever's GetRealmName is sometimes empty on one character (seen by
  -- AltGlance). Characters on one server share the GUID's server number,
  -- so borrow the realm name another of them was saved with.
  local guid = UnitGUID and UnitGUID("player")
  if ns.IsSecret(guid) or type(guid) ~= "string" then guid = nil end
  local server = guid and guid:match("^Player%-(%d+)%-")
  if realm == "" or realm == "?" then
    realm = "?"
    for _, c in pairs(ns.db.chars) do
      if server and c.server == server and c.realm and c.realm ~= "" then realm = c.realm break end
    end
  end
  -- Once a character has a key it keeps it (by GUID), whatever the realm
  -- name says later.
  ns.db.guidKeys = ns.db.guidKeys or {}
  local known = guid and ns.db.guidKeys[guid]
  if known and (not ns.db.chars[known] or known:match("^([^%-]+)") ~= name) then known = nil end
  ns.charKey = known or (name .. "-" .. realm)
  if guid then ns.db.guidKeys[guid] = ns.charKey end
  -- Before 0.7 the key was the first name only, so characters sharing a
  -- first name wrote into one entry. Keep it, marked as old shared data,
  -- so it can be viewed, moved into one character or deleted.
  -- The realm part is not compared: Forever's realm name can be empty or
  -- change, so the old key may be "Juns-" or "Juns-<something>".
  if name ~= first then
    for key, c in pairs(ns.db.chars) do
      if key ~= ns.charKey and (key:match("^([^%-]*)") or "") == first then c.legacy = true end
    end
  end
  ns.db.chars[ns.charKey] = ns.db.chars[ns.charKey] or { days = {} }
  ns.char = ns.db.chars[ns.charKey]
  ns.char.legacy = nil
  -- Before 0.7 bank alts were saved by first name; with two-part names
  -- that marked every character sharing it. Drop those entries.
  if full and full:find(" ") then
    for key in pairs(ns.db.settings.bankAlts or {}) do
      local kn = (key:match("^([^%-]+)") or key):lower()
      if not kn:find(" ") and kn == first:lower() then ns.db.settings.bankAlts[key] = nil end
    end
  end
  ns.char.server = server or ns.char.server
  if realm ~= "?" then ns.char.realm = realm end
  ns.char.class = select(2, UnitClass("player"))
  ns.char.faction = UnitFactionGroup and UnitFactionGroup("player") or ns.char.faction
  ns.char.fullName = full or first
  ns.char.level = UnitLevel("player")
  -- How long Ledger's own start-up takes (the performance budget in /loa selftest).
  local clock = debugprofilestop
  local t0 = clock and clock()
  ns:Fire("READY")
  ns.readyMs = t0 and (clock() - t0) or nil
end)

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
-- The character whose data the window shows (Options > Data), default: you.
function ns.ViewKey()
  local k = ns.db and ns.db.settings.viewChar
  if k and ns.db.chars[k] then return k end
  return ns.charKey
end
-- Is this player name one of your characters (same account, any realm)?
local function norm(s) return (s or ""):gsub("[%s%-']", ""):lower() end
-- "Name" or "Name-Realm" -> "name-realm" (your realm when none is given).
function ns.CharID(name)
  if type(name) ~= "string" or name == "" then return end
  local n, realm = name:match("^([^%-]+)%-?(.*)$")
  if not n then return end
  n = n:gsub("^%s+", ""):gsub("%s+$", "")
  -- Forever has no realms (rulesets instead): the name alone.
  if ns.isForever then return n:lower() end
  if realm == "" then realm = GetRealmName() end
  return n:lower() .. "-" .. norm(realm)
end
-- Split "name-realm" (from CharID or a key) into lower-case name and realm.
local function split(id)
  local n, r = id:match("^([^%-]+)%-?(.*)$")
  return (n or id):lower(), norm(r)
end
local function firstOf(n) return n:match("^(%S+)") or n end
-- Do two names point at the same character? A full "First Last" name must
-- match fully; a first name alone (trade and some mail only give that)
-- matches the first name. Realms only count outside Forever.
local function sameChar(a, b)
  local an, ar = split(a)
  local bn, br = split(b)
  if not ns.isForever and ar ~= "" and br ~= "" and ar ~= br then return false end
  if an == bn then return true end
  local aLast, bLast = an:find(" ") ~= nil, bn:find(" ") ~= nil
  if aLast and bLast then return false end
  return firstOf(an) == firstOf(bn)
end
ns.SameChar = sameChar

function ns.IsBankAlt(name)
  local id = ns.CharID(name)
  if not id then return false end
  local qn = split(id)
  local qLast = qn:find(" ") ~= nil
  for key in pairs(ns.db.settings.bankAlts or {}) do
    local kn = split(key)
    -- A saved first name alone never marks a full "First Last" name:
    -- otherwise "Juns" would make every Juns a bank alt.
    if kn == qn or (not qLast and sameChar(key, id)) then return true end
  end
  return false
end
function ns.SetBankAlt(name, on)
  local id = ns.CharID(name)
  if not id then return end
  local list = ns.db.settings.bankAlts
  if on then list[id] = name return end
  local qn = split(id)
  for key in pairs(list) do
    local kn = split(key)
    -- also drop a first-name-only entry left by versions before 0.7
    if kn == qn or (not kn:find(" ") and kn == firstOf(qn)) then list[key] = nil end
  end
end
function ns.IsMyChar(name)
  if type(name) ~= "string" or name == "" or not ns.db then return false end
  if ns.IsBankAlt(name) then return true end
  for key, c in pairs(ns.db.chars) do
    if not c.legacy and key ~= ns.charKey and sameChar(key, name:find("%-") and name or (name .. "-" .. ((not ns.isForever and GetRealmName()) or ""))) then
      return true
    end
  end
  return false
end

-- Display name. Forever has no realms (rulesets instead), so there it is
-- just "Juns Thewise"; elsewhere "Name (Realm)".
function ns.CharLabel(key)
  local c = ns.db.chars[key]
  local name, realm = key:match("^([^%-]+)%-(.*)$")
  name = (c and not c.legacy and c.fullName) or name or key
  if c and c.legacy then name = name .. " (old shared data)" end
  if ns.isForever or not realm then return name end
  return name .. " (" .. realm .. ")"
end

function ns.ViewChar() return ns.db.chars[ns.ViewKey()] or ns.char end
function ns.IsViewingOther() return ns.ViewKey() ~= ns.charKey end

function ns.Print(...)
  print("|cff33ccffLedger of Azeroth|r:", ...)
end

-- Refresh the ledger window and the HUD, if they are there.
function ns.SafeRefresh()
  if ns.MainWindow and ns.MainWindow.Refresh then pcall(ns.MainWindow.Refresh) end
  if ns.HUD and ns.HUD.Update then pcall(ns.HUD.Update) end
end

-- Items you never want counted in loot value (quest junk, your own mats).
function ns.IsIgnored(id)
  local t = ns.db and ns.db.settings.ignoreItems
  return (id and t and t[id]) and true or false
end
function ns.SetIgnored(id, on)
  if not id then return end
  local s = ns.db.settings
  s.ignoreItems = s.ignoreItems or {}
  s.ignoreItems[id] = on and true or nil
  ns:Fire("IGNORE")
end

-- Short numbers (setting): 12.4k, 1.25m. Gold only, from 1 gold.
local function shortGold(g)
  if g >= 1000000 then return (string.format("%.2fm", g / 1000000):gsub("%.?0+m$", "m")) end
  if g >= 10000 then return (string.format("%.1fk", g / 1000):gsub("%.0k$", "k")) end
  return BreakUpLargeNumbers(g)
end
ns.ShortGold = shortGold
local function shortOn() return ns.db and ns.db.settings and ns.db.settings.shortNumbers end

local GOLD, SILVER = "|cffffd700", "|cffc7c7cf"
function ns.FormatMoney(copper, short)
  copper = math.floor((copper or 0) + 0.5)
  local sign = ""
  if copper < 0 then sign = "-" copper = -copper end
  local g = math.floor(copper / 10000)
  if g > 0 and shortOn() then return sign .. GOLD .. shortGold(g) .. "g|r" end
  local s = math.floor((copper % 10000) / 100)
  local c = copper % 100
  if short or g >= 100 then
    if g > 0 then return sign .. GOLD .. BreakUpLargeNumbers(g) .. "g|r" end
  end
  local out = {}
  if g > 0 then out[#out + 1] = GOLD .. BreakUpLargeNumbers(g) .. "g|r" end
  if s > 0 or g > 0 then out[#out + 1] = SILVER .. s .. "s|r" end
  out[#out + 1] = "|cffeda55f" .. c .. "c|r"
  return sign .. table.concat(out, " ")
end

-- Money with coin icons, for the cards in the ledger window. Copper is left
-- out from 1 gold and silver from 100 gold, and parts that are zero are left
-- out (nothing at all shows as 0 copper). short: from 1 gold, gold only.
local COIN = {
  g = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t",
  s = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t",
  c = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t",
}
function ns.FormatCoins(copper, short)
  copper = math.floor((copper or 0) + 0.5)
  local sign = ""
  if copper < 0 then sign = "-" copper = -copper end
  local g = math.floor(copper / 10000)
  local s = math.floor((copper % 10000) / 100)
  local c = copper % 100
  local out = {}
  if g > 0 and shortOn() then return sign .. shortGold(g) .. COIN.g end
  if g > 0 then
    out[1] = BreakUpLargeNumbers(g) .. COIN.g
    if s > 0 and g < 100 and not short then out[2] = s .. COIN.s end
  elseif s > 0 then
    out[1] = s .. COIN.s
    if c > 0 then out[2] = c .. COIN.c end
  else
    out[1] = c .. COIN.c
  end
  return sign .. table.concat(out, " ")
end

function ns.FormatDuration(sec)
  sec = math.floor(sec or 0)
  local h = math.floor(sec / 3600)
  local m = math.floor((sec % 3600) / 60)
  if h > 0 then return string.format("%dh %02dm", h, m) end
  return string.format("%dm %02ds", m, sec % 60)
end

function ns.PerHour(amount, seconds)
  if not seconds or seconds < 60 then return 0 end
  return amount * 3600 / seconds
end

function ns.ItemIDFromLink(link)
  if type(link) ~= "string" then return nil end
  return tonumber(link:match("item:(%d+)"))
end

-- Calendar keys. Weeks start on Monday.
function ns.DayKey(t) return date("%Y-%m-%d", t or time()) end
function ns.MonthKey(t) return date("%Y-%m", t or time()) end
function ns.WeekDayKeys(t)
  t = t or time()
  local d = date("*t", t)
  local sinceMonday = (d.wday + 5) % 7
  local noon = time({ year = d.year, month = d.month, day = d.day, hour = 12 })
  local keys = {}
  for i = 0, 6 do keys[#keys + 1] = date("%Y-%m-%d", noon + (i - sinceMonday) * 86400) end
  return keys
end
