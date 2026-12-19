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
function CreateFrame() local f = setmetatable({}, Frame) table.insert(frames, f) return f end
UIParent = CreateFrame() GameTooltip = CreateFrame()
UISpecialFrames = {} tinsert = table.insert wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
function strsplit(sep, s) local out = {} for p in (s .. sep):gmatch("(.-)%" .. sep) do out[#out + 1] = p end return unpack(out) end
function GetBuildInfo() return "1.60.1", "71346", "", 16001 end
BreakUpLargeNumbers = tostring
seterrorhandler = function() end
geterrorhandler = function() return function(e) print("ERROR: " .. tostring(e)) os.exit(1) end end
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
C_Timer = { After = function(_, f) f() end, NewTicker = function(_, f) TICK = TICK or {} table.insert(TICK, f) end }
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

-- Money with coin icons
local G, S, Cp = "UI%-GoldIcon", "UI%-SilverIcon", "UI%-CopperIcon"
local function coins(c, short) return (ns.FormatCoins(c, short):gsub("|TInterface\\MoneyFrame\\UI%-(%a+)Icon:0:0:2:0|t", function(k) return k:sub(1, 1):lower() end)) end
local cases = {
  { 0, "0c" }, { 5, "5c" }, { 105, "1s 5c" }, { 100, "1s" }, { 10000, "1g" }, { 12345, "1g 23s" },
  { 1000000, "100g" }, { 1234567, "123g" }, { -8912, "-89s 12c" }, { 229093, "22g 90s" }, { 29.6, "30c" },
}
for _, c in ipairs(cases) do assert(coins(c[1]) == c[2], c[1] .. " -> " .. coins(c[1]) .. ", want " .. c[2]) end
assert(coins(12345, true) == "1g" and coins(9912, true) == "99s 12c" and coins(1581, true) == "15s 81c")
local UI = ns.UI
assert(UI.SignedCoins(-8912):find("^|cff%x%x%x%x%x%x%-89") and UI.SignedCoins(29483):find("+2", 1, true) and UI.SignedCoins(-0.3):find("+0", 1, true))
local C = UI.C
assert(C.DayText("2026-12-10") == "Dec 10, 2026" and C.MonthText("2026-12") == "December 2026", C.DayText("2026-12-10"))
local cap = C.Caption("Lifetime", "Juns", { "since Dec 10" })
assert(cap:find("^LIFETIME") and cap:find("JUNS", 1, true) and cap:find("SINCE DEC 10", 1, true))
for name in pairs(C.ICONS) do assert(C.ICONS[name] < 64) end
local n = 0 for _ in pairs(C.ICONS) do n = n + 1 end assert(n == 51, n)

-- Data: two characters, a few days of ledger and net worth, stats, sales, mail.
local me = ns.charKey
local today = ns.DayKey()
local function dayKey(back) return ns.DayKey(time() - back * 86400) end
local c = ns.db.chars[me]
c.class, c.level = "WARRIOR", 46
c.days[dayKey(3)] = { inc = { vendor = 359739, mail = 211406, quest = 115725, other = 107192, trade = 100008, loot = 93190, ahsale = 76480, ahrefund = 3854 },
  exp = { other = 500000, mail = 148792, vendor = 64558, ahbuy = 41362, trainer = 33300, taxi = 28222, ahdeposit = 20144, repair = 7432, auction = 691 },
  notes = { ahcut = 4000 } }
c.days[today] = c.days[today] or { inc = {}, exp = {} }
c.days[today].inc.transfer = 50000
c.goldDays, c.worthDays = {}, {}
for back = 6, 0, -1 do c.goldDays[dayKey(back)] = 115000 + (6 - back) * 30000 c.worthDays[dayKey(back)] = c.goldDays[dayKey(back)] + 58000 end
c.gold, c.bagValue, c.bankValue, c.bankScanned = 280000, 140000, 0, time()
c.bagTop = { { link = "|cffa335ee|Hitem:2771::|h[Umbral Crystal]|h|r", qty = 3, value = 49600 }, { link = "|cffffffff|Hitem:2770::|h[Copper Ore]|h|r", qty = 20, value = 2000 } }
c.wowStats = nil
ns.Stats.Import()
assert(ns.char.wowStats and #ns.char.wowStats.groups > 0)
ns.db.chars["Juns Bank-Forever"] = { days = {}, gold = 20000, bagValue = 1581, bankValue = 0, class = "MAGE", level = 5,
  goldDays = { [dayKey(2)] = 20000 }, mail = { count = 2, gold = 15000, expires = time() + 12 * 86400 }, mailIncoming = { n = 1, first = time() - 86400 } }
table.insert(ns.db.sales, { kind = "auction", char = me, gross = 49600, name = "Umbral Crystal", link = "|cffa335ee|Hitem:2771::|h[Umbral Crystal]|h|r", qty = 1, t = time() })

-- Stats as cards
local MW = ns.MainWindow
MW.Show("Stats")
local V = MW.views.Stats
assert(V.frame, "stats view built")
for _, w in ipairs({ 520, 626, 726, 1000, 1300 }) do
  for _, all in ipairs({ false, true }) do
    for _, per in ipairs({ "all", "year", "month" }) do
      ns.db.settings.statsAll = all or nil
      ns.db.settings.statsPeriod = per ~= "all" and per or nil
      local h = V:Render(w)
      assert(type(h) == "number" and h > 400, "stats height " .. tostring(h))
    end
  end
end
ns.db.settings.statsAll, ns.db.settings.statsPeriod = nil, nil
-- records: eight tiles, the biggest sale among them
local tiles = 0 for _, t in ipairs(V.tiles.list) do if rawget(t, "shown") then tiles = tiles + 1 end end
assert(tiles == 8, "tiles " .. tiles)
-- categories: one tile per group, then open one, then search
local groups = #ns.char.wowStats.groups
local shown = 0 for _, t in ipairs(V.cats.list) do if rawget(t, "shown") then shown = shown + 1 end end
assert(shown == groups, shown .. " of " .. groups)
local tile = V.cats.list[1]
rawget(tile, "scripts").OnClick(tile)
assert(MW.statsUI.open == ns.char.wowStats.groups[1].name)
assert(rawget(V.panel, "shown"), "category panel shown")
local h = V:Render(726) assert(h > 300)
MW.statsUI.open = "No such category" V:Render(726) assert(MW.statsUI.open == nil, "stale category closes")
local box = V.search
box.GetText = function() return " Stat " end
rawget(box, "scripts").OnTextChanged(box)
assert(MW.statsUI.search == "stat")
assert(rawget(V.panel, "shown"))
box.GetText = function() return "zzz" end rawget(box, "scripts").OnTextChanged(box) V:Render(626)
box.GetText = function() return "" end rawget(box, "scripts").OnTextChanged(box) assert(MW.statsUI.search == "")
-- scope / period switches call back into the window
rawget(V.scope.buttons[2], "scripts").OnClick(V.scope.buttons[2]) assert(ns.db.settings.statsAll == true)
rawget(V.period.buttons[3], "scripts").OnClick(V.period.buttons[3]) assert(ns.db.settings.statsPeriod == "month")
rawget(V.period.buttons[1], "scripts").OnClick(V.period.buttons[1]) assert(ns.db.settings.statsPeriod == nil)
-- no statistics on this client
local saved = GetStatistic GetStatistic = nil V:Render(726) GetStatistic = saved
ns.char.wowStats = nil V:Render(726) ns.Stats.Import()

-- Wealth as cards
MW.Show("Wealth")
local WV = MW.views.Wealth
assert(WV.frame and not rawget(V.frame, "shown"), "only the open tab's cards show")
for _, w in ipairs({ 520, 626, 726, 1000, 1300 }) do
  for _, days in ipairs({ 7, 30, 90 }) do
    ns.db.settings.wealthDays = days
    local wh = WV:Render(w)
    assert(type(wh) == "number" and wh > 300, "wealth height " .. tostring(wh))
  end
end
ns.db.settings.wealthDays = nil
-- chart: bars from the first known day (7 days), today labelled
local bars = 0 for _, b in ipairs(WV.chart.bars.list) do if rawget(b, "shown") then bars = bars + 1 end end
assert(bars == 7, "bars " .. bars)
-- character cards: two, and one opens to its items
local cards = 0 for _, cc in ipairs(WV.chars.list) do if rawget(cc, "shown") then cards = cards + 1 end end
assert(cards == 2, "char cards " .. cards)
local card = WV.chars.list[1]
rawget(card, "scripts").OnClick(card)
assert(MW.wealthOpen[card.key])
local open1 = WV:Render(726) local open2 = WV:Render(560)
rawget(card, "scripts").OnClick(card) assert(not MW.wealthOpen[card.key])
-- mail card shows for the bank alt
assert(rawget(WV.mail, "shown"), "mail card")
-- empty history
local cg = c.goldDays c.goldDays = {} ns.db.chars["Juns Bank-Forever"].goldDays = {} c.worthDays = {}
WV:Render(726)
c.goldDays = cg
-- the range switch
rawget(WV.chart.range.buttons[1], "scripts").OnClick(WV.chart.range.buttons[1]) assert(ns.db.settings.wealthDays == 7)
rawget(WV.chart.range.buttons[2], "scripts").OnClick(WV.chart.range.buttons[2]) assert(ns.db.settings.wealthDays == nil)
-- back to a row tab hides the cards
MW.Show("Session")
assert(not rawget(WV.frame, "shown"))
-- resize while a card tab is open
MW.Show("Stats")
local winF for _, f in ipairs(frames) do if rawget(f, "scripts") and rawget(f, "scripts").OnSizeChanged then winF = f end end
rawset(winF, "w", 1200) winF.scripts.OnSizeChanged(winF)

-- Profit as cards: chart per day / week / month, click a bar
c.days[dayKey(3)] = { inc = { vendor = 50000, loot = 12000 }, exp = { repair = 3000, transfer = 9999 }, notes = { ahcut = 500 } }
c.days[dayKey(1)] = { inc = { ahsale = 20000 }, exp = { ahbuy = 40000 } }
MW.Show("Profit")
local PV = MW.views.Profit
assert(PV.frame and rawget(PV.frame, "shown"), "profit view")
for _, w in ipairs({ 520, 626, 726, 1000, 1300 }) do
  for _, u in ipairs({ "day", "week", "month" }) do
    for _, all in ipairs({ false, true }) do
      ns.db.settings.profitUnit = u ~= "day" and u or nil
      ns.db.settings.profitAll = all or nil
      local ph = PV:Render(w)
      assert(type(ph) == "number" and ph > 300, "profit height " .. tostring(ph))
    end
  end
end
ns.db.settings.profitUnit, ns.db.settings.profitAll = nil, nil
PV:Render(726)
local nb = 0 for _, b in ipairs(PV.chart.cols.list) do if rawget(b, "shown") then nb = nb + 1 end end
assert(nb == 14, "profit bars " .. nb)
local s14 = ns.Ledger.Series("day", 14)
assert(s14[14].key == ns.DayKey() and s14[11].income == 62000 and s14[11].expense == 3000, "series skips transfers")
local bar = PV.chart.cols.list[11]
rawget(bar, "scripts").OnEnter(bar)
rawget(bar, "scripts").OnClick(bar)
assert(MW.profitUI.sel == s14[11].key)
PV:Render(726)
local tf = ns.Ledger.TotalsFor({ s14[11].key })
assert(tf.income == 62000 and tf.notes.ahcut == 500 and tf.notes.transferOut == 9999)
rawget(PV.chart.unit.buttons[2], "scripts").OnClick(PV.chart.unit.buttons[2])
assert(ns.db.settings.profitUnit == "week" and MW.profitUI.sel == nil)
rawget(PV.chart.unit.buttons[1], "scripts").OnClick(PV.chart.unit.buttons[1])
assert(#ns.Ledger.Series("month", 12) == 12 and #ns.Ledger.Series("week", 12) == 12)
-- empty account: no bars, a message
local saveDays = c.days c.days = {} ns.db.chars["Juns Bank-Forever"].days = {}
PV:Render(726) c.days = saveDays

-- Session and Loot as cards
local Ss = ns.Session
Ss.items = { [2771] = { link = "|cffa335ee|Hitem:2771::|h[Umbral Crystal]|h|r", qty = 3 }, [2770] = { link = "|cffffffff|Hitem:2770::|h[Copper Ore]|h|r", qty = 20 } }
Ss.lootLog = { { t = time(), link = "|cffffffff|Hitem:2770::|h[Copper Ore]|h|r", qty = 2, src = "Copper Vein", zone = "Elwynn Forest" } }
Ss.xp, Ss.levelsGained = 1200, 1
table.insert(ns.db.sessions, 1, { t = time() - 7200, char = ns.ViewKey(), duration = 1800, zone = "Westfall", coin = 5000, value = 9000, gph = 28000,
  top = { { link = "|cffa335ee|Hitem:2771::|h[Umbral Crystal]|h|r", qty = 1, v = 9000 } } })
MW.Show("Session")
local SV = MW.views.Session
for _, w in ipairs({ 520, 626, 726, 1000 }) do
  local sh = SV:Render(w) assert(sh > 300, "session height " .. sh)
end
assert(rawget(SV.past.rows.list[1], "shown"), "past session row")
assert(rawget(SV.xp, "shown"), "xp card")
local row1 = SV.top.rows.list[1]
rawget(row1, "scripts").OnEnter(row1) rawget(row1, "scripts").OnLeave(row1) rawget(row1, "scripts").OnClick(row1, "LeftButton")
Ss.paused = GetTime() SV:Render(726) Ss.paused = nil
MW.Show("Loot")
local LV = MW.views.Loot
assert(LV:Render(726) > 100 and rawget(LV.all.rows.list[2], "shown"), "loot rows")
Ss.items, Ss.lootLog = {}, {} LV:Render(726) SV:Render(726)

-- Goals and Flips as cards
MW.Show("Goals")
local GV = MW.views.Goals
assert(GV:Render(726) > 40, "empty goals")
local g1 = ns.Goals.Add(5000, "account", 30, "Epic mount")
local g2 = ns.Goals.Add(1, ns.charKey)
for _, w in ipairs({ 520, 726, 1000 }) do assert(GV:Render(w) > 200, "goal cards") end
local gc = GV.cards.list[1]
rawget(gc.rmBtn, "scripts").OnClick(gc.rmBtn)
assert(#ns.db.goals == 1, "removed from card")
GV:Render(726)
ns.Goals.Remove(g2.id or g2) GV:Render(726)
MW.Show("Flips")
local FV = MW.views.Flips
assert(FV:Render(726) > 200)
ns.Flips.Bought("Held Item", 2, 40000)
FV:Render(726)
local orow = FV.open.rows.list[1]
rawget(orow, "scripts").OnClick(orow, "LeftButton")
assert(#ns.Flips.Open() == 0, "forget from row")
FV:Render(520)

-- Farms, Runs and Gathering as cards
ns.db.farms["Westfall"] = { time = 1800, coin = 10000, value = 50000, visits = 2, byChar = { [ns.ViewKey()] = { time = 1800, coin = 10000, value = 50000, visits = 2 } } }
ns.db.farms["Duskwood"] = { time = 120, coin = 100, value = 500, visits = 1 }
ns.db.farmSessions = { { t = time() - 3600, char = ns.ViewKey(), duration = 1800, zone = "Westfall", coin = 10000, value = 50000, gph = 120000, gathers = 12 } }
MW.Show("Farms")
local FmV = MW.views.Farms
for _, w in ipairs({ 520, 726, 1000 }) do assert(FmV:Render(w) > 200, "farms") end
ns.Segments.StartFarm() FmV:Render(726) ns.Segments.StopFarm() FmV:Render(726)
local link1 = "|cffa335ee|Hitem:2771::|h[Umbral Crystal]|h|r"
ns.db.runs = { { char = ns.ViewKey(), instance = "The Deadmines", difficulty = "Normal", type = "party", startTime = time() - 7200, duration = 1500,
  coin = 3000, value = 9000, xp = 4000, bosses = { "Rhahk'Zor" }, bossLoot = { ["Rhahk'Zor"] = { at = 300, items = { [2771] = { link = link1, qty = 1 } } } },
  items = { [2771] = { link = link1, qty = 2 } } } }
MW.Show("Runs")
local RnV = MW.views.Runs
assert(RnV:Render(726) > 200)
local hr = RnV.hist.rows.list[1]
rawget(hr, "scripts").OnClick(hr, "LeftButton")
assert(MW.runsUI.key, "run picked")
for _, w in ipairs({ 520, 726, 1000 }) do assert(RnV:Render(w) > 300, "run detail") end
rawget(hr, "scripts").OnClick(hr, "LeftButton") assert(MW.runsUI.key == nil)
ns.db.runs = {} RnV:Render(726)
ns.db.nodeYield = { ["Copper Vein"] = { kind = "Mining", n = 4, items = { [2770] = 9 } } }
ns.db.skinning = { ["Elwynn Forest"] = { Beast = { Wolf = { count = 3, items = { [2318] = { link = "|cffffffff|Hitem:2318::|h[Light Leather]|h|r", qty = 4 } } } } } }
MW.Show("Gathering")
local GaV = MW.views.Gathering
for _, w in ipairs({ 520, 726 }) do assert(GaV:Render(w) > 150, "gathering") end

-- Combat as cards
ns.db.pvp = ns.db.pvp or {}
table.insert(ns.db.pvp, 1, { char = ns.ViewKey(), t = time(), map = "Warsong Gulch", won = true, kb = 4, hk = 12, duration = 900, honor = 300 })
MW.Show("Combat")
local CbV = MW.views.Combat
for _, w in ipairs({ 520, 726, 1000 }) do
  for _, p in ipairs({ "day", "week", "month", "all" }) do
    ns.db.settings.combatPeriod = p ~= "all" and p or nil
    assert(CbV:Render(w) > 150, "combat")
  end
end
rawget(CbV.period.buttons[1], "scripts").OnClick(CbV.period.buttons[1]) assert(ns.db.settings.combatPeriod == "day")
ns.db.settings.combatPeriod = nil
-- sidebar groups: every tab once
MW.Show("Session") MW.Show("Combat")

-- What's New: one card per version, on the page and in the popup
local N = ns.News
for _, e in ipairs(N.LIST) do
  assert(type(e[1]) == "string" and type(e[2]) == "string" and type(e[3]) == "table", "entry shape " .. tostring(e[1]))
  for _, note in ipairs(e[3]) do
    assert(type(note) == "string" or (C.ICONS[note[1]] and note[2] ~= "" and note[3] ~= ""), "note in " .. e[1])
  end
end
local card = N.NewCard(UIParent)
for _, e in ipairs(N.LIST) do
  local ch = card:Fill(e, 712)
  assert(ch > 60, e[1] .. " card height " .. ch)
end
N.Show("1.0.0") N.Show(nil)
ns.Options.Open("news")
ns.VERSION = "1.5.0"
N.Show("1.4.0")
assert(#errs == 0, table.concat(errs, "\n"))
print("CARDS OK")
