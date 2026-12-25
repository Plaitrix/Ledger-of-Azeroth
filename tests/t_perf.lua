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
-- Performance budget: a year of made-up play, then how long the screens,
-- a backup and the data sizes take, and how big the data is. The numbers go
-- to tests/out/perf.txt; the limits are loose (this machine is not the game).
local function ms(fn) local t = os.clock() fn() return (os.clock() - t) * 1000 end
local out = {}
local fillMs = ms(function() ns.Demo.Fill(365) end)
out[#out + 1] = string.format("demo fill (365 days): %.0f ms", fillMs)
local _, bytes = ns.Backup.Sizes()
out[#out + 1] = string.format("data: %d KB", bytes / 1024)
local text
local backupMs = ms(function() text = ns.Backup.Make() end)
out[#out + 1] = string.format("backup: %.0f ms, %d KB of text", backupMs, #text / 1024)
local value
local readMs = ms(function() value = assert(ns.Backup.Read(text)) end)
out[#out + 1] = string.format("backup read: %.0f ms", readMs)
local readyMs = ms(function() ns:Fire("READY") end)
out[#out + 1] = string.format("READY handlers: %.0f ms", readyMs)
local tabs = ns.MainWindow.TabNames()
ns.MainWindow.Show()
local slow, slowMs = nil, 0
local allMs = ms(function()
  for _, name in ipairs(tabs) do
    local t = ms(function() ns.MainWindow.Show(name) end)
    if t > slowMs then slow, slowMs = name, t end
  end
end)
out[#out + 1] = string.format("all %d tabs: %.0f ms, slowest %s %.0f ms", #tabs, allMs, tostring(slow), slowMs)
local f = io.open(root .. "/tests/out/perf.txt", "w")
if f then f:write(table.concat(out, "\n") .. "\n") f:close() end
for _, l in ipairs(out) do print(l) end
assert(bytes / 1024 < ns.SelfTest.BUDGET.dataKB, "a year of data is over the data budget")
assert(slowMs < 3000, "a tab took over 3 seconds")
assert(backupMs < 15000 and readMs < 15000, "backup too slow")
assert(value.db.chars, "backup read back")
-- The game layer answers (or gives nil) without errors.
local G = ns.Game
assert(G.PlayerName() == "Juns", "player name")
assert(G.Realm() == nil, "no realms in Forever")
assert(type(G.BagSlots(0)) == "number")
assert(G.MapID() ~= nil and G.QuestTitle(5) == "Quest 5")
assert(G.Call(nil, "Nothing") == nil and G.Call({ Boom = function() error("x") end }, "Boom") == nil, "guarded calls")
print("PERF OK")
