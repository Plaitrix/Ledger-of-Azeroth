-- Layout check (/loa autotest [all]): Ledger opens every tab and options
-- page by itself, in the current theme or in every theme, and looks for
-- problems a person would otherwise have to spot:
--   errors while drawing, text running out of its window, text over text,
--   buttons over buttons, text too faint to read, windows off the screen.
-- Your theme choice is not changed: other themes are only shown, and your
-- own theme and tab come back at the end.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local AT = {}
ns.AutoTest = AT

local STEP = 0.25 -- seconds per screen, so each one is fully drawn
local MAX_LINES = 250

local function shown(r)
  if not (r and r.IsVisible and r:IsVisible()) then return false end
  local a = r.GetEffectiveAlpha and r:GetEffectiveAlpha() or 1
  return (tonumber(a) or 1) > 0.05
end

-- Every shown font string and button below a frame.
local function collect(f, texts, buttons, depth)
  if depth > 40 or not shown(f) then return end
  if f.GetRegions then
    for _, r in ipairs({ f:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "FontString" and shown(r) then
        local t = r:GetText()
        if t and t ~= "" and t:find("%S") then texts[#texts + 1] = r end
      end
    end
  end
  -- Pins on a map lie over each other on purpose (layoutFree).
  if f.GetObjectType and f:GetObjectType() == "Button" and not rawget(f, "layoutFree") then buttons[#buttons + 1] = f end
  if f.GetChildren then
    for _, c in ipairs({ f:GetChildren() }) do collect(c, texts, buttons, depth + 1) end
  end
end

-- The box the letters of a font string really cover, in screen pixels.
local function textRect(fs)
  local l, r, t, b = fs:GetLeft(), fs:GetRight(), fs:GetTop(), fs:GetBottom()
  if not (l and r and t and b) then return nil end
  local s = fs:GetEffectiveScale()
  local sw = math.min(fs:GetStringWidth() or 0, (r - l) > 1 and math.huge or 0)
  local w = r - l
  local tw = fs:GetStringWidth() or 0
  local wraps = fs.CanWordWrap and fs:CanWordWrap() and fs:GetNumLines() and fs:GetNumLines() > 1
  if wraps or tw > w then tw = math.min(tw, w) end
  local j = fs:GetJustifyH()
  local x1, x2
  if j == "RIGHT" then x1, x2 = r - tw, r
  elseif j == "CENTER" then x1, x2 = (l + r - tw) / 2, (l + r + tw) / 2
  else x1, x2 = l, l + tw end
  local th = math.min(fs:GetStringHeight() or (t - b), t - b)
  local v = fs:GetJustifyV()
  local y1, y2
  if v == "TOP" then y1, y2 = t - th, t
  elseif v == "BOTTOM" then y1, y2 = b, b + th
  else y1, y2 = (t + b - th) / 2, (t + b + th) / 2 end
  local _ = sw
  return x1 * s, x2 * s, y1 * s, y2 * s
end

local function frameRect(f)
  local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
  if not (l and r and t and b) then return nil end
  local s = f:GetEffectiveScale()
  return l * s, r * s, b * s, t * s
end

local function overlap(a1, a2, b1, b2) return math.min(a2, b2) - math.max(a1, b1) end

local function snippet(fs)
  local t = (fs:GetText() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " ")
  if #t > 28 then t = t:sub(1, 26) .. ".." end
  return "\"" .. t .. "\""
end

-- Where a font string shows. A scroll frame cuts off what reaches past its
-- top or bottom, so that part never covers anything; nil when all of it is
-- scrolled away. Sideways nothing scrolls, so text that is too wide counts.
local function visibleRect(fs, win)
  local x1, x2, y1, y2 = textRect(fs)
  if not x1 then return nil end
  local p = fs:GetParent()
  for _ = 1, 30 do
    if not p or p == win then break end
    if p.GetObjectType and p:GetObjectType() == "ScrollFrame" then
      local l, r, b, t = frameRect(p)
      if l then
        if y2 < b or y1 > t or x2 < l or x1 > r then return nil end
        y1, y2 = math.max(y1, b), math.min(y2, t)
      end
      break
    end
    p = p:GetParent()
  end
  return x1, x2, y1, y2
end

local function check(win, where, out)
  if not (win and win:IsVisible()) then return end
  local texts, buttons = {}, {}
  collect(win, texts, buttons, 0)
  local wl, wr, wb, wt = frameRect(win)
  -- Parts that hang outside on purpose (the share card's button bar).
  local extra = wl and rawget(win, "layoutExtra")
  if type(extra) == "table" and extra:IsVisible() then
    local bl, br, bb, bt = frameRect(extra)
    if bl then wl, wr, wb, wt = math.min(wl, bl), math.max(wr, br), math.min(wb, bb), math.max(wt, bt) end
  end
  local sl, sr, sb, st = frameRect(UIParent)
  local function add(msg) if #out < MAX_LINES then out[#out + 1] = where .. ": " .. msg end end
  if wl and sl and (wl < sl - 2 or wr > sr + 2 or wb < sb - 2 or wt > st + 2) then add("the window reaches past the screen") end
  local bg = ns.Theme and ns.Theme.C("window")
  local rects = {}
  for _, fs in ipairs(texts) do
    local x1, x2, y1, y2 = visibleRect(fs, win)
    if x1 then
      rects[#rects + 1] = { fs, x1, x2, y1, y2 }
      if wl and (x1 < wl - 1 or x2 > wr + 1 or y1 < wb - 1 or y2 > wt + 1) then add("text runs out of the window " .. snippet(fs)) end
      -- Faint text: its color against the theme's window color.
      if bg and ns.Theme.Contrast and fs.GetTextColor then
        local r, g, b, a = fs:GetTextColor()
        if r and (a or 1) > 0.5 and ns.Theme.Contrast({ r, g, b }, (ns.Theme.BackOf and ns.Theme.BackOf(fs, bg)) or bg) < 3 then add("hard to read " .. snippet(fs)) end
      end
    end
  end
  for i = 1, #rects do
    local a = rects[i]
    for j = i + 1, #rects do
      local b = rects[j]
      if overlap(a[2], a[3], b[2], b[3]) > 3 and overlap(a[4], a[5], b[4], b[5]) > 3 then
        add("text over text " .. snippet(a[1]) .. " and " .. snippet(b[1]))
      end
    end
  end
  local brects = {}
  for _, bt in ipairs(buttons) do
    local l, r, b, t = frameRect(bt)
    if l and (r - l) > 8 and (t - b) > 8 then brects[#brects + 1] = { bt, l, r, b, t } end
  end
  for i = 1, #brects do
    local a = brects[i]
    for j = i + 1, #brects do
      local b = brects[j]
      if a[1]:GetParent() == b[1]:GetParent() and overlap(a[2], a[3], b[2], b[3]) > 4 and overlap(a[4], a[5], b[4], b[5]) > 4 then
        local ta, tb = a[1].text or (a[1].GetFontString and a[1]:GetFontString()), b[1].text or (b[1].GetFontString and b[1]:GetFontString())
        add("button over button " .. (ta and snippet(ta) or "?") .. " and " .. (tb and snippet(tb) or "?"))
      end
    end
  end
end

-- One screen to look at: a theme plus a ledger tab or an options page.
local function plan(allThemes)
  local steps = {}
  local themes = {}
  if allThemes then for _, tp in ipairs(ns.Theme.TEMPLATES) do themes[#themes + 1] = tp.id end else themes[1] = false end
  for _, th in ipairs(themes) do
    for _, tab in ipairs(ns.MainWindow.TabNames()) do steps[#steps + 1] = { theme = th, tab = tab } end
    for _, page in ipairs(ns.Options.Pages()) do steps[#steps + 1] = { theme = th, page = page } end
    steps[#steps + 1] = { theme = th, card = true }
  end
  return steps
end

AT.running = false
function AT.Run(allThemes, onDone)
  if AT.running then ns.Print("Layout check is already running.") return end
  if InCombatLockdown and InCombatLockdown() then ns.Print("Layout check: leave combat first.") return end
  AT.running = true
  local steps, out, i = plan(allThemes), {}, 0
  local errorsBefore = #ns.errors
  local firstError = ns.errors[1]
  local startTab = ns.MainWindow.Current()
  local curTheme
  ns.Print("Layout check: " .. #steps .. " screens, about " .. math.ceil(#steps * STEP * 2) .. " seconds. Please don't click meanwhile.")
  local function finish()
    AT.running = false
    if ns.Theme then ns.Theme.Load() end
    if ns.Options.Frame and ns.Options.Frame() then ns.Options.Frame():Hide() end
    if ns.ShareCard and LedgerOfAzerothShareCard then LedgerOfAzerothShareCard:Hide() end
    ns.MainWindow.Show(startTab)
    -- New errors caught while drawing.
    local newErr = {}
    for _, e in ipairs(ns.errors) do
      if e == firstError then break end
      newErr[#newErr + 1] = "ERROR " .. tostring(e.where) .. ": " .. tostring(e.err)
    end
    local lines = { "Ledger of Azeroth " .. tostring(ns.VERSION) .. " layout check: " .. #steps .. " screens, " ..
      #out .. " problems, " .. #newErr .. " errors" .. (#out >= MAX_LINES and " (list cut at " .. MAX_LINES .. ")" or "") }
    for _, l in ipairs(newErr) do lines[#lines + 1] = l end
    for _, l in ipairs(out) do lines[#lines + 1] = l end
    if #out == 0 and #newErr == 0 then lines[#lines + 1] = "Nothing found." end
    local _ = errorsBefore
    local text = table.concat(lines, "\n")
    if onDone then
      pcall(ns.SaveReport, "Ledger layout check", text)
      onDone(text, #out + #newErr)
    else
      ns.Debug.ShowText("Ledger layout check", "Press Ctrl+C to copy it, then paste it to the developer.", text)
    end
  end
  local function nextStep()
    i = i + 1
    local s = steps[i]
    if not s then finish() return end
    if s.theme and s.theme ~= curTheme then
      curTheme = s.theme
      local T = ns.Theme
      pcall(T.Apply, T.Build(s.theme))
    end
    local label = (s.theme and (s.theme .. " / ") or "")
    local ok, err = pcall(function()
      if s.tab then
        if ns.Options.Frame and ns.Options.Frame() then ns.Options.Frame():Hide() end
        ns.MainWindow.Show(s.tab)
      elseif s.page then
        ns.Options.Open(s.page)
        -- Clean pictures: the options window alone, not the ledger behind it.
        local mw = ns.MainWindow.Frame and ns.MainWindow.Frame()
        if mw and AT.IsClean() then mw:Hide() end
      elseif s.card then
        if ns.Options.Frame and ns.Options.Frame() then ns.Options.Frame():Hide() end
        ns.ShareCard.Show("session")
      end
    end)
    if ok and s.tab and ns.MainWindow.Broken() then out[#out + 1] = label .. "tab " .. s.tab .. " ran into an error (see /loa debug)" end
    if not ok then out[#out + 1] = label .. "could not open " .. tostring(s.tab or s.page or "share card") .. ": " .. tostring(err) end
    ns.After(STEP, function()
      local ok2, err2 = pcall(function()
        if s.tab then check(ns.MainWindow.Frame(), label .. "tab " .. s.tab, out)
        elseif s.page then check(ns.Options.Frame(), label .. "options " .. s.page, out)
        else check(LedgerOfAzerothShareCard, label .. "share card", out) if LedgerOfAzerothShareCard then LedgerOfAzerothShareCard:Hide() end end
      end)
      if not ok2 then out[#out + 1] = label .. "check failed: " .. tostring(err2) end
      ns.After(STEP, nextStep)
    end)
  end
  nextStep()
end

-- Clean pictures: only Ledger's own windows on a plain backdrop, the rest of
-- the interface and the game world hidden, so a picture can go straight onto
-- a web page. AT.Clean(true) before the pictures, AT.Clean(false) after.
local clean
local function cleanFrames()
  local list = {}
  local mw = ns.MainWindow.Frame and ns.MainWindow.Frame()
  local op = ns.Options.Frame and ns.Options.Frame()
  if mw then list[#list + 1] = mw end
  if op then list[#list + 1] = op end
  return list
end

-- Takes Ledger windows out of UIParent (also ones opened after AT.Clean(true)),
-- so they stay up while the interface is hidden, at the same size on screen.
function AT.Adopt()
  if not clean then return end
  local ui = UIParent:GetScale() or 1
  for _, f in ipairs(cleanFrames()) do
    if not clean.seen[f] and f:GetParent() == UIParent then
      clean.seen[f] = true
      local e = { f = f, scale = f:GetScale() or 1, strata = f:GetFrameStrata() }
      clean.frames[#clean.frames + 1] = e
      f:SetParent(nil)
      f:SetScale(e.scale * ui)
      if e.strata then f:SetFrameStrata(e.strata) end
    end
  end
end

function AT.IsClean() return clean ~= nil end

function AT.Clean(on)
  if on then
    if clean or (InCombatLockdown and InCombatLockdown()) then return end
    if not UIParent:IsShown() then return end
    clean = { frames = {}, seen = {} }
    AT.Adopt()
    if not AT.backdrop then
      local b = CreateFrame("Frame", nil, nil)
      b:SetFrameStrata("BACKGROUND")
      b:SetAllPoints(WorldFrame)
      local t = b:CreateTexture(nil, "BACKGROUND")
      t:SetAllPoints()
      t:SetColorTexture(0.05, 0.05, 0.06, 1)
      AT.backdrop = b
    end
    AT.backdrop:Show()
    UIParent:Hide()
  elseif clean then
    for _, e in ipairs(clean.frames) do
      e.f:SetParent(UIParent)
      e.f:SetScale(e.scale)
      if e.strata then e.f:SetFrameStrata(e.strata) end
    end
    clean = nil
    if AT.backdrop then AT.backdrop:Hide() end
    if not UIParent:IsShown() then UIParent:Show() end
  end
end

-- /loa shot: one clean picture of the Ledger window(s) open right now.
function AT.Shot()
  if not Screenshot then ns.Print("Screenshots: the game has no Screenshot function.") return end
  if InCombatLockdown and InCombatLockdown() then ns.Print("Screenshots: leave combat first.") return end
  local mw = ns.MainWindow.Frame and ns.MainWindow.Frame()
  if not (mw and mw:IsShown()) then ns.MainWindow.Show() end
  AT.Clean(true)
  ns.After(0.3, function()
    pcall(Screenshot)
    ns.After(0.5, function()
      AT.Clean(false)
      ns.Print("Picture saved in your World of Warcraft Screenshots folder.")
    end)
  end)
end

-- Theme tour (/loa autotest tour): each theme on the tab you have open, one
-- screenshot each (in your game's Screenshots folder), then your theme back.
function AT.Tour()
  if AT.running then return end
  if InCombatLockdown and InCombatLockdown() then ns.Print("Theme tour: leave combat first.") return end
  AT.running = true
  local T, list, i = ns.Theme, ns.Theme.TEMPLATES, 0
  local tab = ns.MainWindow.Current()
  ns.MainWindow.Show(tab)
  ns.Print("Theme tour: " .. #list .. " themes, one screenshot each. Please don't click meanwhile.")
  AT.Clean(true)
  local function step()
    i = i + 1
    local tp = list[i]
    if not tp then
      AT.Clean(false)
      T.Load()
      AT.running = false
      ns.Print("Theme tour done: " .. #list .. " screenshots in your Screenshots folder.")
      return
    end
    pcall(T.Apply, T.Build(tp.id))
    ns.MainWindow.Show(tab)
    AT.Adopt()
    ns.After(0.6, function()
      if Screenshot then pcall(Screenshot) end
      ns.After(0.9, step)
    end)
  end
  step()
end

-- Screenshots of every tab and options page (/loa autotest shots [all]):
-- in your theme, or in every theme with all. They land in the game's
-- Screenshots folder, in order, so they can be looked through or sent.
function AT.Shots(allThemes)
  if AT.running then return end
  if InCombatLockdown and InCombatLockdown() then ns.Print("Screenshots: leave combat first.") return end
  if not Screenshot then ns.Print("Screenshots: the game has no Screenshot function.") return end
  AT.running = true
  local steps, i = plan(allThemes), 0
  local startTab = ns.MainWindow.Current()
  local curTheme
  ns.Print("Screenshots: " .. #steps .. " pictures, about " .. math.ceil(#steps * 1.6) .. " seconds. Please don't click meanwhile.")
  ns.MainWindow.Show(startTab)
  AT.Clean(true)
  local function step()
    i = i + 1
    local s = steps[i]
    if not s then
      AT.running = false
      AT.Clean(false)
      ns.Theme.Load()
      if ns.Options.Frame and ns.Options.Frame() then ns.Options.Frame():Hide() end
      if LedgerOfAzerothShareCard then LedgerOfAzerothShareCard:Hide() end
      ns.MainWindow.Show(startTab)
      ns.Print("Screenshots done: " .. #steps .. " pictures in your Screenshots folder.")
      return
    end
    if s.theme and s.theme ~= curTheme then
      curTheme = s.theme
      pcall(ns.Theme.Apply, ns.Theme.Build(s.theme))
    end
    pcall(function()
      if s.tab then
        if ns.Options.Frame and ns.Options.Frame() then ns.Options.Frame():Hide() end
        ns.MainWindow.Show(s.tab)
      elseif s.page then
        ns.Options.Open(s.page)
        -- Clean pictures: the options window alone, not the ledger behind it.
        local mw = ns.MainWindow.Frame and ns.MainWindow.Frame()
        if mw and AT.IsClean() then mw:Hide() end
      else
        if ns.Options.Frame and ns.Options.Frame() then ns.Options.Frame():Hide() end
        ns.ShareCard.Show("session")
      end
    end)
    AT.Adopt()
    ns.After(0.7, function()
      pcall(Screenshot)
      ns.After(0.9, function()
        if s.card and LedgerOfAzerothShareCard then LedgerOfAzerothShareCard:Hide() end
        step()
      end)
    end)
  end
  step()
end
