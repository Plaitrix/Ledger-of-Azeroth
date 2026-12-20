Ambiguate = function(n) return n end
-- Minimal WoW API stubs to smoke-test AIO Tracker outside the game.
local root = arg[1]
local frames, events = {}, {}
local function noop() end
local Frame = {}
Frame.__index = function(t, k)
  if Frame[k] then return Frame[k] end
  return noop
end
function Frame:RegisterEvent(e) events[e] = events[e] or {} table.insert(events[e], self) end
function Frame:SetScript(n, f) local s = rawget(self, "scripts") or {} rawset(self, "scripts", s) s[n] = f end
function Frame:SetColorTexture() end
function Frame:CreateTexture() return setmetatable({}, Frame) end
function Frame:CreateFontString() return setmetatable({}, Frame) end
NLINES = 0 function Frame:CreateLine() NLINES = NLINES + 1 return setmetatable({}, Frame) end
function Frame:IsShown() return rawget(self, "shown") end
function Frame:Show() self.shown = true local s = rawget(self, "scripts") if s and s.OnShow then s.OnShow(self) end end
function Frame:Hide() self.shown = false end
function Frame:SetShown(v) if v then self:Show() else self:Hide() end end
function Frame:GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function Frame:SetTextColor(r, g, b, a) rawset(self, "tc", { r, g, b, a }) end
function Frame:GetTextColor() local c = rawget(self, "tc") if c then return c[1], c[2], c[3], c[4] end end
function CreateFrame() local f = setmetatable({}, Frame) table.insert(frames, f) return f end
UIParent = CreateFrame() GameTooltip = CreateFrame()
UISpecialFrames = {} tinsert = table.insert wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
function strsplit(sep, s) local out = {} for p in (s .. sep):gmatch("(.-)%" .. sep) do out[#out + 1] = p end return unpack(out) end
function GetBuildInfo() return "1.60.1", "71346", "", 16001 end
BreakUpLargeNumbers = tostring
seterrorhandler = function() end
geterrorhandler = function() return function(e) io.stderr:write("ERROR: " .. tostring(e) .. "\n" .. debug.traceback() .. "\n") os.exit(1) end end
hooksecurefunc = function(a, b, c)
  if type(a) == "table" then local o = a[b] a[b] = function(...) local r = o(...) c(...) return r end
  else local o = _G[a] _G[a] = function(...) local r = o(...) b(...) return r end end
end
function TakeInboxMoney() end function TakeInboxItem() end
function GetInboxInvoiceInfo() return "seller", "Copper Ore", "Bob", 50000, 50000, 500, 2500, 0, 0, 20 end
function GetInboxHeaderInfo() return nil, nil, "Auction House", "Auction successful: Copper Ore", 48000 end
C_Container = { UseContainerItem = function() end, GetContainerItemInfo = function() return { hyperlink = "|Hitem:2771::|h", stackCount = 5 } end }
local t0 = 1000
function GetTime() return t0 end
date = os.date time = os.time
-- Timers run at once, but deep chains are queued (in the game they are
-- async; here every guarded call adds a C stack level).
local tDepth, tQueue = 0, {}
local function runAfter(_, f)
  if tDepth > 20 then tQueue[#tQueue + 1] = f return end
  tDepth = tDepth + 1 f() tDepth = tDepth - 1
  if tDepth == 0 then
    while #tQueue > 0 do local g = table.remove(tQueue, 1) tDepth = 1 g() tDepth = 0 end
  end
end
C_Timer = { After = runAfter, NewTicker = function(_, f) TICK = TICK or {} table.insert(TICK, f) end }
local money = 10000
function GetMoney() return money end
function UnitXP() return 100 end function UnitXPMax() return 1000 end function UnitLevel() return 10 end
function UnitName() return "Juns" end function GetRealmName() return "Test" end
function UnitGUID() return "Creature-0-1-0-1-1234-abc" end function UnitIsPlayer() return false end
function UnitCreatureType() return "Beast" end
C_Map = { GetBestMapForUnit = function() return 1429 end,
  GetPlayerMapPosition = function() return { GetXY = function() return 0.5, 0.4 end } end,
  GetMapInfo = function() return { name = "Elwynn Forest" } end }
function GetInstanceInfo() return "Elwynn Forest", "none", 0, "", 0, 0, false, 0 end
C_Spell = { GetSpellName = function(id) if id == 8613 then return "Skinning" end if id == 2575 then return "Mining" end end }
C_Item = { GetItemInfo = function(link) return "Thing", link, 2, 1, 1, "", "", 20, "", 134400, 150, 0, 0, 2 end }
function GetNumLootItems() return 2 end
function GetLootSlotType() return 1 end
function GetLootSlotLink(i) return "|cffffffff|Hitem:" .. (2770 + i) .. "::|h[Ore]|h|r" end
function GetLootSlotInfo() return 0, "Ore", 3 end
LOOTGUID = "Creature-0-1-0-1-1234-abc"
function GetLootSourceInfo() return LOOTGUID, 1 end
function IsInInstance() return false end
function IsFishingLoot() return false end
TSM_API = { ToItemString = function(l) return "i:" .. l:match("item:(%d+)") end, GetCustomPriceValue = function() return 2500 end }
SlashCmdList = {}
Mixin = function(o, m) for k, v in pairs(m or {}) do o[k] = v end return o end
BackdropTemplateMixin = {}
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
Settings = { RegisterCanvasLayoutCategory = function() return { GetID = function() return 1 end } end, RegisterAddOnCategory = function() end }
function Frame:GetWidth() return rawget(self, "w") or 100 end
function Frame:SetSize(w, h) rawset(self, "w", w) end
function Frame:SetWidth(w) rawset(self, "w", w) end
function Frame:GetStringHeight() return 14 end
function Frame:CreateMaskTexture() return setmetatable({}, Frame) end
C_AuctionHouse = { PostItem = function() end, PlaceBid = function() end }
C_SkillInfo = { GetSkillLineInfoByID = function(id) return { rank = (id == 186) and 50 or 0 } end }
function GetCVar() return "1" end function GetPlayerFacing() return 1.0 end
Minimap = CreateFrame() Minimap.IsVisible = function() return true end Minimap.GetWidth = function() return 140 end Minimap.GetFrameLevel = function() return 1 end
C_Minimap = { GetViewRadius = function() return 200 end }
C_Map.GetMapWorldSize = function() return 4000, 2700 end
WorldMapFrame = CreateFrame() WorldMapFrame.IsShown = function() return true end
WorldMapFrame.GetCanvas = function() local c = CreateFrame() c.GetSize = function() return 1000, 700 end c.GetEffectiveScale = function() return 1 end c.GetFrameLevel = function() return 1 end return c end
WorldMapFrame.GetMapID = function() return 1429 end
WorldMapFrame.HookScript = function() end
UIParent.GetEffectiveScale = function() return 1 end
GameTooltip_Hide = function() end

C_TradeSkillUI = { 
  GetRecipeInfo = function(id) return { learned = true, name = id == 2657 and "Smelt Copper" or "Thing" } end,
  GetBaseProfessionInfo = function() return { professionName = "Mining" } end,
  GetRecipeSchematic = function(id) return { outputItemID = id == 2657 and 2840 or 2841, quantityMin = 1, quantityMax = 1,
    reagentSlotSchematics = { { reagents = { { itemID = 2770 } }, quantityRequired = id == 2657 and 1 or 2, reagentType = 1 } } } end }
Enum = { CraftingReagentType = { Basic = 1 }, TooltipDataType = { Item = 0 } }
TooltipDataProcessor = { AddTooltipPostCall = function(_, f) TTF = f end }
C_Spell.GetSpellInfo = function() return { castTime = 3000 } end
C_Item.GetItemCount = function() return 20 end
GetStatisticsCategoryList = function() return { 130, 140 } end
GetCategoryInfo = function(id) if id == 130 then return "Statistics", -1 end if id == 140 then return "Wealth", 141 end return "Character", 130 end
GetCategoryNumAchievements = function(c) return 2 end
GetAchievementInfo = function(c, i) return c * 10 + i, "Stat " .. c .. "-" .. i end
GetStatistic = function(id) if id == 1402 then return "--" end return "123" end
C_PvP = { IsArena = function() return false end, GetScoreInfoByPlayerGuid = function() return { killingBlows = 3, honorableKills = 10, deaths = 2, honorGained = 120, faction = 1 } end, GetActiveMatchDuration = function() return 900 end }
GetRealZoneText = function() return "Warsong Gulch" end
STATV = "5"
GetStatistic = function(id) if id == 1402 then return "--" end return STATV end
UnitClass = function() return "Warrior", "WARRIOR" end
StaticPopupDialogs = {} StaticPopup_Show = function(_, _, _, fn) fn() end
ReloadUI = function() print("reload") end YES = "Yes" NO = "No"
GetLocale = function() return "enUS" end
C_Container.GetContainerNumSlots = function(b) return 2 end
UnitName = function() return "Juns" end
-- Card views (1.5.0): coin money, Stats and Wealth as cards, What's New cards.
InCombatLockdown = function() return false end
STATISTICS = "Statistics"
local CATS = {
  [130] = { "Character", -1 }, [140] = { "Wealth", 130 },
  [122] = { "Deaths", -1 }, [150] = { "World", 122 },
  [21] = { "Player vs. Player", -1 }, [151] = { "World", 21 },
}
GetStatisticsCategoryList = function() return { 130, 140, 122, 150, 21, 151 } end
GetCategoryInfo = function(id) local c = CATS[id] if c then return c[1], c[2] end return "?", -1 end
RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
CLASS_ICON_TCOORDS = { WARRIOR = { 0, 0.25, 0, 0.25 } }
LedgerOfAzerothDB = { settings = { welcomeShown = true, newsSeen = "1.4.0" } }
local ns = {}
local toc = io.open(root .. "/LedgerOfAzeroth.toc"):read("*a")
for line in toc:gmatch("[^\n]+") do
  if line:match("%.lua$") and not line:match("^Libs") then
    local chunk = assert(loadfile(root .. "/" .. line:gsub("\\", "/")))
    chunk("LedgerOfAzeroth", ns)
  end
end
local function fire(e, ...) for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end end
local errs = {}
ns.LogError = function(err, where) errs[#errs + 1] = tostring(where) .. ": " .. tostring(err) print("LOGERR", where, err) end
fire("ADDON_LOADED", "LedgerOfAzeroth")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")


local T, UI, W, C = ns.Theme, ns.UI, ns.UI.W, ns.UI.C
-- 1. Theme: text painted with a shared theme color follows a live theme change.
T.Use("book", true)
local holder = CreateFrame("Frame", nil, UIParent)
local fs = W.Text(holder, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3])
local br = fs:GetTextColor()
T.Use("booknight", true)
local r, g, b = fs:GetTextColor()
local want = T.C("text")
assert(math.abs(r - want[1]) < 0.01 and math.abs(g - want[2]) < 0.01, "text follows theme: " .. r .. "," .. g .. " want " .. want[1] .. "," .. want[2])
assert(math.abs(r - br) > 0.2, "changed from book")
print("theme follow ok")

-- 2. Time machine
local real = time()
ns.Sandbox.TimeTravel("+1d")
assert(ns.Sandbox.active and ns.Sandbox.active.kind == "time")
assert(math.abs(ns.Time() - real - 86400) < 5, "shifted a day")
assert(ns.DayKey() == os.date("%Y-%m-%d", real + 86400))
ns.Ledger.Record(50000, "loot")
assert(ns.char.days[os.date("%Y-%m-%d", real + 86400)], "recorded on the pretend day")
ns.Sandbox.TimeTravel("off")
assert(not ns.Sandbox.active and ns.timeShift == 0)
assert(not ns.char.days[os.date("%Y-%m-%d", real + 86400)], "pretend day gone after leaving")
print("time machine ok")

-- 3. Demo data, and real data back
local salesBefore = #ns.db.sales
local charBefore = ns.char
local ok, text, problems = ns.Demo.Fill(60)
assert(ok, tostring(text))
print(text)
assert(problems == 0, "demo problems")
assert(#ns.db.sales > 20, "demo sales " .. #ns.db.sales)
assert(#ns.db.auctions > 5 and #ns.db.sessions > 20 and #ns.db.runs > 3, "demo lists")
local nd = 0 for _ in pairs(ns.char.days) do nd = nd + 1 end
assert(nd > 30, "demo days " .. nd)
assert(ns.db.chars["Demo Banker-Demo"])
assert(next(ns.db.farms), "demo farms")
-- every tab draws with demo data
for _, tab in ipairs(ns.MainWindow.TabNames()) do ns.MainWindow.Show(tab) end
ns.Sandbox.Leave()
assert(#ns.db.sales == salesBefore, "sales back " .. #ns.db.sales .. " vs " .. salesBefore)
assert(not ns.db.chars["Demo Banker-Demo"])
assert(ns.char == charBefore, "same char table")
print("demo ok")

-- 4. Fresh install
ns.db.goals[#ns.db.goals + 1] = { id = 99, target = 10000, scope = "account", created = 1 }
assert(ns.Sandbox.Fresh())
assert(#ns.db.goals == 0 and ns.db.settings.welcomeShown == false)
for _, tab in ipairs(ns.MainWindow.TabNames()) do ns.MainWindow.Show(tab) end
ns.Sandbox.Leave()
assert(#ns.db.goals == 1 and ns.db.settings.welcomeShown == true)
print("fresh ok")

-- 5. Logout while in a sandbox writes the real data
ns.Demo.Fill(10)
fire("PLAYER_LOGOUT")
assert(not ns.Sandbox.active and #ns.db.sales == salesBefore, "logout restores")
print("logout ok")

-- 6. Doctor
table.insert(ns.db.sales, { t = 1, kind = "auction", qty = 0, gross = 5, net = 5 })
ns.db.auctions[#ns.db.auctions + 1] = { aid = 7, name = "X", qty = 1, unit = 1, t = 1, net = 0 }
ns.db.auctions[#ns.db.auctions + 1] = { aid = 7, name = "X", qty = 1, unit = 1, t = 1, net = 95 }
ns.db.crafting[1] = { output = 1, reagents = { {} }, profession = "" }
local txt, n = ns.Doctor.Run(false)
print(txt)
assert(n >= 3, "doctor finds " .. n)
local txt2, n2 = ns.Doctor.Run(true)
local txt3, n3 = ns.Doctor.Run(false)
print(txt3)
local aids = 0 for _, a in ipairs(ns.db.auctions) do if a.aid == 7 then aids = aids + 1 assert(a.net == 95) end end
assert(aids == 1, "dedup")
print("doctor ok")

-- 6b. Two equal sale mails taken together are two sales (Green Silk Pack)
do
  local before = #ns.db.sales
  local oi, oh = GetInboxInvoiceInfo, GetInboxHeaderInfo
  GetInboxInvoiceInfo = function() return "seller", "Green Silk Pack", "Bob", 5842, 5842, 600, 292, 0, 0, 1 end
  local dl = { 29.99, 29.9897 }
  local which = 1
  GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction successful: Green Silk Pack", 6150, 0, dl[which] end
  TakeInboxMoney(1) TakeInboxMoney(1) -- same mail twice: one sale
  assert(#ns.db.sales == before + 1, "same mail once")
  which = 2 TakeInboxMoney(1) -- the twin mail, sent 26 s apart, now at index 1
  assert(#ns.db.sales == before + 2, "twin mail counted")
  GetInboxInvoiceInfo, GetInboxHeaderInfo = oi, oh
  -- Doctor brings back a sale lost before the fix.
  table.remove(ns.db.sales, 1)
  local now = time()
  ns.db.auctions[#ns.db.auctions + 1] = { aid = 11, char = ns.charKey, name = "Green Silk Pack", qty = 1, unit = 5842, t = now - 9000,
    status = "sold", left = 0, sold = 1, pend = 1, pendNet = 5550, net = 0, soldAt = now - 8000 }
  ns.db.sales[1].t = now
  local _, found = ns.Doctor.Run(false)
  local t1 = ns.Doctor.Run(true)
  assert(t1:find("sale added back"), t1)
  local a = ns.db.auctions[#ns.db.auctions]
  assert(not a.pend and a.net > 0, "pending gold settled " .. tostring(a.pend) .. " " .. tostring(a.net))
  assert(not ns.Doctor.Run(false):find("sale mail was counted"), "fixed once")
  print("twin sale ok")
end

-- 7. Where, events, describe
ns.Dev.Where("test note")
assert(#ns.db.devPlaces == 1 and ns.db.devPlaces[1]:find("Elwynn"))
print("A") local okE, errE = pcall(ns.Dev.Events, "5") print("B", okE, errE)
-- (the stub runs timers at once, so the watcher has already stopped)
ns.Dev.EventsStop()
assert(not ns.Dev.watch.on)
print("C") local okD, lines = pcall(ns.Dev.Describe, holder) print("D", okD, okD and #lines or lines)
assert(#lines >= 3)
print("dev ok")

-- 8. Run everything
GetCursorPosition = function() return 0, 0 end
ns.Dev.TestAll()
assert(LedgerOfAzerothReports["Ledger run everything"], "summary saved")
for _, l in ipairs(LedgerOfAzerothReports["Ledger run everything"].lines) do print("  " .. l) end

-- 9. An error in a timer or ticker is logged with where it came from.
local nErr = #errs
ns.After(0, function() error("boom in a timer") end)
assert(#errs == nErr + 1 and errs[#errs]:find("^timer: .*boom"), "timer error logged")
local tick = ns.Ticker(1, function() error("boom in a ticker") end, nil, "my ticker")
TICK[#TICK](tick)
assert(errs[#errs]:find("^my ticker: .*boom"), "ticker error logged")
print("timers ok")
print("TOOLS OK")
