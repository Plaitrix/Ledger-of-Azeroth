-- Card kit for the ledger window's card-and-bar look (1.5.0): cards,
-- captions, bars, segmented switches, icon boxes, tags, tiles and the line
-- icons in Media\Icons.tga. Views lay these out themselves with explicit
-- sizes, so nothing has to wait for the game's layout pass.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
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
  if f.selected then
    f:SetBackdropColor(A[1], A[2], A[3], hover and 0.1 or 0.07)
    f:SetBackdropBorderColor(A[1], A[2], A[3], 0.7)
  elseif hover then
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
  W.Box(f, nil, "card")
  f.selected = false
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

-- Mark a card as the picked one (accent border).
function C.Select(f, on)
  f.selected = on and true or false
  C.PaintCard(f)
end

-- Tooltips for frames that carry tipTitle and tipText.
function C.TipEnter(self)
  if not self.tipTitle then return end
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:AddLine(self.tipTitle, 1, 0.82, 0)
  if self.tipText then GameTooltip:AddLine(self.tipText, 1, 1, 1, true) end
  GameTooltip:Show()
end
function C.TipLeave() GameTooltip:Hide() end
function C.TipFrame(parent)
  local t = CreateFrame("Frame", nil, parent)
  t:EnableMouse(true)
  t.tipTitle, t.tipText = false, false
  t:SetScript("OnEnter", C.TipEnter)
  t:SetScript("OnLeave", C.TipLeave)
  return t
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
      if on then b.text:SetTextColor(A[1], A[2], A[3]) else b.text:SetTextColor(0.66, 0.66, 0.69) end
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
  W.Box(f, nil, "inset")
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
  W.Box(f, nil, "inset")
  f.text = W.Text(f, 10, 0.75, 0.75, 0.78, "CENTER")
  f.text:SetPoint("CENTER", 0, 0)
  function f.Set(_, text, color)
    local c = color or C.GREY
    f.text:SetText(text)
    -- A tag color can sit too close to a theme's card (red on blue): blend it
    -- toward the theme's text color until it reads.
    local T = ns.Theme
    if T and T.Contrast and T.BackOf and T.C then
      local back = T.BackOf(f.text)
      local ink = T.C("text")
      local mix = c
      for i = 1, 6 do
        if not back or T.Contrast(mix, back) >= 4.5 then break end
        local k = i / 6
        mix = { c[1] + (ink[1] - c[1]) * k, c[2] + (ink[2] - c[2]) * k, c[3] + (ink[3] - c[3]) * k }
      end
      c = mix
    end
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
  W.Box(f, nil, "inset")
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
function C.Tile(parent, button)
  local f = C.Card(parent, button)
  f:EnableMouse(true)
  f.tip = false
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
    if self.tip or button then C.PaintCard(self, true) end
    if not self.tip then return end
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
    f.tip = d.tip or false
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
  f.empty = C.Para(f, 12, C.DIM)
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
    f.caption:SetText(type(caption) == "table" and C.Caption(unpack(caption)) or C.Caption(caption))
    f.total:SetText(totalText or "")
    local max, sum = 0, 0
    for _, e in ipairs(entries) do
      if e.value > max then max = e.value end
      sum = sum + e.value
    end
    local amtW, pctW = 84, 34
    for _, e in ipairs(entries) do if e.side then pctW = 64 break end end
    local x0 = 14 + 24 + 10
    local barW = math.max(width - x0 - 8 - pctW - 8 - amtW - 14, 30)
    local y = 40
    for i, e in ipairs(entries) do
      local r = row(i)
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
      r:SetSize(width, ROW)
      if e.gameIcon then r.box:SetGameIcon(e.gameIcon) else r.box:SetIcon(e.icon or "other", e.iconColor) end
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
      r.pct:SetText(e.side or (share >= 1 and (math.floor(share + 0.5) .. "%") or (share > 0 and "<1%" or "")))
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
      y = y + math.max(f.empty.Fit(width - 28) + 12, 26)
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
  ns.Theme.Edit(box)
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

---------------------------------------------------------------------------
-- Money by category: icons, sorted entries for a breakdown card, and what
-- the totals leave out.
---------------------------------------------------------------------------
C.CAT_ICON = {
  loot = "loot", vendor = "vendor", ahsale = "gavel", repair = "repair", mail = "mail", auction = "gavel",
  ahdeposit = "deposit", ahrefund = "refund", ahbuy = "cart", ahcancel = "cancel", transfer = "trade",
  taxi = "flight", trainer = "book", trade = "trade", quest = "quest", other = "other",
}

-- { [category] = copper } -> { { cat, value, icon, name }, ... }, biggest first.
function C.MoneyEntries(map)
  local arr = {}
  for cat, v in pairs(map or {}) do
    if v > 0 then
      arr[#arr + 1] = { cat = cat, value = v, icon = C.CAT_ICON[cat] or "other", name = ns.Ledger.CATEGORY_NAMES[cat] or cat }
    end
  end
  table.sort(arr, function(a, b)
    if a.value ~= b.value then return a.value > b.value end
    return a.cat < b.cat
  end)
  return arr
end

-- "Not counted: the auction house cut of ..." for a Ledger totals table, or nil.
function C.NotCounted(t)
  local notes = {}
  local cut = t.notes and t.notes.ahcut or 0
  if cut > 0 then notes[#notes + 1] = "the auction house cut of " .. ns.FormatCoins(cut) .. ", taken before the sale money reached you" end
  local moved = math.max(t.notes and t.notes.transferIn or 0, t.notes and t.notes.transferOut or 0)
  if moved > 0 then notes[#notes + 1] = ns.FormatCoins(moved) .. " moved between your own characters" end
  if #notes == 0 then return nil end
  return "Not counted: " .. table.concat(notes, ", and ") .. "."
end

-- "biggest: Vendor, 34%" for the first of MoneyEntries, or the empty text.
function C.Biggest(entries, total, emptyText)
  local e = entries[1]
  if not e or not total or total <= 0 then return emptyText or "nothing yet" end
  local p = e.value * 100 / total
  return "biggest: " .. e.name .. ", " .. (p < 1 and "<1%" or (math.floor(p + 0.5) .. "%"))
end

---------------------------------------------------------------------------
-- Strip: a card with n columns of a caption, a big value and a line under
-- it, split by thin lines. Set(width, items, shares) returns the height.
-- items: { { label, value, sub, tip = function(tooltip) }, ... }
---------------------------------------------------------------------------
C.STRIP_H = 84
function C.Strip(parent, n)
  local f = C.Card(parent)
  f.cols = {}
  for i = 1, n do
    local col = CreateFrame("Frame", nil, f)
    col:EnableMouse(true)
    col.tip = false
    col.label = C.Label(col)
    col.label:SetPoint("TOPLEFT", col, "TOPLEFT", 0, -2)
    col.value = W.Text(col, 20, 1, 1, 1)
    col.value:SetPoint("TOPLEFT", col, "TOPLEFT", 0, -18)
    col.sub = W.Text(col, 11, C.SUB[1], C.SUB[2], C.SUB[3])
    col.sub:SetPoint("TOPLEFT", col, "TOPLEFT", 0, -46)
    col.div = i > 1 and C.Line(f, true) or false
    col:SetScript("OnEnter", function(self)
      if not self.tip then return end
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      self.tip(GameTooltip)
      GameTooltip:Show()
    end)
    col:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.cols[i] = col
  end
  function f.Set(_, width, items, shares)
    f:SetWidth(width)
    local inner = width - 36
    local x = 18
    for i, col in ipairs(f.cols) do
      local d = items[i] or {}
      local cw = math.floor(inner * (shares and shares[i] or 1 / n))
      local pad = i > 1 and 18 or 0
      if col.div then
        col.div:ClearAllPoints()
        col.div:SetPoint("TOPLEFT", f, "TOPLEFT", x, -14)
        col.div:SetHeight(58)
      end
      col:ClearAllPoints()
      col:SetPoint("TOPLEFT", f, "TOPLEFT", x + pad, -12)
      col:SetSize(math.max(cw - pad - 4, 10), 60)
      col.label:SetWidth(math.max(cw - pad - 4, 10))
      col.value:SetWidth(math.max(cw - pad - 4, 10))
      col.sub:SetWidth(math.max(cw - pad - 4, 10))
      col.label:SetText((d[1] or ""):upper())
      col.value:SetText(d[2] or "")
      col.sub:SetText(d[3] or "")
      col.tip = d.tip or false
      x = x + cw
    end
    f:SetHeight(C.STRIP_H)
    return C.STRIP_H
  end
  return f
end

---------------------------------------------------------------------------
-- Minis: n columns of a small label over a value, for inside a card.
-- Set(width, items) lays them out from the frame's top left and returns
-- the height. items: { { label, value, tipTitle, tipText }, ... }
---------------------------------------------------------------------------
C.MINI_H = 34
function C.Minis(parent, n)
  local f = CreateFrame("Frame", nil, parent)
  f.cols = {}
  for i = 1, n do
    local m = C.TipFrame(f)
    m.label = W.Text(m, 11, C.SUB[1], C.SUB[2], C.SUB[3])
    m.label:SetPoint("TOPLEFT", m, "TOPLEFT", 0, 0)
    m.value = W.Text(m, 14, 1, 1, 1)
    m.value:SetPoint("TOPLEFT", m, "TOPLEFT", 0, -17)
    f.cols[i] = m
  end
  function f.Set(_, width, items)
    local mw = math.floor(width / n)
    for i, m in ipairs(f.cols) do
      local d = items[i] or {}
      local cw = math.max(mw - 8, 10)
      m.label:SetText(d[1] or "")
      m.label:SetWidth(cw)
      m.value:SetText(d[2] or "")
      m.value:SetWidth(cw)
      m:SetSize(cw, C.MINI_H)
      m:ClearAllPoints()
      m:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) * mw, 0)
      m.tipTitle, m.tipText = d[3] or false, d[4] or false
    end
    f:SetSize(width, C.MINI_H)
    return C.MINI_H
  end
  return f
end

---------------------------------------------------------------------------
-- List card: a caption (and a dim note at the right), optional column
-- heads, and rows of an icon, a name with a dim line under it and values in
-- right-aligned columns. A row with an item link shows its tooltip, and
-- Shift-click puts the link in chat.
-- Set(width, d) returns the height. d = { caption = text or parts table,
--   note = text, cols = { { head, width }, ... }, rows = { row, ... },
--   empty = text, foot = text, emptyIcon = icon name,
--   emptyButton = { label, fn }, page = rows per page (0 = no pages) }
-- row = { icon = line icon name, gameIcon = texture, name, sub, vals = {},
--   link, tip = function(tooltip), onClick = function(mouseButton),
--   menu = { extra right-click menu entries }, noMenu = true }
-- A row with a link opens the item menu on right-click (UI/Menu.lua).
---------------------------------------------------------------------------
-- Sorting a list by a column (click its header): the value behind a shown
-- text. Coins (icons or g/s/c), 12.4k, 45%, x12 and plain numbers count as
-- numbers; anything else sorts as text.
local MULT = { k = 1e3, K = 1e3, m = 1e6, M = 1e6 }
local COINV = { g = 10000, s = 100, c = 1 }
function C.SortValue(v)
  if type(v) == "number" then return v end
  local s = tostring(v or "")
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  s = s:gsub("|T[^|]*GoldIcon[^|]*|t", "g"):gsub("|T[^|]*SilverIcon[^|]*|t", "s"):gsub("|T[^|]*CopperIcon[^|]*|t", "c")
  s = s:gsub("|T.-|t", ""):gsub("|A.-|a", "")
  local neg = s:find("^%s*%-") ~= nil
  local money, any = 0, false
  for num, mult, unit in s:gmatch("([%d,]+%.?%d*)([kKmM]?)%s?([gsc])%f[^%a]") do
    local n = tonumber((num:gsub(",", "")))
    if n then money = money + n * (MULT[mult] or 1) * COINV[unit] any = true end
  end
  if any then return neg and -money or money end
  local num, mult = s:match("([%d,]+%.?%d*)([kKmM]?)")
  local n = num and tonumber((num:gsub(",", "")))
  if n then n = n * (MULT[mult] or 1) return neg and -n or n end
  s = s:lower():gsub("^%s+", "")
  if s == "" then return nil end
  return s
end

-- One period for every tab (Combat, Stats, Sales insights): pick it on any
-- of them and the others follow. A tab without that period uses the next
-- longer one it has. supported = { "day", "week", ... }; own = the tab's
-- old choice, used until a shared one is picked.
local PERIOD_ORDER = { day = 1, week = 2, month = 3, year = 4, all = 5 }
function C.Period(supported, own)
  local want = ns.db.settings.period or own
  local best, bestRank, top, topRank = nil, 99, nil, 0
  for _, p in ipairs(supported) do
    local r = PERIOD_ORDER[p] or 5
    if p == want then return p end
    if r >= (PERIOD_ORDER[want] or 5) and r < bestRank then best, bestRank = p, r end
    if r > topRank then top, topRank = p, r end
  end
  return best or top
end
function C.SetPeriod(p) ns.db.settings.period = p end

local function sortState(key)
  local st = ns.db.settings
  st.listSort = st.listSort or {}
  return st.listSort, key
end

-- Rows sorted by column k (desc = biggest first); rows without a value last.
local function sortRows(rows, k, desc)
  local out, keyOf = {}, {}
  for i, r in ipairs(rows) do
    out[i] = r
    local v = r.sort and r.sort[k]
    if v == nil then v = C.SortValue(r.vals and r.vals[k]) end
    keyOf[r] = { v, i }
  end
  table.sort(out, function(a, b)
    local x, y = keyOf[a], keyOf[b]
    local va, vb = x[1], y[1]
    if va == nil or vb == nil then
      if va == vb then return x[2] < y[2] end
      return vb == nil
    end
    if type(va) ~= type(vb) then return type(va) == "number" end
    if va == vb then return x[2] < y[2] end
    if desc then return va > vb end
    return va < vb
  end)
  return out
end

-- Pages of long lists: which page each list is on (until /reload).
C.PAGE = 50
C.pageOf = {}
function C.TurnPage(key, by)
  if not key then return end
  C.pageOf[key] = math.max(1, (C.pageOf[key] or 1) + by)
  if ns.MainWindow and ns.MainWindow.Refresh then ns.MainWindow.Refresh() end
end

local function newListRow(card)
  local r = CreateFrame("Button", nil, card)
  r.d = false
  r.bg = W.Flat(r, "BACKGROUND", 1, 1, 1, 0.025)
  r.bg:SetAllPoints()
  r.box = C.IconBox(r, 22, 14)
  r.box:SetPoint("LEFT", r, "LEFT", 8, 0)
  r.name = W.Text(r, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3])
  r.sub = W.Text(r, 10, C.SUB[1], C.SUB[2], C.SUB[3])
  r.vals = {}
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  r:SetScript("OnEnter", function(self)
    self.bg:SetVertexColor(1, 1, 1, 0.065)
    local d = self.d
    if not d or not (d.link or d.tip) then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if d.link then GameTooltip:SetHyperlink(d.link) end
    if d.tip then d.tip(GameTooltip) end
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function(self)
    self.bg:SetVertexColor(1, 1, 1, 0.025)
    GameTooltip:Hide()
  end)
  r:SetScript("OnClick", function(self, button)
    local d = self.d
    if not d then return end
    if d.link and IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
      ChatEdit_InsertLink(d.link)
      return
    end
    -- Alt-click: watch the item on the HUD bar.
    if d.link and IsAltKeyDown and IsAltKeyDown() and ns.Tracker then
      local id = ns.ItemIDFromLink(d.link)
      local on = id and ns.Tracker.Toggle(id)
      if on ~= nil then ns.Print((on and "Watching " or "Stopped watching ") .. d.link .. (on and " on the HUD bar." or ".")) end
      if ns.MainWindow and ns.MainWindow.Refresh then ns.MainWindow.Refresh() end
      return
    end
    -- Right-click an item: a menu (link, watch, wish list, sell list,
    -- ignore), with the row's own actions (d.menu) at the end.
    if button == "RightButton" and d.link and ns.Menu and not d.noMenu then
      ns.Menu.ItemMenu(self, d.link, d.menu)
      return
    end
    if d.onClick then d.onClick(button) end
  end)
  return r
end

function C.List(parent)
  local f = C.Card(parent)
  f.cap = C.Label(f)
  f.cap:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -13)
  f.note = W.Text(f, 10, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT")
  f.note:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -13)
  f.line = C.Line(f)
  f.line:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -34)
  f.line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -34)
  f.heads = C.Pool(function() return W.Text(f, 10, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT") end)
  -- Click a column header to sort by it (biggest first, then smallest
  -- first, then back to the list's own order). Remembered per list.
  f.hbtns = C.Pool(function()
    local b = CreateFrame("Button", nil, f)
    b.arrow = f:CreateTexture(nil, "ARTWORK")
    b.arrow:SetSize(9, 9)
    b:SetScript("OnClick", function(self)
      local store, key = sortState(f.sortKey)
      if not key then return end
      local cur = store[key]
      if not cur or cur[1] ~= self.col then store[key] = { self.col, true }
      elseif cur[2] then store[key] = { self.col, false }
      else store[key] = nil end
      if ns.MainWindow and ns.MainWindow.Refresh then ns.MainWindow.Refresh() end
    end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText("Click to sort by this column")
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
  end)
  f.rows = C.Pool(function() return newListRow(f) end)
  f.empty = C.Para(f, 12, C.DIM)
  f.foot = C.Para(f, 11, C.DIM)
  -- An empty list can show a drawing (d.emptyIcon) and one button that
  -- starts the thing the list is waiting for (d.emptyButton = { label, fn }).
  f.emptyArt = f:CreateTexture(nil, "ARTWORK")
  f.emptyArt:SetSize(32, 32)
  f.emptyArt:Hide()
  f.emptyBtn, f.pager = false, false -- made when first needed
  -- Long lists come in pages (d.page rows each, C.PAGE when not given).
  local function pager()
    if f.pager then return f.pager end
    local p = CreateFrame("Frame", nil, f)
    p:SetHeight(22)
    p.text = W.Text(p, 11, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT")
    p.next = W.Button(p, 56, "Next", function() C.TurnPage(f.pageKey, 1) end)
    p.next:SetHeight(22)
    p.next:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    p.prev = W.Button(p, 76, "Previous", function() C.TurnPage(f.pageKey, -1) end)
    p.prev:SetHeight(22)
    p.prev:SetPoint("RIGHT", p.next, "LEFT", -6, 0)
    p.text:SetPoint("RIGHT", p.prev, "LEFT", -10, 0)
    f.pager = p
    return p
  end
  -- A caption that folds the list (d.onCaption, d.collapsed).
  f.capBtn = CreateFrame("Button", nil, f)
  f.capBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  f.capBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
  f.capBtn:SetHeight(33)
  f.capBtn.click = false
  f.capBtn:SetScript("OnClick", function(self) if self.click then self.click() end end)
  f.capBtn:SetScript("OnEnter", function() C.PaintCard(f, true) end)
  f.capBtn:SetScript("OnLeave", function() C.PaintCard(f) end)
  f.chev = f:CreateTexture(nil, "ARTWORK")
  f.chev:SetSize(12, 12)
  f.chev:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
  function f.Set(_, width, d)
    f:SetWidth(width)
    local cap = d.caption
    f.cap:SetText(type(cap) == "table" and C.Caption(unpack(cap)) or C.Caption(cap or ""))
    f.note:SetText(d.note or "")
    f.cap:ClearAllPoints()
    if d.onCaption then
      f.capBtn.click = d.onCaption
      f.capBtn:Show()
      C.SetIcon(f.chev, "chev", C.LABEL, not d.collapsed)
      f.chev:Show()
      f.cap:SetPoint("TOPLEFT", f, "TOPLEFT", 30, -13)
    else
      f.capBtn.click = false
      f.capBtn:Hide()
      f.chev:Hide()
      f.cap:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -13)
    end
    if d.collapsed then
      f.heads.HideFrom(1)
      f.rows.HideFrom(1)
      f.empty:Hide()
      f.foot:Hide()
      f.line:Hide()
      f.emptyArt:Hide()
      if f.emptyBtn then f.emptyBtn:Hide() end
      if f.pager then f.pager:Hide() end
      f:SetHeight(36)
      return 36
    end
    f.line:Show()
    local cols, rows = d.cols or {}, d.rows or {}
    -- Column x positions, from the right edge of a row.
    local inner = width - 20
    local right, xs = inner - 10, {}
    for i = #cols, 1, -1 do
      xs[i] = right
      right = right - cols[i][2] - 12
    end
    local y = 42
    local anyHead = false
    for i, c in ipairs(cols) do
      local h = f.heads(i)
      h:SetText((c[1] or ""):upper())
      h:SetWidth(c[2])
      h:ClearAllPoints()
      h:SetPoint("TOPRIGHT", f, "TOPLEFT", 10 + xs[i], -y)
      h:Show()
      if c[1] and c[1] ~= "" then anyHead = true end
    end
    f.heads.HideFrom(#cols + 1)
    -- Sort (d.sortKey, else the caption's text, names the list).
    local capText = ""
    if type(cap) == "table" then
      for _, part in ipairs(cap) do if type(part) == "string" then capText = capText .. part .. " " end end
    else
      capText = tostring(cap or "")
    end
    f.sortKey = d.noSort and nil or (d.sortKey or (capText ~= "" and capText:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%d", "#")) or nil)
    local sorted = f.sortKey and ns.db.settings.listSort and ns.db.settings.listSort[f.sortKey]
    if sorted and (not cols[sorted[1]] or #rows < 2) then sorted = nil end
    if sorted then rows = sortRows(rows, sorted[1], sorted[2]) end
    -- Pages: only this page's rows are drawn.
    local total, per = #rows, d.page or C.PAGE
    local page, pages = 1, 1
    f.pageKey = f.sortKey or capText
    if per > 0 and total > per then
      pages = math.ceil(total / per)
      page = math.max(1, math.min(C.pageOf[f.pageKey] or 1, pages))
      local cut = {}
      for i = (page - 1) * per + 1, math.min(page * per, total) do cut[#cut + 1] = rows[i] end
      rows = cut
    end
    local nb = 0
    if f.sortKey and anyHead and total > 1 then
      for i, c in ipairs(cols) do
        if c[1] and c[1] ~= "" then
          nb = nb + 1
          local b = f.hbtns(nb)
          local h = f.heads(i)
          b.col = i
          b:ClearAllPoints()
          b:SetPoint("TOPRIGHT", h, "TOPRIGHT", 2, 3)
          b:SetSize(c[2] + 4, 16)
          b.arrow:ClearAllPoints()
          local on = sorted and sorted[1] == i
          if on then
            local tw = tonumber((h:GetStringWidth())) or 20
            b.arrow:SetPoint("RIGHT", h, "RIGHT", -tw - 3, 0)
            C.SetIcon(b.arrow, "chev", C.LABEL, sorted[2])
            b.arrow:Show()
          else
            b.arrow:Hide()
          end
          b:Show()
        end
      end
    end
    for i = nb + 1, #f.hbtns.list do f.hbtns.list[i].arrow:Hide() end
    f.hbtns.HideFrom(nb + 1)
    if anyHead and #rows > 0 then y = y + 16 else for i = 1, #cols do f.heads(i):Hide() end end
    local two = false
    for _, r in ipairs(rows) do if r.sub and r.sub ~= "" then two = true break end end
    local rh = two and 38 or 28
    for i, d2 in ipairs(rows) do
      local r = f.rows(i)
      r.d = d2
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -y)
      r:SetSize(inner, rh)
      local x0 = 10
      if d2.gameIcon then
        r.box:SetGameIcon(d2.gameIcon, d2.coords)
        r.box:Show()
        x0 = 40
      elseif d2.icon then
        r.box:SetIcon(d2.icon, d2.iconColor)
        r.box:Show()
        x0 = 40
      else
        r.box:Hide()
      end
      local nameW = math.max(right - x0 - 4, 40)
      r.name:ClearAllPoints()
      r.sub:ClearAllPoints()
      r.name:SetWidth(nameW)
      r.name:SetText(d2.name or "")
      if two then
        r.name:SetPoint("TOPLEFT", r, "TOPLEFT", x0, -5)
        r.sub:SetPoint("TOPLEFT", r, "TOPLEFT", x0, -21)
        r.sub:SetWidth(nameW)
        r.sub:SetText(d2.sub or "")
        r.sub:Show()
      else
        r.name:SetPoint("LEFT", r, "LEFT", x0, 0)
        r.sub:Hide()
      end
      local vals = d2.vals or {}
      for k = 1, math.max(#cols, #r.vals) do
        local v = r.vals[k]
        if not v and k <= #cols then
          v = W.Text(r, 12, C.TEXT[1], C.TEXT[2], C.TEXT[3], "RIGHT")
          r.vals[k] = v
        end
        if v then
          if k <= #cols then
            v:ClearAllPoints()
            v:SetPoint("RIGHT", r, "LEFT", xs[k], 0)
            v:SetWidth(cols[k][2])
            v:SetText(vals[k] or "")
            v:Show()
          else
            v:Hide()
          end
        end
      end
      r:Show()
      y = y + rh + 2
    end
    f.rows.HideFrom(#rows + 1)
    if pages > 1 then
      local p = pager()
      p:ClearAllPoints()
      p:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -(y + 4))
      p:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -(y + 4))
      p.text:SetText(((page - 1) * per + 1) .. " to " .. math.min(page * per, total) .. " of " .. total)
      p.prev:SetAlpha(page > 1 and 1 or 0.35)
      p.prev:EnableMouse(page > 1)
      p.next:SetAlpha(page < pages and 1 or 0.35)
      p.next:EnableMouse(page < pages)
      p:Show()
      y = y + 30
    elseif f.pager then
      f.pager:Hide()
    end
    if #rows == 0 then
      local x, artH = 14, 0
      if d.emptyIcon then
        C.SetIcon(f.emptyArt, d.emptyIcon, C.DIM)
        f.emptyArt:SetAlpha(0.7)
        f.emptyArt:ClearAllPoints()
        f.emptyArt:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -(y + 2))
        f.emptyArt:Show()
        x, artH = 60, 38
      else
        f.emptyArt:Hide()
      end
      f.empty:SetText(d.empty or "Nothing here yet.")
      f.empty:ClearAllPoints()
      f.empty:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + (artH > 0 and 4 or 0)))
      local th = f.empty.Fit(width - 14 - x) + (artH > 0 and 4 or 0)
      f.empty:Show()
      local eb = d.emptyButton
      if eb then
        if not f.emptyBtn then
          f.emptyBtn = W.Button(f, 120, "", function(self) if self.fn then self.fn() end end, true)
          f.emptyBtn:SetHeight(24)
        end
        local b = f.emptyBtn
        b.fn = eb[2]
        b.text:SetText(eb[1])
        b:SetWidth(math.max(90, C.TextWidth(b.text, #eb[1] * 7) + 24))
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -(y + th + 6))
        b:Show()
        th = th + 6 + 24
      elseif f.emptyBtn then
        f.emptyBtn:Hide()
      end
      y = y + math.max(th, artH) + 4
    else
      f.empty:Hide()
      f.emptyArt:Hide()
      if f.emptyBtn then f.emptyBtn:Hide() end
    end
    if d.foot then
      f.foot:SetText(d.foot)
      f.foot:ClearAllPoints()
      f.foot:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -(y + 6))
      y = y + 6 + f.foot.Fit(width - 28)
      f.foot:Show()
    else
      f.foot:Hide()
    end
    local h = y + 10
    f:SetHeight(h)
    return h
  end
  return f
end
