-- Themes: every color, font, border, corner shape and texture of Ledger's
-- windows comes from the active theme. Frames are drawn with "skins" (a
-- fill of nine pieces, a border, art layers and an optional glow) instead of
-- plain backdrops, and a skin answers SetBackdropColor and
-- SetBackdropBorderColor so the rest of the addon can keep using them.
-- Everything that is skinned or written through the kit is remembered, so
-- a new theme applies at once (a /reload finishes the few strings that were
-- built before the switch).
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local T = {}
ns.Theme = T
UI.Theme = T

local FLAT = "Interface\\Buttons\\WHITE8x8"
local ART = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\"
local themeKeyOf -- defined with the text colors, used by skins too
local FONTS = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Fonts\\"

---------------------------------------------------------------------------
-- Fonts you can pick: shipped ones, the game's own, and any registered
-- with LibSharedMedia by other addons.
---------------------------------------------------------------------------
T.FONTS = {
  { "game", "Friz Quadrata (game)", nil },
  { "gameNarrow", "Arial Narrow (game)", "Fonts\\ARIALN.TTF" },
  { "gameMorpheus", "Morpheus (game)", "Fonts\\MORPHEUS.TTF" },
  { "gameSkurri", "Skurri (game)", "Fonts\\SKURRI.TTF" },
  { "inter", "Inter", FONTS .. "Inter-Regular.ttf" },
  { "interBold", "Inter SemiBold", FONTS .. "Inter-SemiBold.ttf" },
  { "archivo", "Archivo Expanded Italic", FONTS .. "ArchivoExpanded-ExtraBoldItalic.ttf" },
  { "exo", "Exo 2 Bold", FONTS .. "Exo2-Bold.ttf" },
  { "rajdhani", "Rajdhani", FONTS .. "Rajdhani-SemiBold.ttf" },
  { "fell", "IM FELL English SC", FONTS .. "IMFellEnglishSC-Regular.ttf" },
  { "germania", "Germania One", FONTS .. "GermaniaOne-Regular.ttf" },
  { "marcellus", "Marcellus", FONTS .. "Marcellus-Regular.ttf" },
  { "garamond", "EB Garamond", FONTS .. "EBGaramond-Medium.ttf" },
}
-- The game loads a font file the first time something asks for it, and that
-- first SetFont can come back empty. Ask for every shipped font once at load,
-- on hidden strings that stay alive, so a theme switch finds them ready.
do
  local holder = CreateFrame("Frame")
  holder:Hide()
  T.preload = {}
  for _, f in ipairs(T.FONTS) do
    if f[3] then T.preload[f[1]] = holder:CreateFontString(nil, "OVERLAY") end
  end
  -- Returns the names of the fonts the game has not given yet.
  function T.WarmFonts()
    local out = {}
    for _, f in ipairs(T.FONTS) do
      local fs = T.preload[f[1]]
      if fs then
        pcall(fs.SetFont, fs, f[3], 12, "")
        if fs:GetFont() then fs:SetText("0aA") else out[#out + 1] = f[2] end
      end
    end
    return out
  end
  T.WarmFonts()
  -- Some only come at the second or third time of asking.
  ns:Listen("READY", function()
    ns.Ticker(2, function() T.WarmFonts() T.LateFonts() end, 5, "fonts")
  end)
end
-- Fonts with fine strokes that fade at small sizes.
local THIN = { fell = true, marcellus = true, garamond = true, germania = true, gameMorpheus = true, gameSkurri = true }
T.THIN = THIN
local FONT_PATH = {}
for _, f in ipairs(T.FONTS) do FONT_PATH[f[1]] = f[3] end

function T.FontList()
  local out = {}
  for _, f in ipairs(T.FONTS) do out[#out + 1] = { f[1], f[2] } end
  local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
  if LSM and LSM.List then
    local ok, list = pcall(LSM.List, LSM, "font")
    if ok and type(list) == "table" then
      for _, name in ipairs(list) do out[#out + 1] = { "lsm:" .. name, name .. " (shared)" } end
    end
  end
  return out
end

local function fontPath(key)
  if type(key) ~= "string" then return STANDARD_TEXT_FONT end
  if key:find("^lsm:") then
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    local p = LSM and LSM.Fetch and LSM:Fetch("font", key:sub(5), true)
    return p or STANDARD_TEXT_FONT
  end
  if key:find("\\") then return key end -- a path the player typed
  return FONT_PATH[key] or STANDARD_TEXT_FONT
end
T.FontPath = fontPath

-- Textures: a short name means one of ours, anything with a backslash is
-- the player's own file (Interface\AddOns\...).
T.TEXTURES = {
  { "", "None" }, { "bg_grain", "Film grain" }, { "bg_stone", "Stone" }, { "bg_iron", "Hammered iron" },
  { "bg_linen", "Linen" }, { "bg_nebula", "Nebula" }, { "bg_frost", "Frost" }, { "bg_pixels", "Pixel stripes" },
  { "bg_parchment", "Parchment (own colors)" }, { "bg_paper", "Paper" }, { "bg_leather", "Leather" }, { "bg_wood", "Wood" },
  { "bg_grid", "Blueprint grid" }, { "bg_glass", "Stained glass" }, { "bg_marble", "Marble" },
}
-- Corner shapes: square plus these (each has a fill and three stroke widths).
T.CORNERS = {
  { "square", "Square" }, { "round", "Rounded" }, { "cut", "Cut" }, { "scoop", "Scooped" },
  { "notch", "Notched" }, { "step", "Pixel steps" }, { "ornate", "Ornate" }, { "hex", "Hex" }, { "bevel", "Machined" },
}
-- Border styles: a plain line, a double line, or brackets at the corners only.
T.BORDERS = { { "", "Line" }, { "double", "Double line" }, { "brackets", "Corner brackets" } }
local CORNER_OK = {}
for _, c in ipairs(T.CORNERS) do CORNER_OK[c[1]] = true end
local function texPath(name)
  if type(name) ~= "string" or name == "" then return nil end
  if name:find("\\") then return name end
  return ART .. name
end
T.TexPath = texPath

---------------------------------------------------------------------------
-- Templates
---------------------------------------------------------------------------
-- A theme:
--   font   display / heading / body (keys from T.FONTS or a path), scale,
--          outline ("" or "OUTLINE"), upper (display text in capitals)
--   color  rgba lists (see the default theme for every key)
--   shape  per surface: corner (square, round, cut, slant), radius, border
--   art    per surface: tex, alpha, color, blend, size (tile size);
--          plus vignette and shine (top highlight) per surface
--   glow   per surface: outer glow size and alpha, in the accent color
--   nav    sidebar style: bar, fill, slant, plate or ribbon
--   light  true for light pages with dark ink: bright text colors are
--          darkened so they stay readable (see T.Ink)
local function rgba(r, g, b, a) return { r, g, b, a or 1 } end

local BASE = {
  name = "Ledger Classic", desc = "The first Ledger look: dark panels, warm gold.",
  font = { display = "game", heading = "game", body = "game", scale = 1, outline = "", upper = false },
  nav = "bar",
  color = {
    accent = rgba(0.91, 0.72, 0.38), onAccent = rgba(0.08, 0.06, 0.03),
    window = rgba(0.055, 0.055, 0.065, 0.97), windowBorder = rgba(0.91, 0.72, 0.38, 0.35),
    sidebar = rgba(0.03, 0.03, 0.04, 0.85), header = rgba(0, 0, 0, 0),
    line = rgba(1, 1, 1, 0.08), overlay = rgba(1, 1, 1, 1),
    card = rgba(1, 1, 1, 0.03), cardBorder = rgba(1, 1, 1, 0.08),
    box = rgba(0.07, 0.07, 0.08, 0.9), boxBorder = rgba(1, 1, 1, 0.14),
    inset = rgba(1, 1, 1, 0.04), insetBorder = rgba(1, 1, 1, 0.1),
    hud = rgba(0.05, 0.05, 0.07, 0.94), hudBorder = rgba(0.78, 0.62, 0.28, 0.9),
    title = rgba(1, 1, 1), text = rgba(0.92, 0.92, 0.93), sub = rgba(0.6, 0.6, 0.64),
    label = rgba(0.62, 0.62, 0.66), dim = rgba(0.46, 0.46, 0.5), logo = rgba(1, 0.82, 0),
    gold = rgba(0.84, 0.66, 0.24), cost = rgba(0.78, 0.35, 0.31), kept = rgba(0.36, 0.77, 0.42),
    items = rgba(0.36, 0.56, 0.78), bank = rgba(0.48, 0.44, 0.72), blue = rgba(0.47, 0.68, 0.88),
    icon = rgba(0.8, 0.73, 0.56), good = rgba(0.35, 0.85, 0.4), bad = rgba(0.95, 0.35, 0.3),
    ribbon = rgba(0.78, 0.6, 0.28), seal = rgba(0.66, 0.12, 0.1), pin = rgba(1, 1, 1), route = rgba(0.91, 0.72, 0.38),
  },
  shape = {
    window = { corner = "square", radius = 0, border = 1 },
    card = { corner = "square", radius = 0, border = 1 },
    box = { corner = "square", radius = 0, border = 1 },
    inset = { corner = "square", radius = 0, border = 1 },
    button = { corner = "square", radius = 0, border = 1 },
    nav = { corner = "square", radius = 0, border = 0 },
    hud = { corner = "square", radius = 0, border = 1 },
  },
  art = {},
  glow = {},
  -- Map pins and route lines: ring around the pin (alpha), glow behind it,
  -- size factor; routes as ribbons (a darker edge) with direction arrows.
  map = { ring = 0.85, glow = 0, scale = 1, ribbon = true, arrows = true },
}

local function merge(base, over)
  local out = {}
  for k, v in pairs(base) do
    if type(v) == "table" and type(over and over[k]) == "table" and not (#v > 0 and type(v[1]) == "number") then
      out[k] = merge(v, over[k])
    elseif over and over[k] ~= nil then
      out[k] = over[k]
    elseif type(v) == "table" then
      out[k] = merge(v, nil)
    else
      out[k] = v
    end
  end
  for k, v in pairs(over or {}) do if out[k] == nil then out[k] = (type(v) == "table") and merge(v, nil) or v end end
  return out
end
T.Merge = merge

local function shapes(corner, r, border, over)
  local s = {}
  for _, k in ipairs({ "window", "card", "box", "inset", "button", "nav", "hud" }) do
    s[k] = { corner = corner, radius = r, border = border }
  end
  for k, v in pairs(over or {}) do s[k] = v end
  return s
end

T.TEMPLATES = {
  { id = "book", t = {
    name = "Ledger Book", desc = "The ledger itself: parchment pages, ink numbers, ribbon bookmarks and wax seals.",
    light = true,
    font = { display = "fell", heading = "garamond", body = "garamond", scale = 1.08, upper = false },
    nav = "ribbon",
    color = {
      accent = rgba(0.56, 0.15, 0.1), onAccent = rgba(0.98, 0.93, 0.82),
      window = rgba(0.93, 0.87, 0.74, 1), windowBorder = rgba(0.33, 0.2, 0.1, 1),
      sidebar = rgba(0.86, 0.78, 0.62, 1), line = rgba(0.35, 0.22, 0.1, 0.22), overlay = rgba(0.3, 0.18, 0.07, 1),
      card = rgba(0.45, 0.3, 0.12, 0.06), cardBorder = rgba(0.42, 0.28, 0.13, 0.4),
      box = rgba(0.95, 0.9, 0.79, 0.98), boxBorder = rgba(0.42, 0.28, 0.13, 0.65),
      inset = rgba(0.45, 0.3, 0.12, 0.08), insetBorder = rgba(0.42, 0.28, 0.13, 0.3),
      hud = rgba(0.93, 0.87, 0.74, 0.97), hudBorder = rgba(0.33, 0.2, 0.1, 1),
      -- Darker than the flat page needs: the parchment art and its burnt edges
      -- sit behind the text, and the book fonts have thin strokes.
      title = rgba(0.14, 0.08, 0.03), text = rgba(0.18, 0.11, 0.05), sub = rgba(0.27, 0.18, 0.09),
      label = rgba(0.3, 0.2, 0.09), dim = rgba(0.38, 0.29, 0.18), logo = rgba(0.48, 0.1, 0.07),
      gold = rgba(0.58, 0.4, 0.05), cost = rgba(0.62, 0.15, 0.1), kept = rgba(0.17, 0.44, 0.15),
      items = rgba(0.17, 0.32, 0.55), bank = rgba(0.35, 0.24, 0.55), blue = rgba(0.14, 0.34, 0.6),
      icon = rgba(0.45, 0.3, 0.12), good = rgba(0.15, 0.48, 0.15), bad = rgba(0.68, 0.14, 0.1),
      ribbon = rgba(0.6, 0.12, 0.1), seal = rgba(0.64, 0.1, 0.08), pin = rgba(0.3, 0.17, 0.07), route = rgba(0.6, 0.12, 0.1),
    },
    shape = shapes("round", 5, 3, { card = { corner = "scoop", radius = 7, border = 1 }, box = { corner = "round", radius = 3, border = 1 },
      inset = { corner = "scoop", radius = 5, border = 1 }, button = { corner = "notch", radius = 4, border = 1 },
      nav = { corner = "square", radius = 0, border = 0 }, hud = { corner = "scoop", radius = 8, border = 2 } }),
    art = {
      window = { tex = "bg_parchment", alpha = 1, color = rgba(1, 1, 1), size = 512, burn = 0.6 },
      sidebar = { tex = "bg_paper", alpha = 0.35, color = rgba(0.55, 0.4, 0.2), size = 256, burn = 0.5 },
      hud = { tex = "bg_parchment", alpha = 1, color = rgba(1, 1, 1), size = 512, burn = 0.45 },
      box = { tex = "bg_parchment", alpha = 0.6, color = rgba(1, 1, 1), size = 512 },
    },
    map = { ring = 1, scale = 1.05 },
    sounds = { drop = "coin", goal = "seal", target = "quill", wish = "chime", alert = "page" },
  } },
  { id = "ledger", t = {} },
  { id = "oldschool", t = {
    name = "Old School", desc = "Worn stone, iron and candle-lit gold. Gritty and heavy.",
    font = { display = "fell", heading = "game", body = "game", upper = false },
    nav = "plate",
    color = {
      accent = rgba(0.86, 0.62, 0.26), onAccent = rgba(0.1, 0.07, 0.03),
      window = rgba(0.1, 0.085, 0.065, 0.98), windowBorder = rgba(0.55, 0.42, 0.22, 0.95),
      sidebar = rgba(0.055, 0.045, 0.035, 0.92), line = rgba(0.75, 0.6, 0.38, 0.16), overlay = rgba(0.95, 0.85, 0.65, 1),
      card = rgba(0.17, 0.13, 0.085, 0.6), cardBorder = rgba(0.5, 0.37, 0.2, 0.65),
      box = rgba(0.08, 0.065, 0.05, 0.95), boxBorder = rgba(0.55, 0.42, 0.22, 0.6),
      inset = rgba(0.2, 0.15, 0.09, 0.5), insetBorder = rgba(0.5, 0.37, 0.2, 0.5),
      hud = rgba(0.1, 0.085, 0.065, 0.95), hudBorder = rgba(0.55, 0.42, 0.22, 0.95),
      title = rgba(0.98, 0.9, 0.72), text = rgba(0.93, 0.87, 0.74), sub = rgba(0.72, 0.64, 0.52),
      label = rgba(0.74, 0.62, 0.44), dim = rgba(0.5, 0.44, 0.36), logo = rgba(0.95, 0.75, 0.35),
      icon = rgba(0.86, 0.7, 0.45),
    },
    shape = shapes("cut", 6, 2, { card = { corner = "cut", radius = 5, border = 1 }, box = { corner = "cut", radius = 3, border = 1 },
      inset = { corner = "cut", radius = 3, border = 1 }, button = { corner = "cut", radius = 4, border = 1 }, nav = { corner = "cut", radius = 4, border = 1 } }),
    art = {
      window = { tex = "bg_stone", alpha = 0.42, color = rgba(0.62, 0.5, 0.36), size = 256, vignette = 0.7 },
      sidebar = { tex = "bg_iron", alpha = 0.3, color = rgba(0.5, 0.42, 0.32), size = 256 },
      card = { tex = "bg_grain", alpha = 0.1, color = rgba(0.9, 0.8, 0.6), size = 128 },
      hud = { tex = "bg_stone", alpha = 0.35, color = rgba(0.62, 0.5, 0.36), size = 256 },
    },
  } },
  { id = "slate", t = {
    name = "Slate", desc = "Clean and modern: soft gray cards, rounded corners, blue accent.",
    font = { display = "interBold", heading = "interBold", body = "inter", upper = false },
    nav = "fill",
    color = {
      accent = rgba(0.38, 0.62, 1), onAccent = rgba(1, 1, 1),
      window = rgba(0.105, 0.115, 0.135, 0.98), windowBorder = rgba(1, 1, 1, 0.07),
      sidebar = rgba(0.08, 0.087, 0.1, 1), line = rgba(1, 1, 1, 0.06),
      card = rgba(0.145, 0.155, 0.185, 1), cardBorder = rgba(1, 1, 1, 0.05),
      box = rgba(0.09, 0.1, 0.12, 1), boxBorder = rgba(1, 1, 1, 0.09),
      inset = rgba(1, 1, 1, 0.05), insetBorder = rgba(1, 1, 1, 0.04),
      hud = rgba(0.105, 0.115, 0.135, 0.94), hudBorder = rgba(1, 1, 1, 0.08),
      title = rgba(0.97, 0.98, 1), text = rgba(0.92, 0.93, 0.95), sub = rgba(0.62, 0.65, 0.71),
      label = rgba(0.55, 0.58, 0.65), dim = rgba(0.42, 0.45, 0.51), logo = rgba(0.97, 0.98, 1),
      icon = rgba(0.62, 0.72, 0.9), gold = rgba(0.95, 0.75, 0.3),
    },
    shape = shapes("round", 10, 1, { card = { corner = "round", radius = 8, border = 1 }, box = { corner = "round", radius = 6, border = 1 },
      inset = { corner = "round", radius = 6, border = 0 }, button = { corner = "round", radius = 6, border = 1 }, nav = { corner = "round", radius = 7, border = 0 } }),
  } },
  { id = "frost", t = {
    name = "Frost", desc = "Clean and modern glass: see-through panels, cool cyan light.",
    font = { display = "rajdhani", heading = "interBold", body = "inter", upper = true },
    nav = "fill",
    color = {
      accent = rgba(0.45, 0.86, 0.96), onAccent = rgba(0.02, 0.1, 0.13),
      window = rgba(0.05, 0.08, 0.11, 0.8), windowBorder = rgba(0.62, 0.86, 1, 0.28),
      sidebar = rgba(0.6, 0.85, 1, 0.04), line = rgba(0.7, 0.9, 1, 0.1), overlay = rgba(0.85, 0.95, 1, 1),
      card = rgba(0.7, 0.9, 1, 0.06), cardBorder = rgba(0.7, 0.9, 1, 0.14),
      box = rgba(0.03, 0.06, 0.08, 0.7), boxBorder = rgba(0.7, 0.9, 1, 0.18),
      inset = rgba(0.7, 0.9, 1, 0.07), insetBorder = rgba(0.7, 0.9, 1, 0.12),
      hud = rgba(0.05, 0.08, 0.11, 0.75), hudBorder = rgba(0.62, 0.86, 1, 0.3),
      title = rgba(0.95, 0.99, 1), text = rgba(0.92, 0.96, 1), sub = rgba(0.64, 0.75, 0.83),
      label = rgba(0.58, 0.72, 0.8), dim = rgba(0.42, 0.52, 0.6), logo = rgba(0.75, 0.95, 1),
      icon = rgba(0.6, 0.88, 0.97),
    },
    shape = shapes("round", 12, 1, { card = { corner = "round", radius = 10, border = 1 }, box = { corner = "round", radius = 7, border = 1 },
      inset = { corner = "round", radius = 7, border = 1 }, button = { corner = "round", radius = 8, border = 1 }, nav = { corner = "round", radius = 8, border = 0 } }),
    art = {
      window = { tex = "bg_frost", alpha = 0.1, color = rgba(0.7, 0.9, 1), size = 512, shine = 0.08 },
      card = { shine = 0.05 },
    },
  } },
  { id = "neon", t = {
    name = "Neon", desc = "Pitch black, sharp neon green, bold slanted tabs. Loud on purpose.",
    font = { display = "archivo", heading = "interBold", body = "inter", upper = true },
    nav = "slant",
    color = {
      accent = rgba(0.27, 1, 0.16), onAccent = rgba(0.02, 0.03, 0.02),
      window = rgba(0.05, 0.05, 0.05, 0.98), windowBorder = rgba(1, 1, 1, 0.08),
      sidebar = rgba(0.032, 0.032, 0.032, 1), header = rgba(0, 0, 0, 0), line = rgba(1, 1, 1, 0.07),
      card = rgba(0.085, 0.085, 0.085, 1), cardBorder = rgba(1, 1, 1, 0.08),
      box = rgba(0.115, 0.115, 0.115, 1), boxBorder = rgba(1, 1, 1, 0.07),
      inset = rgba(1, 1, 1, 0.05), insetBorder = rgba(1, 1, 1, 0.06),
      hud = rgba(0.05, 0.05, 0.05, 0.94), hudBorder = rgba(0.27, 1, 0.16, 0.5),
      title = rgba(1, 1, 1), text = rgba(0.95, 0.95, 0.95), sub = rgba(0.66, 0.66, 0.66),
      label = rgba(0.6, 0.6, 0.6), dim = rgba(0.42, 0.42, 0.42), logo = rgba(1, 1, 1),
      icon = rgba(0.27, 1, 0.16), gold = rgba(0.96, 0.82, 0.3), kept = rgba(0.27, 1, 0.16),
    },
    shape = shapes("round", 8, 1, { card = { corner = "round", radius = 8, border = 1 }, box = { corner = "round", radius = 6, border = 1 },
      inset = { corner = "round", radius = 6, border = 0 }, button = { corner = "slant", radius = 0, border = 1 }, nav = { corner = "slant", radius = 0, border = 0 } }),
    art = {
      sidebar = { tex = "bg_pixels", alpha = 0.035, color = rgba(1, 1, 1), size = 256 },
      nav = { tex = "bg_pixels", alpha = 0.12, color = rgba(0, 0, 0), size = 128 },
    },
  } },
  { id = "horde", t = {
    name = "Horde", desc = "Blackened iron and blood red. Heavy plates, rough edges.",
    font = { display = "germania", heading = "game", body = "game", upper = true },
    nav = "plate",
    color = {
      accent = rgba(0.86, 0.2, 0.12), onAccent = rgba(1, 0.93, 0.86),
      window = rgba(0.075, 0.035, 0.03, 0.98), windowBorder = rgba(0.6, 0.13, 0.09, 0.9),
      sidebar = rgba(0.045, 0.025, 0.02, 0.95), line = rgba(0.9, 0.4, 0.3, 0.12), overlay = rgba(1, 0.85, 0.8, 1),
      card = rgba(0.14, 0.06, 0.05, 0.7), cardBorder = rgba(0.5, 0.14, 0.1, 0.6),
      box = rgba(0.06, 0.03, 0.025, 0.95), boxBorder = rgba(0.55, 0.16, 0.12, 0.6),
      inset = rgba(0.2, 0.07, 0.05, 0.5), insetBorder = rgba(0.5, 0.14, 0.1, 0.5),
      hud = rgba(0.075, 0.035, 0.03, 0.95), hudBorder = rgba(0.6, 0.13, 0.09, 0.9),
      title = rgba(1, 0.93, 0.88), text = rgba(0.95, 0.9, 0.86), sub = rgba(0.74, 0.6, 0.55),
      label = rgba(0.78, 0.5, 0.42), dim = rgba(0.52, 0.4, 0.37), logo = rgba(0.95, 0.3, 0.2),
      icon = rgba(0.92, 0.45, 0.32),
    },
    shape = shapes("cut", 8, 2, { card = { corner = "cut", radius = 6, border = 1 }, box = { corner = "cut", radius = 4, border = 1 },
      inset = { corner = "cut", radius = 4, border = 1 }, button = { corner = "cut", radius = 5, border = 2 }, nav = { corner = "cut", radius = 5, border = 1 } }),
    art = {
      window = { tex = "bg_iron", alpha = 0.3, color = rgba(0.6, 0.45, 0.4), size = 256, vignette = 0.6 },
      sidebar = { tex = "bg_iron", alpha = 0.35, color = rgba(0.5, 0.35, 0.3), size = 256 },
      hud = { tex = "bg_iron", alpha = 0.3, color = rgba(0.6, 0.45, 0.4), size = 256 },
    },
  } },
  { id = "alliance", t = {
    name = "Alliance", desc = "Deep royal blue, fine linen and polished gold trim.",
    font = { display = "marcellus", heading = "marcellus", body = "game", upper = true },
    nav = "bar",
    color = {
      accent = rgba(0.95, 0.78, 0.36), onAccent = rgba(0.05, 0.07, 0.16),
      window = rgba(0.04, 0.06, 0.13, 0.98), windowBorder = rgba(0.82, 0.66, 0.3, 0.85),
      sidebar = rgba(0.025, 0.04, 0.09, 0.95), line = rgba(0.82, 0.7, 0.4, 0.14),
      card = rgba(0.08, 0.11, 0.21, 0.75), cardBorder = rgba(0.82, 0.66, 0.3, 0.3),
      box = rgba(0.03, 0.045, 0.1, 0.95), boxBorder = rgba(0.82, 0.66, 0.3, 0.35),
      inset = rgba(0.15, 0.2, 0.35, 0.4), insetBorder = rgba(0.82, 0.66, 0.3, 0.25),
      hud = rgba(0.04, 0.06, 0.13, 0.95), hudBorder = rgba(0.82, 0.66, 0.3, 0.85),
      title = rgba(1, 0.96, 0.86), text = rgba(0.94, 0.95, 0.98), sub = rgba(0.68, 0.72, 0.82),
      label = rgba(0.82, 0.72, 0.5), dim = rgba(0.45, 0.5, 0.62), logo = rgba(0.95, 0.8, 0.4),
      icon = rgba(0.9, 0.78, 0.48), blue = rgba(0.45, 0.65, 1),
    },
    shape = shapes("round", 4, 1, { nav = { corner = "square", radius = 0, border = 0 } }),
    art = {
      window = { tex = "bg_linen", alpha = 0.1, color = rgba(0.6, 0.7, 1), size = 128, vignette = 0.45 },
      card = { shine = 0.04 },
    },
  } },
  { id = "void", t = {
    name = "Void", desc = "Violet glow over a starless dark. Soft, strange and deep.",
    font = { display = "exo", heading = "exo", body = "inter", upper = true },
    nav = "fill",
    color = {
      accent = rgba(0.72, 0.46, 1), onAccent = rgba(1, 1, 1),
      window = rgba(0.045, 0.03, 0.08, 0.97), windowBorder = rgba(0.62, 0.38, 1, 0.45),
      sidebar = rgba(0.6, 0.4, 1, 0.035), line = rgba(0.75, 0.6, 1, 0.1), overlay = rgba(0.9, 0.85, 1, 1),
      card = rgba(0.45, 0.28, 0.75, 0.08), cardBorder = rgba(0.62, 0.38, 1, 0.2),
      box = rgba(0.06, 0.035, 0.1, 0.9), boxBorder = rgba(0.62, 0.38, 1, 0.25),
      inset = rgba(0.62, 0.38, 1, 0.08), insetBorder = rgba(0.62, 0.38, 1, 0.15),
      hud = rgba(0.045, 0.03, 0.08, 0.92), hudBorder = rgba(0.62, 0.38, 1, 0.5),
      title = rgba(0.97, 0.94, 1), text = rgba(0.94, 0.92, 1), sub = rgba(0.7, 0.64, 0.82),
      label = rgba(0.68, 0.58, 0.88), dim = rgba(0.47, 0.42, 0.58), logo = rgba(0.82, 0.65, 1),
      icon = rgba(0.78, 0.6, 1),
    },
    shape = shapes("round", 10, 1, { card = { corner = "round", radius = 8, border = 1 }, box = { corner = "round", radius = 6, border = 1 },
      inset = { corner = "round", radius = 6, border = 1 }, button = { corner = "round", radius = 7, border = 1 }, nav = { corner = "round", radius = 7, border = 0 } }),
    art = {
      window = { tex = "bg_nebula", alpha = 0.3, color = rgba(0.6, 0.4, 1), size = 512, vignette = 0.5 },
      hud = { tex = "bg_nebula", alpha = 0.25, color = rgba(0.6, 0.4, 1), size = 512 },
    },
    glow = { window = { size = 14, alpha = 0.22 }, hud = { size = 10, alpha = 0.2 } },
    map = { glow = 0.55, ring = 1 },
  } },
  { id = "paper", t = {
    name = "Paper", desc = "Clean and light: white paper, soft gray lines, blue ink.",
    light = true,
    font = { display = "interBold", heading = "interBold", body = "inter", upper = false },
    nav = "fill",
    color = {
      accent = rgba(0.16, 0.42, 0.85), onAccent = rgba(1, 1, 1),
      window = rgba(0.975, 0.975, 0.97, 0.99), windowBorder = rgba(0.75, 0.76, 0.78, 1),
      sidebar = rgba(0.93, 0.935, 0.94, 1), line = rgba(0.1, 0.12, 0.16, 0.1), overlay = rgba(0.1, 0.15, 0.3, 1),
      card = rgba(1, 1, 1, 1), cardBorder = rgba(0.82, 0.83, 0.86, 1),
      box = rgba(1, 1, 1, 1), boxBorder = rgba(0.75, 0.76, 0.8, 1),
      inset = rgba(0.94, 0.95, 0.96, 1), insetBorder = rgba(0.85, 0.86, 0.88, 1),
      hud = rgba(0.98, 0.98, 0.975, 0.96), hudBorder = rgba(0.75, 0.76, 0.78, 1),
      title = rgba(0.08, 0.09, 0.12), text = rgba(0.15, 0.16, 0.2), sub = rgba(0.38, 0.4, 0.46),
      label = rgba(0.4, 0.42, 0.48), dim = rgba(0.55, 0.57, 0.62), logo = rgba(0.12, 0.35, 0.78),
      gold = rgba(0.62, 0.45, 0.04), cost = rgba(0.78, 0.2, 0.18), kept = rgba(0.12, 0.55, 0.3),
      items = rgba(0.16, 0.4, 0.75), bank = rgba(0.42, 0.3, 0.7), blue = rgba(0.16, 0.42, 0.85),
      icon = rgba(0.35, 0.4, 0.5), good = rgba(0.12, 0.55, 0.3), bad = rgba(0.8, 0.2, 0.18),
      ribbon = rgba(0.16, 0.42, 0.85), seal = rgba(0.16, 0.42, 0.85), pin = rgba(0.15, 0.2, 0.35), route = rgba(0.16, 0.42, 0.85),
    },
    shape = shapes("round", 10, 1, { card = { corner = "round", radius = 8, border = 1 }, box = { corner = "round", radius = 6, border = 1 },
      inset = { corner = "round", radius = 6, border = 0 }, button = { corner = "round", radius = 6, border = 1 }, nav = { corner = "round", radius = 7, border = 0 } }),
  } },
  { id = "tavern", t = {
    name = "Tavern", desc = "Dark wood, leather and lamp light. Warm and cosy.",
    font = { display = "marcellus", heading = "marcellus", body = "game", upper = false },
    nav = "plate",
    color = {
      accent = rgba(0.95, 0.66, 0.3), onAccent = rgba(0.12, 0.07, 0.03),
      window = rgba(0.13, 0.085, 0.055, 0.98), windowBorder = rgba(0.42, 0.27, 0.14, 1),
      sidebar = rgba(0.09, 0.06, 0.04, 0.95), line = rgba(1, 0.8, 0.55, 0.12), overlay = rgba(1, 0.85, 0.6, 1),
      card = rgba(0.22, 0.14, 0.08, 0.55), cardBorder = rgba(0.45, 0.3, 0.16, 0.7),
      box = rgba(0.11, 0.075, 0.05, 0.96), boxBorder = rgba(0.45, 0.3, 0.16, 0.8),
      inset = rgba(0.06, 0.04, 0.025, 0.45), insetBorder = rgba(0.45, 0.3, 0.16, 0.45),
      hud = rgba(0.13, 0.085, 0.055, 0.95), hudBorder = rgba(0.42, 0.27, 0.14, 1),
      title = rgba(1, 0.92, 0.78), text = rgba(0.95, 0.87, 0.75), sub = rgba(0.75, 0.64, 0.5),
      label = rgba(0.78, 0.64, 0.46), dim = rgba(0.55, 0.45, 0.35), logo = rgba(1, 0.74, 0.36),
      icon = rgba(0.92, 0.7, 0.45), ribbon = rgba(0.75, 0.25, 0.15), route = rgba(0.95, 0.66, 0.3),
    },
    shape = shapes("round", 6, 2, { card = { corner = "round", radius = 5, border = 1 }, box = { corner = "round", radius = 4, border = 1 },
      inset = { corner = "round", radius = 4, border = 1 }, button = { corner = "round", radius = 4, border = 1 }, nav = { corner = "round", radius = 4, border = 1 } }),
    art = {
      window = { tex = "bg_wood", alpha = 0.32, color = rgba(0.7, 0.45, 0.25), size = 256, vignette = 0.65 },
      sidebar = { tex = "bg_leather", alpha = 0.4, color = rgba(0.55, 0.35, 0.2), size = 256 },
      hud = { tex = "bg_wood", alpha = 0.3, color = rgba(0.7, 0.45, 0.25), size = 256 },
    },
    glow = { window = { size = 14, alpha = 0.12, color = rgba(1, 0.6, 0.2) } },
  } },
  { id = "workshop", t = {
    name = "Workshop", desc = "Brass plates, rivets and tooled leather from an engineer's bench.",
    font = { display = "rajdhani", heading = "rajdhani", body = "game", scale = 1.04, upper = true },
    nav = "plate",
    color = {
      accent = rgba(0.88, 0.66, 0.3), onAccent = rgba(0.1, 0.07, 0.03),
      window = rgba(0.1, 0.075, 0.055, 0.98), windowBorder = rgba(0.72, 0.53, 0.25, 0.95),
      sidebar = rgba(0.16, 0.11, 0.07, 0.95), line = rgba(0.9, 0.7, 0.4, 0.15), overlay = rgba(1, 0.85, 0.55, 1),
      card = rgba(0.2, 0.15, 0.09, 0.6), cardBorder = rgba(0.72, 0.53, 0.25, 0.55),
      box = rgba(0.09, 0.065, 0.045, 0.96), boxBorder = rgba(0.72, 0.53, 0.25, 0.7),
      inset = rgba(0.05, 0.035, 0.02, 0.5), insetBorder = rgba(0.72, 0.53, 0.25, 0.4),
      hud = rgba(0.1, 0.075, 0.055, 0.95), hudBorder = rgba(0.72, 0.53, 0.25, 0.95),
      title = rgba(1, 0.93, 0.8), text = rgba(0.93, 0.87, 0.76), sub = rgba(0.72, 0.63, 0.5),
      label = rgba(0.82, 0.66, 0.42), dim = rgba(0.52, 0.45, 0.35), logo = rgba(0.95, 0.72, 0.35),
      icon = rgba(0.88, 0.68, 0.4), ribbon = rgba(0.88, 0.66, 0.3), route = rgba(0.88, 0.66, 0.3),
    },
    shape = shapes("notch", 8, 2, { card = { corner = "notch", radius = 6, border = 1 }, box = { corner = "notch", radius = 4, border = 1 },
      inset = { corner = "notch", radius = 4, border = 1 }, button = { corner = "notch", radius = 5, border = 1 }, nav = { corner = "notch", radius = 5, border = 1 } }),
    art = {
      window = { tex = "bg_leather", alpha = 0.35, color = rgba(0.6, 0.42, 0.25), size = 256, vignette = 0.55 },
      sidebar = { tex = "bg_iron", alpha = 0.3, color = rgba(0.85, 0.65, 0.35), size = 256 },
      card = { tex = "bg_iron", alpha = 0.08, color = rgba(0.9, 0.7, 0.4), size = 256 },
      hud = { tex = "bg_leather", alpha = 0.3, color = rgba(0.6, 0.42, 0.25), size = 256 },
    },
  } },
  { id = "blueprint", t = {
    name = "Blueprint", desc = "An engineer's plan: deep blue paper, white grid lines, pixel-stepped corners.",
    font = { display = "rajdhani", heading = "rajdhani", body = "inter", upper = true },
    nav = "bar",
    color = {
      accent = rgba(0.78, 0.92, 1), onAccent = rgba(0.04, 0.12, 0.25),
      window = rgba(0.07, 0.2, 0.4, 0.98), windowBorder = rgba(0.75, 0.88, 1, 0.75),
      sidebar = rgba(0.05, 0.15, 0.31, 0.96), line = rgba(0.8, 0.9, 1, 0.18), overlay = rgba(0.85, 0.95, 1, 1),
      card = rgba(0.1, 0.26, 0.5, 0.55), cardBorder = rgba(0.75, 0.88, 1, 0.45),
      box = rgba(0.06, 0.17, 0.34, 0.97), boxBorder = rgba(0.75, 0.88, 1, 0.6),
      inset = rgba(0.03, 0.1, 0.22, 0.5), insetBorder = rgba(0.75, 0.88, 1, 0.3),
      hud = rgba(0.07, 0.2, 0.4, 0.94), hudBorder = rgba(0.75, 0.88, 1, 0.75),
      title = rgba(1, 1, 1), text = rgba(0.9, 0.95, 1), sub = rgba(0.65, 0.76, 0.9),
      label = rgba(0.7, 0.82, 0.95), dim = rgba(0.48, 0.58, 0.72), logo = rgba(0.85, 0.95, 1),
      icon = rgba(0.78, 0.9, 1), ribbon = rgba(1, 0.8, 0.3), route = rgba(1, 1, 1), pin = rgba(0.85, 0.95, 1),
    },
    shape = shapes("step", 8, 1, { card = { corner = "step", radius = 6, border = 1 }, box = { corner = "step", radius = 4, border = 1 },
      inset = { corner = "step", radius = 4, border = 1 }, button = { corner = "step", radius = 4, border = 1 }, nav = { corner = "square", radius = 0, border = 0 } }),
    art = {
      window = { tex = "bg_grid", alpha = 0.14, color = rgba(0.85, 0.95, 1), size = 128, vignette = 0.35 },
      sidebar = { tex = "bg_grid", alpha = 0.08, color = rgba(0.85, 0.95, 1), size = 128 },
      hud = { tex = "bg_grid", alpha = 0.12, color = rgba(0.85, 0.95, 1), size = 128 },
    },
  } },
  { id = "arcane", t = {
    name = "Arcane Glass", desc = "Stained glass lit from behind, scooped corners, a soft teal glow.",
    font = { display = "marcellus", heading = "marcellus", body = "inter", upper = true },
    nav = "fill",
    color = {
      accent = rgba(0.35, 0.92, 0.85), onAccent = rgba(0.03, 0.1, 0.1),
      window = rgba(0.07, 0.05, 0.12, 0.97), windowBorder = rgba(0.45, 0.85, 0.85, 0.6),
      sidebar = rgba(0.05, 0.035, 0.09, 0.92), line = rgba(0.6, 0.95, 0.95, 0.12), overlay = rgba(0.7, 1, 1, 1),
      card = rgba(0.18, 0.12, 0.3, 0.45), cardBorder = rgba(0.45, 0.85, 0.85, 0.35),
      box = rgba(0.07, 0.05, 0.12, 0.96), boxBorder = rgba(0.45, 0.85, 0.85, 0.5),
      inset = rgba(0.02, 0.02, 0.05, 0.45), insetBorder = rgba(0.45, 0.85, 0.85, 0.25),
      hud = rgba(0.07, 0.05, 0.12, 0.94), hudBorder = rgba(0.45, 0.85, 0.85, 0.6),
      title = rgba(0.95, 1, 1), text = rgba(0.88, 0.92, 0.96), sub = rgba(0.65, 0.68, 0.8),
      label = rgba(0.62, 0.8, 0.85), dim = rgba(0.45, 0.48, 0.6), logo = rgba(0.5, 1, 0.92),
      icon = rgba(0.55, 0.9, 0.88), ribbon = rgba(0.7, 0.45, 1), route = rgba(0.35, 0.92, 0.85), pin = rgba(0.7, 1, 0.95),
    },
    shape = shapes("scoop", 10, 1, { card = { corner = "scoop", radius = 8, border = 1 }, box = { corner = "scoop", radius = 6, border = 1 },
      inset = { corner = "scoop", radius = 6, border = 1 }, button = { corner = "scoop", radius = 6, border = 1 }, nav = { corner = "round", radius = 7, border = 0 } }),
    art = {
      window = { tex = "bg_glass", alpha = 0.16, color = rgba(0.55, 0.4, 1), size = 256, vignette = 0.5 },
      sidebar = { tex = "bg_glass", alpha = 0.12, color = rgba(0.3, 0.9, 0.85), size = 256 },
      hud = { tex = "bg_glass", alpha = 0.14, color = rgba(0.55, 0.4, 1), size = 256 },
    },
    glow = { window = { size = 12, alpha = 0.22 }, hud = { size = 8, alpha = 0.18 } },
    map = { glow = 0.45 },
    sounds = { drop = "chime", target = "chime" },
  } },
  { id = "moonlit", t = {
    name = "Moonlit", desc = "Silver and marble under the moon, with ornate corners.",
    font = { display = "garamond", heading = "garamond", body = "inter", scale = 1.04, upper = true },
    nav = "plate",
    color = {
      accent = rgba(0.78, 0.85, 0.97), onAccent = rgba(0.06, 0.08, 0.12),
      window = rgba(0.08, 0.09, 0.12, 0.97), windowBorder = rgba(0.72, 0.78, 0.88, 0.7),
      sidebar = rgba(0.05, 0.06, 0.085, 0.92), line = rgba(0.85, 0.9, 1, 0.12), overlay = rgba(0.9, 0.94, 1, 1),
      card = rgba(0.16, 0.18, 0.24, 0.5), cardBorder = rgba(0.72, 0.78, 0.88, 0.4),
      box = rgba(0.08, 0.09, 0.12, 0.96), boxBorder = rgba(0.72, 0.78, 0.88, 0.55),
      inset = rgba(0.03, 0.035, 0.05, 0.45), insetBorder = rgba(0.72, 0.78, 0.88, 0.3),
      hud = rgba(0.08, 0.09, 0.12, 0.94), hudBorder = rgba(0.72, 0.78, 0.88, 0.7),
      title = rgba(0.97, 0.98, 1), text = rgba(0.88, 0.9, 0.94), sub = rgba(0.64, 0.67, 0.75),
      label = rgba(0.7, 0.75, 0.85), dim = rgba(0.47, 0.5, 0.58), logo = rgba(0.86, 0.9, 1),
      icon = rgba(0.78, 0.83, 0.92), ribbon = rgba(0.55, 0.62, 0.85), route = rgba(0.8, 0.87, 1), pin = rgba(0.9, 0.94, 1),
    },
    shape = shapes("ornate", 10, 1, { card = { corner = "ornate", radius = 8, border = 1 }, box = { corner = "ornate", radius = 6, border = 1 },
      inset = { corner = "cut", radius = 4, border = 1 }, button = { corner = "cut", radius = 4, border = 1 }, nav = { corner = "cut", radius = 4, border = 1 } }),
    art = {
      window = { tex = "bg_marble", alpha = 0.12, color = rgba(0.75, 0.8, 0.95), size = 256, vignette = 0.55, shine = 0.05 },
      sidebar = { tex = "bg_marble", alpha = 0.08, color = rgba(0.75, 0.8, 0.95), size = 256 },
      hud = { tex = "bg_marble", alpha = 0.1, color = rgba(0.75, 0.8, 0.95), size = 256 },
    },
  } },
  { id = "booknight", t = {
    name = "Ledger Book Night", desc = "The ledger by candle light: dark pages, pale ink, gold ribbons and wax seals.",
    font = { display = "fell", heading = "garamond", body = "garamond", scale = 1.08, upper = false },
    nav = "ribbon",
    color = {
      accent = rgba(0.86, 0.66, 0.32), onAccent = rgba(0.12, 0.07, 0.03),
      window = rgba(0.13, 0.1, 0.075, 0.99), windowBorder = rgba(0.45, 0.3, 0.15, 1),
      sidebar = rgba(0.09, 0.07, 0.05, 1), line = rgba(0.95, 0.8, 0.55, 0.14), overlay = rgba(1, 0.88, 0.65, 1),
      card = rgba(1, 0.85, 0.6, 0.04), cardBorder = rgba(0.75, 0.55, 0.3, 0.35),
      box = rgba(0.1, 0.075, 0.055, 0.98), boxBorder = rgba(0.75, 0.55, 0.3, 0.6),
      inset = rgba(0, 0, 0, 0.25), insetBorder = rgba(0.75, 0.55, 0.3, 0.3),
      hud = rgba(0.13, 0.1, 0.075, 0.96), hudBorder = rgba(0.45, 0.3, 0.15, 1),
      title = rgba(0.98, 0.92, 0.8), text = rgba(0.92, 0.85, 0.72), sub = rgba(0.72, 0.62, 0.48),
      label = rgba(0.78, 0.65, 0.46), dim = rgba(0.52, 0.45, 0.35), logo = rgba(0.92, 0.7, 0.34),
      gold = rgba(0.95, 0.76, 0.3), icon = rgba(0.85, 0.68, 0.42),
      ribbon = rgba(0.62, 0.14, 0.1), seal = rgba(0.68, 0.12, 0.09), pin = rgba(0.95, 0.85, 0.65), route = rgba(0.86, 0.66, 0.32),
    },
    shape = shapes("round", 5, 3, { card = { corner = "scoop", radius = 7, border = 1 }, box = { corner = "round", radius = 3, border = 1 },
      inset = { corner = "scoop", radius = 5, border = 1 }, button = { corner = "notch", radius = 4, border = 1 },
      nav = { corner = "square", radius = 0, border = 0 }, hud = { corner = "scoop", radius = 8, border = 2 } }),
    art = {
      window = { tex = "bg_parchment", alpha = 0.16, color = rgba(1, 0.85, 0.6), size = 512, burn = 0.7, burnColor = rgba(0, 0, 0) },
      sidebar = { tex = "bg_leather", alpha = 0.35, color = rgba(0.5, 0.35, 0.22), size = 256 },
      hud = { tex = "bg_parchment", alpha = 0.14, color = rgba(1, 0.85, 0.6), size = 512, burn = 0.5, burnColor = rgba(0, 0, 0) },
    },
    glow = { window = { size = 16, alpha = 0.08, color = rgba(1, 0.65, 0.25) } },
    sounds = { drop = "coin", goal = "seal", target = "quill", wish = "chime", alert = "page" },
  } },
  { id = "neonbook", t = {
    name = "Neon Ledger", desc = "The ledger after midnight: black pages, pale ink and neon green ribbons, seals and glow.",
    font = { display = "archivo", heading = "garamond", body = "garamond", scale = 1.06, upper = true },
    nav = "ribbon",
    color = {
      accent = rgba(0.27, 1, 0.16), onAccent = rgba(0.02, 0.04, 0.02),
      window = rgba(0.045, 0.05, 0.042, 0.99), windowBorder = rgba(0.27, 1, 0.16, 0.45),
      sidebar = rgba(0.028, 0.032, 0.027, 1), header = rgba(0, 0, 0, 0), line = rgba(0.6, 1, 0.55, 0.1), overlay = rgba(0.85, 1, 0.8, 1),
      card = rgba(0.7, 1, 0.6, 0.035), cardBorder = rgba(0.27, 1, 0.16, 0.22),
      box = rgba(0.06, 0.07, 0.058, 0.98), boxBorder = rgba(0.27, 1, 0.16, 0.4),
      inset = rgba(0, 0, 0, 0.35), insetBorder = rgba(0.27, 1, 0.16, 0.18),
      hud = rgba(0.045, 0.05, 0.042, 0.95), hudBorder = rgba(0.27, 1, 0.16, 0.55),
      title = rgba(0.95, 1, 0.92), text = rgba(0.88, 0.92, 0.84), sub = rgba(0.66, 0.72, 0.62),
      label = rgba(0.62, 0.78, 0.56), dim = rgba(0.5, 0.56, 0.47), logo = rgba(0.27, 1, 0.16),
      gold = rgba(0.96, 0.82, 0.3), icon = rgba(0.27, 1, 0.16), kept = rgba(0.27, 1, 0.16),
      ribbon = rgba(0.2, 0.85, 0.12), seal = rgba(0.16, 0.75, 0.1), pin = rgba(0.27, 1, 0.16), route = rgba(0.27, 1, 0.16),
    },
    shape = shapes("round", 5, 1, { card = { corner = "scoop", radius = 7, border = 1 }, box = { corner = "round", radius = 3, border = 1 },
      inset = { corner = "scoop", radius = 5, border = 1 }, button = { corner = "slant", radius = 0, border = 1 },
      nav = { corner = "square", radius = 0, border = 0 }, hud = { corner = "scoop", radius = 8, border = 1 } }),
    art = {
      window = { tex = "bg_parchment", alpha = 0.06, color = rgba(0.6, 1, 0.5), size = 512, burn = 0.8, burnColor = rgba(0, 0, 0) },
      sidebar = { tex = "bg_pixels", alpha = 0.05, color = rgba(0.6, 1, 0.5), size = 256 },
      nav = { tex = "bg_pixels", alpha = 0.12, color = rgba(0, 0, 0), size = 128 },
      hud = { tex = "bg_parchment", alpha = 0.05, color = rgba(0.6, 1, 0.5), size = 512, burn = 0.6, burnColor = rgba(0, 0, 0) },
    },
    glow = { window = { size = 18, alpha = 0.14, color = rgba(0.27, 1, 0.16) }, hud = { size = 12, alpha = 0.12, color = rgba(0.27, 1, 0.16) } },
    map = { ring = 1, glow = 0.55, ribbon = true, arrows = true },
    sounds = { drop = "coin", goal = "seal", target = "quill", wish = "chime", alert = "page" },
  } },
  { id = "runestone", t = {
    name = "Runestone", desc = "Carved stone slabs with glowing runes: corner brackets instead of borders, bracketed tabs.",
    font = { display = "fell", heading = "fell", body = "game", scale = 1.04, upper = true },
    nav = "bracket",
    color = {
      accent = rgba(0.45, 0.78, 1), onAccent = rgba(0.03, 0.06, 0.1),
      window = rgba(0.11, 0.115, 0.125, 0.98), windowBorder = rgba(0.45, 0.78, 1, 0.9),
      sidebar = rgba(0.075, 0.08, 0.09, 0.96), line = rgba(0.7, 0.8, 0.9, 0.1), overlay = rgba(0.75, 0.9, 1, 1),
      card = rgba(0.2, 0.21, 0.23, 0.55), cardBorder = rgba(0.45, 0.78, 1, 0.55),
      box = rgba(0.09, 0.095, 0.105, 0.97), boxBorder = rgba(0.45, 0.78, 1, 0.6),
      inset = rgba(0.03, 0.035, 0.04, 0.5), insetBorder = rgba(0.45, 0.78, 1, 0.35),
      hud = rgba(0.11, 0.115, 0.125, 0.95), hudBorder = rgba(0.45, 0.78, 1, 0.9),
      title = rgba(0.93, 0.95, 0.97), text = rgba(0.86, 0.88, 0.9), sub = rgba(0.6, 0.64, 0.68),
      label = rgba(0.6, 0.72, 0.82), dim = rgba(0.44, 0.47, 0.5), logo = rgba(0.55, 0.85, 1),
      icon = rgba(0.6, 0.82, 1), ribbon = rgba(0.45, 0.78, 1), route = rgba(0.45, 0.78, 1), pin = rgba(0.6, 0.85, 1),
    },
    shape = {
      window = { corner = "cut", radius = 12, border = 2, style = "brackets" },
      card = { corner = "cut", radius = 8, border = 2, style = "brackets" },
      box = { corner = "cut", radius = 4, border = 1 }, inset = { corner = "cut", radius = 4, border = 1, style = "brackets" },
      button = { corner = "cut", radius = 5, border = 1, style = "brackets" }, nav = { corner = "square", radius = 0, border = 0 },
      hud = { corner = "cut", radius = 8, border = 2, style = "brackets" },
    },
    art = {
      window = { tex = "bg_stone", alpha = 0.3, color = rgba(0.55, 0.58, 0.62), size = 256, vignette = 0.6 },
      sidebar = { tex = "bg_stone", alpha = 0.35, color = rgba(0.45, 0.48, 0.52), size = 256 },
      card = { tex = "bg_stone", alpha = 0.12, color = rgba(0.7, 0.75, 0.8), size = 256 },
      hud = { tex = "bg_stone", alpha = 0.28, color = rgba(0.55, 0.58, 0.62), size = 256 },
    },
    glow = { card = { size = 6, alpha = 0.12 }, window = { size = 12, alpha = 0.15 } },
    map = { glow = 0.4 },
  } },
  { id = "grove", t = {
    name = "Grove", desc = "Living wood and moss: leaf-shaped panels rounded on two corners, a gem marks the open tab.",
    font = { display = "marcellus", heading = "marcellus", body = "game", upper = false },
    nav = "dot",
    color = {
      accent = rgba(0.62, 0.86, 0.38), onAccent = rgba(0.05, 0.1, 0.03),
      window = rgba(0.075, 0.1, 0.065, 0.98), windowBorder = rgba(0.45, 0.6, 0.3, 0.85),
      sidebar = rgba(0.05, 0.07, 0.045, 0.95), line = rgba(0.75, 0.95, 0.55, 0.1), overlay = rgba(0.8, 1, 0.65, 1),
      card = rgba(0.16, 0.22, 0.12, 0.5), cardBorder = rgba(0.45, 0.6, 0.3, 0.5),
      box = rgba(0.06, 0.085, 0.05, 0.97), boxBorder = rgba(0.45, 0.6, 0.3, 0.65),
      inset = rgba(0.02, 0.035, 0.015, 0.45), insetBorder = rgba(0.45, 0.6, 0.3, 0.3),
      hud = rgba(0.075, 0.1, 0.065, 0.95), hudBorder = rgba(0.45, 0.6, 0.3, 0.85),
      title = rgba(0.95, 0.98, 0.88), text = rgba(0.88, 0.92, 0.82), sub = rgba(0.62, 0.68, 0.55),
      label = rgba(0.7, 0.8, 0.55), dim = rgba(0.45, 0.5, 0.4), logo = rgba(0.72, 0.92, 0.45),
      icon = rgba(0.65, 0.85, 0.45), ribbon = rgba(0.62, 0.86, 0.38), route = rgba(0.75, 0.95, 0.45), pin = rgba(0.8, 1, 0.6),
    },
    shape = {
      window = { corner = "round", corners = { "round", "square", "square", "round" }, radius = 22, border = 2 },
      card = { corner = "round", corners = { "round", "square", "square", "round" }, radius = 14, border = 1 },
      box = { corner = "round", corners = { "round", "square", "square", "round" }, radius = 8, border = 1 },
      inset = { corner = "round", corners = { "round", "square", "square", "round" }, radius = 8, border = 1 },
      button = { corner = "round", corners = { "round", "square", "square", "round" }, radius = 9, border = 1 },
      nav = { corner = "square", radius = 0, border = 0 },
      hud = { corner = "round", corners = { "round", "square", "square", "round" }, radius = 14, border = 2 },
    },
    art = {
      window = { tex = "bg_wood", alpha = 0.18, color = rgba(0.45, 0.6, 0.3), size = 256, vignette = 0.55 },
      sidebar = { tex = "bg_leather", alpha = 0.3, color = rgba(0.35, 0.45, 0.25), size = 256 },
      card = { tex = "bg_grain", alpha = 0.06, color = rgba(0.8, 1, 0.6), size = 128 },
      hud = { tex = "bg_wood", alpha = 0.16, color = rgba(0.45, 0.6, 0.3), size = 256 },
    },
    glow = { window = { size = 14, alpha = 0.1, color = rgba(0.5, 0.9, 0.3) } },
    map = { glow = 0.3 },
  } },
  { id = "bazaar", t = {
    name = "Bazaar", desc = "A loud market stall: striped awnings, ticket-notched panels with double borders, folder tabs.",
    font = { display = "exo", heading = "exo", body = "game", upper = true },
    nav = "tab",
    color = {
      accent = rgba(1, 0.78, 0.2), onAccent = rgba(0.15, 0.05, 0.02),
      window = rgba(0.2, 0.06, 0.05, 0.98), windowBorder = rgba(1, 0.78, 0.2, 0.9),
      sidebar = rgba(0.13, 0.035, 0.03, 0.97), line = rgba(1, 0.85, 0.5, 0.14), overlay = rgba(1, 0.9, 0.6, 1),
      card = rgba(0.32, 0.1, 0.07, 0.6), cardBorder = rgba(1, 0.78, 0.2, 0.55),
      box = rgba(0.16, 0.05, 0.04, 0.97), boxBorder = rgba(1, 0.78, 0.2, 0.7),
      inset = rgba(0.08, 0.02, 0.015, 0.5), insetBorder = rgba(1, 0.78, 0.2, 0.35),
      hud = rgba(0.2, 0.06, 0.05, 0.95), hudBorder = rgba(1, 0.78, 0.2, 0.9),
      title = rgba(1, 0.96, 0.85), text = rgba(0.97, 0.9, 0.8), sub = rgba(0.82, 0.68, 0.58),
      label = rgba(1, 0.78, 0.45), dim = rgba(0.6, 0.45, 0.4), logo = rgba(1, 0.8, 0.25),
      icon = rgba(1, 0.8, 0.4), ribbon = rgba(1, 0.78, 0.2), route = rgba(1, 0.8, 0.25),
    },
    shape = {
      window = { corner = "notch", radius = 12, border = 2, style = "double" },
      card = { corner = "notch", radius = 8, border = 1, style = "double" },
      box = { corner = "notch", radius = 5, border = 1 }, inset = { corner = "notch", radius = 5, border = 1 },
      button = { corner = "notch", radius = 5, border = 1, style = "double" }, nav = { corner = "square", radius = 0, border = 0 },
      hud = { corner = "notch", radius = 8, border = 2, style = "double" },
    },
    art = {
      sidebar = { tex = "bg_stripes", alpha = 0.06, color = rgba(1, 0.8, 0.4), size = 128 },
      window = { tex = "bg_linen", alpha = 0.08, color = rgba(1, 0.7, 0.5), size = 128, vignette = 0.5 },
      card = { tex = "bg_stripes", alpha = 0.025, color = rgba(1, 0.85, 0.5), size = 64 },
      hud = { tex = "bg_stripes", alpha = 0.05, color = rgba(1, 0.8, 0.4), size = 128 },
    },
    sounds = { drop = "coin", target = "coin" },
  } },
  { id = "titan", t = {
    name = "Titan Forge", desc = "Machined steel from a titan vault: hex plates, stepped bevels, underlined tabs and a cold cyan glow.",
    font = { display = "rajdhani", heading = "rajdhani", body = "inter", scale = 1.04, upper = true },
    nav = "underline",
    color = {
      accent = rgba(0.3, 0.95, 1), onAccent = rgba(0.02, 0.08, 0.1),
      window = rgba(0.085, 0.095, 0.11, 0.98), windowBorder = rgba(0.55, 0.62, 0.7, 0.9),
      sidebar = rgba(0.06, 0.065, 0.075, 0.96), line = rgba(0.75, 0.85, 0.95, 0.1), overlay = rgba(0.8, 0.95, 1, 1),
      card = rgba(0.16, 0.18, 0.21, 0.6), cardBorder = rgba(0.55, 0.62, 0.7, 0.55),
      box = rgba(0.07, 0.08, 0.095, 0.97), boxBorder = rgba(0.55, 0.62, 0.7, 0.7),
      inset = rgba(0.02, 0.025, 0.03, 0.5), insetBorder = rgba(0.3, 0.95, 1, 0.3),
      hud = rgba(0.085, 0.095, 0.11, 0.95), hudBorder = rgba(0.3, 0.95, 1, 0.7),
      title = rgba(0.95, 0.98, 1), text = rgba(0.86, 0.9, 0.94), sub = rgba(0.58, 0.64, 0.7),
      label = rgba(0.55, 0.85, 0.92), dim = rgba(0.42, 0.47, 0.52), logo = rgba(0.4, 0.95, 1),
      icon = rgba(0.5, 0.9, 0.98), ribbon = rgba(0.3, 0.95, 1), route = rgba(0.3, 0.95, 1), pin = rgba(0.5, 0.95, 1),
    },
    shape = {
      window = { corner = "bevel", radius = 16, border = 2 },
      card = { corner = "hex", radius = 10, border = 1 },
      box = { corner = "bevel", radius = 8, border = 1 }, inset = { corner = "hex", radius = 6, border = 1 },
      button = { corner = "hex", radius = 7, border = 1 }, nav = { corner = "square", radius = 0, border = 0 },
      hud = { corner = "hex", radius = 10, border = 2 },
    },
    art = {
      window = { tex = "bg_hex", alpha = 0.06, color = rgba(0.5, 0.9, 1), size = 128, vignette = 0.5, shine = 0.04 },
      sidebar = { tex = "bg_iron", alpha = 0.25, color = rgba(0.6, 0.68, 0.78), size = 256 },
      card = { tex = "bg_iron", alpha = 0.08, color = rgba(0.75, 0.85, 0.95), size = 256 },
      hud = { tex = "bg_hex", alpha = 0.06, color = rgba(0.5, 0.9, 1), size = 128 },
    },
    glow = { window = { size = 10, alpha = 0.16 }, hud = { size = 8, alpha = 0.2 } },
    map = { glow = 0.5, ring = 1 },
  } },
  { id = "lacquer", t = {
    name = "Lacquer", desc = "Red lacquer and jade: panels rounded only at the top like folded screens, wide tabs on the page.",
    font = { display = "garamond", heading = "garamond", body = "game", scale = 1.06, upper = true },
    nav = "fill",
    color = {
      accent = rgba(0.35, 0.82, 0.62), onAccent = rgba(0.03, 0.1, 0.07),
      window = rgba(0.27, 0.05, 0.05, 0.98), windowBorder = rgba(0.82, 0.62, 0.28, 0.9),
      sidebar = rgba(0.09, 0.03, 0.03, 0.97), line = rgba(1, 0.85, 0.6, 0.13), overlay = rgba(1, 0.9, 0.75, 1),
      card = rgba(0.12, 0.02, 0.02, 0.45), cardBorder = rgba(0.82, 0.62, 0.28, 0.5),
      box = rgba(0.18, 0.035, 0.035, 0.97), boxBorder = rgba(0.82, 0.62, 0.28, 0.65),
      inset = rgba(0.06, 0.01, 0.01, 0.45), insetBorder = rgba(0.82, 0.62, 0.28, 0.3),
      hud = rgba(0.27, 0.05, 0.05, 0.95), hudBorder = rgba(0.82, 0.62, 0.28, 0.9),
      title = rgba(1, 0.95, 0.86), text = rgba(0.96, 0.9, 0.82), sub = rgba(0.82, 0.68, 0.6),
      label = rgba(0.9, 0.74, 0.5), dim = rgba(0.62, 0.45, 0.42), logo = rgba(0.95, 0.75, 0.35),
      gold = rgba(0.98, 0.8, 0.35), icon = rgba(0.45, 0.85, 0.65), ribbon = rgba(0.35, 0.82, 0.62), route = rgba(0.35, 0.82, 0.62),
    },
    shape = {
      window = { corner = "round", corners = { "round", "round", "square", "square" }, radius = 20, border = 2 },
      card = { corner = "round", corners = { "round", "round", "square", "square" }, radius = 12, border = 1, style = "double" },
      box = { corner = "round", corners = { "round", "round", "square", "square" }, radius = 6, border = 1 },
      inset = { corner = "round", corners = { "round", "round", "square", "square" }, radius = 6, border = 1 },
      button = { corner = "round", corners = { "round", "round", "square", "square" }, radius = 8, border = 1 },
      nav = { corner = "round", radius = 10, border = 0 },
      hud = { corner = "round", corners = { "round", "round", "square", "square" }, radius = 12, border = 2 },
    },
    art = {
      window = { tex = "bg_linen", alpha = 0.07, color = rgba(1, 0.7, 0.6), size = 128, vignette = 0.55, shine = 0.06 },
      sidebar = { tex = "bg_paper", alpha = 0.12, color = rgba(1, 0.75, 0.6), size = 256 },
      hud = { tex = "bg_linen", alpha = 0.06, color = rgba(1, 0.7, 0.6), size = 128 },
    },
  } },
  { id = "contrast", t = {
    name = "High contrast", desc = "Pure black, white text and bold yellow. Easy to read.",
    font = { display = "interBold", heading = "interBold", body = "interBold", scale = 1.08, upper = false },
    nav = "fill",
    color = {
      accent = rgba(1, 0.86, 0), onAccent = rgba(0, 0, 0),
      window = rgba(0, 0, 0, 1), windowBorder = rgba(1, 1, 1, 0.9),
      sidebar = rgba(0, 0, 0, 1), line = rgba(1, 1, 1, 0.35),
      card = rgba(0.06, 0.06, 0.06, 1), cardBorder = rgba(1, 1, 1, 0.45),
      box = rgba(0, 0, 0, 1), boxBorder = rgba(1, 1, 1, 0.6),
      inset = rgba(1, 1, 1, 0.08), insetBorder = rgba(1, 1, 1, 0.4),
      hud = rgba(0, 0, 0, 0.95), hudBorder = rgba(1, 1, 1, 0.9),
      title = rgba(1, 1, 1), text = rgba(1, 1, 1), sub = rgba(0.85, 0.85, 0.85),
      label = rgba(1, 0.86, 0), dim = rgba(0.7, 0.7, 0.7), logo = rgba(1, 0.86, 0),
      icon = rgba(1, 1, 1),
      gold = rgba(1, 0.86, 0), cost = rgba(1, 0.4, 0.75), kept = rgba(0.3, 0.75, 1),
    },
    shape = shapes("square", 0, 2, { card = { corner = "square", radius = 0, border = 1 }, nav = { corner = "square", radius = 0, border = 0 } }),
  } },
}
T.BY_ID = {}
for _, tp in ipairs(T.TEMPLATES) do
  tp.theme = merge(BASE, tp.t)
  tp.theme.id = tp.id
  T.BY_ID[tp.id] = tp
end

-- Color sets for gains and losses: the default, and one that people with
-- red-green color blindness can tell apart (blue and orange).
T.PALETTES = {
  default = nil,
  safe = { gold = rgba(0.95, 0.75, 0.2), cost = rgba(0.95, 0.55, 0.15), kept = rgba(0.3, 0.6, 1), good = rgba(0.3, 0.65, 1), bad = rgba(1, 0.55, 0.15) },
}

---------------------------------------------------------------------------
-- The active theme
---------------------------------------------------------------------------
-- settings.theme = { base = template id, custom = { overrides }, perChar = { [charKey] = { base, custom } },
--   scale, fontScale, opacity, compact, palette }
local cur = BASE
T.current = cur

local function themeSettings()
  local s = ns.db and ns.db.settings
  if not s then return {} end
  s.theme = s.theme or {}
  return s.theme
end
T.Settings = themeSettings

-- The theme choice that applies to the character you play.
function T.Choice()
  local st = themeSettings()
  local pc = st.perChar and ns.charKey and st.perChar[ns.charKey]
  if pc then return pc, true end
  return st, false
end

-- Readable text on every theme: each text color must reach a minimum
-- contrast against the window color. Colors that fall short are moved
-- toward white (dark themes) or black (light themes) until they do.
local function lum(c)
  local function ch(v) v = v or 0 return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  return 0.2126 * ch(c[1]) + 0.7152 * ch(c[2]) + 0.0722 * ch(c[3])
end
local function ratio(a, b)
  local la, lb = lum(a), lum(b)
  if la < lb then la, lb = lb, la end
  return (la + 0.05) / (lb + 0.05)
end
T.Contrast = ratio
-- The art over the window lightens or darkens it a little, so aim a bit higher.
local MIN_CONTRAST = { dim = 4.2, sub = 4.8, label = 4.8, icon = 3.5, text = 7, title = 8.5, gold = 5, logo = 4.5 }
local function readable(th)
  local col = th.color
  local bg = col and col.window
  if not bg then return end
  local toward = lum(bg) > 0.4 and 0 or 1
  for key, need in pairs(MIN_CONTRAST) do
    local c = col[key]
    if type(c) == "table" and ratio(c, bg) < need then
      local r, g, b = c[1], c[2], c[3]
      for _ = 1, 40 do
        r, g, b = r + (toward - r) * 0.06, g + (toward - g) * 0.06, b + (toward - b) * 0.06
        if ratio({ r, g, b }, bg) >= need then break end
      end
      col[key] = rgba(r, g, b, c[4])
    end
  end
end
T.Readable = readable

function T.Build(base, custom)
  local tp = T.BY_ID[base or "book"] or T.BY_ID.book
  local th = merge(tp.theme, custom or {})
  th.id = tp.id
  readable(th)
  return th
end

function T.Get() return cur end
function T.C(key) return cur.color[key] or BASE.color[key] or rgba(1, 0, 1) end

-- Mutate a color list in place, so every place that holds it sees the change.
local function setInto(dst, src)
  if not (dst and src) then return end
  dst[1], dst[2], dst[3] = src[1], src[2], src[3]
  if dst[4] ~= nil or src[4] ~= nil then dst[4] = src[4] end
end

---------------------------------------------------------------------------
-- Skins
---------------------------------------------------------------------------
local skins = setmetatable({}, { __mode = "k" })
T.skins = skins

local CORNER_TC = { { 0, 1, 0, 1 }, { 1, 0, 0, 1 }, { 0, 1, 1, 0 }, { 1, 0, 1, 0 } } -- TL, TR, BL, BR
local CORNER_PT = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }

local function tex(f, layer, sub)
  local t = f:CreateTexture(nil, layer)
  if t.SetDrawLayer then t:SetDrawLayer(layer, sub or 0) end
  t:SetTexture(FLAT)
  return t
end

local function newSkin(f)
  local s = { f = f, fill = {}, stroke = {}, line = {}, glow = {} }
  -- Fill: 4 corners, 4 strips, center.
  for i = 1, 9 do s.fill[i] = tex(f, "BACKGROUND", -8) end
  -- Art layers.
  s.art = tex(f, "BACKGROUND", -7)
  s.vig = tex(f, "BACKGROUND", -6)
  s.burn = tex(f, "BACKGROUND", -6)
  s.shine = tex(f, "BACKGROUND", -6)
  -- Border: 4 corner strokes, 4 lines.
  for i = 1, 4 do s.stroke[i] = tex(f, "BORDER", -8) end
  for i = 1, 4 do s.line[i] = tex(f, "BORDER", -8) end
  -- Second line (double borders) and bracket arms.
  s.inner, s.arm = {}, {}
  for i = 1, 4 do s.inner[i] = tex(f, "BORDER", -7) end
  for i = 1, 8 do s.arm[i] = tex(f, "BORDER", -8) end
  -- Outer glow: 4 corners, 4 edges.
  for i = 1, 8 do s.glow[i] = tex(f, "BACKGROUND", -8) end
  s.fillC, s.borderC = { 0, 0, 0, 0 }, { 0, 0, 0, 0 }
  return s
end

local function strokeTex(kind, b, r)
  local w = math.max(1, math.min(3, math.floor((b / math.max(r, 1)) * 8 + 0.5)))
  return ART .. kind .. "_stroke" .. w
end

-- Lay the pieces out for a shape. Anchors follow the frame, so size changes
-- need no work, except the slant, whose caps depend on the height.
local function layout(s, shape)
  local f = s.f
  local corner = shape.corner or "square"
  if corner ~= "slant" and not CORNER_OK[corner] then corner = "square" end
  -- Mixed corners: shape.corners = { top left, top right, bottom left, bottom right }.
  local mixed = type(shape.corners) == "table" and corner ~= "slant" and shape.corners or nil
  local r = (corner == "square" and not mixed) and 0 or (shape.radius or 0)
  local b = shape.border or 1
  s.corner, s.r, s.b = corner, r, b
  local F, S, L = s.fill, s.stroke, s.line
  if s.inner then
    for _, t in ipairs(s.inner) do t:ClearAllPoints() t:Hide() end
    for _, t in ipairs(s.arm) do t:ClearAllPoints() t:Hide() end
  end
  for _, t in ipairs(F) do t:ClearAllPoints() t:Show() end
  for _, t in ipairs(S) do t:ClearAllPoints() t:Hide() end
  for _, t in ipairs(L) do t:ClearAllPoints() t:Show() end

  if corner == "slant" then
    local h = f:GetHeight() or 24
    local cw = math.max(4, math.floor(h * 0.38 + 0.5))
    s.cw = cw
    -- Left cap, middle, right cap; strips and corners unused.
    F[1]:SetTexture(ART .. "cut_fill") F[1]:SetTexCoord(0, 1, 0, 1)
    F[1]:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0) F[1]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0) F[1]:SetWidth(cw)
    F[2]:SetTexture(ART .. "cut_fill") F[2]:SetTexCoord(1, 0, 1, 0)
    F[2]:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0) F[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0) F[2]:SetWidth(cw)
    F[9]:SetTexture(FLAT) F[9]:SetTexCoord(0, 1, 0, 1)
    F[9]:SetPoint("TOPLEFT", f, "TOPLEFT", cw, 0) F[9]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -cw, 0)
    for i = 3, 8 do F[i]:Hide() end
    if b > 0 then
      local st = strokeTex("cut", b, h * 0.38)
      S[1]:SetTexture(st) S[1]:SetTexCoord(0, 1, 0, 1) S[1]:SetAllPoints(F[1]) S[1]:Show()
      S[4]:SetTexture(st) S[4]:SetTexCoord(1, 0, 1, 0) S[4]:SetAllPoints(F[2]) S[4]:Show()
      L[1]:SetPoint("TOPLEFT", f, "TOPLEFT", cw, 0) L[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0) L[1]:SetHeight(b)
      L[2]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0) L[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -cw, 0) L[2]:SetHeight(b)
      L[3]:Hide() L[4]:Hide()
    else
      for _, t in ipairs(L) do t:Hide() end
    end
    if not s.sizeHook and f.HookScript then
      s.sizeHook = true
      f:HookScript("OnSizeChanged", function() if s.corner == "slant" then layout(s, s.shape) T.Paint(s) end end)
    end
    s.shape = shape
    return
  end
  s.shape = shape

  local function cornerOf(i)
    local c = mixed and mixed[i] or corner
    return CORNER_OK[c] and c or "square"
  end
  -- Corners.
  for i = 1, 4 do
    local t = F[i]
    if r > 0 then
      local ci = cornerOf(i)
      t:SetTexture(ci ~= "square" and (ART .. ci .. "_fill") or FLAT)
      local c = CORNER_TC[i]
      t:SetTexCoord(c[1], c[2], c[3], c[4])
      t:SetSize(r, r)
      t:SetPoint(CORNER_PT[i], f, CORNER_PT[i], 0, 0)
    else
      t:Hide()
    end
  end
  -- Strips: top, bottom (between corners, r tall); left, right (r wide).
  for i = 5, 8 do F[i]:SetTexture(FLAT) F[i]:SetTexCoord(0, 1, 0, 1) if r <= 0 then F[i]:Hide() end end
  if r > 0 then
    F[5]:SetPoint("TOPLEFT", f, "TOPLEFT", r, 0) F[5]:SetPoint("TOPRIGHT", f, "TOPRIGHT", -r, 0) F[5]:SetHeight(r)
    F[6]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", r, 0) F[6]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -r, 0) F[6]:SetHeight(r)
    F[7]:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -r) F[7]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, r) F[7]:SetWidth(r)
    F[8]:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -r) F[8]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, r) F[8]:SetWidth(r)
  end
  F[9]:SetTexture(FLAT) F[9]:SetTexCoord(0, 1, 0, 1)
  F[9]:SetPoint("TOPLEFT", f, "TOPLEFT", r, -r) F[9]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -r, r)

  -- Border.
  if b > 0 then
    if r > 0 then
      for i = 1, 4 do
        local t = S[i]
        t:SetTexture(strokeTex(cornerOf(i), b, r))
        local c = CORNER_TC[i]
        t:SetTexCoord(c[1], c[2], c[3], c[4])
        t:SetSize(r, r)
        t:SetPoint(CORNER_PT[i], f, CORNER_PT[i], 0, 0)
        t:Show()
      end
    end
    L[1]:SetPoint("TOPLEFT", f, "TOPLEFT", r, 0) L[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT", -r, 0) L[1]:SetHeight(b)
    L[2]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", r, 0) L[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -r, 0) L[2]:SetHeight(b)
    L[3]:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -r) L[3]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, r) L[3]:SetWidth(b)
    L[4]:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -r) L[4]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, r) L[4]:SetWidth(b)
    local style = shape.style
    if style == "double" then
      -- A thin second line inside the first.
      local d = b + 2
      local I = s.inner
      I[1]:SetPoint("TOPLEFT", f, "TOPLEFT", r + d, -d) I[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT", -r - d, -d) I[1]:SetHeight(1)
      I[2]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", r + d, d) I[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -r - d, d) I[2]:SetHeight(1)
      I[3]:SetPoint("TOPLEFT", f, "TOPLEFT", d, -r - d) I[3]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", d, r + d) I[3]:SetWidth(1)
      I[4]:SetPoint("TOPRIGHT", f, "TOPRIGHT", -d, -r - d) I[4]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -d, r + d) I[4]:SetWidth(1)
      for _, t in ipairs(I) do t:Show() end
    elseif style == "brackets" then
      -- Only the corners and a short arm along each edge.
      for _, t in ipairs(L) do t:Hide() end
      local a = math.max(10, math.floor(r * 1.2 + 8))
      local A = s.arm
      local pts = { { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }
      for i, p in ipairs(pts) do
        local h, v = A[i * 2 - 1], A[i * 2]
        h:SetPoint(p[1], f, p[1], p[2] * r, 0) h:SetSize(a, b)
        v:SetPoint(p[1], f, p[1], 0, p[3] * r) v:SetSize(b, a)
        h:Show() v:Show()
      end
    end
  else
    for _, t in ipairs(L) do t:Hide() end
  end
end

-- Color the fill and the border.
function T.Paint(s)
  local c, d = s.fillC, s.borderC
  for _, t in ipairs(s.fill) do t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
  for _, t in ipairs(s.stroke) do t:SetVertexColor(d[1], d[2], d[3], d[4] or 1) end
  for _, t in ipairs(s.line) do t:SetVertexColor(d[1], d[2], d[3], d[4] or 1) end
  if s.inner then
    for _, t in ipairs(s.inner) do t:SetVertexColor(d[1], d[2], d[3], (d[4] or 1) * 0.55) end
    for _, t in ipairs(s.arm) do t:SetVertexColor(d[1], d[2], d[3], d[4] or 1) end
  end
end

local function art(s, a)
  local f, r = s.f, s.r or 0
  -- Art layers are plain rectangles: on shaped corners (scoop, cut, notch...)
  -- keep them out of the corner squares, or they fill in what the shape cut away.
  local inset = 0
  if a and a.tex and a.tex ~= "" and (a.alpha or 0) > 0 then
    local p = texPath(a.tex)
    s.art:SetTexture(p, "REPEAT", "REPEAT")
    if s.art.SetHorizTile then s.art:SetHorizTile(true) s.art:SetVertTile(true) end
    s.art:ClearAllPoints()
    s.art:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    s.art:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
    local c = a.color or rgba(1, 1, 1)
    s.art:SetVertexColor(c[1], c[2], c[3], a.alpha)
    if s.art.SetBlendMode then s.art:SetBlendMode(a.blend or "BLEND") end
    -- Tile size: texture coordinates follow the frame size.
    s.tile = a.size or 256
    s.art:Show()
  else
    s.art:Hide()
    s.tile = nil
  end
  if a and (a.vignette or 0) > 0 then
    s.vig:SetTexture(ART .. "vignette")
    s.vig:SetTexCoord(0, 1, 0, 1)
    s.vig:ClearAllPoints()
    s.vig:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    s.vig:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
    s.vig:SetVertexColor(0, 0, 0, a.vignette)
    s.vig:Show()
  else
    s.vig:Hide()
  end
  -- Burnt page edges (stretched), in the theme's ink.
  if a and (a.burn or 0) > 0 then
    s.burn:SetTexture(ART .. "edge_burn")
    s.burn:SetTexCoord(0, 1, 0, 1)
    s.burn:ClearAllPoints()
    s.burn:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    s.burn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -inset, inset)
    local c = a.burnColor or rgba(0.35, 0.2, 0.08)
    s.burn:SetVertexColor(c[1], c[2], c[3], a.burn)
    s.burn:Show()
  else
    s.burn:Hide()
  end
  if a and (a.shine or 0) > 0 then
    s.shine:SetTexture(ART .. "gradient")
    s.shine:SetTexCoord(0, 1, 0, 1)
    s.shine:ClearAllPoints()
    s.shine:SetPoint("TOPLEFT", f, "TOPLEFT", inset, -inset)
    s.shine:SetPoint("TOPRIGHT", f, "TOPRIGHT", -inset, -inset)
    s.shine:SetHeight(48)
    local o = T.C("overlay")
    s.shine:SetVertexColor(o[1], o[2], o[3], a.shine)
    s.shine:Show()
  else
    s.shine:Hide()
  end
end

-- Art layers are rectangles, but shaped corners (round, scoop, cut...) cut the
-- corner squares away. So each layer is laid as a cross: a full-width band
-- between the corners and two strips above and below it, leaving the r x r
-- corner squares to the shaped fill. Texture coordinates run on across the
-- three pieces, so tiled art and stretched edges stay seamless.
local CROSS = { "art", "vig", "burn" }
local function crossPiece(s, key, i)
  s.extra = s.extra or {}
  local id = key .. i
  local t = s.extra[id]
  if not t then
    local main = s[key]
    local layer, sub = "BACKGROUND", -7
    if main.GetDrawLayer then layer, sub = main:GetDrawLayer() end
    t = tex(s.f, layer or "BACKGROUND", sub or -7)
    s.extra[id] = t
  end
  return t
end

local function tileCoords(s)
  local f = s.f
  local w, h = tonumber((f:GetWidth())) or 0, tonumber((f:GetHeight())) or 0
  local r = (s.corner and s.corner ~= "square") and (s.r or 0) or 0
  if r * 2 >= h or r * 2 >= w then r = 0 end
  for _, key in ipairs(CROSS) do
    local main = s[key]
    local tiled = key == "art" and s.tile
    local shown = main:IsShown()
    -- What part of the texture a frame rectangle shows.
    local function coords(t, x0, y0, x1, y1)
      if w <= 0 or h <= 0 then return end
      if tiled then t:SetTexCoord(x0 / s.tile, x1 / s.tile, y0 / s.tile, y1 / s.tile)
      else t:SetTexCoord(x0 / w, x1 / w, y0 / h, y1 / h) end
    end
    main:ClearAllPoints()
    main:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -r)
    main:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, r)
    coords(main, 0, r, w, h - r)
    for i = 1, 2 do
      local t = crossPiece(s, key, i)
      if shown and r > 0 then
        t:SetTexture(main:GetTexture(), tiled and "REPEAT" or nil, tiled and "REPEAT" or nil)
        if tiled and t.SetHorizTile then t:SetHorizTile(true) t:SetVertTile(true) end
        local cr, cg, cb, ca = main:GetVertexColor()
        t:SetVertexColor(cr or 1, cg or 1, cb or 1, ca or 1)
        if t.SetBlendMode and main.GetBlendMode then t:SetBlendMode(main:GetBlendMode() or "BLEND") end
        t:ClearAllPoints()
        if i == 1 then
          t:SetPoint("TOPLEFT", f, "TOPLEFT", r, 0) t:SetPoint("TOPRIGHT", f, "TOPRIGHT", -r, 0)
          coords(t, r, 0, w - r, r)
        else
          t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", r, 0) t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -r, 0)
          coords(t, r, h - r, w - r, h)
        end
        t:SetHeight(r)
        t:Show()
      else
        t:Hide()
      end
    end
  end
end

local function glow(s, g)
  local f = s.f
  local G = s.glow
  if not (g and (g.size or 0) > 0 and (g.alpha or 0) > 0) then
    for _, t in ipairs(G) do t:Hide() end
    return
  end
  local z, a = g.size, g.alpha
  local c = g.color or T.C("accent")
  for i = 1, 4 do
    local t = G[i]
    t:SetTexture(ART .. "glow_corner")
    local tc = CORNER_TC[i]
    t:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
    t:SetSize(z, z)
    t:ClearAllPoints()
    local dx = (i == 1 or i == 3) and -z or z
    local dy = (i <= 2) and z or -z
    t:SetPoint(CORNER_PT[i], f, CORNER_PT[i], dx, dy)
  end
  -- Edges: left, right, top, bottom.
  local e = ART .. "glow_edge"
  G[5]:SetTexture(e) G[5]:SetTexCoord(0, 1, 0, 1)
  G[5]:ClearAllPoints() G[5]:SetPoint("TOPRIGHT", f, "TOPLEFT", 0, 0) G[5]:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", 0, 0) G[5]:SetWidth(z)
  G[6]:SetTexture(e) G[6]:SetTexCoord(1, 0, 0, 1)
  G[6]:ClearAllPoints() G[6]:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, 0) G[6]:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", 0, 0) G[6]:SetWidth(z)
  G[7]:SetTexture(e) G[7]:SetTexCoord(0, 0, 1, 0, 0, 1, 1, 1)
  G[7]:ClearAllPoints() G[7]:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 0) G[7]:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, 0) G[7]:SetHeight(z)
  G[8]:SetTexture(e) G[8]:SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)
  G[8]:ClearAllPoints() G[8]:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 0) G[8]:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, 0) G[8]:SetHeight(z)
  for _, t in ipairs(G) do
    t:SetVertexColor(c[1], c[2], c[3], a)
    if t.SetBlendMode then t:SetBlendMode("ADD") end
    t:Show()
  end
end

-- Default colors of a surface.
local ROLE_COLORS = {
  window = { "window", "windowBorder" }, sidebar = { "sidebar", "line" }, card = { "card", "cardBorder" },
  box = { "box", "boxBorder" }, inset = { "inset", "insetBorder" }, button = { "box", "boxBorder" },
  nav = { "card", "line" }, hud = { "hud", "hudBorder" }, menu = { "box", "boxBorder" },
}
local ROLE_SHAPE = { window = "window", sidebar = "window", card = "card", box = "box", inset = "inset", button = "button",
  nav = "nav", hud = "hud", menu = "box" }

-- How strong the plain grays that older code writes are, in the default
-- look, per surface: a white overlay of this alpha means "the normal fill",
-- a border of this alpha means "the normal border".
local WHITE_BASE = { card = 0.03, inset = 0.04, box = 0.035, button = 0.035, nav = 0.03, menu = 0.035 }
local BORDER_BASE = { window = 0.35, card = 0.08, box = 0.14, inset = 0.1, button = 0.14, nav = 0.08, hud = 0.9, menu = 0.14, sidebar = 0.08 }
local DARK_BASE = { window = 0.97, hud = 0.94 }

local function isGrayC(r, g, b)
  return math.abs(r - g) < 0.051 and math.abs(g - b) < 0.051 and math.abs(r - b) < 0.051
end

-- A fill asked for by code that predates themes: grays become the theme's
-- fill for the surface (lighter for hover), colors stay as they are.
local function fillFor(s, r, g, b, a)
  a = a or 1
  local fc = T.C((ROLE_COLORS[s.role] or ROLE_COLORS.box)[1])
  if not isGrayC(r, g, b) then return { r, g, b, a } end
  local L = (r + g + b) / 3
  local fa = fc[4] or 1
  if L < 0.5 then
    local base = DARK_BASE[s.role] or 0.9
    return { fc[1], fc[2], fc[3], fa * math.min(1, a / base) }
  end
  local lift = a - (WHITE_BASE[s.role] or 0.03)
  if lift <= 0.004 then return { fc[1], fc[2], fc[3], fa } end
  local o = T.C("overlay")
  local k = math.min(1, lift * 3)
  return { fc[1] + (o[1] - fc[1]) * k, fc[2] + (o[2] - fc[2]) * k, fc[3] + (o[3] - fc[3]) * k, math.min(1, fa + lift * (1 - fa)) }
end

local function borderFor(s, r, g, b, a)
  a = a or 1
  if not isGrayC(r, g, b) then return { r, g, b, a } end
  local bc = T.C((ROLE_COLORS[s.role] or ROLE_COLORS.box)[2])
  local base = BORDER_BASE[s.role] or 0.14
  return { bc[1], bc[2], bc[3], math.min(1, (bc[4] or 1) * a / base) }
end

local function applySkin(s)
  local th = cur
  local role = s.role
  local shape = th.shape[ROLE_SHAPE[role] or "box"] or BASE.shape.box
  if role == "sidebar" then shape = { corner = shape.corner, corners = shape.corners, radius = shape.radius, border = 0 } end
  if s.shapeOver then shape = s.shapeOver end
  if s.noBorder then shape = { corner = shape.corner, corners = shape.corners, radius = shape.radius, border = 0 } end
  layout(s, shape)
  local rc = ROLE_COLORS[role] or ROLE_COLORS.box
  if s.reqF and s.reqFKey then local c = T.C(s.reqFKey) s.reqF = { c[1], c[2], c[3], s.reqF[4] } end
  if s.reqB and s.reqBKey then local c = T.C(s.reqBKey) s.reqB = { c[1], c[2], c[3], s.reqB[4] } end
  local fc = s.reqF and fillFor(s, unpack(s.reqF)) or T.C(rc[1])
  local bc = s.reqB and borderFor(s, unpack(s.reqB)) or T.C(rc[2])
  local op = (role == "window" or role == "sidebar" or role == "hud") and (themeSettings().opacity or 1) or 1
  s.fillC = { fc[1], fc[2], fc[3], (fc[4] or 1) * op * (s.fillScale or 1) }
  s.borderC = { bc[1], bc[2], bc[3], (bc[4] or 1) * (s.borderScale or 1) }
  T.Paint(s)
  art(s, (th.art or {})[role])
  tileCoords(s)
  glow(s, (th.glow or {})[role])
end

-- Skin a frame for a surface role (window, sidebar, card, box, inset,
-- button, nav, hud, menu). Returns the skin. Later SetBackdropColor and
-- SetBackdropBorderColor calls go through the theme (see fillFor).
function T.Skin(f, role, opts)
  local s = skins[f]
  if not s then
    s = newSkin(f)
    skins[f] = s
    f.SetBackdropColor = function(_, r, g, b, a)
      s.reqF = { r, g, b, a or 1 }
      -- One of the theme's own colors (W.ACCENT...): follow it on a theme change.
      s.reqFKey = (themeKeyOf and not isGrayC(r, g, b)) and themeKeyOf(r, g, b) or nil
      local c = fillFor(s, r, g, b, a)
      local op = (s.role == "window" or s.role == "sidebar" or s.role == "hud") and (themeSettings().opacity or 1) or 1
      s.fillC = { c[1], c[2], c[3], c[4] * op * (s.fillScale or 1) }
      T.Paint(s)
    end
    f.SetBackdropBorderColor = function(_, r, g, b, a)
      s.reqB = { r, g, b, a or 1 }
      s.reqBKey = (themeKeyOf and not isGrayC(r, g, b)) and themeKeyOf(r, g, b) or nil
      local c = borderFor(s, r, g, b, a)
      s.borderC = { c[1], c[2], c[3], c[4] * (s.borderScale or 1) }
      T.Paint(s)
    end
    f.GetBackdropColor = function() return s.fillC[1], s.fillC[2], s.fillC[3], s.fillC[4] end
    f.GetBackdropBorderColor = function() return s.borderC[1], s.borderC[2], s.borderC[3], s.borderC[4] end
    f.SetBackdrop = function() end
    if f.HookScript then f:HookScript("OnSizeChanged", function() tileCoords(s) end) end
  end
  if s.role ~= (role or "box") then s.reqF, s.reqB = nil, nil end
  s.role = role or "box"
  if opts then
    s.fillScale, s.borderScale, s.shapeOver, s.noBorder = opts.fillScale, opts.borderScale, opts.shape, opts.noBorder
  end
  applySkin(s)
  return s
end

-- Set the colors of a skinned frame exactly, without the theme's mapping
-- (nil = the surface's own color).
function T.SetRaw(f, fill, border)
  local s = skins[f]
  if not s then return end
  local rc = ROLE_COLORS[s.role] or ROLE_COLORS.box
  local fc, bc = fill or T.C(rc[1]), border or T.C(rc[2])
  s.reqF, s.reqB = nil, nil
  s.fillC = { fc[1], fc[2], fc[3], fc[4] or 1 }
  s.borderC = { bc[1], bc[2], bc[3], bc[4] or 1 }
  T.Paint(s)
end

-- The color a font string really sits on: the nearest frame above it that
-- says what it paints behind its text (backC, set by NavPaint), or that has a
-- mostly solid skin fill. Used by the layout check instead of the window color.
function T.BackOf(fs, default)
  local p = fs.GetParent and fs:GetParent()
  for _ = 1, 30 do
    if not p then break end
    local back = rawget(p, "backC")
    if back then return back end
    local s = skins[p]
    if s and s.fillC and (s.fillC[4] or 1) >= 0.6 then return s.fillC end
    p = p.GetParent and p:GetParent()
  end
  return default
end

---------------------------------------------------------------------------
-- Flat textures and lines
---------------------------------------------------------------------------
-- Textures made by W.Flat in plain grays or in the accent color follow the
-- theme: white overlays use the theme's line color, dark fills the sidebar
-- color, accent ones the accent.
local flats = setmetatable({}, { __mode = "k" })
T.flats = flats

local function paintFlat(t, e)
  if e.kind == "accent" then
    local c = T.C("accent")
    t:SetVertexColor(c[1], c[2], c[3], e.a)
  elseif e.kind == "line" then
    local c = T.C("line")
    t:SetVertexColor(c[1], c[2], c[3], math.min(1, e.a * (c[4] or 1) / 0.08))
  elseif e.kind == "dark" then
    local c = T.C("sidebar")
    t:SetVertexColor(c[1], c[2], c[3], (c[4] or 1) * math.min(1, e.a / 0.85))
  elseif e.kind == "key" then
    local c = T.C(e.key)
    t:SetVertexColor(c[1], c[2], c[3], (c[4] or 1) * (e.a or 1))
  end
end

function T.Flat(t, r, g, b, a)
  local A = UI.W and UI.W.ACCENT
  local e
  if A and math.abs(r - A[1]) < 0.002 and math.abs(g - A[2]) < 0.002 and math.abs(b - A[3]) < 0.002 then
    e = { kind = "accent", a = a or 1 }
  elseif isGrayC(r, g, b) and (r + g + b) / 3 >= 0.5 and (a or 1) < 0.5 then
    e = { kind = "line", a = a or 1 }
  elseif isGrayC(r, g, b) and (r + g + b) / 3 < 0.2 then
    e = { kind = "dark", a = a or 1 }
  end
  flats[t] = e
  if e then paintFlat(t, e) end
end

-- A texture in one of the theme's colors, kept in step with the theme.
function T.Tint(t, key, a)
  local e = { kind = (key == "accent") and "accent" or "key", key = key, a = a or 1 }
  flats[t] = e
  paintFlat(t, e)
end
-- The default colors of a role (for hover and selected states).
function T.RoleFill(role) local rc = ROLE_COLORS[role] or ROLE_COLORS.box return T.C(rc[1]) end
function T.RoleBorder(role) local rc = ROLE_COLORS[role] or ROLE_COLORS.box return T.C(rc[2]) end
function T.Reset(f)
  local s = skins[f]
  if s then applySkin(s) end
end

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------
local fonts = setmetatable({}, { __mode = "k" })
T.fontStrings = fonts

-- Which face a size gets when the caller does not say.
local function roleFor(size)
  if size >= 20 then return "display" end
  if size >= 15 then return "heading" end
  return "body"
end

local function applyFont(fs, e)
  local th = cur
  local role = e.role or roleFor(e.size)
  local key = e.face or th.font[role] or th.font.body
  local scale = (th.font.scale or 1) * (themeSettings().fontScale or 1)
  local flags = e.flags or th.font.outline or ""
  -- Thin fonts (fine serifs) get a pixel more below 16, so their strokes
  -- don't fade out at small sizes.
  local thin = THIN[key]
  local px = math.max(6, math.floor(e.size * scale + 0.5))
  if thin and px < 16 then px = px + 1 end
  local ok, done = pcall(fs.SetFont, fs, fontPath(key), px, flags)
  -- A font that does not load leaves the string without one: fall back, and
  -- try again once the game has it (T.LateFonts).
  e.late = nil
  if not ok or done == false or (fs.GetFont and not fs:GetFont()) then
    fs:SetFont(STANDARD_TEXT_FONT, px, flags)
    e.late = true
  end
  -- A dark drop shadow lifts text off dark pages. Paper pages get none.
  if fs.SetShadowOffset and flags == "" then
    if th.light then
      fs:SetShadowOffset(0, 0)
    else
      fs:SetShadowOffset(1, -1)
      fs:SetShadowColor(0, 0, 0, thin and 1 or 0.75)
    end
  end
end

-- Text that had to fall back gets its own font as soon as it is there.
function T.LateFonts()
  local n = 0
  for fs, e in pairs(fonts) do if e.late then applyFont(fs, e) n = n + 1 end end
  return n
end

-- face: a font of its own (a key from T.FontList) that stays when the theme
-- changes; nil follows the theme.
function T.Font(fs, size, flags, role, face)
  local e = fonts[fs] or {}
  e.size, e.flags, e.role, e.face = size or 12, (flags ~= "" and flags or nil), role, face
  fonts[fs] = e
  applyFont(fs, e)
end

-- Text in display style: capitals when the theme wants them.
function T.Display(text)
  if cur.font.upper and type(text) == "string" then return text:upper() end
  return text
end

-- Grays written by the kit follow the theme's text ramp: a lightness from
-- 0.4 (dim) to 1 (title) maps onto the theme's dim, label, sub, text and title.
local RAMP = { { 0.46, "dim" }, { 0.6, "sub" }, { 0.66, "label" }, { 0.92, "text" }, { 1, "title" } }
function T.Gray(l)
  if l <= RAMP[1][1] then
    local c = T.C("dim")
    -- Darker grays get darker still on light pages, but never darker than
    -- "dim" on dark ones, where they would sink into the background.
    if not cur.light then return c[1], c[2], c[3] end
    local k = math.max(l / RAMP[1][1], 0)
    return c[1] * k, c[2] * k, c[3] * k
  end
  for i = 2, #RAMP do
    if l <= RAMP[i][1] then
      local a, b = T.C(RAMP[i - 1][2]), T.C(RAMP[i][2])
      local k = (l - RAMP[i - 1][1]) / (RAMP[i][1] - RAMP[i - 1][1])
      return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
    end
  end
  local c = T.C("title")
  return c[1], c[2], c[3]
end

local function isGray(r, g, b)
  return type(r) == "number" and type(g) == "number" and type(b) == "number"
    and math.abs(r - g) < 0.051 and math.abs(g - b) < 0.051 and math.abs(r - b) < 0.051
end
T.IsGray = isGray

-- Light themes (paper and ink): a bright color written by older code, such
-- as an item's quality color or a white value, would vanish on the page.
-- T.Ink keeps the hue and darkens it to ink strength.
local function hsl(r, g, b)
  local mx, mn = math.max(r, g, b), math.min(r, g, b)
  local l = (mx + mn) / 2
  if mx == mn then return 0, 0, l end
  local d = mx - mn
  local sat = l > 0.5 and d / (2 - mx - mn) or d / (mx + mn)
  local h
  if mx == r then h = (g - b) / d + (g < b and 6 or 0)
  elseif mx == g then h = (b - r) / d + 2
  else h = (r - g) / d + 4 end
  return h / 6, sat, l
end
local function hue2(p, q, t)
  if t < 0 then t = t + 1 end
  if t > 1 then t = t - 1 end
  if t < 1 / 6 then return p + (q - p) * 6 * t end
  if t < 1 / 2 then return q end
  if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
  return p
end
local function rgb(h, sat, l)
  if sat == 0 then return l, l, l end
  local q = l < 0.5 and l * (1 + sat) or l + sat - l * sat
  local p = 2 * l - q
  return hue2(p, q, h + 1 / 3), hue2(p, q, h), hue2(p, q, h - 1 / 3)
end
-- Colored text (quality colors, green and red amounts, links) must be
-- readable on every theme: keep the hue, and move the lightness until it
-- reaches INK_MIN contrast against the window color.
local INK_MIN = 4.5
local inkCache = {}
function T.Ink(r, g, b)
  if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return r, g, b end
  local key = cur and (math.floor(r * 255) * 65536 + math.floor(g * 255) * 256 + math.floor(b * 255))
  local cached = key and inkCache[key]
  if cached and cached.th == cur then return cached[1], cached[2], cached[3] end
  local h, sat, l = hsl(r, g, b)
  local nr, ng, nb = r, g, b
  if cur.light and l > 0.4 then
    -- Bright colors land between 0.2 and 0.34 lightness, a bit more saturated.
    sat = math.min(1, sat * 1.1)
    l = 0.2 + (l - 0.4) * 0.23
    nr, ng, nb = rgb(h, sat, l)
  end
  -- Text sits on the window and on cards laid over it: it has to read on both.
  local bg = cur.color and cur.color.window
  local card = cur.color and cur.color.card
  local bg2
  if bg and card then
    local a = card[4] or 1
    bg2 = { bg[1] + (card[1] - bg[1]) * a, bg[2] + (card[2] - bg[2]) * a, bg[3] + (card[3] - bg[3]) * a }
  end
  local function worst(c)
    local k = T.Contrast(c, bg)
    if bg2 then k = math.min(k, T.Contrast(c, bg2)) end
    return k
  end
  if bg and T.Contrast and worst({ nr, ng, nb }) < INK_MIN then
    local toward = cur.light and 0 or 1
    for _ = 1, 30 do
      l = l + (toward - l) * 0.08
      nr, ng, nb = rgb(h, sat, l)
      if worst({ nr, ng, nb }) >= INK_MIN then break end
    end
  end
  if key then inkCache[key] = { nr, ng, nb, th = cur } end
  return nr, ng, nb
end
T.IsLight = function() return cur.light and true or false end

local function inkHex(hex)
  local r, g, b = tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
  if math.abs(r - g) < 0.051 and math.abs(g - b) < 0.051 and math.abs(r - b) < 0.051 then
    r, g, b = T.Gray((r + g + b) / 3)
  else
    r, g, b = T.Ink(r, g, b)
  end
  return string.format("%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end
-- Inline |cAARRGGBB codes in a text: grays follow the theme's text ramp on
-- every theme, other colors are inked on light themes.
-- Item qualities, for the game's named color codes (|cnIQ2:) when the game
-- can't tell us itself.
local QUALITY_HEX = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80", "00ccff", "00ccff" }
local function namedHex(name)
  local q = tonumber(name:match("^IQ(%d+)$"))
  if q then
    local iqc = _G["ITEM_QUALITY_COLORS"]
    local qc = iqc and iqc[q]
    if qc and qc.r then return string.format("%02x%02x%02x", math.floor(qc.r * 255 + 0.5), math.floor(qc.g * 255 + 0.5), math.floor(qc.b * 255 + 0.5)) end
    return QUALITY_HEX[q]
  end
  local c = _G[name]
  if type(c) == "table" and type(c.r) == "number" then
    return string.format("%02x%02x%02x", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
  end
end

function T.InkText(text)
  if type(text) ~= "string" or not text:find("|c", 1, true) then return text end
  text = text:gsub("|c(%x%x)(%x%x%x%x%x%x)", function(a, hex) return "|c" .. a .. inkHex(hex) end)
  -- Newer clients color item links by name (|cnIQ2:...|r): ink those too.
  text = text:gsub("|cn([%w_]+):", function(name)
    local hex = namedHex(name)
    if hex then return "|cff" .. inkHex(hex) end
  end)
  return text
end

-- Colors the kit hands out as shared tables (C.TEXT, C.SUB, W.ACCENT...)
-- hold the current theme's value. Text painted with one of them is
-- remembered by the color's name, not by its value.
local SHARED_KEYS = { "text", "sub", "dim", "label", "title", "accent", "gold", "logo", "good", "bad", "blue", "icon", "cost", "kept", "items", "bank" }
function themeKeyOf(r, g, b)
  if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return nil end
  for _, k in ipairs(SHARED_KEYS) do
    local c = cur.color[k]
    if c and math.abs(c[1] - r) < 0.002 and math.abs(c[2] - g) < 0.002 and math.abs(c[3] - b) < 0.002 then return k end
  end
end

-- Make a font string follow the theme's text colors.
function T.TextColors(fs)
  if rawget(fs, "themedColor") then return end
  local orig = fs.SetTextColor
  rawset(fs, "themedColor", true)
  -- An exact color, past the theme's gray mapping.
  rawset(fs, "SetRawTextColor", function(self, r, g, b, a)
    local e = fonts[self]
    if e then e.gray, e.rgb = nil, nil end
    return orig(self, r, g, b, a or 1)
  end)
  fs.SetTextColor = function(self, r, g, b, a)
    local e = fonts[self]
    -- One of the theme's own colors (code passes C.TEXT, W.ACCENT...): keep
    -- the name of the color, so a theme change paints this theme's one.
    local key = e and themeKeyOf(r, g, b)
    if key then
      e.key, e.alpha, e.gray, e.rgb = key, a, nil, nil
      return orig(self, r, g, b, a or 1)
    end
    if isGray(r, g, b) then
      if e then e.gray, e.alpha, e.rgb, e.key = (r + g + b) / 3, a, nil, nil end
      local rr, gg, bb = T.Gray((r + g + b) / 3)
      return orig(self, rr, gg, bb, a or 1)
    end
    if e then e.gray, e.rgb, e.key = nil, { r, g, b, a }, nil end
    r, g, b = T.Ink(r, g, b)
    return orig(self, r, g, b, a or 1)
  end
  -- Inline color codes, for light themes. The text as written is kept so a
  -- theme change can write it again.
  local origSet, origFmt = fs.SetText, fs.SetFormattedText
  fs.SetText = function(self, text, ...)
    if type(text) == "string" and text:find("|c", 1, true) then
      rawset(self, "ledgerRaw", text)
      text = T.InkText(text)
    elseif rawget(self, "ledgerRaw") then
      rawset(self, "ledgerRaw", nil)
    end
    return origSet(self, text, ...)
  end
  if origFmt then
    fs.SetFormattedText = function(self, fmt, ...)
      return fs.SetText(self, string.format(fmt, ...))
    end
  end
  rawset(fs, "SetTextRaw", origSet)
end

-- Edit boxes: typed text in the theme's title color (dark ink on paper).
local edits = setmetatable({}, { __mode = "k" })
function T.Edit(box)
  if not (box and box.SetTextColor) then return box end
  if not edits[box] and hooksecurefunc then
    -- A font object set later brings its own color: put ours back.
    pcall(hooksecurefunc, box, "SetFontObject", function(self) local c = T.C("title") self:SetTextColor(c[1], c[2], c[3], 1) end)
  end
  edits[box] = true
  local c = T.C("title")
  box:SetTextColor(c[1], c[2], c[3], 1)
  return box
end

-- A font string made from a game template (GameFontNormal...): follow the
-- theme from its template color on.
function T.Adopt(fs)
  if not fs then return fs end
  local sz = fs.GetFont and select(2, fs:GetFont())
  if type(sz) == "number" and sz > 0 and not fonts[fs] then T.Font(fs, sz) end
  T.TextColors(fs)
  if fs.GetTextColor then
    local r, g, b, a = fs:GetTextColor()
    if type(r) == "number" then fs:SetTextColor(r, g, b, a) end
  end
  return fs
end

-- Text that is written in the display style (capitals in some themes) and
-- written again when the theme changes.
function T.SetText(fs, text)
  local e = fonts[fs] or { size = 12 }
  fonts[fs] = e
  e.disp = text
  fs:SetText(T.Display(text))
end

-- A font string in one of the theme's colors (title, logo, accent...).
function T.TextKey(fs, key, a)
  local e = fonts[fs] or { size = 12 }
  fonts[fs] = e
  e.key, e.gray, e.alpha = key, nil, a
  local c = T.C(key)
  local set = rawget(fs, "SetRawTextColor") or fs.SetTextColor
  set(fs, c[1], c[2], c[3], a or 1)
end

---------------------------------------------------------------------------
-- Window parts shared by the ledger window and the options window
---------------------------------------------------------------------------
-- Sidebar: a skinned panel down the left side. Its outer corners follow the
-- window's shape; the inner edge is cut straight by clipping.
function T.Sidebar(win, width)
  local clip = CreateFrame("Frame", nil, win)
  clip:SetPoint("TOPLEFT", 0, 0)
  clip:SetPoint("BOTTOMLEFT", 0, 0)
  clip:SetWidth(width + 1)
  if clip.SetClipsChildren then clip:SetClipsChildren(true) end
  clip:SetFrameLevel(tonumber((win:GetFrameLevel())) or 1)
  local side = CreateFrame("Frame", nil, clip)
  side:SetPoint("TOPLEFT", 1, -1)
  side:SetPoint("BOTTOMLEFT", 1, 1)
  side:SetWidth(width + 40)
  T.Skin(side, "sidebar")
  local line = clip:CreateTexture(nil, "OVERLAY")
  line:SetTexture(FLAT)
  line:SetWidth(1)
  line:SetPoint("TOPRIGHT", 0, -1)
  line:SetPoint("BOTTOMRIGHT", 0, 1)
  T.Tint(line, "line")
  if not clip.SetClipsChildren then side:SetWidth(width - 1) end
  -- Logo, group names and the version go on a layer above the sidebar.
  local base = tonumber((win:GetFrameLevel())) or 1
  side:SetFrameLevel(base + 1)
  local content = CreateFrame("Frame", nil, win)
  content:SetAllPoints(clip)
  content:SetFrameLevel(base + 4)
  return content, clip, side
end

-- A thin line in the theme's line color.
function T.Line(parent, layer)
  local t = parent:CreateTexture(nil, layer or "BORDER")
  t:SetTexture(FLAT)
  T.Tint(t, "line")
  return t
end

-- Logo: the icon and the name in two lines, in the display font.
function T.Logo(win, iconSize, x, y)
  local logo = win:CreateTexture(nil, "ARTWORK")
  logo:SetSize(iconSize, iconSize)
  logo:SetPoint("TOPLEFT", x, y)
  logo:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  local l1 = win:CreateFontString(nil, "OVERLAY")
  T.Font(l1, 16, nil, "display")
  T.TextColors(l1)
  l1:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -2)
  local l2 = win:CreateFontString(nil, "OVERLAY")
  T.Font(l2, 16, nil, "display")
  T.TextColors(l2)
  l2:SetPoint("TOPLEFT", l1, "BOTTOMLEFT", 0, -2)
  T.SetText(l1, "Ledger of")
  T.SetText(l2, "Azeroth")
  T.TextKey(l1, "logo")
  T.TextKey(l2, "logo")
  -- Wide display fonts (Archivo Expanded) would run past the sidebar into
  -- the page title: shrink both lines together until the longer one fits.
  local function fit()
    local room = (tonumber((win:GetWidth())) or 0) - (x + iconSize + 10) - 10
    if room <= 0 or not l1.GetStringWidth then return end
    local path, size, flags = l1:GetFont()
    if not path or not size then return end
    local px = size
    for _ = 1, 12 do
      local w = math.max(tonumber((l1:GetStringWidth())) or 0, tonumber((l2:GetStringWidth())) or 0)
      if w <= room or px <= 9 then break end
      px = px - 1
      l1:SetFont(path, px, flags or "")
      l2:SetFont(path, px, flags or "")
    end
  end
  fit()
  if C_Timer and C_Timer.After then ns.After(0, fit) end
  T.OnChange(function() if C_Timer and C_Timer.After then ns.After(0, fit) else fit() end end)
  return logo, l1, l2
end

-- Sidebar buttons. Each theme picks how the selected one looks:
--   bar    a light row with an accent bar on the left
--   fill   a soft rounded accent pill
--   slant  a solid slanted accent tile with dark text
--   plate  a framed plate with an accent border
-- b needs b.text (and b.icon for the icon color).
local navs = setmetatable({}, { __mode = "k" })
function T.NavButton(b)
  -- Above the sidebar panel, with the plate between the two.
  local base = tonumber((b:GetParent() and b:GetParent():GetFrameLevel())) or 1
  b:SetFrameLevel(base + 3)
  local plate = CreateFrame("Frame", nil, b)
  plate:SetFrameLevel(base + 2)
  b.plate = plate
  b.bar = b:CreateTexture(nil, "ARTWORK")
  b.bar:SetTexture(FLAT)
  b.bar:SetWidth(3)
  b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT")
  T.Tint(b.bar, "accent")
  -- Old code shows and hides these; the paint below does the work.
  b.sel = { SetShown = function() end, Show = function() end, Hide = function() end }
  b.hl = { SetShown = function() end, Show = function() end, Hide = function(...) end }
  b:HookScript("OnEnter", function(self) self.hover = true T.NavPaint(self) end)
  b:HookScript("OnLeave", function(self) self.hover = false T.NavPaint(self) end)
  navs[b] = true
  T.NavPaint(b)
end

function T.NavPaint(b, on)
  if on ~= nil then b.on = on end
  on = b.on
  local style = cur.nav or "bar"
  local plate = b.plate
  plate:ClearAllPoints()
  local A, O = T.C("accent"), T.C("line")
  local inset = (style == "bar" or style == "ribbon" or style == "underline" or style == "dot") and 0 or 8
  plate:SetPoint("TOPLEFT", inset, -1)
  plate:SetPoint("BOTTOMRIGHT", (style == "tab") and 1 or -inset, 1)
  local shape = (style == "bar" or style == "ribbon") and { corner = "square", radius = 0, border = 0 } or nil
  if style == "fill" then shape = { corner = cur.shape.nav.corner == "square" and "square" or "round", radius = cur.shape.nav.radius or 6, border = 0 } end
  if style == "slant" then shape = { corner = "slant", radius = 0, border = 0 } end
  if style == "underline" or style == "dot" then shape = { corner = "square", radius = 0, border = 0 } end
  -- A folder tab: rounded on the left, open to the page on the right.
  if style == "tab" then shape = { corner = "round", corners = { "round", "square", "round", "square" }, radius = 8, border = 0 } end
  if style == "bracket" then shape = { corner = "square", radius = 0, border = 1, style = "brackets" } end
  T.Skin(plate, "nav", { shape = shape })
  local textC, iconC = nil, nil
  local hov = b.hover and not on
  if rawget(b, "rib") then b.rib:Hide() end
  if rawget(b, "uline") then b.uline:Hide() end
  if rawget(b, "dot") then b.dot:Hide() end
  if style == "underline" then
    -- An accent line under the name of the selected tab.
    if not rawget(b, "uline") then
      b.uline = b:CreateTexture(nil, "OVERLAY")
      b.uline:SetTexture(FLAT)
      b.uline:SetHeight(2)
    end
    T.SetRaw(plate, { O[1], O[2], O[3], hov and (O[4] or 0.08) * 0.6 or 0 }, { 0, 0, 0, 0 })
    if on and b.text then
      b.uline:ClearAllPoints()
      b.uline:SetPoint("TOPLEFT", b.text, "BOTTOMLEFT", 0, -2)
      b.uline:SetWidth(math.max(12, tonumber((b.text:GetStringWidth())) or 40))
      b.uline:SetVertexColor(A[1], A[2], A[3], 1)
      b.uline:Show()
      textC = T.C("title") iconC = A
    end
  elseif style == "dot" then
    -- A small accent gem at the left of the selected tab.
    if not rawget(b, "dot") then
      b.dot = b:CreateTexture(nil, "OVERLAY")
      b.dot:SetTexture(ART .. "pin_diamond")
      b.dot:SetSize(8, 8)
      b.dot:SetPoint("LEFT", b, "LEFT", 6, 0)
    end
    T.SetRaw(plate, { O[1], O[2], O[3], hov and (O[4] or 0.08) * 0.6 or 0 }, { 0, 0, 0, 0 })
    if on or hov then
      b.dot:SetVertexColor(A[1], A[2], A[3], on and 1 or 0.4)
      b.dot:Show()
    end
    if on then textC = A iconC = A end
  elseif style == "tab" then
    -- The selected tab takes the page's color, so it reads as part of it.
    local wc = T.C("window")
    T.SetRaw(plate, on and { wc[1], wc[2], wc[3], 1 } or { O[1], O[2], O[3], hov and (O[4] or 0.08) * 0.7 or 0 }, { 0, 0, 0, 0 })
    if on then textC = T.C("title") iconC = A end
  elseif style == "bracket" then
    T.SetRaw(plate, { O[1], O[2], O[3], (on and 0.6 or hov and 0.4 or 0) * (O[4] or 0.08) }, on and { A[1], A[2], A[3], 1 } or hov and { A[1], A[2], A[3], 0.4 } or { 0, 0, 0, 0 })
    if on then textC = T.C("title") iconC = A end
  elseif style == "ribbon" then
    -- A ribbon bookmark across the selected row, its tail cut like a swallowtail.
    if not rawget(b, "rib") then
      b.rib = plate:CreateTexture(nil, "ARTWORK")
      b.rib:SetTexture(ART .. "ribbon")
      b.rib:SetPoint("TOPLEFT", -4, 0)
      b.rib:SetPoint("BOTTOMRIGHT", -6, 0)
    end
    T.SetRaw(plate, { O[1], O[2], O[3], hov and (O[4] or 0.08) * 0.8 or 0 }, { 0, 0, 0, 0 })
    if on then
      local R = T.C("ribbon")
      b.rib:SetVertexColor(R[1], R[2], R[3], 1)
      b.rib:Show()
      -- Ink on the ribbon: the theme's onAccent, unless a pale ink reads better
      -- (dark ribbons in night themes).
      local best = T.C("onAccent")
      local bestC = T.Contrast(best, R)
      if bestC < 4.5 then
        for _, c in ipairs({ T.C("title"), { 0.96, 0.93, 0.86, 1 } }) do
          local k = T.Contrast(c, R)
          if k > bestC then best, bestC = c, k end
        end
      end
      textC = best iconC = best
    end
  elseif style == "bar" then
    T.SetRaw(plate, { O[1], O[2], O[3], on and math.min(1, (O[4] or 0.08) * 0.75) or hov and (O[4] or 0.08) * 0.4 or 0 }, { 0, 0, 0, 0 })
  elseif style == "fill" then
    T.SetRaw(plate, on and { A[1], A[2], A[3], 0.18 } or { O[1], O[2], O[3], hov and (O[4] or 0.08) * 0.6 or 0 }, { 0, 0, 0, 0 })
    if on then textC = T.C("title") iconC = A end
  elseif style == "slant" then
    T.SetRaw(plate, on and { A[1], A[2], A[3], 1 } or { O[1], O[2], O[3], hov and (O[4] or 0.08) * 0.8 or 0 }, { 0, 0, 0, 0 })
    if on then textC = T.C("onAccent") iconC = T.C("onAccent") end
  else -- plate
    local cc = T.C("card")
    T.SetRaw(plate, (on or hov) and { cc[1], cc[2], cc[3], math.max(cc[4] or 1, 0.4) * (on and 1 or 0.6) } or { 0, 0, 0, 0 },
      on and { A[1], A[2], A[3], 0.75 } or { 0, 0, 0, 0 })
    if on then textC = T.C("title") iconC = A end
  end
  -- What the name is drawn on, for the layout check.
  b.backC = nil
  if on and style == "ribbon" then b.backC = T.C("ribbon")
  elseif on and style == "slant" then b.backC = A
  elseif on and style == "plate" then b.backC = T.C("card") end
  -- The folder tab also gets the bar: where the sidebar and the page are close
  -- in color, the tab alone hardly shows which one is open.
  b.bar:SetShown(on and (style == "bar" or style == "plate" or style == "tab") or false)
  if b.text then
    local set = rawget(b.text, "SetRawTextColor") or b.text.SetTextColor
    local c = textC or (on and T.C("title")) or (hov and T.C("text")) or T.C("label")
    set(b.text, c[1], c[2], c[3], 1)
    -- A small badge after the name (BETA) follows the name's color, dimmed.
    local badge = rawget(b, "badge")
    if badge then
      local bset = rawget(badge, "SetRawTextColor") or badge.SetTextColor
      bset(badge, c[1], c[2], c[3], 0.7)
    end
  end
  -- A dark ink (slant tiles, some ribbons) would turn the icon into a black box:
  -- keep the icon's own colors there.
  if iconC and (0.3 * iconC[1] + 0.59 * iconC[2] + 0.11 * iconC[3]) < 0.35 then iconC = { 1, 1, 1, own = true } end
  if b.icon then
    b.icon:SetDesaturated(not on or (iconC ~= nil and not iconC.own))
    local c = iconC or (on and { 1, 1, 1 }) or T.C("label")
    b.icon:SetVertexColor(c[1], c[2], c[3])
    b.icon:SetAlpha(on and 1 or 0.85)
  end
end

-- A small bookmark ribbon on the right edge of a pinned sidebar tab.
local marks = setmetatable({}, { __mode = "k" })
function T.PinMark(b, on)
  if not rawget(b, "mark") then
    if not on then return end
    b.mark = b:CreateTexture(nil, "OVERLAY")
    b.mark:SetTexture(ART .. "bookmark")
    b.mark:SetSize(7, 15)
    b.mark:SetPoint("TOPRIGHT", b, "TOPRIGHT", -14, 1)
  end
  marks[b] = on and true or nil
  local R = T.C("ribbon")
  b.mark:SetVertexColor(R[1], R[2], R[3], 0.95)
  b.mark:SetShown(on and true or false)
end

---------------------------------------------------------------------------
-- Applying a theme
---------------------------------------------------------------------------
local listeners = {}
function T.OnChange(fn) listeners[#listeners + 1] = fn end

function T.Apply(th)
  cur = th or cur
  T.current = cur
  local st = themeSettings()
  -- Gain and loss colors for color blindness.
  local pal = T.PALETTES[st.palette or "default"]
  if pal then
    for k, v in pairs(pal) do cur.color[k] = v end
  end
  -- Shared color lists used all over the addon.
  local W, C = UI.W, UI.C
  if W then setInto(W.ACCENT, T.C("accent")) end
  if C then
    for k, key in pairs({ GOLD = "gold", COST = "cost", KEPT = "kept", ITEMS = "items", BANK = "bank", ICON = "icon",
      LABEL = "label", SUB = "sub", DIM = "dim", TEXT = "text", BLUE = "blue" }) do setInto(C[k], T.C(key)) end
    C.SEP = "  " .. C.Hex(C.DIM) .. "·|r  "
  end
  setInto(UI.colors.good, T.C("good"))
  setInto(UI.colors.bad, T.C("bad"))
  setInto(UI.colors.gold, T.C("logo"))
  setInto(UI.colors.border, T.C("hudBorder"))
  setInto(UI.colors.bg, T.C("hud"))
  for _, s in pairs(skins) do applySkin(s) end
  for t, e in pairs(flats) do paintFlat(t, e) end
  for fs, e in pairs(fonts) do
    applyFont(fs, e)
    if e.disp then fs:SetText(T.Display(e.disp)) end
    if e.key then
      local c = T.C(e.key)
      local set = rawget(fs, "SetRawTextColor") or fs.SetTextColor
      set(fs, c[1], c[2], c[3], e.alpha or 1)
    elseif e.gray then
      local r, g, b = T.Gray(e.gray)
      fs:SetTextColor(r, g, b, e.alpha or 1)
    elseif e.rgb then
      fs:SetTextColor(e.rgb[1], e.rgb[2], e.rgb[3], e.rgb[4] or 1)
    end
    local raw = rawget(fs, "ledgerRaw")
    if raw and not e.disp then fs:SetText(raw) end
  end
  for b in pairs(navs) do T.NavPaint(b) end
  for b in pairs(marks) do T.PinMark(b, true) end
  for box in pairs(edits) do T.Edit(box) end
  for _, fn in ipairs(listeners) do pcall(fn, cur) end
end

-- Read the saved choice and apply it.
function T.Load()
  local ch = T.Choice()
  T.Apply(T.Build(ch.base, ch.custom))
end

-- Pick a template (keeps your own changes unless clear is set).
function T.Use(id, clear)
  local ch = T.Choice()
  ch.base = id
  if clear then ch.custom = nil end
  T.Load()
end

-- Change one value of the current theme, e.g. T.SetValue({ "color", "accent" }, { 1, 0, 0, 1 }).
function T.SetValue(path, value)
  local ch = T.Choice()
  ch.custom = ch.custom or {}
  local t = ch.custom
  for i = 1, #path - 1 do
    t[path[i]] = t[path[i]] or {}
    t = t[path[i]]
  end
  t[path[#path]] = value
  T.Load()
end

function T.GetValue(path)
  local t = cur
  for i = 1, #path do
    if type(t) ~= "table" then return nil end
    t = t[path[i]]
  end
  return t
end

-- Share: the base template and your changes as one line (LOAT1).
function T.Export(name)
  local ch = T.Choice()
  return ns.Share.Encode("LOAT1", { b = ch.base or "book", c = ch.custom or {}, n = name })
end

-- Only known keys and plain values come in.
local function clean(src, ref, depth)
  if type(src) ~= "table" or depth > 4 then return nil end
  local out = {}
  for k, v in pairs(src) do
    if type(k) == "string" and #k <= 24 then
      if type(v) == "table" then
        if #v >= 3 and #v <= 4 and type(v[1]) == "number" then
          out[k] = { math.max(0, math.min(1, v[1])), math.max(0, math.min(1, tonumber(v[2]) or 0)), math.max(0, math.min(1, tonumber(v[3]) or 0)), math.max(0, math.min(1, tonumber(v[4]) or 1)) }
        else
          out[k] = clean(v, ref and ref[k], depth + 1)
        end
      elseif type(v) == "number" then
        out[k] = math.max(-1000, math.min(1000, v))
      elseif type(v) == "string" and #v <= 120 then
        out[k] = v
      elseif type(v) == "boolean" then
        out[k] = v
      end
    end
  end
  return out
end

function T.Import(text)
  local tag, t = ns.Share.Decode(text)
  if tag ~= "LOAT1" or type(t) ~= "table" then return false, "That is not a Ledger theme (it starts with LOAT1)." end
  local base = type(t.b) == "string" and T.BY_ID[t.b] and t.b or "book"
  local ch = T.Choice()
  ch.base, ch.custom = base, clean(t.c, BASE, 0) or {}
  T.Load()
  return true, "Theme applied" .. (type(t.n) == "string" and (": " .. t.n:sub(1, 40)) or "") .. "."
end

-- Saved themes of your own: settings.theme.saved[name] = { base, custom }.
function T.Save(name)
  local st = themeSettings()
  st.saved = st.saved or {}
  local ch = T.Choice()
  st.saved[name] = { base = ch.base or "book", custom = merge(ch.custom or {}, nil) }
end
function T.LoadSaved(name)
  local st = themeSettings()
  local sv = st.saved and st.saved[name]
  if not sv then return end
  local ch = T.Choice()
  ch.base, ch.custom = sv.base, merge(sv.custom or {}, nil)
  T.Load()
end

-- A theme of its own for the character you play (or back to the shared one).
function T.SetPerChar(on)
  local st = themeSettings()
  st.perChar = st.perChar or {}
  if on then
    st.perChar[ns.charKey] = { base = st.base, custom = merge(st.custom or {}, nil) }
  else
    st.perChar[ns.charKey] = nil
  end
  T.Load()
end

ns:Listen("DB_READY", function() T.Load() end)
