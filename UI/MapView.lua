-- Map tab: Ledger's own map (UI/MapCanvas.lua) with a switch per layer
-- (Modules/MapLayers.lua), a zone picker, the day of the walked trail, and
-- tools to draw a path by hand or record one by walking it.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow
local ML = ns.MapLayers

-- V is also the view ("self" in Build and Render): its widgets and its
-- state share one table, so a state field never takes a widget's name.
local V = {}
MW.views["Map"] = V
local GAP, SIDE = 10, 204

local function S() return ns.db.settings end
local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end

-- The map the tab shows: the one picked, else where you are.
function V.MapID()
  return V.picked or ns.Game.MapID() or S().mapLast
end
function V.Show(map, x, y, zoom)
  V.picked = map
  V.pending = (x and y) and { x, y, zoom or 3 } or nil
  MW.Show("Map")
end

-- A day's walk on a map (from Field notes).
function V.ShowDay(day, map)
  V.walkDay = (day ~= ns.DayKey()) and day or nil
  if not ML.On("trail") then ML.Set("trail", true) end
  V.Show(map)
end

---------------------------------------------------------------------------
-- Drawing a path by hand
---------------------------------------------------------------------------
local draw -- { map, pts = {x,y,...}, name, kind }
function V.Drawing() return draw end
function V.DrawStart(kind)
  draw = { map = V.MapID(), pts = {}, name = "", kind = kind or "path" }
  MW.Refresh()
end
function V.DrawPoint(x, y)
  if not draw then return end
  draw.pts[#draw.pts + 1] = x
  draw.pts[#draw.pts + 1] = y
end
function V.DrawUndo()
  if not draw then return end
  draw.pts[#draw.pts] = nil
  draw.pts[#draw.pts] = nil
end
function V.DrawSave()
  if not draw then return nil end
  local d = draw
  local p, why = ML.AddPath(d.map, d.name, d.pts, d.kind, { src = "draw" })
  if not p then ns.Print(why) return nil end
  draw = nil
  ns.Print("Path saved: " .. p.name .. ".")
  MW.Refresh()
  return p
end
function V.DrawCancel() draw = nil MW.Refresh() end

---------------------------------------------------------------------------
-- Clicks on the map
---------------------------------------------------------------------------
local function goOut()
  local info = ns.Game.MapInfo(V.MapID())
  if info and info.parentMapID and info.parentMapID > 0 and ns.Game.MapInfo(info.parentMapID) then
    V.picked = info.parentMapID
    MW.Refresh()
    return true
  end
  return false
end
V.GoOut = goOut

local function onClick(x, y, button)
  local map = V.MapID()
  if draw and draw.map == map then
    if button == "RightButton" then V.DrawUndo() else V.DrawPoint(x, y) end
    MW.Refresh()
    return
  end
  local info = ns.Game.MapInfo(map)
  if button == "LeftButton" then
    -- On a continent or the world, a click goes into the zone under it.
    if info and (info.mapType or 3) < 3 then
      local at = ns.Game.MapAt(map, x, y)
      if at and at.mapID and at.mapID ~= map then V.picked = at.mapID MW.Refresh() end
    end
    return
  end
  local items = {
    { title = string.format("%s  %.1f, %.1f", info and info.name or "Map", x * 100, y * 100) },
    { text = "Point Ledger's arrow here", fn = function() ns.Arrow.Set(map, x, y, string.format("%.1f, %.1f", x * 100, y * 100)) end },
    { text = "Put a note here", fn = function() ns.MapNotes.Add(map, x, y, "Note") MW.Refresh() end },
    { text = "Start a path here", fn = function() V.DrawStart("path") V.DrawPoint(x, y) MW.Refresh() end },
    { sep = true },
    { text = "Zoom out to the map above", fn = goOut, disabled = not (info and info.parentMapID and info.parentMapID > 0) },
  }
  ns.Menu.Open(V.canvas, items)
end

-- What you can do with a saved path or patrol.
function V.PathMenu(map, p)
  return {
    { title = p.name },
    { text = "Point Ledger's arrow at its start", fn = function() ns.Arrow.Set(map, p.pts[1], p.pts[2], p.name) end },
    { text = "Follow it with Ledger's arrow", fn = function() ns.Arrow.FollowRoute(ML.AsRoute(map, p)) end },
    { text = p.kind == "patrol" and "Mark it as a path" or "Mark it as a patrol", fn = function() p.kind = (p.kind == "patrol") and "path" or "patrol" MW.Refresh() end },
    { text = "Make it a farming route", fn = function()
      local pts = {}
      for i, v in ipairs(p.pts) do pts[i] = v end
      local r = ns.Routes.New(map, p.name, pts)
      r.loop = false
      ns:Fire("ROUTES")
      MW.Refresh()
    end },
    { sep = true },
    { text = "Delete this path", fn = function() ML.RemovePath(map, p) MW.Refresh() end },
  }
end

-- A right-click on a pin: what you can do with the thing behind it.
local function onPin(pin, button)
  if button ~= "RightButton" then return false end
  local map = V.MapID()
  local items
  if pin.layer == "paths" and pin.key then
    items = V.PathMenu(map, pin.key)
  else
    items = { { title = pin.title or "?" } }
    items[#items + 1] = { text = "Point Ledger's arrow here", fn = function() ns.Arrow.Set(map, pin.x, pin.y, pin.title) end }
    if pin.layer == "notes" and pin.key then
      items[#items + 1] = { text = "Delete this note", fn = function() ns.MapNotes.Remove(map, pin.key) MW.Refresh() end }
    end
  end
  ns.Menu.Open(V.canvas, items)
  return true
end

---------------------------------------------------------------------------
-- Build and draw
---------------------------------------------------------------------------
local function zoneOptions()
  local here = ns.Game.MapID()
  local opts = { { 0, "Where I am" .. (here and (": " .. (ns.Game.MapName(here) or "?")) or "") } }
  local seen = { [0] = true }
  local cur = V.picked
  if cur and not seen[cur] then seen[cur] = true opts[#opts + 1] = { cur, ns.Game.MapName(cur) or ("Map " .. cur) } end
  for i, m in ipairs(ML.Maps()) do
    if i > 24 then break end
    if not seen[m.map] then seen[m.map] = true opts[#opts + 1] = { m.map, m.name } end
  end
  return opts
end

local function dayOptions()
  local opts = { { "today", "Today's walk" } }
  for i, d in ipairs(ns.Archive and ns.Archive.Days(S().viewChar) or {}) do
    if i > 14 then break end
    if d.day ~= ns.DayKey() then opts[#opts + 1] = { d.day, C.DayText(d.day) } end
  end
  local have = not V.walkDay
  for _, o in ipairs(opts) do if o[1] == V.walkDay then have = true end end
  if not have then opts[#opts + 1] = { V.walkDay, C.DayText(V.walkDay) } end
  return opts
end

function V:Build(f)
  self.f = f
  self.caption = C.Label(f)
  local c = ns.MapCanvas.New(f)
  self.canvas, V.canvas = c, c
  c.onClick = onClick
  c.onPin = onPin
  c.pinHint = "Right-click: more"

  local side = CreateFrame("Frame", nil, f)
  self.side = side
  self.zone = W.Dropdown(side, SIDE, zoneOptions(), function() return V.picked or 0 end, function(v)
    V.picked = (v ~= 0) and v or nil
    MW.Refresh()
  end)
  self.zone.sig, self.hereB = false, W.Button(side, 98, "Find me", function()
    V.picked = nil
    local map = ns.Game.MapID()
    local x, y = map and ns.Game.PositionOn(map)
    V.pending = x and { x, y, 3 } or nil
    MW.Refresh()
  end)
  self.hereB:SetHeight(24)
  self.outB = W.Button(side, 98, "Zoom out", function() goOut() end)
  self.outB:SetHeight(24)
  self.dayLabel = C.Label(side)
  self.day = W.Dropdown(side, SIDE, dayOptions(), function() return V.walkDay or "today" end, function(v)
    V.walkDay = (v ~= "today") and v or nil
    MW.Refresh()
  end)
  self.day.sig = false
  self.layerLabel = C.Label(side)
  self.rows = {}
  for i, def in ipairs(ML.List()) do
    local r = CreateFrame("Frame", nil, side)
    r:SetSize(SIDE, 22)
    r.def = def
    r.toggle = W.Toggle(r, function() return ML.On(def.id) end, function(v) ML.Set(def.id, v) MW.Refresh() end)
    r.toggle:SetPoint("LEFT", 0, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(14, 14)
    r.icon:SetPoint("LEFT", r.toggle, "RIGHT", 8, 0)
    C.SetIcon(r.icon, def.icon or "other", C.LABEL)
    r.name = W.Text(r, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3])
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetText(def.name)
    r.count = W.Text(r, 11, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT")
    r.count:SetPoint("RIGHT", r, "RIGHT", 0, 0)
    r.count:SetWidth(30)
    r.name:SetPoint("RIGHT", r.count, "LEFT", -4, 0)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r:EnableMouse(true)
    r:SetScript("OnEnter", function(self2)
      GameTooltip:SetOwner(self2, "ANCHOR_LEFT")
      GameTooltip:AddLine(def.name, 1, 0.82, 0)
      if def.tip then GameTooltip:AddLine(def.tip, 1, 1, 1, true) end
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.rows[i] = r
  end

  -- Paths: draw one on the map, or walk it.
  self.pathLabel = C.Label(side)
  self.pathNote = C.Para(side, 11, C.DIM)
  self.drawB = W.Button(side, 98, "Draw a path", function() V.DrawStart("path") end)
  self.drawB:SetHeight(24)
  self.walkB = W.Button(side, 98, "Walk a path", function()
    if ML.Recording() then
      local p, why = ML.RecordStop()
      ns.Print(p and ("Path saved: " .. p.name .. " (" .. (#p.pts / 2) .. " points).") or why)
    else
      local r, why = ML.RecordStart("", "path")
      ns.Print(r and "Recording your walk. Press Stop and save when you are done." or why)
    end
    MW.Refresh()
  end)
  self.walkB:SetHeight(24)
  self.nameBox = W.EditBox(side, SIDE, function() return draw and draw.name or "" end, function(v) if draw then draw.name = v end end)
  self.nameBox:SetScript("OnTextChanged", function(box) if draw then draw.name = box:GetText() or "" end end)
  self.kind = C.Switch(side, { { "path", "Path" }, { "patrol", "Patrol" } }, function() return draw and draw.kind or "path" end, function(v)
    if draw then draw.kind = v end
    MW.Refresh()
  end)
  self.saveB = W.Button(side, 98, "Save", function() V.DrawSave() end, true)
  self.saveB:SetHeight(24)
  self.cancelB = W.Button(side, 98, "Cancel", function() V.DrawCancel() end)
  self.cancelB:SetHeight(24)
  self.hint = C.Para(f, 11, C.DIM)
  self.list = C.List(f)
end

local function pathRows(map)
  local rows = {}
  for _, r in ipairs(ns.Routes and ns.Routes.List(map) or {}) do
    local yards = ns.Routes.Yards(r)
    rows[#rows + 1] = { icon = "map", name = r.name, sub = "Farming route" .. (r.loop and ", a loop" or ", one way") .. (r.show == false and ", hidden" or ""),
      vals = { tostring(ns.Routes.Points(r)), yards and (math.floor(yards + 0.5) .. " yd") or "" },
      onClick = function(button)
        if button == "RightButton" then
          ns.Menu.Open(V.canvas, {
            { title = r.name },
            { text = "Follow with Ledger's arrow", fn = function() ns.Arrow.FollowRoute(r) end },
            { text = r.show == false and "Show it" or "Hide it", fn = function() r.show = r.show == false ns:Fire("ROUTES") MW.Refresh() end },
          })
        elseif V.canvas and r.pts[1] then
          V.canvas:CenterOn(r.pts[1], r.pts[2], math.max(V.canvas.zoom, 2))
        end
      end }
  end
  for _, p in ipairs(ML.Paths(map)) do
    rows[#rows + 1] = { icon = p.kind == "patrol" and "skull" or "boot", name = p.name,
      sub = (p.kind == "patrol" and "Patrol route" or "Path") .. (p.src == "walk" and ", walked" or p.src == "draw" and ", drawn" or ""),
      vals = { tostring(#p.pts / 2), "" },
      onClick = function(button)
        if button == "RightButton" then
          ns.Menu.Open(V.canvas, V.PathMenu(map, p))
        elseif V.canvas then
          V.canvas:CenterOn(p.pts[1], p.pts[2], math.max(V.canvas.zoom, 2))
        end
      end }
  end
  return rows
end

function V:Render(w)
  local f, c = self.f, self.canvas
  local map = V.MapID()
  if map then S().mapLast = map end
  local info = map and ns.Game.MapInfo(map)
  self.caption:SetText(C.Caption("Map", info and info.name or "no map here", draw and "drawing a path" or nil))
  place(self.caption, f, 2, 7)
  local y = 32

  local cw = math.max(260, w - SIDE - GAP)
  local ch = math.max(280, math.min(640, math.floor(cw * 0.667)))
  place(c, f, 0, y)
  c:SetSize(cw, ch)
  c.ctx = { day = V.walkDay, char = S().viewChar }
  if draw and draw.map == map then
    local col = draw.kind == "patrol" and { 0.86, 0.36, 0.3 } or { 0.45, 0.72, 0.95 }
    c.extraPaths = { { pts = draw.pts, color = col, width = 2, dots = true } }
    if #draw.pts == 2 then c.extraPins = { { x = draw.pts[1], y = draw.pts[2], icon = "star", color = col, size = 12, title = "First point" } } else c.extraPins = false end
  else
    c.extraPaths, c.extraPins = false, false
  end
  if map and map ~= c.mapID then c:SetMap(map) else c.Refresh() end
  if V.pending and map then
    c:CenterOn(V.pending[1], V.pending[2], V.pending[3])
    V.pending = nil
  end

  -- The side: zone, day, layers, path tools.
  local side = self.side
  place(side, f, cw + GAP, y)
  local sy = 0
  -- The lists are only filled again when they changed (an open list stays open).
  local function fill(dd, opts)
    local sig = {}
    for i, o in ipairs(opts) do sig[i] = tostring(o[1]) .. "=" .. tostring(o[2]) end
    sig = table.concat(sig, "|")
    if dd.sig ~= sig then dd.sig = sig dd.SetOptions(opts) else dd.Refresh() end
  end
  fill(self.zone, zoneOptions())
  place(self.zone, side, 0, sy)
  sy = sy + 30
  place(self.hereB, side, 0, sy)
  place(self.outB, side, 106, sy)
  local canOut = info and info.parentMapID and info.parentMapID > 0
  self.outB:SetAlpha(canOut and 1 or 0.35)
  self.outB:EnableMouse(canOut and true or false)
  sy = sy + 34
  self.layerLabel:SetText(C.Caption("Layers"))
  place(self.layerLabel, side, 0, sy)
  sy = sy + 18
  for _, r in ipairs(self.rows) do
    place(r, side, 0, sy)
    r.toggle.Refresh()
    local n = c.counts and c.counts[r.def.id]
    r.count:SetText(ML.On(r.def.id) and (n and n > 0 and tostring(n) or "") or "off")
    sy = sy + 24
  end
  sy = sy + 6
  self.dayLabel:SetText(C.Caption("Walk shown"))
  place(self.dayLabel, side, 0, sy)
  sy = sy + 18
  fill(self.day, dayOptions())
  place(self.day, side, 0, sy)
  sy = sy + 34

  self.pathLabel:SetText(C.Caption("Paths"))
  place(self.pathLabel, side, 0, sy)
  sy = sy + 18
  local rec = ML.Recording()
  for _, o in ipairs({ self.nameBox, self.kind, self.saveB, self.cancelB, self.drawB, self.walkB }) do o:Hide() end
  if draw then
    self.pathNote:SetText("Click the map to add points (" .. (#draw.pts / 2) .. " so far). Right-click the map takes the last one away. Name it, then save.")
    place(self.pathNote, side, 0, sy)
    sy = sy + self.pathNote.Fit(SIDE) + 6
    place(self.nameBox, side, 0, sy)
    if not self.nameBox:HasFocus() then self.nameBox.Refresh() end
    self.nameBox:Show()
    sy = sy + 28
    place(self.kind, side, 0, sy)
    self.kind:Show()
    if self.kind.Refresh then self.kind.Refresh() end
    sy = sy + 28
    place(self.saveB, side, 0, sy)
    place(self.cancelB, side, 106, sy)
    self.saveB:Show() self.cancelB:Show()
    local can = #draw.pts >= 4
    self.saveB:SetAlpha(can and 1 or 0.35)
    self.saveB:EnableMouse(can)
    sy = sy + 30
  else
    self.pathNote:SetText(rec and ("Recording your walk: " .. (#rec.pts / 2) .. " points. Walk the whole way, then stop.")
      or "A patrol of a rare or an NPC, or a way to walk. Draw it on the map, or walk it and let Ledger write it down.")
    place(self.pathNote, side, 0, sy)
    sy = sy + self.pathNote.Fit(SIDE) + 6
    place(self.drawB, side, 0, sy)
    place(self.walkB, side, 106, sy)
    self.walkB.text:SetText(rec and "Stop and save" or "Walk a path")
    self.drawB:Show() self.walkB:Show()
    self.drawB:SetAlpha(rec and 0.35 or 1)
    self.drawB:EnableMouse(not rec)
    sy = sy + 30
  end
  side:SetSize(SIDE, sy)

  y = y + math.max(ch, sy) + 6
  local small = info and (info.mapType or 3) < 3
  self.hint:SetText(small and "Click a zone to open it. Mouse wheel zooms, drag moves the map."
    or "Mouse wheel zooms, drag moves the map. Click a pin for Ledger's arrow, right-click the map or a pin for more.")
  place(self.hint, f, 2, y)
  y = y + self.hint.Fit(w - 4) + GAP

  place(self.list, f, 0, y)
  y = y + self.list:Set(w, { caption = { "Routes and paths on this map", { "click one to go to it, right-click for more" } }, cols = { { "Points", 60 }, { "Length", 70 } },
    rows = map and pathRows(map) or {}, emptyIcon = "boot",
    empty = "Nothing here yet. Draw a path on the map, walk one, or make a farming route in the world map's Nodes & routes panel." })
  return y + 6
end

ns:Listen("MAP_LAYERS", function() if MW.Current and MW.Current() == "Map" then MW.Refresh() end end)
ns:Listen("ROUTES", function() if MW.Current and MW.Current() == "Map" and MW.Frame() and MW.Frame():IsShown() then MW.Refresh() end end)
