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
debugprofilestop = function() return os.clock() * 1000 end
UnitIsDead = function() return true end
C_QuestLog = { GetTitleForQuestID = function(id) return "Quest " .. id end, IsQuestFlaggedCompleted = function() return false end }
GetAddOnMemoryUsage = function() return 1234 end UpdateAddOnMemoryUsage = function() end
C_ChatInfo = { RegisterAddonMessagePrefix = function() return 0 end, SendAddonMessage = function() SENT = (SENT or 0) + 1 end }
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



-- R2-1 Guide recorder
ns.GuideTools.Command("Goldshire run")
assert(ns.GuideTools.Recording())
fire("QUEST_ACCEPTED", 7)
fire("UNIT_HEALTH", "target")
UnitGUID = function() return "Creature-0-1-0-1-1234-def" end
fire("UNIT_HEALTH", "target")
ns.Loot.Record("|cffffffff|Hitem:2589::|h[Linen Cloth]|h|r", 3, "loot")
ns.GuideTools.Note("Sell at the vendor")
fire("QUEST_TURNED_IN", 7, 100, 50)
local made = ns.GuideTools.Stop()
assert(made and #made == 1, "recorder made a guide")
local g = made[1]
for i, st in ipairs(g.steps) do print("  step", i, st) end
assert(#g.steps >= 4 and g.kind == "quest", "steps " .. #g.steps .. " kind " .. tostring(g.kind))
assert(ns.db.guides[g.id], "saved")
print("recorder ok")

-- R2-2 Checker
local probs = ns.GuideTools.Check(g)
for _, p in ipairs(probs) do print("  ", p.level, p.text) assert(p.level ~= "error", p.text) end
local bad = { name = "Bad", kind = "quest", levelMin = 30, levelMax = 20, steps = { "Do it [lot 5 Ore]", "Go [go 140 20]", "Read wowhead" } }
local bp = ns.GuideTools.Check(bad)
local errors = 0 for _, p in ipairs(bp) do print("  bad:", p.level, p.text) if p.level == "error" then errors = errors + 1 end end
assert(errors >= 3, "checker finds errors " .. errors)
local txt = ns.GuideTools.CheckCommand("all")
assert(txt and txt:find("Guide checker"))
print("checker ok")

-- R2-3 Playtest
local guidesBefore = 0 for _ in pairs(ns.db.guides) do guidesBefore = guidesBefore + 1 end
local salesBefore = #ns.db.sales
local ptext, stuck = ns.GuideTools.Playtest(g.name)
print(ptext)
assert(stuck == 0, "playtest problems " .. tostring(stuck))
assert(not ns.Sandbox.active and not ns.char.guideRun, "playtest cleaned up")
print("playtest ok")

-- R2-4 Pretend
local p = ns.Sandbox.ParsePretend("level 12 horde mage mining 150")
assert(p.level == 12 and p.faction == "Horde" and p.class == "MAGE" and p.skills.Mining == 150)
assert(ns.Sandbox.Pretend("level 5 alliance"))
assert(ns.MyLevel() == 5 and ns.char.faction == "Alliance")
local fits, why = ns.Guides.Fits({ levelMin = 10 })
assert(not fits and why:find("10"), "pretend level used")
ns.Sandbox.Pretend("mining 175")
assert(ns.Guides.Skill("Mining") == 175)
ns.Sandbox.Pretend("off")
assert(not ns.pretend and ns.MyLevel() == 10, "pretend off")
print("pretend ok")

-- R2-5 Speed meter (timers held back: the stub runs them at once)
local realAfter = C_Timer.After
C_Timer.After = function() end
ns.Perf.Start(60)
fire("PLAYER_MONEY")
ns:Fire("GUIDES")
local stext = ns.Perf.Stop()
print((stext or ""):sub(1, 600))
assert(stext and stext:find("PLAYER_MONEY") and stext:find("Memory"), "speed report")
print("speed ok")

-- R2-6 Record and replay
ns.Replay.Start(5)
fire("PLAYER_MONEY")
fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:2589::|h[Linen Cloth]|h|r.", "Juns")
fire("CHAT_MSG_LOOT", "Bob receives loot: [Linen Cloth].", "Bob")
fire("CHAT_MSG_SAY", "hello", "Bob")
local rec = ns.Replay.Stop()
C_Timer.After = realAfter
assert(rec, "recorded")
for _, e in ipairs(rec.ev) do assert(e.e ~= "CHAT_MSG_SAY", "no chat") if e.e == "CHAT_MSG_LOOT" then assert(e[1]:find("^You"), "own loot only") end end
local rtext
ns.Replay.Play(1, 100, function(t) rtext = t end)
print(rtext)
assert(rtext and rtext:find("0 errors") and rtext:find("of 1 event"), "replay ok")
ns.Sandbox.Leave(true)
print("replay ok")

-- R2-7 Fake second player
local ntext, nprob
ns.Net.Check(function(t, n) ntext, nprob = t, n end)
print(ntext)
assert(nprob == 0, "net check")
assert(not ns.Net.fake)
print("net ok")

-- R2-8 Findings and commands
local ftext = ns.Dev.Findings()
assert(ftext:find("Reports"))
for _, c in ipairs({ "record", "record cancel", "guidecheck all", "speed stop", "findings", "pretend", "fakeplayer", "recordevents stop" }) do
  SlashCmdList.LEDGEROFAZEROTH(c)
end
print("R2 OK")
