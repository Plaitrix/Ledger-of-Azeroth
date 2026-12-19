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
-- farm sessions are opt-in
do
  local Seg = ns.Segments
  local function zoneTime(z) local f = ns.db.farms[z] return f and f.time or 0 end
  if Seg.Farming() then Seg.StopFarm() end
  local z = ns.GetZoneName()
  local before = zoneTime(z)
  t0 = t0 + 600 fire("PLAYER_LOGOUT") fire("PLAYER_ENTERING_WORLD")
  assert(zoneTime(z) == before, "no farm session: zone time does not grow")
  assert(Seg.StartFarm() and Seg.Farming())
  t0 = t0 + 300
  ns.Session.TogglePause() t0 = t0 + 1000 ns.Session.TogglePause() -- paused time is skipped
  if ns.Session.paused then ns.Session.TogglePause() end
  t0 = t0 + 300
  local live = Seg.Farm() assert(math.abs(live.time - 600) < 1, "live farm time " .. live.time)
  local n0 = #ns.db.farmSessions
  local rec = Seg.StopFarm()
  assert(rec and math.abs(rec.duration - 600) < 1 and #ns.db.farmSessions == n0 + 1, "farm session saved")
  assert(math.abs(zoneTime(z) - before - 600) < 1, "farm zone time " .. (zoneTime(z) - before))
  assert(not Seg.Farming() and Seg.Farm() == nil)
  SlashCmdList.LEDGEROFAZEROTH("farm") assert(Seg.Farming()) SlashCmdList.LEDGEROFAZEROTH("farms")
  for _, f in ipairs(TICK) do f() end
  SlashCmdList.LEDGEROFAZEROTH("farm") assert(not Seg.Farming())
  ns.Pins.HideNear() ns.Options.Open("pins")
end
-- 1.2.0: goals, flips, export
do
  -- goals
  local G = ns.Goals
  fire("PLAYER_MONEY")
  local have = G.Gold("account")
  assert(have >= money, "account gold " .. have .. " vs " .. money)
  local g = G.Add(math.floor(have / 10000) + 1000, "account", 10)
  local d = G.Describe(g)
  assert(not d.done and d.left > 0 and d.pct < 1 and d.daysLeft > 9 and d.needPerDay > 0, "goal open")
  local g2 = G.Add(1, ns.charKey)
  assert(g2.done, "tiny goal reached at once")
  ns.char.goldDays[date("%Y-%m-%d", time() - 3 * 86400)] = money - 3 * 500000
  local pace, days = G.Pace(ns.charKey)
  assert(days == 3 and math.abs(pace - 500000) < 1, "pace " .. tostring(pace) .. " " .. tostring(days))
  SlashCmdList.LEDGEROFAZEROTH("goal 99999 30 me") assert(#ns.db.goals == 3 and ns.db.goals[3].scope == ns.charKey and ns.db.goals[3].deadline)
  SlashCmdList.LEDGEROFAZEROTH("goals") for _, f in ipairs(TICK) do f() end
  G.Remove(g.id) G.Remove(g2.id) assert(#ns.db.goals == 1)
  -- flips: buy 20 for 10g, sell 5 then 20 (15 matched)
  local F = ns.Flips
  local oldInv, oldHead = GetInboxInvoiceInfo, GetInboxHeaderInfo
  GetInboxInvoiceInfo = function() return "buyer", "Flip Ore", "Seller", 100000, 100000, 0, 0, 0, 0, 0, 20 end
  GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction won: Flip Ore (20)", 0, 0, 29.5 end
  TakeInboxItem(1, 1) TakeInboxItem(1, 1) -- second click is ignored
  local open = F.Open()
  assert(#open == 1 and open[1].qty == 20 and open[1].cost == 100000, "one buy of 20")
  ns:Fire("SALE", { t = time(), kind = "auction", name = "Flip Ore", qty = 5, gross = 50000, cut = 2500, net = 47500, char = ns.charKey })
  local done = F.Done()
  assert(#done == 1 and done[1].qty == 5 and done[1].cost == 25000 and done[1].sold == 47500 and done[1].profit == 22500, "first flip")
  ns:Fire("SALE", { t = time(), kind = "auction", name = "Flip Ore", qty = 20, gross = 100000, cut = 5000, net = 95000, char = ns.charKey })
  assert(#F.Done() == 2 and F.Done()[1].qty == 15 and F.Done()[1].cost == 75000 and F.Done()[1].sold == 71250, "second flip uses what is left")
  assert(#F.Open() == 0)
  ns:Fire("SALE", { t = time(), kind = "vendor", name = "Flip Ore", qty = 1, gross = 1, net = 1 })
  ns:Fire("SALE", { t = time(), kind = "auction", name = "Never Bought", qty = 1, gross = 100, cut = 5, net = 95 })
  assert(#F.Done() == 2, "only matched auction sales are flips")
  local sum = F.Summary() assert(sum.count == 2 and sum.profit == 22500 - 3750 and sum.open == 0)
  F.Bought("Held Item", 2, 40000) assert(F.Summary().open == 40000) 
  SlashCmdList.LEDGEROFAZEROTH("flips") for _, f in ipairs(TICK) do f() end
  F.Forget("Held Item") assert(#F.Open() == 0)
  ns.db.settings.flipTrack = false F.Bought("Off", 1, 100) assert(#F.Open() == 0) ns.db.settings.flipTrack = nil
  GetInboxInvoiceInfo, GetInboxHeaderInfo = oldInv, oldHead
  -- export
  local E = ns.Export
  for _, k in ipairs(E.KINDS) do
    local text, n = E.Build(k[1])
    assert(type(text) == "string" and text:find(",") and n >= 0, k[1])
    local cols = select(2, text:match("^[^\n]*"):gsub(",", ""))
    for line in text:gmatch("[^\n]+") do
      local bare = line:gsub('"[^"]*"', "")
      assert(select(2, bare:gsub(",", "")) == cols, k[1] .. " column count: " .. line)
    end
    print("export", k[1], n)
  end
  local text = E.Build("flips") assert(text:find("Flip Ore") and text:find("2.2500"), text)
  assert(E.Build("nope") == nil)
  SlashCmdList.LEDGEROFAZEROTH("export sales") SlashCmdList.LEDGEROFAZEROTH("export") SlashCmdList.LEDGEROFAZEROTH("debug")
  ns.Options.Open("data") ns.Options.Open("about") ns.Options.Open("tracking")
end
print("OK22")
