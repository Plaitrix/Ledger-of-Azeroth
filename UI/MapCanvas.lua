-- Ledger's own map: a zone's picture you can zoom and drag, with pins and
-- lines from the map layers (Modules/MapLayers.lua). One widget for every
-- use: the Map tab, and later guides, node farms and the archive.
--
--   local c = ns.MapCanvas.New(parent)   a frame; size it like any frame
--   c:SetMap(mapID)                      show a map (zoomed all the way out)
--   c:Refresh()                          ask the layers again and draw
--   c:CenterOn(x, y, zoom)               x, y from 0 to 1
--   c.ctx = { day = , char = }           handed to the layers
--   c.only = { [layer id] = true }       draw only these layers (nil: the
--                                        layers switched on in the settings)
--   c.extraPins, c.extraPaths            drawn on top (a path being drawn)
--   c.onClick = function(x, y, button)   a click on the map, not on a pin
--   c.onPin = function(pin, button)      a click on a pin; return true when handled
--   c.onMap = function(mapID)            after the map changed
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local W = UI.W
local MC = {}
ns.MapCanvas = MC

local FLAT = "Interface\\Buttons\\WHITE8x8"
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local ARROW = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\route_arrow"
MC.MAX_ZOOM = 8
MC.NO_ART = { w = 1002, h = 668 } -- the shape used when a map has no picture

---------------------------------------------------------------------------
-- The arithmetic, apart from the frames so it can be tested
---------------------------------------------------------------------------
-- How the map sits in the view: s = screen pixels per map pixel, ox, oy =
-- where the map's top left is, from the view's top left (oy goes down),
-- and the centre after keeping the map inside the view.
function MC.Layout(vw, vh, mw, mh, zoom, cx, cy)
  zoom = math.max(1, math.min(MC.MAX_ZOOM, zoom or 1))
  local fit = math.min(vw / mw, vh / mh)
  local s = fit * zoom
  local w, h = mw * s, mh * s
  local function centre(c, view, size)
    if size <= view then return 0.5 end
    local half = view / 2 / size
    return math.max(half, math.min(1 - half, c or 0.5))
  end
  cx, cy = centre(cx, vw, w), centre(cy, vh, h)
  return s, vw / 2 - cx * w, vh / 2 - cy * h, cx, cy, zoom
end

-- The centre that keeps the map spot (mx, my) under the same view pixel
-- (px, py from the view's top left) at a new zoom.
function MC.ZoomAt(vw, vh, mw, mh, newZoom, mx, my, px, py)
  local fit = math.min(vw / mw, vh / mh)
  local s = fit * math.max(1, math.min(MC.MAX_ZOOM, newZoom))
  return mx - (px - vw / 2) / (mw * s), my - (py - vh / 2) / (mh * s)
end

-- The path closest to a spot: its index and the distance in screen pixels,
-- when within maxPx. w, h = the drawn size of the map.
function MC.NearestPath(paths, x, y, w, h, maxPx)
  local best, bestD
  local px, py = x * w, y * h
  for i, p in ipairs(paths or {}) do
    local pts = p.pts
    local n = math.floor(#pts / 2)
    local last = p.loop and n or n - 1
    for k = 1, last do
      local j = (k % n) + 1
      local ax, ay, bx, by = pts[k * 2 - 1] * w, pts[k * 2] * h, pts[j * 2 - 1] * w, pts[j * 2] * h
      local dx, dy = bx - ax, by - ay
      local len2 = dx * dx + dy * dy
      local t = len2 > 0 and math.max(0, math.min(1, ((px - ax) * dx + (py - ay) * dy) / len2)) or 0
      local d = ((px - (ax + t * dx)) ^ 2 + (py - (ay + t * dy)) ^ 2) ^ 0.5
      if not bestD or d < bestD then best, bestD = i, d end
    end
  end
  if best and bestD <= (maxPx or 6) then return best, bestD end
  return nil
end

-- The pieces of one explored area: where each tile goes and how much of
-- its file is used. Tiles are tw x th; the last column and row are cut,
-- and their files are the next power of two (16 at least).
function MC.ExploredPieces(e, tw, th)
  local out = {}
  local cols, rows = math.ceil(e.w / tw), math.ceil(e.h / th)
  local function file(px) local f = 16 while f < px do f = f * 2 end return f end
  for row = 1, rows do
    local ph = (row < rows) and th or (e.h - (rows - 1) * th)
    local fh = (row < rows) and th or file(ph)
    for col = 1, cols do
      local pw = (col < cols) and tw or (e.w - (cols - 1) * tw)
      local fw = (col < cols) and tw or file(pw)
      out[#out + 1] = { file = e.files[(row - 1) * cols + col], x = e.x + (col - 1) * tw, y = e.y + (row - 1) * th, w = pw, h = ph, u = pw / fw, v = ph / fh }
    end
  end
  return out
end

---------------------------------------------------------------------------
-- The widget
---------------------------------------------------------------------------
local function pool(make)
  local list, used = {}, 0
  local p = {}
  function p.Get()
    used = used + 1
    local o = list[used]
    if not o then o = make() list[used] = o end
    return o
  end
  function p.Reset() for i = 1, used do list[i]:Hide() end used = 0 end
  function p.Used() return used end
  return p
end

local function pinEnter(self)
  local pin, c = self.pin, self.canvas
  if not pin then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(pin.title or "?", 1, 0.82, 0)
  for _, l in ipairs(pin.lines or {}) do if l then GameTooltip:AddLine(l, 1, 1, 1, true) end end
  if pin.tip then
    local ok, err = pcall(pin.tip, GameTooltip)
    if not ok then ns.LogError(err, "map pin") end
  end
  GameTooltip:AddLine(string.format("%.1f, %.1f", pin.x * 100, pin.y * 100), 0.6, 0.6, 0.64)
  if pin.arrow and ns.Arrow then GameTooltip:AddLine("Click: Ledger's arrow points here", 0.6, 0.8, 1) end
  if c and c.pinHint then GameTooltip:AddLine(c.pinHint, 0.6, 0.8, 1) end
  GameTooltip:Show()
end

local function pinClick(self, button)
  local pin, c = self.pin, self.canvas
  if not pin then return end
  if c.onPin and c.onPin(pin, button) then return end
  if pin.onClick then pin.onClick(button) return end
  if pin.arrow and button == "LeftButton" and ns.Arrow then ns.Arrow.Set(c.mapID, pin.x, pin.y, pin.title) end
end

function MC.New(parent)
  local c = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  W.Box(c, nil, "inset")
  if c.SetClipsChildren then c:SetClipsChildren(true) end
  c:EnableMouse(true)
  if c.EnableMouseWheel then c:EnableMouseWheel(true) end
  c.zoom, c.cx, c.cy = 1, 0.5, 0.5
  c.pins, c.paths, c.counts, c.explored = {}, {}, {}, {}
  c.mapID, c.artInfo, c.info, c.ctx, c.only = false, false, false, false, false
  c.extraPins, c.extraPaths, c.onClick, c.onPin, c.onMap, c.pinHint = false, false, false, false, false, false
  c.s, c.w, c.h, c.shownPins, c.shownLines = false, false, false, 0, 0

  -- The picture (cut at the map's edge), and above it the lines and pins.
  c.art = CreateFrame("Frame", nil, c)
  if c.art.SetClipsChildren then c.art:SetClipsChildren(true) end
  c.plain = c.art:CreateTexture(nil, "BACKGROUND")
  c.plain:SetTexture(FLAT)
  c.plain:SetAllPoints()
  c.over = CreateFrame("Frame", nil, c)
  c.over:SetFrameLevel((c:GetFrameLevel() or 1) + 5)
  c.none = W.Text(c, 12, 0.6, 0.6, 0.64, "CENTER")
  c.none:SetPoint("CENTER")
  c.none:SetText("The game has no picture for this map. Pins and lines still show.")
  c.none:Hide()
  c.coords = W.Text(c.over, 11, 1, 1, 1)
  c.where = CreateFrame("Frame", nil, c, "BackdropTemplate")
  W.Box(c.where, 0.85, "inset")
  c.where:SetFrameLevel((c:GetFrameLevel() or 1) + 40)
  c.where:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 6, 6)
  c.where:SetSize(150, 20)
  c.coords:SetParent(c.where)
  c.coords:SetPoint("LEFT", c.where, "LEFT", 8, 0)

  local tiles = pool(function() return c.art:CreateTexture(nil, "BORDER") end)
  local seen = pool(function() return c.art:CreateTexture(nil, "ARTWORK") end)
  local lines = pool(function() return c.over.CreateLine and c.over:CreateLine(nil, "ARTWORK") or c.over:CreateTexture(nil, "ARTWORK") end)
  local heads = pool(function()
    local t = c.over:CreateTexture(nil, "OVERLAY")
    t:SetTexture(ARROW)
    return t
  end)
  local dots = pool(function()
    local t = c.over:CreateTexture(nil, "OVERLAY")
    t:SetTexture(CIRCLE)
    return t
  end)
  local buttons = pool(function()
    local b = CreateFrame("Button", nil, c.over)
    b:SetFrameLevel((c.over:GetFrameLevel() or 1) + 2)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetTexture(CIRCLE)
    b.bg:SetVertexColor(0.04, 0.04, 0.05, 0.75)
    b.bg:SetPoint("TOPLEFT", -2, 2)
    b.bg:SetPoint("BOTTOMRIGHT", 2, -2)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.label = W.Text(b, 9, 1, 1, 1, "CENTER")
    b.label:SetPoint("TOP", b, "BOTTOM", 0, -1)
    b.canvas = c
    b.layoutFree = true -- the layout check leaves map pins alone
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnEnter", pinEnter)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self, button) ns.Chat.Reply(pinClick, self, button) end)
    return b
  end)
  c.me = c.over:CreateTexture(nil, "OVERLAY", nil, 7)
  c.me:SetTexture(ARROW)
  c.me:SetSize(22, 22)
  c.me:Hide()

  local function size() return (c.artInfo or MC.NO_ART).w, (c.artInfo or MC.NO_ART).h end

  -- Lays the picture, the lines and the pins out for the zoom and centre.
  function c.Redraw()
    local vw, vh = c:GetWidth() or 0, c:GetHeight() or 0
    if vw <= 2 or vh <= 2 then return end
    local mw, mh = size()
    local s, ox, oy
    s, ox, oy, c.cx, c.cy, c.zoom = MC.Layout(vw, vh, mw, mh, c.zoom, c.cx, c.cy)
    local w, h = mw * s, mh * s
    c.s, c.w, c.h = s, w, h
    for _, f in ipairs({ c.art, c.over }) do
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", c, "TOPLEFT", ox, -oy)
      f:SetSize(w, h)
    end
    local P = ns.Theme and ns.Theme.C("line") or { 0.3, 0.3, 0.3 }
    c.plain:SetVertexColor(P[1], P[2], P[3], c.artInfo and 0 or 0.35)
    c.none:SetShown(not c.artInfo and c.mapID and true or false)

    -- The picture.
    tiles.Reset()
    seen.Reset()
    local art = c.artInfo
    if art then
      for i, file in ipairs(art.tiles) do
        local col, row = (i - 1) % art.cols, math.floor((i - 1) / art.cols)
        local t = tiles.Get()
        t:SetTexture(file)
        t:SetTexCoord(0, 1, 0, 1)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", c.art, "TOPLEFT", col * art.tw * s, -row * art.th * s)
        t:SetSize(art.tw * s, art.th * s)
        t:Show()
      end
      for _, e in ipairs(c.explored or {}) do
        for _, piece in ipairs(MC.ExploredPieces(e, art.tw, art.th)) do
          if piece.file then
            local t = seen.Get()
            t:SetTexture(piece.file)
            t:SetTexCoord(0, piece.u, 0, piece.v)
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", c.art, "TOPLEFT", piece.x * s, -piece.y * s)
            t:SetSize(piece.w * s, piece.h * s)
            t:Show()
          end
        end
      end
    end

    -- Lines, with a darker edge under them so they read on any map.
    lines.Reset() heads.Reset() dots.Reset()
    -- What is outside the view is not drawn (a long trail zoomed in is
    -- mostly outside).
    local x0, x1v, y0, y1v = (-ox - 24) / w, (vw - ox + 24) / w, (-oy - 24) / h, (vh - oy + 24) / h
    local function seg(x1, y1, x2, y2, col, a, thick, arrows)
      if (x1 < x0 and x2 < x0) or (x1 > x1v and x2 > x1v) or (y1 < y0 and y2 < y0) or (y1 > y1v and y2 > y1v) then return end
      for pass = 1, 2 do
        local l = lines.Get()
        if l.SetStartPoint then
          if pass == 1 then l:SetColorTexture(col[1] * 0.2, col[2] * 0.2, col[3] * 0.2, a * 0.8) else l:SetColorTexture(col[1], col[2], col[3], a) end
          if l.SetDrawLayer then l:SetDrawLayer("ARTWORK", pass) end
          l:SetThickness(pass == 1 and thick + 2 or thick)
          l:SetStartPoint("TOPLEFT", c.over, x1 * w, -y1 * h)
          l:SetEndPoint("TOPLEFT", c.over, x2 * w, -y2 * h)
          l:Show()
        end
      end
      local dx, dy = (x2 - x1) * w, (y1 - y2) * h
      if arrows and (dx * dx + dy * dy) > 34 * 34 then
        local t = heads.Get()
        local sz = thick * 2.6 + 5
        t:SetSize(sz, sz)
        t:SetVertexColor(math.min(1, col[1] * 0.4 + 0.6), math.min(1, col[2] * 0.4 + 0.6), math.min(1, col[3] * 0.4 + 0.6), 1)
        t:ClearAllPoints()
        t:SetPoint("CENTER", c.over, "TOPLEFT", (x1 + x2) / 2 * w, -(y1 + y2) / 2 * h)
        if t.SetRotation then pcall(t.SetRotation, t, math.atan2(dy, dx)) end
        t:Show()
      end
    end
    local function drawPaths(list)
      for _, p in ipairs(list or {}) do
        local pts, col = p.pts, p.color or { 1, 0.8, 0.3 }
        local n = math.floor(#pts / 2)
        local a, thick = p.alpha or 0.95, p.width or 2
        for i = 1, n - 1 do seg(pts[i * 2 - 1], pts[i * 2], pts[i * 2 + 1], pts[i * 2 + 2], col, a, thick, p.arrows) end
        if p.loop and n > 2 then seg(pts[n * 2 - 1], pts[n * 2], pts[1], pts[2], col, a, thick, p.arrows) end
        if p.dots then
          for i = 1, n do
            if pts[i * 2 - 1] >= x0 and pts[i * 2 - 1] <= x1v and pts[i * 2] >= y0 and pts[i * 2] <= y1v then
            local d = dots.Get()
            d:SetSize(i == n and 10 or 7, i == n and 10 or 7)
            d:SetVertexColor(i == 1 and 1 or col[1], i == 1 and 1 or col[2], i == 1 and 1 or col[3], 1)
            d:ClearAllPoints()
            d:SetPoint("CENTER", c.over, "TOPLEFT", pts[i * 2 - 1] * w, -pts[i * 2] * h)
            d:Show()
            end
          end
        end
      end
    end
    drawPaths(c.paths)
    drawPaths(c.extraPaths)

    -- Pins: the same size on screen at every zoom, a little bigger zoomed in.
    buttons.Reset()
    local grow = 1 + math.min(0.5, (c.zoom - 1) * 0.12)
    local function drawPins(list)
      for _, pin in ipairs(list or {}) do
        if pin.x >= x0 and pin.x <= x1v and pin.y >= y0 and pin.y <= y1v then
        local b = buttons.Get()
        local sz = (pin.size or 14) * grow
        b.pin = pin
        b:SetSize(sz, sz)
        b:ClearAllPoints()
        b:SetPoint("CENTER", c.over, "TOPLEFT", pin.x * w, -pin.y * h)
        local col = pin.color
        if pin.tex then
          b.icon:SetTexture(pin.tex)
          b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
          b.icon:SetVertexColor(1, 1, 1, 1)
        else
          UI.C.SetIcon(b.icon, pin.icon or "other", col or { 1, 1, 1 })
        end
        b:SetAlpha(pin.dim and 0.55 or 1)
        b.label:SetText(pin.label or "")
        b.label:SetShown(pin.label ~= nil)
        b:Show()
        end
      end
    end
    drawPins(c.pins)
    drawPins(c.extraPins)
    c.shownPins, c.shownLines = buttons.Used(), lines.Used()
    c.DrawMe()
  end

  -- You, when you are on the map that shows.
  function c.DrawMe()
    local x, y
    if c.mapID then x, y = ns.Game.PositionOn(c.mapID) end
    if not (x and y and c.w) then c.me:Hide() return end
    c.meX, c.meY = x, y
    c.me:ClearAllPoints()
    c.me:SetPoint("CENTER", c.over, "TOPLEFT", x * c.w, -y * c.h)
    local A = ns.Theme and ns.Theme.C("accent") or { 1, 0.8, 0.3 }
    c.me:SetVertexColor(A[1], A[2], A[3], 1)
    local f = ns.Game.Facing()
    if f and c.me.SetRotation then pcall(c.me.SetRotation, c.me, f + math.pi / 2) end
    c.me:Show()
  end

  -- Asks the layers again, then draws.
  function c.Refresh()
    if c.mapID then
      c.ctx = c.ctx or {}
      c.ctx.canvas = c
      c.pins, c.paths, c.counts = ns.MapLayers.Collect(c.mapID, c.ctx, c.only)
    else
      c.pins, c.paths, c.counts = {}, {}, {}
    end
    c.Redraw()
  end

  function c.SetMap(_, mapID, keepView)
    if type(mapID) ~= "number" then return end
    local changed = mapID ~= c.mapID
    c.mapID = mapID
    c.artInfo = ns.Game.MapArt(mapID) or false
    c.explored = c.artInfo and ns.Game.MapExplored(mapID) or {}
    c.info = ns.Game.MapInfo(mapID) or false
    if changed and not keepView then c.zoom, c.cx, c.cy = 1, 0.5, 0.5 end
    c.Refresh()
    if changed and c.onMap then c.onMap(mapID) end
  end

  function c.CenterOn(_, x, y, zoom)
    c.cx, c.cy = x or c.cx, y or c.cy
    if zoom then c.zoom = zoom end
    c.Redraw()
  end

  -- The map spot under the mouse (0-1), and the mouse in view pixels; nil
  -- when the mouse is off the map.
  function c.Cursor()
    if not (c.w and GetCursorPosition) then return nil end
    local es = c:GetEffectiveScale() or 1
    local mx, my = GetCursorPosition()
    mx, my = mx / es, my / es
    local left, top = c.over:GetLeft(), c.over:GetTop()
    local vl, vt = c:GetLeft(), c:GetTop()
    if not (left and top and vl and vt) then return nil end
    local x, y = (mx - left) / c.w, (top - my) / c.h
    return x, y, mx - vl, vt - my
  end

  function c.ZoomBy(_, steps)
    local x, y, px, py = c.Cursor()
    local z = math.max(1, math.min(MC.MAX_ZOOM, c.zoom * (steps > 0 and 1.25 or 0.8)))
    if z < 1.02 then z = 1 end
    if x and px then
      local mw, mh = size()
      c.cx, c.cy = MC.ZoomAt(c:GetWidth(), c:GetHeight(), mw, mh, z, x, y, px, py)
    end
    c.zoom = z
    c.Redraw()
  end

  c:SetScript("OnMouseWheel", function(_, delta) c:ZoomBy(delta) end)
  c:SetScript("OnSizeChanged", function() c.Redraw() end)
  c:SetScript("OnShow", function() c.Refresh() end)

  -- Drag to move the map; a press and release on the same spot is a click.
  local press
  c:SetScript("OnMouseDown", function(_, button)
    local x, y, px, py = c.Cursor()
    if not px then return end
    press = { button = button, px = px, py = py, cx = c.cx, cy = c.cy, moved = false, x = x, y = y }
  end)
  c:SetScript("OnMouseUp", function(_, button)
    local p = press
    press = nil
    if not p or p.moved or button ~= p.button then return end
    if p.x and p.x >= 0 and p.x <= 1 and p.y >= 0 and p.y <= 1 and c.onClick then
      ns.Chat.Reply(c.onClick, p.x, p.y, button)
    end
  end)

  local acc, hoverPath = 0, nil
  c:SetScript("OnUpdate", function(_, elapsed)
    local ok, err = pcall(function()
      if press and press.button == "LeftButton" and c.w then
        local _, _, px, py = c.Cursor()
        if px then
          local dx, dy = px - press.px, py - press.py
          if press.moved or math.abs(dx) > 3 or math.abs(dy) > 3 then
            press.moved = true
            c.cx, c.cy = press.cx - dx / c.w, press.cy - dy / c.h
            c.Redraw()
          end
        end
      end
      acc = acc + (elapsed or 0)
      if acc < 0.1 then return end
      acc = 0
      c.DrawMe()
      local x, y = c.Cursor()
      local over = x and x >= 0 and x <= 1 and y >= 0 and y <= 1 and ns.MouseOver(c)
      if over then
        c.coords:SetText(string.format("%.1f, %.1f", x * 100, y * 100))
        c.where:SetWidth(math.max(60, (UI.C.TextWidth(c.coords, 50)) + 16))
        c.where:Show()
      else
        c.where:Hide()
      end
      -- A line under the mouse says what it is (pins have their own tooltip).
      local owner = GameTooltip.GetOwner and GameTooltip:GetOwner()
      if over and not press and (owner == nil or owner == c or not GameTooltip:IsShown()) then
        local i = MC.NearestPath(c.paths, x, y, c.w, c.h, 6)
        local p = i and c.paths[i]
        if p ~= hoverPath then
          hoverPath = p
          if p and p.title then
            GameTooltip:SetOwner(c, "ANCHOR_CURSOR")
            GameTooltip:AddLine(p.title, 1, 0.82, 0)
            for _, l in ipairs(p.lines or {}) do if l then GameTooltip:AddLine(l, 1, 1, 1, true) end end
            GameTooltip:Show()
          elseif owner == c then
            GameTooltip:Hide()
          end
        end
      elseif hoverPath then
        hoverPath = nil
        if owner == c then GameTooltip:Hide() end
      end
    end)
    if not ok then
      c:SetScript("OnUpdate", nil)
      ns.LogError(err, "map canvas")
    end
  end)
  c:SetScript("OnLeave", function() c.where:Hide() end)
  return c
end
