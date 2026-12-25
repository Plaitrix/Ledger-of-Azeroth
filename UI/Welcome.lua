-- First-install welcome page: what is where, shown once (again with /loa welcome).
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI

BINDING_HEADER_LEDGEROFAZEROTH = "Ledger of Azeroth"
BINDING_NAME_LEDGEROFAZEROTH_TOGGLE = "Open or close the ledger"
BINDING_NAME_LEDGEROFAZEROTH_PAUSE = "Pause or resume the session"
BINDING_NAME_LEDGEROFAZEROTH_FARM = "Start or stop a farm session"
BINDING_NAME_LEDGEROFAZEROTH_OPTIONS = "Open the options"
BINDING_NAME_LEDGEROFAZEROTH_PIN1 = "Open pinned tab 1"
BINDING_NAME_LEDGEROFAZEROTH_PIN2 = "Open pinned tab 2"
BINDING_NAME_LEDGEROFAZEROTH_PIN3 = "Open pinned tab 3"
BINDING_NAME_LEDGEROFAZEROTH_PIN4 = "Open pinned tab 4"
BINDING_NAME_LEDGEROFAZEROTH_PIN5 = "Open pinned tab 5"
BINDING_NAME_LEDGEROFAZEROTH_SEARCH = "Search everything"

local frame
local step = 1

local function ledger(tab) return function()
  if LedgerOfAzerothOptions then LedgerOfAzerothOptions:Hide() end
  ns.MainWindow.Show(tab)
end end
local function options(page) return function() ns.Options.Open(page) end end

-- The tour: each step opens the part it talks about.
local STEPS = {
  { "Welcome to Ledger of Azeroth", "This short tour walks through every tab and the options, and opens each one as it goes. It takes about two minutes.\n\nPress Next to start, or Close to skip it. You can run it again any time with /loa welcome." },
  { "HUD bar and minimap button", "The small bar on your screen shows gold per hour, session time, today's profit and XP per hour.\n\nLeft-click it to open the ledger, right-click to pause the session, drag to move it. The minimap button does the same: left-click for the ledger, right-click for options." },
  { "The cards and the character picker", "The five cards at the top always show gold per hour and your profit for today, this week, this month and lifetime.\n\nTop right you pick which character the window shows. Every tab follows that pick. Drag the bottom right corner to resize the window.", ledger("Session") },
  { "Session", "A session is your play time: time played, looted gold, item value, gold per hour and XP per hour.\n\nStart a new one or pause with the buttons at the bottom. Sessions of 5 minutes or longer are saved in the list below. Your daily, weekly and monthly profit keeps counting even while paused.", ledger("Session") },
  { "Loot", "Everything you looted this session, sorted by value, and a log of recent loot. Values come from TradeSkillMaster or Auctionator when you have them, otherwise vendor prices.", ledger("Loot") },
  { "Profit", "Your income and expenses by source (loot, vendor, auction sales, mail, repairs, flights, AH fees and more) for today, this week, this month and lifetime.\n\nGold you move between your own characters is a transfer and is not counted as profit or loss.", ledger("Profit") },
  { "Stats", "Lifetime and yearly totals, your best and worst days, and WoW's own statistics, imported a few seconds after login.", ledger("Stats") },
  { "Wealth", "Gold and item worth on every character, your account net worth, a 30-day chart, and the mail waiting on each character with a warning before it expires.\n\nClick a character to see its most valuable items. Bank contents update when you open the bank on that character.", ledger("Wealth") },
  { "Goals", "Set a gold target, for all your characters together or just this one, with a deadline and a note (such as Dual spec) if you like. You see how far along you are, how much gold you gain per day, and when you will get there at that pace.", ledger("Goals") },
  { "Items", "Search an item and see which character has it, in bags or bank. Item tooltips show the same counts.\n\nNeed something on this character? Add it to the wanted list, and your other characters offer to mail exactly that amount the next time they open a mailbox.\n\nThe Sell list button shows everything your characters hold, sorted into auction house or vendor, with what you get after the cut.", ledger("Items") },
  { "Sales", "What you sold on the auction house and to vendors: your highest sales and this month's sales per item. Auction sales are recorded when you collect the mail.\n\nYour auctions lists every auction you post and how it ended. Insights shows how much sells, how fast, and which auction length works best for you.", ledger("Sales") },
  { "Flips", "Buy low, sell high: items you buy on the auction house and sell there again are matched here, with the profit per flip after the auction house cut, and the gold still tied up in items you have not sold.", ledger("Flips") },
  { "Farms", "Press Start farm session at the bottom when you begin farming, and stop it when you are done. Only that time counts here, so questing and leveling never look like a farm.\n\nZones are ranked by gold per hour and the star marks your best farm. Zones need 10 minutes (changeable in options) before they rank, and capital cities are left out.\n\nClick a past farm session to make a guide from it. Routes you follow during a farm session get lap times and gold per hour here too.", ledger("Farms") },
  { "Guides (beta)", "Guides tell you where to farm: a zone, a route, which nodes to show and which items to watch. Press Start and all of that is set up and a farm session starts; stop it and what you made is saved under the guide, so the gold per hour you see is measured.\n\nStarter gathering guides cover every ore and herb zone with enough known spawns. Make your own from a farm session, and share guides and results with other players as a line of text.", ledger("Guides") },
  { "Runs", "Dungeon, raid and battleground runs: averages per instance, and a history. Click a run to see the loot per boss.", ledger("Runs") },
  { "Gathering", "Node spots you found and how often you gathered them, plus skinning results by zone and creature.\n\nOre, herbs, chests and fishing pools also show as pins on the world map and minimap.", ledger("Gathering") },
  { "Crafting", "Open a profession window once and your recipes show up here with a verdict: Craft, Sell raw, or Farm instead. It compares the crafted value with the value of the mats, after the auction house cut.\n\nUse the search box and the profession buttons to filter. \"All characters\" shows which of your characters has which profession and who knows each recipe.", ledger("Crafting") },
  { "Combat", "Your PvP matches with wins and losses, and PvP and PvE numbers (kills, dungeons, deaths and more) for today, this week and this month.", ledger("Combat") },
  { "Activity", "Everything else WoW counts for you (auctions, skills, quests, travel and more) for today, this week and this month.", ledger("Activity") },
  { "Options: General", "Turn the HUD bar, its XP part and the minimap button on or off, and start or pause a session.\n\nDrag the bottom right corner of this window to resize it.", options("general") },
  { "Options: Prices", "Choose where item prices come from: automatic, TradeSkillMaster, Auctionator or vendor only, and which TSM price to use.", options("prices") },
  { "Options: Map Pins", "Which node types show on the map and minimap, and how big and how see-through the pins are.\n\nOn the world map, the Ledger button in the bottom left opens Nodes & routes: click a node type to show only that one (say Gold Vein), draw a farming route or let the addon lay one through the nodes showing, and export it as text to share.", options("pins") },
  { "Options: Tracking", "What counts as a farm, and how crafting is judged: against your best farm, your own gold per hour target, or nothing.", options("tracking") },
  { "Options: Mail", "Pick which character gets each kind of material: ore to one, cloth to another, recipes to whoever has the profession.\n\nAt a mailbox the \"Send to alts\" panel shows what goes where. Click an item there to give it its own target or to never send it. Sending gold and sending automatically are here too, both off until you turn them on.", options("mail") },
  { "Options: Data", "Pick the character to look at, mark your bank alts, clear parts of your data, and open the debug report for bug reports.", options("data") },
  { "That's it", "Key bindings: Game Menu > Options > Keybindings > AddOns > Ledger of Azeroth.\n\nType /loa help for every command, /loa news for what changed in each version, and /loa welcome to see this tour again. Good farming!", ledger("Session") },
}

local function show()
  local s = STEPS[step]
  frame.title:SetText(s[1])
  frame.body:SetText(s[2])
  frame.count:SetText(step .. " / " .. #STEPS)
  frame.back:SetShown(step > 1)
  frame.next.text:SetText(step == #STEPS and "Finish" or "Next")
  frame:SetHeight(math.max(150, 96 + (frame.body:GetStringHeight() or 60)))
  if s[3] then
    local ok, err = pcall(s[3])
    if not ok and ns.LogError then ns.LogError(err, "tour") end
  end
  frame:Raise()
end

local function build()
  local W = UI.W
  frame = CreateFrame("Frame", "LedgerOfAzerothWelcome", UIParent, "BackdropTemplate")
  frame:SetSize(520, 170)
  frame:SetPoint("TOP", 0, -30)
  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  frame:SetToplevel(true)
  W.Box(frame, 0.98)
  frame:SetBackdropColor(0.055, 0.055, 0.065, 0.98)
  frame:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
  UI.MakeMovable(frame, "tourPos")
  UI.RestorePos(frame, "tourPos", { "TOP", "TOP", 0, -30 })

  local logo = frame:CreateTexture(nil, "ARTWORK")
  logo:SetSize(26, 26)
  logo:SetPoint("TOPLEFT", 14, -12)
  logo:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  frame.title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
  ns.Theme.Adopt(frame.title)
  frame.count = W.Text(frame, 11, 0.6, 0.6, 0.62, "RIGHT")
  frame.count:SetPoint("TOPRIGHT", -16, -18)
  frame.body = W.Text(frame, 12, 0.9, 0.9, 0.9)
  frame.body:SetPoint("TOPLEFT", 16, -48)
  frame.body:SetWidth(488)
  frame.body:SetWordWrap(true)
  frame.body:SetJustifyV("TOP")
  frame.body:SetSpacing(3)

  frame.next = W.Button(frame, 110, "Next", function()
    if step >= #STEPS then frame:Hide() return end
    step = step + 1
    show()
  end, true)
  frame.next:SetHeight(26)
  frame.next:SetPoint("BOTTOMRIGHT", -14, 12)
  frame.back = W.Button(frame, 90, "Back", function() step = math.max(1, step - 1) show() end)
  frame.back:SetHeight(26)
  frame.back:SetPoint("RIGHT", frame.next, "LEFT", -8, 0)
  local close = W.Button(frame, 90, "Close", function() frame:Hide() end)
  close:SetHeight(26)
  close:SetPoint("BOTTOMLEFT", 14, 12)
end

function ns.ShowWelcome()
  if not frame then build() ns.TourFrame = frame end
  step = 1
  frame:Show()
  show()
end

ns:Listen("READY", function()
  if ns.db.settings.welcomeShown then return end
  ns.After(4, function()
    ns.db.settings.welcomeShown = true
    ns.ShowWelcome()
  end)
end)
