local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame

-- Ledger's own arrow: a small arrow in the theme's color that points to a
-- spot on the map, with the distance and the time to get there under it. No
-- box behind it: a dark edge keeps it readable over the game world. It does not use the game's
-- waypoint (that is only an option, settings.arrowGame). Guide "go" steps
-- and followed routes drive it; /loa arrow x y sets one by hand.
--
-- Positions come from HereBeDragons (world yards). Its angle is counted
-- counterclockwise from north, the same way as GetPlayerFacing, so the
-- arrow turns by (angle - facing). Where the game gives no position (most
-- instances) the frame says so; where it gives no facing, only the distance
-- shows.

local A = {}
ns.Arrow = A

local UI = ns.UI
local W = UI.W
local ART = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\route_arrow"
local PI2 = math.pi * 2
local ARRIVE = 8          -- yards: close enough by default
local STEP = 0.05         -- seconds between frame updates
local WIDTH = 170         -- widest the text may get
A.FONT = "exo"            -- Exo 2 Bold
local SIZE = 28           -- the arrow itself

local function S() return ns.db and ns.db.settings or {} end
local function HBD() return LibStub and LibStub("HereBeDragons-2.0", true) end

local target   -- { map, x, y, title, radius, onArrive, source }
local frame
local speed, lastD, lastT = 0, nil, nil

---------------------------------------------------------------------------
-- Math (no game calls, tested in tests/t_arrow.lua)
---------------------------------------------------------------------------

-- Texture rotation for an arrow art that points right (east) at 0:
-- straight ahead is up on screen.
function A.Rotation(angle, facing)
  local rel = (angle - facing) % PI2
  return (rel + math.pi / 2) % PI2, rel
end

-- How far the target is off to the side, 0 = dead ahead, 1 = behind.
function A.OffBy(rel)
  local d = rel > math.pi and PI2 - rel or rel
  return d / math.pi
end

-- Speed toward the target, smoothed. Returns the new speed.
function A.Smooth(old, dist0, dist1, dt)
  if not (dist0 and dist1 and dt and dt > 0) then return old or 0 end
  local now = (dist0 - dist1) / dt
  if now < -60 or now > 60 then return old or 0 end   -- a teleport, a taxi jump
  return (old or 0) * 0.85 + now * 0.15
end

-- "3m 20s" or nil when you are not getting closer.
function A.Eta(dist, spd)
  if not (dist and spd) or spd < 0.6 then return nil end
  local s = math.floor(dist / spd + 0.5)
  if s > 5940 then return nil end
  if s >= 60 then return string.format("%dm %02ds", math.floor(s / 60), s % 60) end
  return s .. "s"
end

-- The theme's accent, bright enough to see over the game world (the paper
-- themes use dark ink colors).
function A.WorldColor(r, g, b)
  local top = math.max(r, g, b)
  if top <= 0 then return 1, 1, 1 end
  if top < 1 then r, g, b = r / top, g / top, b / top end
  local lum = 0.3 * r + 0.59 * g + 0.11 * b
  if lum < 0.5 then
    local k = (0.5 - lum) / (1 - lum)
    r, g, b = r + (1 - r) * k, g + (1 - g) * k, b + (1 - b) * k
  end
  return r, g, b
end

---------------------------------------------------------------------------
-- Where you are and where the target is
---------------------------------------------------------------------------

-- angle, distance (yards), or nil plus a reason.
function A.Vector()
  if not target then return nil, nil, "none" end
  local hbd = HBD()
  if not hbd then return nil, nil, "nolib" end
  local okP, px, py, pinst = pcall(hbd.GetPlayerWorldPosition, hbd)
  if not okP or not px or ns.IsSecret(px) then return nil, nil, "noposition" end
  local okT, tx, ty, tinst = pcall(hbd.GetWorldCoordinatesFromZone, hbd, target.x, target.y, target.map)
  if not okT or not tx then return nil, nil, "nomap" end
  if pinst ~= tinst then return nil, nil, "elsewhere" end
  local angle, dist = hbd:GetWorldVector(pinst, px, py, tx, ty)
  return angle, dist
end

local function facing() return ns.Game and ns.Game.Facing() end

local function mapName(map)
  local name = ns.Game and ns.Game.MapName(map)
  return name or ("map " .. tostring(map))
end

---------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------

local function paint()
  if not frame then return end
  local T = ns.Theme
  local c = T and T.C and T.C("accent") or W.ACCENT
  frame.arrowR, frame.arrowG, frame.arrowB = A.WorldColor(c[1], c[2], c[3])
end

local function showArrow(on)
  frame.arrow:SetShown(on)
  for _, e in ipairs(frame.edges) do e:SetShown(on) end
end

-- Only the arrow and its text take the mouse, not the empty space beside them.
local function fit()
  local w = SIZE
  for _, fs in ipairs({ frame.title, frame.dist }) do
    local n = fs:GetStringWidth()
    if type(n) == "number" and not ns.IsSecret(n) and n > w then w = n end
  end
  local side = math.max(0, math.floor((WIDTH - w) / 2) - 2)
  if side ~= frame.side then
    frame.side = side
    frame:SetHitRectInsets(side, side, 0, 0)
  end
end

local function update()
  if not (frame and target) then return end
  local angle, dist, why = A.Vector()
  local now = GetTime()
  if not dist then
    showArrow(false)
    local msg = why == "elsewhere" and ("In " .. mapName(target.map))
      or why == "noposition" and "No map position here"
      or why == "nolib" and "Map library missing" or "Unknown map"
    frame.dist:SetText(msg)
    fit()
    lastD, speed = nil, 0
    return
  end
  if lastD and lastT then speed = A.Smooth(speed, lastD, dist, now - lastT) end
  lastD, lastT = dist, now
  local eta = A.Eta(dist, speed)
  frame.dist:SetText(string.format("%d yd", math.floor(dist + 0.5)) .. (eta and ("  ·  " .. eta) or ""))
  fit()
  local f = facing()
  if f then
    local rot, rel = A.Rotation(angle, f)
    pcall(frame.arrow.SetRotation, frame.arrow, rot)
    for _, e in ipairs(frame.edges) do pcall(e.SetRotation, e, rot) end
    -- Accent when you face it, warmer and dimmer the more it is off to the side.
    local off = A.OffBy(rel)
    local r, g, b = frame.arrowR or 1, frame.arrowG or 0.8, frame.arrowB or 0.3
    frame.arrow:SetVertexColor(r, g, b, 1 - off * 0.35)
    showArrow(true)
  else
    showArrow(false)
  end
  if dist <= (target.radius or ARRIVE) then A.Arrived() end
end

-- Text over the game world: always light with a dark outline, whatever the
-- theme's page color is, and in a bold font unless you pick another one
-- (Options > Map Pins > Arrow).
local function worldText(r, g, b)
  local fs = frame:CreateFontString(nil, "OVERLAY")
  fs:SetTextColor(r, g, b)
  fs:SetJustifyH("CENTER")
  fs:SetWordWrap(false)
  fs:SetWidth(WIDTH)
  return fs
end

-- settings.arrowFont: a font key, "theme" for the theme's own, nil for bold.
function A.SetFont()
  if not frame then return end
  local face = S().arrowFont or A.FONT
  if face == "theme" then face = nil end
  for _, fs in ipairs({ frame.title, frame.dist }) do W.Font(fs, 12, "OUTLINE", nil, face) end
  fit()
end

function A.FontList()
  local out = { { "theme", "Same as the theme" } }
  for _, f in ipairs(ns.Theme.FontList()) do out[#out + 1] = f end
  return out
end

local function build()
  frame = CreateFrame("Button", "LedgerOfAzerothArrow", UIParent)
  frame:SetSize(WIDTH, 58)
  frame:SetFrameStrata("MEDIUM")
  UI.MakeMovable(frame, "arrowPos")
  UI.RestorePos(frame, "arrowPos", { "TOP", "TOP", 0, -170 })
  frame:RegisterForClicks("RightButtonUp")
  -- The dark edge: the same arrow in black, a pixel out to each side.
  frame.edges = {}
  for i, o in ipairs({ { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }) do
    local e = frame:CreateTexture(nil, "BORDER")
    e:SetTexture(ART)
    e:SetSize(SIZE, SIZE)
    e:SetPoint("TOP", o[1], o[2])
    e:SetVertexColor(0, 0, 0, 0.7)
    frame.edges[i] = e
  end
  frame.arrow = frame:CreateTexture(nil, "ARTWORK")
  frame.arrow:SetTexture(ART)
  frame.arrow:SetSize(SIZE, SIZE)
  frame.arrow:SetPoint("TOP", 0, 0)
  frame.title = worldText(1, 1, 1)
  frame.title:SetPoint("TOP", 0, -SIZE - 1)
  frame.dist = worldText(0.85, 0.85, 0.85)
  frame.dist:SetPoint("TOP", frame.title, "BOTTOM", 0, -1)
  A.SetFont()
  frame:SetScript("OnClick", function() A.Clear() end)
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Ledger arrow", 1, 0.82, 0)
    if target then
      GameTooltip:AddLine(target.title or "", 1, 1, 1, true)
      GameTooltip:AddLine(string.format("%s  %.1f, %.1f", mapName(target.map), target.x * 100, target.y * 100), 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine("Drag to move. Right-click to clear.", 0.5, 0.5, 0.5)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local acc = 0
  frame:SetScript("OnUpdate", function(_, el)
    acc = acc + el
    if acc < STEP then return end
    acc = 0
    local ok, err = pcall(update)
    if not ok then frame:SetScript("OnUpdate", nil) ns.LogError(err, "Arrow") end
  end)
  paint()
  if ns.Theme and ns.Theme.OnChange then ns.Theme.OnChange(paint) end
  frame:Hide()
end

---------------------------------------------------------------------------
-- Set, clear, arrive
---------------------------------------------------------------------------

-- x, y are 0..1 on uiMapID map. opts: radius (yards), onArrive(target),
-- source ("manual", "guide", "route").
function A.Set(map, x, y, title, opts)
  if not (map and x and y) then return false end
  opts = opts or {}
  local t = target
  if t and t.map == map and t.x == x and t.y == y and t.source == (opts.source or "manual") then
    -- The same spot again (a guide refresh): keep the measured speed.
    t.title, t.radius, t.onArrive = title or t.title, opts.radius, opts.onArrive
    if frame then frame.title:SetText(t.title) frame:Show() end
    return true
  end
  target = { map = map, x = x, y = y, title = title or "Waypoint", radius = opts.radius,
             onArrive = opts.onArrive, source = opts.source or "manual" }
  lastD, lastT, speed = nil, nil, 0
  if ns.char then
    ns.char.arrow = target.source == "manual" and { map = map, x = x, y = y, title = target.title } or nil
  end
  if S().arrowGame and ns.Game and not ns.simulating then ns.Game.SetWaypoint(map, x, y) end
  if not frame then build() end
  frame.title:SetText(target.title)
  frame:Show()
  return true
end

function A.Clear(source)
  if source and target and target.source ~= source then return end
  local had = target
  target = nil
  if ns.char then ns.char.arrow = nil end
  if frame then frame:Hide() end
  if had and S().arrowGame and ns.Game then ns.Game.ClearWaypoint() end
end

function A.Target() return target end

function A.Arrived()
  local t = target
  if not t then return end
  if t.onArrive then
    t.onArrive(t)
    -- onArrive may have set the next target; if not, the arrow goes.
    if target == t then A.Clear() end
    return
  end
  A.Clear()
  if ns.Sound then ns.Sound.Play("alert") end
  ns.Print("Arrived: " .. (t.title or "waypoint") .. ".")
end

-- Here, in 0..1 on your map (for "/loa arrow" and the test lab).
function A.Here()
  local hbd = HBD()
  if not hbd then return nil end
  local x, y, map = hbd:GetPlayerZonePosition()
  return x, y, map
end

---------------------------------------------------------------------------
-- Guide "go" steps
---------------------------------------------------------------------------

function A.SyncGuide()
  if S().arrowGuides == false then A.Clear("guide") return end
  local GS = ns.GuideSteps
  local g, _, i, p
  if GS then g, _, i, p = GS.Current() end
  if i and p and p.kind == "go" then
    local _, _, here = A.Here()
    local map = g.map or here
    if map then
      A.Set(map, p.x / 100, p.y / 100, "Step " .. i .. ": " .. (p.text or "go"), { source = "guide", radius = 0 })
      return
    end
  end
  A.Clear("guide")
end

---------------------------------------------------------------------------
-- Following a route point by point
---------------------------------------------------------------------------

local function routePoint(r, i)
  return r.pts[i * 2 - 1], r.pts[i * 2]
end

-- The route point nearest to you (index), for where to start.
function A.Nearest(r, x, y)
  local best, bestD
  for i = 1, math.floor(#r.pts / 2) do
    local px, py = routePoint(r, i)
    local d = (px - x) ^ 2 + (py - y) ^ 2
    if not bestD or d < bestD then best, bestD = i, d end
  end
  return best
end

function A.FollowRoute(r, start)
  local n = r and math.floor(#r.pts / 2) or 0
  if n == 0 then return false end
  local i = start
  if not i then
    local x, y, map = A.Here()
    i = (x and map == r.map) and A.Nearest(r, x, y) or 1
  end
  local function go(k)
    local px, py = routePoint(r, k)
    A.Set(r.map, px, py, r.name .. "  (" .. k .. "/" .. n .. ")", { source = "route", radius = 15, onArrive = function()
      local nxt = k + 1
      if nxt > n then
        if not r.loop then ns.Print("Route done: " .. r.name .. ".") return end
        nxt = 1
      end
      go(nxt)
    end })
  end
  go(i)
  return true
end

---------------------------------------------------------------------------
-- Command and startup
---------------------------------------------------------------------------

-- /loa arrow [x y [title] | route <name> | clear | game]
function A.Command(arg)
  arg = arg or ""
  local low = arg:lower()
  if low == "clear" or low == "off" then A.Clear() return end
  if low == "game" then
    S().arrowGame = not S().arrowGame or nil
    ns.Print("The game's map marker " .. (S().arrowGame and "is set as well." or "is no longer set."))
    return
  end
  local rname = arg:match("^[Rr]oute%s+(.+)$")
  if rname and ns.Routes then
    local _, _, map = A.Here()
    for _, r in ipairs(ns.Routes.List(map)) do
      if r.name:lower() == rname:lower() then A.FollowRoute(r) return end
    end
    ns.Print("No route called \"" .. rname .. "\" on this map.")
    return
  end
  local x, y, title = arg:match("^([%d%.]+)[,%s]+([%d%.]+)%s*(.*)$")
  x, y = tonumber(x), tonumber(y)
  if x and y and x <= 100 and y <= 100 then
    local _, _, map = A.Here()
    if not map then ns.Print("No map position here.") return end
    A.Set(map, x / 100, y / 100, title ~= "" and title or string.format("%.1f, %.1f", x, y))
    return
  end
  ns.Print("/loa arrow 45.2 60.8 [name]  -  point to a spot on this map")
  ns.Print("/loa arrow route <name>  -  follow a route point by point")
  ns.Print("/loa arrow clear  -  remove the arrow;  /loa arrow game  -  also set the game's map marker")
end

-- Simulator scenario (see CONTRIBUTING.md): a route is followed stop by stop
-- and loops; the arrow you had before comes back afterwards.
local function simRoute()
  local before = target
  local r = { map = 1429, name = "Sim loop", loop = true, pts = { 0.1, 0.1, 0.5, 0.5, 0.9, 0.9 } }
  A.FollowRoute(r, 2)
  local ok, msg = true, nil
  if not (target and target.x == 0.5) then ok, msg = false, "did not start at stop 2" end
  if ok then A.Arrived() if not (target and target.x == 0.9) then ok, msg = false, "did not move to stop 3" end end
  if ok then A.Arrived() if not (target and target.x == 0.1) then ok, msg = false, "did not loop to stop 1" end end
  A.Clear()
  if before then A.Set(before.map, before.x, before.y, before.title, before) end
  return ok, msg
end

ns:Listen("GUIDES", function() A.SyncGuide() end)
ns:Listen("READY", function()
  if ns.Sim and not A.simAdded then
    A.simAdded = true
    ns.Sim.Add("arrow", "Ledger's arrow follows a route stop by stop", {}, simRoute)
  end
  ns.After(3, function()
    local saved = ns.char and ns.char.arrow
    if saved and saved.map then A.Set(saved.map, saved.x, saved.y, saved.title) end
    A.SyncGuide()
  end)
end)
