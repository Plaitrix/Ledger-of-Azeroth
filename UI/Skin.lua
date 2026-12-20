-- Visual style: modern flat dark panels with a thin gold border and the
-- classic gold Friz Quadrata headers.
local _, ns = ...
local UI = {}
ns.UI = UI

UI.colors = {
  bg = { 0.05, 0.05, 0.07, 0.94 },
  bgRow = { 1, 1, 1, 0.03 },
  bgHover = { 1, 0.82, 0.3, 0.08 },
  border = { 0.78, 0.62, 0.28, 0.9 },
  gold = { 1, 0.82, 0 },
  muted = { 0.62, 0.62, 0.66 },
  good = { 0.35, 0.85, 0.4 },
  bad = { 0.95, 0.35, 0.3 },
}

local FLAT = "Interface\\Buttons\\WHITE8x8"

-- A themed panel (the HUD, toasts and small windows).
function UI.Panel(f, bg)
  ns.Theme.Skin(f, "hud")
  if bg then f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4]) end
end

-- Thin gold line, used under the title and the active tab.
function UI.Line(parent, height)
  local t = parent:CreateTexture(nil, "ARTWORK")
  t:SetTexture(FLAT)
  local b = UI.colors.border
  t:SetVertexColor(b[1], b[2], b[3], 0.6)
  if ns.Theme then ns.Theme.Tint(t, "hudBorder", 0.6) end
  t:SetHeight(height or 1)
  return t
end

function UI.Text(parent, template, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
  local T = ns.Theme
  if T and fs.GetFont then
    local _, size, flags = fs:GetFont()
    if type(size) == "number" and size > 0 then T.Font(fs, size, flags) end
    T.TextColors(fs)
    local r, g, b, a = fs:GetTextColor()
    if type(r) == "number" then fs:SetTextColor(r, g, b, a) end
  end
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  return fs
end

function UI.SignedMoney(copper)
  local c = copper >= 0 and UI.colors.good or UI.colors.bad
  local hex = string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
  return hex .. (copper >= 0 and "+" or "") .. "|r" .. ns.FormatMoney(copper)
end

-- Coin icons with a + or - in front, the whole amount green or red.
function UI.SignedCoins(copper, short)
  copper = math.floor((copper or 0) + 0.5)
  local c = copper >= 0 and UI.colors.good or UI.colors.bad
  local hex = string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
  return hex .. (copper >= 0 and "+" or "") .. ns.FormatCoins(copper, short) .. "|r"
end

-- Windows snap to the screen edges and to each other when you let go of
-- them close by (setting snapWindows).
local SNAP = 12
local movables = setmetatable({}, { __mode = "k" })
UI.movables = movables

local function rectOf(f)
  local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
  if not (l and r and t and b) then return nil end
  local s = f:GetEffectiveScale()
  return { l = l * s, r = r * s, t = t * s, b = b * s }
end

-- The nearest edge within SNAP: returns the shift (or nil).
local function nearest(value, targets)
  local best
  for _, v in ipairs(targets) do
    local d = v - value
    if math.abs(d) <= SNAP and (not best or math.abs(d) < math.abs(best)) then best = d end
  end
  return best
end

function UI.Snap(f)
  if ns.db and ns.db.settings and ns.db.settings.snapWindows == false then return false end
  local me, screen = rectOf(f), rectOf(UIParent)
  if not (me and screen) then return false end
  local xs, ys = { screen.l, screen.r }, { screen.t, screen.b }
  local xEdges, yEdges = {}, {}
  for o in pairs(movables) do
    if o ~= f and o.IsVisible and o:IsVisible() then
      local r = rectOf(o)
      if r and r.b < me.t + SNAP and r.t > me.b - SNAP then
        -- Side by side: my left to its right, my right to its left; same tops.
        xEdges[#xEdges + 1] = { r.r, "l" } xEdges[#xEdges + 1] = { r.l, "r" }
        yEdges[#yEdges + 1] = { r.t, "t" }
      end
      if r and r.l < me.r + SNAP and r.r > me.l - SNAP then
        -- Stacked: my top to its bottom, my bottom to its top; same lefts.
        yEdges[#yEdges + 1] = { r.b, "t" } yEdges[#yEdges + 1] = { r.t, "b" }
        xEdges[#xEdges + 1] = { r.l, "l" }
      end
    end
  end
  local function shiftFor(edges, mine, screenList, a, b)
    local best
    local function try(d) if d and (not best or math.abs(d) < math.abs(best)) then best = d end end
    try(nearest(mine[a], { screenList[1] }))
    try(nearest(mine[b], { screenList[2] }))
    for _, e in ipairs(edges) do try(nearest(mine[e[2]], { e[1] })) end
    return best or 0
  end
  local dx = shiftFor(xEdges, me, xs, "l", "r")
  local dy = shiftFor(yEdges, me, ys, "t", "b")
  if dx == 0 and dy == 0 then return false end
  local s = f:GetEffectiveScale()
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (me.l + dx) / s, (me.t + dy) / s)
  return true
end

function UI.MakeMovable(f, posKey)
  movables[f] = true
  f.posKey = posKey
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetClampedToScreen(true)
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    pcall(UI.Snap, self)
    local point, _, rel, x, y = self:GetPoint()
    ns.db[posKey] = { point, rel, x, y }
  end)
end

function UI.RestorePos(f, posKey, default)
  f.posKey, f.posDefault = posKey, default
  local p = ns.db[posKey] or default
  f:ClearAllPoints()
  f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

-- Every Ledger window back to where and how big it started (a window
-- dragged off the screen, or after a change of screen size). Returns how
-- many saved places were cleared.
UI.POS_KEYS = { "winPos", "winSize", "optPos", "optSize", "hudPos", "hudEditPos", "arrowPos", "debugPos", "tourPos",
  "summaryPos", "labPos", "guideEditorPos", "newsPos" }
function UI.ResetPositions()
  local n = 0
  local seen = {}
  for _, k in ipairs(UI.POS_KEYS) do
    seen[k] = true
    if ns.db[k] ~= nil then n = n + 1 ns.db[k] = nil end
  end
  for f in pairs(movables) do
    local k = f.posKey
    if k and not seen[k] and ns.db[k] ~= nil then n = n + 1 ns.db[k] = nil end
    if f.posDefault then pcall(UI.RestorePos, f, k, f.posDefault)
    elseif k then pcall(function() f:ClearAllPoints() f:SetPoint("CENTER", UIParent, "CENTER", 0, 0) end) end
    if f.ResetSize then pcall(f.ResetSize, f) end
  end
  if ns.db.settings then ns.db.settings.minimapAngle = 200 end
  if ns.MinimapButton and ns.MinimapButton.Update then pcall(ns.MinimapButton.Update) end
  return n
end
