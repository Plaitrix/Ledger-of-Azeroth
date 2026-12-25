-- Test lab (/loa lab): every feature that waits on a game event can be fired
-- on demand, through the same code the game event would run. Each row has a
-- Pass and a Fail mark; "Copy report" puts all marks and the self-test into
-- one text to paste into a bug report. Marks are kept per Ledger version.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local Lab = {}
ns.TestLab = Lab

local WIDTH, HEIGHT = 700, 600
local win

local function marks()
  ns.db.testLab = ns.db.testLab or {}
  local t = ns.db.testLab
  if t.version ~= ns.VERSION then t.version, t.r = ns.VERSION, {} end
  t.r = t.r or {}
  return t.r
end

local function alert(title, text, kind)
  if ns.Tracker and ns.Tracker.Alert then ns.Tracker.Alert(nil, title, text, kind) end
end

-- HUD layouts by situation, in turn.
local CONTEXTS = { "default", "farming", "dungeon", "questing", "pvp" }
local ctxIndex = 0
local function nextHud()
  local H = ns.HUD
  if not H then return end
  ctxIndex = ctxIndex % #CONTEXTS + 1
  local key = CONTEXTS[ctxIndex]
  if ctxIndex == 1 then H.force = nil else H.force = key end
  H.Update()
  local have = H.Layouts()[key] ~= nil
  ns.Print("Test lab: HUD as if " .. key .. (have and "" or " (you have no layout for it, so the default shows; make one in the HUD editor)") ..
    (ctxIndex == 1 and "" or ". Press again to go on, back to normal after pvp."))
end

local function arrow()
  local x, y, map = ns.Arrow.Here()
  if not (x and map) then ns.Print("Test lab: no map position here.") return end
  ns.Arrow.Set(map, math.min(0.98, x + 0.02), y, "Test lab: just east of you")
  ns.Print("Test lab: Ledger's arrow points a little east of you. Turn around: it should keep pointing there. Walk to it: it clears with a sound.")
end

local function gameArrow()
  local G = ns.Game
  local x, y, map = ns.Arrow.Here()
  if not (x and map and G and G.SetWaypoint(map, math.min(0.98, x + 0.03), y)) then ns.Print("Test lab: the game refused the waypoint here.") return end
  ns.Print("Test lab: the game's own marker should be just east of you. Press Clear arrow to remove it.")
end

-- id, name, what to look for, run button text, run function
Lab.TESTS = {
  { "drop", "Big drop alert", "A popup, the drop sound, and the voice if spoken alerts are on.", "Fire", function() alert("Big drop: 52g", "Test item from the test lab", "drop") end },
  { "target", "Farm target reached", "A popup with the quill sound.", "Fire", function() alert("Target reached", "20 x Test ore", "target") end },
  { "goal", "Goal reached with a wax seal", "A popup with a wax seal on it and the seal sound.", "Fire", function() alert("Goal reached", "Test goal: 100g", "goal") end },
  { "wish", "Wish list item arrived", "A popup with the chime sound.", "Fire", function() alert("Wish list", "Test item is in your bags", "wish") end },
  { "alert", "Plain alert", "A popup with the page sound.", "Fire", function() alert("Ledger", "A test alert", "alert") end },
  { "speak", "Spoken words", "You hear \"Ledger test\". Uses the voice set in Options > Tracking.", "Speak", function() if ns.Sound then ns.Sound.Say("Ledger test") end end },
  { "history", "Alert history", "The alert list opens and shows the alerts fired above.", "Open", function() if ns.MainWindow then ns.MainWindow.Show() ns.After(0.1, ns.MainWindow.ToggleNotices) end end },
  { "card", "Share card", "The card for this session, even buttons, readable in your theme.", "Show", function() if ns.ShareCard then ns.ShareCard.Show("session") end end },
  { "picture", "Share card picture", "The interface hides, a screenshot is taken, the interface comes back.", "Take", function()
      if ns.ShareCard then ns.ShareCard.Show("session") ns.After(0.3, ns.ShareCard.Picture) end end },
  { "news", "What's New popup", "The popup with the newest version's card.", "Show", function() if ns.News then ns.News.Show("1.4.0") end end },
  { "error", "Error popup", "A popup that says Ledger hit an error (once per session). Click it: the bug report opens, ready to copy.", "Fire", function() if ns.OnError then ns.OnError("Test error from the test lab", "TestLab") end end },
  { "errorcatch", "Catches its own errors", "Chat says yes. This breaks a hidden script on purpose and checks that Ledger noticed.", "Check", function()
      ns.Print("Ledger catches errors in its own windows: " .. (ns.SelfTest.CatchesErrors() and "yes." or "NO."))
    end },
  { "back", "Back button", "Open a few tabs, then press the arrow next to Alerts (or mouse button 4 on the window): you go back one tab at a time.", "Open", function() if ns.MainWindow then ns.MainWindow.Show("Session") ns.MainWindow.Show("Goals") ns.MainWindow.Show("Sales") end end },
  { "pages", "Pages in long lists", "/loa demo 60 first, then the Sales tab: long lists show 50 rows with Previous and Next under them. /loa real brings your data back.", "Info", function()
      ns.Print("Test lab: type /loa demo 60, open Sales or Farms, page with Previous and Next, then /loa real.") end },
  { "empty", "Empty lists", "On a tab with nothing yet (Field notes, Farms on a new character): a drawing, a line of help and, where it makes sense, a start button.", "Open", function() if ns.MainWindow then ns.MainWindow.Show("Field notes") end end },
  { "gauges", "HUD gauges", "The HUD gets a gold per hour dial and a level ring for 20 seconds (add them for good in the HUD editor).", "Show", function()
      local H = ns.HUD
      if not H then return end
      local lay = H.Active()
      local added = {}
      for _, id in ipairs({ "gphdial", "xpring", "goalring", "repring" }) do
        if not H.Has(id) then lay.w[#lay.w + 1] = { src = id } added[id] = true end
      end
      if not ns.db.settings.hud then ns.SetHUDShown(true) end
      H.Update()
      ns.After(20, function()
        for i = #lay.w, 1, -1 do if added[lay.w[i].src] then table.remove(lay.w, i) end end
        H.Update()
      end)
    end },
  { "chattab", "Chat tab for Ledger", "A chat tab called Ledger is made and gets one test line; the main chat stays clean. Options > General > Chat lines switches back.", "Make", function()
      local f, why = ns.Chat.MakeTab()
      if not f then ns.Print(why) return end
      ns.db.settings.chatOut = "tab"
      ns.After(0.2, function() ns.Print("Test line for the Ledger chat tab.") end)
    end },
  { "chatmain", "Chat lines back to the main chat", "Ledger writes in the main chat again.", "Set", function() ns.db.settings.chatOut = nil ns.Print("Ledger writes here again.") end },
  { "resetui", "Reset windows", "Every Ledger window, the HUD, the arrow and the minimap button go back to where they started.", "Reset", function() ns.Print(ns.UI.ResetPositions() .. " windows are back where they started.") end },
  { "trail", "Where you walked, on the map", "Walk around for a minute first. The world map shows a thin line where you walked today; the Nodes & routes panel offers Make a route.", "Show", function()
      ns.Archive.Show("today")
      if WorldMapFrame and not WorldMapFrame:IsShown() and ToggleWorldMap then ToggleWorldMap() end
      if ns.RoutePanel then ns.RoutePanel.Toggle(true) end
    end },
  { "trailoff", "Hide the walked line", "The line is gone from the map.", "Hide", function() ns.Archive.Show(nil) end },
  { "map", "Ledger's map", "The Map tab shows the zone you are in as a picture, with you as an arrow. Mouse wheel zooms at the mouse, dragging moves the map, the coordinates show bottom left.", "Open", function()
      local V = ns.MainWindow and ns.MainWindow.views["Map"]
      if V then V.picked = nil ns.MainWindow.Show("Map") end
    end },
  { "maptown", "Vendors and trainers on the map", "Open a vendor, a trainer and a mailbox, point at a trainer close by, and ask a guard for the way. All of them show on the map, with what they do on the tooltip.", "Open", function()
      local ML, V = ns.MapLayers, ns.MainWindow and ns.MainWindow.views["Map"]
      if not (ML and V) then return end
      for _, id in ipairs({ "vendors", "trainers", "town" }) do ML.Set(id, true) end
      V.picked = nil
      ns.MainWindow.Show("Map")
    end },
  { "maplayers", "Map layers", "Nodes go off and on again after two seconds. The other switches on the right of the map work the same way, with a count per layer.", "Flip", function()
      local ML = ns.MapLayers
      if not ML then return end
      ns.MainWindow.Show("Map")
      local was = ML.On("nodes")
      ML.Set("nodes", not was)
      ns.After(2, function() ML.Set("nodes", was) end, "test lab")
    end },
  { "mappath", "A patrol on the map", "A red test patrol with arrows is drawn around where you stand, and it is in the list under the map. Right-click its start pin to delete it.", "Draw", function()
      local ML, G = ns.MapLayers, ns.Game
      local map, x, y = G.Position()
      if not (ML and map and x) then ns.Print("No map position here.") return end
      local function at(dx, dy) return math.max(0.01, math.min(0.99, x + dx)), math.max(0.01, math.min(0.99, y + dy)) end
      local pts = {}
      for _, d in ipairs({ { -0.03, -0.02 }, { 0.03, -0.02 }, { 0.04, 0.02 }, { 0, 0.04 }, { -0.04, 0.02 } }) do
        local px, py = at(d[1], d[2])
        pts[#pts + 1] = px pts[#pts + 1] = py
      end
      ML.AddPath(map, "Test patrol", pts, "patrol", { note = "Made by the test lab" })
      local V = ns.MainWindow.views["Map"]
      if V then V.Show(map, x, y, 3) end
    end },
  { "mapzones", "Continent and zones", "Zoom out shows the continent; a click on a zone opens that zone. Find me brings you back.", "Zoom out", function()
      local V = ns.MainWindow and ns.MainWindow.views["Map"]
      if not V then return end
      V.picked = nil
      ns.MainWindow.Show("Map")
      V.GoOut()
    end },
  { "logbook", "Skill points, boss fights, lost time", "Chat says how many skill point rows and timed bosses Ledger has, and what the running farm session lost so far. Field notes opens on the Skill points list (near the bottom).", "Show", function()
      local LB = ns.Logbook
      if not LB then return end
      local bosses = 0
      for _ in pairs(ns.db.bossTimes or {}) do bosses = bosses + 1 end
      ns.Print("Skill point rows: " .. #LB.SkillRows() .. ". Bosses timed: " .. bosses .. ".")
      local farm = ns.Segments.FarmLive()
      ns.Print(farm and ("This farm session: " .. (LB.LostText(farm.lost or {}) or "under a minute lost so far.")) or "No farm session is running (lost time is counted while one runs).")
      ns.MainWindow.Show("Field notes")
    end },
  { "welcome", "Welcome screen", "The first-time welcome window.", "Show", function() if ns.ShowWelcome then ns.ShowWelcome() end end },
  { "hud", "HUD layouts by situation", "Each press shows the HUD as if farming, in a dungeon, questing or in PvP, then back.", "Next", nextHud },
  { "hudedit", "HUD editor", "Add, move and remove widgets, lock, click-through, combat setting.", "Open", function() if ns.HUD then ns.HUD.OpenEditor() end end },
  { "arrow", "Ledger's arrow", "A small arrow without a box behind it points just east of you, with yards and time to get there under it. You can read it over bright and dark ground; it turns as you turn and clears when you arrive.", "Set", arrow },
  { "arrowroute", "Arrow follows a route", "Open the map's Routes panel, click a route, pick Follow with the arrow: it points to the nearest stop, then the next.", "Open", function() if ns.RoutePanel then ns.RoutePanel.Open() end end },
  { "arrowgame", "The game's map marker (optional)", "The game's own marker just east of you.", "Set", gameArrow },
  { "arrowoff", "Clear the arrows", "Ledger's arrow and the game's marker go away.", "Clear", function() ns.Arrow.Clear() if ns.Game then ns.Game.ClearWaypoint() end end },
  { "rare", "Rare alert", "A popup: Rare nearby, Test rare, with the alert sound.", "Fire", function()
      local map, x, y = ns.Game.Position()
      ns.WorldBook.RareSeen(999999, "Test rare", map, x, y, "testlab-" .. GetTime())
    end },
  { "durability", "Worn gear popup", "A popup: Gear needs repair, with your most worn item's percent.", "Fire", function()
      ns.Toast("Interface\\Icons\\Trade_BlackSmithing", "Gear needs repair", "Your most worn item is at 12%. (test)", "alert") end },
  { "pricealert", "Price alert popup", "A popup: Price alert, with an item link and two prices.", "Fire", function()
      ns.Toast(nil, "Price alert", "Test item is below 5g: now 4g 20s (test)", "alert") end },
  { "mapnote", "Map note", "A note icon where you stand on the world map and minimap; click it for the arrow, Shift-right-click deletes it.", "Add", function()
      ns.MapNotes.Command("Test lab note") end },
  { "collect", "Collect all mail", "Open a mailbox: a Collect all button on the inbox takes money and items, skips cash on delivery.", "Info", function()
      ns.Print("Test lab: open a mailbox and press Collect all at the top of the inbox.") end },
  { "resethud", "Reset timers on the HUD", "Add Reset timers and Durability in the HUD editor: daily and weekly reset count down, gear percent shows.", "Open", function()
      if ns.HUD then ns.HUD.OpenEditor() end end },
  { "unittip", "Mob drops on tooltips", "Mouse over a mob you looted 3+ times: a Drops line with chances.", "Info", function()
      ns.Print("Test lab: mouse over a mob you have looted at least 3 times.") end },
  { "map", "Map pins and routes in the theme", "Pins and route lines on the world map in your theme's colors, with arrows.", "Map", function() if ToggleWorldMap then ToggleWorldMap() end end },
  { "theme", "Theme editor", "Change a color, font, corner and art; save it; share and import it.", "Open", function() ns.Options.Open("appearance") end },
  { "search", "Options search", "Type \"sound\" in the options search, click a result: the row scrolls into view and flashes.", "Open", function() ns.Options.Open("general") end },
  { "profiles", "Profiles", "Save a profile, switch to it, copy it to another character.", "Open", function() ns.Options.Open("data") end },
  { "pins", "Sidebar pins and hidden tabs", "Right-click a sidebar tab to pin it (bookmark), hide one in Options > General.", "Open", function() if ns.MainWindow then ns.MainWindow.Show() end end },
  { "shots", "Screenshots of every tab", "Takes a picture of every tab and options page in your theme (Screenshots folder).", "Take", function() if win then win:Hide() end ns.AutoTest.Shots(false) end },
  { "resize", "Window size", "Drag both windows' corners: more room, no zoom. Try the size slider and Fit to my screen.", nil, nil },
  { "wishadd", "Add to wish list", "Ctrl+Alt-click any item link: it shows on the Wish list tab.", nil, nil },
  { "steps", "Guide steps that tick themselves", "Start a guide with [loot] or [go] steps and watch them tick.", nil, nil },
}

-- New features add their own rows: ns.TestLab.Add(id, name, look, button, fn).
function Lab.Add(id, name, look, button, fn)
  Lab.TESTS[#Lab.TESTS + 1] = { id, name, look, button, fn }
end

-- Rows that take no screenshot after they run (nothing to see, or they
-- take their own pictures).
local NO_SHOT = { shots = true, picture = true, speak = true, arrowoff = true }

local rows = {}
local function paint()
  local m = marks()
  for _, r in ipairs(rows) do
    local v = m[r.id]
    r.pass:SetAlpha(v == "pass" and 1 or 0.45)
    r.fail:SetAlpha(v == "fail" and 1 or 0.45)
    r.state:SetText(v == "pass" and "|cff40d040PASS|r" or v == "fail" and "|cffe04040FAIL|r" or "")
  end
  local done, total = 0, #Lab.TESTS
  for _, t in ipairs(Lab.TESTS) do if m[t[1]] then done = done + 1 end end
  if win then win.count:SetText(done .. " of " .. total .. " marked") end
end

function Lab.Report()
  local m, lines = marks(), {}
  lines[#lines + 1] = "Ledger of Azeroth " .. tostring(ns.VERSION) .. " test lab"
  for _, t in ipairs(Lab.TESTS) do
    local v = m[t[1]]
    lines[#lines + 1] = (v == "pass" and "PASS " or v == "fail" and "FAIL " or "---- ") .. t[2]
  end
  if ns.SelfTest and ns.SelfTest.Run then
    lines[#lines + 1] = ""
    lines[#lines + 1] = (ns.SelfTest.Run())
  end
  return table.concat(lines, "\n")
end

local function build()
  local W, T = UI.W, ns.Theme
  win = CreateFrame("Frame", "LedgerOfAzerothTestLab", UIParent, "BackdropTemplate")
  win:SetSize(WIDTH, HEIGHT)
  win:SetFrameStrata("DIALOG")
  win:SetToplevel(true)
  W.Box(win, nil, "window")
  UI.MakeMovable(win, "labPos")
  UI.RestorePos(win, "labPos", { "CENTER", "CENTER", 0, 0 })
  tinsert(UISpecialFrames, "LedgerOfAzerothTestLab")

  local title = W.Text(win, 20, 1, 1, 1)
  W.Font(title, 20, "")
  title:SetPoint("TOPLEFT", 20, -18)
  T.SetText(title, "Test lab")
  local sub = W.Text(win, 11, 0.7, 0.7, 0.74)
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  sub:SetText("Fire each feature (a screenshot is taken), look, then mark it. Copy the report or /reload to save it.")
  local close = W.Button(win, 30, "X", function() win:Hide() end)
  close:SetPoint("TOPRIGHT", -14, -14)

  local scroll = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 14, -70)
  scroll:SetPoint("BOTTOMRIGHT", -32, 56)
  local child = CreateFrame("Frame", nil, scroll)
  child:SetSize(WIDTH - 46, 10)
  scroll:SetScrollChild(child)

  local y, rowH = 0, 52
  for i, t in ipairs(Lab.TESTS) do
    local r = CreateFrame("Frame", nil, child)
    r.id = t[1]
    r:SetPoint("TOPLEFT", 0, -y)
    r:SetSize(WIDTH - 46, rowH - 4)
    W.Box(r, nil, "box")
    local name = W.Text(r, 13, 0.95, 0.95, 0.95)
    name:SetPoint("TOPLEFT", 10, -7)
    name:SetText(i .. ". " .. t[2])
    r.state = W.Text(r, 11, 1, 1, 1)
    r.state:SetPoint("LEFT", name, "RIGHT", 8, 0)
    local hint = W.Text(r, 10, 0.68, 0.68, 0.72)
    hint:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
    hint:SetPoint("RIGHT", r, "RIGHT", -200, 0)
    hint:SetWordWrap(true)
    hint:SetJustifyH("LEFT")
    hint:SetText(t[3])
    r.fail = W.Button(r, 46, "Fail", function() marks()[t[1]] = (marks()[t[1]] == "fail") and nil or "fail" paint() end)
    r.fail:SetPoint("RIGHT", -8, 0)
    r.pass = W.Button(r, 46, "Pass", function() marks()[t[1]] = (marks()[t[1]] == "pass") and nil or "pass" paint() end)
    r.pass:SetPoint("RIGHT", r.fail, "LEFT", -4, 0)
    if t[5] then
      local run = W.Button(r, 70, t[4] or "Run", function()
        local ok, err = pcall(t[5])
        if not ok then ns.Print("Test lab: " .. tostring(err)) end
        -- A picture of what it showed, for the developer.
        if Screenshot and not NO_SHOT[t[1]] then ns.After(0.9, function() pcall(Screenshot) end) end
      end, true)
      run:SetPoint("RIGHT", r.pass, "LEFT", -8, 0)
    end
    rows[#rows + 1] = r
    y = y + rowH
  end
  child:SetHeight(y)

  local report = W.Button(win, 130, "Copy report", function()
    ns.Debug.ShowText("Ledger test lab report", "Press Ctrl+C to copy it, then paste it to the developer.", Lab.Report())
  end, true)
  report:SetPoint("BOTTOMRIGHT", -20, 14)
  local auto = W.Button(win, 150, "Layout check (all)", function() win:Hide() ns.AutoTest.Run(true) end)
  auto:SetPoint("BOTTOMLEFT", 20, 14)
  local simb = W.Button(win, 100, "Simulator", function() ns.Sim.Show() end)
  simb:SetPoint("LEFT", auto, "RIGHT", 6, 0)
  local clear = W.Button(win, 110, "Clear marks", function() ns.db.testLab = nil paint() end)
  clear:SetPoint("RIGHT", report, "LEFT", -8, 0)
  win.count = W.Text(win, 11, 0.7, 0.7, 0.74)
  win.count:SetPoint("TOPRIGHT", -56, -24)
  win:SetScript("OnShow", paint)
  win:Hide()
end

function Lab.Toggle()
  if not win then build() end
  win:SetShown(not win:IsShown())
  paint()
end
