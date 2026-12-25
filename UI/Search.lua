-- Search: the ledger window and the options window each have a search box
-- in their header that finds things in that window only (the ledger: tabs,
-- characters, guides, items on all your characters; options: settings).
-- /loa search or the key binding opens one box that searches both.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local Se = {}
ns.Search = Se

local function find(hay, needle)
  return type(hay) == "string" and hay:lower():find(needle, 1, true) ~= nil
end

-- Results: { kind, text, sub, icon, go = function }.
-- scope: "ledger" (the ledger window: tabs, characters, guides, items),
-- "options" (settings only) or nil for both.
function Se.Find(q, scope)
  q = (q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local out = {}
  if #q < 2 then return out end
  local MW = ns.MainWindow
  local function add(kind, text, sub, icon, go)
    if #out < 40 then out[#out + 1] = { kind = kind, text = text, sub = sub, icon = icon, go = go } end
  end
  local ledger, options = scope ~= "options", scope ~= "ledger"
  -- Settings first in the options window.
  if options then
    local ok, index = pcall(ns.Options.Index)
    if ok and index then
      for _, e in ipairs(index) do
        if find(e.label, q) or find(e.tip, q) then
          add("Setting", e.label, "Options > " .. (e.pageTitle or e.page), nil, function()
            if ns.Options.Reveal then ns.Options.Reveal(e) else ns.Options.Open(e.page) end
          end)
        end
      end
      -- Page names too.
      for _, e in ipairs(index) do
        if e.pageTitle and find(e.pageTitle, q) and not out["page:" .. e.page] then
          out["page:" .. e.page] = true
          add("Page", e.pageTitle, "Open this options page", nil, function() ns.Options.Open(e.page) end)
        end
      end
    end
  end
  if not ledger then return out end
  -- Tabs.
  for _, name in ipairs(MW.TabNames()) do
    if find(name, q) then add("Tab", name, "Open the " .. name .. " tab", nil, function() MW.Show(name) end) end
  end
  -- Characters.
  for _, c in ipairs(ns.Data.Characters()) do
    if find(c[2], q) then
      add("Character", c[2], "Show this character's data", nil, function()
        ns.db.settings.viewChar = (c[1] ~= ns.charKey) and c[1] or nil
        MW.Show("Characters")
        MW.Refresh()
      end)
    end
  end
  -- Guides.
  local seen = {}
  for _, list in ipairs({ ns.Guides.Own(), ns.Guides.Starters() }) do
    for _, g in ipairs(list or {}) do
      if not seen[g.id] and (find(g.name, q) or find(g.zone, q)) then
        seen[g.id] = true
        add("Guide", g.name, g.zone or "Guide", nil, function() MW.ShowSearch("Guides", g.name) end)
      end
    end
  end
  -- Items you have seen, then find them on your characters.
  local n = 0
  for id, name in pairs(ns.db.itemNamesById or {}) do
    if n >= 8 then break end
    if find(name, q) then
      n = n + 1
      local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
      add("Item", name, "Where it is on your characters", icon, function() MW.ShowSearch("Items", name) end)
    end
  end
  return out
end

-- A search: a box and a list of results under it. The floating one
-- (/loa search, key binding) holds its own box and searches everything; the
-- ones in the ledger and options windows sit in their headers and search
-- only their own window.
local MAX = 12

local function newSearch(scope, parent, box)
  local W = UI.W
  local se = { scope = scope, results = {}, selected = 1 }
  local floating = box == nil
  local frame = CreateFrame("Frame", floating and "LedgerOfAzerothSearch" or nil, floating and UIParent or parent, "BackdropTemplate")
  se.frame = frame
  frame:SetSize(floating and 520 or 440, 100)
  if floating then
    frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    tinsert(UISpecialFrames, "LedgerOfAzerothSearch")
  else
    frame:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 0, -4)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
  end
  W.Box(frame, nil, floating and "window" or "menu")
  local top = 8
  if floating then
    local close = W.Button(frame, 32, "X", function() frame:Hide() end)
    close:SetHeight(32)
    close:SetPoint("TOPRIGHT", -12, -12)
    box = CreateFrame("EditBox", nil, frame)
    box:SetPoint("TOPLEFT", 12, -12)
    box:SetPoint("TOPRIGHT", close, "TOPLEFT", -6, 0)
    box:SetHeight(32)
    top = 52
  end
  ns.Theme.Edit(box)
  W.Box(box)
  box:SetFontObject(floating and GameFontHighlight or GameFontHighlightSmall)
  box:SetTextInsets(10, 24, 0, 0)
  box:SetAutoFocus(floating)
  local hint = W.Text(box, floating and 12 or 11, 0.5, 0.5, 0.55)
  hint:SetPoint("LEFT", 10, 0)
  hint:SetPoint("RIGHT", -8, 0)
  hint:SetWordWrap(false)
  hint:SetText(scope == "ledger" and "Search the ledger..." or scope == "options" and "Search settings..."
    or "Search tabs, settings, items, guides, characters...")
  se.box, se.hint = box, hint

  local function paint()
    for i, r in ipairs(frame.rows) do
      local e = se.results[i]
      r:SetShown(e ~= nil)
      if e then
        r.kind:SetText(e.kind:upper())
        r.text:SetText(e.text)
        r.sub:SetText(e.sub or "")
        r.icon:SetTexture(e.icon or "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
        if i == se.selected then r:SetBackdropColor(UI.W.ACCENT[1], UI.W.ACCENT[2], UI.W.ACCENT[3], 0.14)
        else r:SetBackdropColor(1, 1, 1, 0.03) end
      end
    end
    frame.empty:SetShown(#se.results == 0)
    frame.empty:SetText(#(box:GetText() or "") < 2 and "Type at least two letters. Up and Down pick, Enter goes there."
      or "Nothing found here." .. (scope and "  /loa search looks everywhere." or ""))
    local shown = math.min(#se.results, MAX)
    frame:SetHeight(top + 8 + math.max(shown, 1) * 38)
  end
  se.paint = paint

  local function go(i)
    local e = se.results[i]
    if not e then return end
    frame:Hide()
    if not floating then box:SetText("") box:ClearFocus() end
    e.go()
  end

  box:SetScript("OnTextChanged", function(self)
    local t = self:GetText() or ""
    hint:SetShown(t == "")
    se.results = Se.Find(t, scope)
    se.selected = 1
    if not floating then frame:SetShown(t ~= "" and self:HasFocus()) end
    paint()
  end)
  box:SetScript("OnEscapePressed", function(self)
    if floating then frame:Hide() else self:SetText("") self:ClearFocus() frame:Hide() end
  end)
  box:SetScript("OnEnterPressed", function() go(se.selected) end)
  box:SetScript("OnKeyDown", function(_, key)
    if key == "DOWN" then se.selected = math.min(se.selected + 1, math.min(#se.results, MAX)) paint()
    elseif key == "UP" then se.selected = math.max(se.selected - 1, 1) paint() end
  end)
  if not floating then
    box:SetScript("OnEditFocusGained", function(self) if (self:GetText() or "") ~= "" then frame:Show() end end)
  end
  frame.rows = {}
  for i = 1, MAX do
    local r = CreateFrame("Button", nil, frame, "BackdropTemplate")
    W.Box(r, nil, "inset")
    r:SetHeight(34)
    r:SetPoint("TOPLEFT", 8 + (floating and 4 or 0), -top - (i - 1) * 38)
    r:SetPoint("TOPRIGHT", -8 - (floating and 4 or 0), -top - (i - 1) * 38)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(22, 22)
    r.icon:SetPoint("LEFT", 8, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.text = W.Text(r, 12, 0.92, 0.92, 0.93)
    r.text:SetPoint("TOPLEFT", 38, -4)
    r.text:SetPoint("RIGHT", -80, 0)
    r.sub = W.Text(r, 10, 0.6, 0.6, 0.64)
    r.sub:SetPoint("TOPLEFT", 38, -19)
    r.sub:SetPoint("RIGHT", -80, 0)
    r.kind = W.Text(r, 9, 0.62, 0.62, 0.66, "RIGHT")
    r.kind:SetPoint("RIGHT", -10, 0)
    r:SetScript("OnClick", function() go(i) end)
    r:SetScript("OnEnter", function() se.selected = i paint() end)
    frame.rows[i] = r
  end
  frame.empty = W.Text(frame, 11, 0.6, 0.6, 0.64)
  frame.empty:SetPoint("TOPLEFT", 14, -top - 8)
  frame:SetScript("OnShow", function()
    if floating then box:SetText("") box:SetFocus() se.results = {} end
    paint()
    -- A click anywhere else closes it.
    pcall(frame.RegisterEvent, frame, "GLOBAL_MOUSE_DOWN")
  end)
  frame:SetScript("OnHide", function()
    if floating then box:ClearFocus() end
    pcall(frame.UnregisterEvent, frame, "GLOBAL_MOUSE_DOWN")
  end)
  frame:SetScript("OnEvent", function(self, event)
    if event == "GLOBAL_MOUSE_DOWN" and not (ns.MouseOver(self) or ns.MouseOver(box)) then
      self:Hide()
      if not floating then box:ClearFocus() end
    end
  end)
  -- Clicking into the game world takes the focus away: close then too, so
  -- your keys move your character again.
  box:SetScript("OnEditFocusLost", function()
    ns.After(0.1, function() if frame:IsShown() and not ns.MouseOver(frame) then frame:Hide() end end)
  end)
  frame:Hide()
  return se
end
Se.New = newSearch

-- A search box for a window's header: searches only that window.
-- scope "ledger" or "options". Returns the box (a frame to place).
function Se.Box(parent, scope, width)
  local box = CreateFrame("EditBox", nil, parent)
  box:SetSize(width or 180, 30)
  box:SetAutoFocus(false)
  local se = newSearch(scope, parent, box)
  box.search = se
  -- A small magnifier on the right.
  local icon = box:CreateTexture(nil, "OVERLAY")
  icon:SetSize(12, 12)
  icon:SetPoint("RIGHT", -8, 0)
  icon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
  icon:SetVertexColor(0.7, 0.7, 0.7)
  return box
end

local floatSe
function Se.Toggle()
  if not floatSe then floatSe = newSearch(nil) end
  floatSe.frame:SetShown(not floatSe.frame:IsShown())
end

function Se.Open(text)
  if not floatSe then floatSe = newSearch(nil) end
  floatSe.frame:Show()
  if text then floatSe.box:SetText(text) end
end
