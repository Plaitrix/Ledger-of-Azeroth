-- A small themed pop-up menu (right-click menus on item rows and the minimap
-- button). ns.Menu.Open(anchor, items) with items:
--   { text = "Link in chat", fn = function() end }
--   { text = "Watch on the HUD", checked = true, fn = ... }
--   { title = "Copper Ore" }       a heading line
--   { sep = true }                 a thin line
--   { text = "...", disabled = true }
-- A click anywhere else, or Escape, closes it.
local _, ns = ...
local UI = ns.UI
local W = UI.W
local M = {}
ns.Menu = M

local WIDTH_MIN, ROW = 160, 22
local menu, catcher

local function close()
  if menu then menu:Hide() end
  if catcher then catcher:Hide() end
end
M.Close = close

local function build()
  menu = CreateFrame("Frame", "LedgerOfAzerothMenu", UIParent, "BackdropTemplate")
  menu:SetFrameStrata("FULLSCREEN_DIALOG")
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  W.Box(menu, nil, "menu")
  menu.rows = {}
  menu:Hide()
  menu:SetScript("OnHide", function() if catcher then catcher:Hide() end end)
  tinsert(UISpecialFrames, "LedgerOfAzerothMenu")
  -- Catches a click outside the menu and closes it.
  catcher = CreateFrame("Button", nil, UIParent)
  catcher:SetFrameStrata("FULLSCREEN")
  catcher:SetAllPoints(UIParent)
  catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  catcher:SetScript("OnClick", close)
  catcher:Hide()
end

local function row(i)
  local r = menu.rows[i]
  if r then return r end
  r = CreateFrame("Button", nil, menu)
  r:SetHeight(ROW)
  r.hl = W.Flat(r, "BACKGROUND", 1, 1, 1, 0)
  r.hl:SetAllPoints()
  r.check = W.Text(r, 12, W.ACCENT[1], W.ACCENT[2], W.ACCENT[3])
  r.check:SetPoint("LEFT", r, "LEFT", 8, 0)
  r.text = W.Text(r, 12)
  r.text:SetPoint("LEFT", r, "LEFT", 24, 0)
  r.line = W.Flat(r, "ARTWORK", 1, 1, 1, 0.1)
  r.line:SetHeight(1)
  r.line:SetPoint("LEFT", r, "LEFT", 8, 0)
  r.line:SetPoint("RIGHT", r, "RIGHT", -8, 0)
  r:SetScript("OnEnter", function(self) if self.live then self.hl:SetVertexColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.18) end end)
  r:SetScript("OnLeave", function(self) self.hl:SetVertexColor(1, 1, 1, 0) end)
  r:SetScript("OnClick", function(self)
    if not self.live then return end
    local fn = self.fn
    close()
    if fn then
      local ok, err = pcall(fn)
      if not ok and ns.OnError then ns.OnError(err) end
    end
  end)
  menu.rows[i] = r
  return r
end

function M.Open(anchor, items)
  if not menu then build() end
  close()
  local width = WIDTH_MIN
  local y = 6
  local n = 0
  for i, it in ipairs(items or {}) do
    n = i
    local r = row(i)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -y)
    r:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -4, -y)
    r.fn = it.fn
    r.hl:SetVertexColor(1, 1, 1, 0)
    if it.sep then
      r:SetHeight(9)
      r.text:SetText("")
      r.check:SetText("")
      r.line:Show()
      r.live = false
      y = y + 9
    else
      r:SetHeight(ROW)
      r.line:Hide()
      r.text:SetText(it.title and ("|cffe8b860" .. tostring(it.title) .. "|r") or (it.text or ""))
      r.check:SetText(it.checked and "\226\156\147" or "") -- a check mark
      r.live = not it.title and not it.disabled and it.fn ~= nil
      r.text:SetAlpha((it.disabled and 0.45) or 1)
      width = math.max(width, (tonumber((r.text:GetStringWidth())) or 0) + 40)
      y = y + ROW
    end
    r:Show()
  end
  for i = n + 1, #menu.rows do menu.rows[i]:Hide() end
  if n == 0 then return end
  menu:SetSize(math.min(width, 360), y + 6)
  menu:ClearAllPoints()
  -- At the cursor; next to the anchor when the cursor is not known.
  local x, cy
  if GetCursorPosition then x, cy = GetCursorPosition() end
  local s = UIParent:GetEffectiveScale()
  if anchor and anchor.GetCenter and not x then
    menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  else
    menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (x or 0) / s + 4, (cy or 0) / s - 4)
  end
  catcher:Show()
  menu:Show()
  menu:Raise()
end

function M.IsOpen() return menu and menu:IsShown() or false end

---------------------------------------------------------------------------
-- The item menu (right-click an item row anywhere in the ledger window)
---------------------------------------------------------------------------
function M.ItemItems(link, extra)
  local id = ns.ItemIDFromLink(link)
  local name = ns.GetItemInfo(link) or (id and ns.db.itemNamesById[id]) or link
  local items = { { title = name } }
  items[#items + 1] = { text = "Link in chat", fn = function()
    -- Into an open chat box, else open one with the link in it.
    if ChatEdit_InsertLink and ChatEdit_InsertLink(link) then return end
    local open = _G["ChatFrame_OpenChat"]
    if open then open(link) end
  end }
  if id and ns.Tracker then
    items[#items + 1] = { text = "Watch on the HUD bar", checked = ns.Tracker.Find(id) ~= nil, fn = function()
      ns.Tracker.Toggle(id) ns.SafeRefresh() end }
  end
  if id and ns.WishList then
    items[#items + 1] = { text = "On my wish list", checked = ns.WishList.Get(id) ~= nil, fn = function()
      ns.WishList.Toggle(link) ns.SafeRefresh() end }
  end
  if id then
    local keep = ns.db.settings.sellKeep
    items[#items + 1] = { text = "Keep out of the sell list", checked = keep[id] == true, fn = function()
      keep[id] = (not keep[id]) or nil
      ns:Fire("SELLLIST") ns.SafeRefresh() end }
    items[#items + 1] = { text = "Ignore in loot value", checked = ns.IsIgnored(id), fn = function()
      ns.SetIgnored(id, not ns.IsIgnored(id))
      ns.Print((ns.IsIgnored(id) and "Ignored in loot value: " or "Counted in loot value again: ") .. (select(2, ns.GetItemInfo(id)) or name))
      ns.SafeRefresh() end }
  end
  local alert = ns.Upkeep and ns.Upkeep.AlertMenuItem(link)
  if alert then items[#items + 1] = alert end
  for _, e in ipairs(extra or {}) do items[#items + 1] = e end
  return items
end

function M.ItemMenu(anchor, link, extra)
  M.Open(anchor, M.ItemItems(link, extra))
end
