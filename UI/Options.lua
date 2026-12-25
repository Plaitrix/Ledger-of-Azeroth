-- Options window: sidebar navigation, a page title, and two-column rows of
-- settings. Also listed under Game Menu > Options > AddOns with a button that
-- opens it. Open with /loa options, the window's gear, or right-click on the
-- minimap button.
local ADDON, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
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
  c:SetSize((parent:GetWidth() or WIDTH) - SIDEBAR - 24 - 34, 10)
  scroll:SetScrollChild(c)
  scroll:Hide()
  local p = setmetatable({ key = key, scroll = scroll, c = c, y = -4, widgets = {}, title = titleText, sub = subText, rowIndex = 0 }, Page)
  return p
end

-- Each section is a card: its caption on top, its rows inside. A plain
-- section (Section(text, true)) is only a caption, for blocks that are
-- cards themselves.
function Page:EndCard()
  local card = self.card
  if not card then return end
  local h = self.cy + 6
  card:SetHeight(h)
  self.y = self.cardTop - h - 12
  self.card = nil
  self.c:SetHeight(-self.y + 10)
end

function Page:Section(text, plain)
  self:EndCard()
  local C = UI.C
  if plain then
    local fs = C.Label(self.c)
    fs:SetPoint("TOPLEFT", 2, self.y)
    fs:SetText(C.Caption(text))
    self.y = self.y - 20
    return
  end
  local card = C.Card(self.c)
  card:SetPoint("TOPLEFT", self.c, "TOPLEFT", 0, self.y)
  card:SetWidth(self.c:GetWidth())
  local cap = C.Label(card)
  cap:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -13)
  cap:SetText(C.Caption(text))
  local line = C.Line(card)
  line:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -34)
  line:SetPoint("TOPRIGHT", card, "TOPRIGHT", -1, -34)
  self.card, self.cardTop, self.cy = card, self.y, 42
  self.rowIndex = 0
end

-- Where the next piece goes: inside the open card, or on the page.
function Page:Spot(h, inset)
  if self.card then
    local x, y = inset or 10, self.cy
    self.cy = self.cy + h + 2
    self.c:SetHeight(-(self.cardTop - self.cy) + 16)
    return self.card, x, y, self.card:GetWidth() - 2 * (inset or 10)
  end
  local y = -self.y
  self.y = self.y - h - 2
  self.c:SetHeight(-self.y + 10)
  return self.c, 0, y, self.c:GetWidth()
end

-- One row with up to two settings: { label, control, tip } each.
-- Every setting's name and help, for Search everything.
Opt.index = {}
function Page:Row(left, right)
  local entries = {}
  for _, cell in ipairs({ left or false, right or false }) do
    if cell and cell[1] then
      local e = { page = self.key, pageTitle = self.title, label = cell[1], tip = cell[3] }
      Opt.index[#Opt.index + 1] = e
      entries[#entries + 1] = e
    end
  end
  local parent, x, y, w = self:Spot(44)
  local row = CreateFrame("Frame", nil, parent)
  for _, e in ipairs(entries) do e.row, e.y, e.scroll = row, y, self.scroll end
  row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  row:SetSize(w, 44)
  self.rowIndex = self.rowIndex + 1
  local bg = W.Flat(row, "BACKGROUND", 1, 1, 1, 0.025)
  bg:SetAllPoints()
  local div = W.Flat(row, "BORDER", 1, 1, 1, 0.07)
  div:SetWidth(1)
  div:SetPoint("TOP", 0, -8)
  div:SetPoint("BOTTOM", 0, 8)
  -- A row with only one setting uses the full width, so long labels and
  -- wide controls (sliders) never overlap.
  local half = right and (w / 2) or w
  for i, cell in ipairs({ left, right }) do
    if cell and cell[1] then
      local x0 = (i - 1) * half
      local label = W.Text(row, 13, 0.95, 0.95, 0.95)
      label:SetPoint("LEFT", row, "LEFT", x0 + 14, 0)
      label:SetText(cell[1])
      local ctl = cell[2]
      if ctl then
        ctl:SetParent(row)
        ctl:ClearAllPoints()
        ctl:SetPoint("RIGHT", row, "LEFT", x0 + half - 12, 0)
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
end

function Page:Text(text)
  local holder = self.card or self.c
  local fs = W.Text(holder, 12, 0.78, 0.78, 0.82)
  fs:SetWordWrap(true)
  fs:SetJustifyV("TOP")
  fs:SetSpacing(3)
  local inset = self.card and 14 or 2
  fs:SetWidth((holder:GetWidth() or 600) - 2 * inset)
  fs:SetText(text)
  -- Measure at a slightly narrower width, so the text still fits when a
  -- theme with a larger font is picked while the window is open.
  local width = fs:GetWidth()
  fs:SetWidth(width * 0.88)
  local h = (tonumber((fs:GetStringHeight())) or 14) + 8
  fs:SetWidth(width)
  local parent, x, y = self:Spot(h, inset)
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -(y + 2))
end

-- A block that lays itself out: make(parent, width) returns its frame and height.
function Page:Block(make)
  self:EndCard()
  local f, h = make(self.c, self.c:GetWidth())
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", self.c, "TOPLEFT", 0, self.y)
  f:Show()
  self.y = self.y - h - 10
  self.c:SetHeight(-self.y + 10)
end

-- Command reference: the command in gold, what it does under it; two
-- columns in a card.
function Page:Commands(list)
  local cols = 2
  local holder = self.card or self.c
  local w = (holder:GetWidth() or 600) - 20
  local cw = math.floor((w - 8) / cols)
  for i = 1, #list, cols do
    local parent, x, y = self:Spot(40)
    for k = 0, cols - 1 do
      local item = list[i + k]
      if item then
        local cell = CreateFrame("Frame", nil, parent)
        cell:SetPoint("TOPLEFT", parent, "TOPLEFT", x + k * (cw + 8), -y)
        cell:SetSize(cw, 40)
        local bg = W.Flat(cell, "BACKGROUND", 1, 1, 1, 0.025)
        bg:SetAllPoints()
        local cmd = W.Text(cell, 12, W.ACCENT[1], W.ACCENT[2], W.ACCENT[3])
        cmd:SetPoint("TOPLEFT", 12, -6)
        cmd:SetWidth(cw - 20)
        cmd:SetText(item[1])
        local desc = W.Text(cell, 11, 0.6, 0.6, 0.64)
        desc:SetPoint("TOPLEFT", 12, -22)
        desc:SetWidth(cw - 20)
        desc:SetText(item[2])
      end
    end
  end
end

function Page:Finish() self:EndCard() end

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
  Opt.index = {}
  local p

  -- General
  p = newPage(parent, "general", "General", "Window, HUD bar and minimap button.")
  p:Section("Display")
  p:Row({ "HUD bar", W.Toggle(p.c, function() return S().hud end, function(v) ns.SetHUDShown(v) end),
          "Gold per hour, session time and today's profit, always on screen." },
        { "Minimap button", W.Toggle(p.c, function() return S().minimapButton end,
          function(v) S().minimapButton = v ns.MinimapButton.Update() end) })
  p:Row({ "Lock the minimap button", W.Toggle(p.c, function() return S().minimapLock end, function(v) S().minimapLock = v end),
          "Dragging no longer moves it." },
        { "List Ledger in the game's addon menu", W.Toggle(p.c, function() return S().compartment ~= false end,
          function(v) S().compartment = v if v then ns.MinimapButton.Compartment() end end),
          "The addon list at the minimap, where this game version has one. Turning it off takes effect after /reload." })
  p:Section("Chat lines")
  p:Row({ "Where Ledger's own lines go", W.Dropdown(p.c, 200, ns.Chat.MODES, function() return ns.Chat.Mode() end, function(v)
            if v == "tab" then
              local f, why = ns.Chat.MakeTab()
              if not f then ns.Chat.force = true ns.Print(why) ns.Chat.force = nil return end
            end
            S().chatOut = v
          end),
          "Notes such as flight times, repairs and rare sightings. Replies to a /loa command always show in the main chat. A chat tab called Ledger is made for you (or use one you made yourself)." },
        { "Lines Ledger wrote", W.Button(p.c, 150, "Open the log", function() ns.Chat.ShowLog() end),
          "Everything Ledger wrote since you logged in, hidden lines too. Same as /loa log." })
  p:Section("Windows")
  p:Row({ "Put the windows back", W.Button(p.c, 150, "Reset positions", function()
            ns.Print(ns.UI.ResetPositions() .. " windows are back where they started.")
          end),
          "The ledger, options, HUD, arrow and the other Ledger windows go back to where and how big they started. For a window that ended up off the screen. Same as /loa reset ui." })
  p:Section("HUD")
  p:Row({ "What the HUD shows", W.Button(p.c, 150, "Choose widgets", function() ns.HUD.OpenEditor() end),
          "Pick the widgets (gold per hour, today, farm, XP, rep, goal, bags, best move now and more), their order, the look, size, lock, click-through and what happens in combat. Also: Ctrl-click the HUD, or right-click a number at the top of the ledger window to pin it." },
        { "Change the HUD by what you do", W.Toggle(p.c, function() return S().hudAuto ~= false end, function(v) S().hudAuto = v ns.HUD.Update() end),
          "Use a different layout while farming, in dungeons, while questing or in PvP, when you have made one for it." })
  p:Row({ "Progress bars on the HUD", W.Toggle(p.c, function() return S().hudBars ~= false end, function(v) S().hudBars = v ns.HUD.Update() end),
          "A thin bar under XP, reputation, goals, guide steps and farm targets." })
  p:Section("Ledger window")
  local startList = { { "Session", "Session (default)" }, { "last", "The tab I had open last" } }
  for _, n in ipairs(ns.MainWindow.TabNames()) do if n ~= "Session" then startList[#startList + 1] = { n, n } end end
  p:Row({ "Open on this tab", W.Dropdown(p.c, 200, startList, function() return S().startTab or "Session" end,
          function(v) S().startTab = (v ~= "Session") and v or nil end), "Which tab the window shows after you log in." },
        { "Text and control size", W.Slider(p.c, 60, 150, 5, function() return math.floor((S().winScale or 1) * 100 + 0.5) end,
          function(v) S().winScale = v / 100 S().optionsScale = v / 100 ns.MainWindow.ApplyScale() Opt.ApplyScale() end, function(v) return v .. "%" end, true),
          "Makes text, buttons and cards in the ledger and options windows bigger or smaller. Drag a window's corner for more room instead: its pages lay out again." })
  p:Row({ "Fit to my screen", W.Toggle(p.c, function() return S().autoScale ~= false end,
          function(v) S().autoScale = v ns.MainWindow.ApplyScale() Opt.ApplyScale() end),
          "On big, sharp screens the windows grow with the screen (up to 135%), so text doesn't get tiny. They never grow past the screen." })
  p:Row({ "See-through while moving", W.Toggle(p.c, function() return S().fadeMoving == true end, function(v) S().fadeMoving = v end),
          "The window fades while your character moves, and comes back when you stop or point at it." },
        { "How see-through", W.Slider(p.c, 10, 90, 5, function() return math.floor((S().fadeAlpha or 0.35) * 100 + 0.5) end,
          function(v) S().fadeAlpha = v / 100 end, function(v) return v .. "%" end) })
  p:Row({ "Short numbers", W.Toggle(p.c, function() return S().shortNumbers == true end,
          function(v) S().shortNumbers = v ns.SafeRefresh() end),
          "Gold as 12.4k or 1.2m instead of 12,431g 22s 5c, everywhere in Ledger. Under 10,000 gold it shows whole gold only." },
        { "Snap windows into place", W.Toggle(p.c, function() return S().snapWindows ~= false end, function(v) S().snapWindows = v end),
          "Let go of a Ledger window near the screen edge or another Ledger window and it lines up with it." })
  p:Row({ "Summary of yesterday at login", W.Toggle(p.c, function() return S().loginSummary ~= false end, function(v) S().loginSummary = v end),
          "One chat line at your first login of the day: what you made yesterday, on this character and all of them, and your best farm. /loa yesterday shows it any time." })
  p:Text("Right-click a tab in the sidebar to pin it to the top. Pinned tabs 1 to 5 can have key bindings (Game Menu > Options > Keybindings > AddOns), and so can Search everything.")
  p:Section("Tabs in the sidebar")
  local names = ns.MainWindow.TabNames()
  for i = 1, #names, 2 do
    local function cell(n)
      if not n then return nil end
      return { n, W.Toggle(p.c, function() return not (S().tabHidden and S().tabHidden[n]) end,
        function(v) ns.MainWindow.SetTabHidden(n, not v) end) }
    end
    p:Row(cell(names[i]), cell(names[i + 1]))
  end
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
  p:Finish()
  pages[#pages + 1] = p

  -- Appearance
  p = newPage(parent, "appearance", "Appearance", "Themes, colors, fonts, shapes and art. Make Ledger look the way you like.")
  ns.ThemeEditor.Fill(p)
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
  p:Text("The history lines also show the last price you sold it for and how many you have on all your characters.")
  p:Section("Ignored items")
  p:Row({ "Ignored in loot value", W.Button(p.c, 150, "Show the list", function()
            local n = 0
            for id in pairs(S().ignoreItems or {}) do
              n = n + 1
              ns.Print("  " .. (select(2, ns.GetItemInfo(id)) or ns.db.itemNamesById[id] or ("item " .. id)))
            end
            ns.Print(n == 0 and "No items are ignored. Right-click an item in the ledger window to ignore it." or (n .. " ignored items."))
          end),
          "Items worth nothing in your loot value, sessions and farms (quest junk, your own crafted mats). Right-click an item in the ledger window and pick Ignore in loot value." },
        { "", W.Button(p.c, 150, "Clear the list", function()
            if ns.Undo then ns.Undo.Keep("Cleared the ignore list", { S().ignoreItems }) end
            wipe(S().ignoreItems) ns:Fire("IGNORE") ns.SafeRefresh() ns.Print("No items are ignored now.")
          end) })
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
  p:Finish()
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
  p:Section("Arrow")
  p:Row({ "Arrow for guide steps", W.Toggle(p.c, function() return S().arrowGuides ~= false end,
          function(v) S().arrowGuides = v ns.Arrow.SyncGuide() end),
          "Ledger's own arrow points to a guide's next \"go to\" step, with yards and time to get there. Routes: click a route in the map panel and pick Follow with the arrow. /loa arrow 45 60 points to a spot by hand." },
        { "Also set the game's marker", W.Toggle(p.c, function() return S().arrowGame end,
          function(v) S().arrowGame = v and true or nil end),
          "Also puts the game's own map marker on the same spot. Off: only Ledger's arrow." })
  p:Row({ "Arrow font", W.Dropdown(p.c, 200, ns.Arrow.FontList(), function() return S().arrowFont or ns.Arrow.FONT end,
          function(v) S().arrowFont = v ~= ns.Arrow.FONT and v or nil ns.Arrow.SetFont() end),
          "The text under Ledger's arrow. Exo 2 Bold is easiest to read over the game world; \"Same as the theme\" follows your theme's body font." })
  p:Row({ "Show my map notes", W.Toggle(p.c, function() return S().mapNotes ~= false end,
          function(v) S().mapNotes = v ns.MapNotes.Refresh() end),
          "Your own notes on the world map and minimap. /loa note <text> adds one where you stand; click a note for the arrow, Shift-right-click deletes it." })
  p:Section("Look")
  p:Row({ "Pin size", W.Slider(p.c, 4, 20, 1, function() return S().pinSizeWorld end,
          function(v) S().pinSizeWorld, S().pinSizeMinimap = v, v afterPinChange() end) },
        { "Pin opacity", W.Slider(p.c, 10, 100, 5, function() return math.floor(S().pinAlpha * 100 + 0.5) end,
          function(v) S().pinAlpha = v / 100 afterPinChange() end, function(v) return v .. "%" end) })
  p:Row({ "Hide minimap pins near you", W.Slider(p.c, 0, 150, 10, function() return S().pinHideYards or 0 end,
          function(v) S().pinHideYards = v if ns.Pins then ns.Pins.HideNear() end end, function(v) return v == 0 and "Off" or (v .. " yd") end),
          "Node pins on the minimap fade out when you are this close, so the dot from Find Minerals or Find Herbs is easy to see and tells you whether the node is really up. Routes stay visible. Off shows pins at any distance." })
  p:Finish()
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
  p:Row({ "Quiet in dungeons and raids", W.Toggle(p.c, function() return S().quietInstances == true end, function(v) S().quietInstances = v end),
          "No alert pop-ups, sounds or spoken alerts inside dungeons and raids. They still go to the alert history (the Alerts button)." },
        { "Quiet for a while", W.Dropdown(p.c, 160, { { 0, "Alerts on" }, { 30, "30 minutes" }, { 60, "1 hour" }, { 120, "2 hours" } },
            function() return ((S().quietUntil or 0) > ns.Time()) and 30 or 0 end,
            function(v) ns.Sound.QuietFor(v) ns.Print(ns.Sound.QuietText()) end),
          "Mutes alert pop-ups, sounds and speech for a while. Also /loa quiet 30, /loa quiet off, or the minimap button's right-click menu." })
  -- Ledger's own sounds, one per kind of alert (the theme can pick them too).
  do
    local SD = ns.Sound
    local opts = {}
    for _, o in ipairs(SD.SOUNDS) do opts[#opts + 1] = { o[1], o[2] } end
    local themeOpt = { { "", "Theme's choice" } }
    for _, o in ipairs(opts) do themeOpt[#themeOpt + 1] = o end
    local row = {}
    for _, k in ipairs(SD.KINDS) do
      local kind = k[1]
      row[#row + 1] = { k[2] .. " sound", W.Dropdown(p.c, 150, themeOpt, function() return (S().soundFor or {})[kind] or "" end,
        function(v)
          S().soundFor = S().soundFor or {}
          S().soundFor[kind] = (v ~= "") and v or nil
          SD.PlayId(SD.For(kind), kind)
        end), "Ledger's own sounds: coins, a quill, a page turn, a wax seal and a chime. Picking one plays it." }
      if #row == 2 then p:Row(row[1], row[2]) row = {} end
    end
    if #row == 1 then p:Row(row[1]) end
    p:Row({ "Read alerts aloud", W.Toggle(p.c, function() return S().speak end, function(v) S().speak = v and true or nil end),
            "The game's text to speech reads each alert out loud (big drops, goals, targets, wish list items). Uses the voices your game has under Accessibility." },
          { "Test the voice", W.Button(p.c, 140, "Say something", function()
            if not SD.CanSpeak() then ns.Print("Text to speech is not available in this game client, or it has no voices.") return end
            SD.Say("Ledger of Azeroth. Big drop: 12 gold.")
          end) })
    local voiceOpts = function()
      local out = {}
      for i, v in ipairs(SD.Voices()) do out[#out + 1] = { i, (type(v) == "table" and v.name) or ("Voice " .. i) } end
      if #out == 0 then out[1] = { 1, "No voices found" } end
      return out
    end
    p:Row({ "Voice", W.Dropdown(p.c, 200, voiceOpts(), function() return S().speakVoice or 1 end, function(v) S().speakVoice = v end) },
          { "Speed", W.Slider(p.c, -5, 5, 1, function() return S().speakRate or 0 end, function(v) S().speakRate = v end) })
  end
  p:Section("Characters and leveling")
  p:Row({ "Read /played at login", W.Toggle(p.c, function() return S().playedAtLogin end, function(v) S().playedAtLogin = v end),
          "Keeps the total played time on the Characters tab up to date. The game prints the /played lines in chat when it is read, so this is off by default; the Read /played button on the Characters tab does the same once." },
        { "Mark the best quest reward", W.Toggle(p.c, function() return S().questBest ~= false end, function(v) S().questBest = v end),
          "When a quest lets you pick a reward, a coin marks the one worth the most (auction price, else vendor price) and a line in chat says what it is worth." })
  p:Row({ "Reputation alerts", W.Toggle(p.c, function() return S().repAlert ~= false end, function(v) S().repAlert = v end),
          "A popup when a faction reaches a new standing, and when you reach a reputation goal." })
  p:Section("Guides (beta)")
  p:Text("Starting a guide shows its route and only its nodes, watches its items on the HUD bar and starts a farm session; stopping it puts everything back and saves your result under the guide. "
    .. "A result you send to an author holds your time, gold, items looted and level, plus a random number so a newer result replaces the older one. No names.")
  p:Section("Auctions")
  p:Row({ "Track your auctions", W.Toggle(p.c, function() return S().auctionTrack ~= false end, function(v) S().auctionTrack = v end),
          "Remembers every auction you post and how it ended: sold, expired or cancelled. Shown under Sales > Your auctions and Insights, and on item tooltips." })
  p:Section("Flips")
  p:Row({ "Track auction house flips", W.Toggle(p.c, function() return S().flipTrack ~= false end, function(v) S().flipTrack = v end),
          "Remembers what you buy on the auction house (read from the Auction won mail) and matches it with your later auction sales of the same item, to show the profit per flip on the Flips tab." })
  p:Section("Upkeep")
  local function other(list, suite) return ns.Upkeep and ns.Upkeep.Other(list, suite) end
  p:Row({ "Repair at vendors", W.Toggle(p.c, function() return S().autoRepair end, function(v) S().autoRepair = v and true or nil end),
          "Off by default, because many addons do this too. On: repairs everything when you open a vendor who repairs. Ledger leaves it to a repair addon when one is loaded" ..
          (other(ns.Upkeep.REPAIR_ADDONS, "repair") and (" (now: " .. other(ns.Upkeep.REPAIR_ADDONS, "repair") .. ")") or "") .. "." },
        { "Use guild bank gold first", W.Toggle(p.c, function() return S().repairGuild end, function(v) S().repairGuild = v and true or nil end),
          "Repairs with the guild bank when your guild lets you." })
  p:Row({ "Sell grey items at vendors", W.Toggle(p.c, function() return S().sellJunk end, function(v) S().sellJunk = v and true or nil end),
          "Off by default. On: sells grey items when you open a vendor, 12 at most each time so you can buy all of them back. Items on your keep list stay. Ledger leaves it to a junk addon when one is loaded" ..
          (other(ns.Upkeep.JUNK_ADDONS, "junk") and (" (now: " .. other(ns.Upkeep.JUNK_ADDONS, "junk") .. ")") or "") .. "." },
        { "Warn when gear is worn at", W.Slider(p.c, 0, 50, 5, function() return S().durabilityWarn or 20 end, function(v) S().durabilityWarn = v end, function(v) return v == 0 and "off" or (v .. "%") end),
          "A popup when your most worn item gets this low. 0 turns it off." })
  p:Row({ "Collect all button in the mailbox", W.Toggle(p.c, function() return S().mailCollect ~= false end, function(v) S().mailCollect = v end),
          "A Collect all button on the inbox: takes money and items from every letter, skips cash on delivery, stops when the bags are full." })
  p:Section("World book")
  p:Row({ "Alert when a rare is near", W.Toggle(p.c, function() return S().rareAlert ~= false end, function(v) S().rareAlert = v end),
          "A popup when a rare shows on your minimap, your target or a nameplate. Ledger also keeps where and when you saw each rare." },
        { "Point the arrow at rares", W.Toggle(p.c, function() return S().rareArrow end, function(v) S().rareArrow = v and true or nil end),
          "Ledger's arrow points to a rare when it shows up." })
  p:Row({ "World book lines on tooltips", W.Toggle(p.c, function() return S().worldTips ~= false end, function(v) S().worldTips = v end),
          "Items: what a vendor sells it for. Mobs: what they dropped for you, per looted kill. Map nodes: when they are probably back (a rough guess: layers make it unreliable)." },
        { "World book notes in chat", W.Toggle(p.c, function() return S().worldChat ~= false end, function(v) S().worldChat = v end),
          "Training costs at trainers and level ups, flight times when you take off, repair and junk totals." })
  p:Row({ "Record where I walk", W.Toggle(p.c, function() return S().trailRecord ~= false end, function(v) S().trailRecord = v end),
          "Keeps a light trail of where you walked (per zone and day, 21 days) and a timeline of rares, bosses, levels, deaths, groups and trades, for the archive map that is coming. Names of other players stay in your own saved file." })
  p:Section("Ledger")
  p:Text("Every gold change is sorted by source (loot, vendor, auction sales, AH deposits and purchases, mail, repairs, flights, quests, trades) and saved per character per day. Weeks start on Monday.")
  p:Finish()
  pages[#pages + 1] = p

  -- Data
  p = newPage(parent, "data", "Data", "Which character you look at, clearing data, and bug reports.")
  p:Section("Show data for")
  p:Row({ "Character", W.Dropdown(p.c, 260, ns.Data.Characters(), function() return ns.ViewKey() end,
          function(v) S().viewChar = (v ~= ns.charKey) and v or nil if ns.MainWindow then ns.MainWindow.Refresh() end end),
          "The ledger window shows this character's data on every tab. You can also pick it in the window's title bar." })
  p:Section("Profiles")
  local P = ns.Profiles
  local function profileList()
    local out = {}
    for _, n in ipairs(P.List()) do out[#out + 1] = { n, n } end
    if #out == 0 then out[1] = { "", "No profiles yet" } end
    return out
  end
  local pick = ""
  local profPick = W.Dropdown(p.c, 200, profileList(), function() return pick end, function(v) pick = v end)
  local charList = { { "", "The shared settings" } }
  local function charOptions()
    local out = { { "", "The shared settings" } }
    for _, n in ipairs(P.List()) do out[#out + 1] = { n, n } end
    return out
  end
  local forPick = W.Dropdown(p.c, 200, charList, function() return P.For() or "" end, function(v)
    P.SetFor(v ~= "" and v or nil)
    ns.Print(v ~= "" and ("This character now uses the profile \"" .. v .. "\". /reload to redraw everything.") or "This character uses the shared settings again.")
  end)
  local function refreshLists() profPick.SetOptions(profileList()) forPick.SetOptions(charOptions()) end
  refreshLists()
  p:Row({ "Save my settings as", W.EditBox(p.c, 180, function() return "" end, function(v)
          v = v:sub(1, 30)
          P.Save(v) pick = v refreshLists()
          ns.Print("Settings saved as profile \"" .. v .. "\".")
        end), "All of Ledger's settings: the look, the HUD, the options. Never your gold or loot data. Type a name and press Enter." },
        { "Profile", profPick })
  p:Row({ "Load the profile", W.Button(p.c, 150, "Load", function()
          if pick ~= "" and P.Load(pick) then ns.Print("Profile \"" .. pick .. "\" loaded. /reload to redraw everything.") end
        end) },
        { "Delete the profile", W.Button(p.c, 150, "Delete", function()
          if pick ~= "" then P.Delete(pick) pick = "" refreshLists() end
        end) })
  p:Row({ "This character uses", forPick, "A character with its own profile loads it at login and keeps your changes in it." },
        { "Share the profile", W.Button(p.c, 150, "Copy as text", function()
          local text = pick ~= "" and P.Export(pick)
          if not text then ns.Print("Pick a profile first.") return end
          ns.Debug.ShowText("Share a profile", "Press Ctrl+C to copy. Character names (bank alts, mail) are not included when others import it.", text)
        end) })
  p:Row({ "Add a shared profile", W.Button(p.c, 150, "Import", function()
          ns.Debug.ShowText("Import a profile", "Paste the profile text here (Ctrl+V), then press Import.", "",
            { "Import", function(text) local ok, msg = P.Import(text) refreshLists() return ok, msg end, "A profile is one line of text that starts with LOAP1." })
        end) })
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
  p:Row({ "Data dump for the developer", W.Button(p.c, 160, "Open data dump", function() ns.DataDump.Show() end, true),
          "Everything Ledger has learned (runs, kills, boss loot, item sources, quests, nodes, sales, leveling) as text to send for better guides and bug fixes. Other players' names are left out. Same as /loa datadump; /loa datadump list shows the parts." },
        { "", W.Button(p.c, 160, "List the parts", function() ns.DataDump.Show("list") end) })
  p:Section("Backup and size")
  p:Row({ "Backup of all your data", W.Button(p.c, 160, "Make a backup", function() ns.Backup.Show() end, true),
          "One line of text with everything Ledger keeps (all characters, settings, guides, history). Keep it in a text file. Same as /loa backup." },
        { "", W.Button(p.c, 160, "Restore a backup", function() ns.Backup.ShowRestore() end) })
  p:Row({ "How big your data is", W.Button(p.c, 160, "Show data sizes", function() ns.Backup.ShowSizes() end),
          "How much each kind of record takes, biggest first. Same as /loa datasize." },
        { "Trim records older than a year", W.Button(p.c, 160, "Trim old records", function() ns.Data.AskTrim(365) end),
          "Removes single sales, runs, PvP matches, sessions and finished auctions older than 365 days. Daily, monthly and lifetime totals stay, and you can undo it. Same as /loa trim [days]." })
  p:Section("Everything")
  p:Row({ "Reset all characters, settings and data", W.Button(p.c, 220, "Reset everything", function() ns.Data.Reset("all") end, true),
          "Starts Ledger of Azeroth from scratch and reloads the UI." })
  p:Section("Bug reports")
  p:Row({ "Debug report", W.Button(p.c, 220, "Open debug report", function() ns.Debug.Show() end),
          "Version, client, data sizes and recent errors, ready to copy into a bug report. Same as /loa debug." })
  p:Finish()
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
  p:Finish()
  pages[#pages + 1] = p

  -- What's New: the notes for every released version (UI/WhatsNew.lua).
  p = newPage(parent, "news", "What's New", "What changed in each version, newest first.")
  p:Section("After an update")
  p:Row({ "Show what's new after each update", W.Toggle(p.c, function() return S().whatsNew ~= false end, function(v) S().whatsNew = v end),
          "Once after you install a new version, a small window shows what changed." },
        { "Show that window again", W.Button(p.c, 150, "Show what's new", function() ns.News.Show() end) })
  p:Section("Versions", true)
  for _, e in ipairs(ns.News.Released()) do
    p:Block(function(parent, width)
      local card = ns.News.NewCard(parent)
      return card, card:Fill(e, width)
    end)
  end
  p:Finish()
  pages[#pages + 1] = p

  p = newPage(parent, "about", "About", "Ledger of Azeroth, by Juns.")
  p:Section("Ledger of Azeroth")
  p:Text("An all-in-one tracker and gold-making companion for WoW Forever. Ledger keeps a ledger of every copper you earn and spend, values your loot at TradeSkillMaster or Auctionator prices, and follows your sessions, farms, sales and auctions, crafting, alts, reputation, leveling, dungeon runs and WoW statistics. Node pins, farming routes and guides help you decide where to farm; the sell list, price trends and crafting verdicts help you decide what to sell, craft or keep.")
  p:Text("Version " .. ns.VERSION .. ". Everything in the addon is subject to change based on testing and feedback. English first; other languages will come later, on request. What changed in each version is on the What's New page.")
  p:Section("Commands: window and tabs")
  p:Commands({
    { "/loa", "Open or close the ledger window" },
    { "/loa options", "Open this options window" },
    { "/loa loot | profit | stats | sales | farms", "Open the ledger on that tab" },
    { "/loa guides | runs | gathering | crafting", "Open the ledger on that tab" },
    { "/loa combat | wealth | goals | flips", "Open the ledger on that tab" },
    { "/loa rep | alts | leveling | wish", "Reputation, Characters, Leveling, Wish list" },
    { "/loa news", "What's New: the changes in each version" },
    { "/loa search [text]", "Search tabs, settings, items, guides, characters" },
    { "/loa card [today|week|month|session]", "Share card for screenshots" },
    { "/loa theme [name]", "Appearance options, or switch to a theme (e.g. neon)" },
    { "/loa welcome", "Start the guided tour again" },
    { "/loa undo", "Undo the last delete (also a button for 10 seconds)" },
    { "/loa backup | restore", "All your Ledger data as one line of text, and read it back" },
    { "/loa datasize", "How big each kind of record is" },
    { "/loa quiet [minutes | off | dungeons]", "Mute alert pop-ups, sounds and speech for a while" },
    { "/loa ignore [item]", "List ignored items, or ignore an item in loot value" },
    { "/loa yesterday", "What you made yesterday, and your best farm" },
    { "/loa help", "List every command in chat" },
  })
  p:Section("Commands: sessions and farming")
  p:Commands({
    { "/loa pause", "Pause or resume the session" },
    { "/loa reset", "Start a new session" },
    { "/loa farm", "Start or stop a farm session" },
    { "/loa target <200g | 45m | off>", "Target for the running farm session" },
    { "/loa guide stop | import", "Stop the running guide, or paste a guide or result" },
    { "/loa routes", "Open the map with the Nodes & routes panel" },
    { "/loa pins ...", "Map pin settings (see /loa help)" },
    { "/loa hud", "Show or hide the HUD bar" },
    { "/loa hud edit", "Choose what the HUD shows (or Ctrl-click it)" },
    { "/loa track <item> [how many]", "Watch an item on the HUD bar" },
    { "/loa untrack <item> | all", "Stop watching an item, or all of them" },
  })
  p:Section("Commands: gold and selling")
  p:Commands({
    { "/loa sell", "The sell list: what to sell where" },
    { "/loa auctions | insights", "Your auctions, or what sells and how fast" },
    { "/loa goal <gold> [days] [me] [note]", "Add a gold goal; me = this character only" },
    { "/loa craftgph <gold>", "Gold per hour crafting must beat" },
    { "/loa export <what>", "Copyable CSV of ledger, sales, auctions and more" },
    { "/loa mail", "Show the Send to alts panel" },
  })
  p:Section("Commands: characters and help")
  p:Commands({
    { "/loa char <name> | me", "Show another character's data, or yours again" },
    { "/loa wish <item>", "Put an item on your wish list (or Ctrl+Alt-click it)" },
    { "/loa bankalt add | remove <name>", "Mark a bank alt, also on another account" },
    { "/loa stats import", "Re-read your character statistics from WoW" },
    { "/loa minimap", "Show or hide the minimap button" },
    { "/loa debug", "Copyable debug report for bug reports" },
    { "/loa selftest", "Check that the game gives Ledger all it needs" },
    { "/loa lab", "Test lab: fire alerts, popups, the share card and HUD layouts on demand" },
    { "/loa demo [days] | /loa real", "Demo data: months of made-up play in every tab; /loa real (or click the banner) brings your data back" },
    { "/loa fresh", "Fresh install mode: Ledger as a brand new player sees it, your data untouched" },
    { "/loa time +1d | +1w | +1m | off", "Time machine: Ledger pretends it is later, to see day, week and month changes" },
    { "/loa where [note] | list", "Where you stand, your target and the item under the mouse, saved for guides" },
    { "/loa events [seconds|QUEST|off]", "Event watcher: what the game tells addons while you do something" },
    { "/loa point | list", "Point at anything that looks wrong, tap Alt and say what is wrong: saved with a screenshot" },
    { "/loa doctor [fix]", "Data doctor: finds broken saved data, and repairs it with fix" },
    { "/loa datadump [part|list]", "Everything Ledger learned (runs, kills, drops, quests, nodes...) as text to send the developer" },
    { "/loa simulate", "Simulator: plays made-up loot, sales, gold, XP and more through Ledger and checks where it lands (your data is put back)" },
    { "/loa record [name] | note <text> | stop", "Guide recorder: play a guide once and Ledger writes its steps (quests, loot, kills, your notes)" },
    { "/loa guidecheck [name|all]", "Guide checker: mistakes in a guide before you share it" },
    { "/loa playtest <guide>", "Guide playtest: every step of a guide played on a copy of your data" },
    { "/loa pretend level 12 horde mage", "Pretend character: guides, dungeons and gear as for another level, faction, class or skill" },
    { "/loa speed [seconds] | stop", "Speed meter: which part of Ledger takes the most time, and how fast each tab draws" },
    { "/loa recordevents [min] | /loa replay", "Record what the game tells Ledger, then play it back on a copy of your data" },
    { "/loa fakeplayer", "Network check with a made-up second player (for the coming Ledger network)" },
    { "/loa findings", "Everything the tools found, on one page" },
    { "/loa testall", "Run everything: self-test, simulator, data doctor and the layout check in every theme, then one summary" },
    { "/loa autotest [all]", "Layout check: opens every tab and page (in every theme with all) and lists problems" },
    { "/loa shot", "A clean picture of the open Ledger window: only the window, on a plain backdrop" },
    { "/loa note <text>", "A note on the map where you stand (list, clear)" },
    { "/loa pricealert [item] <5g", "A popup when an item's auction price drops below (or goes above, >) a price" },
    { "/loa collect", "Collect all money and items from the open mailbox" },
    { "/loa arrow 45 60", "Ledger's arrow to a spot on this map (also: route <name>, clear, game)" },
    { "/loa map", "Ledger's own map: routes, paths, nodes, rares and where you walked, each a layer you can switch" },
    { "/loa path start [patrol] <name>", "Record a path or a patrol by walking it; /loa path stop saves it (cancel, list)" },
    { "/loa chat main | tab | quiet", "Where Ledger's own chat lines go; /loa log shows what it wrote" },
    { "/loa reset ui", "Put every Ledger window back where it started" },
    { "/loa trim [days]", "Remove single records older than a year (totals stay)" },
    { "/loa bug", "The bug report, ready to copy" },
    { "/loa autotest tour", "Theme tour: one screenshot of the open tab in every theme" },
    { "/loa autotest shots [all]", "A screenshot of every tab and options page (in every theme with all)" },
  })
  p:Section("Credits")
  p:Text("|cffe8b860GatherLite|r by Wuild (MIT): gathering node list and cast tracking approach, and the pre-collected node spawn data.\n"
    .. "|cffe8b860AltGlance|r by bizzal70 (MIT): the basis for the mailbox material sorting and the profession cooldown list.\n"
    .. "|cffe8b860Wowhead|r (wowhead.com): source of the known node spawn coordinates.\n"
    .. "|cffe8b860HereBeDragons|r by Nevcairiel (BSD): map positions and pins.\n"
    .. "|cffe8b860LibStub|r and |cffe8b860CallbackHandler|r (Ace3 team).")
  p:Finish()
  pages[#pages + 1] = p
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local NAV = {
  { "general", "General", "Interface\\Icons\\INV_Misc_Gear_01" },
  { "appearance", "Appearance", "Interface\\Icons\\INV_Misc_Gem_Variety_02" },
  { "prices", "Prices", "Interface\\Icons\\INV_Misc_Coin_02" },
  { "pins", "Map Pins", "Interface\\Icons\\INV_Misc_Map_01" },
  { "tracking", "Tracking", "Interface\\Icons\\INV_Misc_PocketWatch_01" },
  { "data", "Data", "Interface\\Icons\\INV_Misc_Note_01" },
  { "mail", "Mail", "Interface\\Icons\\INV_Letter_15" },
  { "news", "What's New", "Interface\\Icons\\INV_Scroll_03" },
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
      ns.Theme.SetText(title, p.title)
      subtitle:SetText(p.sub)
      p:Refresh()
    end
  end
  for _, b in ipairs(navButtons) do
    local on = b.key == key
    ns.Theme.NavPaint(b, on)
  end
end

local function build()
  win = CreateFrame("Frame", "LedgerOfAzerothOptions", UIParent, "BackdropTemplate")
  local size = ns.db.optSize
  win:SetSize(size and size[1] or WIDTH, size and size[2] or HEIGHT)
  win:SetFrameStrata("DIALOG")
  win:SetToplevel(true)
  win:SetScale(ns.FitScale(WIDTH, HEIGHT, S().optionsScale or 1))
  W.Box(win, nil, "window")
  UI.MakeMovable(win, "optPos")
  UI.RestorePos(win, "optPos", { "CENTER", "CENTER", 0, 0 })
  tinsert(UISpecialFrames, "LedgerOfAzerothOptions")
  win:Hide()

  -- Sidebar
  local T = ns.Theme
  local sideTop = T.Sidebar(win, SIDEBAR)
  T.Logo(sideTop, 44, 18, -18)
  local sideRule = W.Flat(sideTop, "BORDER", 1, 1, 1, 0.08)
  sideRule:SetHeight(1)
  sideRule:SetPoint("TOPLEFT", 1, -80)
  sideRule:SetWidth(SIDEBAR - 1)

  navButtons = {}
  for i, n in ipairs(NAV) do
    local b = CreateFrame("Button", nil, win)
    b.key = n[1]
    b:SetSize(SIDEBAR - 1, 38)
    b:SetPoint("TOPLEFT", 1, -92 - (i - 1) * 40)
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetSize(20, 20)
    ic:SetPoint("LEFT", 22, 0)
    ic:SetTexture(n[3])
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ic:SetDesaturated(true)
    ic:SetAlpha(0.85)
    b.text = W.Text(b, 13)
    b.text:SetPoint("LEFT", ic, "RIGHT", 14, 0)
    T.SetText(b.text, n[2])
    b.icon = ic
    T.NavButton(b)
    b:SetScript("OnClick", function(self) selectPage(self.key) end)
    navButtons[i] = b
  end

  local version = ns.VERSION
  local ver = W.Text(sideTop, 10, 0.5, 0.5, 0.55)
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
  -- Search box: finds settings in these pages only.
  local find = ns.Search.Box(win, "options", 200)
  find:SetPoint("RIGHT", close, "LEFT", -8, 0)
  win.search = find

  -- Footer
  local footLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  footLine:SetHeight(1)
  footLine:SetPoint("BOTTOMLEFT", SIDEBAR + 1, 56)
  footLine:SetPoint("BOTTOMRIGHT", -1, 56)
  local reload = W.Button(win, 160, "Reload UI", function() ReloadUI() end)
  reload:SetPoint("BOTTOMLEFT", SIDEBAR + 24, 14)
  local done = W.Button(win, 160, "Close", function() win:Hide() end, true)
  done:SetPoint("BOTTOMRIGHT", -24, 14)

  -- Drag the corner for more room: the pages get wider or taller and lay
  -- themselves out again. The size of text and controls follows the screen
  -- (Options > General > Text and control size). Right-click: default size.
  win:SetResizable(true)
  local MAXW, MAXH = 1700, 1150
  if win.SetResizeBounds then win:SetResizeBounds(WIDTH, 520, MAXW, MAXH)
  elseif win.SetMinResize then win:SetMinResize(WIDTH, 520) win:SetMaxResize(MAXW, MAXH) end
  local grip = CreateFrame("Button", nil, win)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetFrameLevel((tonumber((win:GetFrameLevel())) or 1) + 20)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  local function savePos()
    local point, _, rel, x, y = win:GetPoint()
    ns.db.optPos = { point, rel, x, y }
    ns.db.optSize = { math.floor(win:GetWidth() + 0.5), math.floor(win:GetHeight() + 0.5) }
  end
  local builtW = win:GetWidth()
  local function relayout()
    -- Pages are laid out for a width: build them again when it changed.
    if math.abs(win:GetWidth() - builtW) < 2 then
      if current then selectPage(current) end
      return
    end
    builtW = win:GetWidth()
    for _, p in ipairs(pages or {}) do p.scroll:Hide() p.scroll:SetParent(nil) end
    buildPages(win)
    selectPage(current or "general")
  end
  grip:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" then return end
    win:StartSizing("BOTTOMRIGHT")
  end)
  grip:SetScript("OnMouseUp", function(self)
    win:StopMovingOrSizing()
    savePos()
    relayout()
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
    win:SetSize(WIDTH, HEIGHT)
    savePos()
    ns.db.optSize = nil
    relayout()
  end)
  win.ResetSize = function() win:SetSize(WIDTH, HEIGHT) ns.db.optSize = nil relayout() end
  Opt.Relayout = relayout
  Opt.Frame = function() return win end

  buildPages(win)
  win:SetScript("OnShow", function() selectPage(current or "general") end)
end

function Opt.Pages()
  local out = {}
  for _, n in ipairs(NAV) do out[#out + 1] = n[1] end
  return out
end

function Opt.Open(page)
  if not win then build() end
  win:Show()
  if page then selectPage(page) end
end

-- Open the page of a setting found by search, scroll to it and flash it.
function Opt.Reveal(e)
  Opt.Open(e.page)
  if e.scroll and e.y and e.scroll.SetVerticalScroll then
    local max = e.scroll.GetVerticalScrollRange and e.scroll:GetVerticalScrollRange() or 0
    pcall(e.scroll.SetVerticalScroll, e.scroll, math.max(0, math.min(max, e.y - 40)))
  end
  local row = e.row
  if not row then return end
  if not rawget(row, "flash") then
    row.flash = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    row.flash:SetTexture("Interface\\Buttons\\WHITE8x8")
    row.flash:SetAllPoints()
  end
  local A = UI.W.ACCENT
  row.flash:SetVertexColor(A[1], A[2], A[3], 0.25)
  row.flash:Show()
  ns.After(1.6, function() row.flash:Hide() end)
end

-- Build the window (hidden) so its settings can be searched.
function Opt.Index()
  if not win then build() end
  return Opt.index
end

function Opt.ApplyScale()
  if not win then return end
  -- Keep the top-left corner where it is on screen.
  local eff = win:GetEffectiveScale()
  local left, top = win:GetLeft(), win:GetTop()
  win:SetScale(ns.FitScale(WIDTH, HEIGHT, S().optionsScale or 1))
  if left and top then
    local k = eff / win:GetEffectiveScale()
    win:ClearAllPoints()
    win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * k, top * k)
  end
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
