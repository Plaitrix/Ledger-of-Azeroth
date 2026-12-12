-- Small always-on bar: session gold per hour, session time, today's net.
local _, ns = ...
local UI = ns.UI

local hud

local function build()
  hud = CreateFrame("Button", "LedgerOfAzerothHUD", UIParent, "BackdropTemplate")
  hud:SetSize(300, 24)
  hud:SetFrameStrata("MEDIUM")
  UI.Panel(hud)
  UI.MakeMovable(hud, "hudPos")
  UI.RestorePos(hud, "hudPos", { "TOP", "TOP", 0, -120 })

  local icon = hud:CreateTexture(nil, "ARTWORK")
  icon:SetSize(16, 16)
  icon:SetPoint("LEFT", 8, 0)
  icon:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")

  hud.text = UI.Text(hud, "GameFontHighlightSmall")
  hud.text:SetPoint("LEFT", icon, "RIGHT", 6, 0)

  hud:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  hud:SetScript("OnClick", function(_, button)
    if IsShiftKeyDown and IsShiftKeyDown() then
      ns.Segments.ToggleFarm()
    elseif button == "RightButton" then
      local paused = ns.Session.TogglePause()
      ns.Print(paused and "Session paused." or "Session resumed.")
    else
      ns.MainWindow.Toggle()
    end
  end)
  hud:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Ledger of Azeroth", 1, 0.82, 0)
    GameTooltip:AddLine("Left-click: open window", 1, 1, 1)
    GameTooltip:AddLine("Right-click: pause / resume session", 1, 1, 1)
    GameTooltip:AddLine("Shift-click: start / stop a farm session", 1, 1, 1)
    GameTooltip:AddLine("Drag: move", 1, 1, 1)
    GameTooltip:Show()
  end)
  hud:SetScript("OnLeave", GameTooltip_Hide)
end

local function isMaxLevel()
  if IsPlayerAtEffectiveMaxLevel then
    local ok, max = pcall(IsPlayerAtEffectiveMaxLevel)
    if ok and max ~= nil then return max end
  end
  if GetMaxPlayerLevel then return UnitLevel("player") >= GetMaxPlayerLevel() end
  return false
end

local function short(n)
  if n >= 1e6 then return string.format("%.1fm", n / 1e6) end
  if n >= 1e3 then return string.format("%.1fk", n / 1e3) end
  return tostring(math.floor(n))
end

local DOT = "  |cff888888·|r  "
local function update()
  if not hud or not hud:IsShown() then return end
  local S = ns.Session
  local today = ns.Ledger.Totals("day", nil, true)
  local parts = { ns.FormatMoney(S.GoldPerHour(), true) .. "/h", ns.FormatDuration(S.Elapsed()), "Today " .. UI.SignedMoney(today.net) }
  local farm = ns.Segments.Farm()
  if farm then
    parts[#parts + 1] = "|cff66dd66Farm|r " .. ns.FormatMoney(farm.gph, true) .. "/h  |cff888888" .. ns.FormatDuration(farm.time) .. "|r"
  end
  if ns.db.settings.hudXP ~= false and not isMaxLevel() and not (IsXPUserDisabled and IsXPUserDisabled()) then
    local ttl = S.TimeToLevel()
    parts[#parts + 1] = "|cff9d7cff" .. short(S.XPPerHour()) .. " XP/h|r" ..
      (ttl and ("  |cff888888" .. ns.FormatDuration(ttl) .. " to " .. (UnitLevel("player") + 1) .. "|r") or "")
  end
  hud.text:SetText(table.concat(parts, DOT) .. (S.paused and (" |cffff6060(" .. S.PauseText() .. ")|r") or ""))
  local fs = hud.text
  local w = (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 260
  hud:SetWidth(math.max(math.ceil(w) + 38, 120)) -- 8 + icon 16 + 6 on the left, 8 on the right
end

function ns.SetHUDShown(show)
  ns.db.settings.hud = show
  if show and not hud then build() end
  if hud then hud:SetShown(show) end
  update()
end

ns:Listen("READY", function()
  if ns.db.settings.hud then build() end
  C_Timer.NewTicker(1, update)
  update()
end)
