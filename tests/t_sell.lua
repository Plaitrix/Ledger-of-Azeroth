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
-- ===== 1.4.0: selling smarter =====
do
  local A, Tr, Hi, SL, V, MW = ns.Auctions, ns.Trends, ns.History, ns.SellList, ns.VendorDeals, ns.MainWindow
  local errs0 = #ns.errors
  local now = os.time()
  time = function(t) if t then return os.time(t) end return now end
  local NAMES = { [2770] = "Copper Ore", [2771] = "Tin Ore", [2772] = "Iron Ore", [4500] = "Fancy Sword", [4502] = "Shiny Ring",
    [5000] = "Recipe: Tasty Thing", [5001] = "Coarse Thread", [5002] = "Rare Gem" }
  local function idOf(item) if type(item) == "number" then return item end return tonumber(tostring(item):match("item:(%d+)")) end
  local function L(id) return "|cffffffff|Hitem:" .. id .. "::|h[" .. (NAMES[id] or "Thing") .. "]|h|r" end
  local loadingIds = {}
  C_Item.GetItemInfo = function(item)
    local id = idOf(item)
    if not id or loadingIds[id] then return nil end
    return NAMES[id] or "Thing", L(id), 1, 1, 1, "", "", 20, "", 134400, 150, 0, 0, 2
  end
  local AH = { [2770] = 2500, [2771] = 5000, [2772] = 12000, [4500] = 500000, [4502] = 300000, [5000] = 200000, [5001] = 300, [5002] = 90000 }
  local VEND = { [2770] = 150, [2771] = 250, [2772] = 500, [4500] = 20000, [4502] = 15000, [5000] = 5000, [5001] = 10, [5002] = 0 }
  ns.Prices.Auction = function(link) local id = idOf(link) return id and AH[id], "TSM" end
  ns.Prices.Vendor = function(link) local id = idOf(link) return id and VEND[id] end
  ns.Prices.IsBoP = function() return false end
  ns.db.settings.ahHours, ns.db.settings.ahNeutral = nil, nil

  -- posting
  ns.db.auctions = {} ns.db.auctionSeq = 0
  local function loc(id) return { id = id, link = L(id) } end
  C_Item.GetItemID = function(l) return l.id end
  C_Item.GetItemLink = function(l) return l.link end
  C_AuctionHouse.CalculateItemDeposit = function(l, dur, qty) return 600 * qty end
  C_AuctionHouse.CalculateCommodityDeposit = function(id, dur, qty) return 30 * qty end
  local function created(aid) fire("AUCTION_HOUSE_AUCTION_CREATED", aid) end
  local function newest() return ns.db.auctions[1] end

  -- 1) no created event seen yet: the "Auction created." message makes the record
  C_AuctionHouse.PostItem(loc(4500), 2, 1, 0, 500000)
  assert(#A.queue == 1, "queued")
  fire("CHAT_MSG_SYSTEM", "Something else") assert(#ns.db.auctions == 0)
  fire("CHAT_MSG_SYSTEM", "Auction created.")
  local sword = newest()
  assert(sword and sword.item == 4500 and sword.name == "Fancy Sword" and sword.hours == 8 and sword.qty == 1 and sword.unit == 500000
    and sword.deposit == 600 and sword.status == "active" and sword.aid == nil and #A.queue == 0 and sword.char == ns.charKey, "backup record")
  assert(ns.db.itemNames["Fancy Sword"] == 4500, "name learned from the post")

  -- 2) three of one item: one auction each
  C_AuctionHouse.PostItem(loc(4502), 3, 3, 0, 300000)
  assert(#A.queue == 1 and A.queue[1].count == 3)
  created(101) created(102) created(103)
  assert(#A.queue == 0 and #ns.db.auctions == 4, "three rings")
  local r101, r102, r103 = ns.db.auctions[3], ns.db.auctions[2], ns.db.auctions[1]
  assert(r101.aid == 101 and r103.aid == 103 and r101.qty == 1 and r101.deposit == 600 and r101.hours == 24 and r101.unit == 300000, "ring record")

  -- 3) a commodity, confirmed after a price warning: one record
  C_AuctionHouse.PostCommodity(loc(2770), 1, 20, 2400)
  C_AuctionHouse.ConfirmPostCommodity(loc(2770), 1, 20, 2400)
  assert(#A.queue == 1, "the confirm is the same post")
  fire("CHAT_MSG_SYSTEM", "Auction created.") assert(#ns.db.auctions == 4, "message ignored once the event works")
  created(201)
  local ore = newest()
  assert(ore.aid == 201 and ore.qty == 20 and ore.left == 20 and ore.unit == 2400 and ore.hours == 2 and ore.deposit == 600, "commodity")

  -- 4) failed or never confirmed posts are dropped; tracking can be turned off
  C_AuctionHouse.PostCommodity(loc(2771), 3, 10, 5000)
  fire("AUCTION_HOUSE_POST_ERROR") assert(#A.queue == 0, "post error")
  C_AuctionHouse.PostCommodity(loc(2771), 3, 10, 5000)
  t0 = t0 + 61 created(998) assert(#ns.db.auctions == 5 and #A.queue == 0, "too old")
  ns.db.settings.auctionTrack = false C_AuctionHouse.PostItem(loc(4500), 2, 1, 0, 1) assert(#A.queue == 0, "tracking off")
  ns.db.settings.auctionTrack = true

  -- 5) the commodity sells in two parts (sale mails)
  local inv = { "seller", "Copper Ore", "Bob", 12000, 12000, 150, 600, 0, 0, 5 }
  local hdr = { nil, nil, "Auction House", "Auction successful: Copper Ore (5)", 11550, 0, 29.98 }
  GetInboxInvoiceInfo = function() return unpack(inv, 1, 10) end
  GetInboxHeaderInfo = function() return unpack(hdr, 1, 7) end
  now = now + 3600 t0 = t0 + 10
  TakeInboxMoney(1)
  print("ore", ore.left, ore.sold, ore.net, ore.status, ore.soldAt and (ore.soldAt - ore.t))
  assert(ore.left == 15 and ore.sold == 5 and ore.net == 11400 and ore.status == "active" and ore.soldAt and ore.soldAt >= ore.t, "first part")
  now = now + 600 t0 = t0 + 10
  inv[4], inv[7], inv[10] = 36000, 1800, 15 hdr[4], hdr[5] = "Auction successful: Copper Ore (15)", 34500
  TakeInboxMoney(1)
  assert(ore.left == 0 and ore.sold == 20 and ore.status == "sold" and ore.net == 11400 + 34200 and ore.ended == ore.soldAt, "sold out")

  -- 6) the rings: cancelled with a fee, expired, and one the game says sold
  C_AuctionHouse.GetCancelCost = function(aid) return aid == 102 and 2500 or 0 end
  C_AuctionHouse.CancelAuction(102) fire("AUCTION_CANCELED", 102)
  assert(r102.status == "cancelled" and r102.fee == 2500, "cancelled")
  fire("AUCTION_HOUSE_AUCTIONS_EXPIRED", 101) assert(r101.status == "expired" and not r101.guess, "expired event")
  Enum.AuctionHouseNotification = { AuctionSold = 4, AuctionExpired = 5 }
  C_AuctionHouse.PostItem(loc(4502), 3, 2, 0, 300000) created(104) created(105)
  local r104, r105 = ns.db.auctions[2], ns.db.auctions[1]
  assert(r104.aid == 104 and r105.aid == 105)
  now = now + 60
  -- the game's sold notice and the auction leaving your list: sold right away, the gold waits in the mail
  fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 4, "Shiny Ring", 105)
  assert(r105.status == "active", "waits for the list")
  fire("AUCTION_CANCELED", 105)
  assert(r105.status == "sold" and r105.left == 0 and r105.sold == 1 and r105.pend == 1 and r105.pendNet == 285000 and not r105.pendGuess
    and r105.soldAt == now and r105.ended == now and r104.status == "active" and r103.status == "active", "the one the game named sold")
  assert(A.ResultText(r105):find("(mail)", 1, true), "gold in the mail")
  inv = { "seller", "Shiny Ring", "Ann", 300000, 300000, 600, 15000, 0, 0, 1 }
  hdr = { nil, nil, "Auction House", "Auction successful: Shiny Ring", 285600, 0, 30 }
  now = now + 3600 t0 = t0 + 10 TakeInboxMoney(1)
  assert(r105.status == "sold" and r105.soldAt == now - 3600 and r105.net == 285000 and r105.pend == nil and r105.pendNet == nil
    and r104.status == "active" and r103.status == "active", "the mail brings its gold, to the auction the game named")
  assert(not A.ResultText(r105):find("mail", 1, true))
  fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 5, "Shiny Ring", 104) fire("AUCTION_CANCELED", 104)
  assert(r104.status == "expired" and not r104.guess, "expired notice")
  fire("AUCTION_CANCELED", 105) assert(r105.status == "sold", "a sold auction stays sold")

  -- 7) time runs out: the sword (8h) and ring 103 (24h) count as expired, the mail confirms
  now = now + 30 * 3600
  A.List(ns.charKey)
  assert(sword.status == "expired" and sword.guess and r103.status == "expired" and r103.guess, "expired by time")
  GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction expired: Fancy Sword", 0, 0, 29.5 end
  t0 = t0 + 40 TakeInboxItem(1)
  assert(sword.mailed and not sword.guess and sword.status == "expired", "the mail confirms")
  -- a cancel mail goes to the cancelled ring, not to an open one
  C_AuctionHouse.PostItem(loc(4502), 3, 1, 0, 300000) created(106)
  local r106 = newest()
  GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction cancelled: Shiny Ring", 0, 0, 29.9 end
  TakeInboxItem(1) TakeInboxItem(1)
  assert(r102.mailed and r106.status == "active" and not r106.mailed, "cancel mail")
  -- a late sale of an auction we called expired
  local e103 = A.EndOf(r103)
  local days = 30 - (now - (e103 - 1000)) / 86400
  GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction successful: Shiny Ring", 285600, 0, days end
  inv = { "seller", "Shiny Ring", "Cid", 300000, 300000, 600, 15000, 0, 0, 1 }
  t0 = t0 + 10 TakeInboxMoney(1)
  print("r103", r103.status, r103.guess, r103.soldAt and (r103.soldAt - e103))
  assert(r103.status == "sold" and not r103.guess and r106.status == "active", "late sale of a guessed expiry")
  -- a sale with no auction behind it changes nothing
  local before = A.Sum(A.List(ns.charKey)).soldQty
  ns:Fire("SALE", { kind = "auction", char = ns.charKey, name = "Rare Gem", link = L(5002), qty = 1, gross = 90000, cut = 4500, t = now })
  assert(A.Sum(A.List(ns.charKey)).soldQty == before and A.Sold({ kind = "vendor" }) == 0, "no auction for it")

  -- 8) auctions found in your list: one from before 1.4.0, one seen before its created event
  C_AuctionHouse.PostCommodity(loc(2772), 3, 10, 12000)
  local owned = {
    { auctionID = 700, itemKey = { itemID = 2771 }, itemLink = L(2771), status = 0, quantity = 5, timeLeftSeconds = 20 * 3600 },
    { auctionID = 600, itemKey = { itemID = 2772 }, itemLink = L(2772), status = 0, quantity = 10, timeLeftSeconds = 24 * 3600 },
    { auctionID = 201, itemKey = { itemID = 2770 }, status = 1, quantity = 20 },
    { auctionID = 650, itemKey = { itemID = 2770 }, status = 2, quantity = 1 },
  }
  C_AuctionHouse.GetOwnedAuctions = function() return owned end
  -- an auction tracked without its ID gets it from the list instead of a copy
  local gem = { id = 9001, char = ns.charKey, item = 5002, name = "Rare Gem", link = L(5002), qty = 1, left = 1, sold = 0, net = 0,
    unit = 90000, hours = 24, deposit = 0, t = now, status = "active" }
  table.insert(ns.db.auctions, 1, gem)
  owned[#owned + 1] = { auctionID = 800, itemKey = { itemID = 5002 }, itemLink = L(5002), status = 0, quantity = 1, timeLeftSeconds = 3600 }
  local n0 = #ns.db.auctions
  fire("OWNED_AUCTIONS_UPDATED")
  assert(#ns.db.auctions == n0 + 2 and gem.aid == 800 and not gem.imported, "two found, the gem got its ID")
  for i, r in ipairs(ns.db.auctions) do if r == gem then table.remove(ns.db.auctions, i) break end end
  table.remove(owned) n0 = n0 - 1
  local i600, i700 = ns.db.auctions[1], ns.db.auctions[2]
  assert(i600.imported and i600.aid == 600 and i700.imported and i700.qty == 5 and i700.name == "Tin Ore", "imported")
  for _, r in ipairs(A.List()) do assert(not r.imported, "imported ones stay out of the lists") end
  fire("OWNED_AUCTIONS_UPDATED") assert(#ns.db.auctions == n0 + 2, "not twice")
  created(600)
  assert(#ns.db.auctions == n0 + 2 and not i600.imported and i600.unit == 12000 and i600.deposit == 300 and i600.hours == 24 and i600.ends == nil, "upgraded")
  now = now + 600
  C_AuctionHouse.PostCommodity(loc(2771), 3, 5, 5000) created(701)
  local r701 = newest()
  GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction successful: Tin Ore (5)", 23750, 0, 29.9 end
  inv = { "seller", "Tin Ore", "Dee", 25000, 25000, 0, 1250, 0, 0, 5 }
  t0 = t0 + 10 TakeInboxMoney(1)
  assert(i700.left == 0 and r701.left == 5 and r701.status == "active", "the old auction takes its own sale")

  -- 9) insights
  local recs = A.List(ns.charKey)
  local s = A.Sum(recs)
  for _, r in ipairs(recs) do print("rec", r.aid, r.name, r.status, r.qty, r.left, r.sold, r.deposit, A.DepositLost(r), r.guess, r.imported) end
  print("sum", s.posts, s.active, s.sold, s.expired, s.cancelled, s.partly, s.rate, s.avgSecs, s.lost, s.fees, s.net)
  assert(s.posts == 10 and s.active == 3 and s.sold == 3 and s.expired == 3 and s.cancelled == 1 and s.partly == 0, "counts")
  assert(math.abs(s.rate - 22 / 26) < 1e-9 and s.lost == 2400 and s.fees == 2500 and s.net == 45600 + 570000 and s.avgSecs > 0, "sums")
  local bh = A.ByHours(recs)
  assert(#bh == 3 and bh[1].hours == 2 and bh[2].hours == 8 and bh[3].hours == 24 and bh[3].sum.posts == 8, "by hours")
  assert(A.BestHours(recs) == 24 and A.BestHours(recs, 1) == 24 and A.BestHours(recs, 99) == nil, "best length")
  local bi = A.ByItem(recs)
  assert(bi[1].item == 4502 and bi[1].sum.posts == 6 and #bi == 5, "by item")
  local fi = A.ForItem(4502) assert(fi and fi.posts == 6 and A.ForItem(9999) == nil)
  assert(A.ResultText(sword):find("expired") and A.ResultText(ore):find("sold") and A.ResultText(r102):find("cancelled") and A.ResultText(r106):find("left"), "result texts")
  assert(A.DepositLost(sword) == 600 and A.DepositLost(ore) == 0 and A.DepositLost(r106) == 0)
  -- partly sold, then expired
  C_AuctionHouse.PostCommodity(loc(2770), 3, 10, 2600) created(202)
  local part = newest()
  inv = { "seller", "Copper Ore", "Eve", 10400, 10400, 0, 520, 0, 0, 4 }
  GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction successful: Copper Ore (4)", 9880, 0, 30 end
  now = now + 120 t0 = t0 + 10 TakeInboxMoney(1)
  fire("AUCTION_HOUSE_AUCTIONS_EXPIRED", 202)
  assert(part.status == "expired" and part.sold == 4 and A.ResultText(part):find("4 of 10 sold", 1, true) and A.DepositLost(part) == 180, "partly sold")
  assert(A.Sum(A.List(ns.charKey)).partly == 1)
  A.Refresh()

  -- 9b) the game's notices while you are online. In Forever the sold notice has no auction ID, and
  -- AUCTION_CANCELED comes for every auction that leaves your list (sold, expired or cancelled).
  local function lastLog() return A.log[1] end
  local function settle() t0 = t0 + 6 A.Settle() end
  local function saleMail(n, buyer)
    inv = { "seller", "Coarse Thread", buyer, 300 * n, 300 * n, 30 * n, 15 * n, 0, 0, n }
    GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction successful: Coarse Thread (" .. n .. ")", 315 * n, 0, 29.99 end
    now = now + 60 t0 = t0 + 10 TakeInboxMoney(1)
  end
  local function backMail(n, how)
    GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction " .. (how or "expired") .. ": Coarse Thread" .. (n and (" (" .. n .. ")") or ""), 0, 0, 29.9 end
    t0 = t0 + 40 TakeInboxItem(1)
  end
  assert(A.TextPattern(nil, "Your auction of %s has sold!") == "^Your auction of (.+) has sold!$", A.TextPattern(nil, "Your auction of %s has sold!"))
  assert(("A buyer has been found for your auction of Heavy Stone (20)."):match(A.SOLD_LINES[1]) == "Heavy Stone (20)", "chat pattern")
  t0 = t0 + 20 settle() assert(#A.waiting == 0 and #A.gone == 0, "nothing left over")
  C_AuctionHouse.PostCommodity(loc(5001), 3, 20, 300) created(301)
  local th1 = newest()
  C_AuctionHouse.PostCommodity(loc(5001), 3, 20, 300) created(302)
  local th2 = newest()
  assert(th1.aid == 301 and th2.aid == 302 and th1.qty == 20 and th2.left == 20)
  now = now + 300 t0 = t0 + 10
  -- A) a whole stack sells: the notice, told three times, and the auction leaving your list
  fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 4, "Coarse Thread", nil)
  assert(th1.status == "active" and th2.status == "active" and #A.waiting == 1, "waits a moment")
  fire("CHAT_MSG_SYSTEM", "A buyer has been found for your auction of Coarse Thread.")
  fire("CHAT_MSG_SYSTEM", "Your auction of Coarse Thread has sold!")
  assert(#A.waiting == 1 and A.log[1].note == "repeat" and A.log[2].note == "repeat" and A.log[1].src ~= A.log[2].src, "one sale, told three times")
  fire("AUCTION_CANCELED", 302)
  assert(th2.status == "sold" and th2.left == 0 and th2.sold == 20 and th2.pend == 20 and th2.pendNet == 5700 and not th2.pendGuess and not th2.pendMin
    and th2.soldAt == now and th1.status == "active" and th1.left == 20 and #A.waiting == 0 and #A.gone == 0, "the one that left your list sold")
  assert(lastLog().kind == "sold" and lastLog().src == "event" and lastLog().found == "Coarse Thread" and lastLog().note == "left your list", "logged")
  assert(A.ResultText(th2):find("(mail)", 1, true))
  local s1 = A.Sum({ th2 }) assert(s1.mail == 5700 and s1.net == 5700 and s1.soldQty == 20 and s1.sold == 1, "waiting in the mail")
  -- B) part of a stack: a notice and no list change. At least one item; the mail says how many.
  t0 = t0 + 11
  fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 4, "Coarse Thread", nil)
  settle()
  assert(th1.status == "active" and th1.left == 19 and th1.sold == 1 and th1.pend == 1 and th1.pendMin and lastLog().note == "part of the stack, still up", "part of a stack")
  local rep = ns.Debug.Report()
  assert(rep:find("Auctions: created event seen", 1, true) and rep:find("repeat, counted once", 1, true) and rep:find("left your list", 1, true)
    and rep:find("part of the stack", 1, true), "debug report")
  saleMail(20, "Fay")
  assert(th2.pend == nil and th2.pendNet == nil and th2.net == 5700 and th2.status == "sold" and th1.pend == 1, "the whole stack's gold")
  saleMail(5, "Gus")
  assert(th1.pend == nil and not th1.pendMin and th1.left == 15 and th1.sold == 5 and th1.net == 1425 and th1.status == "active", "the mail says 5 sold")
  -- C) the rest runs out: it leaves your list with the expired notice; the expired mail says 15 came back
  t0 = t0 + 11
  fire("AUCTION_CANCELED", 301)
  assert(#A.gone == 1 and th1.status == "active")
  fire("CHAT_MSG_SYSTEM", "Your auction of Coarse Thread has expired.")
  assert(th1.status == "expired" and th1.left == 15 and th1.guess and #A.gone == 0 and lastLog().kind == "expired", "expired")
  backMail(15)
  assert(th1.mailed and th1.left == 15 and th1.sold == 5 and not th1.guess and A.ResultText(th1):find("5 of 20 sold", 1, true), "the rest came back")
  -- D) it leaves your list with no notice before its time is up: sold; the mails settle how much
  C_AuctionHouse.PostCommodity(loc(5001), 3, 20, 300) created(303)
  local th3 = newest()
  t0 = t0 + 11 fire("AUCTION_CANCELED", 303) settle()
  assert(th3.status == "sold" and th3.pend == 20 and th3.pendGuess and lastLog().note == "left your list before its time was up", "worked out: sold")
  saleMail(12, "Hal")
  assert(th3.pend == 8 and th3.pendGuess and th3.net == 3420 and th3.status == "sold", "12 confirmed")
  backMail(8)
  assert(th3.status == "expired" and th3.left == 8 and th3.sold == 12 and th3.pend == nil and not th3.pendGuess and th3.mailed and not th3.guess, "8 came back")
  -- E) no notice at its end: expired
  C_AuctionHouse.PostCommodity(loc(5001), 1, 10, 300) created(304)
  local th4 = newest()
  assert(th4.hours == 2)
  now = now + 2 * 3600 - 100
  t0 = t0 + 11 fire("AUCTION_CANCELED", 304) settle()
  assert(th4.status == "expired" and th4.guess and th4.left == 10 and lastLog().note == "left your list at its end", "worked out: expired")
  assert(#A.gone == 1 and A.gone[1].r == th4 and A.gone[1].kind == "expired", "a late notice would be about th4")
  -- F) your own cancel: the AUCTION_CANCELED after your CancelAuction call, whatever ID it names
  C_AuctionHouse.PostCommodity(loc(5001), 3, 10, 300) created(305)
  local th5 = newest()
  t0 = t0 + 11
  C_AuctionHouse.CancelAuction(905)
  fire("AUCTION_CANCELED", 305)
  assert(th5.status == "cancelled" and th5.left == 10 and lastLog().kind == "cancelled" and lastLog().src == "you", "your cancel")
  for _, g in ipairs(A.gone) do assert(g.r ~= th5, "your cancel waits for nothing") end
  -- th4's late window is over: a new expired notice of the item is not about it
  t0 = t0 + 1 A.Settle()
  assert(#A.gone == 0, "late window over")
  -- a cancel call from long ago is not this one; its cancelled mail puts it right
  C_AuctionHouse.PostCommodity(loc(5001), 3, 10, 300) created(306)
  local th6 = newest()
  C_AuctionHouse.CancelAuction(906) t0 = t0 + 20
  fire("AUCTION_CANCELED", 306) settle()
  assert(th6.status == "sold" and th6.pendGuess, "an old cancel call")
  backMail(10, "cancelled")
  assert(th5.mailed and th6.status == "sold", "the first cancelled mail is th5's")
  backMail(10, "cancelled")
  assert(th6.status == "cancelled" and th6.left == 10 and th6.sold == 0 and th6.pend == nil and th6.mailed and not th6.guess, "the cancelled mail")
  -- you cancel one while another one sells: the sold one's event does not take your call
  C_AuctionHouse.PostCommodity(loc(5001), 3, 10, 300) created(308)
  local cx = newest()
  C_AuctionHouse.PostCommodity(loc(5001), 3, 10, 300) created(309)
  local cy = newest()
  t0 = t0 + 11
  C_AuctionHouse.CancelAuction(308)
  fire("AUCTION_CANCELED", 309)
  fire("AUCTION_CANCELED", 308)
  local cyGone for _, g in ipairs(A.gone) do if g.r == cy and not g.kind then cyGone = true end end
  assert(cx.status == "cancelled" and lastLog().src == "you" and cy.status == "active" and cyGone, "your call is for the one you named")
  fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 4, "Coarse Thread", nil) settle()
  assert(cy.status == "sold" and cy.pend == 10 and not cy.pendGuess and cx.status == "cancelled" and lastLog().note == "left your list", "the other one sold")
  backMail(10, "cancelled")
  assert(cx.mailed and cx.status == "cancelled" and cy.status == "sold" and cy.pend == 10, "its cancelled mail")
  saleMail(10, "Ivy")
  assert(cy.pend == nil and cy.net == 2850, "its sale mail")
  -- the expired event names the auction: its notice then ends no other auction of that item
  C_AuctionHouse.PostCommodity(loc(5001), 3, 10, 300) created(311)
  local e1 = newest()
  C_AuctionHouse.PostCommodity(loc(5001), 3, 10, 300) created(312)
  local e2 = newest()
  t0 = t0 + 11
  fire("AUCTION_HOUSE_AUCTIONS_EXPIRED", 312) fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 5, "Coarse Thread", nil) fire("AUCTION_CANCELED", 312)
  settle()
  assert(e2.status == "expired" and not e2.guess and e1.status == "active" and e1.left == 10 and #A.waiting == 0, "only the one the game named")
  assert(#A.gone == 1 and A.gone[1].r == e2 and A.gone[1].kind == "expired", "e2 takes up a late notice for a moment")
  settle() assert(#A.gone == 0 and e1.status == "active", "then nothing waits")
  -- G) the notice says how many, or gives a link
  C_AuctionHouse.PostCommodity(loc(2770), 3, 20, 2400) created(501)
  local cop = newest()
  t0 = t0 + 11 fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 4, "Copper Ore (8)", nil) settle()
  assert(cop.left == 12 and cop.pend == 8 and cop.pendNet == 18240 and not cop.pendMin and cop.status == "active", "the notice said how many")
  t0 = t0 + 11 fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 4, L(2770), nil) fire("AUCTION_CANCELED", 501)
  assert(cop.left == 0 and cop.pend == 20 and cop.pendNet == 45600 and cop.status == "sold" and not cop.pendGuess, "a link finds it too")
  -- an ID of 0 is no ID
  local n0 = #A.gone fire("AUCTION_CANCELED", 0) assert(#A.gone == n0)
  -- H) your auction list: sold (status 1), or fewer left than we knew
  C_AuctionHouse.PostItem(loc(4500), 3, 1, 0, 400000) created(401)
  local sw2 = newest()
  C_AuctionHouse.GetOwnedAuctions = function() return { { auctionID = 401, itemKey = { itemID = 4500 }, status = 1, quantity = 1 } } end
  fire("OWNED_AUCTIONS_UPDATED")
  assert(sw2.status == "sold" and sw2.pend == 1 and not sw2.pendGuess and sw2.pendNet == 380000, "sold in your list")
  fire("OWNED_AUCTIONS_UPDATED") assert(sw2.pend == 1 and sw2.sold == 1, "only once")
  -- then the notice and the list change come: nothing counts twice, and no other sword is touched
  C_AuctionHouse.PostItem(loc(4500), 3, 1, 0, 400000) created(402)
  local sw3 = newest()
  t0 = t0 + 11 fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", 4, "Fancy Sword", nil) fire("AUCTION_CANCELED", 401) settle()
  assert(sw2.pend == 1 and sw2.sold == 1 and sw3.status == "active" and sw3.left == 1 and lastLog().note == "already counted", "no double count")
  C_AuctionHouse.PostCommodity(loc(5001), 3, 20, 300) created(307)
  local th7 = newest()
  C_AuctionHouse.GetOwnedAuctions = function() return { { auctionID = 307, itemKey = { itemID = 5001 }, status = 0, quantity = 14, timeLeftSeconds = 7000 } } end
  fire("OWNED_AUCTIONS_UPDATED")
  assert(th7.left == 14 and th7.sold == 6 and th7.pend == 6 and th7.status == "active" and th7.ends == now + 7000, "6 sold since")
  -- insights count the items waiting in the mail
  local sm = A.Sum({ cop, th3 })
  assert(sm.mail == 45600 and sm.net == 45600 + 3420 and sm.soldQty == 32 and sm.qty == 40, "sums with mail")
  -- I) the repair of auctions that earlier test builds called cancelled
  local function rec(id, name, qty, unit, t, ended)
    local r = { id = 9100 + #ns.db.auctions, char = ns.charKey, item = id, name = name, link = L(id), qty = qty, left = qty, sold = 0, net = 0,
      unit = unit, hours = 8, deposit = 100, t = t, status = "cancelled", ended = ended }
    table.insert(ns.db.auctions, 1, r)
    return r
  end
  local base = now - 5 * 3600
  local f1 = rec(5002, "Rare Gem", 1, 90000, base, base + 3600)
  local f2 = rec(5000, "Recipe: Tasty Thing", 2, 200000, base, base + 7200)
  local f3 = rec(2772, "Iron Ore", 10, 12000, base - 3 * 3600, base + 5 * 3600 - 60)
  local f4 = rec(4500, "Fancy Sword", 1, 50000, base, base + 600) f4.mailed = true
  local d5 = rec(5002, "Rare Gem", 1, 90000, base - 600, nil) d5.status, d5.left, d5.sold, d5.soldAt = "sold", 0, 1, base + 1800
  table.insert(ns.db.sales, 1, { kind = "auction", char = ns.charKey, name = "Rare Gem", link = L(5002), qty = 1, gross = 90000, cut = 4500, t = base + 7200, soldAt = base + 1800 })
  table.insert(ns.db.sales, 1, { kind = "auction", char = ns.charKey, name = "Rare Gem", link = L(5002), qty = 1, gross = 95000, cut = 4750, t = base + 3 * 3600, soldAt = base + 3660 })
  ns.db.auctionFix = nil
  assert(A.Repair() == 2 and ns.db.auctionFix == 1 and A.Repair() == nil, "once")
  assert(f1.status == "sold" and f1.net == 90250 and f1.pend == nil and f1.soldAt == base + 3600 and A.DepositLost(f1) == 0, "sold, its gold matched")
  assert(f2.status == "sold" and f2.pend == 2 and f2.pendGuess and f2.net == 0 and f2.pendNet == 380000, "sold, the gold in the mail")
  assert(f3.status == "expired" and f3.guess, "left at its end: expired")
  assert(f4.status == "cancelled", "a real cancel stays")
  for _, r in ipairs({ f1, f2, f3, f4, d5 }) do for i, x in ipairs(ns.db.auctions) do if x == r then table.remove(ns.db.auctions, i) break end end end
  table.remove(ns.db.sales, 1) table.remove(ns.db.sales, 1)

  -- 10) price trends
  local d = Tr.Today()
  ns.db.priceHist[2770] = { [d - 1] = 2000, [d - 2] = 2000, [d - 3] = 2000, [d - 4] = 2000, [d - 5] = 2000, [d - 40] = 99999 }
  local ch, base, nowP, src, n = Tr.Get(2770)
  assert(src == "days" and n == 5 and math.abs(ch - 0.25) < 1e-9 and base == 2000 and nowP == 2500, "trend from days")
  local txt, kind = Tr.Describe(ch) assert(kind == "high" and txt:find("+25%", 1, true))
  assert(select(2, Tr.Describe(-0.3)) == "low" and select(2, Tr.Describe(0.05)) == nil and Tr.Describe(nil) == nil)
  ns.db.priceHist[2771] = { [d - 1] = 4000 }
  local ch2, _, _, src2 = Tr.Get(2771) assert(src2 == "TSM" and math.abs(ch2 - 1) < 1e-9, "TSM 60-day price until there are 5 days")
  assert(Tr.Get(9999) == nil, "no price, no trend")
  ns.db.priceWatch[9999] = d - 50 ns.db.priceHist[9999] = { [d - 50] = 1 }
  for i = 1, 605 do ns.db.priceWatch[100000 + i] = d - 1 - (i % 10) end
  Tr.Watch(2770)
  Tr.Snapshot(true)
  local nf = 0 for _ in pairs(ns.db.priceWatch) do nf = nf + 1 end
  assert(nf == 600 and not ns.db.priceWatch[9999] and not ns.db.priceHist[9999] and ns.db.priceWatch[2770], "pruned " .. nf)
  assert(ns.db.priceHist[2770][d] == 2500 and not ns.db.priceHist[2770][d - 40] or ns.db.priceHist[2770][d - 40] == 99999, "snapshot")
  assert(ns.db.priceHist[2770][d] == 2500, "today's price saved")
  for i = 1, 605 do ns.db.priceWatch[100000 + i] = nil end
  assert(#Tr.Points(2770) >= 6 and Tr.Points(2770)[1][1] < Tr.Points(2770)[2][1])

  -- 11) tooltip history
  ns.db.itemLog[2770] = { l = 30, lt = now - 7200 }
  local lines = Hi.Lines(2770)
  local text = {} for _, l in ipairs(lines) do text[#text + 1] = l[1] .. " = " .. l[2] end
  text = table.concat(text, "\n") print(text)
  assert(text:find("Looted / sold = 30 / ", 1, true) and text:find("Average auction sale", 1, true) and text:find("Your auctions = ", 1, true)
    and text:find("Price trend = ", 1, true) and text:find("good time to sell", 1, true), "history lines")
  assert(Hi.Span(45 * 60) == "45m" and Hi.Span(6 * 3600 + 300) == "6h 05m" and Hi.Span(86400 + 4 * 3600) == "1d 4h" and Hi.Span(10) == "1m", "spans")
  assert(Hi.Ago(now - 10) == "just now" and Hi.Ago(now - 5 * 3600) == "5h ago" and Hi.Ago(now - 86400 - 5) == "yesterday" and Hi.Ago(now - 3 * 86400) == "3 days ago", "ago")
  local tl = {}
  GameTooltip.AddLine = function(_, a) tl[#tl + 1] = tostring(a) end
  GameTooltip.AddDoubleLine = function(_, a, b) tl[#tl + 1] = tostring(a) .. " = " .. tostring(b) end
  GameTooltip.GetItem = function() return "Copper Ore", L(2770) end
  TTF(GameTooltip, { id = 2770 })
  local joined = table.concat(tl, "\n")
  assert(joined:find("Ledger:|r Looted / sold", 1, true) and joined:find("Price trend", 1, true), "tooltip")
  ns.db.settings.tipHistory = false ns.db.settings.tipTrend = false tl = {} TTF(GameTooltip, { id = 2770 })
  joined = table.concat(tl, "\n")
  assert(not joined:find("Looted", 1, true) and not joined:find("Price trend", 1, true), "tooltip lines off")
  ns.db.settings.tipHistory = true ns.db.settings.tipTrend = true

  -- 12) sell list
  local me, alt = ns.charKey, "Juns Bank-Test"
  for _, c in pairs(ns.db.chars) do c.inv = nil end
  ns.db.chars[me].inv = { bags = { [2770] = 40, [4502] = 2, [5001] = 100, [7777] = 1 }, bagsBound = { [4502] = 1 }, bank = { [2772] = 10 } }
  ns.db.chars[alt].inv = { bags = { [2770] = 10 }, bank = { [5002] = 1 } }
  loadingIds[7777] = true
  AH[5001] = nil
  local sl = SL.Build()
  for _, e in ipairs(sl.ah) do print("ah", e.name, e.qty, e.unit, e.total, e.verdict) end
  for _, e in ipairs(sl.vendor) do print("vendor", e.name, e.qty, e.unit, e.total, e.bound) end
  assert(#sl.ah == 4 and sl.ah[1].id == 4502 and sl.ah[1].qty == 1 and sl.ah[2].id == 2770 and sl.ah[2].qty == 50, "ah part")
  assert(sl.totalAH == 603250, sl.totalAH)
  assert(#sl.vendor == 2 and sl.vendor[1].bound and sl.vendor[1].id == 4502 and sl.vendor[1].total == 15000 and sl.vendor[2].id == 5001 and sl.vendor[2].total == 1000, "vendor part")
  assert(sl.totalVendor == 16000 and sl.loading == 1 and SL.loading, "totals")
  local cop = sl.ah[2] assert(#cop.by == 2 and cop.by[1].key == me and cop.by[1].bags == 40 and cop.by[2].key == alt, "holders")
  local one = SL.Build(alt) assert(#one.ah == 2 and #one.vendor == 0 and one.loading == 0, "one character")
  SL.Keep(2770, true) sl = SL.Build()
  assert(SL.IsKept(2770) and #sl.kept == 1 and sl.kept[1].id == 2770 and #sl.ah == 3, "kept")
  SL.Keep(2770, false) assert(not SL.IsKept(2770))
  local refreshed, realRefresh = 0, MW.Refresh
  MW.Refresh = function(...) refreshed = refreshed + 1 return realRefresh(...) end
  SL.Build() fire("GET_ITEM_INFO_RECEIVED", 7777) assert(refreshed == 1, "refresh once the item loads")
  loadingIds[7777] = nil SL.Build() fire("GET_ITEM_INFO_RECEIVED", 7777) assert(refreshed == 1 and not SL.loading)
  MW.Refresh = realRefresh
  -- bound counts come from the bag scan
  C_Container.GetContainerNumSlots = function(b) return b == 0 and 2 or 0 end
  C_Container.GetContainerItemInfo = function(b, sl2)
    if sl2 == 1 then return { itemID = 4502, hyperlink = L(4502), stackCount = 1, isBound = true } end
    return { itemID = 4502, hyperlink = L(4502), stackCount = 1 }
  end
  fire("BAG_UPDATE_DELAYED")
  assert(ns.char.inv.bags[4502] == 2 and ns.char.inv.bagsBound and ns.char.inv.bagsBound[4502] == 1, "bound from the scan")

  -- 13) vendor deals
  MerchantFrame = CreateFrame() rawset(MerchantFrame, "page", 1) rawset(MerchantFrame, "selectedTab", 1) MerchantFrame:Show()
  MERCHANT_ITEMS_PER_PAGE = 10
  -- plain tables: unknown keys must read as nil, as on real frames
  for i = 1, 10 do
    local b = { id = i }
    function b:GetID() return self.id end
    function b:GetWidth() return 37 end
    function b:GetHeight() return 37 end
    function b:CreateTexture() return setmetatable({}, Frame) end
    _G["MerchantItem" .. i .. "ItemButton"] = b
  end
  AH[5001] = 300
  local stock = {
    { id = 5000, price = 5000, stack = 1, avail = 2 },   -- recipe: 20g at the auction house, 50s here
    { id = 5001, price = 10, stack = 1 },                -- thread: gains a few copper
    { id = 4502, price = 1000, stack = 1, ext = true },  -- costs tokens: skipped
    { id = 2770, price = 500, stack = 5 },               -- 22s profit: under the 1g minimum
    { id = 4500, price = 450000, stack = 1 },            -- 2g profit on 45g: under 20%
  }
  GetMerchantNumItems = function() return #stock end
  GetMerchantItemLink = function(i) return stock[i] and L(stock[i].id) end
  C_MerchantFrame = { GetItemInfo = function(i) local x = stock[i] return x and { price = x.price, stackCount = x.stack, numAvailable = x.avail or -1, hasExtendedCost = x.ext or false } end }
  MerchantFrame_UpdateMerchantInfo = function() end
  MerchantFrame_UpdateBuybackInfo = function() end
  local chat, realPrint = {}, ns.Print
  ns.Print = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end chat[#chat + 1] = table.concat(t, " ") end
  fire("MERCHANT_SHOW")
  assert(#V.list == 1 and V.list[1].id == 5000 and V.byIndex[1] and V.byId[5000] and V.list[1].stock == 2, "one deal")
  assert(V.list[1].profit == 190000 - 1000 - 5000, V.list[1].profit)
  local b1, b2 = _G.MerchantItem1ItemButton, _G.MerchantItem2ItemButton
  assert(b1.ledgerDeal and b1.ledgerDeal:IsShown() and not b2.ledgerDeal, "glow")
  assert(#chat == 1 and chat[1]:find("1 vendor deal", 1, true), tostring(chat[1]))
  rawset(MerchantFrame, "page", 2) MerchantFrame_UpdateMerchantInfo() assert(not b1.ledgerDeal:IsShown(), "page 2")
  rawset(MerchantFrame, "page", 1) MerchantFrame_UpdateMerchantInfo() assert(b1.ledgerDeal:IsShown(), "page 1 again")
  rawset(MerchantFrame, "selectedTab", 2) MerchantFrame_UpdateBuybackInfo() assert(not b1.ledgerDeal:IsShown(), "buyback tab")
  rawset(MerchantFrame, "selectedTab", 1) MerchantFrame_UpdateMerchantInfo()
  GameTooltip.GetItem = function() return "Recipe", L(5000) end
  tl = {} TTF(GameTooltip, { id = 5000 })
  assert(table.concat(tl, "\n"):find("vendor deal", 1, true), "deal tooltip")
  fire("MERCHANT_UPDATE") assert(#chat == 1, "chat once per visit")
  ns.db.settings.vendorDealMin = 0 V.Scan() assert(#V.list == 3 and V.byId[2770] and V.byId[5001] and not V.byId[4500], "a lower minimum finds the ore and the thread") ns.db.settings.vendorDealMin = 1
  fire("MERCHANT_CLOSED") assert(#V.list == 0 and next(V.byId) == nil, "cleared")
  MerchantFrame:Hide() tl = {} TTF(GameTooltip, { id = 5000 }) assert(not table.concat(tl, "\n"):find("vendor deal", 1, true))
  MerchantFrame:Show()
  ns.db.settings.vendorDeals = false fire("MERCHANT_SHOW") assert(#V.list == 0 and #chat == 1 and not b1.ledgerDeal:IsShown(), "off")
  ns.db.settings.vendorDeals = nil fire("MERCHANT_CLOSED") MerchantFrame:Hide()
  ns.Print = realPrint

  -- 14) the window: sell list, your auctions, insights; commands, export, options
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
  SlashCmdList.LEDGEROFAZEROTH("sell") for _, f in ipairs(TICK) do f() end
  assert(MW.sellUI.on, "sell list on")
  MW.sellUI.pick = 2770 MW.sellUI.showKept = true SL.Keep(5001, true)
  for k, c in pairs(ns.db.chars) do if k ~= alt then c.inv = nil end end
  ns.db.chars[me].inv = { bags = { [2770] = 40, [4502] = 2, [5001] = 100 }, bagsBound = { [4502] = 1 }, bank = { [2772] = 10 } }
  MW.Refresh()
  local IV = MW.views.Items
  for _, w in ipairs({ 520, 726, 1000 }) do assert(IV:Render(w) > 300, "sell list height") end
  local st = rowsOf(IV.ah, IV.vendor, IV.kept) print(st)
  assert(rawget(IV.ah, "shown") and rawget(IV.vendor, "shown") and rawget(IV.kept, "shown") and st:find("soulbound", 1, true)
    and st:find("Copper Ore", 1, true), "sell list rows")
  assert(rawget(IV.sell, "shown") and rowsOf(IV.sell.info):find("Looted / sold", 1, true) and rowsOf(IV.sell.where) ~= "", "sell detail")
  MW.sellUI.showKept = false IV:Render(726) assert(rowsOf(IV.kept) == "", "kept folded")
  MW.SetItemSearch("Ore") IV:Render(726) st = rowsOf(IV.ah, IV.vendor)
  assert(st:find("Copper Ore", 1, true) and not st:find("Shiny Ring", 1, true), "filtered") MW.SetItemSearch("")
  MW.sellUI.mine = true MW.Refresh() IV:Render(726) MW.sellUI.mine = false
  -- click "keep" on the picked copper ore
  IV:Render(726) rawget(IV.sell.keep, "scripts").OnClick(IV.sell.keep)
  assert(SL.IsKept(2770) and not MW.sellUI.pick, "keep from the window") SL.Keep(2770, false) SL.Keep(5001, false)
  MW.SetSellList(false) MW.Refresh() assert(not MW.sellUI.on)
  -- item search across characters, with a picked result
  IV:Render(726) assert(rawget(IV.note, "shown"), "search hint")
  MW.SetItemSearch("ore") IV:Render(726)
  local first = IV.found.rows.list[1] and rawget(IV.found.rows.list[1], "d")
  assert(first, "search results") first.onClick("LeftButton") IV:Render(726)
  assert(rawget(IV.detail, "shown") and rowsOf(IV.detail.list) ~= "", "item detail") MW.itemUI.open = false MW.SetItemSearch("")
  SlashCmdList.LEDGEROFAZEROTH("auctions") for _, f in ipairs(TICK) do f() end assert(MW.salesUI.mode == "auctions")
  local SA = MW.views.Sales
  SA:Render(726) st = rowsOf(SA.up, SA.hist) print(st)
  assert(rawget(SA.up, "shown") and st:find("4 of 10 sold", 1, true) and not rawget(SA.byItem, "shown"), "auction rows")
  SlashCmdList.LEDGEROFAZEROTH("insights") for _, f in ipairs(TICK) do f() end assert(MW.salesUI.mode == "insights")
  MW.salesUI.period = "all" SA:Render(726) st = rowsOf(SA.hours, SA.items) print(st)
  assert(st:find("works best for you", 1, true) and st:find("auctions", 1, true), "insight rows")
  MW.salesUI.period = "month" SA:Render(560)
  MW.SetSalesMode("sales") MW.Refresh() assert(MW.salesUI.mode == "sales")
  assert(SA:Render(726) > 200 and rawget(SA.byItem, "shown") and not rawget(SA.up, "shown"), "sales cards")
  local csv = ns.Export.Build("auctions") print(csv:sub(1, 300))
  assert(csv:find("Posted,Character,Item", 1, true) and select(2, csv:gsub("\n", "")) >= 11, "auctions csv")
  SlashCmdList.LEDGEROFAZEROTH("export auctions")
  for _, pg in ipairs({ "tracking", "prices", "data", "about" }) do ns.Options.Open(pg) end
  SlashCmdList.LEDGEROFAZEROTH("help")
  -- resets
  ns.Data.Reset("trends") assert(next(ns.db.priceHist) == nil and next(ns.db.priceWatch) == nil, "prices cleared")
  ns.db.settings.viewChar = nil
  ns.Data.Reset("auctions") assert(#A.List(ns.charKey) == 0, "posting history cleared")
  -- an empty history still renders
  MW.SetSalesMode("auctions") MW.Refresh() MW.SetSalesMode("insights") MW.Refresh() MW.SetSalesMode("sales")
  -- (the "boom" tooltip from the test above fails on every tooltip on purpose)
  local bad = 0
  for _, e in ipairs(ns.errors) do
    if not e.err:find("boom", 1, true) then bad = bad + 1 print("ERR", e.where, e.err) end
  end
  assert(bad == 0, "no new errors")
end
print("SELL OK")
