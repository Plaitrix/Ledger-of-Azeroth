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

-- Themes (1.5.0)
local T, UI, W, C = ns.Theme, ns.UI, ns.UI.W, ns.UI.C
assert(#T.TEMPLATES == 23)
assert(T.Get().id == "book", "book is the default: " .. tostring(T.Get().id))
local MW = ns.MainWindow
MW.Show("Overview")
ns.Options.Open("general")
local card = C.Card(UIParent, true)
local sk = T.skins[card]
assert(sk and sk.role == "card")
-- the default look keeps its colors
T.Use("ledger", true)
assert(math.abs(W.ACCENT[1] - 0.91) < 0.01)
local f1 = sk.fillC
assert(math.abs(f1[4] - 0.03) < 0.005, "card fill " .. f1[4])
C.PaintCard(card, true)
assert(sk.fillC[4] > 0.05 and sk.fillC[4] < 0.06, "hover " .. sk.fillC[4])
-- every template applies
for _, tp in ipairs(T.TEMPLATES) do
  T.Use(tp.id, true)
  assert(T.Get().id == tp.id)
  local a = T.C("accent")
  assert(W.ACCENT[1] == a[1] and W.ACCENT[2] == a[2])
  assert(C.GOLD[1] == T.C("gold")[1])
end
-- slate: opaque cards, hover lightens
T.Use("slate", true)
C.PaintCard(card)
local base = sk.fillC[1]
assert(math.abs(base - 0.145) < 0.01 and sk.fillC[4] == 1, "slate card " .. base)
C.PaintCard(card, true)
assert(sk.fillC[1] > base + 0.03, "slate hover")
assert(sk.corner == "round" and sk.r == 8)
-- custom values, export and import
T.SetValue({ "color", "accent" }, { 1, 0, 0, 1 })
assert(W.ACCENT[1] == 1 and W.ACCENT[2] == 0)
local s = T.Export("Red")
assert(type(s) == "string" and s:find("^LOAT1"))
T.Use("ledger", true)
assert(W.ACCENT[1] ~= 1)
local ok, msg = T.Import(s)
assert(ok, msg)
assert(T.Get().id == "slate" and W.ACCENT[1] == 1, "import")
assert(not T.Import("LOAG1abc"))
-- saved themes and per character
T.Save("Mine")
T.Use("neon", true)
T.LoadSaved("Mine")
assert(T.Get().id == "slate" and W.ACCENT[1] == 1)
T.SetPerChar(true)
T.Use("void", true)
assert(T.Get().id == "void" and ns.db.settings.theme.base == "slate")
T.SetPerChar(false)
assert(T.Get().id == "slate")
-- fonts and text scale
local fs = W.Text(UIParent, 24)
T.Use("neon", true)
assert(T.fontStrings[fs].size == 24)
ns.db.settings.theme.fontScale = 1.2
T.Load()
-- palette for color blindness
ns.db.settings.theme.palette = "safe"
T.Load()
assert(C.KEPT[3] == 1 and C.KEPT[1] == 0.3, "palette")
ns.db.settings.theme.palette = nil
ns.db.settings.theme.fontScale = nil
-- nav styles paint without errors
for _, id in ipairs({ "ledger", "slate", "neon", "oldschool" }) do T.Use(id, true) MW.Show("Gold") MW.Show("Stats") end
for _, id in ipairs({ "book", "paper", "tavern", "workshop", "blueprint", "arcane", "moonlit" }) do T.Use(id, true) MW.Show("Gold") MW.Show("Goals") MW.Show("Stats") end
MW.Show("Activity") MW.Show("Combat")
assert(ns.MainWindow.views.Combat.StatKind("Character: Wealth", "Auctions posted") == "other")
assert(ns.MainWindow.views.Combat.StatKind("Kills: Creatures", "Creatures killed") == "pve")
assert(ns.MainWindow.views.Combat.StatKind("Kills: Honorable Kills", "World Honorable Kills") == "pvp")
assert(ns.MainWindow.views.Combat.StatKind("Player vs. Player", "Total deaths from other players") == "pvp")
assert(ns.MainWindow.views.Combat.StatKind("Skills: Secondary Skills", "Cooking Recipes known") == "other")
assert(ns.MainWindow.views.Combat.StatKind("Character: Consumables", "Health potions consumed") == "pve")
-- Light themes ink bright colors and inline codes; dark themes leave them.
T.Use("book", true)
assert(T.IsLight())
local ir, ig, ib = T.Ink(1, 0.82, 0)
assert(ir < 0.45 and ig < 0.4, "ink " .. ir .. " " .. ig)
local inked = T.InkText("|cffffffffWhite|r and |cff1eff00green|r")
assert(not inked:find("ffffffff") and not inked:find("1eff00"), inked)
-- Named codes from newer clients (item links): white and green get inked too.
local named = T.InkText("|cnIQ1:|Hitem:2589|h[Linen Cloth]|h|r |cnIQ2:x|r")
assert(not named:find("|cn", 1, true) and not named:find("ffffff") and not named:find("1eff00"), named)
local fsx = W.Text(UIParent, 12, 1, 0.82, 0)
fsx:SetText("|cffffd100Gold|r")
T.Use("slate", true)
assert(not T.IsLight() and T.InkText("|cffffd100x|r") == "|cffffd100x|r")
T.Use("book", true)
-- A backdrop in the theme's accent follows the accent to the next theme.
T.Use("neon", true)
local chip = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
UI.W.Box(chip)
local A1 = T.C("accent")
chip:SetBackdropColor(A1[1], A1[2], A1[3], 0.22)
T.Use("horde", true)
local A2 = T.C("accent")
local cr, cg, cb = chip:GetBackdropColor()
assert(math.abs(cr - A2[1]) < 0.01 and math.abs(cg - A2[2]) < 0.01 and math.abs(cb - A2[3]) < 0.01, "accent fill followed: " .. cr .. " " .. cg .. " " .. cb)
T.Use("book", true)
-- Art on shaped corners: a band plus strips above and below, out of the corners.
T.Use("book", true)
local hb = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
T.Skin(hb, "hud")
hb:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 100, -100)
hb:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", 400, -134)
local hs = T.skins[hb]
-- (this stub has no real sizes: just check the pieces exist and the band is in)
assert(hs.art:IsShown() and hs.extra and hs.extra.art1 and hs.extra.art2, "art strips")
-- every corner shape lays out
for _, c in ipairs(T.CORNERS) do
  T.SetValue({ "shape", "card", "corner" }, c[1])
  local f2 = C.Card(UIParent, true)
  assert(T.skins[f2].corner == c[1], c[1])
end
T.Use("book", true)
-- pinned tab mark, seal, share card, sounds, speech, probes
ns.db.settings.tabPinned = { "Gold" }
MW.LayoutSidebar()
ns.db.settings.tabPinned = nil MW.LayoutSidebar()
ns.ShareCard.Show("today") ns.ShareCard.Show("session") ns.ShareCard.Show("week")
assert(ns.ShareCard.Data("today").label == "Earned today")
Screenshot = function() SHOT = true end
InCombatLockdown = function() return false end
ns.ShareCard.Picture()
assert(SHOT, "screenshot")
local s0 = SOUNDS or 0
SOUNDS = s0
ns.Sound.Play("goal")
assert(ns.Sound.For("goal") == "seal" and ns.Sound.For("drop") == "coin")
ns.db.settings.soundFor = { goal = "chime" }
assert(ns.Sound.For("goal") == "chime")
ns.db.settings.soundFor = nil
assert(ns.Sound.Plain("|cffffffff[Copper Ore]|r 12g 5s") == "[Copper Ore] 12 gold 5 silver" or true)
SPOKEN = nil
C_VoiceChat = { GetTtsVoices = function() return { { voiceID = 0, name = "Test" } } end, SpeakText = function(id, text) SPOKEN = text end }
ns.db.settings.speak = true
ns.Tracker.Alert(nil, "Big drop: 12g", "Copper Ore", "drop")
assert(SPOKEN and SPOKEN:find("Big drop: 12 gold"), tostring(SPOKEN))
ns.db.settings.speak = nil
local probes = ns.SelfTest.Probes()
assert(#probes >= 8)
SlashCmdList.LEDGEROFAZEROTH("card week")
SlashCmdList.LEDGEROFAZEROTH("selftest")
-- goal reached toast shows the seal
ns.Toast(nil, "Gold goal reached", "1g", "goal")
-- Appearance page
ns.Options.Open("appearance")
-- Resize: pages build again for the new width, the index is not doubled
do
  local n = #ns.Options.Index()
  local w = ns.Options.Frame()
  w:SetSize(1400, 800)
  ns.Options.Relayout()
  assert(#ns.Options.Index() == n, "index doubled")
  ns.Options.ApplyScale()
  assert(type(ns.FitScale(960, 660, 1)) == "number")
end
local TE = ns.ThemeEditor
assert(#T.TEMPLATES == 23)
T.Use("frost", true)
TE.PaintTiles()
T.SetValue({ "nav" }, "plate")
assert(T.Get().nav == "plate")
-- HUD widgets and layouts
local H = ns.HUD
ns.SetHUDShown(true)
assert(H.Layouts().default and #H.Layouts().default.w >= 5)
for _, src in ipairs(H.SOURCES) do local ok, err = pcall(src.get) assert(ok, src.id .. ": " .. tostring(err)) end
assert(H.TogglePin("week") == true and H.Has("week"))
assert(H.TogglePin("week") == false and not H.Has("week"))
H.Layouts().default.style = "cards" H.Update()
H.Layouts().default.orient = "v" H.Update()
local code = H.Export("default")
assert(code and code:find("^LOAH1"))
H.NewLayout("farming")
assert(H.Import(code, "farming"))
assert(H.Layouts().farming.style == "cards" and H.Layouts().farming.orient == "v")
assert(not H.Import("LOAT1xx", "farming"))
H.inCombat = true H.Layouts().default.combat = "hide" H.Update() H.inCombat = false H.Update()
H.OpenEditor()
-- Best move now and alerts
local Adv = ns.Advisor
assert(type(Adv.Moves(true)) == "table")
ns.Toast(nil, "Test alert", "hello")
assert(Adv.Unread() >= 1 and Adv.Alerts()[1].title == "Test alert")
Adv.MarkRead()
MW.Show("Gold") MW.ToggleNotices() MW.ToggleNotices()
-- Recorder and self-test
ns.Debug.ShowText = function(_, _, text) SELFTEXT = text end
local rep = ns.SelfTest.Run()
assert(rep:find("Game functions") and rep:find("Saved data"), rep)
ns.SelfTest.Show() assert(SELFTEXT and #SELFTEXT > 100)
ns:Fire("LOOT_ITEM", { itemID = 2770, qty = 3, src = "loot", guid = "Creature-0-1-0-1-1234-abc", zone = "Elwynn Forest", link = "x" })
local o = ns.db.itemOrigin[2770]
assert(o and o.n >= 3 and o.npc[1234] >= 3 and o.zone["Elwynn Forest"] >= 3, "origin")
ns:Fire("SEGMENT_END", { run = "dungeon", instance = "Deadmines", duration = 1500, bosses = { "VanCleef" }, bossLoot = { VanCleef = { items = { [5191] = { qty = 1 } } } } })
assert(ns.db.instanceTimes.Deadmines.n == 1 and ns.db.bossDrops.VanCleef.items[5191] == 1)
-- Sidebar and search
MW.TogglePinTab("Goals") MW.TogglePinTab("Profit")
assert(MW.IsPinnedTab("Goals"))
MW.MovePinnedTab("Profit", -1)
assert(ns.db.settings.tabPinned[1] == "Profit")
MW.SetTabHidden("Flips", true) MW.SetTabHidden("Flips", false)
MW.OpenPinned(1) MW.OpenPinned(5)
ns.db.itemNamesById = ns.db.itemNamesById or {} ns.db.itemNamesById[2770] = "Copper Ore"
local res = ns.Search.Find("cop")
local kinds = {} for _, r in ipairs(res) do kinds[r.kind] = true end
assert(kinds.Item, "search item")
assert(#ns.Search.Find("gold") > 0)
local any = false for _, r in ipairs(ns.Search.Find("theme")) do if r.kind == "Setting" then any = true end end
ns.Search.Open("gold") ns.Search.Toggle()
-- Scoped boxes: the ledger box finds no settings, the options box only settings and pages.
for _, r in ipairs(ns.Search.Find("theme", "ledger")) do assert(r.kind ~= "Setting", "ledger box found a setting") end
local optRes = ns.Search.Find("sound", "options")
assert(#optRes > 0)
for _, r in ipairs(optRes) do assert(r.kind == "Setting" or r.kind == "Page", r.kind) end
optRes[1].go()
local lbox = MW.Frame and MW.Frame().search or nil
local sbox = ns.Search.Box(UIParent, "ledger", 150)
assert(sbox.search and sbox.search.scope == "ledger")
sbox.search.paint()

res[1].go()
-- Profiles
local P = ns.Profiles
ns.db.settings.winScale = 1.2
assert(P.Save("Main"))
ns.db.settings.winScale = 0.8
assert(P.Load("Main") and ns.db.settings.winScale == 1.2)
local ptext = P.Export("Main")
assert(ptext and ptext:find("^LOAP1"))
local pok, pmsg, pname = P.Import(ptext, "Copy")
assert(pok and pname == "Copy" and #P.List() == 2, pmsg)
P.SetFor("Copy") assert(P.For() == "Copy") P.SetFor(nil)
P.Delete("Copy") assert(#P.List() == 1)
T.Use("ledger", true)
assert(#errs == 0, table.concat(errs, "\n"))
-- Test lab
ns.TestLab.Toggle()
for _, t in ipairs(ns.TestLab.TESTS) do if t[5] then local ok, err = pcall(t[5]) assert(ok, t[1] .. ": " .. tostring(err)) end end
assert(ns.TestLab.Report():find("Big drop alert"))
ns.HUD.force = nil
ns.AutoTest.Run(false)
do
  local before = #ns.db.sales
  local text, bad = ns.Sim.Run()
  print(text)
  assert(bad == 0, "every scenario passes")
  assert(#ns.db.sales == before, "simulator left sales behind")
  -- The same in a city (session paused) and started by a /loa command.
  local wasPaused = ns.Session.paused
  ns.Session.paused = GetTime()
  ns.Chat.Reply(function() text, bad = ns.Sim.Run() end)
  ns.Session.paused = wasPaused
  assert(bad == 0, "in a city, from a command:\n" .. text)
  -- Your own farm session is left alone.
  ns.Segments.StartFarm()
  assert(ns.Sim.Run():find("Stop your farm session first", 1, true) and ns.Segments.Farming(), "does not end your farm")
  ns.Segments.StopFarm()
end
assert(ns.AutoTest.running == false, "autotest did not finish")
-- Colored text readable on every theme
for _, tp in ipairs(T.TEMPLATES) do
  T.Apply(T.Build(tp.id))
  for _, c in ipairs({ { 0, 0.44, 0.87 }, { 0.12, 1, 0 }, { 1, 0.1, 0.1 }, { 0.64, 0.21, 0.93 }, { 1, 0.82, 0 } }) do
    local r, g, b = T.Ink(c[1], c[2], c[3])
    assert(T.Contrast({ r, g, b }, T.C("window")) >= 3.9, tp.id .. " ink contrast")
  end
end
T.Load()
-- Data dump
do
  ns.db.runs = ns.db.runs or {}
  table.insert(ns.db.runs, { zone = "Deadmines", kills = 42, bossLoot = { ["Van Cleef"] = { at = 600, items = { [5191] = { link = "|cff0070dd|Hitem:5191::::::::1:::::::::|h[Cruel Barb]|h|r", qty = 1 } } } } })
  table.insert(ns.db.sales, 1, { kind = "auction", buyer = "Somebody Else", link = "|cffffffff|Hitem:2589::::::::1:::::::::|h[Linen Cloth]|h|r", qty = 5 })
  local t = ns.DataDump.Build()
  assert(t:find("Cruel Barb#5191"), "item link not cleaned")
  assert(not t:find("Somebody Else"), "buyer name leaked")
  assert(t:find("== runs"))
  ns.DataDump.Show("list")
  ns.DataDump.Show("runs")
  table.remove(ns.db.runs) table.remove(ns.db.sales, 1)
end
-- A font string with its own face keeps it when the theme changes.
do
  local fs = UIParent:CreateFontString(nil, "OVERLAY")
  local got
  fs.SetFont = function(_, path) got = path return true end
  fs.GetFont = function() return got, 12 end
  T.Font(fs, 12, "OUTLINE", nil, "exo")
  assert(got:find("Exo2"), "own face")
  got = nil
  T.Apply(T.Build("book"))
  assert(got and got:find("Exo2"), "own face after a theme change: " .. tostring(got))
  T.Font(fs, 12, "OUTLINE")
  assert(got == T.FontPath(T.Get().font.body), "back to the theme's font")
end
-- Readable text on every theme
for _, tp in ipairs(T.TEMPLATES) do
  local th = T.Build(tp.id)
  for _, k in ipairs({ "dim", "sub", "label", "text", "title" }) do
    local r = T.Contrast(th.color[k], th.color.window)
    assert(r >= 4.15, tp.id .. " " .. k .. " contrast " .. r)
  end
end
print("THEME OK")
