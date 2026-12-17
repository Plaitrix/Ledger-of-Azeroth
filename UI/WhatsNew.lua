-- What's New: the notes for every version. Shown once in a popup after an
-- update, and in full on the What's New page of the options window.
-- With each release, add the new version at the top of NEWS.
local _, ns = ...
local UI = ns.UI

local H = "|cffe8b860"
local News = {}
ns.News = News

-- Newest first. Versions above the running one are drafts and stay hidden.
News.LIST = {
  { "1.5.0", {
    H .. "What's New|r: after an update, a window like this one shows what changed, once. The notes for every version are on their own page, Options > What's New (or /loa news). The About page now holds the description and the commands.",
    H .. "Fix|r: WoW statistics on the Stats tab show their parent category (such as Character: Wealth), so categories with the same name, like World, can be told apart.",
  } },
  { "1.4.0", {
    H .. "Sell list|r: everything in your characters' bags and banks, sorted into auction house or vendor, with what you get after the cut. Soulbound copies go to the vendor part. Items tab > Sell list, or /loa sell.",
    H .. "Your auctions|r: every auction you post and how it ended, with the time left on the ones that are up. An auction counts as sold as soon as the game tells you, with its gold marked as waiting in the mail. " .. H .. "Insights|r: how many items you posted and sold, how fast, the deposits you lose, and which auction length works best, per item. Both on the Sales tab.",
    H .. "Item history|r on tooltips: looted and sold counts, your average sale and your auctions. " .. H .. "Price trends|r: today's price against the last 30 days, with a hint when it is a good time to sell.",
    H .. "Vendor deals|r: merchant items that sell for more on the auction house glow green, with a line in chat (Prices page).",
    "Clear your posting history or the price history on the Data page.",
  } },
  { "1.3.1", {
    H .. "Goal notes|r: write a note on a gold goal, such as Dual spec, in the Goals tab or with /loa goal 50 Dual spec. Click the note under a goal to change it.",
    H .. "Gold goals|r: reaching a goal now pops up at the top of the screen with a sound, like the big drop alert, as well as the line in chat. Turn the sound off under Tracking > Alerts.",
  } },
  { "1.3.0", {
    H .. "Guides (beta)|r: a new Guides tab. Start a guide and its route, node filter and watched items are set up and a farm session starts; stop it and your result is saved under the guide, so every guide shows measured gold per hour at today's prices.",
    H .. "Starter gathering guides|r for every ore and herb zone with enough known spawn points. Make your own from a farm session (Farms tab), and share guides and results with other players as a line of text.",
    H .. "Watch items|r on the HUD bar, with an optional target: Alt-click an item in the ledger window, or /loa track.",
    H .. "Big drop alert|r and your best drop of the session. " .. H .. "Farm targets|r: set gold or time for a farm session and get an alert when you reach it.",
    H .. "Value per gather|r for every node type (Gathering tab and pin tooltips), and " .. H .. "route stats|r: laps, lap times and gold per hour on each route you follow.",
  } },
  { "1.2.0", {
    H .. "Gold goals|r: set a gold target for all characters or one, with an optional deadline. The Goals tab shows progress, your pace and when you will get there.",
    H .. "Flips|r: items bought on the auction house and sold there again are matched, with the profit per flip and the gold tied up in unsold buys.",
    H .. "CSV export|r: copy your ledger, sales, flips, sessions, farms, runs or net worth into a spreadsheet, from Data > Export or /loa export.",
  } },
  { "1.1.0", {
    H .. "New look|r: the ledger window now has the same design as the options window, with the tabs in a sidebar.",
    H .. "Farm sessions|r: farms only count while a farm session is running. Start and stop it at the bottom of the ledger window, with /loa farm, a key binding, or Shift-click on the gold-per-hour bar.",
    H .. "Minimap|r: node pins fade out when you are close, so the Find Minerals or Find Herbs dot is easy to see. Set the distance under Map Pins.",
    H .. "Fix|r: trainer costs are no longer filed under Mail.",
  } },
  { "1.0.0", {
    H .. "First public release|r, for WoW Forever.",
    H .. "Gold ledger|r: income and spending by source, with profit per day, week, month and lifetime. Gold moved between your own characters is not counted as profit.",
    H .. "Sessions and farming|r: gold and XP per hour, loot value, a summary and history of your sessions, automatic pauses, and your best farms by zone.",
    H .. "Crafting and alts|r: craft or sell raw, weighed against your farming gold per hour, profession cooldowns, data for every character, Send to alts at the mailbox, item search across characters and the Wealth tab.",
    H .. "Gathering|r: node pins on the world map and minimap with about 40,000 known spawns, a node filter, and farming routes you can share as text.",
    H .. "Also|r: the Runs, Combat and Stats tabs, the sell hint on item tooltips, the HUD bar, the minimap button, key bindings and the guided tour.",
  } },
}

local function parts(v)
  local a, b, c = tostring(v or ""):match("^(%d+)%.(%d+)%.?(%d*)")
  return tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0
end

-- True when version a is newer than version b ("1.10.0" is newer than "1.9.2").
function News.Newer(a, b)
  local a1, a2, a3 = parts(a)
  local b1, b2, b3 = parts(b)
  if a1 ~= b1 then return a1 > b1 end
  if a2 ~= b2 then return a2 > b2 end
  return a3 > b3
end

-- The released entries, newest first (drafts above the running version left out).
function News.Released()
  local out = {}
  for _, e in ipairs(News.LIST) do
    if not News.Newer(e[1], ns.VERSION) then out[#out + 1] = e end
  end
  return out
end

-- The entries newer than the version you last saw: at most 3, or the two
-- newest when we do not know what you saw. more = older ones left out.
function News.Since(seen)
  local list, more = {}, false
  for _, e in ipairs(News.Released()) do
    if seen and not News.Newer(e[1], seen) then break end
    if #list >= (seen and 3 or 2) then more = true break end
    list[#list + 1] = e
  end
  return list, more
end

---------------------------------------------------------------------------
-- Popup
---------------------------------------------------------------------------
local WIDTH, MAX_BODY = 540, 400
local frame

local function build()
  local W = UI.W
  frame = CreateFrame("Frame", "LedgerOfAzerothWhatsNew", UIParent, "BackdropTemplate")
  frame:SetSize(WIDTH, 300)
  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  frame:SetToplevel(true)
  W.Box(frame, 0.98)
  frame:SetBackdropColor(0.055, 0.055, 0.065, 0.98)
  frame:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
  UI.MakeMovable(frame, "newsPos")
  UI.RestorePos(frame, "newsPos", { "TOP", "TOP", 0, -110 })
  tinsert(UISpecialFrames, "LedgerOfAzerothWhatsNew") -- Escape closes it
  frame:Hide()

  local logo = frame:CreateTexture(nil, "ARTWORK")
  logo:SetSize(26, 26)
  logo:SetPoint("TOPLEFT", 14, -12)
  logo:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  frame.title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
  local line = W.Flat(frame, "BORDER", 1, 1, 1, 0.08)
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", 1, -48)
  line:SetPoint("TOPRIGHT", -1, -48)

  -- The notes scroll with the mouse wheel when they are longer than the window.
  local sf = CreateFrame("ScrollFrame", nil, frame)
  sf:SetPoint("TOPLEFT", 18, -60)
  sf:SetPoint("BOTTOMRIGHT", -18, 56)
  local child = CreateFrame("Frame", nil, sf)
  child:SetSize(WIDTH - 36, 10)
  sf:SetScrollChild(child)
  sf:EnableMouseWheel(true)
  sf:SetScript("OnMouseWheel", function(self, delta)
    local max = math.max(0, child:GetHeight() - self:GetHeight())
    self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * 40)))
  end)
  frame.scroll, frame.child, frame.lines = sf, child, {}

  local foot = W.Flat(frame, "BORDER", 1, 1, 1, 0.08)
  foot:SetHeight(1)
  foot:SetPoint("BOTTOMLEFT", 1, 46)
  foot:SetPoint("BOTTOMRIGHT", -1, 46)
  local close = W.Button(frame, 90, "Close", function() frame:Hide() end)
  close:SetHeight(26)
  close:SetPoint("BOTTOMLEFT", 14, 11)
  local all = W.Button(frame, 140, "All versions", function()
    frame:Hide()
    ns.Options.Open("news")
  end, true)
  all:SetHeight(26)
  all:SetPoint("BOTTOMRIGHT", -14, 11)
  local toggle = W.Toggle(frame, function() return ns.db.settings.whatsNew ~= false end,
    function(v) ns.db.settings.whatsNew = v end)
  toggle:SetPoint("LEFT", close, "RIGHT", 18, 0)
  local tl = W.Text(frame, 11, 0.72, 0.72, 0.76)
  tl:SetPoint("LEFT", toggle, "RIGHT", 8, 0)
  tl:SetText("Show after updates")
  frame.toggle = toggle
end

-- One line of the popup: a version label or a note with a dot in front.
local function line(i)
  local W = UI.W
  local l = frame.lines[i]
  if not l then
    l = {}
    l.text = W.Text(frame.child, 12, 0.88, 0.88, 0.9)
    l.text:SetWordWrap(true)
    l.text:SetJustifyV("TOP")
    l.text:SetSpacing(3)
    l.dot = W.Flat(frame.child, "ARTWORK", W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9)
    l.dot:SetSize(4, 4)
    frame.lines[i] = l
  end
  return l
end

function News.Show(seen)
  local list, more = News.Since(seen)
  if #list == 0 then return end
  if not frame then build() end
  frame.title:SetText("What's new in Ledger of Azeroth " .. list[1][1])
  local rows = {}
  for i, e in ipairs(list) do
    if #list > 1 then rows[#rows + 1] = { head = (i == 1 and "VERSION " or "ALSO NEW IN ") .. e[1] } end
    for _, t in ipairs(e[2]) do rows[#rows + 1] = { text = t } end
  end
  if more then rows[#rows + 1] = { note = "Older versions are on the What's New page." } end
  local W, y, width = UI.W, 0, WIDTH - 36
  for i, r in ipairs(rows) do
    local l = line(i)
    l.text:ClearAllPoints()
    l.dot:ClearAllPoints()
    if r.head then
      if i > 1 then y = y + 10 end
      W.Font(l.text, 10)
      l.text:SetTextColor(0.62, 0.62, 0.66)
      l.text:SetPoint("TOPLEFT", 0, -y)
      l.text:SetWidth(width)
      l.text:SetText(r.head)
      l.dot:Hide()
    else
      W.Font(l.text, 12)
      if r.note then l.text:SetTextColor(0.6, 0.6, 0.64) else l.text:SetTextColor(0.88, 0.88, 0.9) end
      l.text:SetPoint("TOPLEFT", 14, -y)
      l.text:SetWidth(width - 14)
      l.text:SetText(r.text or r.note)
      l.dot:SetPoint("TOPLEFT", 3, -y - 6)
      l.dot:SetShown(r.text ~= nil)
    end
    l.text:Show()
    y = y + (l.text:GetStringHeight() or 14) + (r.head and 6 or 9)
  end
  for i = #rows + 1, #frame.lines do frame.lines[i].text:Hide() frame.lines[i].dot:Hide() end
  frame.child:SetHeight(math.max(y, 10))
  frame.scroll:SetVerticalScroll(0)
  frame:SetHeight(math.min(y, MAX_BODY) + 60 + 56 + 4)
  frame.toggle.Refresh()
  frame:Show()
  frame:Raise()
end

-- Once after each update. A new install gets the welcome tour instead, and
-- the popup waits until you are out of combat.
local pending
local function tryShow()
  if not pending or InCombatLockdown() then return end
  local seen = pending.seen
  pending = nil
  ns.db.settings.newsSeen = ns.VERSION
  local ok, err = pcall(News.Show, seen)
  if not ok and ns.LogError then ns.LogError(err, "whatsnew") end
end
ns:On("PLAYER_REGEN_ENABLED", tryShow)

ns:Listen("READY", function()
  local s = ns.db.settings
  if s.newsSeen == ns.VERSION then return end
  if not s.welcomeShown or s.whatsNew == false then
    s.newsSeen = ns.VERSION
    return
  end
  pending = { seen = s.newsSeen }
  C_Timer.After(6, tryShow)
end)
