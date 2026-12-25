-- "Nodes & routes" on the world map: pick which nodes to show (hide the
-- rest), draw farming routes, and share them as text.
--
-- A small Ledger button sits in the bottom left of the map and opens the
-- panel. Routes are lines on the map canvas, and a dotted trail on the
-- minimap.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local W = UI.W
local R = ns.Routes
local RP = {}
ns.RoutePanel = RP

local WIDTH, PAD, ROW = 250, 10, 20
local panel, button, menu, overlay, lineFrame
local editing            -- the route being drawn
local texts, tUsed = {}, 0
local rows, rUsed = {}, 0
local btns, bUsed = {}, 0

local HBD = LibStub and LibStub("HereBeDragons-2.0", true)
local HBDPins = LibStub and LibStub("HereBeDragons-Pins-2.0", true)
local REF = "LedgerOfAzerothRoutes"

local function S() return ns.db.settings end
local function mapID() return WorldMapFrame and WorldMapFrame.GetMapID and WorldMapFrame:GetMapID() end
local function canvas()
  if not WorldMapFrame then return nil end
  if WorldMapFrame.GetCanvas then return WorldMapFrame:GetCanvas() end
  return WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
end
local function container() return WorldMapFrame and (WorldMapFrame.ScrollContainer or WorldMapFrame) end

---------------------------------------------------------------------------
-- Lines on the world map
---------------------------------------------------------------------------
local lines, lUsed = {}, 0
local dots, dUsed = {}, 0

local arrows, aUsed = {}, 0
local function line(x1, y1, x2, y2, w, h, r, g, b, a, thick, sub)
  if not lineFrame.CreateLine then return end
  lUsed = lUsed + 1
  local l = lines[lUsed]
  if not l then
    l = lineFrame:CreateLine(nil, "OVERLAY")
    if not l then return end
    lines[lUsed] = l
  end
  l:SetColorTexture(r, g, b, a)
  if l.SetDrawLayer then l:SetDrawLayer("OVERLAY", sub or 1) end
  l:SetThickness(thick)
  l:SetStartPoint("TOPLEFT", lineFrame, x1 * w, -y1 * h)
  l:SetEndPoint("TOPLEFT", lineFrame, x2 * w, -y2 * h)
  l:Show()
end
-- A small arrow in the middle of a segment, pointing the way the route goes.
local function arrow(x1, y1, x2, y2, w, h, size, r, g, b)
  local dx, dy = (x2 - x1) * w, (y1 - y2) * h
  if (dx * dx + dy * dy) < (size * 3) ^ 2 then return end
  aUsed = aUsed + 1
  local t = arrows[aUsed]
  if not t then
    t = lineFrame:CreateTexture(nil, "OVERLAY", nil, 3)
    t:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\route_arrow")
    arrows[aUsed] = t
  end
  t:SetSize(size, size)
  t:SetVertexColor(r, g, b, 1)
  t:ClearAllPoints()
  t:SetPoint("CENTER", lineFrame, "TOPLEFT", (x1 + x2) / 2 * w, -(y1 + y2) / 2 * h)
  if t.SetRotation then pcall(t.SetRotation, t, math.atan2(dy, dx)) end
  t:Show()
end

local function dot(x, y, w, h, size, r, g, b)
  dUsed = dUsed + 1
  local d = dots[dUsed]
  if not d then d = lineFrame:CreateTexture(nil, "OVERLAY", nil, 2) dots[dUsed] = d end
  d:SetColorTexture(r, g, b, 1)
  d:SetSize(size, size)
  d:ClearAllPoints()
  d:SetPoint("CENTER", lineFrame, "TOPLEFT", x * w, -y * h)
  d:Show()
end

function RP.DrawWorld()
  local c = canvas()
  if not (c and ns.db) then return end
  if not lineFrame then
    lineFrame = CreateFrame("Frame", nil, c)
    lineFrame:SetAllPoints(c)
    lineFrame:SetFrameLevel(math.min(9000, (c:GetFrameLevel() or 1) + 3000))
  end
  for i = 1, lUsed do lines[i]:Hide() end
  for i = 1, dUsed do dots[i]:Hide() end
  for i = 1, aUsed do arrows[i]:Hide() end
  lUsed, dUsed, aUsed = 0, 0, 0
  local id = mapID()
  if not id or not WorldMapFrame:IsShown() then return end
  local w, h = c:GetWidth() or 0, c:GetHeight() or 0
  if w <= 0 or h <= 0 then return end
  local scale = c:GetScale() or 1
  if scale <= 0 then scale = 1 end
  local thick = (S().routeWidth or 3) / scale
  for _, r in ipairs(R.List(id)) do
    if r.show ~= false or r == editing then
      local p, n = r.pts, R.Points(r)
      local cr, cg, cb = R.Color(r)
      -- The theme decides the look: a ribbon (a darker edge under the line)
      -- and arrows that show which way the route runs.
      local m = ns.Theme and ns.Theme.Get().map or {}
      local function seg(x1, y1, x2, y2, a)
        if m.ribbon then line(x1, y1, x2, y2, w, h, cr * 0.3, cg * 0.3, cb * 0.3, a * 0.85, thick + 2 / scale, 0) end
        line(x1, y1, x2, y2, w, h, cr, cg, cb, a, thick, 1)
        if m.arrows then arrow(x1, y1, x2, y2, w, h, (thick * 2.6) + 4 / scale, math.min(1, cr * 0.35 + 0.65), math.min(1, cg * 0.35 + 0.65), math.min(1, cb * 0.35 + 0.65)) end
      end
      for i = 1, n - 1 do
        seg(p[i * 2 - 1], p[i * 2], p[i * 2 + 1], p[i * 2 + 2], 0.9)
      end
      if r.loop and n > 2 then
        seg(p[n * 2 - 1], p[n * 2], p[1], p[2], r == editing and 0.4 or 0.9)
      end
      if r == editing then
        for i = 1, n do
          dot(p[i * 2 - 1], p[i * 2], w, h, (i == n and 9 or 6) / scale, i == 1 and 1 or cr, i == 1 and 1 or cg, i == 1 and 1 or cb)
        end
      end
    end
  end
  -- Where you walked (the archive's trail), as a thin line under the routes.
  local Ar = ns.Archive
  local day = Ar and Ar.Showing()
  if day then
    local tc = ns.Theme and ns.Theme.C("accent") or { 1, 0.8, 0.3 }
    for _, s in ipairs(Ar.Stretches(day, id, S().viewChar)) do
      for i = 1, #s - 1 do
        line(s[i][1], s[i][2], s[i + 1][1], s[i + 1][2], w, h, tc[1], tc[2], tc[3], 0.55, math.max(1, thick * 0.5), 0)
      end
      if #s > 0 then dot(s[1][1], s[1][2], w, h, 5 / scale, tc[1], tc[2], tc[3]) end
    end
  end
end

---------------------------------------------------------------------------
-- Dotted trail on the minimap
---------------------------------------------------------------------------
local miniDots = {}
local STEP, MAX_DOTS = 0.008, 500

function RP.DrawMinimap()
  if not (HBDPins and HBD and ns.db) then return end
  HBDPins:RemoveAllMinimapIcons(REF)
  if S().routesMinimap == false then return end
  local zone = HBD:GetPlayerZone()
  if not zone then return end
  local used = 0
  local function add(x, y, r)
    if used >= MAX_DOTS then return end
    used = used + 1
    local f = miniDots[used]
    if not f then
      f = CreateFrame("Frame", nil, UIParent)
      f:SetSize(4, 4)
      f.tex = f:CreateTexture(nil, "OVERLAY")
      f.tex:SetAllPoints()
      f.tex:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\pin_disc")
      miniDots[used] = f
    end
    local cr, cg, cb = R.Color(r)
    f.tex:SetVertexColor(cr, cg, cb, 0.9)
    HBDPins:AddMinimapIconMap(REF, f, zone, x, y, false, false)
  end
  for _, r in ipairs(R.List(zone)) do
    if r.show ~= false then
      local p, n = r.pts, R.Points(r)
      local last = (r.loop and n > 2) and n or n - 1
      for i = 1, last do
        local j = i % n + 1
        local x1, y1, x2, y2 = p[i * 2 - 1], p[i * 2], p[j * 2 - 1], p[j * 2]
        local dx, dy = x2 - x1, y2 - y1
        local steps = math.max(1, math.floor(math.sqrt(dx * dx + dy * dy) / STEP))
        for k = 0, steps - 1 do add(x1 + dx * k / steps, y1 + dy * k / steps, r) end
      end
    end
  end
end

local function redraw()
  RP.DrawWorld()
  RP.DrawMinimap()
end

---------------------------------------------------------------------------
-- Drawing: clicks on the map
---------------------------------------------------------------------------
local SNAP = 0.012

local function cursorOnMap()
  local c = canvas()
  if not c then return nil end
  local es = c:GetEffectiveScale() or 1
  local cx, cy = GetCursorPosition()
  local left, top, w, h = c:GetLeft(), c:GetTop(), c:GetWidth(), c:GetHeight()
  if not (cx and left and top and w and h and w > 0 and h > 0) then return nil end
  local x, y = (cx / es - left) / w, (top - cy / es) / h
  if x < 0 or x > 1 or y < 0 or y > 1 then return nil end
  return x, y
end

local function snap(x, y)
  local best, bestD
  for _, n in ipairs(ns.Gathering.NodesForMap(mapID())) do
    if ns.Pins.Shown(n) then
      local d = math.max(math.abs(n.x - x), math.abs(n.y - y))
      if d < SNAP and (not bestD or d < bestD) then best, bestD = n, d end
    end
  end
  if best then return best.x, best.y end
  return x, y
end

local function onMapClick(_, mouse)
  if not editing then return end
  if mouse == "RightButton" then
    local n = #editing.pts
    if n >= 2 then editing.pts[n] = nil editing.pts[n - 1] = nil end
  else
    local x, y = cursorOnMap()
    if not x then return end
    if not (IsShiftKeyDown and IsShiftKeyDown()) then x, y = snap(x, y) end
    editing.pts[#editing.pts + 1] = math.floor(x * 10000 + 0.5) / 10000
    editing.pts[#editing.pts + 1] = math.floor(y * 10000 + 0.5) / 10000
  end
  RP.DrawWorld()
  RP.Refresh()
end

local function setEditing(r)
  editing = r
  if r and not overlay then
    overlay = CreateFrame("Frame", nil, container())
    overlay:SetAllPoints(container())
    overlay:SetFrameLevel(9500)
    overlay:EnableMouse(true)
    overlay:SetScript("OnMouseUp", onMapClick)
  end
  if overlay then overlay:SetShown(r ~= nil) end
  if not r then RP.DrawMinimap() end
  RP.DrawWorld()
  RP.Refresh()
end
function RP.Editing() return editing end
RP.Edit = setEditing
RP.MapClick = onMapClick

---------------------------------------------------------------------------
-- Popups
---------------------------------------------------------------------------
local function box(self) return self.editBox or self.EditBox end

-- (Never assign the StaticPopupDialogs global itself: that taints the Escape key.)
StaticPopupDialogs["LEDGEROFAZEROTH_ROUTE_NAME"] = {
  text = "Name of the route:", button1 = OKAY or "Okay", button2 = CANCEL or "Cancel",
  hasEditBox = true, maxLetters = 40,
  OnShow = function(self, r) local b = box(self) if b and r then b:SetText(r.name or "") b:HighlightText() end end,
  OnAccept = function(self, r)
    local t = box(self) and box(self):GetText() or ""
    if r and t ~= "" then r.name = t:gsub("[!|]", "") ns:Fire("ROUTES") end
  end,
  EditBoxOnEnterPressed = function(self, r)
    local t = self:GetText() or ""
    if r and t ~= "" then r.name = t:gsub("[!|]", "") ns:Fire("ROUTES") end
    self:GetParent():Hide()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
StaticPopupDialogs["LEDGEROFAZEROTH_ROUTE_EXPORT"] = {
  text = "Copy this text (Ctrl+C) and send it to a friend. They paste it under Import in the Nodes & routes panel.",
  button1 = CLOSE or "Close", hasEditBox = true, maxLetters = 0, editBoxWidth = 300,
  OnShow = function(self, text) local b = box(self) if b then b:SetMaxLetters(0) b:SetText(text or "") b:HighlightText() b:SetFocus() end end,
  EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
local function doImport(text)
  local r, err = R.Import(text)
  if not r then ns.Print("|cffff8080" .. err .. "|r") return end
  ns.Print("Route \"" .. r.name .. "\" added for " .. R.MapName(r.map) .. " (" .. R.Points(r) .. " points)." ..
    (r.nodes and (" Made for: " .. table.concat(r.nodes, ", ") .. ".") or ""))
  if WorldMapFrame and WorldMapFrame:IsShown() and WorldMapFrame.SetMapID and mapID() ~= r.map then
    pcall(WorldMapFrame.SetMapID, WorldMapFrame, r.map)
  end
end
StaticPopupDialogs["LEDGEROFAZEROTH_ROUTE_IMPORT"] = {
  text = "Paste a route here (Ctrl+V):", button1 = "Import", button2 = CANCEL or "Cancel",
  hasEditBox = true, maxLetters = 0, editBoxWidth = 300,
  OnShow = function(self) local b = box(self) if b then b:SetMaxLetters(0) b:SetText("") b:SetFocus() end end,
  OnAccept = function(self) doImport(box(self) and box(self):GetText() or "") end,
  EditBoxOnEnterPressed = function(self) doImport(self:GetText() or "") self:GetParent():Hide() end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
StaticPopupDialogs["LEDGEROFAZEROTH_ROUTE_DELETE"] = {
  text = "Delete the route \"%s\"?", button1 = DELETE or "Delete", button2 = CANCEL or "Cancel",
  OnAccept = function(_, r) if editing == r then setEditing(nil) end R.Delete(r) end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
local function popup(which, text, data)
  if StaticPopup_Show then StaticPopup_Show(which, text, nil, data) end
end

---------------------------------------------------------------------------
-- Route menu
---------------------------------------------------------------------------
local function closeMenu() if menu then menu:Hide() end end
local function openMenu(anchor, r)
  if not menu then
    menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    W.Box(menu, 0.98)
    menu.rows = {}
    menu:EnableMouse(true)
  end
  local opts = {
    { "Follow with the arrow", (ns.Arrow and R.Points(r) > 0) and function() ns.Arrow.FollowRoute(r) end },
    { "Draw / change points", function() setEditing(r) end },
    { r.show ~= false and "Hide" or "Show", function() r.show = r.show == false ns:Fire("ROUTES") end },
    { r.loop and "Loop: on (ends where it starts)" or "Loop: off", function() r.loop = not r.loop ns:Fire("ROUTES") end },
    { "Next color", function() r.color = (r.color or 1) % #R.COLORS + 1 ns:Fire("ROUTES") end },
    { "Show only this route's nodes", r.nodes and function()
        S().nodeOnly = {}
        for _, n in ipairs(r.nodes) do S().nodeOnly[n] = true end
        ns.Pins.Refresh() RP.Refresh()
      end },
    { "Rename", function() popup("LEDGEROFAZEROTH_ROUTE_NAME", nil, r) end },
    { "Export (share)", function() popup("LEDGEROFAZEROTH_ROUTE_EXPORT", nil, R.Export(r)) end },
    { "|cffff8080Delete|r", function() popup("LEDGEROFAZEROTH_ROUTE_DELETE", r.name, r) end },
  }
  for _, b in ipairs(menu.rows) do b:Hide() end
  local i = 0
  for _, o in ipairs(opts) do
    if o[2] then
      i = i + 1
      local b = menu.rows[i]
      if not b then
        b = CreateFrame("Button", nil, menu)
        b:SetHeight(22)
        b.hl = W.Flat(b, "BACKGROUND", 1, 0.8, 0.4, 0)
        b.hl:SetAllPoints()
        b.text = W.Text(b, 11)
        b.text:SetPoint("LEFT", 8, 0)
        b:SetScript("OnEnter", function(self) self.hl:SetAlpha(0.18) end)
        b:SetScript("OnLeave", function(self) self.hl:SetAlpha(0) end)
        menu.rows[i] = b
      end
      b:SetPoint("TOPLEFT", 3, -3 - (i - 1) * 22)
      b:SetPoint("TOPRIGHT", -3, -3 - (i - 1) * 22)
      b.text:SetText(o[1])
      local fn = o[2]
      b:SetScript("OnClick", function() closeMenu() fn() end)
      b:Show()
    end
  end
  menu:SetSize(220, i * 22 + 6)
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  menu:Show()
end

---------------------------------------------------------------------------
-- Panel building blocks
---------------------------------------------------------------------------
local function text(size, r, g, b)
  tUsed = tUsed + 1
  local t = texts[tUsed]
  if not t then t = W.Text(panel.content, size) texts[tUsed] = t end
  W.Font(t, size)
  t:SetTextColor(r or 0.92, g or 0.92, b or 0.92)
  t:SetWidth(0)
  t:ClearAllPoints()
  t:Show()
  return t
end
local function header(label, y)
  local t = text(10, 0.91, 0.72, 0.38)
  t:SetPoint("TOPLEFT", PAD, y)
  t:SetText(label)
  return y - 16
end
local function note(label, y)
  local t = text(10, 0.62, 0.62, 0.62)
  t:SetPoint("TOPLEFT", PAD, y)
  t:SetWidth(WIDTH - PAD * 2)
  t:SetJustifyH("LEFT")
  if t.SetWordWrap then t:SetWordWrap(true) end
  t:SetText(label)
  return y - math.max(12, (t.GetStringHeight and t:GetStringHeight()) or 24) - 4
end
local function smallButton(label, width, onClick)
  bUsed = bUsed + 1
  local b = btns[bUsed]
  if not b then b = W.Button(panel.content, 70, "", nil) btns[bUsed] = b end
  b:SetSize(width, 20)
  b.text:SetText(label)
  b:SetScript("OnClick", onClick)
  b:ClearAllPoints()
  b:Show()
  return b
end
-- A clickable row: [mark] [icon] label ............ right
local function row(y)
  rUsed = rUsed + 1
  local b = rows[rUsed]
  if not b then
    b = CreateFrame("Button", nil, panel.content)
    b:SetHeight(ROW)
    b.hl = W.Flat(b, "BACKGROUND", 1, 0.8, 0.4, 0)
    b.hl:SetAllPoints()
    b.mark = W.Flat(b, "ARTWORK", 1, 1, 1, 1)
    b.mark:SetSize(10, 10)
    b.mark:SetPoint("LEFT", 2, 0)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(16, 16)
    b.icon:SetPoint("LEFT", 18, 0)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.label = W.Text(b, 11)
    b.label:SetPoint("LEFT", 40, 0)
    b.right = W.Text(b, 10, 0.62, 0.62, 0.62, "RIGHT")
    b.right:SetPoint("RIGHT", -2, 0)
    b:SetScript("OnEnter", function(self) self.hl:SetAlpha(0.14) if self.tip then self.tip(self) end end)
    b:SetScript("OnLeave", function(self) self.hl:SetAlpha(0) if self.tip then GameTooltip:Hide() end end)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    rows[rUsed] = b
  end
  b.tip = nil
  b:ClearAllPoints()
  b:SetPoint("TOPLEFT", PAD, y)
  b:SetPoint("TOPRIGHT", -PAD, y)
  b.icon:Show()
  b.label:ClearAllPoints()
  b.label:SetPoint("LEFT", 40, 0)
  b:Show()
  return b
end

local function nodeIcon(objectID)
  local info = objectID and ns.NodeDB[objectID]
  local v = info and info[4]
  if type(v) == "number" then
    return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(v) or 134400
  end
  return v or 134400
end

-- Node types on a map: { name, count, objectID }, most first. The kind
-- switches (Options > Map pins) still apply; the name filter does not.
function RP.NodeTypes(id)
  local by, out = {}, {}
  for _, n in ipairs(ns.Gathering.NodesForMap(id)) do
    if ns.Pins.KindEnabled(n.kind) then
      local e = by[n.name]
      if not e then e = { name = n.name, count = 0, objectID = n.objectID } by[n.name] = e out[#out + 1] = e end
      e.count = e.count + 1
      e.objectID = e.objectID or n.objectID
    end
  end
  table.sort(out, function(a, b) if a.count ~= b.count then return a.count > b.count end return a.name < b.name end)
  return out
end

function RP.ToggleNode(name)
  local s = S()
  s.nodeOnly = s.nodeOnly or {}
  s.nodeOnly[name] = (not s.nodeOnly[name]) or nil
  ns.Pins.Refresh()
  RP.Refresh()
end
function RP.ShowAllNodes()
  S().nodeOnly = {}
  ns.Pins.Refresh()
  RP.Refresh()
end

-- Lay a route through the nodes that are showing on this map.
function RP.RouteFromNodes()
  local id = mapID()
  if not id then return end
  local pts, names, seen = {}, {}, {}
  for _, n in ipairs(ns.Gathering.NodesForMap(id)) do
    if ns.Pins.Shown(n) then
      pts[#pts + 1] = { x = n.x, y = n.y }
      if not seen[n.name] then seen[n.name] = true names[#names + 1] = n.name end
    end
  end
  if #pts > 600 then
    ns.Print("That is " .. #pts .. " nodes. Pick the nodes you want first (click them in the list), then make the route.")
    return
  end
  local px, py, pmap
  if HBD and HBD.GetPlayerZonePosition then px, py, pmap = HBD:GetPlayerZonePosition() end
  if pmap ~= id then px, py = nil, nil end
  local path = R.Through(pts, px, py)
  if not path then ns.Print("There are not enough nodes showing on this map to make a route.") return end
  table.sort(names)
  local only = S().nodeOnly
  local label = (only and next(only) and #names <= 2) and (table.concat(names, " + ") .. " route") or nil
  local r = R.New(id, label, path)
  if only and next(only) then r.nodes = names end
  ns.Print("Route \"" .. r.name .. "\" made through " .. R.Points(r) .. " stops. Click it in the list to change or share it.")
  return r
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
local function build()
  panel = CreateFrame("Frame", "LedgerOfAzerothRoutePanel", WorldMapFrame, "BackdropTemplate")
  panel:SetWidth(WIDTH)
  UI.Panel(panel)
  panel:SetFrameLevel(9700)
  panel:EnableMouse(true)
  local icon = panel:CreateTexture(nil, "ARTWORK")
  icon:SetSize(18, 18)
  icon:SetPoint("TOPLEFT", 10, -9)
  icon:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  local title = UI.Text(panel, "GameFontNormal")
  title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
  title:SetText("Nodes & routes")
  local close = CreateFrame("Button", nil, panel)
  close:SetSize(18, 18)
  close:SetPoint("TOPRIGHT", -8, -9)
  close.text = W.Text(close, 14, 0.8, 0.8, 0.8, "CENTER")
  close.text:SetPoint("CENTER")
  close.text:SetText("x")
  close:SetScript("OnClick", function() RP.Toggle(false) end)
  local line = UI.Line(panel)
  line:SetPoint("TOPLEFT", 10, -34)
  line:SetPoint("TOPRIGHT", -10, -34)
  panel.content = CreateFrame("Frame", nil, panel)
  panel.content:SetPoint("TOPLEFT", 0, -40)
  panel.content:SetPoint("TOPRIGHT", 0, -40)
  panel.content:SetHeight(10)
  panel:SetScript("OnHide", function() closeMenu() if editing then setEditing(nil) end end)
  panel:Hide()
end

-- Beside the map; inside it when the map fills the screen.
local function place()
  panel:ClearAllPoints()
  local big = WorldMapFrame.IsMaximized and WorldMapFrame:IsMaximized()
  local right = WorldMapFrame:GetRight()
  local screen = UIParent:GetWidth()
  if big or (right and screen and right + WIDTH + 8 > screen) then
    panel:SetPoint("TOPLEFT", container(), "TOPLEFT", 8, -8)
  else
    panel:SetPoint("TOPLEFT", WorldMapFrame, "TOPRIGHT", 4, 0)
  end
end

local MAX_NODE_ROWS = 18

function RP.Refresh()
  if not (panel and panel:IsShown()) then return end
  for i = 1, tUsed do texts[i]:Hide() end
  for i = 1, rUsed do rows[i]:Hide() end
  for i = 1, bUsed do btns[i]:Hide() end
  tUsed, rUsed, bUsed = 0, 0, 0
  closeMenu()
  local id = mapID()
  local y = -4
  local only = S().nodeOnly or {}
  local filtering = next(only) ~= nil

  -- Drawing banner
  if editing then
    y = header("DRAWING: " .. editing.name:upper(), y)
    y = note("Left-click the map to add a point. It snaps to a node close by (hold Shift for the exact spot). Right-click takes the last point away. " ..
      R.Points(editing) .. " points so far.", y)
    local done = smallButton("Done", 70, function() setEditing(nil) end)
    done:SetPoint("TOPLEFT", PAD, y)
    local clear = smallButton("Clear points", 90, function() editing.pts = {} RP.DrawWorld() RP.Refresh() end)
    clear:SetPoint("LEFT", done, "RIGHT", 6, 0)
    y = y - 30
  end

  -- Nodes
  y = header("NODES ON THIS MAP", y)
  local types = id and RP.NodeTypes(id) or {}
  if #types == 0 then
    y = note("No known nodes on this map.", y)
  else
    y = note(filtering and "Showing only the marked nodes, on every map." or "Click a node to show only that one. Click more to add them.", y)
    for i = 1, math.min(#types, MAX_NODE_ROWS) do
      local t = types[i]
      local b = row(y)
      local on = only[t.name]
      b.mark:SetColorTexture(0.91, 0.72, 0.38, on and 1 or 0.12)
      b.icon:SetTexture(nodeIcon(t.objectID))
      b.icon:SetAlpha((filtering and not on) and 0.35 or 1)
      b.label:SetText(t.name)
      b.label:SetTextColor((filtering and not on) and 0.5 or 0.92, (filtering and not on) and 0.5 or 0.92, (filtering and not on) and 0.5 or 0.92)
      b.right:SetText(t.count)
      b:SetScript("OnClick", function() RP.ToggleNode(t.name) end)
      y = y - ROW
    end
    if #types > MAX_NODE_ROWS then y = note("+" .. (#types - MAX_NODE_ROWS) .. " rarer ones not listed.", y - 2) end
    y = y - 4
    if filtering then
      local hidden = {}
      for name in pairs(only) do
        local here
        for _, t in ipairs(types) do if t.name == name then here = true break end end
        if not here then hidden[#hidden + 1] = name end
      end
      if #hidden > 0 then table.sort(hidden) y = note("Also marked: " .. table.concat(hidden, ", "), y) end
      local allB = smallButton("Show all nodes", 110, RP.ShowAllNodes)
      allB:SetPoint("TOPLEFT", PAD, y)
      y = y - 28
    end
  end

  -- Routes
  y = header("ROUTES ON THIS MAP", y - 4)
  local list = id and R.List(id) or {}
  if #list == 0 then y = note("None yet. Draw one, or let the addon lay one through the nodes that are showing.", y) end
  for _, r in ipairs(list) do
    local b = row(y)
    local cr, cg, cb = R.Color(r)
    b.mark:SetColorTexture(cr, cg, cb, r.show ~= false and 1 or 0.2)
    b.icon:Hide()
    b.label:ClearAllPoints()
    b.label:SetPoint("LEFT", 18, 0)
    b.label:SetText((r == editing and "|cffffd040" or "") .. r.name .. (r.guide and " |cff777777(guide)|r" or ""))
    b.label:SetTextColor(r.show ~= false and 0.92 or 0.5, r.show ~= false and 0.92 or 0.5, r.show ~= false and 0.92 or 0.5)
    local yards = R.Yards(r)
    b.right:SetText(R.Points(r) .. " pts" .. (yards and (", " .. math.floor(yards + 0.5) .. " yd") or ""))
    b.tip = function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(r.name, 1, 0.82, 0)
      GameTooltip:AddLine(R.Points(r) .. " stops" .. (yards and (", " .. math.floor(yards + 0.5) .. " yards") or "") ..
        (r.loop and ", a loop" or ", one way"), 1, 1, 1)
      if r.nodes then GameTooltip:AddLine("For: " .. table.concat(r.nodes, ", "), 0.8, 0.8, 0.8, true) end
      if r.guide then GameTooltip:AddLine("This route belongs to a guide and shows while the guide runs.", 0.7, 0.7, 0.7, true) end
      local st = R.Stats(r)
      if st then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine("Followed in farm sessions", ns.FormatDuration(st.time), 0.8, 0.8, 0.8, 1, 1, 1)
        GameTooltip:AddDoubleLine("Gold per hour on it", ns.FormatMoney(st.gph, true), 0.8, 0.8, 0.8, 1, 1, 1)
        GameTooltip:AddDoubleLine("Laps", st.laps .. (st.avgLap and ("  (" .. ns.FormatDuration(st.avgLap) .. " average)") or ""), 0.8, 0.8, 0.8, 1, 1, 1)
        if st.bestLap then GameTooltip:AddDoubleLine("Best lap", ns.FormatDuration(st.bestLap), 0.8, 0.8, 0.8, 1, 1, 1) end
        if st.gathers > 0 then GameTooltip:AddDoubleLine("Nodes gathered on it", st.gathers, 0.8, 0.8, 0.8, 1, 1, 1) end
      else
        GameTooltip:AddLine("Follow it during a farm session for laps and gold per hour.", 0.7, 0.7, 0.7, true)
      end
      GameTooltip:AddLine("Click: options. Right-click: hide or show.", 0.5, 0.5, 0.5)
      GameTooltip:Show()
    end
    b:SetScript("OnClick", function(self, mouse)
      if mouse == "RightButton" then r.show = r.show == false ns:Fire("ROUTES") else openMenu(self, r) end
    end)
    y = y - ROW
  end
  if #list > 0 then y = note("Click a route for its options. Right-click hides or shows it.", y - 2) end
  local newB = smallButton("Draw new", 72, function()
    if not id then return end
    setEditing(R.New(id))
  end)
  newB:SetPoint("TOPLEFT", PAD, y)
  local autoB = smallButton("From nodes", 80, function() RP.RouteFromNodes() end)
  autoB:SetPoint("LEFT", newB, "RIGHT", 5, 0)
  local impB = smallButton("Import", 62, function() popup("LEDGEROFAZEROTH_ROUTE_IMPORT") end)
  impB:SetPoint("LEFT", autoB, "RIGHT", 5, 0)
  y = y - 28
  local others = #R.All() - #list
  if others > 0 then y = note(others .. " route" .. (others == 1 and "" or "s") .. " on other maps.", y) end

  -- Where you walked: the recorded trail, and a route made from it.
  local Ar = ns.Archive
  if Ar and S().trailRecord ~= false then
    y = header("WHERE YOU WALKED", y - 4)
    local showing = Ar.Showing()
    local today = ns.DayKey()
    local day = showing or today
    local n = 0
    for _, s in ipairs(id and Ar.Stretches(day, id, S().viewChar) or {}) do n = n + #s end
    y = note(showing and ((day == today and "Today's" or ("The " .. day)) .. " walk is drawn on the map" .. (n == 0 and ", but you were not on this map." or "."))
      or "Ledger keeps where you walk. Show it on the map, or make a route from it.", y)
    local showB = smallButton(showing and "Hide" or "Show today", showing and 50 or 84, function() Ar.Show(not showing and "today" or nil) end)
    showB:SetPoint("TOPLEFT", PAD, y)
    if n >= 3 then
      local mk = smallButton("Make a route", 92, function()
        local r, why = Ar.ToRoute(day, id, nil, S().viewChar)
        if not r then ns.Print(why) end
        RP.DrawWorld()
        RP.Refresh()
      end)
      mk:SetPoint("LEFT", showB, "RIGHT", 5, 0)
    end
    y = y - 28
  end

  panel.content:SetHeight(-y)
  panel:SetHeight(40 - y + 8)
end

function RP.Toggle(show)
  if not WorldMapFrame then return end
  if not panel then build() end
  if show == nil then show = not panel:IsShown() end
  S().routePanel = show and true or false
  if show then
    place()
    panel:Show()
    RP.Refresh()
  else
    panel:Hide()
  end
end

-- /loa routes: open the map with the panel.
function RP.Open()
  if not WorldMapFrame then return end
  if not WorldMapFrame:IsShown() then
    if ToggleWorldMap then ToggleWorldMap() else WorldMapFrame:Show() end
  end
  RP.Toggle(true)
end

local function makeButton()
  if button or not WorldMapFrame then return end
  button = CreateFrame("Button", "LedgerOfAzerothMapButton", WorldMapFrame)
  button:SetSize(28, 28)
  button:SetFrameLevel(9600)
  button:SetPoint("BOTTOMLEFT", container(), "BOTTOMLEFT", 8, 8)
  local bg = button:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.6)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", 3, -3)
  icon:SetPoint("BOTTOMRIGHT", -3, 3)
  icon:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  button:SetScript("OnClick", function() RP.Toggle() end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Ledger: nodes & routes", 1, 0.82, 0)
    GameTooltip:AddLine("Pick which nodes to show, draw farming routes and share them.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", GameTooltip_Hide)
end

local hooked
local function hook()
  if hooked or not WorldMapFrame then return end
  hooked = true
  makeButton()
  WorldMapFrame:HookScript("OnShow", ns.Guard(function()
    if button then button:SetShown(S().mapButton ~= false) end
    if S().routePanel then RP.Toggle(true) end
    RP.DrawWorld()
  end, "route panel"))
  local function changed()
    if editing and editing.map ~= mapID() then setEditing(nil) end
    RP.DrawWorld()
    RP.Refresh()
  end
  if WorldMapFrame.OnMapChanged then ns.Hook(WorldMapFrame, "OnMapChanged", changed) end
  if WorldMapFrame.OnCanvasScaleChanged then ns.Hook(WorldMapFrame, "OnCanvasScaleChanged", RP.DrawWorld) end
end
function RP.UpdateButton() if button then button:SetShown(S().mapButton ~= false) end end

ns:On("ADDON_LOADED", function(_, name) if name == "Blizzard_WorldMap" then hook() end end)
ns:On("ZONE_CHANGED_NEW_AREA", function() RP.DrawMinimap() end)
ns:Listen("READY", function()
  ns.db.routes = ns.db.routes or {}
  ns.db.settings.nodeOnly = ns.db.settings.nodeOnly or {}
  hook()
  ns.After(2, RP.DrawMinimap)
end)
ns:Listen("ROUTES", function() redraw() RP.Refresh() end)
ns:Listen("NODE_ADDED", function() RP.Refresh() end)
