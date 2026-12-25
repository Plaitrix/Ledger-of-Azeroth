-- Options > Appearance: pick a theme from the gallery, change any part of it
-- (colors, fonts, corners, borders, art, glow, sidebar style), make text
-- larger or easier to read, and save or share the result.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local W = UI.W
local T = ns.Theme
local TE = {}
ns.ThemeEditor = TE

local FLAT = "Interface\\Buttons\\WHITE8x8"

local function plain(parent, layer, c, a)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  t:SetTexture(FLAT)
  t:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1)
  return t
end

---------------------------------------------------------------------------
-- Gallery: one tile per template, drawn in that template's own colors.
---------------------------------------------------------------------------
local tiles = {}

local function drawTile(tile, th)
  local c = th.color
  local function col(k) return c[k] or T.C(k) end
  -- A tiny window: sidebar with three rows, a header and two cards.
  local win = tile.win
  win.bg:SetVertexColor(col("window")[1], col("window")[2], col("window")[3], 1)
  local wb = col("windowBorder")
  for _, l in ipairs(win.edges) do l:SetVertexColor(wb[1], wb[2], wb[3], math.max(wb[4] or 1, 0.3)) end
  local sb = col("sidebar")
  win.side:SetVertexColor(sb[1], sb[2], sb[3], math.max(sb[4] or 1, 0.5))
  local a = col("accent")
  win.pill:SetVertexColor(a[1], a[2], a[3], (th.nav == "slant" or th.nav == "fill") and (th.nav == "fill" and 0.35 or 1) or 0.9)
  win.pill:SetWidth(th.nav == "bar" and 2 or 30)
  for i, r in ipairs(win.rows) do
    local t = col(i == 1 and "title" or "label")
    r:SetVertexColor(t[1], t[2], t[3], i == 1 and 0.9 or 0.5)
  end
  for _, cd in ipairs(win.cards) do
    local cc, cb = col("card"), col("cardBorder")
    cd.f:SetVertexColor(cc[1], cc[2], cc[3], math.max(cc[4] or 1, 0.08))
    cd.v:SetVertexColor(col("gold")[1], col("gold")[2], col("gold")[3], 1)
    cd.l:SetVertexColor(cb[1], cb[2], cb[3], math.max(cb[4] or 1, 0.2))
  end
  local ti = col("title")
  win.head:SetVertexColor(ti[1], ti[2], ti[3], 0.95)
  -- Name in the template's display font.
  local key = th.font.display
  local px = T.THIN[key] and 17 or 15
  tile.name:SetFont(T.FontPath(key), px, "")
  if not tile.name:GetFont() then tile.name:SetFont(STANDARD_TEXT_FONT, px, "") end
  tile.name:SetTextColor(1, 1, 1)
  tile.name:SetText(th.font.upper and th.name:upper() or th.name)
  tile.desc:SetText(th.desc or "")
end

local function newTile(parent, tp)
  local tile = CreateFrame("Button", nil, parent)
  W.Box(tile, nil, "card")
  tile.id = tp.id
  local win = CreateFrame("Frame", nil, tile)
  win:SetPoint("TOPLEFT", 10, -10)
  win:SetPoint("TOPRIGHT", -10, -10)
  win:SetHeight(84)
  tile.win = win
  win.bg = plain(win, "BACKGROUND", { 0, 0, 0 })
  win.bg:SetAllPoints()
  win.edges = {}
  for i, pts in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 1 }, { "TOPLEFT", "BOTTOMLEFT", 1, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 } }) do
    local l = plain(win, "BORDER", { 1, 1, 1 })
    l:SetPoint(pts[1]) l:SetPoint(pts[2])
    if pts[3] == 1 then l:SetWidth(1) else l:SetHeight(1) end
    win.edges[i] = l
  end
  win.side = plain(win, "BORDER", { 0, 0, 0 })
  win.side:SetPoint("TOPLEFT", 1, -1) win.side:SetPoint("BOTTOMLEFT", 1, 1) win.side:SetWidth(46)
  win.pill = plain(win, "ARTWORK", { 1, 1, 1 })
  win.pill:SetPoint("TOPLEFT", 6, -14) win.pill:SetHeight(8)
  win.rows = {}
  for i = 1, 4 do
    local r = plain(win, "OVERLAY", { 1, 1, 1 })
    r:SetSize(i == 1 and 22 or 26, 3)
    r:SetPoint("TOPLEFT", 12, -16 - (i - 1) * 14 - (i > 1 and 0 or 1))
    win.rows[i] = r
  end
  win.head = plain(win, "ARTWORK", { 1, 1, 1 })
  win.head:SetSize(52, 6)
  win.head:SetPoint("TOPLEFT", 58, -10)
  win.cards = {}
  for i = 1, 2 do
    local cd = {}
    cd.f = plain(win, "ARTWORK", { 1, 1, 1 })
    cd.f:SetPoint("TOPLEFT", 58 + (i - 1) * 0, -24 - (i - 1) * 28)
    cd.f:SetPoint("RIGHT", win, "RIGHT", -8, 0)
    cd.f:SetHeight(24)
    cd.l = plain(win, "OVERLAY", { 1, 1, 1 })
    cd.l:SetPoint("BOTTOMLEFT", cd.f, "BOTTOMLEFT") cd.l:SetPoint("BOTTOMRIGHT", cd.f, "BOTTOMRIGHT") cd.l:SetHeight(1)
    cd.v = plain(win, "OVERLAY", { 1, 1, 1 })
    cd.v:SetSize(i == 1 and 40 or 26, 5)
    cd.v:SetPoint("LEFT", cd.f, "LEFT", 8, 0)
    win.cards[i] = cd
  end
  tile.name = tile:CreateFontString(nil, "OVERLAY")
  tile.name:SetFont(STANDARD_TEXT_FONT, 14, "")
  tile.name:SetPoint("TOPLEFT", win, "BOTTOMLEFT", 0, -10)
  tile.name:SetPoint("RIGHT", tile, "RIGHT", -10, 0)
  tile.name:SetJustifyH("LEFT")
  T.TextColors(tile.name)
  tile.name:SetTextColor(1, 1, 1)
  tile.desc = W.Text(tile, 11, 0.7, 0.7, 0.72)
  tile.desc:SetPoint("TOPLEFT", tile.name, "BOTTOMLEFT", 0, -4)
  tile.desc:SetPoint("RIGHT", tile, "RIGHT", -10, 0)
  tile.desc:SetWordWrap(true)
  tile.desc:SetJustifyV("TOP")
  tile.check = W.Text(tile, 10, W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], "RIGHT")
  tile.check:SetPoint("TOPRIGHT", win, "BOTTOMRIGHT", 0, -12)
  tile:SetScript("OnClick", function(self)
    local ch = T.Choice()
    if ch.custom and next(ch.custom) and (ch.base or "book") ~= self.id then
      -- Your changes belong to the theme you made them on; a new pick starts clean.
      ns.Print("Theme: " .. T.BY_ID[self.id].theme.name .. ". Your earlier changes were cleared (save them first to keep them).")
    end
    T.Use(self.id, true)
  end)
  tile:SetScript("OnEnter", function(self) if not self.on then self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.45) end end)
  tile:SetScript("OnLeave", function(self) TE.PaintTiles() end)
  drawTile(tile, tp.theme)
  tiles[#tiles + 1] = tile
  return tile
end

function TE.PaintTiles()
  local id = T.Get().id
  local light = T.IsLight()
  for _, tile in ipairs(tiles) do
    tile.on = tile.id == id
    -- Names sit on the current theme's page: a shadow on dark pages keeps
    -- thin display fonts readable.
    tile.name:SetShadowOffset(light and 0 or 1, light and 0 or -1)
    tile.name:SetShadowColor(0, 0, 0, 1)
    -- The name is not a themed font string (each tile shows its own
    -- theme's font), so its color is painted here on every theme change.
    local tc = T.C("title")
    local set = rawget(tile.name, "SetRawTextColor") or tile.name.SetTextColor
    set(tile.name, tc[1], tc[2], tc[3], 1)
    if tile.on then
      tile:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.07)
      tile:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
      tile.check:SetText("IN USE")
    else
      tile:SetBackdropColor(1, 1, 1, 0.03)
      tile:SetBackdropBorderColor(1, 1, 1, 0.08)
      tile.check:SetText("")
    end
  end
end

function TE.Gallery(parent, width)
  local f = CreateFrame("Frame", nil, parent)
  local cols = math.max(2, math.min(5, math.floor((width + 16) / 236)))
  local gap = 10
  local tw = math.floor((width - gap * (cols - 1)) / cols)
  local th = 176
  for i, tp in ipairs(T.TEMPLATES) do
    local tile = newTile(f, tp)
    tile:SetSize(tw, th)
    local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
    tile:SetPoint("TOPLEFT", f, "TOPLEFT", col * (tw + gap), -row * (th + gap))
  end
  local rows = math.ceil(#T.TEMPLATES / cols)
  local h = rows * th + (rows - 1) * gap
  f:SetSize(width, h)
  TE.PaintTiles()
  return f, h
end

---------------------------------------------------------------------------
-- Color swatch: click for the game's color picker.
---------------------------------------------------------------------------
local function pickColor(c, alpha, onChange)
  local CP = ColorPickerFrame
  if not CP then return end
  local old = { c[1], c[2], c[3], c[4] or 1 }
  local function read()
    local r, g, b = CP:GetColorRGB()
    local a = old[4]
    if alpha then
      if CP.GetColorAlpha then a = CP:GetColorAlpha()
      elseif OpacitySliderFrame then a = 1 - OpacitySliderFrame:GetValue() end
    end
    return { r, g, b, a }
  end
  if CP.SetupColorPickerAndShow then
    CP:SetupColorPickerAndShow({
      r = old[1], g = old[2], b = old[3], opacity = old[4], hasOpacity = alpha,
      swatchFunc = function() onChange(read()) end,
      opacityFunc = function() onChange(read()) end,
      cancelFunc = function() onChange(old) end,
    })
  else
    -- Older color picker.
    CP.hasOpacity, CP.opacity = alpha, 1 - old[4]
    CP.previousValues = old
    CP.func = function() onChange(read()) end
    CP.opacityFunc = CP.func
    CP.cancelFunc = function() onChange(old) end
    CP:SetColorRGB(old[1], old[2], old[3])
    CP:Hide()
    CP:Show()
  end
end

function TE.Swatch(parent, key, alpha)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(56, 22)
  W.Box(b)
  local sw = plain(b, "ARTWORK", { 1, 1, 1 })
  sw:SetPoint("TOPLEFT", 4, -4)
  sw:SetPoint("BOTTOMRIGHT", -4, 4)
  b:SetScript("OnClick", function()
    pickColor(T.C(key), alpha, function(c) T.SetValue({ "color", key }, c) end)
  end)
  b.Refresh = function()
    local c = T.C(key)
    sw:SetVertexColor(c[1], c[2], c[3], math.max(c[4] or 1, alpha and 0.15 or 1))
  end
  b.Refresh()
  return b
end

---------------------------------------------------------------------------
-- Changing a shape or art value on every surface at once.
---------------------------------------------------------------------------
local SURFACES = { "window", "card", "box", "inset", "button", "hud" }

local function setShapes(field, value)
  local ch = T.Choice()
  ch.custom = ch.custom or {}
  ch.custom.shape = ch.custom.shape or {}
  local th = T.Get()
  for _, k in ipairs(SURFACES) do
    local s = ch.custom.shape[k] or {}
    s.corner = s.corner or th.shape[k].corner
    s.radius = s.radius or th.shape[k].radius
    s.border = s.border or th.shape[k].border
    s[field] = value
    -- A rounded or cut corner needs some size, a square one none.
    if field == "corner" and value ~= "square" and (s.radius or 0) < 3 then s.radius = (k == "window") and 8 or 6 end
    ch.custom.shape[k] = s
  end
  T.Load()
end

local function shapeValue(field)
  local sh = T.Get().shape.card
  return sh and sh[field]
end

local function windowArt() return (T.Get().art or {}).window or {} end
local function setWindowArt(field, value)
  local a = windowArt()
  local new = { tex = a.tex, alpha = a.alpha, color = a.color, size = a.size, vignette = a.vignette, shine = a.shine }
  new[field] = value
  if field == "tex" and value ~= "" and (new.alpha or 0) <= 0 then new.alpha = 0.25 end
  if field == "tex" and not new.size then new.size = 256 end
  T.SetValue({ "art", "window" }, new)
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
function TE.Fill(p)
  local S = T.Settings
  p:Section("Themes", true)
  p:Block(TE.Gallery)

  p:Section("Colors")
  p:Row({ "Accent", TE.Swatch(p.c, "accent"), "Buttons, the selected tab, bars and highlights." },
        { "Text on the accent", TE.Swatch(p.c, "onAccent"), "Text on a solid accent tile, such as the selected tab in the Neon theme." })
  p:Row({ "Window", TE.Swatch(p.c, "window", true), "The window background. Lower the opacity to see the game through it." },
        { "Window border", TE.Swatch(p.c, "windowBorder", true) })
  p:Row({ "Sidebar", TE.Swatch(p.c, "sidebar", true) }, { "Cards", TE.Swatch(p.c, "card", true) })
  p:Row({ "Card border", TE.Swatch(p.c, "cardBorder", true) }, { "Lines", TE.Swatch(p.c, "line", true) })
  p:Row({ "Titles", TE.Swatch(p.c, "title") }, { "Text", TE.Swatch(p.c, "text") })
  p:Row({ "Labels", TE.Swatch(p.c, "label") }, { "Logo", TE.Swatch(p.c, "logo") })
  p:Row({ "Gold and income", TE.Swatch(p.c, "gold") }, { "Costs", TE.Swatch(p.c, "cost") })
  p:Row({ "HUD background", TE.Swatch(p.c, "hud", true), "The HUD bar, toasts and small panels." },
        { "HUD border", TE.Swatch(p.c, "hudBorder", true) })

  p:Section("Fonts")
  local fontList = T.FontList()
  p:Row({ "Titles and logo", W.Dropdown(p.c, 200, fontList, function() return T.Get().font.display end,
          function(v) T.SetValue({ "font", "display" }, v) end), "The big text: page titles, the logo and theme names." },
        { "Headings", W.Dropdown(p.c, 200, fontList, function() return T.Get().font.heading end,
          function(v) T.SetValue({ "font", "heading" }, v) end) })
  p:Row({ "Body text", W.Dropdown(p.c, 200, fontList, function() return T.Get().font.body end,
          function(v) T.SetValue({ "font", "body" }, v) end), "Everything else. Fonts other addons share through LibSharedMedia are listed too." },
        { "Titles in capitals", W.Toggle(p.c, function() return T.Get().font.upper end,
          function(v) T.SetValue({ "font", "upper" }, v and true or false) end) })
  p:Row({ "Text outline", W.Dropdown(p.c, 160, { { "", "None" }, { "OUTLINE", "Thin" }, { "THICKOUTLINE", "Thick" } },
          function() return T.Get().font.outline or "" end, function(v) T.SetValue({ "font", "outline" }, v) end) })

  p:Section("Shapes")
  p:Row({ "Corners", W.Dropdown(p.c, 160, T.CORNERS,
          function() return shapeValue("corner") end, function(v) setShapes("corner", v) end),
          "The corners of windows, cards, boxes and buttons." },
        { "Corner size", W.Slider(p.c, 0, 16, 1, function() return shapeValue("radius") or 0 end,
          function(v) setShapes("radius", v) end, nil, true) })
  p:Row({ "Border thickness", W.Slider(p.c, 0, 3, 1, function() return shapeValue("border") or 1 end,
          function(v) setShapes("border", v) end) },
        { "Selected tab", W.Dropdown(p.c, 160, { { "bar", "Bar" }, { "fill", "Soft fill" }, { "slant", "Slanted tile" }, { "plate", "Framed plate" }, { "ribbon", "Ribbon bookmark" }, { "tab", "Folder tab" }, { "underline", "Underline" }, { "dot", "Gem marker" }, { "bracket", "Brackets" } },
          function() return T.Get().nav end, function(v) T.SetValue({ "nav" }, v) end),
          "How the selected tab in the sidebar looks." })

  p:Section("Art")
  local texList = {}
  for _, t in ipairs(T.TEXTURES) do texList[#texList + 1] = { t[1], t[2] } end
  p:Row({ "Window texture", W.Dropdown(p.c, 180, texList, function() return windowArt().tex or "" end,
          function(v) setWindowArt("tex", v) end), "A pattern over the window background." },
        { "Texture strength", W.Slider(p.c, 0, 100, 5, function() return math.floor((windowArt().alpha or 0) * 100 + 0.5) end,
          function(v) setWindowArt("alpha", v / 100) end, function(v) return v .. "%" end) })
  p:Row({ "Your own art", W.EditBox(p.c, 260, function() local t = windowArt().tex return (t and t:find("\\")) and t or "" end,
          function(v) setWindowArt("tex", v) end),
          "A texture of your own, e.g. Interface\\AddOns\\MyArt\\paper (a .tga or .blp in an addon folder, sizes in powers of 2 such as 256x256). Press Enter to use it." },
        { "Darker edges", W.Slider(p.c, 0, 100, 5, function() return math.floor((windowArt().vignette or 0) * 100 + 0.5) end,
          function(v) setWindowArt("vignette", v / 100) end, function(v) return v .. "%" end) })
  p:Row({ "Glow around the window", W.Slider(p.c, 0, 100, 5, function() local g = (T.Get().glow or {}).window return math.floor(((g and g.alpha) or 0) * 100 + 0.5) end,
          function(v) T.SetValue({ "glow", "window" }, v > 0 and { size = 14, alpha = v / 100 } or { size = 0, alpha = 0 }) end,
          function(v) return v .. "%" end), "A soft light in the accent color around the window." },
        { "Undo my changes", W.Button(p.c, 150, "Reset to template", function()
          local ch = T.Choice()
          T.Use(ch.base or "book", true)
        end) })

  p:Section("Easier to read")
  p:Row({ "Text size", W.Slider(p.c, 80, 150, 5, function() return math.floor((S().fontScale or 1) * 100 + 0.5) end,
          function(v) S().fontScale = v / 100 T.Load() end, function(v) return v .. "%" end, true), "Makes all of Ledger's text larger or smaller." },
        { "Window opacity", W.Slider(p.c, 40, 100, 5, function() return math.floor((S().opacity or 1) * 100 + 0.5) end,
          function(v) S().opacity = v / 100 T.Load() end, function(v) return v .. "%" end, true), "How solid the window, sidebar and HUD backgrounds are." })
  p:Row({ "Color-blind friendly colors", W.Toggle(p.c, function() return S().palette == "safe" end,
          function(v) S().palette = v and "safe" or nil T.Load() end),
          "Gains in blue and losses in orange instead of green and red, so they are easy to tell apart with red-green color blindness." },
        { "High contrast", W.Button(p.c, 150, "Use high contrast", function() T.Use("contrast", true) end),
          "Black background, white text and bold yellow: the High contrast theme." })

  p:Section("Save and share")
  local saveName = ""
  p:Row({ "A theme of its own for this character", W.Toggle(p.c, function() local _, own = T.Choice() return own end,
          function(v) T.SetPerChar(v) end), "On: this character keeps its own theme. Off: it uses the theme your other characters share." })
  local savedPick = W.Dropdown(p.c, 200, TE.SavedList(), function() return TE.picked or "" end, function(v)
    TE.picked = v
    T.LoadSaved(v)
  end)
  p:Row({ "Save as", W.EditBox(p.c, 180, function() return saveName end, function(v)
          saveName = v:sub(1, 30)
          T.Save(saveName)
          savedPick.SetOptions(TE.SavedList())
          ns.Print("Theme saved as \"" .. saveName .. "\".")
        end), "Type a name and press Enter. Saved themes are shared by all your characters." },
        { "Load a saved theme", savedPick })
  p:Row({ "Share your theme", W.Button(p.c, 150, "Copy theme text", function()
          ns.Debug.ShowText("Share your theme", "Press Ctrl+C to copy, then send it to other players.", T.Export(T.Get().name))
        end), "One line of text (it starts with LOAT1) that others paste under Import." },
        { "Use a shared theme", W.Button(p.c, 150, "Import", function()
          ns.Debug.ShowText("Import a theme", "Paste the theme text here (Ctrl+V), then press Import.", "",
            { "Import", function(text) return T.Import(text) end, "A theme is one line of text that starts with LOAT1." })
        end) })
  p:Finish()

  T.OnChange(function()
    TE.PaintTiles()
    if p.scroll:IsShown() then p:Refresh() end
  end)
end

function TE.SavedList()
  local st = T.Settings()
  local out = {}
  for name in pairs(st.saved or {}) do out[#out + 1] = { name, name } end
  table.sort(out, function(a, b) return a[1] < b[1] end)
  if #out == 0 then out[1] = { "", "No saved themes yet" } end
  return out
end
