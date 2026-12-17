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
  hud.icon = icon
  -- Second line: the items you watch.
  hud.track = UI.Text(hud, "GameFontHighlightSmall")
  hud.track:SetPoint("TOPLEFT", hud, "TOPLEFT", 30, -24)
  hud.track:Hide()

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
    GameTooltip:AddLine("Alt-click an item in the ledger window to watch it here.", 0.7, 0.7, 0.7, true)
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
    local p = "|cff66dd66Farm|r " .. ns.FormatMoney(farm.gph, true) .. "/h  |cff888888" .. ns.FormatDuration(farm.time) .. "|r"
    local pct, text = ns.Tracker.TargetProgress(farm)
    if pct then p = p .. "  " .. (pct >= 1 and "|cff66dd66" or "|cffe8b860") .. text .. "|r" end
    local r, lap = ns.Routes.Following()
    if r then p = p .. "  |cff888888lap " .. math.floor(lap * 100) .. "%|r" end
    parts[#parts + 1] = p
  end
  local guide, run = ns.Guides.Running()
  if guide and run.waiting then parts[#parts + 1] = "|cffe8b860Guide:|r travel to " .. (guide.zone or "its zone") end
  if guide and ns.GuideSteps then
    local _, srun, i, p = ns.GuideSteps.Current()
    if i then
      local text = p.text
      if #text > 48 then text = text:sub(1, 46) .. "..." end
      local prog = ns.GuideSteps.Progress(srun, i, p)
      parts[#parts + 1] = "|cffe8b860Step " .. i .. "/" .. #guide.steps .. ":|r " .. text .. (prog and ("  |cff888888" .. prog .. "|r") or "")
    end
  end
  if ns.db.settings.hudXP ~= false and not isMaxLevel() and not (IsXPUserDisabled and IsXPUserDisabled()) then
    local ttl = S.TimeToLevel()
    parts[#parts + 1] = "|cff9d7cff" .. short(S.XPPerHour()) .. " XP/h|r" ..
      (ttl and ("  |cff888888" .. ns.FormatDuration(ttl) .. " to " .. (UnitLevel("player") + 1) .. "|r") or "")
  end
  hud.text:SetText(table.concat(parts, DOT) .. (S.paused and (" |cffff6060(" .. S.PauseText() .. ")|r") or ""))
  local function width(fs) return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 260 end
  local w = width(hud.text)
  -- Watched items: how many you have (of the target), and how many you
  -- looted in this farm session.
  local tracked = ns.Tracker.List()
  if #tracked > 0 then
    local looted = ns.Tracker.Looted()
    local bits = {}
    for _, e in ipairs(tracked) do
      local icon = select(10, ns.GetItemInfo(e.id)) or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id)) or 134400
      local n = ns.Tracker.Count(e.id)
      local done = e.target and n >= e.target
      local got = looted[e.id] or 0
      bits[#bits + 1] = "|T" .. icon .. ":14:14:0:0:64:64:5:59:5:59|t " .. (done and "|cff66dd66" or "") .. n .. (e.target and ("/" .. e.target) or "") ..
        (done and "|r" or "") .. (got > 0 and (" |cff888888+" .. got .. "|r") or "")
    end
    hud.track:SetText(table.concat(bits, "   "))
    hud.track:Show()
    w = math.max(w, width(hud.track))
    hud:SetHeight(42)
    hud.text:ClearAllPoints()
    hud.text:SetPoint("TOPLEFT", hud, "TOPLEFT", 30, -7)
    hud.icon:ClearAllPoints()
    hud.icon:SetPoint("TOPLEFT", 8, -5)
  else
    hud.track:Hide()
    hud:SetHeight(24)
    hud.text:ClearAllPoints()
    hud.text:SetPoint("LEFT", hud.icon, "RIGHT", 6, 0)
    hud.icon:ClearAllPoints()
    hud.icon:SetPoint("LEFT", 8, 0)
  end
  hud:SetWidth(math.max(math.ceil(w) + 38, 120)) -- 8 + icon 16 + 6 on the left, 8 on the right
end
ns:Listen("TRACKER", function() update() end)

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
