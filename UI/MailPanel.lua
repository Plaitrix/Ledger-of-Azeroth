-- "Send to alts" panel beside the mailbox: what goes to which character,
-- item by item. Click an item to change where that item goes.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local W = UI.W
local M = ns.Mailer
local MP = {}
ns.MailPanel = MP

local WIDTH, ICON, PER_ROW, PAD = 276, 30, 7, 12
local panel, menu
local pool, used = {}, 0       -- item buttons
local texts, tUsed = {}, 0     -- font strings
local btns, bUsed = {}, 0      -- small buttons

local function S() return ns.db.settings end

---------------------------------------------------------------------------
-- Item menu: where should this item go?
---------------------------------------------------------------------------
local function closeMenu() if menu then menu:Hide() end end
local function openMenu(anchor, itemID, link)
  if not menu then
    menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    W.Box(menu, 0.98)
    menu.rows = {}
    menu:EnableMouse(true)
  end
  for _, r in ipairs(menu.rows) do r:Hide() end
  local opts = { { "__title" } }
  for _, r in ipairs(M.Recipients()) do if M.Reachable(r[1]) then opts[#opts + 1] = { r[1], "Send to " .. r[2] } end end
  opts[#opts + 1] = M.IsNever(itemID) and { "__unnever", "|cff80ff80Allow sending it from this character again|r" }
    or { "__never", "|cffff8080Never send from this character|r" }
  opts[#opts + 1] = { false, "|cffff8080Never send from any character|r" }
  if S().mailItems[itemID] ~= nil then opts[#opts + 1] = { "__clear", "|cffaaaaaaUse the rule for its kind|r" } end
  for i, o in ipairs(opts) do
    local b = menu.rows[i]
    if not b then
      b = CreateFrame("Button", nil, menu)
      b:SetHeight(22)
      b.hl = W.Flat(b, "BACKGROUND", 1, 0.8, 0.4, 0)
      b.hl:SetAllPoints()
      b.text = W.Text(b, 11)
      b.text:SetPoint("LEFT", 8, 0)
      b:SetScript("OnEnter", function(self) if self.value ~= "__title" then self.hl:SetAlpha(0.18) end end)
      b:SetScript("OnLeave", function(self) self.hl:SetAlpha(0) end)
      menu.rows[i] = b
    end
    b:SetPoint("TOPLEFT", 3, -3 - (i - 1) * 22)
    b:SetPoint("TOPRIGHT", -3, -3 - (i - 1) * 22)
    b.value = o[1]
    b.text:SetText(o[1] == "__title" and ((link or "Item") .. "|cffaaaaaa goes to...|r") or o[2])
    b:SetScript("OnClick", function(self)
      if self.value == "__title" then return end
      if self.value == "__clear" then S().mailItems[itemID] = nil
      elseif self.value == "__never" then M.SetNever(itemID, true)
      elseif self.value == "__unnever" then M.SetNever(itemID, false)
      else S().mailItems[itemID] = self.value end
      closeMenu()
      MP.Refresh()
    end)
    b:Show()
  end
  menu:SetSize(250, #opts * 22 + 6)
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  menu:Show()
end

---------------------------------------------------------------------------
-- Building blocks
---------------------------------------------------------------------------
local function text(size, r, g, b)
  tUsed = tUsed + 1
  local t = texts[tUsed]
  if not t then t = W.Text(panel.content, size) texts[tUsed] = t end
  W.Font(t, size)
  t:SetTextColor(r or 0.92, g or 0.92, b or 0.92)
  t:ClearAllPoints()
  t:Show()
  return t
end

local function smallButton(label, onClick)
  bUsed = bUsed + 1
  local b = btns[bUsed]
  if not b then b = W.Button(panel.content, 70, "", nil) b:SetHeight(20) btns[bUsed] = b end
  b.text:SetText(label)
  b:SetScript("OnClick", onClick)
  b:ClearAllPoints()
  b:Show()
  return b
end

local function itemButton(id, it, dim, why)
  used = used + 1
  local b = pool[used]
  if not b then
    b = CreateFrame("Button", nil, panel.content)
    b:SetSize(ICON, ICON)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.count = W.Text(b, 11, 1, 1, 1, "RIGHT")
    W.Font(b.count, 11, "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", -1, 1)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      if self.link then GameTooltip:SetHyperlink(self.link) end
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine("|cffe8b860Ledger:|r " .. self.why, 1, 1, 1, true)
      GameTooltip:AddLine("Click to choose where this item goes.", 0.6, 0.6, 0.6)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnClick", function(self) openMenu(self, self.id, self.link) end)
    pool[used] = b
  end
  b.id, b.link, b.why = id, it.link, why
  local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or select(10, ns.GetItemInfo(it.link or id))
  b.icon:SetTexture(icon or 134400)
  b.icon:SetDesaturated(dim and true or false)
  b.icon:SetAlpha(dim and 0.55 or 1)
  b.count:SetText(it.qty > 1 and it.qty or "")
  b:ClearAllPoints()
  b:Show()
  return b
end

-- A grid of item icons; returns the new y.
local function grid(items, y, dim, whyFn)
  local arr = {}
  for id, it in pairs(items) do arr[#arr + 1] = { id = id, it = it } end
  table.sort(arr, function(a, b) return (a.it.kind or "") .. a.id < (b.it.kind or "") .. b.id end)
  for i, e in ipairs(arr) do
    local b = itemButton(e.id, e.it, dim, whyFn(e.id, e.it))
    local col, row = (i - 1) % PER_ROW, math.floor((i - 1) / PER_ROW)
    b:SetPoint("TOPLEFT", PAD + col * (ICON + 4), y - row * (ICON + 4))
  end
  return y - math.ceil(#arr / PER_ROW) * (ICON + 4)
end

local function whyText(id, it, to)
  local s = S()
  if it.kind == "item" then return "Item rule: goes to " .. M.Label(to) .. "." end
  if it.kind == "want" then return M.Label(to) .. " asked for this item (wanted list)." end
  if it.note then return it.note .. ": goes to " .. M.Label(to) .. "." end
  return M.KindLabel(it.kind) .. " go to " .. M.Label(to) .. " (Options > Mail)."
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
local function build()
  panel = CreateFrame("Frame", "LedgerOfAzerothMailPanel", UIParent, "BackdropTemplate")
  panel:SetWidth(WIDTH)
  UI.Panel(panel)
  panel:SetFrameStrata("HIGH")
  panel:EnableMouse(true)
  local icon = panel:CreateTexture(nil, "ARTWORK")
  icon:SetSize(18, 18)
  icon:SetPoint("TOPLEFT", 10, -9)
  icon:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  local title = UI.Text(panel, "GameFontNormal")
  title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
  title:SetText("Send to alts")
  local gear = CreateFrame("Button", nil, panel)
  gear:SetSize(16, 16)
  gear:SetPoint("TOPRIGHT", -10, -10)
  gear:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
  gear:SetScript("OnClick", function() ns.Options.Open("mail") end)
  gear:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Who gets what", 1, 0.82, 0)
    GameTooltip:AddLine("Pick a character for each kind of material in Options > Mail.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  gear:SetScript("OnLeave", GameTooltip_Hide)
  local line = UI.Line(panel)
  line:SetPoint("TOPLEFT", 10, -34)
  line:SetPoint("TOPRIGHT", -10, -34)
  panel.content = CreateFrame("Frame", nil, panel)
  panel.content:SetPoint("TOPLEFT", 0, -40)
  panel.content:SetPoint("TOPRIGHT", 0, -40)
  panel.content:SetHeight(10)
  panel.send = W.Button(panel, WIDTH - PAD * 2, "Send all", function() closeMenu() M.Send() end, true)
  panel.send:SetPoint("BOTTOM", 0, 10)
  panel:Hide()
end

-- Docked to the mailbox and parented to it, so it hides with it. Without
-- a mailbox frame (or opened with /loa mail) it floats.
local floating = false
local function place()
  panel:ClearAllPoints()
  if MailFrame and not floating then
    panel:SetParent(MailFrame)
    panel:SetFrameStrata("HIGH")
    panel:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 6, 0)
  else
    panel:SetParent(UIParent)
    panel:SetPoint("LEFT", UIParent, "CENTER", 200, 0)
  end
end

function MP.Refresh()
  if not (panel and panel:IsShown()) then return end
  for i = 1, used do pool[i]:Hide() end
  for i = 1, tUsed do texts[i]:Hide() end
  for i = 1, bUsed do btns[i]:Hide() end
  used, tUsed, bUsed = 0, 0, 0
  local plan, kept = M.Plan()
  local y = -4
  local order = {}
  for r in pairs(plan) do if r ~= "__none" then order[#order + 1] = r end end
  table.sort(order, function(a, b) return M.Label(a) < M.Label(b) end)
  for _, r in ipairs(order) do
    local p = plan[r]
    local h = text(12, 1, 0.82, 0)
    h:SetPoint("TOPLEFT", PAD, y)
    h:SetPoint("RIGHT", panel.content, "RIGHT", -PAD - 76, 0)
    h:SetText(M.Label(r) .. " |cff777777" .. #p.stacks .. " stack" .. (#p.stacks == 1 and "" or "s") .. "|r")
    local sb = smallButton("Send", function() closeMenu() M.Send(r) end)
    sb:SetPoint("TOPRIGHT", panel.content, "TOPRIGHT", -PAD, y + 3)
    y = grid(p.items, y - 20, false, function(id, it) return whyText(id, it, r) end) - 8
  end
  if #order == 0 and not amount then
    local t = text(11, 0.6, 0.6, 0.6)
    t:SetPoint("TOPLEFT", PAD, y)
    t:SetPoint("RIGHT", panel.content, "RIGHT", -PAD, 0)
    t:SetWordWrap(true)
    local anyRule = next(S().mailRules or {}) or next(S().mailItems or {})
    t:SetText(anyRule and "Nothing in your bags to send right now." or
      "Pick who gets ore, herbs, cloth and more in Options > Mail (the gear above), or click an item below.")
    y = y - (t:GetStringHeight() or 14) - 10
  end
  local amount, goldLine = M.GoldPlan()
  if goldLine then
    local g = text(11, amount and 1 or 0.6, amount and 0.82 or 0.6, amount and 0 or 0.6)
    g:SetPoint("TOPLEFT", PAD, y)
    g:SetPoint("RIGHT", panel.content, "RIGHT", -PAD, 0)
    g:SetWordWrap(true)
    g:SetText(goldLine)
    y = y - (g:GetStringHeight() or 14) - 10
  end
  if plan.__none then
    local h = text(11, 0.7, 0.7, 0.7)
    h:SetPoint("TOPLEFT", PAD, y)
    h:SetText("Not sent |cff777777(no one picked; click to pick)|r")
    y = grid(plan.__none.items, y - 18, true, function(id, it)
      return it.note or (M.KindLabel(it.kind) .. ": no character picked.") end) - 8
  end
  if next(kept) then
    local h = text(11, 0.7, 0.7, 0.7)
    h:SetPoint("TOPLEFT", PAD, y)
    h:SetText("Kept |cff777777(click to change)|r")
    y = grid(kept, y - 18, true, function(_, it) return "Kept: " .. (it.why or "kept") .. "." end) - 8
  end
  panel.content:SetHeight(-y)
  local n = M.MailCount(plan)
  panel.send.text:SetText(M.IsSending() and "Sending..." or M.IsReady() and "Send (press once more)" or (n > 0 and ("Send all (" .. n .. " mail" .. (n == 1 and "" or "s") .. ")") or "Send all"))
  panel:SetHeight(40 - y + 50)
end

local pending
local function refreshSoon()
  if pending then return end
  pending = true
  ns.After(0.3, function() pending = nil MP.Refresh() end)
end

local function hide() closeMenu() if panel then panel:Hide() end floating = false end

ns:On("MAIL_SHOW", function()
  if S().mailPanel == false then return end
  if not panel then build() end
  floating = false
  place()
  panel:Show()
  MP.Refresh()
end)
ns:On("MAIL_CLOSED", hide)
-- Newer clients close the mailbox through the interaction manager.
ns:On("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(_, kind)
  local mail = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.MailInfo
  if kind == nil or kind == mail then hide() end
end)
ns:On("BAG_UPDATE_DELAYED", refreshSoon)
ns:On("PLAYER_MONEY", refreshSoon)
ns:Listen("MAILER_UPDATE", refreshSoon)
function MP.Toggle()
  if not panel then build() end
  if panel:IsShown() then hide() return end
  floating = not (MailFrame and MailFrame:IsShown())
  place()
  panel:Show()
  MP.Refresh()
end
