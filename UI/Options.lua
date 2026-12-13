-- Options window: sidebar navigation, a page title, and two-column rows of
-- settings. Also listed under Game Menu > Options > AddOns with a button that
-- opens it. Open with /loa options, the window's gear, or right-click on the
-- minimap button.
local ADDON, ns = ...
local UI = ns.UI
local W = UI.W
local Opt = {}
ns.Options = Opt

local WIDTH, HEIGHT, SIDEBAR = 980, 640, 210
local win, pages, navButtons, title, subtitle
local current

local function S() return ns.db.settings end
local function afterPinChange() if ns.Pins then ns.Pins.Refresh() end end

---------------------------------------------------------------------------
-- Page layout helpers
---------------------------------------------------------------------------
local Page = {}
Page.__index = Page

local function newPage(parent, key, titleText, subText)
  local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", SIDEBAR + 24, -112)
  scroll:SetPoint("BOTTOMRIGHT", -34, 66)
  local c = CreateFrame("Frame", nil, scroll)
  c:SetSize(WIDTH - SIDEBAR - 24 - 34, 10)
  scroll:SetScrollChild(c)
  scroll:Hide()
  local p = setmetatable({ key = key, scroll = scroll, c = c, y = -4, widgets = {}, title = titleText, sub = subText, rowIndex = 0 }, Page)
  return p
end

function Page:Section(text)
  self.y = self.y - (self.y < -4 and 18 or 0)
  local fs = W.Text(self.c, 10, 0.62, 0.62, 0.66)
  fs:SetPoint("TOPLEFT", 2, self.y)
  fs:SetText(text:upper())
  self.y = self.y - 18
  self.rowIndex = 0
end

-- One row with up to two settings: { label, control, tip } each.
function Page:Row(left, right)
  local w = self.c:GetWidth()
  local row = CreateFrame("Frame", nil, self.c)
  row:SetPoint("TOPLEFT", 0, self.y)
  row:SetSize(w, 46)
  self.rowIndex = self.rowIndex + 1
  local bg = W.Flat(row, "BACKGROUND", 1, 1, 1, self.rowIndex % 2 == 1 and 0.035 or 0.02)
  bg:SetAllPoints()
  local div = W.Flat(row, "BORDER", 1, 1, 1, 0.07)
  div:SetWidth(1)
  div:SetPoint("TOP", 0, -6)
  div:SetPoint("BOTTOM", 0, 6)
  -- A row with only one setting uses the full width, so long labels and
  -- wide controls (sliders) never overlap.
  local half = right and (w / 2) or w
  for i, cell in ipairs({ left, right }) do
    if cell and cell[1] then
      local x0 = (i - 1) * half
      local label = W.Text(row, 13, 0.95, 0.95, 0.95)
      label:SetPoint("LEFT", row, "LEFT", x0 + 18, 0)
      label:SetText(cell[1])
      local ctl = cell[2]
      if ctl then
        ctl:SetParent(row)
        ctl:ClearAllPoints()
        ctl:SetPoint("RIGHT", row, "LEFT", x0 + half - 18, 0)
        -- Keep the label left of its control: wrap to two lines if needed.
        label:SetPoint("RIGHT", ctl, "LEFT", -12, 0)
        label:SetWordWrap(true)
        if label.SetMaxLines then label:SetMaxLines(2) end
        if ctl.Refresh then table.insert(self.widgets, ctl) end
      end
      if cell[3] then
        local hit = CreateFrame("Frame", nil, row)
        hit:SetPoint("TOPLEFT", label, "TOPLEFT", -4, 6)
        hit:SetPoint("BOTTOMRIGHT", label, "BOTTOMRIGHT", 4, -6)
        hit:SetScript("OnEnter", function(selfF)
          GameTooltip:SetOwner(selfF, "ANCHOR_TOPLEFT")
          GameTooltip:AddLine(cell[1], 1, 0.82, 0)
          GameTooltip:AddLine(cell[3], 1, 1, 1, true)
          GameTooltip:Show()
        end)
        hit:SetScript("OnLeave", GameTooltip_Hide)
      end
    end
  end
  if not right then div:Hide() end
  self.y = self.y - 48
  self.c:SetHeight(-self.y + 10)
end

function Page:Text(text)
  local fs = W.Text(self.c, 12, 0.82, 0.82, 0.85)
  fs:SetPoint("TOPLEFT", 2, self.y)
  fs:SetWidth(self.c:GetWidth() - 10)
  fs:SetWordWrap(true)
  fs:SetJustifyV("TOP")
  fs:SetSpacing(3)
  fs:SetText(text)
  self.y = self.y - fs:GetStringHeight() - 12
  self.c:SetHeight(-self.y + 10)
end

-- Command reference: the command in gold on the left, what it does on the right.
function Page:Commands(list)
  for i, item in ipairs(list) do
    local row = CreateFrame("Frame", nil, self.c)
    row:SetPoint("TOPLEFT", 0, self.y)
    row:SetSize(self.c:GetWidth(), 30)
    local bg = W.Flat(row, "BACKGROUND", 1, 1, 1, i % 2 == 1 and 0.035 or 0.02)
    bg:SetAllPoints()
    local cmd = W.Text(row, 12, W.ACCENT[1], W.ACCENT[2], W.ACCENT[3])
    cmd:SetPoint("LEFT", 18, 0)
    cmd:SetText(item[1])
    local desc = W.Text(row, 12, 0.85, 0.85, 0.88, "RIGHT")
    desc:SetPoint("RIGHT", -18, 0)
    desc:SetText(item[2])
    self.y = self.y - 32
  end
  self.c:SetHeight(-self.y + 10)
end

function Page:Refresh()
  for _, wdg in ipairs(self.widgets) do wdg.Refresh() end
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
local PRICE_OPTIONS = {
  { "auto", "Auto: TSM, then Auctionator" },
  { "tsm", "TSM only" },
  { "auctionator", "Auctionator only" },
  { "vendor", "Vendor price only" },
}

local function buildPages(parent)
  pages = {}
  local p

  -- General
  p = newPage(parent, "general", "General", "Window, HUD bar and minimap button.")
  p:Section("Display")
  p:Row({ "HUD bar", W.Toggle(p.c, function() return S().hud end, function(v) ns.SetHUDShown(v) end),
          "Gold per hour, session time and today's profit, always on screen." },
        { "Minimap button", W.Toggle(p.c, function() return S().minimapButton end,
          function(v) S().minimapButton = v ns.MinimapButton.Update() end) })
  p:Row({ "XP on the HUD bar", W.Toggle(p.c, function() return S().hudXP ~= false end, function(v) S().hudXP = v end),
          "XP per hour and time to the next level. Hidden at max level." })
  p:Section("Session")
  p:Row({ "Start a new session", W.Button(p.c, 150, "New session", function() ns.Session.Reset() ns.Print("New session started.") end),
          "Clears loot, gold per hour and XP for the session. Your daily, weekly and monthly totals are kept." },
        { "Pause or resume", W.Button(p.c, 150, "Pause / resume", function()
          ns.Print(ns.Session.TogglePause() and "Session paused." or "Session resumed.") end) })
  p:Row({ "Summary when a session ends", W.Toggle(p.c, function() return S().sessionSummary ~= false end, function(v) S().sessionSummary = v end),
          "Starting a new session shows what the last one earned. Sessions shorter than 5 minutes, or where nothing happened, are not saved." },
        { "Pause while AFK", W.Toggle(p.c, function() return S().pauseOnAFK ~= false end, function(v) S().pauseOnAFK = v end),
          "The session pauses when you go AFK and resumes when you are back, so AFK time does not lower your gold per hour." })
  p:Row({ "Pause in capital cities", W.Toggle(p.c, function() return S().pauseInCity ~= false end, function(v) S().pauseInCity = v ns.Session.CheckAuto() end),
          "The session pauses while you are in a capital city and resumes when you leave. Your day, week and month gold still count everything." },
        { "Pause on flight paths", W.Toggle(p.c, function() return S().pauseOnTaxi ~= false end, function(v) S().pauseOnTaxi = v ns.Session.CheckAuto() end),
          "The session pauses while you are on a flight path." })
  pages[#pages + 1] = p

  -- Prices
  p = newPage(parent, "prices", "Prices", "Where item values come from: TradeSkillMaster, Auctionator or the vendor.")
  p:Section("Auction prices")
  p:Row({ "Price source", W.Dropdown(p.c, 220, PRICE_OPTIONS, function() return S().priceSource end,
          function(v) S().priceSource = v if ns.MainWindow then ns.MainWindow.Refresh() end end),
          "Items are valued at the auction price when it is higher than the vendor price and the item can be traded." },
        { "TSM price string", W.EditBox(p.c, 180, function() return S().tsmPriceString end,
          function(v) S().tsmPriceString = v end),
          "Any TSM custom price, e.g. dbmarket, dbminbuyout or dbregionmarketavg. Press Enter to save." })
  p:Section("Sell hint on item tooltips")
  p:Row({ "Show \"sell at: auction house or vendor\"", W.Toggle(p.c, function() return S().sellHint ~= false end, function(v) S().sellHint = v end),
          "Compares the auction price after the auction house cut with the vendor price. \"Auction house\" means you are still ahead after losing the deposit once; \"small gain\" means one failed listing eats the difference." },
        { "Auction length for the deposit", W.Dropdown(p.c, 120, { { 2, "2 hours" }, { 8, "8 hours" }, { 24, "24 hours" } },
          function() return ns.SellHint.Hours() end, function(v) S().ahHours = v end),
          "The deposit is 5%, 20% or 60% of the vendor price for 2, 8 or 24 hours. You only get it back when the item sells." })
  p:Row({ "I sell at a neutral auction house", W.Toggle(p.c, function() return S().ahNeutral == true end, function(v) S().ahNeutral = v end),
          "Off: the faction auction house, with a 5% cut. On: a neutral auction house, which takes 15%. Used for the sell hint and for crafting profit." })
  p:Section("Item history on tooltips")
  p:Row({ "Looted, sold and your auctions", W.Toggle(p.c, function() return S().tipHistory ~= false end, function(v) S().tipHistory = v end),
          "How many you looted and sold, your average auction sale and when you last sold one, and how much of what you posted sold." },
        { "Price trend", W.Toggle(p.c, function() return S().tipTrend ~= false end, function(v) S().tipTrend = v end),
          "Today's price against the last 30 days of daily snapshots (TSM's 60-day price until there are 5 days). 20% or more above is marked as a good time to sell." })
  p:Section("Vendor deals")
  p:Row({ "Highlight vendor deals", W.Toggle(p.c, function() return S().vendorDeals ~= false end, function(v) S().vendorDeals = v end),
          "Merchant items that sell for more on the auction house, after the cut and the deposit, get a green glow and a line on their tooltip. Limited-stock recipes are the classic case." },
        { "Smallest profit per item", W.Slider(p.c, 0, 50, 1, function() return S().vendorDealMin or 1 end,
          function(v) S().vendorDealMin = v end, function(v) return v .. "g" end),
          "A deal must also make at least 20% on what you pay." })
  p:Row({ "Chat line at the merchant", W.Toggle(p.c, function() return S().vendorDealChat ~= false end, function(v) S().vendorDealChat = v end),
          "Lists the best deals in chat when you open a merchant that has any." })
  local found = {}
  if ns.Prices.HasTSM() then found[#found + 1] = "TradeSkillMaster" end
  if ns.Prices.HasAuctionator() then found[#found + 1] = "Auctionator" end
  p:Section("Detected")
  p:Text(#found > 0 and ("Price addons found: |cffe8b860" .. table.concat(found, ", ") .. "|r.")
    or "No price addon found. Items are valued at the vendor price.")
  pages[#pages + 1] = p

  -- Map pins
  p = newPage(parent, "pins", "Map Pins", "Ore, herb, chest and fishing pool pins on the world map and minimap.")
  p:Section("Where")
  p:Row({ "World map", W.Toggle(p.c, function() return S().pinsWorld end, function(v) S().pinsWorld = v afterPinChange() end) },
        { "Minimap", W.Toggle(p.c, function() return S().pinsMinimap end, function(v) S().pinsMinimap = v afterPinChange() end) })
  p:Section("What")
  p:Row({ "Only my gathering professions", W.Toggle(p.c, function() return S().pinsOnlyMyProfessions end,
          function(v) S().pinsOnlyMyProfessions = v afterPinChange() end),
          "Hide ore, herb or fishing pins when this character does not have that profession." },
        { "Known spawn points", W.Toggle(p.c, function() return S().seedNodes end,
          function(v) S().seedNodes = v afterPinChange() end),
          "About 40,000 known node spawns (Wowhead data), drawn fainter than the nodes you gathered yourself." })
  local function kind(k) return W.Toggle(p.c, function() return S().pinFilter[k] ~= false end,
    function(v) S().pinFilter[k] = v afterPinChange() end) end
  p:Row({ "Ore", kind("Mining") }, { "Herbs", kind("Herbalism") })
  p:Row({ "Fishing pools", kind("Fishing") }, { "Chests", kind("Container") })
  p:Section("Nodes & routes")
  p:Row({ "Button on the world map", W.Toggle(p.c, function() return S().mapButton ~= false end,
          function(v) S().mapButton = v if ns.RoutePanel then ns.RoutePanel.UpdateButton() end end),
          "The Ledger button in the bottom left of the map. It opens the panel where you pick which nodes to show and draw routes. /loa routes opens it too." },
        { "Routes on the minimap", W.Toggle(p.c, function() return S().routesMinimap ~= false end,
          function(v) S().routesMinimap = v if ns.RoutePanel then ns.RoutePanel.DrawMinimap() end end),
          "Shows your routes as a dotted trail on the minimap." })
  p:Section("Look")
  p:Row({ "Pin size", W.Slider(p.c, 4, 20, 1, function() return S().pinSizeWorld end,
          function(v) S().pinSizeWorld, S().pinSizeMinimap = v, v afterPinChange() end) },
        { "Pin opacity", W.Slider(p.c, 10, 100, 5, function() return math.floor(S().pinAlpha * 100 + 0.5) end,
          function(v) S().pinAlpha = v / 100 afterPinChange() end, function(v) return v .. "%" end) })
  p:Row({ "Hide minimap pins near you", W.Slider(p.c, 0, 150, 10, function() return S().pinHideYards or 0 end,
          function(v) S().pinHideYards = v if ns.Pins then ns.Pins.HideNear() end end, function(v) return v == 0 and "Off" or (v .. " yd") end),
          "Node pins on the minimap fade out when you are this close, so the dot from Find Minerals or Find Herbs is easy to see and tells you whether the node is really up. Routes stay visible. Off shows pins at any distance." })
  pages[#pages + 1] = p

  -- Tracking
  p = newPage(parent, "tracking", "Tracking", "Farms, crafting, runs and the gold ledger.")
  p:Section("Farms")
  p:Row({ "Shortest visit for best farm", W.Slider(p.c, 1, 60, 1, function() return S().minFarmMinutes end,
          function(v) S().minFarmMinutes = v end, function(v) return v .. "m" end),
          "A zone needs at least this much farm session time before it can be ranked as your best farm. Farms only count while a farm session is running (Start farm session in the ledger window, or /loa farm)." })
  p:Section("Crafting")
  p:Row({ "Crafting must beat", W.Dropdown(p.c, 220, {
            { "auto", "My best farm (or this session)" }, { "custom", "A gold per hour I set" }, { "none", "Nothing (gold only)" } },
          function() return S().craftBenchmark end, function(v) S().craftBenchmark = v end),
          "Crafting is only worth it if the extra gold per hour of crafting beats what you make farming." })
  p:Row({ "My target", W.Slider(p.c, 1, 500, 1, function() return S().craftCustomGPH end,
          function(v) S().craftCustomGPH = v end, function(v) return v .. "g/h" end),
          "Used when \"A gold per hour I set\" is chosen." })
  p:Row({ "Craft vs sell raw on item tooltips", W.Toggle(p.c, function() return S().craftTooltip end, function(v) S().craftTooltip = v end),
          "Adds the verdict and numbers to tooltips of items you can craft." },
        { "Show gold per hour of crafting", W.Toggle(p.c, function() return S().craftShowPerHour end,
          function(v) S().craftShowPerHour = v if ns.MainWindow then ns.MainWindow.Refresh() end end),
          "Adds a Per hour column to the Crafting tab. The verdict uses it either way." })
  p:Section("Alerts")
  p:Row({ "Big drop alert", W.Slider(p.c, 0, 500, 5, function() return S().dropAlert or 0 end,
          function(v) S().dropAlert = v end, function(v) return v == 0 and "off" or (v .. "g") end),
          "A drop worth at least this much (at your auction prices) pops up at the top of the screen. Off at 0. The Session tab always shows your best drop." })
  p:Row({ "Sound with alerts", W.Toggle(p.c, function() return S().alertSound ~= false end, function(v) S().alertSound = v end),
          "Big drops, gold goals, watched items reaching their target, and farm session targets." },
        { "Chat line for each lap", W.Toggle(p.c, function() return S().lapAlert ~= false end, function(v) S().lapAlert = v end),
          "When you finish a lap of a route during a farm session, the lap time is printed in chat." })
  p:Section("Guides (beta)")
  p:Text("Starting a guide shows its route and only its nodes, watches its items on the HUD bar and starts a farm session; stopping it puts everything back and saves your result under the guide. "
    .. "A result you send to an author holds your time, gold, items looted and level, plus a random number so a newer result replaces the older one. No names.")
  p:Section("Auctions")
  p:Row({ "Track your auctions", W.Toggle(p.c, function() return S().auctionTrack ~= false end, function(v) S().auctionTrack = v end),
          "Remembers every auction you post and how it ended: sold, expired or cancelled. Shown under Sales > Your auctions and Insights, and on item tooltips." })
  p:Section("Flips")
  p:Row({ "Track auction house flips", W.Toggle(p.c, function() return S().flipTrack ~= false end, function(v) S().flipTrack = v end),
          "Remembers what you buy on the auction house (read from the Auction won mail) and matches it with your later auction sales of the same item, to show the profit per flip on the Flips tab." })
  p:Section("Ledger")
  p:Text("Every gold change is sorted by source (loot, vendor, auction sales, AH deposits and purchases, mail, repairs, flights, quests, trades) and saved per character per day. Weeks start on Monday.")
  pages[#pages + 1] = p

  -- Data
  p = newPage(parent, "data", "Data", "Which character you look at, clearing data, and bug reports.")
  p:Section("Show data for")
  p:Row({ "Character", W.Dropdown(p.c, 260, ns.Data.Characters(), function() return ns.ViewKey() end,
          function(v) S().viewChar = (v ~= ns.charKey) and v or nil if ns.MainWindow then ns.MainWindow.Refresh() end end),
          "The ledger window shows this character's data on every tab. You can also pick it in the window's title bar." })
  -- Only when an entry from before 0.7 exists (two characters sharing a
  -- first name were saved as one). New installs never see this.
  local legacyKey
  for key, c in pairs(ns.db.chars) do if c.legacy then legacyKey = key end end
  if legacyKey then
    p:Row({ "Old shared data (from before 0.7)", W.Button(p.c, 220, "Move into this character", function()
              local key
              for k, c in pairs(ns.db.chars) do if c.legacy then key = k end end
              if not key then ns.Print("There is no old shared data left.") return end
              S().viewChar = key
              ns.Data.Reset("merge")
            end),
            "Before 0.7, characters with the same first name shared one entry. This moves its gold ledger, sales, runs and sessions into the character you are playing now. To throw it away instead, pick it under Character and use Delete character." })
  end
  p:Section("Alts")
  p:Row({ "Warn about expiring mail", W.Toggle(p.c, function() return S().mailWarn ~= false end, function(v) S().mailWarn = v end),
          "At login, one chat line for each of your other characters whose mail expires within 3 days. The Wealth tab lists all waiting mail." },
        { "Say which cooldowns are ready", W.Toggle(p.c, function() return S().cooldownChat ~= false end, function(v) S().cooldownChat = v end),
          "At login, one chat line with the transmutes and other profession cooldowns that are ready on any character. The Crafting tab lists them all." })
  p:Row({ "Alt item counts on tooltips", W.Toggle(p.c, function() return S().altTooltip ~= false end, function(v) S().altTooltip = v end),
          "Item tooltips list which of your characters have the item, in bags or bank." })
  p:Section("Bank alts")
  p:Text("Gold you mail or trade to and from your own characters is a transfer, not profit. Mark your bank alts here, including ones on another account or that never run this addon.")
  local function bankToggle(key)
    return W.Toggle(p.c, function() return ns.IsBankAlt(key) end, function(v)
      ns.SetBankAlt(key, v)
    end)
  end
  local mine = {}
  for key, c in pairs(ns.db.chars) do if not c.legacy then mine[#mine + 1] = key end end
  table.sort(mine)
  local function who(key) return ns.CharLabel(key) .. (key == ns.charKey and " |cff777777(you)|r" or "") end
  for i = 1, #mine, 2 do
    p:Row({ who(mine[i]), bankToggle(mine[i]) }, mine[i + 1] and { who(mine[i + 1]), bankToggle(mine[i + 1]) } or nil)
  end
  p:Row({ "Add a bank alt by name", W.EditBox(p.c, 220, function() return "" end, function(v)
          ns.SetBankAlt(v, true) ns.Print(v, "is now a bank alt.") end),
          (ns.isForever and "The character's name" or "Name or Name-Realm") .. ", then press Enter. Remove one with /loa bankalt remove <name>; list them with /loa bankalt." })
  local function reset(label, kind) return W.Button(p.c, 140, label, function() ns.Data.Reset(kind) end) end
  p:Section("Clear data")
  p:Row({ "Gold ledger (this character)", reset("Clear ledger", "ledger") }, { "Current session", W.Button(p.c, 140, "New session", function() ns.Session.Reset() ns.Print("New session started.") end) })
  p:Row({ "Farm zones", reset("Clear farms", "farms") }, { "Runs", reset("Clear runs", "runs") })
  p:Row({ "Sales", reset("Clear sales", "sales") }, { "PvP matches", reset("Clear PvP", "pvp") })
  p:Row({ "Recipes and craft times", reset("Clear crafting", "crafting") }, { "Your gathered nodes", reset("Clear nodes", "nodes") })
  p:Row({ "Skinning records", reset("Clear skinning", "skinning") }, { "All data of this character", reset("Delete character", "char") })
  p:Row({ "Flips and bought items", reset("Clear flips", "flips") }, { "Your posting history", reset("Clear auctions", "auctions") })
  p:Row({ "Price history (trends)", reset("Clear prices", "trends") })
  p:Section("Export")
  local exportKind = "ledger"
  p:Row({ "Export as CSV", W.Dropdown(p.c, 230, ns.Export.KINDS, function() return exportKind end, function(v) exportKind = v end),
          "Pick what to export, then press the button. A window opens with the text selected: copy it with Ctrl+C and paste it into a spreadsheet or a .csv file. Money is in gold with decimals." },
        { "", W.Button(p.c, 160, "Open export", function() ns.Export.Show(exportKind) end, true) })
  p:Section("Everything")
  p:Row({ "Reset all characters, settings and data", W.Button(p.c, 220, "Reset everything", function() ns.Data.Reset("all") end, true),
          "Starts Ledger of Azeroth from scratch and reloads the UI." })
  p:Section("Bug reports")
  p:Row({ "Debug report", W.Button(p.c, 220, "Open debug report", function() ns.Debug.Show() end),
          "Version, client, data sizes and recent errors, ready to copy into a bug report. Same as /loa debug." })
  pages[#pages + 1] = p

  -- About
  -- Mail
  p = newPage(parent, "mail", "Mail", "Send materials to the right character from the mailbox.")
  local Mailer = ns.Mailer
  Mailer.Settings()
  local recips, recipsGold = { { "", "Nobody (keep it)" } }, { { "", "Nobody" } }
  for _, r in ipairs(Mailer.Recipients(true)) do recips[#recips + 1] = r recipsGold[#recipsGold + 1] = r end
  p:Section("Mail panel")
  p:Row({ "Show \"Send to alts\" at the mailbox", W.Toggle(p.c, function() return S().mailPanel ~= false end, function(v) S().mailPanel = v end),
          "A panel beside the mailbox shows what goes to which character. Open the Send Mail tab, then press Send all." },
        { "Keep mats my recipes use", W.Toggle(p.c, function() return S().mailKeepOwn end, function(v) S().mailKeepOwn = v end),
          "Materials that this character's own recipes need stay in the bags, unless you gave that item its own target." })
  p:Row({ "Send automatically", W.Toggle(p.c, function() return S().mailAuto end, function(v) S().mailAuto = v end),
          "Off by default. When on, everything (and gold, if turned on) is sent once per mailbox visit as soon as you open the Send Mail tab." })
  p:Section("Gold")
  local function goldBox(field)
    return W.EditBox(p.c, 120, function() return tostring(S()[field] or 0) end, function(v)
      local n = tonumber((v or ""):match("%d+"))
      if n then S()[field] = n if ns.MailPanel then ns.MailPanel.Refresh() end end
    end)
  end
  p:Row({ "Send extra gold", W.Toggle(p.c, function() return S().goldSend end, function(v) S().goldSend = v if ns.MailPanel then ns.MailPanel.Refresh() end end),
          "Off by default. Gold above the amount you keep goes to the gold character with Send all." },
        { "Gold goes to", W.Dropdown(p.c, 200, recipsGold, function() return S().goldTo or "" end,
          function(v) S().goldTo = (v ~= "") and v or nil if ns.MailPanel then ns.MailPanel.Refresh() end end) })
  p:Row({ "Keep on each character (gold)", goldBox("goldKeep"), "Each character keeps this much. Type a number and press Enter." },
        { "Stop when they have (gold)", goldBox("goldCap"),
          "No gold is sent once the gold character has this much (0 = no limit). Their gold is what they had when you last logged in on them, plus what was sent since." })
  p:Section("Who gets what")
  p:Text("Pick a character for each kind of material. Characters show up after you log in on them once. Mail only goes to characters on the same faction.")
  -- Recipes can also go to whoever has the profession they are for.
  local recipsRecipe = { recips[1], { "@prof", "The character with that profession" } }
  for i = 2, #recips do recipsRecipe[#recipsRecipe + 1] = recips[i] end
  for _, k in ipairs(Mailer.KINDS) do
    p:Row({ k.label, W.Dropdown(p.c, 260, k.key == "recipes" and recipsRecipe or recips, function() return S().mailRules[k.key] or "" end,
      function(v) S().mailRules[k.key] = (v ~= "") and v or nil if ns.MailPanel then ns.MailPanel.Refresh() end end) })
  end
  p:Section("Never send from this character")
  p:Text("Items on this list stay on the character you are playing, whatever the rules say. Each character has its own list. You can also click an item in the Send to alts panel.")
  local neverList = CreateFrame("Frame", nil, p.c)
  neverList:SetSize(360, 30)
  local nfs = W.Text(neverList, 11, 0.85, 0.85, 0.88, "RIGHT")
  nfs:SetAllPoints()
  nfs:SetWordWrap(true)
  if nfs.SetMaxLines then nfs:SetMaxLines(2) end
  neverList.Refresh = function()
    local t = {}
    for id in pairs(S().mailNever[ns.charKey] or {}) do
      local name = ns.GetItemInfo(id)
      t[#t + 1] = name or ("item " .. id)
    end
    table.sort(t)
    nfs:SetText(#t > 0 and table.concat(t, ", ") or "|cff777777empty|r")
  end
  p:Row({ "Add an item (ID, link or name)", W.EditBox(p.c, 220, function() return "" end, function(v)
            local id = Mailer.ItemFromText(v)
            if not id then ns.Print("Item not found. Use its ID or a name the addon has seen.") return end
            Mailer.SetNever(id, true)
            ns.Print((ns.GetItemInfo(id) or ("item " .. id)) .. " is never sent from this character.")
            neverList.Refresh()
          end), "Type it and press Enter." })
  p:Row({ "On the list", neverList })
  p:Row({ "Empty this character's list", W.Button(p.c, 220, "Clear the list", function()
            S().mailNever[ns.charKey] = nil neverList.Refresh() if ns.MailPanel then ns.MailPanel.Refresh() end end) })
  p:Section("Single items")
  p:Row({ "Items with their own target", W.Button(p.c, 220, "Clear item rules", function()
            wipe(S().mailItems) ns.Print("Item rules cleared.") if ns.MailPanel then ns.MailPanel.Refresh() end end),
          "Click an item in the Send to alts panel to send that one item somewhere else, or never send it. /loa mail opens the panel anywhere." })
  pages[#pages + 1] = p

  p = newPage(parent, "about", "About", "Ledger of Azeroth, by Juns.")
  p:Section("Version")
  p:Text("Version " .. ns.VERSION
    .. ". Everything in the addon is subject to change based on testing and feedback. English first; other languages will come later, on request.")
  p:Section("New in 1.4.0")
  p:Text("|cffe8b860Sell list|r: everything in your characters' bags and banks, sorted into auction house or vendor, with what you get after the cut. Soulbound copies go to the vendor part. Items tab > Sell list, or /loa sell.\n"
    .. "|cffe8b860Your auctions|r: every auction you post and how it ended, with the time left on the ones that are up. An auction counts as sold as soon as the game tells you, with its gold marked as waiting in the mail. |cffe8b860Insights|r: how many items you posted and sold, how fast, the deposits you lose, and which auction length works best, per item. Both on the Sales tab.\n"
    .. "|cffe8b860Item history|r on tooltips: looted and sold counts, your average sale and your auctions. |cffe8b860Price trends|r: today's price against the last 30 days, with a hint when it is a good time to sell.\n"
    .. "|cffe8b860Vendor deals|r: merchant items that sell for more on the auction house glow green, with a line in chat (Prices page).\n"
    .. "Clear your posting history or the price history on the Data page.")
  p:Section("New in 1.3.1")
  p:Text("|cffe8b860Goal notes|r: write a note on a gold goal, such as Dual spec, in the Goals tab or with /loa goal 50 Dual spec. Click the note under a goal to change it.\n"
    .. "|cffe8b860Gold goals|r: reaching a goal now pops up at the top of the screen with a sound, like the big drop alert, as well as the line in chat. Turn the sound off under Tracking > Alerts.")
  p:Section("New in 1.3.0")
  p:Text("|cffe8b860Guides (beta)|r: a new Guides tab. Start a guide and its route, node filter and watched items are set up and a farm session starts; stop it and your result is saved under the guide, so every guide shows measured gold per hour at today's prices.\n"
    .. "|cffe8b860Starter gathering guides|r for every ore and herb zone with enough known spawn points. Make your own from a farm session (Farms tab), and share guides and results with other players as a line of text.\n"
    .. "|cffe8b860Watch items|r on the HUD bar, with an optional target: Alt-click an item in the ledger window, or /loa track.\n"
    .. "|cffe8b860Big drop alert|r and your best drop of the session. |cffe8b860Farm targets|r: set gold or time for a farm session and get an alert when you reach it.\n"
    .. "|cffe8b860Value per gather|r for every node type (Gathering tab and pin tooltips), and |cffe8b860route stats|r: laps, lap times and gold per hour on each route you follow.")
  p:Section("New in 1.2.0")
  p:Text("|cffe8b860Gold goals|r: set a gold target for all characters or one, with an optional deadline. The Goals tab shows progress, your pace and when you will get there.\n"
    .. "|cffe8b860Flips|r: items bought on the auction house and sold there again are matched, with the profit per flip and the gold tied up in unsold buys.\n"
    .. "|cffe8b860CSV export|r: copy your ledger, sales, flips, sessions, farms, runs or net worth into a spreadsheet, from Data > Export or /loa export.")
  p:Section("New in 1.1.0")
  p:Text("|cffe8b860New look|r: the ledger window now has the same design as this options window, with the tabs in a sidebar.\n"
    .. "|cffe8b860Farm sessions|r: farms only count while a farm session is running. Start and stop it at the bottom of the ledger window, with /loa farm, a key binding, or Shift-click on the gold-per-hour bar.\n"
    .. "|cffe8b860Minimap|r: node pins fade out when you are close, so the Find Minerals or Find Herbs dot is easy to see. Set the distance under Map Pins.\n"
    .. "|cffe8b860Fix|r: trainer costs are no longer filed under Mail.")
  p:Section("Credits")
  p:Text("|cffe8b860GatherLite|r by Wuild (MIT): gathering node list and cast tracking approach, and the pre-collected node spawn data.\n"
    .. "|cffe8b860AltGlance|r by bizzal70 (MIT): the basis for the mailbox material sorting and the profession cooldown list.\n"
    .. "|cffe8b860Wowhead|r (wowhead.com): source of the known node spawn coordinates.\n"
    .. "|cffe8b860HereBeDragons|r by Nevcairiel (BSD): map positions and pins.\n"
    .. "|cffe8b860LibStub|r and |cffe8b860CallbackHandler|r (Ace3 team).")
  p:Section("Commands")
  p:Commands({
    { "/loa", "Open or close the ledger window" },
    { "/loa options", "Open this options window" },
    { "/loa loot | profit | stats | sales | farms | guides | runs | gathering | crafting | combat | wealth", "Open the ledger on that tab" },
    { "/loa stats import", "Re-read your character statistics from WoW" },
    { "/loa craftgph <gold>", "Gold per hour crafting must beat" },
    { "/loa pause", "Pause or resume the session" },
    { "/loa reset", "Start a new session" },
    { "/loa farm", "Start or stop a farm session" },
    { "/loa goals | flips", "Open the gold goals or the flips tab" },
    { "/loa goal <gold> [days] [me] [note]", "Add a gold goal; me = this character only. Example: /loa goal 50 Dual spec" },
    { "/loa export <what>", "Copyable CSV: ledger, sales, auctions, flips, sessions, farms, zones, runs, wealth" },
    { "/loa sell", "The sell list: what to sell where, on all characters" },
    { "/loa auctions | insights", "Your auctions and posting history, or what sells and how fast" },
    { "/loa hud", "Show or hide the HUD bar" },
    { "/loa minimap", "Show or hide the minimap button" },
    { "/loa pins ...", "Map pin settings (see /loa help)" },
    { "/loa char <name> | me", "Show another character's data, or yours again" },
    { "/loa debug", "Open a copyable debug report for bug reports" },
    { "/loa bankalt add | remove <name>", "Mark a bank alt, also one on another account" },
    { "/loa welcome", "Start the guided tour again" },
    { "/loa mail", "Show the Send to alts panel" },
    { "/loa routes", "Open the map with the Nodes & routes panel" },
    { "/loa guides", "Open the Guides tab (beta)" },
    { "/loa guide stop | import", "Stop the running guide, or paste a guide or result" },
    { "/loa track <item> [how many]", "Watch an item on the HUD bar" },
    { "/loa untrack <item> | all", "Stop watching an item, or all of them" },
    { "/loa target <200g | 45m | off>", "Target for the running farm session" },
    { "/loa help", "List every command in chat" },
  })
  pages[#pages + 1] = p
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local NAV = {
  { "general", "General", "Interface\\Icons\\INV_Misc_Gear_01" },
  { "prices", "Prices", "Interface\\Icons\\INV_Misc_Coin_02" },
  { "pins", "Map Pins", "Interface\\Icons\\INV_Misc_Map_01" },
  { "tracking", "Tracking", "Interface\\Icons\\INV_Misc_PocketWatch_01" },
  { "data", "Data", "Interface\\Icons\\INV_Misc_Note_01" },
  { "mail", "Mail", "Interface\\Icons\\INV_Letter_15" },
  { "about", "About", "Interface\\Icons\\INV_Misc_Book_09" },
}

local function selectPage(key)
  current = key
  for _, p in ipairs(pages) do
    local on = p.key == key
    p.scroll:SetShown(on)
    local bar = p.scroll.ScrollBar
    if on and type(bar) == "table" then
      bar:SetShown(p.c:GetHeight() > p.scroll:GetHeight())
    end
    if on then
      title:SetText(p.title)
      subtitle:SetText(p.sub)
      p:Refresh()
    end
  end
  for _, b in ipairs(navButtons) do
    local on = b.key == key
    b.sel:SetShown(on)
    b.bar:SetShown(on)
    b.text:SetTextColor(on and 1 or 0.82, on and 1 or 0.82, on and 1 or 0.84)
  end
end

local function build()
  win = CreateFrame("Frame", "LedgerOfAzerothOptions", UIParent, "BackdropTemplate")
  win:SetSize(WIDTH, HEIGHT)
  win:SetFrameStrata("DIALOG")
  win:SetToplevel(true)
  win:SetScale(S().optionsScale or 1)
  W.Box(win, 0.97)
  win:SetBackdropColor(0.055, 0.055, 0.065, 0.97)
  win:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.35)
  UI.MakeMovable(win, "optPos")
  UI.RestorePos(win, "optPos", { "CENTER", "CENTER", 0, 0 })
  tinsert(UISpecialFrames, "LedgerOfAzerothOptions")
  win:Hide()

  -- Sidebar
  local side = W.Flat(win, "BACKGROUND", 0.03, 0.03, 0.04, 0.85)
  side:SetPoint("TOPLEFT", 1, -1)
  side:SetPoint("BOTTOMLEFT", 1, 1)
  side:SetWidth(SIDEBAR)
  local sideLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  sideLine:SetWidth(1)
  sideLine:SetPoint("TOPLEFT", SIDEBAR, -1)
  sideLine:SetPoint("BOTTOMLEFT", SIDEBAR, 1)

  local logo = win:CreateTexture(nil, "ARTWORK")
  logo:SetSize(44, 44)
  logo:SetPoint("TOPLEFT", 18, -18)
  logo:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  local l1 = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  l1:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -3)
  l1:SetText("Ledger of")
  local l2 = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  l2:SetPoint("TOPLEFT", l1, "BOTTOMLEFT", 0, -2)
  l2:SetText("Azeroth")
  local sideTop = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  sideTop:SetHeight(1)
  sideTop:SetPoint("TOPLEFT", 1, -80)
  sideTop:SetWidth(SIDEBAR - 1)

  navButtons = {}
  for i, n in ipairs(NAV) do
    local b = CreateFrame("Button", nil, win)
    b.key = n[1]
    b:SetSize(SIDEBAR - 1, 38)
    b:SetPoint("TOPLEFT", 1, -92 - (i - 1) * 40)
    b.sel = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.06) b.sel:SetAllPoints()
    b.hl = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.03) b.hl:SetAllPoints() b.hl:Hide()
    b.bar = W.Flat(b, "ARTWORK", W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 1)
    b.bar:SetWidth(3) b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT")
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetSize(20, 20)
    ic:SetPoint("LEFT", 22, 0)
    ic:SetTexture(n[3])
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ic:SetDesaturated(true)
    ic:SetAlpha(0.85)
    b.text = W.Text(b, 13)
    b.text:SetPoint("LEFT", ic, "RIGHT", 14, 0)
    b.text:SetText(n[2])
    b:SetScript("OnEnter", function(self) self.hl:Show() end)
    b:SetScript("OnLeave", function(self) self.hl:Hide() end)
    b:SetScript("OnClick", function(self) selectPage(self.key) end)
    navButtons[i] = b
  end

  local version = ns.VERSION
  local ver = W.Text(win, 10, 0.5, 0.5, 0.55)
  ver:SetPoint("BOTTOMLEFT", 18, 14)
  ver:SetText("v" .. (version or "?"))

  -- Header
  title = W.Text(win, 26, 1, 1, 1)
  W.Font(title, 26, "")
  title:SetPoint("TOPLEFT", SIDEBAR + 28, -30)
  subtitle = W.Text(win, 12, 0.7, 0.7, 0.74)
  subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 2, -8)
  local headLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  headLine:SetHeight(1)
  headLine:SetPoint("TOPLEFT", SIDEBAR + 1, -96)
  headLine:SetPoint("TOPRIGHT", -1, -96)

  local close = W.Button(win, 30, "X", function() win:Hide() end)
  close:SetHeight(30)
  close:SetPoint("TOPRIGHT", -14, -14)

  -- Footer
  local footLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  footLine:SetHeight(1)
  footLine:SetPoint("BOTTOMLEFT", SIDEBAR + 1, 56)
  footLine:SetPoint("BOTTOMRIGHT", -1, 56)
  local reload = W.Button(win, 160, "Reload UI", function() ReloadUI() end)
  reload:SetPoint("BOTTOMLEFT", SIDEBAR + 24, 14)
  local done = W.Button(win, 160, "Close", function() win:Hide() end, true)
  done:SetPoint("BOTTOMRIGHT", -24, 14)

  -- Drag the corner to resize (the whole window scales, 60% to 150%).
  -- Right-click the corner for the default size.
  local grip = CreateFrame("Button", nil, win)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  local function applyScale(scale, left, top)
    local parentScale = UIParent:GetEffectiveScale()
    win:SetScale(scale)
    win:ClearAllPoints()
    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / (parentScale * scale), top / (parentScale * scale))
  end
  local function savePos()
    local point, _, rel, x, y = win:GetPoint()
    ns.db.optPos = { point, rel, x, y }
  end
  grip:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" then return end
    -- The top-left corner stays where it is, in screen pixels.
    local eff = win:GetEffectiveScale()
    local left, top = win:GetLeft() * eff, win:GetTop() * eff
    local parentScale = UIParent:GetEffectiveScale()
    self:SetScript("OnUpdate", function()
      local cx, cy = GetCursorPosition()
      local byWidth = (cx - left) / (WIDTH * parentScale)
      local byHeight = (top - cy) / (HEIGHT * parentScale)
      local scale = math.max(0.6, math.min(1.5, math.max(byWidth, byHeight)))
      S().optionsScale = scale
      applyScale(scale, left, top)
    end)
  end)
  grip:SetScript("OnMouseUp", function(self)
    self:SetScript("OnUpdate", nil)
    savePos()
  end)
  grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:AddLine("Drag to resize", 1, 0.82, 0)
    GameTooltip:AddLine("Right-click for the default size", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", GameTooltip_Hide)
  grip:RegisterForClicks("RightButtonUp")
  grip:SetScript("OnClick", function()
    local eff = win:GetEffectiveScale()
    local left, top = win:GetLeft() * eff, win:GetTop() * eff
    S().optionsScale = 1
    applyScale(1, left, top)
    savePos()
  end)

  buildPages(win)
  win:SetScript("OnShow", function() selectPage(current or "general") end)
end

function Opt.Open(page)
  if not win then build() end
  win:Show()
  if page then selectPage(page) end
end

function Opt.Toggle()
  if not win then build() end
  win:SetShown(not win:IsShown())
end

-- Entry in Game Menu > Options > AddOns that opens the window.
ns:Listen("READY", function()
  if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  local stub = CreateFrame("Frame")
  stub.name = "Ledger of Azeroth"
  local t = stub:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  t:SetPoint("TOPLEFT", 16, -16)
  t:SetText("Ledger of Azeroth")
  local b = W.Button(stub, 220, "Open Ledger of Azeroth options", function()
    if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
    Opt.Open()
  end, true)
  b:SetPoint("TOPLEFT", 16, -50)
  local category = Settings.RegisterCanvasLayoutCategory(stub, stub.name)
  Settings.RegisterAddOnCategory(category)
end)
