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
ns.LogError = function(err, where) print("LOGERR", where, err) end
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

print("QOL OK")
