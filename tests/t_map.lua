-- Ledger's own map: the canvas arithmetic, the layers, saved paths, the walk
-- recorder and the Map tab. Run: lua5.1 t_map.lua <addon root>
-- The game stubs are the ones of t_qol.lua (everything above its first test).
local root = arg[1]
local src = io.open(root .. "/tests/t_qol.lua"):read("*a")
local head = assert(src:match("^(.-)\n%-%- 1%.5%.0 comfort features"), "t_qol.lua head not found")
-- Map art for zone 1429 (a 1002 x 668 picture in 256 px tiles), one explored
-- piece, a continent above it and two flight points.
local preload = [[
BG = {}
-- As BugSack talks to it: a list, a session number and the game's EventRegistry.
BG.db = {}
BugGrabber = { GetDB = function() return BG.db end, GetSessionId = function() return 7 end }
EventRegistry = { RegisterCallback = function(_, event, fn) assert(event == "BugGrabber.BugGrabbed") BG.fn = fn end }
C_Map.GetMapArtLayers = function(id) if id == 1429 or id == 1415 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end return {} end
C_Map.GetMapArtLayerTextures = function(id) local t = {} for i = 1, 12 do t[i] = 9000 + i end return t end
C_Map.GetMapInfo = function(id)
  if id == 1415 then return { mapID = 1415, name = "Eastern Kingdoms", mapType = 2, parentMapID = 947 } end
  if id == 947 then return { mapID = 947, name = "Azeroth", mapType = 1, parentMapID = 0 } end
  return { mapID = id, name = "Elwynn Forest", mapType = 3, parentMapID = 1415 }
end
C_Map.GetMapInfoAtPosition = function(id, x, y) if id == 1415 then return { mapID = 1429, name = "Elwynn Forest" } end end
C_MapExplorationInfo = { GetExploredMapTextures = function() return { { textureWidth = 300, textureHeight = 200, offsetX = 100, offsetY = 50, fileDataIDs = { 1, 2 } } } end }
-- The gossip window: picking an option runs whatever hooked it.
C_GossipInfo = { SelectOption = function() end, SelectOptionByIndex = function() end, GetOptions = function() return BG.options end }
do
  local old = hooksecurefunc
  hooksecurefunc = function(a, b, c)
    if a == C_GossipInfo then local f = a[b] a[b] = function(...) f(...) c(...) end return end
    if old then return old(a, b, c) end
  end
end
C_TaxiMap = { GetTaxiNodesForMap = function() return { { name = "Goldshire", position = { x = 0.42, y = 0.65 } }, { name = "Far away", position = { x = 0.9, y = 0.1 }, isUndiscovered = true } } end }
]]
local chunk = assert(loadstring(head:gsub("\nlocal ns = {}\n", "\n" .. preload .. "local ns = {}\n", 1) .. "\nreturn ns, fire, UIK", "=qol-head"))
local ns, fire = chunk()
local function near(a, b) return math.abs(a - b) < 1e-6 end
local MC, ML, MW = ns.MapCanvas, ns.MapLayers, ns.MainWindow
assert(MC and ML and MW.views["Map"], "map parts loaded")

-- Layout: zoomed out the whole map fits and sits in the middle.
local s, ox, oy, cx, cy, zoom = MC.Layout(600, 400, 1000, 500, 1, 0.9, 0.9)
assert(near(s, 0.6) and near(ox, 0) and near(oy, 50) and cx == 0.5 and cy == 0.5 and zoom == 1, "fit")
-- Zoomed in, the centre is kept inside the map.
s, ox, oy, cx, cy = MC.Layout(600, 400, 1000, 500, 4, 0, 1)
assert(near(s, 2.4) and near(cx, 0.125) and near(ox, 0) and near(cy, 1 - 200 / 1200) and near(oy, 400 - 1200), "clamped to the edges")
assert(select(6, MC.Layout(600, 400, 1000, 500, 99)) == MC.MAX_ZOOM and select(6, MC.Layout(600, 400, 1000, 500, 0)) == 1, "zoom limits")
-- Zooming at the mouse keeps the spot under the mouse.
local ncx, ncy = MC.ZoomAt(600, 400, 1000, 500, 4, 0.25, 0.4, 150, 100)
local s2, ox2, oy2 = MC.Layout(600, 400, 1000, 500, 4, ncx, ncy)
assert(near(ox2 + 0.25 * 1000 * s2, 150) and near(oy2 + 0.4 * 500 * s2, 100), "zoom at the mouse")
print("layout ok")

-- The nearest line.
local lines = { { pts = { 0.1, 0.1, 0.9, 0.1 } }, { pts = { 0.1, 0.5, 0.5, 0.5, 0.5, 0.9 }, loop = true } }
assert(MC.NearestPath(lines, 0.5, 0.105, 1000, 1000, 6) == 1, "on the first line")
assert(MC.NearestPath(lines, 0.5, 0.2, 1000, 1000, 6) == nil, "too far from any line")
assert(MC.NearestPath(lines, 0.3, 0.7, 1000, 1000, 6) == 2, "on the closing side of the loop")
assert(MC.NearestPath({}, 0.5, 0.5, 100, 100) == nil)
-- Explored pieces: 300 x 200 in 256 px tiles = two tiles side by side.
local pieces = MC.ExploredPieces({ w = 300, h = 200, x = 100, y = 50, files = { 1, 2 } }, 256, 256)
assert(#pieces == 2 and pieces[1].w == 256 and pieces[1].h == 200 and near(pieces[1].v, 200 / 256) and pieces[1].u == 1, "first piece")
assert(pieces[2].x == 356 and pieces[2].w == 44 and near(pieces[2].u, 44 / 64) and pieces[2].file == 2, "second piece is cut")
print("lines and pieces ok")

-- The game layer.
local art = ns.Game.MapArt(1429)
assert(art and art.cols == 4 and art.rows == 3 and #art.tiles == 12 and art.w == 1002, "map art")
assert(ns.Game.MapArt(5) == nil, "no art")
assert(#ns.Game.MapExplored(1429) == 1 and ns.Game.MapExplored(1429)[1].x == 100)
local taxi = ns.Game.TaxiNodes(1429)
assert(#taxi == 2 and taxi[1].known and not taxi[2].known and taxi[1].x == 0.42)
local px, py = ns.Game.PositionOn(1429)
assert(px == 0.5 and py == 0.4, "position on a map")

-- Layers: on and off, counts, what a broken layer does.
local db = ns.db
db.mapPaths, db.mapNotes, db.routes = nil, nil, {}
for _, l in ipairs(ML.List()) do assert(type(l.id) == "string" and l.name and l.icon, "layer " .. tostring(l.id)) end
assert(ML.On("routes") and ML.On("vendors") and not ML.On("deaths") and not ML.On("nope"), "defaults")
ML.Set("vendors", false) assert(not ML.On("vendors"))
local p = assert(ML.AddPath(1429, "Hogger|c patrol", { 0.2, 0.2, 0.3, 0.25, 0.4, 0.2, 7, 7 }, "patrol", { npc = 448 }))
assert(p.name == "Hoggerc patrol" and #p.pts == 6 and p.kind == "patrol" and p.npc == 448, "path cleaned: " .. p.name)
assert(not ML.AddPath(1429, "x", { 0.5 }) and not ML.AddPath("no", "x", { 0, 0, 1, 1 }), "bad paths refused")
ns.MapNotes.Add(1429, 0.3, 0.3, "Chest here")
ns.Routes.New(1429, "Copper loop", { 0.1, 0.1, 0.2, 0.1, 0.2, 0.2 })
local pins, paths, counts = ML.Collect(1429, {})
assert(counts.paths == 1 and counts.notes == 1 and counts.routes == 1 and counts.flights == 2, "counts")
assert(counts.vendors == nil, "a layer that is off gives nothing")
local onlyPins, onlyPaths = ML.Collect(1429, {}, { notes = true })
assert(#onlyPins == 1 and #onlyPaths == 0 and onlyPins[1].title == "Chest here" and onlyPins[1].layer == "notes", "only one layer")
local logged = 0
local oldLog = ns.LogError
ns.LogError = function() logged = logged + 1 end
ML.Add({ id = "broken", name = "Broken", icon = "other", pins = function() error("boom") end, paths = function() return { { pts = { 0.1 } }, { pts = { 0, 0, 1, 1 } } } end })
pins, paths, counts = ML.Collect(1429, {})
assert(logged == 1 and counts.broken == 1, "a broken layer is skipped, a bad line dropped")
ML.Add({ id = "broken", name = "Broken", icon = "other", pins = function() return { { x = 2, y = 0.5 }, { x = 0.5, y = 0.5, title = "ok" } } end })
pins, paths, counts = ML.Collect(1429, {})
assert(counts.broken == 1, "pins off the map are dropped")
ML.Add({ id = "broken", name = "Broken", icon = "other", pins = function() local t = {} for i = 1, 2000 do t[i] = { x = 0.5, y = 0.5 } end return t end })
pins, paths, counts = ML.Collect(1429, {}, { broken = true, notes = true })
assert(counts.broken == ML.MAX_LAYER_PINS and counts.notes == 1, "one full layer leaves room for the others")
ns.LogError = oldLog
ML.BY_ID.broken = nil
for i, l in ipairs(ML.LAYERS) do if l.id == "broken" then table.remove(ML.LAYERS, i) break end end
local zones = ML.Maps()
assert(zones[1] and zones[1].map == 1429 and zones[1].n >= 3, "zones with something on them")
local r = ML.AsRoute(1429, p)
assert(r.map == 1429 and r.pts == p.pts and r.loop == false)
print("layers ok")

-- Rares: a pin per sighting, a line through two or more.
db.rareBook = { [448] = { name = "Hogger", kills = 2, seen = { { ns.Time() - 7200, 1429, 0.25, 0.75 }, { ns.Time() - 60, 1429, 0.27, 0.78 }, { ns.Time(), 12, 0.5, 0.5 } } } }
pins, paths = ML.Collect(1429, {}, { rares = true })
assert(#pins == 2 and #paths == 1 and pins[2].size > pins[1].size and paths[1].title:find("Hogger"), "rare sightings")
-- The guide you run: its "go to" steps, numbered.
local g = ns.Guides.Add and ns.Guides.Add({ name = "Map test", map = 1429, steps = { "Buy a pick", "To the mine [go 40.5 60]", "Then here [go 45, 62]" } })
if g then
  ns.char.guideRun = { id = g.id, step = 2, ticks = {} }
  pins, paths = ML.Collect(1429, {}, { guide = true })
  assert(#pins == 2 and pins[1].label == "2" and near(pins[1].x, 0.405) and #paths == 1, "guide steps on the map")
  ns.char.guideRun = nil
end

-- Walking a path: points are added as you move, the walk is saved slimmer.
local pos = { 0.5, 0.4 }
local oldPos = ns.Game.Position
ns.Game.Position = function() return 1429, pos[1], pos[2] end
assert(ML.RecordStart("My walk", "path") and ML.Recording(), "recording")
assert(not ML.RecordTick(), "standing still adds nothing")
for i = 1, 20 do pos[1] = 0.5 + i * 0.01 ML.RecordTick() end
for i = 1, 20 do pos[2] = 0.4 + i * 0.01 ML.RecordTick() end
assert(#ML.Recording().pts == 82, "41 points")
local walked = assert(ML.RecordStop())
assert(not ML.Recording() and walked.src == "walk" and #walked.pts == 6, "a corner is three points, got " .. #walked.pts / 2)
assert(select(2, ML.RecordStop()), "nothing to stop")
ML.RecordStart("drop", "path")
assert(ML.RecordStop(true) == nil and #ML.Paths(1429) == 2, "cancel keeps nothing")
local out = {}
local oldPrint = ns.Print
ns.Print = function(...) out[#out + 1] = table.concat({ ... }, " ") end
ML.Command("start patrol Old Blanchy")
pos[1] = 0.6 ML.RecordTick()
assert(ML.Recording().kind == "patrol" and ML.Recording().name == "Old Blanchy", "/loa path start patrol <name>")
ML.Command("stop")
assert(out[#out]:find("Old Blanchy") and #ML.Paths(1429) == 3 and ML.Paths(1429)[3].kind == "patrol", out[#out])
ML.Command("list")
assert(out[#out]:find("Old Blanchy"), "list")
ML.Command("what")
assert(out[#out]:find("Usage"), "usage")
SlashCmdList.LEDGEROFAZEROTH("path list")
ns.Print = oldPrint
ns.Game.Position = oldPos
-- Deleting can be undone.
assert(ML.RemovePath(1429, walked) and #ML.Paths(1429) == 2 and not ML.RemovePath(1429, walked))
ns.Undo.Undo()
assert(#ML.Paths(1429) == 3, "undo brings the path back")
print("paths ok")

-- The canvas: it draws tiles, lines and pins, and skips what is off view.
local parent = CreateFrame("Frame", nil, UIParent)
parent:SetSize(900, 700)
parent:SetPoint("CENTER")
local c = MC.New(parent)
c:SetPoint("TOPLEFT")
c:SetSize(600, 400)
local changedTo
c.onMap = function(id) changedTo = id end
c:SetMap(1429)
assert(changedTo == 1429 and c.artInfo and near(c.s, math.min(600 / 1002, 400 / 668)), "map set")
assert(c.counts.paths == 3 and c.shownPins >= 6 and c.shownLines > 0, "pins and lines drawn")
local allPins = c.shownPins
c:CenterOn(0.25, 0.75, 8)
assert(c.zoom == 8 and c.shownPins < allPins and c.shownPins >= 1, "zoomed in on the rare: fewer pins drawn")
c:CenterOn(5, 5, 2)
assert(c.cx <= 0.75 + 1e-9 and c.cy <= 0.75 + 1e-9, "the view stays on the map")
c:SetMap(5)
assert(not c.artInfo and c.zoom == 1, "a map without a picture still works")
c.only = { notes = true }
c:SetMap(1429)
assert(c.counts.notes == 1 and c.counts.paths == nil, "a canvas can show only some layers")
c.extraPaths = { { pts = { 0.1, 0.1, 0.2, 0.2 }, dots = true } }
c.extraPins = { { x = 0.1, y = 0.1, icon = "star" } }
c.Redraw()
assert(c.shownPins == 2, "extra pins on top")
print("canvas ok")

-- The Map tab: opens, draws, a path can be drawn by hand.
local V = MW.views["Map"]
MW.Show("Map")
assert(MW.Current() == "Map" and V.canvas and V.canvas.mapID == 1429, "tab open on the zone you are in")
V.DrawStart("patrol")
assert(V.Drawing() and V.Drawing().map == 1429)
V.canvas.onClick(0.3, 0.3, "LeftButton")
V.canvas.onClick(0.4, 0.3, "LeftButton")
V.canvas.onClick(0.9, 0.9, "LeftButton")
V.canvas.onClick(0, 0, "RightButton")
assert(#V.Drawing().pts == 4, "right-click takes the last point away")
V.Drawing().name = "Drawn patrol"
local saved = assert(V.DrawSave())
assert(saved.kind == "patrol" and saved.src == "draw" and not V.Drawing() and #ML.Paths(1429) == 4, "drawn path saved")
V.DrawStart("path") V.DrawCancel()
assert(not V.Drawing())
-- The continent: a click goes into the zone under it, zoom out goes back.
assert(V.GoOut() and V.MapID() == 1415, "zoom out to the continent")
V.canvas.onClick(0.5, 0.5, "LeftButton")
assert(V.MapID() == 1429, "a click on the continent opens the zone")
-- Menus build without errors.
V.canvas.onClick(0.5, 0.5, "RightButton")
V.canvas.onPin({ x = 0.2, y = 0.2, title = "Hogger patrol", layer = "paths", key = saved }, "RightButton")
assert(#V.PathMenu(1429, saved) >= 6)
V.Show(1429, 0.25, 0.75, 4)
assert(V.canvas.zoom == 4 and near(V.canvas.cx, 0.25), "show a spot")
SlashCmdList.LEDGEROFAZEROTH("map")
-- A walked day from Field notes, then the day list with that day chosen.
V.ShowDay("2020-01-02", 1429)
MW.Refresh()
assert(not MW.Broken() and V.walkDay == "2020-01-02" and type(V.day) == "table", "the day shown and the day list are two things")
assert(V.canvas.ctx.day == "2020-01-02", "the walk layer gets the chosen day")
V.walkDay = nil
print("tab ok")

-- Errors in Ledger's own scripts reach its error list, also when an error
-- addon owns the game's error handler, and a broken tab says so.
assert(ns.SelfTest.CatchesErrors(), "a frame script's error is caught")
local quiet, seen = ns.LogError, {}
ns.LogError = function(err, where) seen[#seen + 1] = where .. ": " .. tostring(err) end
local renderMap = V.Render
V.Render = function() error("tab broke") end
MW.Refresh()
assert(MW.Broken() and #seen >= 1 and seen[1]:find("tab Map") and seen[1]:find("tab broke"), "a broken tab is logged and shown")
V.Render = renderMap
MW.Refresh()
assert(not MW.Broken(), "and it comes back")
ns.LogError = quiet
assert(BG.fn, "Ledger listens to BugGrabber")
local before = #ns.errors
local After = C_Timer.After
C_Timer.After = function(_, fn) fn() end
local function grabbed(e) BG.db[#BG.db + 1] = e BG.fn({}, "id") end
grabbed({ session = 7, counter = 1, message = "Interface/AddOns/Questie/x.lua:1: not ours" })
grabbed({ session = 6, counter = 1, message = "Interface/AddOns/LedgerOfAzeroth/UI/Old.lua:1: last week" })
assert(#ns.errors == before, "other addons' errors are theirs, older sessions are over")
grabbed({ session = 7, counter = 1, message = "Interface/AddOns/LedgerOfAzeroth/UI/X.lua:1: boom", stack = "LedgerOfAzeroth/UI/X.lua:1: in main chunk" })
BG.fn({}, "id")
C_Timer.After = After
assert(#ns.errors == before + 1 and ns.errors[1].stack, "ours is kept once")
assert(ns.bugGrabber, "connected")
assert(ns.Debug.Report and ns.Debug.Report():find("X.lua:1: boom", 1, true), "and is in the bug report")
print("errors ok")

-- Townsfolk, through the game's own events and the real recorders.
do
  local TF, WB = ns.Townsfolk, ns.WorldBook
  db.townBook, db.vendorBook = nil, nil
  ML.Set("vendors", true)
  local who = { npc = {}, mouseover = {}, target = {} }
  local px, py = 0.322, 0.582
  local oldPos, oldGUID, oldName, oldAfter = ns.GetPlayerMapPosition, UnitGUID, UnitName, C_Timer.After
  ns.GetPlayerMapPosition = function() return 1455, px, py end
  UnitGUID = function(u) local w = who[u] return w and w.id and ("Creature-0-1-0-5-" .. w.id .. "-0001") or (w and w.guid) or oldGUID(u) end
  UnitName = function(u) local w = who[u] if w then return w.name end return oldName(u) end
  C_TooltipInfo = { GetUnit = function(u) return { lines = { { leftText = who[u].name }, { leftText = who[u].sub } } } end }
  C_Timer.After = function(_, fn) fn() end
  local near, foe = true, false
  CheckInteractDistance = function() return near end
  UnitCanAttack = function() return foe end
  CanMerchantRepair = function() return true end
  GetMerchantNumItems = function() return 2 end
  GetMerchantItemLink = function(i) return "|cffffffff|Hitem:" .. (3400 + i) .. "::|h[Pick " .. i .. "]|h|r" end
  C_MerchantFrame = { GetItemInfo = function(i) return { name = "Pick " .. i, price = 10 * i, stackCount = 1, hasExtendedCost = false } end }
  who.npc = { id = 5107, name = "Mangorn Flinthammer", sub = "Heavy Armor Merchant" }
  fire("MERCHANT_SHOW")
  local e = db.townBook[5107]
  assert(e and e.n == "Mangorn Flinthammer" and e.m == 1455 and e.x == 0.322 and e.y == 0.582 and e.r.vendor and e.r.repair, "vendor remembered with the spot")
  local pins, _, counts = ML.Collect(1455, {})
  assert(counts.vendors == 1, "the vendor you opened is on the map: " .. tostring(counts.vendors))
  local got, lines = nil, {}
  for _, p in ipairs(pins) do if p.layer == "vendors" then got = p end end
  assert(got.title == "Mangorn Flinthammer" and got.x == 0.322 and got.icon == "vendor")
  got.tip({ AddLine = function(_, t) lines[#lines + 1] = t end, AddDoubleLine = function(_, a) lines[#lines + 1] = a end })
  assert(table.concat(lines, "|"):find("Heavy Armor Merchant, repairs", 1, true) and table.concat(lines, "|"):find("Sells 2 items", 1, true), table.concat(lines, "|"))
  -- Trainer opened, trainer passed by, a hostile one, one far away, a player.
  px = 0.5 who.npc = { id = 1, name = "Class Teacher", sub = "Mage Trainer" } fire("TRAINER_SHOW")
  px = 0.6 who.mouseover = { id = 2, name = "Yarr", sub = "<Mining Trainer>" } fire("UPDATE_MOUSEOVER_UNIT")
  assert(db.townBook[2].q == 1 and db.townBook[2].s == "Mining Trainer" and db.townBook[2].r.trainer, "passed by")
  near = false who.mouseover = { id = 3, name = "Far", sub = "Cooking Trainer" } fire("UPDATE_MOUSEOVER_UNIT") near = true
  foe = true who.target = { id = 4, name = "Foe", sub = "Cooking Trainer" } fire("PLAYER_TARGET_CHANGED") foe = false
  who.target = { guid = "Player-1-ABC", name = "Some Player", sub = "Trainer Guild" } fire("PLAYER_TARGET_CHANGED")
  who.target = { id = 5, name = "Wolf", sub = "Level 5 Beast" } fire("PLAYER_TARGET_CHANGED")
  assert(not db.townBook[3] and not db.townBook[4] and not db.townBook[5], "only close, friendly people with a job")
  for _, t in pairs(db.townBook) do assert(t.n ~= "Some Player", "never players") end
  -- Talking sets the real spot, a later glance does not move it.
  px = 0.61 who.npc = { id = 2, name = "Yarr", sub = "Mining Trainer" } fire("TRAINER_SHOW")
  px = 0.65 who.mouseover = who.npc fire("UPDATE_MOUSEOVER_UNIT")
  assert(db.townBook[2].q == 3 and db.townBook[2].x == 0.61, "the spot where you talked stays")
  -- Guards mark places; next to someone you know the marker steps back.
  local poi = { name = "Ironforge Mining Trainer", position = { x = 0.612, y = 0.58 } }
  C_GossipInfo.GetPoiForUiMapID = function() return 9 end
  C_GossipInfo.GetPoiInfo = function() return poi end
  local mapID = ns.Game.MapID ns.Game.MapID = function() return 1455 end
  fire("DYNAMIC_GOSSIP_POI_UPDATED")
  poi = { name = "Ironforge Fishing Trainer", position = { GetXY = function() return 0.2, 0.2 end } } fire("DYNAMIC_GOSSIP_POI_UPDATED")
  poi = { name = "Ironforge Bank", position = { x = 0.35, y = 0.6 } } fire("DYNAMIC_GOSSIP_POI_UPDATED")
  -- What you asked says what the marker is for; places that say it already count once.
  local function page(...) BG.options = {} for i, n in ipairs({ ... }) do BG.options[i] = { gossipOptionID = 100 + i, orderIndex = i, name = n } end end
  local function mark(name, x) poi = { name = name, position = { x = x, y = 0.05 } } fire("DYNAMIC_GOSSIP_POI_UPDATED") return db.townBook["poi:1455:" .. name] end
  who.npc = { id = 77, name = "Ironforge Guard" }
  local root, jobs = { "The bank", "|cff0000ffGryphon Master|r", "A class trainer", "A profession trainer" }, { "Alchemy", "Fishing" }
  assert(mark("Traveling Fisherman", 0.9).r.place, "no question heard: only a place")
  page(unpack(root)) C_GossipInfo.SelectOption(104) page(unpack(jobs)) C_GossipInfo.SelectOptionByIndex(2)
  local f = mark("Traveling Fisherman", 0.9)
  assert(f.r.trainer and not f.r.place and f.s == "Fishing trainer", "fishing trainer: " .. tostring(f.s))
  C_GossipInfo.SelectOption(101)
  assert(mark("Berryfizz's Potions", 0.8).s == "Alchemy trainer", "the other choice on the same page")
  page(unpack(root)) C_GossipInfo.SelectOption(102)
  f = mark("Ironforge Gryphon Master", 0.7)
  assert(f.r.place and not f.r.trainer and f.s == "Gryphon Master", "back at the first page: " .. tostring(f.s))
  C_GossipInfo.SelectOption(103) page("Mage", "Hunter") C_GossipInfo.SelectOption(101)
  assert(mark("Hall of Mysteries", 0.6).s == "Mage trainer")
  who.npc = { id = 78, name = "Another Guard" } page(unpack(root)) C_GossipInfo.SelectOption(101)
  f = mark("Vault of Ironforge", 0.5)
  assert(f.r.bank and f.s == "The bank", "a bank under another name")
  for k in pairs(db.townBook) do if type(k) == "string" and db.townBook[k].y == 0.05 then db.townBook[k] = nil end end
  ns.Game.MapID = mapID
  px = 0.31 fire("MAIL_SHOW") px = 0.315 fire("MAIL_SHOW")
  _, _, counts = ML.Collect(1455, {})
  assert(counts.trainers == 3, "class trainer, mining trainer, fishing marker: " .. tostring(counts.trainers))
  assert(counts.town == 2, "bank and one mailbox: " .. tostring(counts.town))
  assert(ML.BY_ID.trainers.maps()[1455] >= 3, "in the zone list")
  -- Data from before this recorder comes along at login.
  db.townBook = nil
  ns:Fire("READY")
  assert(db.townBook[5107] and db.townBook[5107].x == 0.322, "vendors from the price book")
  assert(TF.Job("Sturdy Goods Vendor") == "vendor" and TF.Job("Goldshire Inn", true) == "inn" and not TF.Job("Dinner Guest", true) and not TF.Job("Level 5 Beast"))
  ns.GetPlayerMapPosition, UnitGUID, UnitName, C_Timer.After = oldPos, oldGUID, oldName, oldAfter
  for _, ev in ipairs({ "MERCHANT_CLOSED", "TRAINER_CLOSED", "MAIL_CLOSED" }) do fire(ev) end
  print("town ok")
end

-- The logbook, through the real events: a gathered node and its skill point.
local LB = ns.Logbook
local mining = 50
C_SkillInfo = {
  GetNumSkillLines = function() return 3 end,
  GetSkillLineInfo = function(i)
    if i == 1 then return { isHeader = true, name = "Professions", rank = 0 } end
    if i == 2 then return { name = "Mining", rank = mining, maxRank = 75, skillID = 186 } end
    return { name = "Swords", rank = 40, maxRank = 50, skillID = 43 }
  end,
  GetSkillLineInfoByID = function(id) if id == 186 then return { name = "Mining", rank = mining } end end,
}
local sk = ns.Game.Skills()
assert(sk.Mining and sk.Mining.rank == 50 and sk.Swords and not sk.Professions and ns.Game.SkillName(186) == "Mining", "skills read")
db.skillUps = nil
LB.Scan()
ns:Fire("NODE_GATHERED", { kind = "Mining", name = "Copper Vein" })
ns:Fire("NODE_GATHERED", { kind = "Mining", name = "Copper Vein" })
mining = 51
assert(LB.Scan() == 1, "one skill went up")
local chance, ups, tries = LB.SkillChance("Mining", "Copper Vein", 50)
assert(chance == 0.5 and ups == 1 and tries == 2, "a point in two tries at 50")
ns:Fire("NODE_GATHERED", { kind = "Mining", name = "Copper Vein" })
assert(select(3, LB.SkillChance("Mining", "Copper Vein")) == 3 and select(3, LB.SkillChance("Mining", "Copper Vein", 50)) == 3, "50 to 54 is one step")
local srows = LB.SkillRows()
assert(#srows == 1 and srows[1].lo == 50 and srows[1].hi == 54 and srows[1].k == "Mining", "rows for the list")
-- Lost time: the live farm session gets the seconds, the saved one keeps them.
assert(ns.Segments.StartFarm() and ns.Segments.FarmLive(), "farm session on")
LB.Tick(ns.Segments.FarmLive(), 90, "vendor", true, true)
assert(ns.Segments.FarmLive().lost.vendor == 90 and ns.Segments.FarmLive().lost.bags == 90)
assert(LB.State() == nil, "farming: nothing lost")
fire("MERCHANT_SHOW")
assert(LB.State() == "vendor", "a vendor window is open")
fire("MERCHANT_CLOSED")
UnitIsDeadOrGhost = function() return true end
assert(LB.State() == "dead", "dead wins")
UnitIsDeadOrGhost = nil
assert(LB.State() == nil)
local saved = ns.Segments.FarmLive()
saved.time = 600
local rec = ns.Segments.StopFarm()
assert(rec and rec.lost and rec.lost.vendor == 90, "the saved farm session keeps its lost time")
MW.Show("Field notes")
MW.Show("Farms")
print("logbook ok")

print("MAP OK")
