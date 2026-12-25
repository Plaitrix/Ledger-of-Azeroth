-- Ledger's own arrow (UI/Arrow.lua): the math, set/clear, arriving, guide
-- steps and following a route. Run: lua5.1 t_arrow.lua <addon root>
local root = arg[1] or ".."
local PI = math.pi
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function check(ok, msg) if not ok then print("FAIL " .. msg) os.exit(1) end end

-- Frames
local F = {}
F.__index = function(t, k) return rawget(F, k) or function() end end
function F:Show() self.shown = true end
function F:Hide() self.shown = false end
function F:SetText(t) self.text = t end
function F:SetScript(n, f) self[n] = f end
function F:CreateTexture() return setmetatable({}, F) end
function F:CreateFontString() return setmetatable({}, F) end
function F:SetShown(on) self.shown = on end
function F:GetStringWidth() return #(rawget(self, "text") or "") * 6 end
function F:SetHitRectInsets(l) self.inset = l end
function F:SetRotation(r) self.rot = r end
function CreateFrame(_, name)
  local f = setmetatable({}, F)
  if name then _G[name] = f end
  return f
end
UIParent = CreateFrame() GameTooltip = CreateFrame()
local now = 100
function GetTime() return now end
local facing = 0
function GetPlayerFacing() return facing end
C_Timer = { After = function() end }

-- A flat world: zone 1 is 1000 x 1000 yards, world x = -1000 * mapx (west),
-- world y = -1000 * mapy (north), like HereBeDragons.
local player = { x = 0.5, y = 0.5 }
local hbd = {}
function hbd:GetPlayerWorldPosition() return -1000 * player.x, -1000 * player.y, 0 end
function hbd:GetPlayerZonePosition() return player.x, player.y, 1 end
function hbd:GetWorldCoordinatesFromZone(x, y, map) if map ~= 1 then return -5, -5, 9 end return -1000 * x, -1000 * y, 0 end
function hbd:GetWorldVector(_, ox, oy, dx, dy)
  local ddx, ddy = dx - ox, dy - oy
  local angle = math.atan2(-ddx, ddy)
  if angle > 0 then angle = 2 * PI - angle else angle = -angle end
  return angle, math.sqrt(ddx * ddx + ddy * ddy)
end
function LibStub() return hbd end

local printed = {}
local listen = {}
local ns = { db = { settings = {} }, char = {}, IsSecret = function() return false end }
function ns.Print(s) printed[#printed + 1] = s end
function ns:Listen(m, f) listen[m] = f end
ns.Sound = { Play = function() end }
function ns.After(s, f) return C_Timer.After(s, f) end
ns.Game = { Facing = function() return facing end, MapName = function() return "Zone" end, SetWaypoint = function() return true end, ClearWaypoint = function() end }
ns.UI = { Panel = function() error("the arrow has no box") end, MakeMovable = function() end, RestorePos = function() end,
  W = { ACCENT = { 0.56, 0.15, 0.1 }, Font = function(fs, _, _, _, face) fs.face = face return fs end, Text = function() return CreateFrame() end } }
ns.Routes = { MapName = function() return "Zone" end, List = function() return ns.routes or {} end }

assert(loadfile(root .. "/UI/Arrow.lua"))("LedgerOfAzeroth", ns)
local A = ns.Arrow

-- Math
check(near(A.Rotation(0, 0), PI / 2), "ahead points up")
check(near(A.Rotation(PI / 2, 0), PI), "target west, facing north: points left")
check(near(A.Rotation(PI / 2, PI / 2), PI / 2), "facing the target: up")
check(near(A.OffBy(0), 0) and near(A.OffBy(PI), 1) and near(A.OffBy(3 * PI / 2), 0.5), "off by")
check(A.Eta(100, 0.1) == nil, "no eta when standing")
check(A.Eta(70, 7) == "10s" and A.Eta(700, 7) == "1m 40s", "eta text")
check(near(A.Smooth(0, 100, 93, 1), 7 * 0.15), "smooth")
check(A.Smooth(5, 100, 900, 1) == 5, "teleports ignored")

-- West of you: angle pi/2 (counterclockwise from north), 100 yards.
A.Set(1, 0.4, 0.5, "West")
local angle, dist = A.Vector()
check(near(angle, PI / 2) and near(dist, 100), "vector west " .. tostring(angle) .. " " .. tostring(dist))
-- North (smaller map y).
A.Set(1, 0.5, 0.4, "North")
angle = A.Vector()
check(near(angle, 0) or near(angle, 2 * PI), "vector north")
-- East.
A.Set(1, 0.6, 0.5, "East")
angle = A.Vector()
check(near(angle, 3 * PI / 2), "vector east")
check(ns.char.arrow and ns.char.arrow.title == "East", "manual arrow saved for reload")
-- What you see: the arrow turned to the target, its dark edge turned along,
-- text under it, and no mouse area beside short text.
local fr = LedgerOfAzerothArrow
fr.OnUpdate(fr, 1)
check(fr.arrow.shown and near(fr.arrow.rot, (3 * PI / 2 + PI / 2) % (2 * PI)), "arrow drawn and turned")
for _, e in ipairs(fr.edges) do check(e.shown and e.rot == fr.arrow.rot, "edge turns along") end
check(fr.title.text == "East" and fr.dist.text == "100 yd", "text " .. tostring(fr.dist.text))
check(fr.inset > 40, "mouse area hugs the text")
-- A dark ink accent gets bright enough for the game world, a bright one stays.
for _, c in ipairs({ { 0.56, 0.15, 0.1 }, { 0.16, 0.42, 0.85 }, { 0.27, 1, 0.16 }, { 0, 0, 0 } }) do
  local cr, cg, cb = A.WorldColor(c[1], c[2], c[3])
  check(0.3 * cr + 0.59 * cg + 0.11 * cb >= 0.499 and math.max(cr, cg, cb) <= 1.001, "world color")
end
check(select(2, A.WorldColor(0.27, 1, 0.16)) == 1, "a bright accent stays")
-- The font: bold by default, your pick, or the theme's.
check(fr.title.face == "exo" and fr.dist.face == "exo", "bold by default")
ns.db.settings.arrowFont = "inter" A.SetFont()
check(fr.dist.face == "inter", "picked font")
ns.db.settings.arrowFont = "theme" A.SetFont()
check(rawget(fr.dist, "face") == nil, "the theme's font")
ns.db.settings.arrowFont = nil A.SetFont()
-- Other zone.
A.Set(2, 0.5, 0.5, "Far")
local _, d, why = A.Vector()
check(d == nil and why == "elsewhere", "other continent")
fr.OnUpdate(fr, 1)
check(not fr.arrow.shown and not fr.edges[1].shown and fr.dist.text == "In Zone", "no arrow for another continent")
A.Clear()
check(A.Target() == nil and ns.char.arrow == nil, "clear")

-- Arriving clears it with a message.
A.Set(1, 0.502, 0.5, "Close")
local _, d2 = A.Vector()
check(d2 < 8, "close")
A.Arrived()
check(A.Target() == nil and printed[#printed]:find("Arrived"), "arrived")

-- Clear(source) only clears that kind.
A.Set(1, 0.4, 0.4, "Mine")
A.Clear("guide")
check(A.Target() ~= nil, "guide clear keeps a manual arrow")

-- Guide steps.
local step = { kind = "go", x = 30, y = 40, text = "Go to 30, 40" }
ns.GuideSteps = { Current = function() return { map = 1 }, {}, 2, step end }
listen.GUIDES()
local t = A.Target()
check(t and t.source == "guide" and near(t.x, 0.3) and t.title:find("Step 2"), "guide go step sets the arrow")
step = { kind = "kill", name = "X" }
listen.GUIDES()
check(A.Target() == nil, "non-go step clears the guide arrow")
ns.db.settings.arrowGuides = false
step = { kind = "go", x = 30, y = 40 }
listen.GUIDES()
check(A.Target() == nil, "guide arrow off")
ns.db.settings.arrowGuides = nil

-- Following a route: starts at the nearest stop, moves on, loops.
local r = { map = 1, name = "Loop", loop = true, pts = { 0.1, 0.1, 0.52, 0.5, 0.9, 0.9 } }
A.FollowRoute(r)
check(A.Target().x == 0.52, "starts at nearest stop")
A.Arrived()
check(A.Target().x == 0.9, "next stop")
A.Arrived()
check(A.Target().x == 0.1, "loops")
r.loop = false
A.FollowRoute(r, 3)
A.Arrived()
check(A.Target() == nil and printed[#printed]:find("Route done"), "one-way route ends")

-- Command
A.Command("45.5 60 Herb spot")
t = A.Target()
check(t and near(t.x, 0.455) and t.title == "Herb spot", "command sets")
ns.routes = { r }
A.Command("route loop")
check(A.Target().source == "route", "command follows a route")
A.Command("clear")
check(A.Target() == nil, "command clears")
A.Command("game")
check(ns.db.settings.arrowGame == true, "game marker toggle")

ns.Sim = { Add = function(_, _, _, fn) SIMFN = fn end }
listen.READY()
local okS, why = SIMFN()
check(okS, "sim scenario: " .. tostring(why))
print("ARROW OK")
