-- Session summary: shown when you start a new session and the last one was
-- saved (5 minutes or longer with something in it).
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local frame

local function build()
  local W = UI.W
  frame = CreateFrame("Frame", "LedgerOfAzerothSummary", UIParent, "BackdropTemplate")
  frame:SetSize(380, 300)
  frame:SetFrameStrata("DIALOG")
  W.Box(frame, 0.97)
  frame:SetBackdropColor(0.055, 0.055, 0.065, 0.97)
  frame:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.6)
  UI.MakeMovable(frame, "summaryPos")
  UI.RestorePos(frame, "summaryPos", { "CENTER", "CENTER", 0, 120 })
  tinsert(UISpecialFrames, "LedgerOfAzerothSummary")
  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(22, 22)
  icon:SetPoint("TOPLEFT", 14, -12)
  icon:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  frame.title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
  ns.Theme.Adopt(frame.title)
  frame.title:SetText("Session summary")
  frame.sub = W.Text(frame, 11, 0.65, 0.65, 0.68)
  frame.sub:SetPoint("TOPLEFT", 16, -42)
  frame.big = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  frame.big:SetPoint("TOPLEFT", 16, -62)
  ns.Theme.Adopt(frame.big)
  frame.lines = {}
  for i = 1, 12 do
    local l = W.Text(frame, 12, 0.9, 0.9, 0.9)
    local r = W.Text(frame, 12, 0.9, 0.9, 0.9, "RIGHT")
    l:SetPoint("TOPLEFT", 16, -96 - (i - 1) * 18)
    r:SetPoint("TOPRIGHT", -16, -96 - (i - 1) * 18)
    l:SetPoint("RIGHT", r, "LEFT", -8, 0)
    frame.lines[i] = { l, r }
  end
  local close = W.Button(frame, 110, "Close", function() frame:Hide() end, true)
  close:SetHeight(26)
  close:SetPoint("BOTTOMRIGHT", -14, 12)
  local hist = W.Button(frame, 130, "Past sessions", function() frame:Hide() ns.MainWindow.Show("Session") end)
  hist:SetHeight(26)
  hist:SetPoint("RIGHT", close, "LEFT", -8, 0)
end

function ns.ShowSessionSummary(rec)
  if not rec then return end
  if not frame then build() end
  frame.sub:SetText(date("%H:%M", rec.t) .. "  |  " .. ns.FormatDuration(rec.duration) .. (rec.zone and ("  |  " .. rec.zone) or ""))
  frame.big:SetText(ns.FormatMoney(rec.gph, true) .. "|cffaaaaaa per hour|r")
  local rows = {
    { "Looted gold", ns.FormatMoney(rec.coin) },
    { "Looted item value", ns.FormatMoney(rec.value) },
    { "|cffffd700Total|r", ns.FormatMoney(rec.coin + rec.value) },
    { "Gold change, all sources", UI.SignedMoney(rec.net or 0) },
  }
  if (rec.xp or 0) > 0 then
    rows[#rows + 1] = { "XP gained" .. ((rec.levels or 0) > 0 and (" (+" .. rec.levels .. " levels)") or ""),
      BreakUpLargeNumbers(rec.xp) .. "  |cffaaaaaa" .. BreakUpLargeNumbers(math.floor(ns.PerHour(rec.xp, rec.duration))) .. "/h|r" }
  end
  if rec.crafts then rows[#rows + 1] = { "Crafts", tostring(rec.crafts) } end
  if rec.top and #rec.top > 0 then
    rows[#rows + 1] = { "|cffaaaaaaBest loot|r", "" }
    for _, it in ipairs(rec.top) do
      rows[#rows + 1] = { "   " .. (it.link or "?") .. " |cffaaaaaax" .. it.qty .. "|r", it.v and ns.FormatMoney(it.v) or "" }
    end
  end
  for i, pair in ipairs(frame.lines) do
    local d = rows[i]
    pair[1]:SetText(d and d[1] or "")
    pair[2]:SetText(d and d[2] or "")
  end
  frame:SetHeight(96 + math.min(#rows, 12) * 18 + 52)
  frame:Show()
end
