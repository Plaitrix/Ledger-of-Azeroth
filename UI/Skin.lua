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

function UI.Panel(f, bg)
  if not f.SetBackdrop then Mixin(f, BackdropTemplateMixin) end
  f:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, edgeSize = 1 })
  local c = bg or UI.colors.bg
  f:SetBackdropColor(c[1], c[2], c[3], c[4])
  local b = UI.colors.border
  f:SetBackdropBorderColor(b[1], b[2], b[3], b[4])
end

-- Thin gold line, used under the title and the active tab.
function UI.Line(parent, height)
  local t = parent:CreateTexture(nil, "ARTWORK")
  t:SetTexture(FLAT)
  local b = UI.colors.border
  t:SetVertexColor(b[1], b[2], b[3], 0.6)
  t:SetHeight(height or 1)
  return t
end

function UI.Text(parent, template, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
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

function UI.MakeMovable(f, posKey)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetClampedToScreen(true)
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, rel, x, y = self:GetPoint()
    ns.db[posKey] = { point, rel, x, y }
  end)
end

function UI.RestorePos(f, posKey, default)
  local p = ns.db[posKey] or default
  f:ClearAllPoints()
  f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end
