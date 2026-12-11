-- First-install welcome page: what is where, shown once (again with /loa welcome).
local _, ns = ...
local UI = ns.UI

BINDING_HEADER_LEDGEROFAZEROTH = "Ledger of Azeroth"
BINDING_NAME_LEDGEROFAZEROTH_TOGGLE = "Open or close the ledger"
BINDING_NAME_LEDGEROFAZEROTH_PAUSE = "Pause or resume the session"
BINDING_NAME_LEDGEROFAZEROTH_OPTIONS = "Open the options"

local frame
local LINES = {
  { "HUD bar", "Gold per hour, session time, today's profit and XP per hour. Left-click opens the ledger, right-click pauses the session, drag to move." },
  { "Minimap button", "Left-click: the ledger. Right-click: options." },
  { "The ledger", "Every gold change is sorted by source (loot, vendor, AH, mail, repairs, flights...) for today, this week, this month and lifetime. It always counts, even with the session paused." },
  { "Sessions", "For farming: loot, gold per hour and XP. Pause or start a new one any time; past sessions are kept." },
  { "Tabs", "Loot, Profit, Stats, Wealth, Sales, Farms, Runs, Gathering, Crafting (craft or sell raw?) and Combat (PvP and PvE)." },
  { "Map pins", "Ore, herbs, chests and fishing pools on the world map and minimap, filtered to your professions." },
  { "Prices", "Uses TradeSkillMaster or Auctionator when installed, otherwise vendor prices." },
  { "Key bindings", "Game Menu > Options > Keybindings > AddOns > Ledger of Azeroth." },
}

local function build()
  local W = UI.W
  frame = CreateFrame("Frame", "LedgerOfAzerothWelcome", UIParent, "BackdropTemplate")
  frame:SetSize(560, 470)
  frame:SetPoint("CENTER", 0, 30)
  frame:SetFrameStrata("DIALOG")
  W.Box(frame, 0.97)
  frame:SetBackdropColor(0.055, 0.055, 0.065, 0.97)
  frame:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.5)
  UI.MakeMovable(frame, "welcomePos")
  tinsert(UISpecialFrames, "LedgerOfAzerothWelcome")

  local logo = frame:CreateTexture(nil, "ARTWORK")
  logo:SetSize(52, 52)
  logo:SetPoint("TOPLEFT", 20, -18)
  logo:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -4)
  title:SetText("Ledger of Azeroth")
  local sub = W.Text(frame, 12, 0.7, 0.7, 0.72)
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
  sub:SetText("Welcome! Here is where everything is.")

  local y = -90
  for _, l in ipairs(LINES) do
    local h = W.Text(frame, 12, W.ACCENT[1], W.ACCENT[2], W.ACCENT[3])
    h:SetPoint("TOPLEFT", 24, y)
    h:SetWidth(120)
    h:SetText(l[1])
    local t = W.Text(frame, 11, 0.88, 0.88, 0.88)
    t:SetPoint("TOPLEFT", 150, y)
    t:SetWidth(385)
    t:SetWordWrap(true)
    t:SetText(l[2])
    y = y - math.max((t:GetStringHeight() or 14), 14) - 12
  end

  local close = W.Button(frame, 150, "Got it", function() frame:Hide() end, true)
  close:SetPoint("BOTTOMRIGHT", -20, 18)
  local opts = W.Button(frame, 150, "Open options", function() frame:Hide() ns.Options.Open() end)
  opts:SetPoint("RIGHT", close, "LEFT", -10, 0)
  local ledger = W.Button(frame, 150, "Open the ledger", function() frame:Hide() ns.MainWindow.Show() end)
  ledger:SetPoint("RIGHT", opts, "LEFT", -10, 0)
end

function ns.ShowWelcome()
  if not frame then build() end
  frame:Show()
end

ns:Listen("READY", function()
  if ns.db.settings.welcomeShown then return end
  C_Timer.After(4, function()
    ns.db.settings.welcomeShown = true
    ns.ShowWelcome()
  end)
end)
