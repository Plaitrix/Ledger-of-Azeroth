-- Widget kit for the options window: pill toggles, sliders with a value box,
-- dropdowns, text boxes and flat buttons, in the Ledger style (dark panels,
-- warm gold accent).
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local W = {}
UI.W = W

local FLAT = "Interface\\Buttons\\WHITE8x8"
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
W.ACCENT = { 0.91, 0.72, 0.38 }
local A = W.ACCENT

-- Fonts and colors come from the theme (UI/Theme.lua); role is display,
-- heading or body (by size when not given).
function W.Font(fs, size, flags, role, face)
  ns.Theme.Font(fs, size, flags, role, face)
  return fs
end

function W.Text(parent, size, r, g, b, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  W.Font(fs, size or 12)
  ns.Theme.TextColors(fs)
  fs:SetTextColor(r or 0.92, g or 0.92, b or 0.92)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  return fs
end

function W.Flat(parent, layer, r, g, b, a)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND")
  t:SetTexture(FLAT)
  t:SetVertexColor(r, g, b, a or 1)
  ns.Theme.Flat(t, r, g, b, a)
  return t
end

local function circle(parent, layer, size)
  local t = parent:CreateTexture(nil, layer)
  t:SetTexture(FLAT)
  t:SetSize(size, size)
  if parent.CreateMaskTexture then
    local m = parent:CreateMaskTexture()
    m:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
  end
  return t
end

-- A themed surface (buttons, value boxes, dropdowns, edit boxes; role says
-- which: box, button, card, inset, window, menu...).
function W.Box(f, bgA, role)
  ns.Theme.Skin(f, role or "box")
  if bgA and bgA ~= 0.9 then f:SetBackdropColor(0.07, 0.07, 0.08, bgA) end
end

---------------------------------------------------------------------------
-- Pill toggle
---------------------------------------------------------------------------
function W.Toggle(parent, get, set)
  local f = CreateFrame("Button", nil, parent)
  f:SetSize(40, 20)
  local h = 20
  local l = circle(f, "BACKGROUND", h) l:SetPoint("LEFT")
  local r = circle(f, "BACKGROUND", h) r:SetPoint("RIGHT")
  local mid = f:CreateTexture(nil, "BACKGROUND")
  mid:SetTexture(FLAT)
  mid:SetPoint("TOPLEFT", h / 2, 0)
  mid:SetPoint("BOTTOMRIGHT", -h / 2, 0)
  local knob = circle(f, "ARTWORK", 14)
  knob:SetVertexColor(0.95, 0.95, 0.95)
  local function paint()
    local on = get() and true or false
    local cr, cg, cb, ca = 0.30, 0.30, 0.32, 1
    if on then cr, cg, cb = A[1], A[2], A[3] end
    for _, t in ipairs({ l, r, mid }) do t:SetVertexColor(cr, cg, cb, ca) end
    knob:ClearAllPoints()
    if on then knob:SetPoint("RIGHT", -3, 0) else knob:SetPoint("LEFT", 3, 0) end
  end
  f:SetScript("OnClick", function() set(not get()) paint() end)
  f.Refresh = paint
  return f
end

---------------------------------------------------------------------------
-- Slider with filled track, round knob and a value box
---------------------------------------------------------------------------
-- late = true: while the knob is dragged only the number changes; the value
-- is set when the mouse lets go (for settings that move the window itself).
function W.Slider(parent, minV, maxV, step, get, set, fmt, late)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(220, 22)
  local s = CreateFrame("Slider", nil, f)
  s:SetOrientation("HORIZONTAL")
  s:SetPoint("LEFT", 0, 0)
  s:SetSize(160, 16)
  s:SetMinMaxValues(minV, maxV)
  s:SetValueStep(step)
  s:SetObeyStepOnDrag(true)
  local track = W.Flat(s, "BACKGROUND", 1, 1, 1, 0.18)
  track:SetHeight(3)
  track:SetPoint("LEFT") track:SetPoint("RIGHT")
  local fill = W.Flat(s, "BORDER", A[1], A[2], A[3], 1)
  fill:SetHeight(3)
  fill:SetPoint("LEFT")
  local knob = circle(s, "ARTWORK", 14)
  ns.Theme.Tint(knob, "accent")
  s:SetThumbTexture(knob)
  local box = CreateFrame("Frame", nil, f)
  box:SetSize(44, 22)
  box:SetPoint("LEFT", s, "RIGHT", 12, 0)
  W.Box(box)
  local val = W.Text(box, 11, 0.9, 0.9, 0.9, "CENTER")
  val:SetPoint("CENTER")
  local updating = false
  local function show(v)
    val:SetText(fmt and fmt(v) or tostring(v))
    local pct = (v - minV) / math.max(maxV - minV, 1)
    fill:SetWidth(math.max(1, s:GetWidth() * pct))
  end
  local dragging, pending = false, nil
  s:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v / step + 0.5) * step
    show(v)
    if updating then return end
    if late and dragging then pending = v else set(v) end
  end)
  if late then
    s:HookScript("OnMouseDown", function() dragging = true end)
    s:HookScript("OnMouseUp", function()
      dragging = false
      if pending ~= nil then local v = pending pending = nil set(v) end
    end)
  end
  f.Refresh = function()
    updating = true
    s:SetValue(get())
    show(get())
    updating = false
  end
  return f
end

---------------------------------------------------------------------------
-- Dropdown: a box showing the current choice and a simple list below it
---------------------------------------------------------------------------
local openMenu
function W.Dropdown(parent, width, options, get, set)
  -- options: array of { value, label }
  local f = CreateFrame("Button", nil, parent)
  f:SetSize(width or 170, 24)
  W.Box(f)
  local txt = W.Text(f, 11, 0.9, 0.9, 0.9)
  txt:SetPoint("LEFT", 10, 0)
  txt:SetPoint("RIGHT", -22, 0)
  local arrow = f:CreateTexture(nil, "OVERLAY")
  arrow:SetSize(12, 12)
  arrow:SetPoint("RIGHT", -8, 0)
  arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
  arrow:SetTexCoord(0, 1, 0, 0.5)
  arrow:SetVertexColor(0.8, 0.8, 0.8)

  -- Parented to UIParent so the list is not clipped by a scroll frame.
  local menu = CreateFrame("Frame", nil, UIParent)
  menu:SetFrameStrata("FULLSCREEN_DIALOG")
  menu:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -2)
  menu:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -2)
  W.Box(menu, 0.98, "menu")
  menu:Hide()
  local buttons = {}
  -- The choices can change later (f.SetOptions), e.g. the routes you have.
  local function fill(opts)
    options = opts
    menu:SetHeight(#options * 22 + 6)
    for _, b in ipairs(buttons) do b:Hide() end
    for i, opt in ipairs(options) do
      local b = buttons[i]
      if not b then
        b = CreateFrame("Button", nil, menu)
        b:SetHeight(22)
        b:SetPoint("TOPLEFT", 3, -3 - (i - 1) * 22)
        b:SetPoint("TOPRIGHT", -3, -3 - (i - 1) * 22)
        local hl = W.Flat(b, "BACKGROUND", A[1], A[2], A[3], 0)
        hl:SetAllPoints()
        b.t = W.Text(b, 11)
        b.t:SetPoint("LEFT", 8, 0)
        b.t:SetPoint("RIGHT", -8, 0)
        b:SetScript("OnEnter", function() hl:SetAlpha(0.18) end)
        b:SetScript("OnLeave", function() hl:SetAlpha(0) end)
        buttons[i] = b
      end
      b.t:SetText(opt[2])
      b:SetScript("OnClick", function()
        set(opt[1])
        menu:Hide()
        openMenu = nil
        f.Refresh()
      end)
      b:Show()
    end
  end
  fill(options)
  f.SetOptions = function(opts) fill(opts) f.Refresh() end
  f:SetScript("OnClick", function()
    if openMenu and openMenu ~= menu then openMenu:Hide() end
    menu:SetShown(not menu:IsShown())
    openMenu = menu:IsShown() and menu or nil
  end)
  f:SetScript("OnHide", function() menu:Hide() end)
  f.Refresh = function()
    local cur = get()
    for _, opt in ipairs(options) do if opt[1] == cur then txt:SetText(opt[2]) return end end
    txt:SetText(tostring(cur))
  end
  return f
end

---------------------------------------------------------------------------
-- Text box
---------------------------------------------------------------------------
function W.EditBox(parent, width, get, set)
  local f = CreateFrame("EditBox", nil, parent)
  ns.Theme.Edit(f)
  f:SetSize(width or 170, 24)
  W.Box(f)
  f:SetFontObject(GameFontHighlightSmall)
  f:SetTextInsets(10, 10, 0, 0)
  f:SetAutoFocus(false)
  f:SetScript("OnEnterPressed", function(self)
    local v = self:GetText():gsub("^%s+", ""):gsub("%s+$", "")
    if v ~= "" then set(v) end
    self:ClearFocus()
    f.Refresh()
  end)
  f:SetScript("OnEscapePressed", function(self) self:ClearFocus() f.Refresh() end)
  f:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(A[1], A[2], A[3], 0.9) end)
  f:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
  f.Refresh = function() f:SetText(get() or "") end
  return f
end

---------------------------------------------------------------------------
-- Flat button (footer "Reload UI" / "Close" style)
---------------------------------------------------------------------------
function W.Button(parent, width, text, onClick, accent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(width, 30)
  W.Box(b, 0.6, "button")
  if accent then b:SetBackdropBorderColor(A[1], A[2], A[3], 0.8) end
  local t = W.Text(b, 12, 0.92, 0.92, 0.92, "CENTER")
  t:SetPoint("CENTER")
  t:SetText(text)
  b:SetScript("OnEnter", function(self) self:SetBackdropColor(A[1], A[2], A[3], 0.15) end)
  b:SetScript("OnLeave", function(self) self:SetBackdropColor(0.07, 0.07, 0.08, 0.6) end)
  -- What a button click prints is a reply to the player: it shows in the
  -- main chat even when Ledger's own lines go elsewhere.
  b:SetScript("OnClick", onClick and function(...) ns.Chat.Reply(onClick, ...) end or nil)
  b.text = t
  return b
end
