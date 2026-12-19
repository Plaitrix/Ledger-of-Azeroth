-- Round minimap button with the Ledger icon. Drag to move it around the
-- minimap; left-click opens the ledger, right-click opens the quick menu.
local _, ns = ...
local MB = {}
ns.MinimapButton = MB

local btn

local function place()
  local angle = math.rad(ns.db.settings.minimapAngle or 200)
  local r = (Minimap:GetWidth() / 2) + 5
  btn:ClearAllPoints()
  btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function onDragUpdate()
  local mx, my = Minimap:GetCenter()
  local scale = Minimap:GetEffectiveScale()
  local cx, cy = GetCursorPosition()
  cx, cy = cx / scale, cy / scale
  ns.db.settings.minimapAngle = math.deg(math.atan2(cy - my, cx - mx)) % 360
  place()
end

local function build()
  btn = CreateFrame("Button", "LedgerOfAzerothMinimapButton", Minimap)
  btn:SetSize(31, 31)
  btn:SetFrameStrata("MEDIUM")
  btn:SetFrameLevel(8)
  btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  btn:RegisterForDrag("LeftButton")
  btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local bg = btn:CreateTexture(nil, "BACKGROUND")
  bg:SetSize(24, 24)
  bg:SetPoint("CENTER")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

  local icon = btn:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)
  icon:SetPoint("CENTER")
  icon:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  if btn.CreateMaskTexture then
    local mask = btn:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
  end

  local border = btn:CreateTexture(nil, "OVERLAY")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  btn:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      if ns.Comfort then ns.Comfort.QuickMenu(btn) else ns.Options.Open() end
    else
      ns.MainWindow.Toggle()
    end
  end)
  btn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", onDragUpdate) end)
  btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Ledger of Azeroth", 1, 0.82, 0)
    local today = ns.Ledger.Totals("day", nil, true)
    GameTooltip:AddDoubleLine("Today", ns.UI.SignedMoney(today.net), 0.8, 0.8, 0.8)
    GameTooltip:AddDoubleLine("Gold per hour", ns.FormatMoney(ns.Session.GoldPerHour(), true) .. "/h", 0.8, 0.8, 0.8)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Left-click: open the ledger", 1, 1, 1)
    GameTooltip:AddLine("Right-click: quick menu", 1, 1, 1)
    GameTooltip:AddLine("Drag: move", 1, 1, 1)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", GameTooltip_Hide)
  place()
end

function MB.Update()
  if ns.db.settings.minimapButton then
    if not btn then build() end
    btn:Show()
  elseif btn then
    btn:Hide()
  end
end

ns:Listen("READY", MB.Update)
