-- Card kit for the ledger window's card-and-bar look (1.5.0): cards,
-- captions, bars, segmented switches, icon boxes, tags, tiles and the line
-- icons in Media\Icons.tga. Views lay these out themselves with explicit
-- sizes, so nothing has to wait for the game's layout pass.
local _, ns = ...
local UI = ns.UI
local W = UI.W
local C = {}
UI.C = C

local FLAT = "Interface\\Buttons\\WHITE8x8"
local ATLAS = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icons"
local A = W.ACCENT

-- Colors (r, g, b).
C.GOLD = { 0.84, 0.66, 0.24 }   -- gold, money in
C.COST = { 0.78, 0.35, 0.31 }   -- money out
C.KEPT = { 0.36, 0.77, 0.42 }
C.ITEMS = { 0.36, 0.56, 0.78 }  -- items in bags
C.BANK = { 0.48, 0.44, 0.72 }   -- items in banks
C.ICON = { 0.8, 0.73, 0.56 }    -- line icons
C.LABEL = { 0.62, 0.62, 0.66 }  -- captions
C.SUB = { 0.6, 0.6, 0.64 }      -- lines under a value
C.DIM = { 0.46, 0.46, 0.5 }
C.TEXT = { 0.92, 0.92, 0.93 }
C.BLUE = { 0.47, 0.68, 0.88 }
C.GREY = { 0.72, 0.72, 0.75 }

function C.Hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end
C.SEP = "  " .. C.Hex(C.DIM) .. "·|r  "

-- A caption in capitals: parts joined with dots; a part given as { text }
-- is dimmed, e.g. C.Caption("Lifetime", name, { "since Dec 10" }).
function C.Caption(...)
  local out = {}
  for i = 1, select("#", ...) do
    local p = select(i, ...)
    if type(p) == "table" then
      if p[1] and p[1] ~= "" then out[#out + 1] = C.Hex(C.DIM) .. p[1]:upper() .. "|r" end
    elseif p and p ~= "" then
      out[#out + 1] = p:upper()
    end
  end
  return table.concat(out, C.SEP)
end

-- "2026-12-10" -> "Dec 10, 2026"; "2026-12" -> "December 2026".
local function stamp(key, day)
  local y, m, d = tostring(key or ""):match("^(%d+)-(%d+)-?(%d*)")
  if not y then return key or "" end
  local t = time({ year = tonumber(y), month = tonumber(m), day = tonumber(d) or 1, hour = 12 })
  if day then return date("%b ", t) .. tonumber(d) .. date(", %Y", t) end
  return date("%B %Y", t)
end
function C.DayText(key) return stamp(key, true) end
function C.MonthText(key) return stamp(key, false) end

-- Width of a font string's text, with a guess when the game cannot tell yet.
function C.TextWidth(fs, guess)
  local w = fs.GetUnboundedStringWidth and tonumber((fs:GetUnboundedStringWidth())) or tonumber((fs:GetStringWidth()))
  if not w or w <= 0 then return guess or 60 end
  return w
end

---------------------------------------------------------------------------
-- Line icons: 8 x 8 cells of 32 pixels, white, tinted in the game.
---------------------------------------------------------------------------
local ICONS = {}
for i, name in ipairs({
  "vendor", "mail", "quest", "other", "trade", "loot", "gavel", "refund",
  "book", "flight", "deposit", "repair", "calendar", "anvil", "pick", "door",
  "chart", "chev", "search", "bag", "bank", "coins", "skull", "potion",
  "paw", "sword", "swords", "banner", "ankh", "more", "person", "cancel",
  "star", "map", "clock", "down", "up", "globe", "shield", "grave",
  "chat", "boot", "back", "cart", "check", "fish", "leaf", "note",
  "spark", "hourglass", "box",
}) do ICONS[name] = i - 1 end
C.ICONS = ICONS

-- down = true turns the icon a quarter to the right (a chevron then points down).
function C.SetIcon(tex, name, color, down)
  local i = ICONS[name] or ICONS.other
  local x0, y0 = (i % 8) / 8, math.floor(i / 8) / 8
  local x1, y1 = x0 + 1 / 8, y0 + 1 / 8
  tex:SetTexture(ATLAS)
  if down then
    tex:SetTexCoord(x0, y1, x1, y1, x0, y0, x1, y0)
  else
    tex:SetTexCoord(x0, x1, y0, y1)
  end
  local c = color or C.ICON
  tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
end

---------------------------------------------------------------------------
-- Cards
---------------------------------------------------------------------------
function C.PaintCard(f, hover)
  if hover then
    f:SetBackdropColor(1, 1, 1, 0.055)
    f:SetBackdropBorderColor(A[1], A[2], A[3], 0.45)
  else
    f:SetBackdropColor(1, 1, 1, 0.03)
    f:SetBackdropBorderColor(1, 1, 1, 0.08)
  end
end

-- A card; with button = true it lights up under the mouse and can be clicked.
function C.Card(parent, button)
  local f = CreateFrame(button and "Button" or "Frame", nil, parent, "BackdropTemplate")
  W.Box(f)
  C.PaintCard(f)
  if button then
    f:SetScript("OnEnter", function(self)
      C.PaintCard(self, true)
      if self.OnHover then self:OnHover(true) end
    end)
    f:SetScript("OnLeave", function(self)
      C.PaintCard(self)
      if self.OnHover then self:OnHover(false) end
      GameTooltip:Hide()
    end)
  end
  return f
end

function C.Label(parent, size)
  return W.Text(parent, size or 10, C.LABEL[1], C.LABEL[2], C.LABEL[3])
end

-- A thin divider line.
function C.Line(parent, vertical)
  local t = W.Flat(parent, "BORDER", 1, 1, 1, 0.07)
  if vertical then t:SetWidth(1) else t:SetHeight(1) end
  return t
end

-- A wrapped paragraph; Fit(width) sets the width and returns the height.
function C.Para(parent, size, color)
  local c = color or C.SUB
  local fs = W.Text(parent, size or 11, c[1], c[2], c[3])
  fs:SetWordWrap(true)
  fs:SetJustifyV("TOP")
  if fs.SetSpacing then fs:SetSpacing(2) end
  function fs.Fit(width)
    fs:SetWidth(width)
    return tonumber((fs:GetStringHeight())) or 14
  end
  return fs
end

---------------------------------------------------------------------------
-- Bars: Set(width, { { fraction, color, alpha }, ... }) fills left to right.
---------------------------------------------------------------------------
function C.Bar(parent, height)
  local b = CreateFrame("Frame", nil, parent)
  b.h = height or 6
  b:SetHeight(b.h)
  b.track = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.06)
  b.track:SetAllPoints()
  b.parts = {}
  function b.Set(_, width, parts)
    width = math.max(math.floor(width + 0.5), 1)
    b:SetWidth(width)
    local x = 0
    for i, p in ipairs(parts) do
      local t = b.parts[i]
      if not t then
        t = b:CreateTexture(nil, "ARTWORK")
        t:SetTexture(FLAT)
        b.parts[i] = t
      end
      local f = math.max(math.min(p[1] or 0, 1), 0)
      local pw = math.floor(width * f + 0.5)
      if f > 0 and pw < 2 then pw = 2 end
      if x + pw > width then pw = width - x end
      if pw >= 1 then
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", b, "TOPLEFT", x, 0)
        t:SetSize(pw, b.h)
        t:SetVertexColor(p[2][1], p[2][2], p[2][3], p[3] or 1)
        t:Show()
        x = x + pw
      else
        t:Hide()
      end
    end
    for i = #parts + 1, #b.parts do b.parts[i]:Hide() end
  end
  return b
end

-- A color swatch with a text after it; Set returns the width.
function C.Legend(parent, size)
  local f = CreateFrame("Frame", nil, parent)
  f.sw = W.Flat(f, "ARTWORK", 1, 1, 1, 1)
  f.sw:SetSize(8, 8)
  f.sw:SetPoint("LEFT", 0, 0)
  f.text = W.Text(f, size or 11, 0.7, 0.7, 0.74)
  f.text:SetPoint("LEFT", f.sw, "RIGHT", 6, 0)
  function f.Set(_, color, text)
    f.sw:SetVertexColor(color[1], color[2], color[3], 1)
    f.text:SetText(text)
    local w = 14 + C.TextWidth(f.text, 50)
    f:SetSize(w, 14)
    f.width = w
    return w
  end
  return f
end

---------------------------------------------------------------------------
-- Segmented switch: items { { value, label }, ... }; get() returns the value
-- that is on, set(value) is called on a click.
---------------------------------------------------------------------------
function C.Switch(parent, items, get, set)
  local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  W.Box(f)
  f:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
  f:SetBackdropBorderColor(1, 1, 1, 0.12)
  f.buttons = {}
  local H = 22
  local function paint()
    local v = get()
    for _, b in ipairs(f.buttons) do
      local on = b.value == v
      b.on:SetShown(on)
      if on then b.text:SetTextColor(0.96, 0.8, 0.5) else b.text:SetTextColor(0.66, 0.66, 0.69) end
    end
  end
  local x = 1
  for i, it in ipairs(items) do
    if i > 1 then
      local sep = W.Flat(f, "BORDER", 1, 1, 1, 0.12)
      sep:SetSize(1, H)
      sep:SetPoint("TOPLEFT", f, "TOPLEFT", x, -1)
      x = x + 1
    end
    local b = CreateFrame("Button", nil, f)
    b.value = it[1]
    b.on = W.Flat(b, "BACKGROUND", A[1], A[2], A[3], 0.16)
    b.on:SetAllPoints()
    b.text = W.Text(b, 11, 0.66, 0.66, 0.69, "CENTER")
    b.text:SetPoint("CENTER", 0, 0)
    b.text:SetText(it[2])
    local bw = math.floor(math.max(C.TextWidth(b.text, 50) + 20, 40) + 0.5)
    b:SetSize(bw, H)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -1)
    x = x + bw
    b:SetScript("OnClick", function(self)
      set(self.value)
      paint()
    end)
    b:SetScript("OnEnter", function(self) if get() ~= self.value then self.text:SetTextColor(1, 1, 1) end end)
    b:SetScript("OnLeave", paint)
    f.buttons[i] = b
  end
  f.width = x + 1
  f:SetSize(f.width, H + 2)
  f.Refresh = paint
  paint()
  return f
end

---------------------------------------------------------------------------
-- Icon box: SetIcon(name) for a line icon, SetGameIcon(path) for a game icon.
---------------------------------------------------------------------------
function C.IconBox(parent, size, iconSize)
  local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  W.Box(f)
  f:SetBackdropColor(1, 1, 1, 0.04)
  f:SetBackdropBorderColor(1, 1, 1, 0.1)
  f:SetSize(size, size)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetPoint("CENTER", 0, 0)
  local small = iconSize or math.floor(size * 0.62 + 0.5)
  function f.SetIcon(_, name, color)
    C.SetIcon(f.icon, name, color)
    f.icon:SetSize(small, small)
  end
  -- A game icon fills the box; returns false when the game has no such file.
  function f.SetGameIcon(_, path, coords)
    local ok = f.icon:SetTexture(path)
    if coords then f.icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    else f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    f.icon:SetVertexColor(1, 1, 1, 1)
    f.icon:SetSize(size - 2, size - 2)
    return ok ~= false
  end
  return f
end

-- A small tag, such as "you" or "bank alt"; Set returns the width.
function C.Tag(parent)
  local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  W.Box(f)
  f.text = W.Text(f, 10, 0.75, 0.75, 0.78, "CENTER")
  f.text:SetPoint("CENTER", 0, 0)
  function f.Set(_, text, color)
    local c = color or C.GREY
    f.text:SetText(text)
    f.text:SetTextColor(c[1], c[2], c[3])
    f:SetBackdropColor(c[1], c[2], c[3], 0.07)
    f:SetBackdropBorderColor(c[1], c[2], c[3], 0.28)
    local w = math.floor(C.TextWidth(f.text, 30) + 14 + 0.5)
    f:SetSize(w, 18)
    f.width = w
    return w
  end
  return f
end

-- A chip: dim label and a value, such as "Today  +2g 94s"; Set returns the width.
function C.Chip(parent)
  local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  W.Box(f)
  f:SetBackdropColor(1, 1, 1, 0.035)
  f:SetBackdropBorderColor(1, 1, 1, 0.1)
  f.label = W.Text(f, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  f.label:SetPoint("LEFT", 9, 0)
  f.value = W.Text(f, 11, C.TEXT[1], C.TEXT[2], C.TEXT[3])
  f.value:SetPoint("LEFT", f.label, "RIGHT", 7, 0)
  function f.Set(_, label, value)
    f.label:SetText(label)
    f.value:SetText(value)
    local w = math.floor(9 + C.TextWidth(f.label, 40) + 7 + C.TextWidth(f.value, 60) + 9 + 0.5)
    f:SetSize(w, 24)
    f.width = w
    return w
  end
  return f
end

---------------------------------------------------------------------------
-- Tile: caption, a big value, a line under it and an icon box at the top
-- right. Height 74.
---------------------------------------------------------------------------
C.TILE_H = 74
function C.Tile(parent)
  local f = C.Card(parent)
  f:EnableMouse(true)
  f.box = C.IconBox(f, 22)
  f.box:SetPoint("TOPRIGHT", f, "TOPRIGHT", -9, -9)
  f.label = C.Label(f)
  -- Two anchors on the same edge, so the width is fixed and the height free.
  f.label:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
  f.label:SetPoint("TOPRIGHT", f.box, "TOPLEFT", -6, -3)
  f.value = W.Text(f, 17, 1, 1, 1)
  f.value:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -31)
  f.value:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -31)
  f.sub = W.Text(f, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  f.sub:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -54)
  f.sub:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -54)
  -- tip: a function that fills GameTooltip
  f:SetScript("OnEnter", function(self)
    if not self.tip then return end
    C.PaintCard(self, true)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    self.tip(GameTooltip)
    GameTooltip:Show()
  end)
  f:SetScript("OnLeave", function(self)
    C.PaintCard(self)
    GameTooltip:Hide()
  end)
  function f.Set(_, d)
    f.label:SetText((d.label or ""):upper())
    f.value:SetText(d.value or "")
    f.sub:SetText(d.sub or "")
    f.box:SetIcon(d.icon or "chart")
    f.tip = d.tip
  end
  return f
end

-- Columns that fit: at least minW wide each, between lo and hi of them.
function C.Columns(width, minW, gap, lo, hi)
  local n = math.floor((width + gap) / (minW + gap))
  return math.max(lo or 1, math.min(hi or n, n))
end

---------------------------------------------------------------------------
-- Breakdown card: a caption and total, then one row per entry with an icon,
-- the name, a bar scaled to the biggest entry, its share and the amount.
-- Set(width, caption, totalText, entries, emptyText) returns the height;
-- entries are { icon, name, value, text (optional) }.
---------------------------------------------------------------------------
local ROW = 30
function C.Breakdown(parent, color)
  local f = C.Card(parent)
  f.color = color
  f.caption = C.Label(f)
  f.caption:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -13)
  f.total = W.Text(f, 13, 1, 1, 1, "RIGHT")
  f.total:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -11)
  f.caption:SetPoint("TOPRIGHT", f.total, "TOPLEFT", -8, -2)
  f.line = C.Line(f)
  f.line:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -34)
  f.line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -34)
  f.empty = W.Text(f, 12, C.DIM[1], C.DIM[2], C.DIM[3])
  f.rows = {}
  local function row(i)
    local r = f.rows[i]
    if r then return r end
    r = CreateFrame("Frame", nil, f)
    r.box = C.IconBox(r, 24)
    r.box:SetPoint("TOPLEFT", r, "TOPLEFT", 14, -3)
    r.name = W.Text(r, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3])
    r.bar = C.Bar(r, 4)
    r.pct = W.Text(r, 11, C.SUB[1], C.SUB[2], C.SUB[3], "RIGHT")
    r.amt = W.Text(r, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3], "RIGHT")
    f.rows[i] = r
    return r
  end
  function f.Set(_, width, caption, totalText, entries, emptyText)
    f:SetWidth(width)
    f.caption:SetText(C.Caption(caption))
    f.total:SetText(totalText or "")
    local max, sum = 0, 0
    for _, e in ipairs(entries) do
      if e.value > max then max = e.value end
      sum = sum + e.value
    end
    local amtW, pctW = 84, 34
    local x0 = 14 + 24 + 10
    local barW = math.max(width - x0 - 8 - pctW - 8 - amtW - 14, 30)
    local y = 40
    for i, e in ipairs(entries) do
      local r = row(i)
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
      r:SetSize(width, ROW)
      r.box:SetIcon(e.icon or "other")
      r.name:ClearAllPoints()
      r.name:SetPoint("TOPLEFT", r, "TOPLEFT", x0, -4)
      r.name:SetWidth(barW)
      r.name:SetText(e.name or "")
      r.bar:ClearAllPoints()
      r.bar:SetPoint("TOPLEFT", r, "TOPLEFT", x0, -20)
      r.bar:Set(barW, { { max > 0 and e.value / max or 0, f.color } })
      local share = sum > 0 and e.value * 100 / sum or 0
      r.pct:ClearAllPoints()
      r.pct:SetPoint("RIGHT", r, "LEFT", x0 + barW + 8 + pctW, 1)
      r.pct:SetWidth(pctW)
      r.pct:SetText(share >= 1 and (math.floor(share + 0.5) .. "%") or (share > 0 and "<1%" or ""))
      r.amt:ClearAllPoints()
      r.amt:SetPoint("RIGHT", r, "RIGHT", -14, 1)
      r.amt:SetWidth(amtW)
      r.amt:SetText(e.text or ns.FormatCoins(e.value))
      r:Show()
      y = y + ROW
    end
    for i = #entries + 1, #f.rows do f.rows[i]:Hide() end
    if #entries == 0 then
      f.empty:ClearAllPoints()
      f.empty:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -y - 4)
      f.empty:SetText(emptyText or "Nothing yet.")
      f.empty:Show()
      y = y + 26
    else
      f.empty:Hide()
    end
    local h = y + 8
    f:SetHeight(h)
    return h
  end
  return f
end

---------------------------------------------------------------------------
-- Search box with a magnifier; onChange(text) gets the trimmed, lower-case text.
---------------------------------------------------------------------------
function C.Search(parent, width, hintText, onChange)
  local box = CreateFrame("EditBox", nil, parent)
  box:SetSize(width, 24)
  W.Box(box)
  box:SetBackdropColor(0.04, 0.04, 0.05, 0.8)
  box:SetFontObject(GameFontHighlightSmall)
  box:SetTextInsets(24, 8, 0, 0)
  box:SetAutoFocus(false)
  local mag = box:CreateTexture(nil, "OVERLAY")
  mag:SetSize(14, 14)
  mag:SetPoint("LEFT", box, "LEFT", 6, 0)
  C.SetIcon(mag, "search", { 0.5, 0.5, 0.55 })
  local hint = W.Text(box, 11, 0.48, 0.48, 0.52)
  hint:SetPoint("LEFT", box, "LEFT", 24, 0)
  hint:SetPoint("RIGHT", box, "RIGHT", -8, 0)
  hint:SetText(hintText)
  box:SetScript("OnTextChanged", function(self)
    local t = self:GetText() or ""
    hint:SetShown(t == "")
    onChange((t:lower():gsub("^%s+", ""):gsub("%s+$", "")))
  end)
  box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(A[1], A[2], A[3], 0.9) end)
  box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
  return box
end

-- Pooled children: pool(i) returns the i-th, made by make() the first time;
-- pool.HideFrom(n) hides the rest.
function C.Pool(make)
  local list = {}
  local p = setmetatable({}, { __call = function(_, i)
    if not list[i] then list[i] = make(i) end
    return list[i]
  end })
  function p.HideFrom(n) for i = n, #list do list[i]:Hide() end end
  p.list = list
  return p
end
