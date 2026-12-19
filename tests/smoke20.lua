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
print("OK")
