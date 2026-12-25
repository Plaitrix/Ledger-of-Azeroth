Ambiguate = function(n) return n end
-- Minimal WoW API stubs to smoke-test AIO Tracker outside the game.
local root = arg[1]
local UIK = dofile(root .. "/tests/lib/ui.lua")(root)
local Frame, events = UIK.Frame, UIK.events
local function noop() end
GameTooltip = CreateFrame("GameTooltip", "GameTooltip")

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
debugprofilestop = function() return os.clock() * 1000 end
UnitIsDead = function() return true end
C_QuestLog = { GetTitleForQuestID = function(id) return "Quest " .. id end, IsQuestFlaggedCompleted = function() return false end }
GetAddOnMemoryUsage = function() return 1234 end UpdateAddOnMemoryUsage = function() end
C_ChatInfo = { RegisterAddonMessagePrefix = function() return 0 end, SendAddonMessage = function() SENT = (SENT or 0) + 1 end }
local ns = {}
local toc = io.open(root .. "/LedgerOfAzeroth.toc"):read("*a")
for line in toc:gmatch("[^\r\n]+") do
  if line:match("%.lua$") and not line:match("^Libs") then
    local chunk = assert(loadfile(root .. "/" .. line:gsub("\\", "/")))
    chunk("LedgerOfAzeroth", ns)
  end
end
local function fire(e, ...) for _, f in ipairs(events[e] or {}) do local s = rawget(f, "_scripts") if s.OnEvent then s.OnEvent(f, e, ...) end end end
ns.LogError = function(err, where) print("LOGERR", where, err, debug.traceback()) os.exit(1) end
fire("ADDON_LOADED", "LedgerOfAzeroth")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
-- Some data on every tab: the demo fills them (on a copy of the data).
ns.Demo.Fill(60)
-- 1.5.0 comfort features: short numbers, ignore list, undo, item menu,
-- column sort, one period, quiet mode, login summary, data feed, bag
-- tooltip lines and window snapping.
local S = ns.db.settings
local C = ns.UI.C

-- Short numbers
assert(ns.FormatMoney(124312205):find("12,431g") or ns.FormatMoney(124312205):find("12431g"), ns.FormatMoney(124312205))
S.shortNumbers = true
assert(ns.FormatMoney(124312205):find("12.4kg"), ns.FormatMoney(124312205))
assert(ns.FormatCoins(12500000000):find("1.25m"), ns.FormatCoins(12500000000))
assert(ns.FormatMoney(1234567):find("123g") and not ns.FormatMoney(1234567):find("s|r"), ns.FormatMoney(1234567))
S.shortNumbers = false

-- Ignore list: worth nothing in loot value
local link = "|cffffffff|Hitem:2771::|h[Ore]|h|r"
assert((ns.Prices.Value(link, 3)) > 0, "ore has a value")
ns.SetIgnored(2771, true)
assert(ns.IsIgnored(2771) and (ns.Prices.Value(link, 3)) == 0, "ignored item is worth nothing")
ns.SetIgnored(2771, false)
assert(not ns.IsIgnored(2771) and (ns.Prices.Value(link, 3)) > 0, "ignore taken off")

-- Undo: a goal, a whole part of the data, a wish
ns.db.goals[#ns.db.goals + 1] = { id = 77, target = 1000000, scope = "account", created = os.time() }
local goalsRef, n0 = ns.db.goals, #ns.db.goals
ns.Goals.Remove(77)
assert(#ns.db.goals == n0 - 1, "goal removed")
assert(ns.Undo.Has(), "undo kept")
assert(ns.Undo.Undo(), "undo ran")
assert(ns.db.goals == goalsRef and #ns.db.goals == n0 and ns.db.goals[n0].id == 77, "goal back in the same table")
ns.db.sales[#ns.db.sales + 1] = { t = os.time(), kind = "vendor", name = "Ore", qty = 2, gross = 100, net = 100, char = ns.charKey }
local salesRef, s0 = ns.db.sales, #ns.db.sales
_G.StaticPopup_Show = function(_, _, _, fn) fn() end
ns.Data.Reset("sales")
assert(#ns.db.sales < s0, "sales cleared")
ns.Undo.Undo()
assert(ns.db.sales == salesRef and #ns.db.sales == s0, "sales back")
assert(not ns.Undo.Has(), "undo used up")
ns.WishList.Add(2771, "bis")
ns.WishList.Remove(2771)
assert(not ns.WishList.Get(2771))
ns.Undo.Undo()
assert(ns.WishList.Get(2771), "wish back")

-- Item menu: entries and their actions
local items = ns.Menu.ItemItems(link)
local byText = {}
for _, it in ipairs(items) do if it.text then byText[it.text] = it end end
assert(byText["Link in chat"] and byText["Watch on the HUD bar"] and byText["On my wish list"] and byText["Keep out of the sell list"] and byText["Ignore in loot value"], "item menu entries")
assert(byText["On my wish list"].checked == true, "wish checked")
byText["Ignore in loot value"].fn()
assert(ns.IsIgnored(2771), "menu ignores")
ns.Menu.Open(UIParent, items)
assert(ns.Menu.IsOpen(), "menu open")
ns.Menu.Close()
ns.SetIgnored(2771, false)
local quick = ns.Comfort.QuickItems()
assert(#quick > 8, "quick menu")
ns.Menu.Open(UIParent, quick) ns.Menu.Close()

-- Column sort
assert(C.SortValue("|cffffd70012,431g|r |cffc7c7cf22s|r") == 124312200)
assert(C.SortValue("45%") == 45 and C.SortValue("Honored") == "honored" and C.SortValue("3 sold") == 3)
local list = C.List(UIParent)
local rows = { { name = "a", vals = { "5g" } }, { name = "b", vals = { "50g" } }, { name = "c", vals = { "1g 50s" } } }
list:Set(400, { caption = "Test list", cols = { { "Value", 80 } }, rows = rows })
local hb = list.hbtns(1)
hb:GetScript("OnClick")(hb)
assert(S.listSort["Test list"][1] == 1 and S.listSort["Test list"][2] == true, "sorted biggest first")
list:Set(400, { caption = "Test list", cols = { { "Value", 80 } }, rows = rows })
assert(list.rows(1).d.name == "b" and list.rows(3).d.name == "c", "biggest first: " .. list.rows(1).d.name)
hb:GetScript("OnClick")(hb)
list:Set(400, { caption = "Test list", cols = { { "Value", 80 } }, rows = rows })
assert(list.rows(1).d.name == "c", "smallest first")
hb:GetScript("OnClick")(hb)
assert(S.listSort["Test list"] == nil, "back to own order")

-- One period for every tab
S.period = nil
assert(C.Period({ "day", "week", "month", "all" }, "all") == "all")
C.SetPeriod("week")
assert(C.Period({ "day", "week", "month", "all" }, "all") == "week")
assert(C.Period({ "month", "year", "all" }, "all") == "month", "stats: next longer")
C.SetPeriod("year")
assert(C.Period({ "month", "all" }, "month") == "all", "sales: year -> all")
S.period = nil

-- Quiet mode
assert(not ns.Quiet())
ns.Sound.QuietFor(30)
assert(ns.Quiet(), "quiet on")
local before = #(ns.db.alerts or {})
ns.Toast(nil, "Test", "quiet toast")
assert(#(ns.db.alerts or {}) >= before, "still in history")
ns.Sound.QuietFor(0)
assert(not ns.Quiet(), "quiet off")
S.quietInstances = true
_G.IsInInstance = function() return true, "party" end
assert(ns.Quiet(), "quiet in dungeons")
_G.IsInInstance = function() return false end
S.quietInstances = false

-- Login summary: yesterday's numbers
local y = ns.DayKey(ns.Time() - 86400)
ns.char.days[y] = ns.char.days[y] or {}
ns.char.days[y].inc = { loot = 2500000 }
ns.db.farmSessions[#ns.db.farmSessions + 1] = { t = ns.Time() - 86400, char = ns.charKey, duration = 3600, zone = "Loch Modan", coin = 1000000, value = 3000000 }
local line = ns.Comfort.SummaryText()
assert(line and line:find("yesterday") and line:find("Loch Modan"), tostring(line))
S.summaryDay = nil
local printed
local oldPrint = ns.Print
ns.Print = function(...) printed = table.concat({ ... }, " ") end
ns.Comfort.LoginSummary()
assert(printed and printed:find("yesterday"), "summary printed")
printed = nil
ns.Comfort.LoginSummary()
assert(not printed, "once a day")
ns.Print = oldPrint

-- Data feed through a stand-in LibDataBroker
local objs = {}
_G.LibStub = function(name) if name == "LibDataBroker-1.1" then return { NewDataObject = function(_, n, o) objs[n] = o return o end } end end
local feed = ns.Comfort.StartFeed()
assert(feed and objs["Ledger of Azeroth"] and feed.text and feed.text ~= "Ledger", "feed text")
local tipLines = {}
feed.OnTooltipShow({ AddLine = function(_, t) tipLines[#tipLines + 1] = t end, AddDoubleLine = function(_, a) tipLines[#tipLines + 1] = a end })
assert(#tipLines >= 4, "feed tooltip")

-- Bag tooltip: last sold and how many you have
ns.db.sales[#ns.db.sales + 1] = { t = os.time(), kind = "auction", name = "Thing", qty = 4, gross = 4000, cut = 200, char = ns.charKey }
ns.History.Reset()
ns.char.inv = ns.char.inv or { bags = {} }
ns.char.inv.bags[2771] = 7
local hl = ns.History.Lines(2771, link)
local seen = {}
for _, l in ipairs(hl) do seen[l[1]] = l[2] end
assert(seen["Last sold"] and seen["Last sold"]:find("at auction"), "last sold line")
assert(seen["You have"] and seen["You have"]:find("^7"), "owned line: " .. tostring(seen["You have"]))

-- Window snapping
local a = CreateFrame("Frame", nil, UIParent)
a:SetSize(200, 100)
a:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 6, 500)
ns.UI.MakeMovable(a, "testPosA")
assert(ns.UI.Snap(a), "snapped")
assert(math.abs(a:GetLeft()) < 0.5, "to the screen edge: " .. a:GetLeft())
local b = CreateFrame("Frame", nil, UIParent)
b:SetSize(200, 100)
b:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 208, 495)
ns.UI.MakeMovable(b, "testPosB")
a:Show() b:Show()
assert(ns.UI.Snap(b), "snapped to a")
assert(math.abs(b:GetLeft() - a:GetRight()) < 0.5 and math.abs(b:GetTop() - a:GetTop()) < 0.5, "next to a: " .. b:GetLeft() .. " " .. b:GetTop())
S.snapWindows = false
assert(not ns.UI.Snap(b), "snapping off")
S.snapWindows = true

-- Clean pictures: Ledger windows leave UIParent, the interface hides, all comes back.
_G.WorldFrame = _G.WorldFrame or CreateFrame("Frame", nil, nil)
ns.MainWindow.Show("Session")
local mw = ns.MainWindow.Frame()
UIParent:Show()
local sc0 = mw:GetScale() or 1
ns.AutoTest.Clean(true)
assert(mw:GetParent() == nil, "window out of UIParent")
assert(not UIParent:IsShown(), "interface hidden")
assert(ns.AutoTest.backdrop and ns.AutoTest.backdrop:IsShown(), "plain backdrop")
ns.AutoTest.Clean(false)
assert(mw:GetParent() == UIParent and UIParent:IsShown(), "back in UIParent")
assert(math.abs((mw:GetScale() or 1) - sc0) < 1e-6, "scale back")
assert(not ns.AutoTest.backdrop:IsShown(), "backdrop gone")

-- World book: vendor prices, trainer costs, mob drops, flights, rares, fishing, respawns.
local WB = ns.WorldBook
GetMerchantNumItems = function() return 2 end
C_MerchantFrame = { GetItemInfo = function(i)
  if i == 1 then return { name = "Thread", price = 10, stackCount = 1, numAvailable = -1, hasExtendedCost = false } end
  return { name = "Flux", price = 100, stackCount = 5, numAvailable = -1, hasExtendedCost = false }
end }
GetMerchantItemLink = function(i) return "|cffffffff|Hitem:" .. (i == 1 and 2320 or 3466) .. "::|h[x]|h|r" end
UnitGUID = function(u) if u == "npc" then return "Creature-0-1-0-55-4321-0001" end return "Creature-0-1-0-1-1234-abc" end
assert(WB.ScanVendor() == 2, "vendor scanned")
local vp, v = WB.VendorPrice(3466)
assert(vp == 20 and v[1] == "Juns", "unit price per item from a stack of 5: " .. tostring(vp))
GetNumTrainerServices = function() return 3 end
GetTrainerServiceInfo = function(i) return ({ "Frostbolt", "Fireball", "Herb" })[i], "Rank 2", "available" end
GetTrainerServiceCost = function(i) return ({ 1000, 2500, 50 })[i] end
GetTrainerServiceLevelReq = function(i) return ({ 12, 14, 1 })[i] end
GetTrainerServiceSkillReq = function(i) if i == 3 then return "Herbalism", 50 end end
GetTrainerServiceSkillLine = function(i) if i == 3 then return "Herbalism" end end
assert(WB.ScanTrainer() == 3)
local tc, tn = WB.TrainingCost(10, 15)
assert(tc == 3500 and tn == 2, "class training 11-15: " .. tc)
-- Drops: each item counts once per looted kill.
local cloth = "|cffffffff|Hitem:2589::|h[Linen Cloth]|h|r"
local g1, g2, g3 = "Creature-0-1-0-77-500-1", "Creature-0-1-0-77-500-2", "Creature-0-1-0-77-500-3"
ns.Loot.Record(cloth, 2, "mob", g1) ns.Loot.Record(cloth, 1, "mob", g2)
ns.Loot.Record("|cffffffff|Hitem:2592::|h[Wool]|h|r", 1, "mob", g2)
ns.Loot.Record("|cffffffff|Hitem:2592::|h[Wool]|h|r", 1, "mob", g3)
local drops, kills = WB.Drops(500)
assert(kills == 3 and #drops == 2, "kills " .. kills)
for _, d in ipairs(drops) do assert(math.abs(d[2] - 2 / 3) < 1e-6, "2 of 3 kills") end
-- Layer from a GUID.
assert(WB.LayerFromGUID("Creature-0-4170-0-31-299-000012") == "0-31")
assert(WB.LayerFromGUID("Player-123-ABC") == nil)
-- Flights: the time is measured from take-off to landing.
ns.db.flightBook = { ["A"] = { ["B"] = { c = 50 } } }
NumTaxiNodes = function() return 2 end
TaxiNodeName = function(i) return i == 1 and "A" or "B" end
TaxiNodeGetType = function(i) return i == 1 and "CURRENT" or "REACHABLE" end
TaxiNodeCost = function() return 50 end
-- (TakeTaxiNode is hooked only when it exists at load; drive the timer directly)
local F0 = GetTime()
WB.TickFlight(false, F0) -- nothing pending
-- Rares: a sighting is kept, alerts once per GUID.
local toasts = #(ns.db.alerts or {})
WB.RareSeen(9001, "Big Rare", 1429, 0.4, 0.5, "guid-rare-1")
WB.RareSeen(9001, "Big Rare", 1429, 0.4, 0.5, "guid-rare-1")
assert(#ns.db.rareBook[9001].seen == 1, "one sighting kept")
-- Respawns: no hint until there are enough samples, then the low quantile.
assert(WB.Respawn("Copper Vein") == nil)
ns.db.respawn = { ["Copper Vein"] = { 300, 320, 900, 310, 1500, 305 } }
assert(WB.Respawn("Copper Vein") == 305, "quantile " .. tostring(WB.Respawn("Copper Vein")))
local nline = WB.NodeLine({ name = "Copper Vein", seenAt = { time() - 60 } })
assert(nline and nline:find("usually back"), "node line")
assert(WB.NodeLine({ name = "Copper Vein", seenAt = { time() - 400 } }):find("Probably back"))
print("world book ok")

-- Upkeep
local Up = ns.Upkeep
assert(select(1, Up.ParseAlert("<5g")) == "below" and select(2, Up.ParseAlert("<5g")) == 50000)
assert(select(2, Up.ParseAlert(">2g 50s")) == 25000 and Up.ParseAlert(">2g 50s") == "above")
assert(Up.ParseAlert("5g") == nil, "needs a direction")
-- Auto-repair and junk are off by default.
assert(select(2, Up.Repair()) == "off" and select(2, Up.SellJunk()) == "off", "off by default")
ns.db.settings.autoRepair = true
CanMerchantRepair = function() return true end
local repaired
GetRepairAllCost = function() return repaired and 0 or 1234, true end
RepairAllItems = function() repaired = true end
assert(Up.Repair() == 1234 and repaired, "repairs when on")
C_AddOns = C_AddOns or {}
local oldLoaded = C_AddOns.IsAddOnLoaded
C_AddOns.IsAddOnLoaded = function(n) return n == "Scrap" end
ns.db.settings.sellJunk = true
assert(select(2, Up.SellJunk()) == "Scrap", "stays out of the way of a junk addon")
C_AddOns.IsAddOnLoaded = oldLoaded
ns.db.settings.autoRepair, ns.db.settings.sellJunk = nil, nil
-- New clients give (name, category, texture): the category is found by value.
GetTrainerServiceInfo = function() return "Blink", "available", 12345 end
local tsn, tsr, tsc = WB.TrainerService(1)
assert(tsn == "Blink" and tsr == nil and tsc == "available", "new return order")
GetTrainerServiceInfo = function() return "Blink", "Rank 2", "used" end
tsn, tsr, tsc = WB.TrainerService(1)
assert(tsr == "Rank 2" and tsc == "used", "old return order")
-- Collect mail: money and an item from letter 2, letter 1 is cash on delivery.
-- A thing that is still there right after taking it is not taken twice.
local box = { { money = 0, cod = 500, items = { "x" } }, { money = 700, cod = 0, items = { "a" } } }
GetInboxNumItems = function() return #box end
GetInboxHeaderInfo = function(i) local m = box[i] return nil, nil, "S", "Subj", m.money, m.cod, 30, #m.items > 0 end
GetInboxItemLink = function(i, a) return box[i].items[a] end
local takes = { money = 0, item = 0 }
TakeInboxMoney = function() takes.money = takes.money + 1 end -- slow server: money stays for now
TakeInboxItem = function(i, a) takes.item = takes.item + 1 table.remove(box[i].items, a) end
MailFrame = MailFrame or CreateFrame("Frame") MailFrame:Show()
C_Container.GetContainerNumFreeSlots = function() return 5 end
local cm = { i = 2, money = 0, items = 0 }
assert(Up.CollectStep(cm) == 0.4 and takes.money == 1)
assert(Up.CollectStep(cm) == 0.3 and takes.money == 1 and cm.money == 700, "waits, does not take or count twice")
box[2].money = 0
assert(Up.CollectStep(cm) == 0.5 and takes.item == 1)
assert(Up.CollectStep(cm) == 0.05 and cm.i == 1, "letter 2 done")
assert(Up.CollectStep(cm) == 0.05 and cm.i == 0 and takes.item == 1, "cash on delivery skipped")
assert(Up.CollectStep(cm) == nil and cm.items == 1 and cm.money == 700)
-- Price alert command with a named color code in the link.
Up.Command("|cnIQ1:|Hitem:2589::::::::1:::::::|h[Linen Cloth]|h|r <3g")
assert(ns.db.priceAlerts[2589] and ns.db.priceAlerts[2589].below == 30000, "alert from a link")
Up.Command("2589 off")
assert(ns.db.priceAlerts[2589] == nil)
-- Durability
GetInventoryItemDurability = function(slot) if slot == 5 then return 10, 100 end if slot == 1 then return 50, 50 end end
local low = Up.Durability()
assert(math.abs(low - 0.1) < 1e-6, "lowest item")
-- Rested XP grows while logged out (5% a level per 8h resting, capped at 150%).
local alt = { rested = 0, xpMax = 1000, lastSeen = time() - 8 * 3600, resting = true }
assert(math.abs(Up.RestedNow(alt) - 50) < 1, "8h in an inn = 5%")
alt.resting = nil
assert(math.abs(Up.RestedNow(alt) - 12.5) < 1, "outside = a quarter")
alt.lastSeen = time() - 3650 * 24 * 3600
assert(Up.RestedNow(alt) == 1500, "capped at 150%")
-- Deaths
fire("PLAYER_DEAD")
assert(Up.Deaths() >= 1, "death kept")
print("upkeep ok")

-- Map notes
local MN = ns.MapNotes
local note = MN.Add(1429, 0.3, 0.3, "Herb loop |cffff0000starts|r here")
assert(note and not note[3]:find("|"), "no codes in notes")
local nn, d = MN.Nearest(1429, 0.31, 0.3)
assert(nn == note and d < 0.02)
assert(MN.Remove(1429, note) and #ns.db.mapNotes[1429] == 0)
-- The Field notes tab draws with data in every list.
MN.Add(1429, 0.2, 0.2, "A note")
ns.db.flightBook.A.B.s, ns.db.flightBook.A.B.n = 95, 2
ns.db.fishBook = { ["Elwynn Forest"] = { n = 12, pool = 3, open = 9, secs = 600, items = { [6291] = 9 } } }
Up.SetAlert(2589, 5000, nil)
ns.MainWindow.Show("Field notes")
assert(ns.MainWindow.views["Field notes"].lists[1]:IsShown(), "field notes drawn")
print("map notes ok")

-- Archive: the trail packs to one number per point, and only when you moved.
local Ar = ns.Archive
local pm, pxx, pyy = Ar.Unpack(Ar.Pack(1439, 0.123, 1))
assert(pm == 1439 and math.abs(pxx - 0.123) < 1e-9 and pyy == 1, "pack and unpack")
local apos = { 0.5, 0.4 }
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return apos[1], apos[2] end } end
ns.char.trail = nil
assert(Ar.Sample() == true, "first point")
assert(Ar.Sample() == false, "standing still adds nothing")
apos[1] = 0.52
assert(Ar.Sample() == true, "moved")
local days = Ar.Days()
assert(#days == 1 and days[1].maps[1].n == 2, "two points today")
local pts = Ar.Points(days[1].day, 1429)
assert(math.abs(pts[2][2] - 0.52) < 1e-9, "point reads back")
ns.char.trail["2001-01-01"] = { [1] = { 5 } }
Ar.Trim()
assert(ns.char.trail["2001-01-01"] == nil, "old days dropped")
local nTl = #(ns.char.timeline or {})
ns:Fire("ARCHIVE", "rare", "Saw Test")
assert(#ns.char.timeline == nTl + 1 and Ar.Timeline("rare", 1)[1][3] == "Saw Test", "timeline")
-- The trail's map part: fewer points with the same shape, no line across a jump, and a route from a walk.
local straight = {}
for i = 0, 20 do straight[#straight + 1] = { 0.1 + i * 0.01, 0.5 } end
assert(#Ar.Simplify(straight, 0.004) == 2, "a straight walk is two points")
local corner = { { 0.1, 0.1 }, { 0.2, 0.1 }, { 0.3, 0.1 }, { 0.3, 0.2 }, { 0.3, 0.3 } }
assert(#Ar.Simplify(corner, 0.004) == 3, "a corner keeps its corner")
ns.char.trail = { ["2026-12-20"] = { [1429] = {} } }
local tp = ns.char.trail["2026-12-20"][1429]
for i = 0, 10 do tp[#tp + 1] = Ar.Pack(600 + i, 0.20 + i * 0.01, 0.30) end      -- east
for i = 1, 10 do tp[#tp + 1] = Ar.Pack(611 + i, 0.30, 0.30 + i * 0.01) end      -- south
for i = 1, 10 do tp[#tp + 1] = Ar.Pack(622 + i, 0.30 - i * 0.01, 0.40) end      -- west
for i = 1, 9 do tp[#tp + 1] = Ar.Pack(633 + i, 0.20, 0.40 - i * 0.01) end       -- north, back near the start
tp[#tp + 1] = Ar.Pack(650, 0.80, 0.80)                                         -- hearth: a jump
tp[#tp + 1] = Ar.Pack(651, 0.81, 0.80)
local st = Ar.Stretches("2026-12-20", 1429)
assert(#st == 2 and #st[1] == 5 and #st[2] == 2, "two stretches: the square walk (5 corners) and after the jump")
local nRoutes = #ns.Routes.All()
local walked = Ar.ToRoute("2026-12-20", 1429)
assert(walked and #ns.Routes.All() == nRoutes + 1 and ns.Routes.Points(walked) == 5 and walked.loop == true, "a loop route from the walk")
assert(select(2, Ar.ToRoute("2026-12-20", 999)) ~= nil, "no walk, no route")
ns.Routes.Delete(walked)
Ar.Show("today")
assert(Ar.Showing() == ns.DayKey(), "today's trail shows")
Ar.Show("2026-12-20")
ns.MainWindow.Show("Session")
ns.MainWindow.Show("Field notes")
assert(ns.MainWindow.views["Field notes"].lists[8]:IsShown(), "walks listed")
Ar.Show(nil)
assert(Ar.Showing() == nil)
ns.char.trail = nil
print("archive ok")


-- Long lists come in pages, and an empty list can carry a drawing and a start button.
local Cd = ns.UI.C
local pl = Cd.List(UIParent)
local many = {}
for i = 1, 120 do many[i] = { name = "Row " .. i, vals = { tostring(i) } } end
pl:Set(400, { caption = "Paged test", cols = { { "N", 40 } }, rows = many })
assert(pl.pager and pl.pager:IsShown(), "pager shows for 120 rows")
assert(pl.pager.text:GetText() == "1 to 50 of 120", pl.pager.text:GetText())
assert(pl.rows(1).name:GetText() == "Row 1" and pl.rows.list[51] == nil, "only the page's rows")
Cd.TurnPage(pl.pageKey, 1)
pl:Set(400, { caption = "Paged test", cols = { { "N", 40 } }, rows = many })
assert(pl.pager.text:GetText() == "51 to 100 of 120" and pl.rows(1).name:GetText() == "Row 51", "page two")
Cd.TurnPage(pl.pageKey, 5)
pl:Set(400, { caption = "Paged test", cols = { { "N", 40 } }, rows = many })
assert(pl.pager.text:GetText() == "101 to 120 of 120", "never past the last page")
pl:Set(400, { caption = "Paged test", cols = { { "N", 40 } }, rows = { many[1] } })
assert(not pl.pager:IsShown(), "no pager for a short list")
local pressed = 0
local hEmpty = pl:Set(400, { caption = "Paged test", rows = {}, empty = "Nothing yet.", emptyIcon = "leaf", emptyButton = { "Start", function() pressed = pressed + 1 end } })
assert(pl.emptyArt:IsShown() and pl.emptyBtn:IsShown() and hEmpty > 80, "empty drawing and button")
pl.emptyBtn:GetScript("OnClick")(pl.emptyBtn)
assert(pressed == 1, "empty button runs")
pl:Set(400, { caption = "Paged test", rows = {}, empty = "Nothing yet." })
assert(not pl.emptyArt:IsShown() and not pl.emptyBtn:IsShown(), "plain empty text")
print("pages and empty states ok")

-- Back: the tab you came from.
local MWb = ns.MainWindow
MWb.Show("Session")
for i = #MWb.Trail(), 1, -1 do MWb.Trail()[i] = nil end
MWb.Show("Goals")
MWb.Show("Sales")
assert(#MWb.Trail() == 2 and MWb.Current() == "Sales")
assert(MWb.Back() and MWb.Current() == "Goals", "one back")
assert(MWb.Back() and MWb.Current() == "Session" and #MWb.Trail() == 0, "two back, and going back adds nothing")
assert(MWb.Back() == false, "nowhere left")
print("back ok")

-- Chat lines: main chat, own tab, hidden; replies always show.
local Chat = ns.Chat
local shown, tabbed = {}, {}
local realPrint = print
print = function(...) shown[#shown + 1] = table.concat({ ... }, " ") end
ns.db.settings.chatOut = "quiet"
ns.Print("hidden line")
assert(#shown == 0 and Chat.log[1].text == "hidden line", "quiet hides and logs")
Chat.Reply(function() ns.Print("a reply") end)
assert(#shown == 1 and shown[1]:find("a reply"), "replies show")
SlashCmdList.LEDGEROFAZEROTH("chat")
assert(#shown == 2, "a /loa command's lines show")
ns.db.settings.chatOut = "tab"
ns.Print("no tab yet")
assert(#shown == 3, "falls back to main chat without the tab")
ChatFrame3 = { AddMessage = function(_, t) tabbed[#tabbed + 1] = t end, name = "Ledger" }
GetChatWindowInfo = function(i) return i == 3 and "ledger" or "General" end
ns.Print("to the tab")
assert(#shown == 3 and #tabbed == 1 and tabbed[1]:find("to the tab"), "tab gets the line")
assert(Chat.LogText():find("hidden line") and Chat.LogText():find("to the tab"), "log has all")
ChatFrame3, GetChatWindowInfo = nil, nil
FCF_OpenNewWindow = function(name) ChatFrame4 = { AddMessage = function() end, name = name, RemoveAllMessageGroups = function(self) self.cleared = true end } return ChatFrame4 end
local made = Chat.MakeTab()
assert(made == ChatFrame4 and made.cleared, "tab made and emptied")
FCF_OpenNewWindow, ChatFrame4 = nil, nil
local none, why = Chat.MakeTab()
assert(none == nil and why:find("by hand"), "says what to do when the game cannot")
ns.db.settings.chatOut = nil
print = realPrint
print("chat ok")

-- Reset windows.
ns.db.winPos, ns.db.hudPos, ns.db.arrowPos = { "CENTER", "CENTER", 900, 900 }, { "TOP", "TOP", 5000, 0 }, { "TOP", "TOP", 1, 1 }
ns.db.settings.minimapAngle = 10
assert(ns.UI.ResetPositions() >= 3, "three places cleared")
assert(ns.db.winPos == nil and ns.db.hudPos == nil and ns.db.arrowPos == nil and ns.db.settings.minimapAngle == 200)
print("reset windows ok")

-- HUD gauges: tick angles and how many light up.
local Hd = ns.HUD
assert(math.abs(Hd.GaugeAngle("ring", 0) - math.pi / 2) < 1e-9, "a ring starts at the top")
assert(math.abs(Hd.GaugeAngle("ring", 0.25)) < 1e-9, "a quarter round is the right side (clockwise)")
assert(math.abs(Hd.GaugeAngle("dial", 0.5) - math.pi / 2) < 1e-9, "half of a dial points up")
assert(Hd.GaugeLit(24, 0.5) == 12 and Hd.GaugeLit(16, 2) == 16 and Hd.GaugeLit(16, -1) == 0 and Hd.GaugeLit(16, nil) == 0)
for _, id in ipairs({ "gphdial", "goalring", "repring", "xpring" }) do assert(Hd.BY_ID[id] and Hd.BY_ID[id].gauge, id) end
local gv, gp = Hd.BY_ID.xpring.get()
assert(gv and math.abs(gp - 0.1) < 1e-9, "level ring reads XP")
local lay = Hd.Active()
lay.w[#lay.w + 1] = { src = "xpring" }
lay.w[#lay.w + 1] = { src = "gphdial" }
ns.SetHUDShown(true)
Hd.Update()
lay.w[#lay.w] = nil lay.w[#lay.w] = nil
Hd.Update()
print("gauges ok")

-- An alert can do something when clicked (the error popup opens the bug report).
local clicked = 0
ns.Toast(nil, "Title", "Text", nil, function() clicked = clicked + 1 end, 14)
print("toast ok")

print("QOL OK")
