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
function TakeInboxMoney() end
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
fire("LOOT_SLOT_CLEARED", 1) fire("LOOT_SLOT_CLEARED", 2) fire("LOOT_CLOSED")
-- skinning
fire("UPDATE_MOUSEOVER_UNIT")
fire("UNIT_SPELLCAST_SENT", "player", "Wolf", "cg0", 8613) fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cg0", 8613)
fire("LOOT_READY") fire("LOOT_READY") fire("LOOT_SLOT_CLEARED", 1) fire("LOOT_CLOSED")
-- mining
fire("UNIT_SPELLCAST_SENT", "player", "Copper Vein", "cg1", 2575) fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cg1", 2575)
LOOTGUID = "GameObject-0-1-0-1-1731-abc"
fire("LOOT_READY") fire("LOOT_SLOT_CLEARED", 2) fire("LOOT_CLOSED")
-- vendor
fire("MERCHANT_SHOW") money = money - 300 fire("PLAYER_MONEY") fire("MERCHANT_CLOSED")
fire("PLAYER_XP_UPDATE")
t0 = t0 + 1800
SlashCmdList.LEDGEROFAZEROTH("")
for _, tab in ipairs({ "loot", "profit", "farms", "runs", "gathering" }) do SlashCmdList.LEDGEROFAZEROTH(tab) end
for _, f in ipairs(TICK) do f() end
SlashCmdList.LEDGEROFAZEROTH("help")
fire("QUEST_LOOT_RECEIVED", 1, "|Hitem:999::|h", 1) fire("ENCOUNTER_LOOT_RECEIVED", 1, 5, "|Hitem:998::|h", 1, "Juns") fire("ENCOUNTER_LOOT_RECEIVED", 1, 5, "|Hitem:997::|h", 1, "Other") fire("MAIL_SHOW") TakeInboxMoney(1) money = money + 48000 fire("PLAYER_MONEY") fire("MAIL_CLOSED")
fire("MERCHANT_SHOW") C_Container.UseContainerItem(0, 1) fire("MERCHANT_CLOSED")
SlashCmdList.LEDGEROFAZEROTH("sales") for _, f in ipairs(TICK) do f() end
fire("AUCTION_HOUSE_SHOW") C_AuctionHouse.PostItem() money = money - 100 fire("PLAYER_MONEY") C_AuctionHouse.PlaceBid() money = money - 900 fire("PLAYER_MONEY") money = money - 7 fire("PLAYER_MONEY") fire("AUCTION_HOUSE_CLOSED")
local e = ns.Ledger.Totals("day").byExp print("dep", e.ahdeposit, "buy", e.ahbuy, "other", e.auction)
print("refund", ns.Ledger.Totals("day").byInc.ahrefund, "cut", ns.Ledger.Totals("day").notes.ahcut, "qty", ns.Sales.Highest().qty)
print("ahsale:", ns.Ledger.Totals("day").byInc.ahsale, "highest:", ns.Sales.Highest().name, ns.Sales.Highest().gross, "vendor:", ns.Sales.Highest("vendor").gross)
ns.Pins.RefreshWorld() ns.Pins.RefreshMinimap() SlashCmdList.LEDGEROFAZEROTH("pins mining") SlashCmdList.LEDGEROFAZEROTH("pins mining")
SlashCmdList.LEDGEROFAZEROTH("pins auto") SlashCmdList.LEDGEROFAZEROTH("pins auto")
print("known", ns.Pins.KnownProfessions.Mining, ns.Pins.KnownProfessions.Herbalism)
ns.Options.Open() for _, k in ipairs({"general","prices","pins","tracking","about"}) do ns.Options.Open(k) end
SlashCmdList.LEDGEROFAZEROTH("options") SlashCmdList.LEDGEROFAZEROTH("minimap") SlashCmdList.LEDGEROFAZEROTH("minimap")
print("pins ok", #ns.Gathering.NodesForMap(1419), #ns.Gathering.NodesForMap(1429))
fire("PLAYER_LOGOUT")
local db = LedgerOfAzerothDB
for _, e in ipairs(ns.Session.lootLog) do print("log", e.link, e.qty, e.src) end
print("loot items:", #ns.Session.lootLog, "coin:", ns.Session.coinLooted, "gph:", ns.Session.GoldPerHour())
local d = ns.Ledger.Totals("week")
print("week net:", d.net, "inc loot:", d.byInc.loot, "exp vendor:", d.byExp.vendor)
for z, f in pairs(db.farms) do print("farm", z, f.time, f.coin, f.value) end
for m, l in pairs(db.nodes) do for _, n in ipairs(l) do print("node", m, n.name, n.kind, n.x, n.y, n.count, n.objectID, n.itemID) end end
for z, t in pairs(db.skinning) do for ty, mobs in pairs(t) do for mob, r in pairs(mobs) do print("skin", z, ty, mob, r.count) end end end
fire("TRADE_SKILL_SHOW")
for i = 1, 5 do t0 = t0 + 3.4 fire("UNIT_SPELLCAST_SUCCEEDED", "player", "c" .. i, 2657) end
SlashCmdList.LEDGEROFAZEROTH("crafting") for _, f in ipairs(TICK) do f() end ns.MainWindow.craftFilter.search = "smelt" ns.MainWindow.Refresh() ns.MainWindow.craftFilter.profession = "Mining" ns.MainWindow.craftFilter.onlyGood = true ns.MainWindow.Refresh() ns.MainWindow.craftFilter.collapsed.Mining = true ns.MainWindow.craftFilter.search = "" ns.MainWindow.Refresh() SlashCmdList.LEDGEROFAZEROTH("loot")
for k,v in pairs(LedgerOfAzerothDB.crafting) do print("rec",k,v.output,v.known and next(v.known)) end print("charkey", ns.charKey)
for _, e in ipairs(ns.Crafting.List()) do print("craft", e.name, e.gain, e.secs, e.measured, e.gph, e.verdict, e.canMake, e.bench, e.benchFrom) end
print("sess", ns.Crafting.session.crafts, ns.Crafting.session.secs, ns.Crafting.session.gain)
GameTooltip.AddLine = function(_, t) print("TT", t) end GameTooltip.AddDoubleLine = function(_, a, b) print("TT", a, b) end
TTF(GameTooltip, { id = 2840 })
SlashCmdList.LEDGEROFAZEROTH("craftgph 500") print(ns.Crafting.Evaluate(2657).verdict)
local ok, n = ns.Stats.Import() print("stats", ok, n, ns.char.wowStats.groups[1] and ns.char.wowStats.groups[1].name)
SlashCmdList.LEDGEROFAZEROTH("stats") for _, f in ipairs(TICK) do f() end
local r = ns.Ledger.Records() print("rec", r.first, r.bestDay and r.bestDay.net, ns.Ledger.Totals("all").net, ns.Ledger.Totals("year").net)
fire("PVP_MATCH_ACTIVE") fire("PVP_MATCH_COMPLETE", 1, 900)
STATV = "1,234" ns.Stats.Import()
local d = ns.Combat.StatDeltas("week") for k, v in pairs(d) do print("delta", k, v) end
print("pvp", ns.Combat.PvPTotals().wins, ns.Combat.PvPTotals().hk)
SlashCmdList.LEDGEROFAZEROTH("combat") for _, f in ipairs(TICK) do f() end
GetInstanceInfo = function() return "Deadmines", "party", 1, "Normal", 0, 0, false, 36 end
fire("PLAYER_ENTERING_WORLD")
t0 = t0 + 300 fire("ENCOUNTER_END", 1, "Rhahk'Zor", 1, 5, 1)
LOOTGUID = "Creature-0-1-0-1-644-boss"
fire("LOOT_READY") fire("LOOT_SLOT_CLEARED", 1) fire("LOOT_CLOSED")
LOOTGUID = "Creature-0-1-0-1-123-trash"
t0 = t0 + 30 fire("LOOT_READY") fire("LOOT_SLOT_CLEARED", 2) fire("LOOT_CLOSED")
t0 = t0 + 600
GetInstanceInfo = function() return "Westfall", "none", 0, "", 0, 0, false, 0 end
fire("PLAYER_ENTERING_WORLD")
local r = ns.db.runs[1] print("run", r.instance, r.duration, #r.bosses, r.bossLoot["Rhahk'Zor"].guid)
for id, it in pairs(r.bossLoot["Rhahk'Zor"].items) do print("bossitem", id, it.qty) end
for _, a in ipairs(ns.Segments.RunSummary(true)) do print("sum", a.name, a.runs, a.gph) end
SlashCmdList.LEDGEROFAZEROTH("runs") for _, f in ipairs(TICK) do f() end
ns.db.chars["Alt-Test"] = { days = {} }
SlashCmdList.LEDGEROFAZEROTH("char alt") for _, f in ipairs(TICK) do f() end print("view", ns.ViewKey(), ns.Ledger.Totals("all").net)
for _, t in ipairs({"profit","stats","runs","combat"}) do SlashCmdList.LEDGEROFAZEROTH(t) for _, f in ipairs(TICK) do f() end end
SlashCmdList.LEDGEROFAZEROTH("char me") print("view", ns.ViewKey())
ns.Options.Open("data")
ns.Data.Reset("farms") ns.Data.Reset("runs") print("runs", #ns.db.runs)
print(ns.Debug.Report())
SlashCmdList.LEDGEROFAZEROTH("debug")
fire("PLAYER_LOGOUT") print("saved", ns.char.session and ns.char.session.xp, ns.char.session and ns.char.session.elapsed)
t0 = t0 + 10 fire("PLAYER_LOGIN") print("resumed", ns.Session.xp, ns.Session.Elapsed(), ns.char.session)
-- transfers
ns.db.chars["Alt-Test"] = ns.db.chars["Alt-Test"] or { days = {} }
UnitName = function(u) if u == "NPC" then return "Alt" end return "Juns" end
fire("TRADE_SHOW") money = money + 30000 fire("PLAYER_MONEY") fire("TRADE_CLOSED")
local t = ns.Ledger.Totals("day") print("transferIn", t.notes.transferIn, "trade", t.byInc.trade, "inc", t.income)
SlashCmdList.LEDGEROFAZEROTH("bankalt add Banky-Other") print("bank", ns.IsMyChar("Banky-Other"), ns.IsMyChar("Random"))
UnitName = function() return "Juns" end
-- wealth
fire("BAG_UPDATE_DELAYED") fire("BANKFRAME_OPENED")
print("wealth", ns.char.gold, ns.char.bagValue, ns.char.bankValue, #ns.Wealth.History(30), ns.Wealth.GoldChange(ns.DayKey()))
SlashCmdList.LEDGEROFAZEROTH("wealth") for _, f in ipairs(TICK) do f() end
-- session history
t0 = t0 + 400 ns.Session.Reset() print("sessions", #ns.db.sessions, ns.db.sessions[1] and ns.db.sessions[1].zone, ns.db.sessions[1] and ns.db.sessions[1].gph)
SlashCmdList.LEDGEROFAZEROTH("") SlashCmdList.LEDGEROFAZEROTH("") for _, f in ipairs(TICK) do f() end
SlashCmdList.LEDGEROFAZEROTH("profit") for _, f in ipairs(TICK) do f() end
ns.Options.Open("data")
-- 0.7: Forever two-part names sharing a first name
print("before", ns.charKey, #ns.db.sales)
local legacySales = 0 for _, s in ipairs(ns.db.sales) do if s.char == "Juns-Test" then legacySales = legacySales + 1 end end
GetUnitName = function() return "Juns Thewise" end
fire("PLAYER_LOGIN") print("main", ns.charKey, ns.db.chars["Juns-Test"].legacy, ns.CharLabel("Juns-Test"))
fire("PLAYER_LOGOUT")
GetUnitName = function() return "Juns Bank" end
fire("PLAYER_LOGIN") print("bank", ns.charKey, ns.CharLabel(ns.charKey))
print("mine", ns.IsMyChar("Juns Thewise"), ns.IsMyChar("Juns"), ns.IsMyChar("Juns Other"), ns.IsMyChar("Keith"))
for _, t in ipairs({"session","loot","profit","stats","wealth","sales","farms","runs","gathering","crafting","combat"}) do SlashCmdList.LEDGEROFAZEROTH(t) for _, f in ipairs(TICK) do f() end end
print("crafting list bank", #ns.Crafting.List(), "legacy", #ns.Crafting.List("Juns-Test"))
print("wealth chars", #ns.Wealth.Characters())
fire("PLAYER_LOGOUT")
GetUnitName = function() return "Juns Thewise" end
fire("PLAYER_LOGIN")
ns.db.settings.viewChar = "Juns-Test"
local before = ns.Ledger.Totals("all").net
for _, t in ipairs({"profit","sales","farms","crafting"}) do SlashCmdList.LEDGEROFAZEROTH(t) for _, f in ipairs(TICK) do f() end end
ns.Data.Merge("Juns-Test", ns.charKey)
ns.db.settings.viewChar = nil
local moved = 0 for _, s in ipairs(ns.db.sales) do if s.char == ns.charKey then moved = moved + 1 end end
print("merged", ns.db.chars["Juns-Test"], before, ns.Ledger.Totals("all").net, legacySales, moved)
ns.Options.Open("data")
-- realm empty on one character + GUID keys
UnitGUID = function() return "Player-42-000AAA" end
fire("PLAYER_LOGIN") print("guidkey", ns.charKey, ns.char.server)
local keep = ns.charKey
GetRealmName = function() return "" end
fire("PLAYER_LOGIN") print("stable", ns.charKey == keep)
UnitGUID = function() return "Player-42-000BBB" end
GetUnitName = function() return "Keith Filch" end UnitName = function() return "Keith" end
fire("PLAYER_LOGIN") print("emptyrealm", ns.charKey)
ns.SetBankAlt("Juns Bank", true) print("bankalt", ns.IsBankAlt("Juns Bank"), ns.IsBankAlt("Juns"), ns.IsBankAlt("Juns Other"))
ns.SetBankAlt("Juns Bank", false) print("bankalt off", ns.IsBankAlt("Juns Bank"))
print("mine2", ns.IsMyChar("Juns Thewise"), ns.IsMyChar("Juns"), ns.IsMyChar("Juns Other"))
GetProfessions = function() return 1, 2, nil, 4 end
GetProfessionInfo = function(i) return ({ "Tailoring", "Enchanting", nil, "Cooking" })[i], nil, 120, 150 end
ns.Crafting.ReadProfessions() print("profs", #ns.char.professions, ns.char.professions[1].name)
print("who", table.concat(ns.Crafting.WhoHas("Tailoring"), ","))
for id, r in pairs(ns.db.crafting) do r.known = r.known or {} r.known[ns.charKey] = true r.known["Juns Bank-Test"] = true break end
print("all", #ns.Crafting.List("*"))
ns.MainWindow.Show("Crafting") ns.MainWindow.craftFilter.allChars = true for _, f in ipairs(TICK) do f() end ns.MainWindow.Refresh()
-- Mailer
local bagItems = {
  [0] = { { itemID = 2770, hyperlink = "|cffffffff|Hitem:2770::|h[Copper Ore]|h|r", stackCount = 20, quality = 1 },
          { itemID = 2589, hyperlink = "|cffffffff|Hitem:2589::|h[Linen Cloth]|h|r", stackCount = 20, quality = 1 } },
  [1] = { { itemID = 765, hyperlink = "|cffffffff|Hitem:765::|h[Silverleaf]|h|r", stackCount = 5, quality = 1 },
          { itemID = 6948, hyperlink = "|cffffffff|Hitem:6948::|h[Hearthstone]|h|r", stackCount = 1, quality = 1, isBound = true } },
}
for i = 1, 14 do bagItems[2] = bagItems[2] or {} bagItems[2][i] = { itemID = 2589, hyperlink = "|cffffffff|Hitem:2589::|h[Linen Cloth]|h|r", stackCount = 20, quality = 1 } end
C_Container.GetContainerNumSlots = function(b) return bagItems[b] and #bagItems[b] or 0 end
C_Container.GetContainerItemInfo = function(b, s) return bagItems[b] and bagItems[b][s] end
local classes = { [2770] = { 7, 7 }, [2589] = { 7, 5 }, [765] = { 7, 9 }, [6948] = { 15, 0 } }
C_Item.GetItemInfoInstant = function(id) local c = classes[id] or { 0, 0 } return id, "", "", "", 0, c[1], c[2] end
C_Item.GetItemIconByID = function() return 134400 end
local cursor, attached = nil, {}
ClearCursor = function() cursor = nil end
C_Container.PickupContainerItem = function(b, s) cursor = { b, s } end
CursorHasItem = function() return cursor ~= nil end
ClickSendMailItemButton = function(i) if cursor then attached[i] = cursor cursor = nil end end
GetSendMailItem = function(i) return attached[i] and "x" or nil end
GetSendMailPrice = function() return 30 end
ClearSendMail = function() attached = {} end
GetSendMailMoney = function() return 0 end
local sent = {}
SendMail = function(to, subj)
  local n = 0
  for i, a in pairs(attached) do bagItems[a[1]][a[2]] = nil n = n + 1 end
  -- compact bags
  for b, list in pairs(bagItems) do local t = {} for i = 1, 20 do if list[i] then t[#t + 1] = list[i] end end bagItems[b] = t end
  sent[#sent + 1] = to .. ":" .. n attached = {}
  fire("MAIL_SEND_SUCCESS")
end
UnitFactionGroup = function() return "Horde" end
ns.db.chars["Juns Bank-Test"].faction = "Horde"
ns.db.chars["Juns Bank-Test"].fullName = "Juns Bank"
ns.db.settings.mailRules.cloth = "Juns Bank-Test"
ns.db.settings.mailRules.ore = "Juns Thewise-Test"
local plan, kept = ns.Mailer.Plan()
for r, p in pairs(plan) do print("plan", r, #p.stacks) end
print("mails", ns.Mailer.MailCount(plan))
fire("MAIL_SHOW") for _, f in ipairs(TICK) do f() end
ns.Mailer.Send()
for _, f in ipairs(TICK) do f() end for _, f in ipairs(TICK) do f() end for _, f in ipairs(TICK) do f() end
print("sent", table.concat(sent, " "))
ns.db.settings.mailItems[765] = "Juns Bank-Test"
plan = ns.Mailer.Plan() print("herb rule", plan["Juns Bank-Test"] and #plan["Juns Bank-Test"].stacks)
ns.Options.Open("mail")
SlashCmdList.LEDGEROFAZEROTH("mail")
fire("MAIL_CLOSED")
-- gold
SetSendMailMoney = function(m) mailMoney = m end
GetSendMailMoney = function() return mailMoney or 0 end
local oldSend = SendMail
SendMail = function(to, subj) if (mailMoney or 0) > 0 then money = money - mailMoney sent[#sent + 1] = to .. ":gold" .. mailMoney mailMoney = 0 attached = {} fire("MAIL_SEND_SUCCESS") else oldSend(to, subj) end end
money = 5000000
local s = ns.db.settings
s.goldSend = true s.goldTo = "Juns Bank-Test" s.goldKeep = 100 s.goldCap = 0
print("goldplan", ns.Mailer.GoldPlan())
ns.db.chars["Juns Bank-Test"].gold = 2000000 s.goldCap = 300
print("capped", ns.Mailer.GoldPlan())
sent = {} ns.Mailer.Send() for _, f in ipairs(TICK) do f() end print("sent2", table.concat(sent, " "), ns.db.chars["Juns Bank-Test"].goldIncoming)
print("after", ns.Mailer.GoldPlan())
s.mailAuto = true fire("MAIL_SHOW") SendMailFrame = CreateFrame() SendMailFrame:Show() for _, f in ipairs(TICK) do f() end
bagItems[0] = { { itemID = 2589, hyperlink = "|cffffffff|Hitem:2589::|h[Linen Cloth]|h|r", stackCount = 20, quality = 1 } }
ns.Mailer.SetNever(2589, true)
local pl, kp = ns.Mailer.Plan() print("never", kp[2589] and kp[2589].why, ns.Mailer.ItemFromText("|Hitem:2770::|h"), ns.Mailer.ItemFromText("765"))
classes[2598] = { 9, 2 } classes[4408] = { 9, 3 } classes[1100] = { 9, 0 }
bagItems[0] = { { itemID = 2598, hyperlink = "|Hitem:2598::|h[Pattern: Red Linen Robe]|h", stackCount = 1, quality = 2 },
  { itemID = 4408, hyperlink = "|Hitem:4408::|h[Schematic: X]|h", stackCount = 1, quality = 2 },
  { itemID = 1100, hyperlink = "|Hitem:1100::|h[Book]|h", stackCount = 1, quality = 2 } }
bagItems[1], bagItems[2] = {}, {}
ns.db.settings.mailRules.recipes = "@prof"
ns.char.professions = { { name = "Engineering", level = 100 } }
ns.db.chars["Juns Bank-Test"].professions = { { name = "Tailoring", level = 150 } }
local pl, kp = ns.Mailer.Plan()
print("recipe", pl["Juns Bank-Test"] and pl["Juns Bank-Test"].items[2598] and pl["Juns Bank-Test"].items[2598].note, kp[4408] and kp[4408].why, pl.__none and pl.__none.items[1100] and pl.__none.items[1100].note)
fire("MAIL_SHOW") for _, f in ipairs(TICK) do f() end
ns.Options.Open("mail")
fire("MAIL_CLOSED")
fire("BAG_UPDATE_DELAYED") fire("BANKFRAME_OPENED") print("top", ns.char.bagTop and #ns.char.bagTop, ns.char.bankTop and #ns.char.bankTop)
ns.MainWindow.Show("Wealth") for _, f in ipairs(TICK) do f() end
local oldCF = CreateFrame CreateFrame = function(t, name, ...) local f = oldCF(t, name, ...) if name then _G[name] = f end return f end
ns.ShowWelcome()
local fr = ns.TourFrame
for i = 1, 25 do fr.next.scripts.OnClick(fr.next) end
print("tour done", fr:IsShown())
-- ===== 1.0 batch =====
local Inv, bank = ns.Inventory, "Juns Bank-Test"
ns.Mailer.SetNever(2589, false)
ns.db.settings.mailRules.cloth = nil ns.db.settings.mailRules.recipes = nil
bagItems[0] = { { itemID = 2589, hyperlink = "|cffffffff|Hitem:2589::|h[Linen Cloth]|h|r", stackCount = 20, quality = 1 },
  { itemID = 2589, hyperlink = "|cffffffff|Hitem:2589::|h[Linen Cloth]|h|r", stackCount = 20, quality = 1 },
  { itemID = 2770, hyperlink = "|cffffffff|Hitem:2770::|h[Copper Ore]|h|r", stackCount = 7, quality = 1 } }
fire("BAG_UPDATE_DELAYED")
assert(ns.char.inv.bags[2589] == 40, "bags scan")
ns.db.chars[bank].inv = { bags = { [2770] = 40 }, bank = { [2589] = 10 } }
local r = Inv.Search("copper")
print("search", #r, r[1] and r[1].total, r[1] and #r[1].by, r[1] and r[1].by[1].key)
assert(#r == 1 and r[1].total == 47 and r[1].by[1].key == bank)
assert(#Inv.Search("c") == 0)
print("whohas", #Inv.WhoHas(2770, ns.charKey))
-- wants
Inv.Want(2589, 30, bank)
assert(Inv.Missing(bank, 2589) == 20)
local pl = ns.Mailer.Plan()
local p = pl[bank]
print("want plan", p and #p.stacks, p and p.stacks[1].want)
assert(p and #p.stacks == 1 and p.stacks[1].want, "one stack covers the want")
sent = {} fire("MAIL_SHOW") SendMailFrame:Show() ns.Mailer.Send() for _, f in ipairs(TICK) do f() end
print("want sent", table.concat(sent, " "), Inv.Missing(bank, 2589), ns.db.chars[bank].mailIncoming and ns.db.chars[bank].mailIncoming.n)
assert(Inv.Missing(bank, 2589) == 0, "sent counted")
pl = ns.Mailer.Plan() assert(not pl[bank] or #pl[bank].stacks == 0, "no more after sent")
assert(#Inv.Wants() == 1)
Inv.Want(2589, 0, bank) assert(#Inv.Wants() == 0)
-- own want settles
Inv.Want(2770, 5) fire("BAG_UPDATE_DELAYED") assert(#Inv.Wants() == 0, "own want done")
fire("MAIL_CLOSED")
-- want only part of a stack: split into a free slot, mail the small stack
do
  ns.db.settings.mailRules.ore = nil
  ns.db.chars[bank].inv = { bags = {}, bank = {} }
  bagItems[0] = { { itemID = 2770, hyperlink = "|cffffffff|Hitem:2770::|h[Copper Ore]|h|r", stackCount = 20, quality = 1 } }
  bagItems[1], bagItems[2] = {}, {}
  local oldN, oldPick = C_Container.GetContainerNumSlots, C_Container.PickupContainerItem
  C_Container.GetContainerNumSlots = function(b) return (b == 0 or b == 1) and 4 or 0 end
  C_Container.GetContainerNumFreeSlots = function(b) local n = 0 for i = 1, 4 do if not (bagItems[b] and bagItems[b][i]) then n = n + 1 end end return (b == 0 or b == 1) and n or 0, 0 end
  local split
  C_Container.SplitContainerItem = function(b, sl, n) split = { b, sl, n } cursor = { b, sl } end
  C_Container.PickupContainerItem = function(b, sl)
    if split and not bagItems[b][sl] then
      local src = bagItems[split[1]][split[2]]
      src.stackCount = src.stackCount - split[3]
      bagItems[b][sl] = { itemID = src.itemID, hyperlink = src.hyperlink, stackCount = split[3], quality = 1 }
      split, cursor = nil, nil
    else cursor = { b, sl } end
  end
  Inv.Want(2770, 5, bank)
  local pl2 = ns.Mailer.Plan()
  assert(pl2[bank] and pl2[bank].stacks[1].part and pl2[bank].stacks[1].count == 5 and pl2[bank].items[2770].qty == 5, "plans a part")
  local sentCounts = {}
  local realSend = SendMail
  SendMail = function(to2, subj)
    for i, a2 in pairs(attached) do sentCounts[#sentCounts + 1] = bagItems[a2[1]][a2[2]].stackCount bagItems[a2[1]][a2[2]] = nil end
    attached = {} fire("MAIL_SEND_SUCCESS")
  end
  fire("MAIL_SHOW") SendMailFrame:Show() ns.Mailer.Send()
  print("split sent", table.concat(sentCounts, ","), bagItems[0][1] and bagItems[0][1].stackCount)
  assert(#sentCounts == 1 and sentCounts[1] == 5 and bagItems[0][1].stackCount == 15, "only 5 mailed")
  assert(Inv.Missing(bank, 2770) == 0)
  Inv.Want(2770, 0, bank)
  -- the game does not answer SendMail: mail stays ready, the next press sends it
  bagItems[0] = { { itemID = 2770, hyperlink = "|cffffffff|Hitem:2770::|h[Copper Ore]|h|r", stackCount = 5, quality = 1 } }
  Inv.Want(2770, 5, bank)
  local live = SendMail local calls = 0
  SendMail = function() calls = calls + 1 end
  sentCounts = {} ns.Mailer.Send()
  assert(calls == 1 and not ns.Mailer.IsSending() and ns.Mailer.IsReady(), "stalled mail becomes ready")
  SendMail = live ns.Mailer.Send()
  assert(#sentCounts == 1 and sentCounts[1] == 5 and not ns.Mailer.IsReady() and not ns.Mailer.IsSending(), "second press sends")
  Inv.Want(2770, 0, bank)
  -- no free slot: nothing sent, message
  bagItems[0] = {} bagItems[1] = {}
  for i = 1, 4 do bagItems[0][i] = { itemID = 2770, hyperlink = "|cffffffff|Hitem:2770::|h[Copper Ore]|h|r", stackCount = 20, quality = 1 } bagItems[1][i] = { itemID = 6948, hyperlink = "|Hitem:6948::|h[Hearthstone]|h", stackCount = 1, quality = 1, isBound = true } end
  Inv.Want(2770, 5, bank) sentCounts = {} ns.Mailer.Send() assert(#sentCounts == 0, "no room, nothing sent") assert(not ns.Mailer.IsSending())
  Inv.Want(2770, 0, bank)
  SendMail = realSend C_Container.GetContainerNumSlots, C_Container.PickupContainerItem = oldN, oldPick
  C_Container.SplitContainerItem = nil
  bagItems[0], bagItems[1] = {}, {}
  fire("MAIL_CLOSED")
end
-- known recipes
bagItems[0] = { { itemID = 2598, hyperlink = "|Hitem:2598::|h[Pattern: Red Linen Robe]|h", stackCount = 1, quality = 2 } }
ns.db.settings.mailRules.recipes = "@prof"
local _, kp = ns.Mailer.Plan() pl = ns.Mailer.Plan()
assert(pl[bank] and pl[bank].items[2598], "unknown recipe goes to tailor")
ns.db.chars[bank].knownRecipes = { Tailoring = { ["red linen robe"] = true } }
pl, kp = ns.Mailer.Plan()
print("known", pl[bank] and pl[bank].items and pl[bank].items[2598] ~= nil, kp[2598] and kp[2598].why, pl.__none and pl.__none.items[2598] and pl.__none.items[2598].note)
assert(not (pl[bank] and pl[bank].items[2598]), "known recipe not sent")
-- inbox
GetInboxNumItems = function() return 2 end
GetInboxHeaderInfo = function(i) return nil, nil, "Auction House", "Auction successful: X", 48000, 0, i == 1 and 2.5 or 20, i == 2 end
fire("MAIL_INBOX_UPDATE")
print("mail", ns.char.mail.count, ns.char.mail.gold, ns.char.mail.items, Inv.DaysText(ns.char.mail.expires))
assert(ns.char.mail.count == 2 and ns.char.mail.gold == 96000)
local ml = Inv.MailList() print("maillist", #ml, ml[1].key == ns.charKey)
assert(ml[1].key == ns.charKey)
-- sell hint
local P, H = ns.Prices, ns.SellHint
local au, ve = 1000, 100
P.Auction = function() return au end P.Vendor = function() return ve end P.IsBoP = function() return false end
local v, net, dep = H.Evaluate("x") print("hint", v, net, dep) assert(v == "ah" and net == 950 and dep == 20)
ns.db.settings.ahHours = 2 assert(select(3, H.Evaluate("x")) == 5) ns.db.settings.ahHours = 8 assert(select(3, H.Evaluate("x")) == 20)
ns.db.settings.ahHours = 12 assert(H.Hours() == 8) ve = 1 assert(select(3, H.Evaluate("x")) == 1) ve = 100
ns.db.settings.ahNeutral = true assert(select(2, H.Evaluate("x")) == 850) ns.db.settings.ahNeutral = nil ns.db.settings.ahHours = nil
au, ve = 110, 100 v = H.Evaluate("x") assert(v == "close", v)
au, ve = 100, 100 v = H.Evaluate("x") assert(v == "vendor", v)
au = nil v = H.Evaluate("x") assert(v == "vendor")
ve = 0 assert(H.Evaluate("x") == nil)
-- cooldowns
IsPlayerSpell = function(id) return id == 17187 or id == 11479 end
C_Spell.GetSpellCooldown = function(id) return { startTime = GetTime() - 100, duration = 86400 } end
ns.Cooldowns.Read()
local cl = ns.Cooldowns.List()
print("cooldowns", #cl, cl[1] and cl[1].name, cl[1] and ns.Cooldowns.LeftText(cl[1].left))
assert(#cl == 1 and cl[1].name == "Transmute", "transmutes merged")
ns.char.cooldowns[18560] = { name = "Mooncloth", ready = time() - 5 }
cl = ns.Cooldowns.List() assert(#cl == 2 and cl[1].name == "Mooncloth" and cl[1].left == 0)
-- sessions: empty not saved, real one saved + summary
local S = ns.Session
local n0 = #ns.db.sessions
S.Reset(true) S.start = GetTime() - 2000 S.Reset()
assert(#ns.db.sessions == n0, "empty session not saved")
S.start = GetTime() - 2000 S.coinLooted = 5000 S.moneyNet = 5000 S.items = { [2770] = { link = "|Hitem:2770::|h[Copper Ore]|h", qty = 10 } } S.xp = 300
S.Reset()
print("sessions", n0, #ns.db.sessions, ns.db.sessions[1].coin, #ns.db.sessions[1].top)
assert(#ns.db.sessions == n0 + 1)
-- AFK
local afk = true UnitIsAFK = function() return afk end
fire("PLAYER_FLAGS_CHANGED", "player") assert(S.paused and S.autoPaused, "afk pauses")
afk = false fire("PLAYER_FLAGS_CHANGED", "player") assert(not S.paused, "back resumes")
-- UI
for _, t in ipairs({ "Items", "Wealth", "Crafting", "Session" }) do ns.MainWindow.Show(t) for _, f in ipairs(TICK) do f() end ns.MainWindow.Refresh() end
ns.MainWindow.itemSearch = "copper" ns.MainWindow.Show("Items") ns.MainWindow.Refresh()
for _, pg in ipairs({ "general", "prices", "data", "mail" }) do ns.Options.Open(pg) end
fire("MAIL_SHOW") for _, f in ipairs(TICK) do f() end
-- ===== nodes & routes =====
local R, RP, Pins = ns.Routes, ns.RoutePanel, ns.Pins
local cv = CreateFrame()
cv.GetWidth = function() return 1000 end cv.GetHeight = function() return 700 end cv.GetScale = function() return 1 end
cv.GetLeft = function() return 0 end cv.GetTop = function() return 700 end cv.GetEffectiveScale = function() return 1 end cv.GetFrameLevel = function() return 1 end
local nlines = 0
local realCF = CreateFrame
WorldMapFrame.GetCanvas = function() return cv end
WorldMapFrame.GetRight = function() return 800 end UIParent.GetWidth = function() return 1920 end
local cur = { 500, 350 } GetCursorPosition = function() return cur[1], cur[2] end
local popData
StaticPopup_Show = function(which, t, _, data) popData = data local d = StaticPopupDialogs[which] return d end
-- filter
ns.db.settings.seedNodes = false
ns.db.nodes[1429] = {
  { name = "Gold Vein", kind = "Mining", x = 0.2, y = 0.2, count = 1, objectID = 1734 },
  { name = "Gold Vein", kind = "Mining", x = 0.8, y = 0.2, count = 1, objectID = 1734 },
  { name = "Gold Vein", kind = "Mining", x = 0.8, y = 0.8, count = 1, objectID = 1734 },
  { name = "Gold Vein", kind = "Mining", x = 0.2, y = 0.8, count = 1, objectID = 1734 },
  { name = "Gold Vein", kind = "Mining", x = 0.205, y = 0.805, count = 1, objectID = 1734 },
  { name = "Copper Vein", kind = "Mining", x = 0.5, y = 0.5, count = 3, objectID = 1731 },
}
ns.Gathering.ClearMapCache()
ns.db.settings.pinFilter.Mining = true ns.db.settings.pinsOnlyMyProfessions = false
local types = RP.NodeTypes(1429) print("types", #types, types[1].name, types[1].count)
assert(#types == 2 and types[1].name == "Gold Vein" and types[1].count == 5)
local function shown() local n = 0 for _, x in ipairs(ns.Gathering.NodesForMap(1429)) do if Pins.Shown(x) then n = n + 1 end end return n end
assert(shown() == 6)
RP.Open()
RP.ToggleNode("Gold Vein") assert(shown() == 5, "only gold")
RP.ToggleNode("Copper Vein") assert(shown() == 6)
RP.ToggleNode("Copper Vein") assert(shown() == 5)
-- auto route
local r = RP.RouteFromNodes()
print("auto", r.name, R.Points(r), table.concat(r.pts, " "), r.nodes and r.nodes[1])
assert(R.Points(r) == 4 and r.name == "Gold Vein route" and r.nodes[1] == "Gold Vein")
-- no crossing: perimeter of the square is 0.6*4
local per = 0 for i = 1, 4 do local j = i % 4 + 1 per = per + math.sqrt((r.pts[j*2-1]-r.pts[i*2-1])^2 + (r.pts[j*2]-r.pts[i*2])^2) end
assert(per < 2.45, "tour has no crossing " .. per)
-- 2-opt on a bigger random set never gets longer than nearest neighbour
math.randomseed(7) local many = {} for i = 1, 120 do many[i] = { x = math.random(), y = math.random() } end
local path = R.Through(many) assert(#path >= 200)
-- export / import
local text = R.Export(r) print("export", text)
local r2, err = R.Import("  " .. text .. "\n") assert(r2, err)
assert(r2.map == 1429 and r2.loop and R.Points(r2) == 4 and r2.nodes[1] == "Gold Vein")
for i = 1, #r.pts do assert(math.abs(r.pts[i] - r2.pts[i]) < 0.00011, "roundtrip") end
assert(not R.Import("hello")) assert(not R.Import(text:sub(1, -3))) assert(not R.Import((text:gsub("LOA1", "LOA9"))))
assert(not R.Import("LOA1!1429!1!x!!zzzzzzzzzzzz"))
local evil = R.New(1429, "a!b|c") assert(R.Import(R.Export(evil)) == nil) -- fewer than 2 points
evil.pts = { 0, 0, 1, 1 } local e2 = R.Import(R.Export(evil)) assert(e2 and e2.name == "abc", e2 and e2.name)
-- drawing
RP.Refresh()
local d = R.New(1429)
ns.db.settings.nodeOnly = {}
RP.Edit(d) assert(RP.Editing() == d)
cur = { 500, 350 } RP.MapClick(nil, "LeftButton")      -- snaps to the copper node at .5,.5
cur = { 100, 630 } RP.MapClick(nil, "LeftButton")      -- .1,.1 no node
cur = { 300, 350 } RP.MapClick(nil, "LeftButton")
print("drawn", table.concat(d.pts, " "))
assert(d.pts[1] == 0.5 and d.pts[2] == 0.5 and d.pts[3] == 0.1 and d.pts[4] == 0.1 and #d.pts == 6)
RP.MapClick(nil, "RightButton") assert(#d.pts == 4)
cur = { 5000, 350 } RP.MapClick(nil, "LeftButton") assert(#d.pts == 4, "outside the map")
RP.DrawWorld() print("lines", NLINES) assert(NLINES >= 9)
RP.Edit(nil) assert(RP.Editing() == nil)
-- popups
StaticPopupDialogs.LEDGEROFAZEROTH_ROUTE_DELETE.OnAccept(nil, d)
for _, x in ipairs(R.List(1429)) do assert(x ~= d) end
local eb = { t = "New name!", GetText = function(self) return self.t end, SetText = function(self, v) self.t = v end, HighlightText = function() end, SetFocus = function() end, SetMaxLetters = function() end }
StaticPopupDialogs.LEDGEROFAZEROTH_ROUTE_NAME.OnAccept({ editBox = eb }, r) assert(r.name == "New name", r.name)
eb.t = text local n0 = #R.All()
StaticPopupDialogs.LEDGEROFAZEROTH_ROUTE_IMPORT.OnAccept({ editBox = eb }) assert(#R.All() == n0 + 1)
eb.t = "junk" StaticPopupDialogs.LEDGEROFAZEROTH_ROUTE_IMPORT.OnAccept({ editBox = eb }) assert(#R.All() == n0 + 1)
StaticPopupDialogs.LEDGEROFAZEROTH_ROUTE_EXPORT.OnShow({ editBox = eb }, "abc") assert(eb.t == "abc")
r.show = false ns:Fire("ROUTES") RP.DrawMinimap()
RP.ShowAllNodes() assert(shown() == 6)
SlashCmdList.LEDGEROFAZEROTH("routes") RP.Toggle(false) RP.Toggle(true)
ns.Options.Open("pins")
-- auto pause: city and flight path
local S = ns.Session
assert(not S.paused, "running before")
local here = 1429 C_Map.GetBestMapForUnit = function() return here end
here = 1453 fire("ZONE_CHANGED_NEW_AREA") assert(S.paused and S.autoPaused == "city", "city pauses") print(S.PauseText())
S.TogglePause() assert(not S.paused and S.autoHold, "hand resume in city holds")
fire("ZONE_CHANGED") assert(not S.paused, "stays running")
here = 1429 fire("ZONE_CHANGED_NEW_AREA") assert(not S.paused and not S.autoHold)
local taxi = true UnitOnTaxi = function() return taxi end
fire("PLAYER_CONTROL_LOST") assert(S.paused and S.autoPaused == "taxi")
here = 1453 taxi = false fire("PLAYER_CONTROL_GAINED") assert(S.paused and S.autoPaused == "city", "lands in city")
here = 1429 fire("ZONE_CHANGED_NEW_AREA") assert(not S.paused)
S.TogglePause() here = 1453 fire("ZONE_CHANGED_NEW_AREA") here = 1429 fire("ZONE_CHANGED_NEW_AREA") assert(S.paused and not S.autoPaused, "hand pause stays")
S.TogglePause()
ns.db.settings.pauseInCity = false here = 1453 fire("ZONE_CHANGED_NEW_AREA") assert(not S.paused) ns.db.settings.pauseInCity = nil here = 1429 fire("ZONE_CHANGED")
ns.Options.Open("general")
-- tooltips: one hook, alt counts
assert(TTF, "tooltip hook registered")
local tl = {}
GameTooltip.AddLine = function(_, a) tl[#tl + 1] = tostring(a) end
GameTooltip.AddDoubleLine = function(_, a, b) tl[#tl + 1] = tostring(a) .. " = " .. tostring(b) end
GameTooltip.GetItem = function() return "Copper Ore", "|Hitem:2770::|h[Copper Ore]|h" end
ns.db.chars["Juns Bank-Test"].inv = { bags = { [2770] = 40 }, bank = { [2770] = 10 } }
TTF(GameTooltip, { id = 2770 })
local joined = table.concat(tl, "\n") print(joined)
assert(joined:find("Juns Bank") and joined:find("40 bags, 10 bank"), "alt counts")
assert(select(2, joined:gsub("Juns Bank", "")) == 1, "once")
ns.db.settings.altTooltip = false tl = {} TTF(GameTooltip, { id = 2770 }) assert(not table.concat(tl):find("40 bags"))
-- a broken tooltip feature does not stop the others
geterrorhandler = function() return function() end end
ns.OnItemTooltip(function() error("boom") end)
local n0 = #ns.errors tl = {} ns.db.settings.altTooltip = nil TTF(GameTooltip, { id = 2770 }) assert(#tl > 0 and #ns.errors > n0)
-- trainer cost must not be filed under a stale mailbox
do
  local function spent(cat) local b = ns.char.days[ns.DayKey()] return (b and b.exp[cat]) or 0 end
  t0 = t0 + 60
  fire("PLAYER_MONEY") -- sync
  fire("MAIL_SHOW") -- close event never arrives
  local m0, tr0 = spent("mail"), spent("trainer")
  fire("TRAINER_SHOW") money = money - 140000 fire("PLAYER_MONEY") fire("TRAINER_CLOSED")
  assert(spent("trainer") - tr0 == 140000 and spent("mail") == m0, "trainer, not mail")
  -- mailbox flag left on, window gone: not mail
  fire("MAIL_SHOW") MailFrame = CreateFrame("Frame") MailFrame:Hide()
  local o0 = spent("other") m0 = spent("mail")
  money = money - 100 fire("PLAYER_MONEY")
  assert(spent("mail") == m0 and spent("other") - o0 == 100, "hidden mailbox")
  MailFrame:Show() fire("MAIL_SHOW") money = money - 30 fire("PLAYER_MONEY")
  assert(spent("mail") - m0 == 30, "open mailbox still mail")
  fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 17) MailFrame = nil
end

do
  local HBD = LibStub("HereBeDragons-2.0")
  local P = LibStub("HereBeDragons-Pins-2.0")
  local added = {}
  P.RemoveAllMinimapIcons = function(_, ref) if ref ~= "LedgerOfAzerothNotes" then added = {} end end
  P.AddMinimapIconMap = function(_, ref, f, map, x, y) added[#added + 1] = f f:Show() end
  HBD.GetPlayerZone = function() return 1429 end
  local px, py = 0.5, 0.5
  HBD.GetPlayerZonePosition = function() return px, py, 1429 end
  HBD.GetZoneSize = function() return 3000, 2000 end
  ns.db.settings.pinsMinimap = true ns.db.settings.nodeOnly = {}
  ns.db.settings.pinFilter = { Mining = true, Herbalism = true, Fishing = true, Container = true }
  ns.db.settings.pinsOnlyMyProfessions = false
  local alphas = {}
  ns.Pins.RefreshMinimap(true)
  print("mini pins", #added, ns.Pins.miniCount)
  assert(#added > 0)
  local f = added[1]
  local set
  f.SetAlpha = function(_, a) set = a end
  px, py = f.node.x + 30 / 3000, f.node.y  -- 30 yards east
  ns.Pins.HideNear() assert(set == 0 and rawget(f, "near"), "near pin hidden")
  px = f.node.x + 90 / 3000 ns.Pins.HideNear() io.stderr:write("DBG ", tostring(set), " ", tostring(f.near), " ", tostring(ns.db.settings.pinAlpha), " ", tostring(ns.db.settings.pinHideYards), "\n") assert(set and set > 0 and not rawget(f, "near"), "far pin back")
  ns.db.settings.pinHideYards = 0 px = f.node.x set = nil ns.Pins.HideNear() assert(set ~= 0 and not rawget(f, "near"), "off")
  ns.db.settings.pinHideYards = 60
end

-- 1.3.0: share strings, guides, results, tracker, alerts, route stats
function Frame:SetText(t) rawset(self, "_text", t) end
function Frame:GetText() return rawget(self, "_text") end
SOUNDS = 0 PlaySound = function() SOUNDS = SOUNDS + 1 end PlaySoundFile = function() SOUNDS = SOUNDS + 1 end
StaticPopup_Show = function(_, _, _, fn) if type(fn) == "function" then fn() end end
-- the sell hint test above swapped the price functions
ns.Prices.Auction = function() return 2500, "TSM" end ns.Prices.Vendor = function() return 150 end ns.Prices.IsBoP = function() return false end
GetInstanceInfo = function() return "Elwynn Forest", "none", 0, "", 0, 0, false, 0 end
fire("PLAYER_ENTERING_WORLD")
if ns.Session.paused then ns.Session.TogglePause() end
if ns.Segments.Farming() then ns.Segments.StopFarm() end
do
  local G, T, S = ns.Guides, ns.Tracker, ns.Share
  -- share strings
  local val = { a = "x|y\nz", n = 12.5, neg = -3, t = { 1, 2, { deep = true } }, [5] = "five", f = false, big = 123456789012, c = 0.4523 }
  local enc = S.Encode("LOAT1", val)
  assert(enc:match("^LOAT1!") and not enc:find("|"), enc)
  local tag, back = S.Decode(enc)
  assert(tag == "LOAT1" and back.a == "x|y\nz" and back.n == 12.5 and back.neg == -3 and back.t[3].deep == true and back[5] == "five"
    and back.f == false and back.big == 123456789012 and math.abs(back.c - 0.4523) < 1e-9, "roundtrip")
  assert(S.Decode(enc:sub(1, -10)) == nil, "cut off")
  assert(S.Decode(enc:sub(1, 20) .. "A" .. enc:sub(22)) == nil or enc:sub(21, 21) == "A", "changed")
  assert(S.Decode("hello") == nil)
  local tag2 = S.Decode("  " .. enc:sub(1, 30) .. "\n" .. enc:sub(31) .. " \n") assert(tag2 == "LOAT1", "line breaks in paste")
  local all = {} for i = 0, 255 do all[#all + 1] = string.char(i) end all = table.concat(all)
  assert(S.FromBase64(S.ToBase64(all)) == all) assert(S.FromBase64(S.ToBase64("ab")) == "ab") assert(S.FromBase64(S.ToBase64("a")) == "a")
  assert(S.Deserialize("s99:abc") == nil and S.Deserialize("{s1:a") == nil and S.Deserialize(string.rep("{", 50) .. string.rep("}", 50)) == nil)
  assert(S.Deserialize("n5;x") == nil, "trailing junk")
  assert(S.CleanText("a|cffff0000b\nc", 100) == "a/cffff0000b c" and S.CleanText("ab\ncd", 3, true) == "ab\n")

  -- starter guides
  local st = G.Starters()
  print("starter guides", #st)
  assert(#st > 50, "starters " .. #st)
  local function find(node) for _, g in ipairs(st) do if g.nodes[1] == node then return g end end end
  local copper, tin, peace = find("Copper Vein"), find("Tin Vein"), find("Peacebloom")
  assert(copper and copper.prof == "Mining" and copper.skill == 1 and copper.items[1] == 2770 and copper.spawns >= 40, "copper guide")
  assert(G.Fits(copper))
  local ok, why = G.Fits(tin) assert(not ok and why:find("Mining 65"), why)
  ok, why = G.Fits(peace) assert(not ok and why == "needs Herbalism", tostring(why))
  assert(G.Get(copper.id) == copper)

  -- run the copper guide
  ns.db.settings.nodeOnly = { ["Gold Vein"] = true }
  SlashCmdList.LEDGEROFAZEROTH("guides") for _, f in ipairs(TICK) do f() end
  local M = copper.map
  assert(M ~= 1429)
  -- away from the zone: everything is set up, the farm session waits
  assert(G.Start(copper.id))
  local _, run0 = G.Running()
  assert(run0.waiting and not ns.Segments.Farming(), "waits for the zone")
  SlashCmdList.LEDGEROFAZEROTH("guides") ns.SetHUDShown(true) for _, f in ipairs(TICK) do f() end
  G.CheckArrival() assert(not ns.Segments.Farming(), "still away")
  local oldBest = C_Map.GetBestMapForUnit
  C_Map.GetBestMapForUnit = function() return M end
  fire("ZONE_CHANGED_NEW_AREA")
  assert(not run0.waiting, "arrived")
  local fs = ns.Segments.Farm()
  assert(fs and fs.guide == copper.id, "farm for guide")
  assert(ns.db.settings.nodeOnly["Copper Vein"] and not ns.db.settings.nodeOnly["Gold Vein"], "node filter")
  local r = G.RouteOf(copper.id)
  assert(r and r.show and r.map == copper.map and ns.Routes.Points(r) > 5 and r.guide == copper.id, "route")
  assert(T.Find(2770) and T.Find(2770).src == copper.id, "tracked")
  ns.SetHUDShown(true) for _, f in ipairs(TICK) do f() end

  local HBD = LibStub("HereBeDragons-2.0")
  local px, py = 0.30, 0.40
  local pmap = M
  HBD.GetPlayerZonePosition = function() return px, py, pmap end
  HBD.GetZoneSize = function() return 3000, 2000 end
  local function mine(x, y, n)
    px, py = x, y
    fire("UNIT_SPELLCAST_SENT", "player", "Copper Vein", "cgm" .. n, 2575) fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cgm" .. n, 2575)
    LOOTGUID = "GameObject-0-1-0-1-1731-abc"
    fire("LOOT_READY") fire("LOOT_SLOT_CLEARED", 1) fire("LOOT_SLOT_CLEARED", 2) fire("LOOT_CLOSED")
  end
  local yield0 = ns.db.nodeYield["Copper Vein"] and ns.db.nodeYield["Copper Vein"].n or 0
  t0 = t0 + 30 mine(0.30, 0.40, 1)
  t0 = t0 + 30 mine(0.50, 0.60, 2)
  t0 = t0 + 30 mine(0.70, 0.40, 3)
  fs = ns.Segments.Farm()
  assert(fs.gathers == 3, "gathers " .. fs.gathers)
  assert(ns.db.nodeYield["Copper Vein"].n == yield0 + 3, "yield count")
  local yy = ns.db.nodeYield["Copper Vein"] for k, v in pairs(yy.items) do print("YIELD", k, v) end print("YN", yy.n, ns.Prices.LinkFor(2771), ns.Prices.Vendor("item:2771"), ns.Prices.Auction("item:2771"), ns.db.settings.priceSource, ns.GetItemInfo("item:2771"))
  local avg = ns.Gathering.Yield("Copper Vein") assert(avg and avg > 0, "avg per gather")
  assert(#ns.Gathering.Yields() >= 1)
  assert(ns.Segments.FarmItems()[2771] == 9, "farm items")
  assert(T.Looted()[2771] == 9)
  -- survives a logout
  fire("PLAYER_LOGOUT")
  local saved = ns.char.farmSession
  assert(saved and saved.guide == copper.id and saved.items[2771] == 9 and saved.gathers == 3 and #saved.spots == 3, "saved farm")
  ns.char.farmSession = nil
  fire("PLAYER_ENTERING_WORLD")
  t0 = t0 + 120
  for _, f in ipairs(TICK) do f() end
  local rec = G.Stop()
  assert(rec and rec.guide == copper.id and rec.gathers == 3 and rec.spots and #rec.spots == 3 and rec.map == M, "record " .. tostring(rec and rec.map))
  assert(rec.items[2771] == 9, "items " .. tostring(rec.items[2771]))
  assert(not ns.Segments.Farming() and not G.Running(), "stopped")
  assert(ns.db.settings.nodeOnly["Gold Vein"] and not ns.db.settings.nodeOnly["Copper Vein"], "filter restored")
  assert(r.show == false, "route hidden")
  assert(not T.Find(2770), "untracked")
  local m = G.Measured(copper)
  assert(m.mine and m.mine.runs == 1 and m.mineGPH > 0 and m.from == "you", "measured")
  print("copper run", rec.duration, m.mineGPH)

  -- results: export, own is refused, another tester's is added and replaced
  local res = G.ExportResult(copper.id)
  assert(res and res:match("^LOAR1!"))
  local okI, msg = G.ImportText(res) assert(not okI and msg:find("your own"), msg)
  local _, t = S.Decode(res)
  t.k = "abcdef12"
  local other = S.Encode("LOAR1", t)
  okI, msg = G.ImportText(other) assert(okI and msg:find("Added a result"), msg)
  okI, msg = G.ImportText(other) assert(okI and msg:find("Updated"), msg)
  assert(#G.Others(copper.id) == 1)
  m = G.Measured(copper) assert(m.others and m.others.testers == 1 and m.othersGPH > 0 and m.from == "you")
  t.g = "unknownguide" t.k = "abcdef13"
  okI, msg = G.ImportText(S.Encode("LOAR1", t)) assert(okI and msg:find("do not have"), msg)
  okI, msg = G.ImportText(S.Encode("LOAR9", t)) assert(not okI and msg:find("newer"), msg)
  okI, msg = G.ImportText(S.Encode("LOAR1", { g = "x" })) assert(not okI and msg:find("damaged"), msg)

  -- a guide from the farm session
  local draft = G.FromFarm(rec)
  assert(draft.kind == "gather" and draft.nodes[1] == "Copper Vein" and draft.prof == "Mining" and draft.skill == 1 and draft.items and draft.rate.time >= 60, "draft")
  assert(draft.name == "Copper Vein in Elwynn Forest", draft.name)
  ns.GuideEditor.FromFarm(rec)
  ns.GuideEditor.Save(false)
  local mineG for _, g in ipairs(G.Own()) do if g.name == "Copper Vein in Elwynn Forest" then mineG = g end end
  assert(mineG and mineG.mine and mineG.route and mineG.route:match("^LOA1!" .. M .. "!") and mineG.nodes[1] == "Copper Vein" and mineG.v == 1, "saved guide")
  assert(G.Measured(mineG).authorGPH > 0, "author rate")
  -- change it: same id, newer version
  ns.GuideEditor.Open(mineG)
  ns.GuideEditor.Save(false)
  assert(ns.db.guides[mineG.id] == mineG and mineG.v == 2 and mineG.route, "changed in place")

  -- share it
  local text = G.Export(mineG)
  assert(text:match("^LOAG1!"))
  okI, msg = G.ImportText(text) assert(not okI and msg:find("yourself"), msg)
  ns.db.guides[mineG.id] = nil
  okI, msg = G.ImportText(text) assert(okI and msg:find("Added"), msg)
  local imp = ns.db.guides[mineG.id]
  assert(imp.imported and not imp.mine and imp.route == mineG.route and imp.name == mineG.name and imp.rate.time == mineG.rate.time, "imported")
  okI, msg = G.ImportText(text) assert(okI and msg:find("Updated"), msg)
  ns.db.guides[mineG.id].v = 99 okI, msg = G.ImportText(text) assert(not okI and msg:find("newer"), msg)
  ns.db.guides[mineG.id] = mineG
  -- a guide with junk in it
  local _, gt = S.Decode(text)
  gt.name = "|cffff0000Evil|r" gt.text = string.rep("x", 5000) gt.route = "nope" gt.items = { "a", 5, -1 } gt.id = "bad id!"
  okI = G.ImportText(S.Encode("LOAG1", gt)) assert(not okI, "bad id refused")
  gt.id = "abc123"
  okI, msg = G.ImportText(S.Encode("LOAG1", gt)) assert(okI, msg)
  local junk = ns.db.guides.abc123
  assert(not junk.name:find("|") and #junk.text == 2000 and junk.route == nil and #junk.items == 1 and junk.items[1] == 5, "cleaned")
  okI, msg = G.ImportText(ns.Routes.Export(r)) assert(not okI and msg:find("route"), msg)
  okI = G.ImportText(text:sub(1, 40)) assert(not okI)
  ns.GuideEditor.CopyOf(copper) ns.GuideEditor.Save(false)
  local copy for _, g in ipairs(G.Own()) do if g.name:find("%(mine%)") then copy = g end end
  assert(copy, "no copy") print("copy", copy.name, copy.mine, copy.nodes and copy.nodes[1], copy.map, copper.map, copy.starter)
  assert(copy.mine and copy.name:find("%(mine%)") and copy.nodes and copy.map == copper.map and not copy.starter, "copy")

  -- own guide: its route comes from the text
  assert(G.Start(mineG.id))
  local r2 = G.RouteOf(mineG.id) assert(r2 and r2.map == M and r2.show and r2.guide == mineG.id, "own route")
  G.Stop()
  assert(r2.show == false)
  -- stopping the farm session ends the guide
  G.Start(mineG.id) ns.Segments.ToggleFarm() assert(not G.Running(), "farm stop ends guide")
  -- a guide left over with no farm session
  ns.char.guideRun = { id = mineG.id } G.Stop() assert(not ns.char.guideRun)

  -- Guides, Farms and Gathering tabs with everything open
  ns.MainWindow.guideFilter.open = (G.Own()[1] or {}).id or false
  ns.MainWindow.Show("Guides") ns.MainWindow.guideFilter.open = copper.id
  ns.MainWindow.guideFilter.fits = false
  G.Start(copper.id)
  for _, tab in ipairs({ "guides", "farms", "gathering", "session", "loot" }) do SlashCmdList.LEDGEROFAZEROTH(tab) for _, f in ipairs(TICK) do f() end end
  ns.MainWindow.guideFilter.search = "copper" ns.MainWindow.Show("Guides") ns.MainWindow.guideFilter.search = ""
  ns.MainWindow.guideFilter.fits = true ns.MainWindow.Show("Guides")
  -- a dungeon guide with every new field, shared and imported, on its page
  do
    local dg = G.Save({ name = "Deadmines gold run", kind = "dungeon", mount = "partly", group = 5, loop = 25, instance = "The Deadmines",
      rep = "Stormwind", standing = "Honored", steps = { "Enter from Moonbrook.", "Clear to the first boss.", "Reset at the entrance." },
      mobs = { "Rhahk'Zor", "Sneed" }, gear = { { id = 2901, note = "for the ore" }, { id = 2459 } }, items = { 2771 } })
    local text = G.Export(dg)
    local back = (function()
      local ok, t = ns.Share.Decode(text, "LOAG1") return ok and t or t
    end)()
    local V = ns.MainWindow.views.Guides
    ns.MainWindow.guideFilter.fits = false
    ns.MainWindow.guideFilter.open = dg.id ns.MainWindow.Show("Guides")
    for _, w in ipairs({ 520, 726, 1000 }) do assert(V:Render(w) > 400, "guide page height") end
    local p = V.page
    assert(rawget(p, "shown") and rawget(p.mobs, "shown") and rawget(p.gear, "shown") and #p.gear.rows.list == 2 and #p.mobs.rows.list == 2, "page lists")
    assert(rawget(p.how.steps.list[3], "shown"), "three steps")
    ns.MainWindow.guideFilter.open = false
    for _, k in ipairs({ "all", "dungeon", "rep", "gather", "quest" }) do ns.MainWindow.guideFilter.kind = k assert(V:Render(726) > 100, "kind " .. k) end
    local nShown = 0 for _, c in ipairs(V.cards.list) do if rawget(c, "shown") then nShown = nShown + 1 end end
    ns.MainWindow.guideFilter.kind = "dungeon" V:Render(726)
    local n2 = 0 for _, c in ipairs(V.cards.list) do if rawget(c, "shown") then n2 = n2 + 1 end end
    assert(n2 == 1, "only the dungeon guide: " .. n2)
    ns.MainWindow.guideFilter.kind = "all" ns.MainWindow.guideFilter.fits = true
    -- cleaned on import: bad values dropped, good ones kept
    local t = { id = "zzrep77", name = "X", kind = "rep", mount = "fly", group = 99, loop = 30, rep = "Timbermaw Hold", standing = "Best friends",
      steps = { "a", "", "b" }, mobs = { "Deadwood Shaman" }, gear = { { id = 5 , note = "n" }, { id = "x" } } }
    local ok, msg = G.ImportText(ns.Share.Encode("LOAG1", t))
    local got = ns.db.guides["zzrep77"]
    print("IMP", ok, msg, got and got.kind, got and got.mount, got and got.group, got and got.loop, got and got.rep, got and got.standing, got and got.steps and #got.steps, got and got.gear and #got.gear) assert(ok and got and got.kind == "rep" and got.mount == nil and got.group == nil and got.loop == 30 and got.rep == "Timbermaw Hold"
      and got.standing == nil and #got.steps == 2 and #got.gear == 1 and got.mobs[1] == "Deadwood Shaman", "clean import " .. tostring(msg))
    G.Delete("zzrep77", true) G.Delete(dg.id, true)
  end
  G.Stop()
  G.Delete(copy.id, true) assert(not ns.db.guides[copy.id])

  -- stop while still travelling
  C_Map.GetBestMapForUnit = oldBest
  G.Start(copper.id) assert(G.Running() and not ns.Segments.Farming()) G.Stop() assert(not G.Running())
  pmap = 1429
  -- tracker
  T.Clear()
  assert(T.Add(2775, 5)) assert(not T.Add(2775)) assert(T.Find(2775).target == 5)
  T.Toggle(2775) assert(not T.Find(2775))
  for i = 1, 8 do T.Add(3000 + i) end assert(not T.Add(4000), "max 8") T.Clear()
  assert(T.ParseTarget("200g").gold == 2000000 and T.ParseTarget("200").gold == 2000000 and T.ParseTarget("45m").secs == 2700
    and T.ParseTarget("1h30m").secs == 5400 and T.ParseTarget("1h").secs == 3600 and T.ParseTarget("off") == false and T.ParseTarget("abc") == nil)
  local toasts = {}
  local realToast = ns.Toast
  ns.Toast = function(icon, title, text) toasts[#toasts + 1] = title realToast(icon, title, text) end
  T.Add(2771, 5) T.CheckTargets()
  assert(#toasts == 1 and toasts[1] == "Target reached" and T.Find(2771).reached, "target toast")
  T.CheckTargets() assert(#toasts == 1, "only once")
  SlashCmdList.LEDGEROFAZEROTH("track 2775 10") assert(T.Find(2775).target == 10)
  SlashCmdList.LEDGEROFAZEROTH("track |cffffffff|Hitem:2776::|h[Gold Ore]|h|r 3") assert(T.Find(2776) and T.Find(2776).target == 3, "track link")
  SlashCmdList.LEDGEROFAZEROTH("track") SlashCmdList.LEDGEROFAZEROTH("untrack 2775") assert(not T.Find(2775))
  for _, f in ipairs(TICK) do f() end
  SlashCmdList.LEDGEROFAZEROTH("untrack all") assert(#T.List() == 0)
  -- big drop
  ns.db.settings.dropAlert = 0.5
  T.best = nil
  t0 = t0 + 5 LOOTGUID = "Creature-0-1-0-1-1234-abc" fire("LOOT_READY") fire("LOOT_SLOT_CLEARED", 1) fire("LOOT_CLOSED")
  assert(toasts[#toasts]:find("Big drop") and T.best and T.best.value >= 7500, "big drop " .. tostring(toasts[#toasts]))
  ns.db.settings.dropAlert = 25
  local n0 = #toasts
  t0 = t0 + 5 fire("LOOT_READY") fire("LOOT_SLOT_CLEARED", 2) fire("LOOT_CLOSED")
  assert(#toasts == n0, "under the threshold")
  -- farm target
  local okT, msgT = T.SetFarmTarget("1g") assert(not okT and msgT:find("Start a farm"), msgT)
  ns.Segments.StartFarm()
  okT, msgT = T.SetFarmTarget("1g") assert(okT and ns.Segments.Farm().target.gold == 10000, msgT)
  SlashCmdList.LEDGEROFAZEROTH("farms") for _, f in ipairs(TICK) do f() end
  t0 = t0 + 70 fire("LOOT_READY") fire("LOOT_SLOT_CLEARED", 1) fire("LOOT_SLOT_CLEARED", 2) fire("LOOT_CLOSED")
  for _, f in ipairs(TICK) do f() end
  assert(toasts[#toasts] == "Farm target reached", tostring(toasts[#toasts]))
  SlashCmdList.LEDGEROFAZEROTH("target 1m") assert(ns.Segments.Farm().target.secs == 60)
  for _, f in ipairs(TICK) do f() end
  assert(toasts[#toasts] == "Farm time is up", tostring(toasts[#toasts]))
  SlashCmdList.LEDGEROFAZEROTH("target off") assert(ns.Segments.Farm().target == nil)
  ns.Toast = realToast
  assert(SOUNDS > 0)

  -- route stats: walk a square route twice
  for _, x in ipairs(ns.Routes.All()) do x.show = false end
  local rt = ns.Routes.New(1429, "Square", { 0.2, 0.2, 0.4, 0.2, 0.4, 0.4, 0.2, 0.4 })
  local path = { { 0.2, 0.2 }, { 0.3, 0.2 }, { 0.4, 0.2 }, { 0.4, 0.3 }, { 0.4, 0.4 }, { 0.3, 0.4 }, { 0.2, 0.4 }, { 0.2, 0.3 }, { 0.2, 0.2 } }
  local laps = 0
  ns:Listen("ROUTE_LAP", function() laps = laps + 1 end)
  for _ = 1, 2 do
    for _, p in ipairs(path) do px, py = p[1], p[2] t0 = t0 + 20 ns.Routes.Tick() end
  end
  local rs = ns.Routes.Stats(rt)
  assert(rs and rs.laps == 2 and laps == 2 and rs.bestLap and rs.time > 0, "laps " .. tostring(rs and rs.laps))
  local fr, prog = ns.Routes.Following() assert(fr == rt and prog >= 0)
  mine(0.2, 0.3, 9)
  assert(rt.stats.gathers == 1, "gathered on the route")
  px, py = 0.9, 0.9 t0 = t0 + 200 ns.Routes.Tick() ns.Routes.Tick() t0 = t0 + 200 ns.Routes.Tick()
  assert(ns.Routes.Following() == nil, "left the route")
  SlashCmdList.LEDGEROFAZEROTH("farms") for _, f in ipairs(TICK) do f() end
  ns.Segments.StopFarm()
  assert(ns.Routes.Following() == nil)
  ns.Routes.Delete(rt)

  -- commands, options, editor, import window
  SlashCmdList.LEDGEROFAZEROTH("guide stop") SlashCmdList.LEDGEROFAZEROTH("guide import") SlashCmdList.LEDGEROFAZEROTH("help")
  ns.Options.Open("tracking") ns.Options.Open("about")
  ns.GuideEditor.Open({ kind = "farm", map = 1429 }) ns.GuideEditor.Save(false)
  assert(G.Own()[1].name == nil or true)
  ns.Data.Reset("farms") assert(#ns.db.farmSessions == 0)
end
-- 1.3.1: a reached gold goal pops up with a sound, once
do
  local GG = ns.Goals
  local seen = {}
  local realToast = ns.Toast
  ns.Toast = function(icon, title, text) seen[#seen + 1] = { icon = icon, title = title, text = text } realToast(icon, title, text) end
  local s0 = SOUNDS
  local open = GG.Add(math.floor(GG.Gold("account") / 10000) + 5000, "account")
  assert(not open.done and #seen == 0 and SOUNDS == s0, "open goal stays quiet")
  local g = GG.Add(1, "account")
  assert(g.done, "goal reached")
  assert(#seen == 1 and seen[1].title == "Gold goal reached" and seen[1].text:find("all characters", 1, true) and seen[1].icon:find("Coin"), "goal toast")
  assert(SOUNDS == s0 + 1, "goal sound")
  GG.Check() fire("PLAYER_MONEY") assert(#seen == 1 and SOUNDS == s0 + 1, "goal popup only once")
  ns.db.settings.alertSound = false
  local g3 = GG.Add(1, ns.charKey)
  assert(#seen == 2 and SOUNDS == s0 + 1, "no sound when sounds are off")
  ns.db.settings.alertSound = nil
  GG.Remove(open.id) GG.Remove(g.id) GG.Remove(g3.id)

  -- notes on goals
  local noted = GG.Add(1, "account", nil, "  Dual spec  ")
  assert(noted.note == "Dual spec", "note trimmed: " .. tostring(noted.note))
  assert(seen[#seen].title == "Gold goal reached: Dual spec", "note in popup: " .. tostring(seen[#seen].title))
  assert(GG.Get(noted.id) == noted)
  GG.SetNote(noted.id, "Epic mount") assert(noted.note == "Epic mount")
  GG.SetNote(noted.id, "   ") assert(noted.note == nil, "empty clears")
  assert(GG.SetNote(99999, "x") == nil, "unknown goal")
  local long = GG.Add(1, "account", nil, string.rep("x", 300)) assert(#long.note == GG.NOTE_LETTERS * 3, "note capped")
  local piped = GG.Add(1, "account", nil, "a|cffff0000red|r\nline") assert(not piped.note:find("|", 1, true) and not piped.note:find("\n"), "note cleaned")
  -- UTF-8: never cut a character in half
  assert(ns.Share.CleanText("\195\166\195\184\195\165", 3) == "\195\166", "utf8 cut")
  assert(ns.Share.CleanText("ab\226\130\172", 4) == "ab", "utf8 cut 3-byte")
  assert(ns.Share.CleanText("ab\226\130\172", 5) == "ab\226\130\172", "whole char kept")
  -- the note popup
  local dlg = StaticPopupDialogs["LEDGEROFAZEROTH_GOAL_NOTE"]
  local boxText = ""
  local fake = { data = noted.id, editBox = { SetText = function(_, t) boxText = t end, GetText = function() return boxText end, HighlightText = function() end } }
  GG.SetNote(noted.id, "Dual spec")
  dlg.OnShow(fake) assert(boxText == "Dual spec", "popup shows the note")
  boxText = "Riding skill" dlg.OnAccept(fake) assert(noted.note == "Riding skill")
  local hidden = false
  local eb = { GetText = function() return "" end, GetParent = function() return { data = noted.id, Hide = function() hidden = true end } end }
  dlg.EditBoxOnEnterPressed(eb) assert(noted.note == nil and hidden, "enter with empty text clears")
  GG.Remove(noted.id) GG.Remove(long.id) GG.Remove(piped.id)

  -- /loa goal with a note
  local function last() return ns.db.goals[#ns.db.goals] end
  local n0 = #ns.db.goals
  SlashCmdList.LEDGEROFAZEROTH("goal 50g me Note: Dual spec")
  assert(#ns.db.goals == n0 + 1 and last().target == 500000 and last().scope == ns.charKey and last().note == "Dual spec" and not last().deadline, "goal 50g me note")
  GG.Remove(last().id)
  SlashCmdList.LEDGEROFAZEROTH("goal 5000 30 Epic mount")
  assert(last().target == 50000000 and last().scope == "account" and last().deadline and last().note == "Epic mount", "goal days note")
  GG.Remove(last().id)
  SlashCmdList.LEDGEROFAZEROTH("goal 100 Something nice")
  assert(last().scope == "account" and last().note == "Something nice" and not last().deadline, "me inside a word is not me")
  GG.Remove(last().id)
  SlashCmdList.LEDGEROFAZEROTH("goal 100 me 7")
  assert(last().scope == ns.charKey and last().deadline and last().note == nil, "me then days")
  GG.Remove(last().id)
  SlashCmdList.LEDGEROFAZEROTH("goal 100 note")
  assert(last().note == nil, "a bare note word is no note")
  GG.Remove(last().id)
  SlashCmdList.LEDGEROFAZEROTH("goal") assert(#ns.db.goals == n0, "usage only")
  assert(#ns.db.goals == n0)

  -- the input row in the Goals tab
  local MWx = ns.MainWindow
  MWx.Show("Goals")
  local gi = MWx.goalInputs
  assert(gi and gi.note, "note box")
  gi.amount:SetText("75") gi.days:SetText("") gi.note:SetText("Dual spec")
  MWx.AddGoal("account")
  assert(last().target == 750000 and last().note == "Dual spec" and last().scope == "account", "added from the window")
  assert(gi.note:GetText() == "" and gi.amount:GetText() == "", "boxes cleared")
  gi.amount:SetText("") MWx.AddGoal("account") assert(last().target == 750000, "needs an amount")
  MWx.LayoutGoalBar()
  for _, f in ipairs(TICK) do f() end
  SlashCmdList.LEDGEROFAZEROTH("goals") for _, f in ipairs(TICK) do f() end
  GG.SetNote(last().id, nil) for _, f in ipairs(TICK) do f() end
  GG.Remove(last().id)
  ns.Toast = realToast
end
print("GUIDES OK")
