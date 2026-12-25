local LIBS = {}
function LibStub(name) LIBS[name] = LIBS[name] or setmetatable({}, { __index = function() return function() end end }) return LIBS[name] end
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
C_AuctionHouse = { PostItem = function() end, PlaceBid = function() end, PostCommodity = function() end, ConfirmPostItem = function() end,
  ConfirmPostCommodity = function() end, CancelAuction = function() end }
ERR_AUCTION_STARTED = "Auction created."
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
-- 1.5.0 stubs
FACTIONS = {
  { factionID = 72, name = "Stormwind", reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 4000, isHeader = false, isWatched = false },
  { factionID = 1, name = "Alliance", isHeader = true },
  { factionID = 47, name = "Ironforge", reaction = 4, currentReactionThreshold = 0, nextReactionThreshold = 3000, currentStanding = 100, isHeader = false },
}
C_Reputation = { GetNumFactions = function() return #FACTIONS end, GetFactionDataByIndex = function(i) return FACTIONS[i] end,
  GetFactionDataByID = function(id) for _, f in ipairs(FACTIONS) do if f.factionID == id then return f end end end,
  SetWatchedFactionByID = function(id) WATCHED = id end, ExpandFactionHeader = function() end, IsFactionParagon = function() return false end }
RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
GetMaxPlayerLevel = function() return 60 end
GetNumSavedInstances = function() return 1 end
GetSavedInstanceInfo = function() return "Molten Core", 1, 3600 * 30, 0, true, false, 0, true, 40, "40 Player", 10, 3 end
RequestRaidInfo = function() end RequestTimePlayed = function() end
GetXPExhaustion = function() return 500 end
UnitRace = function() return "Human" end
UnitIsAFK = function() return false end
GetNumQuestChoices = function() return 2 end
GetQuestItemLink = function(_, i) return "|cffffffff|Hitem:" .. (5000 + i) .. "::|h[Reward " .. i .. "]|h|r" end
GetQuestItemInfo = function() return "Reward", 134400, 1 end
GetQuestID = function() return 99 end
GetQuestReward = function() end
C_QuestLog = { GetTitleForQuestID = function(id) return "The Test Quest " .. id end, GetNumQuestLogEntries = function() return 1 end,
  GetInfo = function() return { title = "Log Quest", questID = 88, level = 10 } end }
GetQuestLogRewardMoney = function() return 1500 end
GetNumQuestLogChoices = function() return 1 end GetNumQuestLogRewards = function() return 0 end
GetQuestLogItemLink = function() return "|cffffffff|Hitem:5001::|h[Reward 1]|h|r" end
IsEquippedItem = function() return false end IsControlKeyDown = function() return true end IsAltKeyDown = function() return true end IsShiftKeyDown = function() return false end
HandleModifiedItemClick = function() end
GetMerchantNumItems = function() return 1 end GetMerchantItemLink = function() return "|cffffffff|Hitem:6001::|h[Vendor Sword]|h|r" end
C_MerchantFrame = { GetItemInfo = function() return { name = "Vendor Sword", price = 25000, stackCount = 1, numAvailable = -1, hasExtendedCost = false } end }
INVTYPE_WEAPON = "One-Hand"
local ns = {}
local toc = io.open(root .. "/LedgerOfAzeroth.toc"):read("*a")
for line in toc:gmatch("[^\n]+") do
  if line:match("%.lua$") and not line:match("^Libs") then
    local chunk = assert(loadfile(root .. "/" .. line:gsub("\\", "/")))
    chunk("LedgerOfAzeroth", ns)
  end
end
local function fire(e, ...) for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end end
fire("ADDON_LOADED", "LedgerOfAzeroth")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
-- mob loot
fire("LOOT_READY") fire("LOOT_OPENED")
money = money + 5000 fire("PLAYER_MONEY")
local MW = ns.MainWindow
local function rowsOf(...)
  local t = {}
  for _, l in ipairs({ ... }) do
    if rawget(l, "shown") then
      for _, r in ipairs(l.rows.list) do
        local d = rawget(r, "d")
        if rawget(r, "shown") and d then
          local v = {} for k, x in ipairs(d.vals or {}) do v[k] = tostring(x) end
          t[#t + 1] = tostring(d.name) .. " | " .. tostring(d.sub) .. " | " .. table.concat(v, " | ")
        end
      end
    end
  end
  return table.concat(t, "\n")
end
local function ticks() for _, f in ipairs(TICK) do f() end end

-- Reputation
local R = ns.Reputation
assert(#R.List() >= 2, "rep scan " .. #R.List())
FACTIONS[1].currentStanding = 4500
t0 = t0 + 10 fire("UPDATE_FACTION")
local g = R.Today()[72] assert(g and g.n == 500, "rep gain " .. tostring(g and g.n))
fire("QUEST_TURNED_IN", 50, 1000, 2500)
FACTIONS[1].currentStanding = 9100 FACTIONS[1].reaction = 6 FACTIONS[1].currentReactionThreshold = 9000 FACTIONS[1].nextReactionThreshold = 21000
fire("UPDATE_FACTION")
assert(R.Today()[72].quest >= 4600, "quest rep " .. tostring(R.Today()[72].quest))
R.SetGoal(72, 7) assert(R.Goal(72) == 7 and R.ToGoal(R.Find("Stormwind"), 7) == 11900, "goal " .. tostring(R.ToGoal(R.Find("Stormwind"), 7)))
SlashCmdList.LEDGEROFAZEROTH("rep") ticks()
local RV = MW.views.Reputation
for _, w in ipairs({ 520, 726, 1000 }) do assert(RV:Render(w) > 200, "rep render") end
MW.repUI.pick = 72 for _, w in ipairs({ 520, 726, 1000 }) do assert(RV:Render(w) > 300, "rep detail") end
print(rowsOf(RV.goals)) assert(rowsOf(RV.goals):find("Stormwind"), "goal row")
MW.repUI.folded.Alliance = true RV:Render(726)

-- Characters
local Ch = ns.Characters
t0 = t0 + 30 Ch.Tick() t0 = t0 + 30 Ch.Tick()
assert(Ch.Played(ns.charKey).t >= 60, "played " .. Ch.Played(ns.charKey).t)
fire("TIME_PLAYED_MSG", 7200, 600) assert(Ch.Total(ns.charKey) >= 7200, "total played")
fire("UPDATE_INSTANCE_INFO") assert(#Ch.Lockouts() == 1, "lockouts")
SlashCmdList.LEDGEROFAZEROTH("alts") ticks()
local CV = MW.views.Characters
for _, w in ipairs({ 520, 726, 1000 }) do assert(CV:Render(w) > 200, "char render") end
MW.charUI.pick = ns.charKey for _, w in ipairs({ 520, 726, 1000 }) do assert(CV:Render(w) > 400, "char detail") end
print(rowsOf(CV.list, CV.locks))
MW.AddKeepStocked(ns.charKey, "20 2771")
local kept = false for _, wt in ipairs(ns.Inventory.Wants()) do if wt.keep and wt.id == 2771 then kept = true end end
assert(kept, "keep stocked") CV:Render(726) print(rowsOf(CV.detail.stock)) assert(rowsOf(CV.detail.stock):find("keep 20"), "stock row")

-- Leveling
local L = ns.Leveling
fire("QUEST_ACCEPTED", 99) t0 = t0 + 120
fire("QUEST_COMPLETE") GetQuestReward(1)
fire("QUEST_TURNED_IN", 99, 1200, 3000)
local q = L.Quests()[1] print("Q", q and q.id, q and q.name, q and q.secs, q and q.reward) assert(q and q.id == 99 and q.name == "The Test Quest 99" and q.secs and q.reward, "quest record")
ns:Fire("XP", 300) assert(L.Levels()[1].quest >= 300, "xp by quest")
fire("PLAYER_LEVEL_UP", 11)
SlashCmdList.LEDGEROFAZEROTH("xp") ticks()
local LV = MW.views.Leveling
for _, w in ipairs({ 520, 726, 1000 }) do assert(LV:Render(w) > 300, "lvl render") end
print(rowsOf(LV.journal, LV.quests, LV.log))
assert(L.LogValue().n == 1, "log value")

-- Runs: best for level
GetInstanceInfo = function() return "Deadmines", "party", 1, "Normal", 0, 0, false, 36 end
fire("PLAYER_ENTERING_WORLD") t0 = t0 + 900 ns:Fire("XP", 5000)
GetInstanceInfo = function() return "Westfall", "none", 0, "", 0, 0, false, 0 end
fire("PLAYER_ENTERING_WORLD")
assert(ns.db.runs[1].level == 10, "run level " .. tostring(ns.db.runs[1].level))
local best = ns.Segments.BestForLevel(11) assert(best[1] and best[1].name == "Deadmines", "best for level")
SlashCmdList.LEDGEROFAZEROTH("runs") ticks() local RnV = MW.views.Runs RnV:Render(726) print(rowsOf(RnV.best))

-- Wish list
local Wi = ns.WishList
SlashCmdList.LEDGEROFAZEROTH("wish 6001") assert(Wi.Get(6001), "wish add")
HandleModifiedItemClick("|cffffffff|Hitem:6002::|h[X]|h|r") assert(Wi.Get(6002), "ctrl alt click")
local plainInfo = C_Item.GetItemInfo -- the vendor sells gear: a weapon
C_Item.GetItemInfo = function(link) return "Vendor Sword", link, 2, 10, 5, "", "", 1, "INVTYPE_WEAPON", 134400, 150, 2, 7, 1 end
fire("MERCHANT_SHOW") C_Item.GetItemInfo = plainInfo assert(Wi.Sources(6001)[1] and Wi.Sources(6001)[1].text:find("Sold by"), "vendor source")
assert(Wi.Sources(6001)[1].text:find(" for "), "the vendor's price is in the source: " .. Wi.Sources(6001)[1].text)
assert(ns.db.vendorGear[6001] and ns.db.vendorGear[6001].price == 25000, "gear list knows the vendor price")
for _, e in ipairs(ns.errors) do assert(e.where ~= "MERCHANT_SHOW", "error at the vendor: " .. tostring(e.err)) end
fire("MERCHANT_CLOSED")
SlashCmdList.LEDGEROFAZEROTH("wish") ticks()
local WV = MW.views["Wish list"]
for _, w in ipairs({ 520, 726, 1000 }) do assert(WV:Render(w) > 150, "wish render") end
MW.wishUI.pick = 6001 for _, w in ipairs({ 520, 726, 1000 }) do assert(WV:Render(w) > 300, "wish detail") end
print(rowsOf(WV.list, WV.detail.src))
Wi.SetGot(6002, true) MW.wishUI.showGot = true WV:Render(726) assert(rowsOf(WV.gotList) ~= "", "got list")
TTF(GameTooltip, { id = 6001 })
Wi.SaveFor(6001) assert(#ns.db.goals >= 1, "save for it")

-- Suggested gear
local B = ns.Bis
local oldInfo = C_Item.GetItemInfo
local GEAR = { [7001] = { "INVTYPE_HEAD", 4, 4, 2 }, [7002] = { "INVTYPE_HEAD", 4, 1, 1 }, [7003] = { "INVTYPE_2HWEAPON", 2, 1, 1 },
  [7004] = { "INVTYPE_WEAPON", 2, 7, 2 }, [7005] = { "INVTYPE_FINGER", 4, 0, 1 }, [7006] = { "INVTYPE_FINGER", 4, 0, 2 }, [7007] = { "INVTYPE_SHIELD", 4, 6, 1 } }
C_Item.GetItemInfo = function(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)"))
  local g = GEAR[id]
  if g then return "Gear " .. id, "|cffffffff|Hitem:" .. id .. "::|h[Gear " .. id .. "]|h|r", 3, 40, 10, "", "", 1, g[1], 134400, 100, g[2], g[3], g[4] end
  return oldInfo(x)
end
local STATS = { [7001] = { ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 5 }, [7002] = { ITEM_MOD_INTELLECT_SHORT = 12 },
  [7003] = { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 30 }, [7004] = { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 15 },
  [7005] = { ITEM_MOD_STRENGTH_SHORT = 6, ITEM_MOD_CRIT_RATING_SHORT = 1 }, [7006] = { ITEM_MOD_STRENGTH_SHORT = 4 }, [7007] = { ITEM_MOD_STAMINA_SHORT = 10, RESISTANCE0_NAME = 1500 } }
C_Item.GetItemStats = function(link) return STATS[tonumber(link:match("item:(%d+)"))] or {} end
for id in pairs(GEAR) do ns.db.itemNames["Gear " .. id] = id end
assert(ns.char.class == "WARRIOR", "class")
B.SetSpec(1) B.SetPhase("pre")
local best = B.Suggest(nil, true)
assert(best.HEAD and best.HEAD.id == 7001, "head str " .. tostring(best.HEAD and best.HEAD.id))
assert(best.MAINHAND and best.MAINHAND.id == 7003, "two hander")
assert(best.FINGER1.id == 7005 and best.FINGER2.id == 7006, "rings")
assert(best.HEAD.kind == "boe", "boe kind")
B.SetSpec(3) best = B.Suggest(nil, true)
assert(best.OFFHAND and best.OFFHAND.id == 7007 or best.MAINHAND.id == 7003, "prot weapons")
MW.wishUI.mode = "suggest" SlashCmdList.LEDGEROFAZEROTH("wish") ticks()
local WV2 = MW.views["Wish list"]
for _, w in ipairs({ 520, 726, 1000 }) do assert(WV2:Render(w) > 200, "suggest render") end
print(rowsOf(WV2.sList))
assert(B.WishAll() > 0, "wish all")
local l = B.SaveList("My prot list") assert(l and l.items.HEAD, "save list")
local str = B.Export(l) assert(str:find("^LOAB1"), "export")
local ok, msg = B.Import(str) assert(not ok, "own list refused")
B.Lists()[l.id] = nil local ok2, msg2 = B.Import(str) assert(ok2, msg2)
MW.wishUI.mode = "lists" MW.wishUI.list = l.id for _, w in ipairs({ 520, 726, 1000 }) do assert(WV2:Render(w) > 150, "lists render") end
print(rowsOf(WV2.lists, WV2.listItems))
assert(B.Links()[1][2]:find("wowhead.com/search%?q=Protection%+"), B.Links()[1][2])
MW.wishUI.mode = "wish" WV2:Render(726)
C_Item.GetItemInfo = oldInfo

-- Guide steps
local G, GS = ns.Guides, ns.GuideSteps
local p = GS.Parse("Mine the hills [loot 2 2771]") assert(p.kind == "loot" and p.n == 2 and p.itemID == 2771 and p.text == "Mine the hills", "parse loot")
p = GS.Parse("[rep Stormwind Honored]") assert(p.kind == "rep" and p.standing == 6 and p.faction == "Stormwind", "parse rep " .. tostring(p.faction))
p = GS.Parse("[go 45.2 60.8]") assert(p.kind == "go" and p.x == 45.2, "parse go")
local g = { name = "Step test", kind = "kill", steps = { "Get ore [loot 2 2771]", "Talk to the guy", "[quest 123]", "[rep Stormwind Honored]", "[kill Hogger]" } }
G.Save(g) G.Start(g.id)
local _, run, i = GS.Current() assert(i == 1, "step 1")
ns:Fire("LOOT_ITEM", { itemID = 2771, qty = 1, link = "x" }) assert(run.step == 1 and run.count[1] == 1, "loot count")
MW.guideFilter.open = g.id SlashCmdList.LEDGEROFAZEROTH("guides") ticks() assert(MW.views.Guides:Render(726) > 300, "guide page with steps")
ns:Fire("LOOT_ITEM", { itemID = 2771, qty = 1, link = "x" }) assert(run.step == 2, "loot done " .. run.step)
GS.Done() assert(run.step == 3, "manual next")
fire("QUEST_TURNED_IN", 123, 0, 0) assert(run.step == 5 and GS.IsDone(run, 4), "quest step, then rep already met " .. run.step)
fire("ENCOUNTER_END", 1, "Hogger", 1, 5, 1) assert(run.step == 6, "kill step")
GS.Toggle(2) assert(run.step == 2, "undo")
MW.views.Guides:Render(726)
G.Stop()
local ok = pcall(function() ns.Options.Open() for _, k in ipairs({ "general", "about" }) do ns.Options.Open(k) end end)
fire("PLAYER_LOGOUT")
print("T150 OK")
