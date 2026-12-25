-- What's New: the notes for every version. Shown once in a popup after an
-- update, and in full on the What's New page of the options window.
-- With each release, add the new version at the top of News.LIST.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI

local News = {}
ns.News = News

-- Newest first: { version, title, notes, fixes }. A note is { icon, name,
-- text } (icon from the card kit's line icons) or plain text; fixes are
-- plain text. Versions above the running one are drafts and stay hidden.
News.LIST = {
  { "1.5.5", "Your own arrow, your own map, and a book about the world", {
    { "map", "Ledger's arrow", "A small arrow on screen, no box around it, that points to a guide's next \"go to\" step, with yards and time to get there. Follow a route stop by stop (map panel: click a route, Follow with the arrow), or type /loa arrow 45 60. Drag it anywhere, right-click clears it, pick its font in Options > Map Pins. It does not use the game's waypoint; that is an option." },
    { "book", "Field notes", "A new tab in Adventure. Ledger now notes the world as you play: vendor prices (on item tooltips), what your trainer costs in the next levels, what mobs dropped for you (on their tooltips), how long flights take, fishing by zone and your deaths." },
    { "skull", "Rares", "A popup when a rare shows on your minimap, target or nameplates. Where and when you saw each one is kept; click a rare in Field notes and the arrow points to where it was." },
    { "note", "Map notes", "/loa note <text> puts your own note on the map where you stand. Click a note for the arrow, Shift-right-click deletes it." },
    { "repair", "Upkeep", "A warning when your gear is worn, a Collect all button in the mailbox, and price alerts (/loa pricealert [item] <5g). Repairing and selling grey items by itself are there too, but off until you switch them on in Options > Tracking > Upkeep, and Ledger leaves them to an addon made for it." },
    { "clock", "HUD", "Two new widgets: Reset timers (daily and weekly reset) and Durability." },
    { "person", "Alts", "Rested XP on the Characters tab keeps growing while a character is logged out, as it does in the game." },
    { "leaf", "Nodes", "A node's map tooltip can say when it is probably back. This is a rough guess (layers make it unreliable) and shows only after Ledger has seen that kind of node come back a few times." },
    { "box", "Backup", "/loa backup gives all your Ledger data as one line of text, /loa restore reads it back. Also in Options > Data." },
    { "boot", "Where you walked", "Ledger keeps a light trail of where you walk. Field notes lists the days: click one and the walk is drawn on the world map. The map's Nodes & routes panel can turn a walk into a farming route (Make a route)." },
    { "chart", "HUD gauges", "Four new HUD widgets drawn as gauges: a gold per hour dial that tops out at your best, and rings for your gold goal, watched reputation and level." },
    { "back", "Back", "A back button next to Alerts (and mouse button 4 on an empty part of the window) takes you to the tab you came from." },
    { "book", "Long lists have pages", "Sales, auctions, runs, flips, loot and sessions no longer stop at the newest 60 to 200 rows: lists show 50 at a time with Previous and Next, up to your whole history." },
    { "spark", "Empty tabs say what to do", "A list with nothing in it yet shows a small drawing, a line of help and, where it makes sense, a button that starts the thing." },
    { "chat", "Chat lines where you want them", "Options > General > Chat lines: Ledger's own lines in the main chat, in a chat tab of their own, or hidden. Replies to /loa commands always show. /loa log lists everything Ledger wrote." },
    { "search", "Windows back in place", "/loa reset ui (or Options > General) puts every Ledger window, the HUD, the arrow and the minimap button back where they started. The minimap button can be locked, and Ledger is in the game's addon menu where there is one." },
    { "note", "Bug report in one click", "Click the error popup and the bug report opens, ready to copy. /loa bug does the same." },
    { "map", "Ledger's own map", "A new Map tab in Farming (/loa map): the zone as a picture you can zoom with the mouse wheel and drag. Everything Ledger knows sits on it in layers you switch on and off: farming routes, nodes, vendors, trainers and town services you met (or asked a guard about), rares and where you saw them, flight points, your notes, the steps of the guide you run, and where you walked on any day. Click a pin for the arrow, right-click for more. Zoom out to the continent and click a zone to open it." },
    { "boot", "Paths and patrols", "Draw a path on the map click by click, or walk it and let Ledger write it down (Walk a path, or /loa path start patrol <name> and /loa path stop). Mark it as the patrol of a rare or an NPC and it is drawn with arrows. A path can become a farming route, and Ledger's arrow can follow it." },
    { "up", "Skill points", "Field notes now lists what gave you a profession point: which recipe, node or skinned mob, at which skill, and how often. Counted from now on." },
    { "swords", "Boss fights timed", "A run's details say how long each boss fight took and how many tries failed." },
    { "clock", "Lost time in a farm session", "When a farm session ends, Ledger says how much of it you were not farming: at vendors and the mailbox, on flights, in a city, dead, or with full bags. Hover a past farm session for the same, with gold per hour over the whole trip." },
    { "box", "Trim old records", "Options > Data > Trim old records (or /loa trim) removes single sales, runs, sessions and finished auctions older than a year. Your totals stay, and it can be undone." },
  }, {
    "Ledger steps aside for ElvUI and Leatrix Plus when their own auto repair or sell junk is on, and leaves the mailbox button to Postal.",
    "Ledger now catches every error in its own windows, buttons and timers for /loa bug, also when an error addon such as BugSack is installed. A tab that runs into an error says so and has a button for the bug report.",
    "The sidebar fits more tabs: rows get a little lower when the window is short.",
  } },
  { "1.5.2", "Fixes", {}, {
    "No more Lua error when you open a vendor that sells gear. The wish list and suggested gear learn vendor prices again.",
    "Wish list items you are wearing are ticked off again.",
  } },
  { "1.5.1", "Fixes", {}, {
    "No more Lua errors in dungeons on boss pulls: the game can hide whether you are AFK there, and Ledger now reads that safely (also for flights, players and a guide target's death).",
    "A session that paused by itself (in a city, on a flight or AFK) now resumes by itself after a /reload too. Before, it stayed paused until you resumed it by hand.",
    "Theme backgrounds reach the edges again on the HUD and boxes with shaped corners, without a plain band around them.",
  } },
  { "1.5.0", "A new look, and your adventures", {
    { "spark", "New look", "Every tab of the ledger window is now cards and bars instead of tables, with coin icons for money. The tabs sit in groups in the sidebar (Money, Farming, Selling, Adventure), A to Z, and the options pages use the same cards." },
    { "map", "Guide panel", "Guides now come in types: gathering, kill farms, dungeons, reputation, quests, gear, fishing and mixed. Each guide has its own page with where to go, whether you can mount, group size, loop time, steps, what you get, what to bring and what to kill." },
    { "check", "Steps that tick themselves", "End a guide step with [loot 20 Copper Ore], [rep Stormwind Honored], [quest 1234], [kill Hogger] or [go 45 60] and it ticks itself while the guide runs. The current step shows on the HUD bar." },
    { "banner", "Reputation", "A new tab: rep gained today and this week, where it came from (quests, dungeons, the world), goals with how long they take at your pace, alerts on a new standing, and every faction on all your characters." },
    { "person", "Characters", "Every character at a glance: level, gold, zone, rested XP, play time this week and where it went, /played, lockouts and professions. Keep items stocked on a character and your alts top them up by mail." },
    { "up", "Leveling", "XP per hour and time to level, a journal of every level with how long it took, quest gold and reward value, and a coin on the quest reward that is worth the most." },
    { "star", "Wish list", "Ctrl+Alt-click any item (or /loa wish) to want it. See its auction price, the farm time it is worth, which alt has one and where it comes from, learned from your runs, loot and vendors. Turn a price into a gold goal with Save for it." },
    { "chart", "Suggested gear", "Pick your spec and Pre-Raid, Raid or PvP, and the Wish list tab suggests the best item per slot from the gear Ledger has seen, scored with its own stat weights, with the upgrade over what you wear. Save it as a BIS list and share it with other players as a line of text." },
    { "door", "Best dungeon for your level", "The Runs tab ranks the dungeons your characters ran near your level by XP per hour, or gold per hour at the top level." },
    { "spark", "The Ledger Book", "The new default look: parchment pages, numbers in ink, a ribbon bookmark on the open tab and on pinned tabs, and a wax seal on goals you reached. Liked the old look? Pick Ledger Classic in Options > Appearance." },
    { "spark", "Themes", "23 looks to pick from in Options > Appearance (or /loa theme), from Paper and Slate to Ledger Book Night, Neon Ledger, Runestone, Grove, Bazaar, Titan Forge and Lacquer, with corners that are rounded, cut, scooped, notched, pixel-stepped, hex, beveled or ornate (even mixed per corner), double or bracket borders, and sidebar tabs drawn as ribbons, folder tabs, underlines, gems or brackets. Change any color, font, corner, border, texture or glow, use your own art, save your themes, give a character its own, and share them as text. Map pins and routes follow the theme, and digits line up in columns." },
    { "coins", "Sounds and spoken alerts", "Ledger's own sounds: coins, a quill, a page turn, a wax seal and a chime, one per kind of alert, and the game's voice can read alerts aloud (Options > Tracking > Alerts)." },
    { "swords", "Combat and Activity", "The Combat tab now shows only PvP and PvE numbers. Everything else WoW counts (auctions, skills, quests, travel) is on the new Activity tab, for today, this week and this month." },
    { "chart", "Share card", "A summary of today, this week, this month or this session made for screenshots: the Share card button in the window footer, or /loa card." },
    { "chart", "Your own HUD", "Pick what the HUD shows from 16 widgets (gold per hour, farm, XP, reputation, goal, bags, best move now...), one line or cards, side by side or stacked, with size, lock, click-through, fade and combat hiding. Make a layout for farming, dungeons, questing or PvP and it switches by itself. Ctrl-click the HUD." },
    { "check", "Best move now and alerts", "The Alerts button in the window lists the most useful things to do now (full bags, a ready transmute, mail about to expire, things to sell, a goal falling behind) and every popup you may have missed." },
    { "search", "Search", "The ledger window has a search box in its sidebar (tabs, characters, guides, items on all your characters), and the options window has one for settings that takes you right to them. /loa search or a key binding searches both." },
    { "person", "Your sidebar and profiles", "Right-click a tab to pin it to the top (with key bindings for pinned tabs), hide tabs you never use, pick the start tab, scale the window and let it fade while you move. Profiles save all your settings, per character too, and can be shared." },
    { "note", "Easier to read, easier to report", "Text size, window opacity, color-blind friendly colors and a high contrast theme. Hover a number to see how it is counted. /loa selftest checks your game for what Ledger needs, and a Ledger error now tells you how to report it." },
    { "check", "Tools for testing and guides", "/loa testall runs every check at once. /loa demo fills every tab with made-up play (/loa real brings your data back), /loa fresh shows Ledger as a new player sees it and /loa time +1d jumps ahead a day. /loa where saves your spot for guides, /loa point reports a part of the window that looks wrong and /loa doctor repairs broken records." },
    { "map", "Make guides faster", "/loa record writes a guide while you play it once: quests, loot, kills and your notes become steps that tick themselves. /loa guidecheck finds mistakes before you share it, and /loa playtest tries every step." },
    { "star", "Small comforts", "Undo after any delete (a button for 10 seconds, or /loa undo). Right-click an item for a menu: link it, watch it, wish for it, keep it out of the sell list or ignore it in loot value. Click a column header to sort a list. One period (today, week, month) for every tab. Quiet mode (/loa quiet). Short numbers like 12.4k. A line about yesterday at login. The minimap button's right-click is a quick menu. Item tooltips show the last price you sold for and how many you have. Windows snap into place. Titan Panel, ElvUI and Bazooka can show Ledger on their bar." },
    { "note", "What's New", "After an update, a window shows what changed, once. The notes for every version are on their own page, Options > What's New (or /loa news)." },
  }, {
    "WoW statistics categories with the same name, like World, can be told apart: each shows its parent category, such as Deaths.",
    "Item tooltips show only the sold count when nothing was tracked as looted.",
    "Text keeps the right color after you switch themes, and theme names in the gallery are readable on dark themes.",
    "Recipes saved without a profession get it back.",
    "Two sales of the same item at the same price, taken from the mail together, count as two again. /loa doctor fix adds back a sale lost that way.",
    "The open tab's name is readable on the ribbon in Ledger Book Night, and the BETA badge on Guides follows the tab's colors.",
    "Long paragraphs in the options no longer run into the next one after you pick a theme with larger letters.",
    "Item names in their quality colors are readable on every theme: on light pages they are inked darker, on dark themes dim colors are lifted so they read on cards too.",
    "Ledger Book captions and small lines use a darker ink, and the HUD bar uses the theme's own colors.",
    "Highlighted buttons (such as Sales and 30 days) take the new theme's color right away when you switch themes.",
    "The HUD's shaped corners no longer show dark squares, and the selected sidebar icon is no longer a black box on solid tabs.",
    "Ledger's own fonts are loaded at login, so the first theme switch shows them right away.",
  } },
  { "1.4.0", "Selling smarter", {
    { "bag", "Sell list", "Everything in your characters' bags and banks, sorted into auction house or vendor, with what you get after the cut. Soulbound copies go to the vendor part. Items tab > Sell list, or /loa sell." },
    { "gavel", "Your auctions", "Every auction you post and how it ended, with the time left on the ones that are up. An auction counts as sold as soon as the game tells you, with its gold marked as waiting in the mail." },
    { "chart", "Insights", "How many items you posted and sold, how fast, the deposits you lose, and which auction length works best, per item. On the Sales tab, next to Your auctions." },
    { "note", "Item history on tooltips", "Looted and sold counts, your average sale and your auctions." },
    { "up", "Price trends", "Today's price against the last 30 days, with a hint when it is a good time to sell." },
    { "vendor", "Vendor deals", "Merchant items that sell for more on the auction house glow green, with a line in chat (Prices page)." },
    "Clear your posting history or the price history on the Data page.",
  } },
  { "1.3.1", "Goal notes and alerts", {
    { "note", "Goal notes", "Write a note on a gold goal, such as Dual spec, in the Goals tab or with /loa goal 50 Dual spec. Click the note under a goal to change it." },
    { "spark", "Goal reached", "Reaching a goal now pops up at the top of the screen with a sound, like the big drop alert, as well as the line in chat. Turn the sound off under Tracking > Alerts." },
  } },
  { "1.3.0", "Guides beta", {
    { "map", "Guides (beta)", "A new Guides tab. Start a guide and its route, node filter and watched items are set up and a farm session starts; stop it and your result is saved under the guide, so every guide shows measured gold per hour at today's prices." },
    { "pick", "Starter gathering guides", "For every ore and herb zone with enough known spawn points. Make your own from a farm session (Farms tab), and share guides and results with other players as a line of text." },
    { "star", "Watch items", "Items on the HUD bar, with an optional target: Alt-click an item in the ledger window, or /loa track." },
    { "spark", "Big drop alert", "An alert when something valuable drops, and your best drop of the session." },
    { "clock", "Farm targets", "Set gold or time for a farm session and get an alert when you reach it." },
    { "leaf", "Value per gather", "For every node type, on the Gathering tab and on pin tooltips." },
    { "flight", "Route stats", "Laps, lap times and gold per hour on each route you follow." },
  } },
  { "1.2.0", "Goals, flips and export", {
    { "star", "Gold goals", "Set a gold target for all characters or one, with an optional deadline. The Goals tab shows progress, your pace and when you will get there." },
    { "trade", "Flips", "Items bought on the auction house and sold there again are matched, with the profit per flip and the gold tied up in unsold buys." },
    { "box", "CSV export", "Copy your ledger, sales, flips, sessions, farms, runs or net worth into a spreadsheet, from Data > Export or /loa export." },
  } },
  { "1.1.0", "Farm sessions", {
    { "spark", "New look", "The ledger window has the same design as the options window, with the tabs in a sidebar." },
    { "leaf", "Farm sessions", "Farms only count while a farm session is running. Start and stop it at the bottom of the ledger window, with /loa farm, a key binding, or Shift-click on the gold-per-hour bar." },
    { "globe", "Minimap", "Node pins fade out when you are close, so the Find Minerals or Find Herbs dot is easy to see. Set the distance under Map Pins." },
  }, {
    "Trainer costs are no longer filed under Mail.",
  } },
  { "1.0.0", "First release", {
    { "star", "First public release", "Ledger of Azeroth for WoW Forever." },
    { "coins", "Gold ledger", "Income and spending by source, with profit per day, week, month and lifetime. Gold moved between your own characters is not counted as profit." },
    { "clock", "Sessions and farming", "Gold and XP per hour, loot value, a summary and history of your sessions, automatic pauses, and your best farms by zone." },
    { "anvil", "Crafting and alts", "Craft or sell raw, weighed against your farming gold per hour, profession cooldowns, data for every character, Send to alts at the mailbox, item search across characters and the Wealth tab." },
    { "pick", "Gathering", "Node pins on the world map and minimap with about 40,000 known spawns, a node filter, and farming routes you can share as text." },
    { "more", "Also", "The Runs, Combat and Stats tabs, the sell hint on item tooltips, the HUD bar, the minimap button, key bindings and the guided tour." },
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
-- One card per version: the version and its title, then each note with its
-- icon, name and text, then the fixes. Used by the What's New page and the
-- popup. card:Fill(entry, width) returns the height.
---------------------------------------------------------------------------
function News.NewCard(parent)
  local W, C = UI.W, UI.C
  local f = C.Card(parent)
  f.ver = W.Text(f, 18, 1, 1, 1)
  f.ver:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -14)
  f.title = W.Text(f, 13, 0.72, 0.72, 0.76)
  f.title:SetPoint("BOTTOMLEFT", f.ver, "BOTTOMRIGHT", 10, 1)
  f.tag = C.Tag(f)
  f.tag:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -15)
  f.line = C.Line(f)
  f.line:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -46)
  f.line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -46)
  f.fixCap = C.Label(f)
  f.notes = C.Pool(function()
    local n = {}
    n.box = C.IconBox(f, 26)
    n.name = W.Text(f, 13, 0.95, 0.95, 0.96)
    n.text = C.Para(f, 12, { 0.74, 0.74, 0.78 })
    n.dot = W.Flat(f, "ARTWORK", W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9)
    n.dot:SetSize(4, 4)
    n.Hide = function() n.box:Hide() n.name:Hide() n.text:Hide() n.dot:Hide() end
    return n
  end)
  function f.Fill(_, e, width)
    f:SetWidth(width)
    f.ver:SetText(e[1])
    f.title:SetText(e[2] or "")
    if e[1] == ns.VERSION then
      f.tag:Set("your version", W.ACCENT)
      f.tag:Show()
    else
      f.tag:Hide()
    end
    local pad, y, k = 16, 60, 0
    local textW = width - pad * 2 - 38
    for _, note in ipairs(e[3] or {}) do
      k = k + 1
      local n = f.notes(k)
      n.text:ClearAllPoints()
      if type(note) == "table" then
        n.box:ClearAllPoints()
        n.box:SetPoint("TOPLEFT", f, "TOPLEFT", pad, -y)
        n.box:SetIcon(note[1] or "star")
        n.box:Show()
        n.name:ClearAllPoints()
        n.name:SetPoint("TOPLEFT", f, "TOPLEFT", pad + 38, -(y + 1))
        n.name:SetWidth(textW)
        n.name:SetText(note[2] or "")
        n.name:Show()
        n.text:SetText(note[3] or "")
        n.text:SetPoint("TOPLEFT", f, "TOPLEFT", pad + 38, -(y + 19))
        n.text:Show()
        n.dot:Hide()
        y = y + math.max(26, 19 + n.text.Fit(textW)) + 14
      else
        n.box:Hide()
        n.name:Hide()
        n.dot:ClearAllPoints()
        n.dot:SetPoint("TOPLEFT", f, "TOPLEFT", pad + 11, -(y + 6))
        n.dot:Show()
        n.text:SetText(note)
        n.text:SetPoint("TOPLEFT", f, "TOPLEFT", pad + 38, -y)
        n.text:Show()
        y = y + n.text.Fit(textW) + 14
      end
    end
    local fixes = e[4] or {}
    if #fixes > 0 then
      f.fixCap:SetText(#fixes == 1 and "FIX" or "FIXES")
      f.fixCap:ClearAllPoints()
      f.fixCap:SetPoint("TOPLEFT", f, "TOPLEFT", pad, -(y + 2))
      f.fixCap:Show()
      y = y + 20
      for _, fix in ipairs(fixes) do
        k = k + 1
        local n = f.notes(k)
        n.box:Hide()
        n.name:Hide()
        n.dot:ClearAllPoints()
        n.dot:SetPoint("TOPLEFT", f, "TOPLEFT", pad + 11, -(y + 6))
        n.dot:Show()
        n.text:ClearAllPoints()
        n.text:SetText(fix)
        n.text:SetPoint("TOPLEFT", f, "TOPLEFT", pad + 38, -y)
        n.text:Show()
        y = y + n.text.Fit(textW) + 10
      end
    else
      f.fixCap:Hide()
    end
    for i = k + 1, #f.notes.list do f.notes.list[i].Hide() end
    local h = y + 2
    f:SetHeight(h)
    return h
  end
  return f
end

---------------------------------------------------------------------------
-- Popup
---------------------------------------------------------------------------
local WIDTH, MAX_BODY = 560, 430
local frame, cards, moreText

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
  ns.Theme.Adopt(frame.title)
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
  frame.scroll, frame.child = sf, child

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

function News.Show(seen)
  local list, more = News.Since(seen)
  if #list == 0 then return end
  if not frame then build() end
  frame.title:SetText("What's new in Ledger of Azeroth " .. list[1][1])
  cards = cards or UI.C.Pool(function() return News.NewCard(frame.child) end)
  local y, width = 0, WIDTH - 36
  for i, e in ipairs(list) do
    local card = cards(i)
    card:ClearAllPoints()
    card:SetPoint("TOPLEFT", frame.child, "TOPLEFT", 0, -y)
    y = y + card:Fill(e, width) + 10
    card:Show()
  end
  cards.HideFrom(#list + 1)
  if not moreText then
    moreText = UI.W.Text(frame.child, 11, 0.6, 0.6, 0.64)
    moreText:SetText("Older versions are on the What's New page.")
  end
  moreText:ClearAllPoints()
  moreText:SetPoint("TOPLEFT", frame.child, "TOPLEFT", 2, -y)
  moreText:SetShown(more)
  if more then y = y + 18 else y = y - 10 end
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
  ns.After(6, tryShow)
end)
