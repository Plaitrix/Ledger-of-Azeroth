-- Search everything: one box that finds tabs, settings, items on all your
-- characters, guides and characters, and takes you there. /loa search, the
-- Search button in the ledger window, or a key binding.
local _, ns = ...
local UI = ns.UI
local Se = {}
ns.Search = Se

local frame
local MAX = 12
local results = {}
local selected = 1

local function find(hay, needle)
  return type(hay) == "string" and hay:lower():find(needle, 1, true) ~= nil
end

-- Results: { kind, text, sub, icon, go = function }.
function Se.Find(q)
  q = (q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local out = {}
  if #q < 2 then return out end
  local MW = ns.MainWindow
  local function add(kind, text, sub, icon, go)
    if #out < 40 then out[#out + 1] = { kind = kind, text = text, sub = sub, icon = icon, go = go } end
  end
  -- Tabs.
  for _, name in ipairs(MW.TabNames()) do
    if find(name, q) then add("Tab", name, "Open the " .. name .. " tab", nil, function() MW.Show(name) end) end
  end
  -- Settings.
  local ok, index = pcall(ns.Options.Index)
  if ok and index then
    for _, e in ipairs(index) do
      if find(e.label, q) or find(e.tip, q) then
        add("Setting", e.label, "Options > " .. (e.pageTitle or e.page), nil, function() ns.Options.Open(e.page) end)
      end
    end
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

local function paint()
  for i, r in ipairs(frame.rows) do
    local e = results[i]
    r:SetShown(e ~= nil)
    if e then
      r.kind:SetText(e.kind:upper())
      r.text:SetText(e.text)
      r.sub:SetText(e.sub or "")
      r.icon:SetTexture(e.icon or "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
      if i == selected then r:SetBackdropColor(UI.W.ACCENT[1], UI.W.ACCENT[2], UI.W.ACCENT[3], 0.14)
      else r:SetBackdropColor(1, 1, 1, 0.03) end
    end
  end
  frame.empty:SetShown(#results == 0)
  local shown = math.min(#results, MAX)
  frame:SetHeight(60 + math.max(shown, 1) * 38)
end

local function go(i)
  local e = results[i]
  if not e then return end
  frame:Hide()
  e.go()
end

local function build()
  local W = UI.W
  frame = CreateFrame("Frame", "LedgerOfAzerothSearch", UIParent, "BackdropTemplate")
  frame:SetSize(520, 100)
  frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  W.Box(frame, nil, "window")
  tinsert(UISpecialFrames, "LedgerOfAzerothSearch")
  local close = W.Button(frame, 32, "X", function() frame:Hide() end)
  close:SetHeight(32)
  close:SetPoint("TOPRIGHT", -12, -12)
  local box = CreateFrame("EditBox", nil, frame)
  box:SetPoint("TOPLEFT", 12, -12)
  box:SetPoint("TOPRIGHT", close, "TOPLEFT", -6, 0)
  box:SetHeight(32)
  W.Box(box)
  box:SetFontObject(GameFontHighlight)
  box:SetTextInsets(10, 10, 0, 0)
  box:SetAutoFocus(true)
  local hint = W.Text(box, 12, 0.5, 0.5, 0.55)
  hint:SetPoint("LEFT", 10, 0)
  hint:SetText("Search tabs, settings, items, guides, characters...")
  box:SetScript("OnTextChanged", function(self)
    local t = self:GetText() or ""
    hint:SetShown(t == "")
    results = Se.Find(t)
    selected = 1
    paint()
  end)
  box:SetScript("OnEscapePressed", function() frame:Hide() end)
  box:SetScript("OnEnterPressed", function() go(selected) end)
  box:SetScript("OnKeyDown", function(_, key)
    if key == "DOWN" then selected = math.min(selected + 1, math.min(#results, MAX)) paint()
    elseif key == "UP" then selected = math.max(selected - 1, 1) paint() end
  end)
  frame.box = box
  frame.rows = {}
  for i = 1, MAX do
    local r = CreateFrame("Button", nil, frame, "BackdropTemplate")
    W.Box(r, nil, "inset")
    r:SetHeight(34)
    r:SetPoint("TOPLEFT", 12, -52 - (i - 1) * 38)
    r:SetPoint("TOPRIGHT", -12, -52 - (i - 1) * 38)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(22, 22)
    r.icon:SetPoint("LEFT", 8, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.text = W.Text(r, 12, 0.92, 0.92, 0.93)
    r.text:SetPoint("TOPLEFT", 38, -4)
    r.text:SetPoint("RIGHT", -90, 0)
    r.sub = W.Text(r, 10, 0.6, 0.6, 0.64)
    r.sub:SetPoint("TOPLEFT", 38, -19)
    r.sub:SetPoint("RIGHT", -90, 0)
    r.kind = W.Text(r, 9, 0.62, 0.62, 0.66, "RIGHT")
    r.kind:SetPoint("RIGHT", -10, 0)
    r:SetScript("OnClick", function() go(i) end)
    r:SetScript("OnEnter", function() selected = i paint() end)
    frame.rows[i] = r
  end
  frame.empty = W.Text(frame, 11, 0.6, 0.6, 0.64)
  frame.empty:SetPoint("TOPLEFT", 22, -60)
  frame.empty:SetText("Type at least two letters. Up and Down pick, Enter goes there.")
  frame:SetScript("OnShow", function()
    box:SetText("") box:SetFocus() results = {} paint()
    -- A click anywhere else closes it.
    pcall(frame.RegisterEvent, frame, "GLOBAL_MOUSE_DOWN")
  end)
  frame:SetScript("OnHide", function()
    box:ClearFocus()
    pcall(frame.UnregisterEvent, frame, "GLOBAL_MOUSE_DOWN")
  end)
  frame:SetScript("OnEvent", function(self, event)
    if event == "GLOBAL_MOUSE_DOWN" and not (MouseIsOver and MouseIsOver(self)) then self:Hide() end
  end)
  -- Clicking into the game world takes the focus away: close then too, so
  -- your keys move your character again.
  box:SetScript("OnEditFocusLost", function()
    C_Timer.After(0.1, function() if frame:IsShown() and not (MouseIsOver and MouseIsOver(frame)) then frame:Hide() end end)
  end)
  frame:Hide()
end

function Se.Toggle()
  if not frame then build() end
  frame:SetShown(not frame:IsShown())
end

function Se.Open(text)
  if not frame then build() end
  frame:Show()
  if text then frame.box:SetText(text) end
end
