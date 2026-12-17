-- Main window: stat cards on top, tabs, and a scrolling list per tab.
local _, ns = ...
local UI = ns.UI
local MW = {}
ns.MainWindow = MW

local WIDTH, HEIGHT, ROW_H = 960, 620, 24
local MIN_W, MIN_H = 860, 590
-- Same layout as the options window: a sidebar on the left, a big title
-- with a subtitle, then the content.
local SIDEBAR = 180
local LEFT, RIGHT = SIDEBAR + 16, 16 -- content margins
local TOP = 146                      -- first pixel under the stat cards
local FOOT = 56
local win, list, tabs, cards
local activeTab = "Session"
-- Tabs in the sidebar, grouped by topic and A-Z inside each group.
local TAB_GROUPS = {
  { "Money", { "Goals", "Profit", "Stats", "Wealth" } },
  { "Farming", { "Farms", "Gathering", "Guides", "Loot", "Session" } },
  { "Selling", { "Crafting", "Flips", "Items", "Sales" } },
  { "Adventure", { "Combat", "Runs" } },
}
local TAB_ORDER = {}
for _, g in ipairs(TAB_GROUPS) do for _, t in ipairs(g[2]) do TAB_ORDER[#TAB_ORDER + 1] = t end end
local builders = {}
MW.builders = builders -- the rows of each tab (also used by the tests)
-- Tabs drawn as cards instead of rows (UI/StatsView.lua, UI/WealthView.lua):
-- view:Build(frame) once, then view:Render(width) lays it out and returns
-- the height.
MW.views = {}
-- name, icon, subtitle (shown under the title)
local NAV = {
  Session = { "Interface\\Icons\\INV_Misc_PocketWatch_01", "Your play session: gold, loot value and XP per hour." },
  Loot = { "Interface\\Icons\\INV_Misc_Bag_08", "Everything you looted this session, by value." },
  Profit = { "Interface\\Icons\\INV_Misc_Coin_01", "Income and spending by source, per day, week and month." },
  Stats = { "Interface\\Icons\\INV_Misc_Book_11", "Lifetime totals, records and your WoW statistics." },
  Wealth = { "Interface\\Icons\\INV_Misc_Coin_17", "Gold and item value on every character." },
  Goals = { "Interface\\Icons\\Ability_Marksmanship", "Gold targets, how far along you are and when you will get there." },
  Flips = { "Interface\\Icons\\INV_Misc_Coin_04", "Items bought on the auction house and sold there again." },
  Items = { "Interface\\Icons\\INV_Box_01", "Search bags and banks on all characters, ask for items, and what to sell where." },
  Sales = { "Interface\\Icons\\INV_Scroll_03", "Your sales, your auctions, and what sells and how fast." },
  Farms = { "Interface\\Icons\\Trade_Herbalism", "Gold per hour by zone, from the farm sessions you start." },
  Guides = { "Interface\\Icons\\INV_Misc_Map_01", "Where to farm, measured in gold per hour at today's prices. Beta." },
  Runs = { "Interface\\Icons\\INV_Misc_Key_03", "Dungeons, raids and battlegrounds, with loot per boss." },
  Gathering = { "Interface\\Icons\\Trade_Mining", "Nodes gathered and skinning by zone." },
  Crafting = { "Interface\\Icons\\Trade_BlackSmithing", "Craft, sell raw, or farm instead." },
  Combat = { "Interface\\Icons\\INV_Sword_27", "PvP matches and PvE numbers." },
}

---------------------------------------------------------------------------
-- Row data helpers
---------------------------------------------------------------------------
local function plus() return "|TInterface\\Buttons\\UI-PlusButton-Up:14:14:0:0|t " end
local function minus() return "|TInterface\\Buttons\\UI-MinusButton-Up:14:14:0:0|t " end
local function header(text) return { header = true, left = text } end
local function row(left, right, icon, link) return { left = left, right = right, icon = icon, link = link } end
local function itemRow(link, qty, extra)
  local name, _, _, _, _, _, _, _, _, icon = ns.GetItemInfo(link)
  local value, source = ns.Prices.Value(link, qty)
  local right = ns.FormatMoney(value) .. (source and ("  |cff777777" .. source .. "|r") or "")
  return row((link or name or "?") .. "  |cffaaaaaax" .. qty .. "|r" .. (extra or ""), right, icon, link)
end

local function sortedItems(items)
  local arr = {}
  for _, it in pairs(items) do arr[#arr + 1] = { link = it.link, qty = it.qty, value = (ns.Prices.Value(it.link, it.qty)) } end
  table.sort(arr, function(a, b) return a.value > b.value end)
  return arr
end

---------------------------------------------------------------------------
-- Tabs
---------------------------------------------------------------------------



-- Combat: PvP matches and PvE numbers from WoW's statistics.


-- Items: search every character's bags and bank, and the wanted list.
local itemSearch, itemOpen = "", {}
MW.SetItemSearch = function(t) itemSearch = (t or ""):lower() end
-- Sell list mode: on, only the viewed character, open rows, kept list shown.
local sellUI = { on = false, mine = false, open = {}, showKept = false }
MW.sellUI = sellUI

-- One item of the sell list, and its details when opened.
local function sellRow(out, e, keptList)
  local key = e.key or e.id
  local open = sellUI.open[key]
  local tag = ""
  if e.bound then
    tag = "  |cff888888soulbound|r"
  elseif not keptList and e.verdict ~= "vendor" then
    local change = ns.Trends and ns.Trends.Get(e.id, e.link)
    if change and change >= ns.Trends.HIGH then tag = "  |cff40ff40high price|r"
    elseif e.verdict == "close" then tag = "  |cffffd040small gain|r" end
  end
  local d = row((open and minus() or plus()) .. e.name .. tag, nil, e.icon, e.link)
  d.cols = { false, tostring(e.qty), ns.FormatMoney(e.unit, e.unit >= 10000), ns.FormatMoney(e.total, true) }
  d.onToggle = function() sellUI.open[key] = not open end
  out[#out + 1] = d
  if not open then return end
  if e.bound then
    out[#out + 1] = row("      |cff888888Soulbound copies: only a vendor buys them. Unbound ones are listed for the auction house.|r", "")
  end
  for _, b in ipairs(e.by) do
    local parts = {}
    if b.bags > 0 then parts[#parts + 1] = b.bags .. " in bags" end
    if b.bank > 0 then parts[#parts + 1] = b.bank .. " in the bank" end
    out[#out + 1] = row("      " .. ns.CharLabel(b.key) .. (b.key == ns.charKey and " |cff777777(you)|r" or ""), table.concat(parts, ", "))
  end
  local H = ns.SellHint
  if e.verdict ~= "vendor" then
    out[#out + 1] = row("      |cff888888Auction, after the " .. math.floor(H.Cut() * 100 + 0.5) .. "% cut|r", ns.FormatMoney(e.unit) .. " each")
    if e.deposit and e.deposit > 0 then
      out[#out + 1] = row("      |cff888888Deposit for " .. H.Hours() .. " hours (lost if it does not sell)|r", ns.FormatMoney(e.deposit) .. " each")
    end
  end
  out[#out + 1] = row("      |cff888888Vendor|r", (e.vendor and e.vendor > 0) and (ns.FormatMoney(e.vendor) .. " each") or "no vendor price")
  for _, l in ipairs(ns.History and ns.History.Lines(e.id, e.link) or {}) do
    -- (the auction price trend means nothing for what only a vendor buys)
    if not (e.verdict == "vendor" and l[1] == "Price trend") then
      out[#out + 1] = row("      |cff888888" .. l[1] .. "|r", l[2])
    end
  end
  local a = row(keptList and "      Put it back on the sell list" or "      Keep this item  |cff777777(hide it from the sell list)|r", "")
  a.action = true
  a.onToggle = function() ns.SellList.Keep(e.id, not keptList) sellUI.open[key] = nil end
  out[#out + 1] = a
end

local function sellListRows()
  local out = {}
  local who = sellUI.mine and ns.ViewKey() or nil
  local data = ns.SellList.Build(who)
  local filter = itemSearch or ""
  local function pick(list)
    if filter == "" then return list end
    local t = {}
    for _, e in ipairs(list) do if e.name:lower():find(filter, 1, true) then t[#t + 1] = e end end
    return t
  end
  local ah, vendor, kept = pick(data.ah), pick(data.vendor), pick(data.kept)
  out[#out + 1] = header("Sell list |cff777777(" .. (who and ns.CharLabel(who) or "all characters") .. ", bags and banks)|r")
  if #data.ah + #data.vendor + #data.kept == 0 then
    out[#out + 1] = row("|cff888888Nothing to sell found. Log in on each character, and open its bank once, so Ledger knows what it holds.|r", "")
  else
    local function items(n) return n == 1 and "1 item" or (n .. " items") end
    out[#out + 1] = row("Auction house |cff777777(" .. items(#data.ah) .. ", after the cut)|r", ns.FormatMoney(data.totalAH, true))
    out[#out + 1] = row("Vendor |cff777777(" .. items(#data.vendor) .. ")|r", ns.FormatMoney(data.totalVendor, true))
  end
  if data.loading > 0 then
    out[#out + 1] = row("|cff888888" .. data.loading .. " items are still loading from the game. They show in a moment.|r", "")
  end
  local LIMIT = 150
  if #ah > 0 then
    out[#out + 1] = { header = true, left = "Sell on the auction house", cols = { false, "Count", "Each", "You get" } }
    for i = 1, math.min(#ah, LIMIT) do sellRow(out, ah[i]) end
  end
  if #vendor > 0 then
    out[#out + 1] = { header = true, left = "Sell to a vendor", cols = { false, "Count", "Each", "You get" } }
    for i = 1, math.min(#vendor, LIMIT) do sellRow(out, vendor[i]) end
  end
  if #kept > 0 then
    local t = row((sellUI.showKept and minus() or plus()) .. "Kept items |cff777777(" .. #kept .. ", hidden from the sell list)|r", "")
    t.onToggle = function() sellUI.showKept = not sellUI.showKept end
    out[#out + 1] = t
    if sellUI.showKept then
      for i = 1, math.min(#kept, LIMIT) do sellRow(out, kept[i], true) end
    end
  end
  return out
end
StaticPopupDialogs["LEDGEROFAZEROTH_WANT"] = {
  text = "How many %s do you want on this character? Your other characters will mail exactly that many from the Send to alts panel. 0 removes it.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 6,
  OnAccept = function(self, id)
    local box = self.editBox or self.EditBox
    local n = tonumber(box and box:GetText() or "")
    if n then ns.Inventory.Want(id, n) end
  end,
  EditBoxOnEnterPressed = function(self, id)
    local n = tonumber(self:GetText() or "")
    if n then ns.Inventory.Want(id, n) end
    self:GetParent():Hide()
  end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
builders.Items = function()
  if sellUI.on then return sellListRows() end
  local out, Inv = {}, ns.Inventory
  local wants = Inv.Wants()
  if #wants > 0 then
    out[#out + 1] = { header = true, left = "Wanted |cff777777(mailed from the Send to alts panel; click to remove)|r", cols = { false, false, "Missing", "Who has it" } }
    for _, w in ipairs(wants) do
      local link = ns.Prices.LinkFor(w.id)
      local who = {}
      for _, h in ipairs(Inv.WhoHas(w.id, w.key)) do who[#who + 1] = ns.CharLabel(h.key) .. " " .. h.n end
      local d = row(Inv.Name(w.id) .. " |cffaaaaaax" .. w.qty .. "|r |cff777777on|r " .. ns.CharLabel(w.key), nil,
        select(10, ns.GetItemInfo(w.id)), link)
      d.cols = { false, false, w.missing > 0 and tostring(w.missing) or "|cff40ff40on its way|r", #who > 0 and table.concat(who, ", ") or "|cffff8040nobody|r" }
      d.onToggle = function() Inv.Want(w.id, 0, w.key) end
      out[#out + 1] = d
    end
  end
  if #itemSearch < 2 then
    out[#out + 1] = header("Search your characters' items")
    out[#out + 1] = row("|cff888888Type at least 2 letters above. Every character's bags are searched, and the bank once you opened it on that character.|r", "")
    out[#out + 1] = row("|cff888888Click a result to see who has it and to ask for it on this character.|r", "")
    return out
  end
  local found = Inv.Search(itemSearch)
  out[#out + 1] = { header = true, left = #found .. " items found", cols = { false, false, "Characters", "Total" } }
  for i = 1, math.min(#found, 100) do
    local r = found[i]
    local open = itemOpen[r.id]
    local link = ns.Prices.LinkFor(r.id)
    local d = row((open and minus() or plus()) .. r.name, nil, select(10, ns.GetItemInfo(r.id)), link)
    d.cols = { false, false, tostring(#r.by), tostring(r.total) }
    d.onToggle = function() itemOpen[r.id] = not open end
    out[#out + 1] = d
    if open then
      for _, e in ipairs(r.by) do
        local parts = {}
        if e.bags > 0 then parts[#parts + 1] = e.bags .. " in bags" end
        if e.bank > 0 then parts[#parts + 1] = e.bank .. " in the bank" end
        out[#out + 1] = row("      " .. ns.CharLabel(e.key) .. (e.key == ns.charKey and " |cff777777(you)|r" or ""), table.concat(parts, ", "))
      end
      local ask = row("      |cff6fa8dcWant this on " .. ns.CharLabel(ns.charKey) .. "... (click)|r", "")
      ask.onToggle = function() StaticPopup_Show("LEDGEROFAZEROTH_WANT", r.name, nil, r.id) end
      out[#out + 1] = ask
    end
  end
  return out
end

-- Sales tab views: sales, your auctions, insights.
local salesUI = { mode = "sales" }
MW.salesUI = salesUI

local function auctionRows()
  local out, A, H = {}, ns.Auctions, ns.History
  local who = ns.ViewKey()
  local recs = A.List(who)
  local active, ended = {}, {}
  for _, r in ipairs(recs) do
    if r.status == "active" then active[#active + 1] = r else ended[#ended + 1] = r end
  end
  local function icon(r) return r.link and select(10, ns.GetItemInfo(r.link)) or nil end
  out[#out + 1] = { header = true, left = "Up now |cff777777(" .. #active .. ")|r", cols = { false, "Count", "Price each", "Time left" } }
  if #active == 0 then
    out[#out + 1] = row("|cff888888No auctions up. Post something at the auction house and it shows here.|r", "")
  end
  for i = 1, math.min(#active, 100) do
    local r = active[i]
    local d = row(r.link or r.name or "?", nil, icon(r), r.link)
    local left = A.EndOf(r) - time()
    d.cols = { false, r.left < r.qty and (r.left .. " of " .. r.qty) or tostring(r.qty), ns.FormatMoney(r.unit or 0, (r.unit or 0) >= 10000),
      left > 0 and H.Span(left) or "|cff888888ending|r" }
    out[#out + 1] = d
  end
  out[#out + 1] = { header = true, left = "Posting history |cff777777(newest first; mail = the gold waits in your mailbox)|r", cols = { false, "Count", "Price each", "Result" } }
  if #ended == 0 then
    out[#out + 1] = row("|cff888888Finished auctions show here: sold, expired or cancelled. Ledger counts the auctions you post from version 1.4.0 on.|r", "")
  end
  for i = 1, math.min(#ended, 200) do
    local r = ended[i]
    local d = row((r.link or r.name or "?") .. "  |cff777777" .. date("%b %d %H:%M", r.t) .. ", " .. (r.hours or "?") .. "h|r", nil, icon(r), r.link)
    d.cols = { false, tostring(r.qty), ns.FormatMoney(r.unit or 0, (r.unit or 0) >= 10000), A.ResultText(r) }
    out[#out + 1] = d
  end
  return out
end

local function insightRows()
  local out, A, H = {}, ns.Auctions, ns.History
  local who = ns.ViewKey()
  local all = A.List(who)
  if #all == 0 then
    out[#out + 1] = header("Auction insights")
    out[#out + 1] = row("|cff888888No auctions yet. Ledger learns from every auction you post from now on: how much sells, how fast, and the deposits you lose.|r", "")
    return out
  end
  local mStart = time({ year = tonumber(date("%Y")), month = tonumber(date("%m")), day = 1, hour = 0 })
  local function pct(rate) return rate and (math.floor(rate * 100 + 0.5) .. "%") or "-" end
  local function summary(label, recs)
    local s = A.Sum(recs)
    out[#out + 1] = header(label)
    out[#out + 1] = row("Auctions posted", s.posts .. (s.active > 0 and ("  |cff777777(" .. s.active .. " up now)|r") or ""))
    out[#out + 1] = row("Items posted / sold", s.qty .. " / " .. s.soldQty)
    out[#out + 1] = row("Sold |cff777777(share of the items in finished auctions)|r", pct(s.rate))
    out[#out + 1] = row("Sold / expired / cancelled", (s.sold or 0) .. " / " .. (s.expired or 0) .. " / " .. (s.cancelled or 0)
      .. (s.partly > 0 and ("  |cff777777(" .. s.partly .. " partly sold)|r") or ""))
    out[#out + 1] = row("Average time to sell", s.avgSecs and H.Span(s.avgSecs) or "-")
    out[#out + 1] = row("Earned, after the cut", ns.FormatMoney(s.net, true)
      .. (s.mail > 0 and ("  |cff777777(" .. ns.FormatMoney(s.mail, true) .. " of it waiting in the mail)|r") or ""))
    out[#out + 1] = row("Deposits lost" .. (s.fees > 0 and " and cancel fees" or ""), ns.FormatMoney(s.lost + s.fees))
  end
  summary("This month", A.List(who, mStart))
  summary("All time", all)
  local best = A.BestHours(all)
  out[#out + 1] = { header = true, left = "By auction length", cols = { false, "Auctions", "Sold", "Deposits lost" } }
  for _, b in ipairs(A.ByHours(all)) do
    local d = row(b.hours .. " hours" .. (best == b.hours and "  |cff40ff40works best for you|r" or ""), nil)
    d.cols = { false, tostring(b.sum.posts), pct(b.sum.rate), ns.FormatMoney(b.sum.lost + b.sum.fees, true) }
    out[#out + 1] = d
  end
  out[#out + 1] = { header = true, left = "By item |cff777777(most posted first; amounts are items)|r", cols = { "Posted", "Sold", "Sell time", "Lost" } }
  for i, e in ipairs(A.ByItem(all)) do
    if i > 60 then break end
    local s = e.sum
    local bh = A.BestHours(e.recs)
    local notes = {}
    if s.posts > 1 then notes[#notes + 1] = s.posts .. " auctions" end
    if bh then notes[#notes + 1] = "best: " .. bh .. "h" end
    local d = row((e.link or e.name or "?") .. (#notes > 0 and ("  |cff777777" .. table.concat(notes, ", ") .. "|r") or ""), nil,
      e.link and select(10, ns.GetItemInfo(e.link)) or nil, e.link)
    -- Sold: how many, and the share of what you posted (still-up auctions count as not sold yet).
    local sold = (s.soldQty > 0 or s.ended > 0) and (s.soldQty .. " |cff888888(" .. pct(s.qty > 0 and s.soldQty / s.qty or nil) .. ")|r") or "-"
    d.cols = { tostring(s.qty), sold, s.avgSecs and H.Span(s.avgSecs) or "-", ns.FormatMoney(s.lost + s.fees, true) }
    out[#out + 1] = d
  end
  return out
end

builders.Sales = function()
  if salesUI.mode == "auctions" then return auctionRows() end
  if salesUI.mode == "insights" then return insightRows() end
  local out = {}
  local monthStart = time({ year = tonumber(date("%Y")), month = tonumber(date("%m")), day = 1, hour = 0 })
  local function best(label, kind, since)
    local b = ns.Sales.Highest(kind, since)
    if b then
      local icon = b.link and select(10, ns.GetItemInfo(b.link))
      out[#out + 1] = row(label .. ": " .. (b.link or b.name) .. "  |cffaaaaaax" .. (b.qty or 1) .. "|r", ns.FormatMoney(b.gross), icon, b.link)
    else
      out[#out + 1] = row(label .. ": |cff888888none yet|r", "")
    end
  end
  out[#out + 1] = header("Highest sold item")
  best("Auction, this month", "auction", monthStart)
  best("Auction, all time", "auction")
  best("Vendor, all time", "vendor")
  out[#out + 1] = header("Sold this month, by item")
  local items = ns.Sales.ByItem(monthStart)
  if #items == 0 then out[#out + 1] = row("|cff888888Collect auction mail or sell to a vendor to see sales.|r", "") end
  for i = 1, math.min(#items, 80) do
    local r = items[i]
    local icon = r.link and select(10, ns.GetItemInfo(r.link))
    out[#out + 1] = row((r.link or r.name) .. "  |cffaaaaaax" .. r.qty .. "|r", ns.FormatMoney(r.gross), icon, r.link)
  end
  return out
end

---------------------------------------------------------------------------
-- Goals
---------------------------------------------------------------------------


---------------------------------------------------------------------------
-- Flips
---------------------------------------------------------------------------



-- Write or change the note on a gold goal (data = goal id). Empty clears it.
local function goalNoteBox(self) return self.editBox or self.EditBox end
StaticPopupDialogs["LEDGEROFAZEROTH_GOAL_NOTE"] = {
  text = "Note for this gold goal, e.g. Dual spec. Leave it empty to remove the note.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 40,
  OnShow = function(self)
    local goal = ns.Goals.Get(self.data)
    local b = goalNoteBox(self)
    if b then b:SetText(goal and goal.note or "") b:HighlightText() end
  end,
  OnAccept = function(self)
    local b = goalNoteBox(self)
    ns.Goals.SetNote(self.data, b and b:GetText() or "")
  end,
  EditBoxOnEnterPressed = function(self)
    local popup = self:GetParent()
    ns.Goals.SetNote(popup.data, self:GetText() or "")
    popup:Hide()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

StaticPopupDialogs["LEDGEROFAZEROTH_FARM_TARGET"] = {
  text = "Target for this farm session: gold (200 or 200g) or time (45m, 1h30m). Type off to clear it.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 12,
  OnAccept = function(self)
    local b = self.editBox or self.EditBox
    local _, msg = ns.Tracker.SetFarmTarget(b and b:GetText() or "")
    ns.Print(msg)
    MW.Refresh()
  end,
  EditBoxOnEnterPressed = function(self)
    local _, msg = ns.Tracker.SetFarmTarget(self:GetText() or "")
    ns.Print(msg)
    self:GetParent():Hide()
    MW.Refresh()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Guides (beta)
---------------------------------------------------------------------------
local guideOpen = {}
local guideUI = { search = "", fits = true }
MW.guideFilter = guideUI
MW.guideOpen = guideOpen




-- Crafting tab state: search text, profession filter, collapsed groups.
local craft = { search = "", profession = "All", onlyGood = false, allChars = false, collapsed = {} }
MW.craftFilter = craft

local function showPerHour() return ns.db.settings.craftShowPerHour end
-- Columns fill from the right; with "Per hour" hidden the first slot is empty.
local function craftHeaderCols()
  if showPerHour() then return { "Time", "Per hour", "Extra", "Verdict" } end
  return { false, "Time", "Extra", "Verdict" }
end

local function craftMatches(e)
  if craft.profession ~= "All" and (e.profession or "Other") ~= craft.profession then return false end
  if craft.onlyGood and e.verdict ~= "craft" then return false end
  if craft.search ~= "" then
    local name = (ns.GetItemInfo(e.outLink)) or e.name or ""
    local hay = (name .. " " .. (e.name or "")):lower()
    if not hay:find(craft.search, 1, true) then return false end
  end
  return true
end

local function craftCols(e, secs, gain)
  local perHour = e.gph > 0 and (ns.FormatMoney(e.gph, true) .. "/h") or "|cff777777-|r"
  local timeText = secs and ns.FormatDuration(secs) or (string.format("%.1fs", e.secs) .. (e.measured and "" or "|cff777777*|r"))
  timeText = "|cffaaaaaa" .. timeText .. "|r"
  if not showPerHour() then return { false, timeText, UI.SignedMoney(gain or e.gain), ns.Crafting.VERDICT[e.verdict] } end
  return { timeText, perHour, UI.SignedMoney(gain or e.gain), ns.Crafting.VERDICT[e.verdict] }
end

local function names(keys, except)
  local t = {}
  for _, k in ipairs(keys or {}) do if k ~= except then t[#t + 1] = ns.CharLabel(k) end end
  return table.concat(t, ", ")
end

builders.Crafting = function()
  local C, out = ns.Crafting, {}
  local all = C.List(craft.allChars and "*" or nil)
  -- Professions for the filter chips.
  local profs, seen = {}, {}
  for _, e in ipairs(all) do
    local p = e.profession or "Other"
    if not seen[p] then seen[p] = true profs[#profs + 1] = p end
  end
  table.sort(profs)
  MW.SetCraftProfessions(profs)

  local bench, from = C.Benchmark()
  if bench then
    out[#out + 1] = row("Crafting must beat |cff777777(" .. from .. ")|r", ns.FormatMoney(bench, true) .. "/h")
  else
    out[#out + 1] = { notice = true, icon = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
      left = "|cffffc040No farming gold per hour to compare with yet.|r |cffffffffFarm for 10 minutes, or set a target in Options > Tracking.|r", right = "" }
  end
  out[#out + 1] = { big = true, right = "",
    left = "|cffffd040*|r cast time until measured    |cffff6060!|r a mat has no price    Values are after the " ..
      ((ns.db.settings.ahNeutral and 15) or 5) .. "% auction house cut" }
  local s = C.session
  if s.crafts > 0 then
    out[#out + 1] = row(s.crafts .. " crafts this session |cff777777(" .. ns.FormatDuration(s.secs) .. ")|r",
      UI.SignedMoney(s.gain) .. " |cff777777vs raw" .. (showPerHour() and (", " .. ns.FormatMoney(s.secs > 0 and s.gain * 3600 / s.secs or 0, true) .. "/h") or "") .. "|r")
  end
  -- Profession cooldowns of every character.
  local cds = ns.Cooldowns and ns.Cooldowns.List() or {}
  if #cds > 0 then
    local open = not craft.collapsed.__cooldowns
    out[#out + 1] = { header = true, toggle = "__cooldowns",
      left = (open and minus() or plus()) .. "Cooldowns |cff777777(" .. #cds .. ", all characters)|r" }
    if open then
      for _, e in ipairs(cds) do out[#out + 1] = row(e.name .. " |cff6fa8dc" .. ns.CharLabel(e.key) .. "|r", ns.Cooldowns.LeftText(e.left)) end
    end
  end
  -- Who has which profession (every character the addon knows).
  if craft.allChars then
    out[#out + 1] = header("Your characters' professions")
    local any = false
    local keys = {}
    for k, c in pairs(ns.db.chars) do if not c.legacy then keys[#keys + 1] = k end end
    table.sort(keys)
    for _, k in ipairs(keys) do
      local c, t = ns.db.chars[k], {}
      for _, p in ipairs(c.professions or {}) do
        t[#t + 1] = p.name .. ((p.level and p.max) and (" |cff777777" .. p.level .. "/" .. p.max .. "|r") or "")
      end
      if #t > 0 then any = true out[#out + 1] = row(ns.CharLabel(k), table.concat(t, ", ")) end
    end
    if not any then out[#out + 1] = row("|cff888888Log in on each character once to see its professions.|r", "") end
  end
  if #all == 0 then
    out[#out + 1] = row(craft.allChars and "|cff888888Open a profession window on a character to load its recipes.|r"
      or "|cff888888Open a profession window on this character to load its recipes. Use \"All characters\" to see your alts' crafts.|r", "")
    return out
  end

  local list = {}
  for _, e in ipairs(all) do if craftMatches(e) then list[#list + 1] = e end end
  if #list == 0 then
    out[#out + 1] = row("|cff888888No crafts match.|r", "")
    return out
  end

  -- Ready from your bags (worth crafting only).
  local bags = {}
  for _, e in ipairs(list) do if e.canMake > 0 and e.verdict ~= "raw" then bags[#bags + 1] = e end end
  if #bags > 0 then
    local key = "__bags"
    local open = not craft.collapsed[key]
    out[#out + 1] = { header = true, left = (open and minus() or plus()) .. "Ready from your bags |cff777777(" .. #bags .. ")|r",
      cols = craftHeaderCols(), toggle = key }
    if open then
      table.sort(bags, function(a, b) return a.batchGain > b.batchGain end)
      for _, e in ipairs(bags) do
        local d = row(e.outLink .. " |cffaaaaaax" .. e.canMake .. "|r", nil, select(10, ns.GetItemInfo(e.outLink)), e.outLink)
        d.cols = craftCols(e, e.batchSecs, e.batchGain)
        out[#out + 1] = d
      end
    end
  end

  -- One group per profession.
  local groups, order = {}, {}
  for _, e in ipairs(list) do
    local p = e.profession or "Other"
    if not groups[p] then groups[p] = {} order[#order + 1] = p end
    table.insert(groups[p], e)
  end
  table.sort(order)
  for _, p in ipairs(order) do
    local g = groups[p]
    local good = 0
    for _, e in ipairs(g) do if e.verdict == "craft" then good = good + 1 end end
    local open = not craft.collapsed[p] or craft.search ~= ""
    -- Who can craft these: everyone with the profession; on a recipe line
    -- only when not all of them know it.
    local who = C.WhoHas(p)
    local whoText = craft.allChars and names(who) or names(who, ns.ViewKey())
    whoText = whoText ~= "" and ((craft.allChars and " |cff6fa8dc" or " |cff777777also: |cff6fa8dc") .. whoText .. "|r") or ""
    out[#out + 1] = { header = true, cols = craftHeaderCols(), toggle = p,
      left = (open and minus() or plus()) .. p .. " |cff777777(" .. #g .. " recipes, " .. good .. " worth crafting)|r" .. whoText }
    if open then
      for _, e in ipairs(g) do
        local by = (craft.allChars and e.knownBy and #e.knownBy < #who) and ("  |cff6fa8dc" .. names(e.knownBy) .. "|r") or ""
        local d = row(e.outLink .. (e.missingPrice and " |cffff6060!|r" or "") .. by, nil, select(10, ns.GetItemInfo(e.outLink)), e.outLink)
        d.cols = craftCols(e)
        out[#out + 1] = d
      end
    end
  end
  return out
end

---------------------------------------------------------------------------
-- Frame construction
---------------------------------------------------------------------------
local rows = {}

local function getRow(i)
  if rows[i] then return rows[i] end
  local r = CreateFrame("Button", nil, list.child)
  r:SetHeight(ROW_H)
  r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
  r:SetPoint("RIGHT", list.child, "RIGHT", 0, 0)
  r.bg = r:CreateTexture(nil, "BACKGROUND")
  r.bg:SetAllPoints()
  r.bg:SetTexture("Interface\\Buttons\\WHITE8x8")
  -- Progress fill (gold goals).
  r.prog = r:CreateTexture(nil, "BORDER")
  r.prog:SetTexture("Interface\\Buttons\\WHITE8x8")
  r.prog:SetPoint("TOPLEFT", 0, -2)
  r.prog:SetPoint("BOTTOMLEFT", 0, 2)
  r.prog:Hide()
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(16, 16)
  r.icon:SetPoint("LEFT", 10, 0)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  r.left = UI.W.Text(r, 12)
  r.right = UI.W.Text(r, 12, 0.92, 0.92, 0.92, "RIGHT")
  r.right:SetPoint("RIGHT", -10, 0)
  r.left:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
  -- Optional right-aligned columns (Crafting tab).
  r.cols = {}
  local COL_W = { 46, 70, 70, 80 }
  local x = -10
  for c = 4, 1, -1 do
    local fs = UI.W.Text(r, 11, 0.92, 0.92, 0.92, "RIGHT")
    fs:SetWidth(COL_W[c])
    fs:SetPoint("RIGHT", x, 0)
    x = x - COL_W[c] - 8
    r.cols[c] = fs
  end
  r:SetScript("OnEnter", function(self)
    if not self.data or self.data.header then return end
    local c = UI.colors.bgHover
    self.bg:SetVertexColor(c[1], c[2], c[3], c[4])
    if self.data.link then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink(self.data.link)
      GameTooltip:Show()
    end
  end)
  r:SetScript("OnLeave", function(self)
    self.bg:SetVertexColor(unpack(self.baseColor or { 0, 0, 0, 0 }))
    GameTooltip:Hide()
  end)
  r:SetScript("OnClick", function(self)
    if self.data and self.data.link and IsAltKeyDown and IsAltKeyDown() and ns.Tracker then
      local id = ns.ItemIDFromLink(self.data.link)
      if id then
        local on = ns.Tracker.Toggle(id)
        if on ~= nil then ns.Print((on and "Watching " or "Stopped watching ") .. self.data.link .. (on and " on the HUD bar." or ".")) end
      end
      MW.Refresh()
      return
    end
    if self.data and self.data.onToggle then
      self.data.onToggle()
      MW.Refresh()
      return
    end
    if self.data and self.data.toggle then
      craft.collapsed[self.data.toggle] = not craft.collapsed[self.data.toggle]
      MW.Refresh()
      return
    end
    if self.data and self.data.link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.data.link) end
  end)
  rows[i] = r
  return r
end

-- The rows run to the right edge, in line with the cards. The scrollbar
-- only shows, and only takes its room, when the list is longer than the
-- window.
local function fitList(contentHeight)
  -- Worked out from the window size: the list's own height is not known
  -- yet on the first frame.
  local space = (win:GetHeight() or HEIGHT) - (MW.listTop or TOP) - FOOT - 6
  local overflow = contentHeight > space + 1
  local room = overflow and 22 or 0
  list:SetPoint("BOTTOMRIGHT", -(RIGHT + room), FOOT + 6)
  list.child:SetWidth(math.max((win:GetWidth() or WIDTH) - LEFT - RIGHT - room, 1))
  local bar = list.ScrollBar
  if type(bar) == "table" and bar.SetShown then bar:SetShown(overflow) end
  if not overflow then list:SetVerticalScroll(0) end
end

-- A card tab: rows hidden, its frame laid out at the list's width. The
-- scrollbar takes room only when the cards are taller than the window.
local function renderView(view)
  for i = 1, #rows do rows[i]:Hide() end
  if not view.frame then
    view.frame = CreateFrame("Frame", nil, list.child)
    view:Build(view.frame)
  end
  for _, v in pairs(MW.views) do if v ~= view and v.frame then v.frame:Hide() end end
  local f = view.frame
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", list.child, "TOPLEFT", 0, 0)
  f:Show()
  local full = math.max((win:GetWidth() or WIDTH) - LEFT - RIGHT, 1)
  local space = (win:GetHeight() or HEIGHT) - (MW.listTop or TOP) - FOOT - 6
  local room = view.room or 0
  local h = view:Render(full - room)
  local need = h > space + 1 and 22 or 0
  if need ~= room then
    view.room = need
    h = view:Render(full - need)
  end
  f:SetSize(full - need, math.max(h, 1))
  list.child:SetHeight(math.max(h, 1))
  fitList(h)
end

local function renderCards()
  -- Stat cards
  local S = ns.Session
  local today, week, month = ns.Ledger.Totals("day"), ns.Ledger.Totals("week"), ns.Ledger.Totals("month")
  cards[1].value:SetText(ns.FormatCoins(S.GoldPerHour(), true) .. "|cff8d8d96/h|r")
  cards[2].value:SetText(UI.SignedCoins(today.net))
  cards[3].value:SetText(UI.SignedCoins(week.net))
  cards[4].value:SetText(UI.SignedCoins(month.net))
  cards[5].value:SetText(UI.SignedCoins(ns.Ledger.Totals("all").net))
end

local function render()
  if not win or not win:IsShown() then return end
  if win.pause then win.pause.text:SetText(ns.Session.paused and "Resume" or "Pause") end
  if win.farm then
    local on = ns.Segments.Farming()
    win.farm.text:SetText(on and "Stop farm session" or "Start farm session")
    local A = UI.W.ACCENT
    if on then win.farm:SetBackdropBorderColor(0.4, 0.87, 0.4, 0.9) else win.farm:SetBackdropBorderColor(A[1], A[2], A[3], 0.8) end
  end
  if win.charPick and win.charPick.Refresh then win.charPick.Refresh() end
  renderCards()
  local view = MW.views[activeTab]
  if view then renderView(view) return end
  for _, v in pairs(MW.views) do if v.frame then v.frame:Hide() end end
  local data = builders[activeTab]()
  local stripe = 0
  for i, d in ipairs(data) do
    local r = getRow(i)
    r.data = d
    r:Show()
    local A = UI.W.ACCENT
    if d.header then
      -- Section header: accent text on a slightly lighter band.
      UI.W.Font(r.left, 12)
      r.left:SetTextColor(A[1], A[2], A[3])
      r.left:SetPoint("LEFT", 10, 0)
      r.icon:Hide()
      r.baseColor = { 1, 1, 1, 0.07 }
      stripe = 0
    else
      stripe = stripe + 1
      UI.W.Font(r.left, (d.notice or d.big) and 13 or 12)
      if d.notice or d.action then r.left:SetTextColor(A[1], A[2], A[3]) else r.left:SetTextColor(0.92, 0.92, 0.92) end
      if d.icon then
        r.icon:SetTexture(d.icon) r.icon:Show()
        r.left:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
      else
        r.icon:Hide()
        r.left:SetPoint("LEFT", 12, 0)
      end
      r.baseColor = d.notice and { 1, 0.65, 0.1, 0.16 } or (stripe % 2 == 1) and { 1, 1, 1, 0.035 } or { 1, 1, 1, 0.02 }
    end
    r.bg:SetVertexColor(unpack(r.baseColor))
    if d.bar then
      local A = UI.W.ACCENT
      local width = (list.child:GetWidth() or 0)
      r.prog:SetWidth(math.max(width * math.min(math.max(d.bar, 0), 1), 1))
      if d.barDone then r.prog:SetVertexColor(0.4, 0.87, 0.4, 0.3) else r.prog:SetVertexColor(A[1], A[2], A[3], 0.3) end
      r.prog:Show()
    else
      r.prog:Hide()
    end
    r.left:SetText(d.left or "")
    r.right:SetText(d.right or "")
    if d.cols then
      local first
      for c = 1, 4 do
        if d.cols[c] then
          r.cols[c]:SetText(d.cols[c])
          if d.header then r.cols[c]:SetTextColor(0.62, 0.62, 0.66) else r.cols[c]:SetTextColor(0.92, 0.92, 0.92) end
          r.cols[c]:Show()
          first = first or r.cols[c]
        else
          r.cols[c]:Hide()
        end
      end
      r.left:SetPoint("RIGHT", first or r.right, "LEFT", -8, 0)
    else
      for c = 1, 4 do r.cols[c]:Hide() end
      r.left:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
    end
  end
  for i = #data + 1, #rows do rows[i]:Hide() end
  list.child:SetHeight(math.max(#data * ROW_H, 1))
  fitList(#data * ROW_H)
end
MW.Refresh = render

local function selectTab(name)
  activeTab = name
  for _, t in ipairs(tabs) do
    local on = t.name == name
    t.sel:SetShown(on)
    t.bar:SetShown(on)
    t.text:SetTextColor(on and 1 or 0.82, on and 1 or 0.82, on and 1 or 0.84)
  end
  if win.title then
    win.title:SetText(name)
    win.subtitle:SetText(NAV[name] and NAV[name][2] or "")
  end
  local isCraft = name == "Crafting"
  if MW.toolbar then MW.toolbar:SetShown(isCraft) end
  local tbH = MW.toolbarH or 26
  local isItems = name == "Items"
  local isGoals = name == "Goals"
  local isGuides = name == "Guides"
  local isSales = name == "Sales"
  if MW.itemBar then MW.itemBar:SetShown(isItems) end
  if MW.salesBar then MW.salesBar:SetShown(isSales) end
  if MW.goalBar then MW.goalBar:SetShown(isGoals) end
  if MW.guideBar then MW.guideBar:SetShown(isGuides) end
  MW.listTop = TOP + (isCraft and (tbH + 8) or (isItems or isGoals or isGuides or isSales) and (26 + 8) or 0)
  list:SetPoint("TOPLEFT", LEFT, -MW.listTop)
  list:SetVerticalScroll(0)
  render()
end

-- A toggle chip for the bars above a list.
local function paintChip(c, on)
  local W = UI.W
  if on then
    c:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
    c:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
    c.text:SetTextColor(1, 0.9, 0.7)
  else
    c:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
    c:SetBackdropBorderColor(1, 1, 1, 0.14)
    c.text:SetTextColor(0.75, 0.75, 0.75)
  end
end
local function barChip(parent, label, onClick)
  local W = UI.W
  local c = CreateFrame("Button", nil, parent)
  c:SetHeight(26)
  W.Box(c, 0.6)
  c.text = W.Text(c, 11, 0.75, 0.75, 0.75, "CENTER")
  c.text:SetPoint("CENTER")
  c.text:SetText(label)
  c:SetWidth(math.max((tonumber((c.text:GetStringWidth())) or 60) + 22, 60))
  c:SetScript("OnClick", onClick)
  paintChip(c, false)
  return c
end

local function build()
  win = CreateFrame("Frame", "LedgerOfAzerothWindow", UIParent, "BackdropTemplate")
  local W = UI.W
  local size = ns.db.winSize
  win:SetSize(math.max(size and size[1] or WIDTH, MIN_W), math.max(size and size[2] or HEIGHT, MIN_H))
  win:SetFrameStrata("HIGH")
  win:SetToplevel(true)
  W.Box(win, 0.97)
  win:SetBackdropColor(0.055, 0.055, 0.065, 0.97)
  win:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.35)
  UI.MakeMovable(win, "winPos")
  UI.RestorePos(win, "winPos", { "CENTER", "CENTER", 0, 40 })
  tinsert(UISpecialFrames, "LedgerOfAzerothWindow") -- Escape closes it

  -- Sidebar: logo, then one button per tab.
  local side = W.Flat(win, "BACKGROUND", 0.03, 0.03, 0.04, 0.85)
  side:SetPoint("TOPLEFT", 1, -1)
  side:SetPoint("BOTTOMLEFT", 1, 1)
  side:SetWidth(SIDEBAR)
  local sideLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  sideLine:SetWidth(1)
  sideLine:SetPoint("TOPLEFT", SIDEBAR, -1)
  sideLine:SetPoint("BOTTOMLEFT", SIDEBAR, 1)
  local logo = win:CreateTexture(nil, "ARTWORK")
  logo:SetSize(40, 40)
  logo:SetPoint("TOPLEFT", 16, -16)
  logo:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  local l1 = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  l1:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -2)
  l1:SetText("Ledger of")
  local l2 = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  l2:SetPoint("TOPLEFT", l1, "BOTTOMLEFT", 0, -2)
  l2:SetText("Azeroth")
  local sideTop = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  sideTop:SetHeight(1)
  sideTop:SetPoint("TOPLEFT", 1, -72)
  sideTop:SetWidth(SIDEBAR - 1)

  tabs = {}
  local ty = 78
  local i = 0
  for _, grp in ipairs(TAB_GROUPS) do
   local gl = W.Text(win, 9, 0.5, 0.5, 0.55)
   gl:SetPoint("TOPLEFT", 20, -(ty + 6))
   gl:SetText(grp[1]:upper())
   ty = ty + 20
   for _, name in ipairs(grp[2]) do
    i = i + 1
    local b = CreateFrame("Button", nil, win)
    b.name = name
    b:SetSize(SIDEBAR - 1, 26)
    b:SetPoint("TOPLEFT", 1, -ty)
    ty = ty + 27
    b.sel = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.06) b.sel:SetAllPoints()
    b.hl = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.03) b.hl:SetAllPoints() b.hl:Hide()
    b.bar = W.Flat(b, "ARTWORK", W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 1)
    b.bar:SetWidth(3) b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT")
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetSize(18, 18)
    ic:SetPoint("LEFT", 20, 0)
    ic:SetTexture(NAV[name][1])
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ic:SetDesaturated(true)
    ic:SetAlpha(0.85)
    b.text = W.Text(b, 13)
    b.text:SetPoint("LEFT", ic, "RIGHT", 12, 0)
    b.text:SetText(name)
    if name == "Guides" then
      local beta = W.Text(b, 9, 0.6, 0.6, 0.65)
      beta:SetPoint("LEFT", b.text, "RIGHT", 6, 0)
      beta:SetText("BETA")
    end
    b:SetScript("OnEnter", function(self) self.hl:Show() end)
    b:SetScript("OnLeave", function(self) self.hl:Hide() end)
    b:SetScript("OnClick", function() selectTab(name) end)
    tabs[i] = b
   end
  end
  local version = ns.VERSION
  local ver = W.Text(win, 10, 0.5, 0.5, 0.55)
  ver:SetPoint("BOTTOMLEFT", 16, 12)
  ver:SetText("v" .. (version or "?"))

  -- Header: tab name, what the tab shows, and the window controls.
  win.title = W.Text(win, 24, 1, 1, 1)
  win.title:SetPoint("TOPLEFT", SIDEBAR + 20, -20)
  win.subtitle = W.Text(win, 12, 0.7, 0.7, 0.74)
  win.subtitle:SetPoint("TOPLEFT", win.title, "BOTTOMLEFT", 1, -6)
  local headLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  headLine:SetHeight(1)
  headLine:SetPoint("TOPLEFT", SIDEBAR + 1, -78)
  headLine:SetPoint("TOPRIGHT", -1, -78)

  local close = W.Button(win, 30, "X", function() win:Hide() end)
  close:SetPoint("TOPRIGHT", -14, -14)
  local gear = W.Button(win, 84, "Options", function() ns.Options.Open() end)
  gear:SetPoint("RIGHT", close, "LEFT", -6, 0)

  -- Which character's data the window shows.
  win.charPick = W.Dropdown(win, 200, ns.Data.Characters(), function() return ns.ViewKey() end, function(v)
    ns.db.settings.viewChar = (v ~= ns.charKey) and v or nil
    MW.Refresh()
  end)
  win.charPick:SetHeight(30)
  win.charPick:SetPoint("RIGHT", gear, "LEFT", -6, 0)
  win.charPick:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Character", 1, 0.82, 0)
    GameTooltip:AddLine("Every tab shows this character's data. Account totals and best farm cover all characters.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  win.charPick:SetScript("OnLeave", GameTooltip_Hide)

  -- Stat cards
  cards = {}
  local labels = { "Gold / hour", "Today", "This week", "This month", "Lifetime" }
  for i, label in ipairs(labels) do
    local c = CreateFrame("Frame", nil, win, "BackdropTemplate")
    c:SetHeight(48)
    W.Box(c, 0.5)
    c:SetBackdropColor(1, 1, 1, 0.03)
    c:SetBackdropBorderColor(1, 1, 1, 0.08)
    c.label = W.Text(c, 10, 0.62, 0.62, 0.66)
    c.label:SetPoint("TOPLEFT", 10, -8)
    c.label:SetText(label:upper())
    c.value = W.Text(c, 15, 1, 1, 1)
    c.value:SetPoint("BOTTOMLEFT", 10, 8)
    c.value:SetPoint("RIGHT", -6, 0)
    cards[i] = c
  end

  -- List
  list = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
  list:SetPoint("TOPLEFT", LEFT, -TOP)
  list:SetPoint("BOTTOMRIGHT", -RIGHT, FOOT + 6)
  list.child = CreateFrame("Frame", nil, list)
  list.child:SetSize(win:GetWidth() - LEFT - RIGHT, 1)
  list:SetScrollChild(list.child)

  -- Items tab: one search box.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.itemBar = bar
    local box = CreateFrame("EditBox", nil, bar)
    box:SetSize(280, 26)
    box:SetPoint("LEFT", 0, 0)
    UI.W.Box(box)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    local hint = UI.Text(box, "GameFontDisableSmall")
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText("Search items on all characters")
    box:SetScript("OnTextChanged", function(self)
      local t = self:GetText() or ""
      hint:SetShown(t == "")
      itemSearch = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
      render()
    end)
    box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    -- Sell list: what to sell where, for all characters or the one you view.
    local sellChip, mineChip
    local function paint()
      paintChip(sellChip, sellUI.on)
      paintChip(mineChip, sellUI.mine)
      mineChip:SetShown(sellUI.on)
      hint:SetText(sellUI.on and "Filter the sell list" or "Search items on all characters")
    end
    sellChip = barChip(bar, "Sell list", function() sellUI.on = not sellUI.on paint() render() end)
    sellChip:SetPoint("LEFT", box, "RIGHT", 8, 0)
    mineChip = barChip(bar, "This character only", function() sellUI.mine = not sellUI.mine paint() render() end)
    mineChip:SetPoint("LEFT", sellChip, "RIGHT", 6, 0)
    MW.SetSellList = function(on) sellUI.on = on and true or false paint() end
    paint()
  end

  -- Sales tab: sales, your auctions, insights.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.salesBar = bar
    local chips, prev = {}, nil
    local function paint() for mode, c in pairs(chips) do paintChip(c, salesUI.mode == mode) end end
    for _, m in ipairs({ { "sales", "Sales" }, { "auctions", "Your auctions" }, { "insights", "Insights" } }) do
      local c = barChip(bar, m[2], function() salesUI.mode = m[1] paint() list:SetVerticalScroll(0) render() end)
      if prev then c:SetPoint("LEFT", prev, "RIGHT", 6, 0) else c:SetPoint("LEFT", 0, 0) end
      chips[m[1]], prev = c, c
    end
    MW.SetSalesMode = function(mode) if chips[mode] then salesUI.mode = mode paint() end end
    paint()
  end

  -- Goals tab: gold amount, optional days, optional note, and two Add buttons.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.goalBar = bar
    local function input(width, hintText, anchor, isText)
      local box = CreateFrame("EditBox", nil, bar)
      box:SetSize(width, 26)
      if anchor then box:SetPoint("LEFT", anchor, "RIGHT", 6, 0) else box:SetPoint("LEFT", 0, 0) end
      W.Box(box)
      box:SetFontObject(GameFontHighlightSmall)
      box:SetTextInsets(8, 8, 0, 0)
      box:SetAutoFocus(false)
      if not isText and box.SetNumeric then box:SetNumeric(true) end
      if box.SetMaxLetters then box:SetMaxLetters(isText and ns.Goals.NOTE_LETTERS or 9) end
      local hint = W.Text(box, 11, 0.5, 0.5, 0.55)
      hint:SetPoint("LEFT", 8, 0)
      hint:SetPoint("RIGHT", -8, 0) -- cut with ... when the box is narrow
      hint:SetText(hintText)
      box:SetScript("OnTextChanged", function(self) hint:SetShown((self:GetText() or "") == "") end)
      box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
      box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
      box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
      box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
      return box
    end
    local amount = input(130, "Gold, e.g. 5000")
    local days = input(100, "Days (optional)", amount)
    local note = input(180, "Note (optional), e.g. Dual spec", days, true)
    MW.goalInputs = { amount = amount, days = days, note = note }
    local function add(scope)
      local n = tonumber(amount:GetText() or "")
      if not n or n <= 0 then ns.Print("Type the gold amount for the goal first.") return end
      ns.Goals.Add(n, scope, tonumber(days:GetText() or ""), note:GetText())
      amount:SetText("") days:SetText("") note:SetText("")
      amount:ClearFocus() days:ClearFocus() note:ClearFocus()
      render()
    end
    MW.AddGoal = add
    local all = W.Button(bar, 160, "Add for all characters", function() add("account") end, true)
    all:SetHeight(26)
    all:SetPoint("LEFT", note, "RIGHT", 6, 0)
    local mine = W.Button(bar, 160, "Add for this character", function() add(ns.charKey) end)
    mine:SetHeight(26)
    mine:SetPoint("LEFT", all, "RIGHT", 6, 0)
    -- The five controls share the row, so they always fit the window: the
    -- buttons fit their labels, the number boxes take a fixed share and the
    -- note gets the rest.
    function MW.LayoutGoalBar()
      local avail = (win:GetWidth() or WIDTH) - LEFT - RIGHT - 4 * 6
      local label = math.max(tonumber((all.text:GetStringWidth())) or 0, tonumber((mine.text:GetStringWidth())) or 0)
      local bw = math.floor(math.min(math.max(label + 24, 150), 190))
      local aw = math.floor(math.min(math.max(avail * 0.17, 90), 160))
      local dw = math.floor(math.min(math.max(avail * 0.13, 80), 120))
      local nw = math.floor(math.min(math.max(avail - aw - dw - 2 * bw, 80), 360))
      amount:SetWidth(aw) days:SetWidth(dw) note:SetWidth(nw) all:SetWidth(bw) mine:SetWidth(bw)
    end
    MW.LayoutGoalBar()
  end

  -- Guides tab: search, "fits this character", New guide, Import.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.guideBar = bar
    local box = CreateFrame("EditBox", nil, bar)
    box:SetSize(220, 26)
    box:SetPoint("LEFT", 0, 0)
    W.Box(box)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    local hint = W.Text(box, 11, 0.5, 0.5, 0.55)
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText("Search guides or zones")
    box:SetScript("OnTextChanged", function(self)
      local t = self:GetText() or ""
      hint:SetShown(t == "")
      guideUI.search = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
      render()
    end)
    box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
    box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
    local fits = CreateFrame("Button", nil, bar)
    fits:SetHeight(26)
    W.Box(fits, 0.6)
    fits.text = W.Text(fits, 11, 0.75, 0.75, 0.75, "CENTER")
    fits.text:SetPoint("CENTER")
    fits.text:SetText("Fits this character")
    fits:SetWidth((fits.text:GetStringWidth() or 100) + 22)
    fits:SetPoint("LEFT", box, "RIGHT", 8, 0)
    local function paint()
      if guideUI.fits then
        fits:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
        fits:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
        fits.text:SetTextColor(1, 0.9, 0.7)
      else
        fits:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
        fits:SetBackdropBorderColor(1, 1, 1, 0.14)
        fits.text:SetTextColor(0.75, 0.75, 0.75)
      end
    end
    fits:SetScript("OnClick", function() guideUI.fits = not guideUI.fits paint() render() end)
    paint()
    local import = W.Button(bar, 90, "Import", function() ns.GuideEditor.Import() end)
    import:SetHeight(26)
    import:SetPoint("RIGHT", 0, 0)
    local new = W.Button(bar, 110, "New guide", function()
      local map = C_Map and C_Map.GetBestMapForUnit and ns.Safe(C_Map.GetBestMapForUnit("player"))
      ns.GuideEditor.Open({ kind = "farm", map = map })
    end, true)
    new:SetHeight(26)
    new:SetPoint("RIGHT", import, "LEFT", -6, 0)
  end

  -- Crafting toolbar: search box, profession chips, "worth crafting" chip.
  local tb = CreateFrame("Frame", nil, win)
  tb:SetPoint("TOPLEFT", LEFT, -TOP)
  tb:SetPoint("TOPRIGHT", -RIGHT, -TOP)
  tb:SetHeight(26)
  tb:Hide()
  MW.toolbar = tb
  local search = CreateFrame("EditBox", nil, tb)
  search:SetSize(170, 26)
  search:SetPoint("LEFT", 0, 0)
  W.Box(search)
  search:SetFontObject(GameFontHighlightSmall)
  search:SetTextInsets(22, 8, 0, 0)
  search:SetAutoFocus(false)
  local mag = search:CreateTexture(nil, "OVERLAY")
  mag:SetSize(12, 12)
  mag:SetPoint("LEFT", 6, 0)
  mag:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
  mag:SetVertexColor(0.7, 0.7, 0.7)
  local hintText = UI.Text(search, "GameFontDisableSmall")
  hintText:SetPoint("LEFT", 22, 0)
  hintText:SetText("Search crafts")
  search:SetScript("OnTextChanged", function(self)
    local t = self:GetText() or ""
    hintText:SetShown(t == "")
    craft.search = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
    render()
  end)
  search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  search:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
  search:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)

  local chips, chipKey = {}, nil
  local function styleChip(c, on)
    if on then
      c:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
      c:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
      c.text:SetTextColor(1, 0.9, 0.7)
    else
      c:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
      c:SetBackdropBorderColor(1, 1, 1, 0.14)
      c.text:SetTextColor(0.75, 0.75, 0.75)
    end
  end
  local function chip(label, onClick)
    local c = CreateFrame("Button", nil, tb)
    c:SetHeight(26)
    W.Box(c, 0.6)
    c.text = W.Text(c, 11, 0.75, 0.75, 0.75, "CENTER")
    c.text:SetPoint("CENTER")
    c.text:SetText(label)
    c:SetWidth(math.max((c.text:GetStringWidth() or 40) + 18, 40))
    c:SetScript("OnClick", onClick)
    return c
  end
  local good = chip("Worth crafting", function(self)
    craft.onlyGood = not craft.onlyGood
    styleChip(self, craft.onlyGood)
    render()
  end)
  styleChip(good, false)
  local everyone = chip("All characters", function(self)
    craft.allChars = not craft.allChars
    styleChip(self, craft.allChars)
    render()
  end)
  styleChip(everyone, false)

  -- Flow layout: search box, then chips; wrap to a new line when full.
  local function layoutToolbar()
    local width = win:GetWidth() - LEFT - RIGHT
    local items = { search }
    for _, c in ipairs(chips) do items[#items + 1] = c end
    items[#items + 1] = good
    items[#items + 1] = everyone
    local x, y = 0, 0
    for i, f in ipairs(items) do
      local w = f:GetWidth()
      if i > 1 and x + w > width then x, y = 0, y - 30 end
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", tb, "TOPLEFT", x, y)
      x = x + w + (i == 1 and 8 or 4)
    end
    MW.toolbarH = -y + 26
    tb:SetHeight(MW.toolbarH)
    if activeTab == "Crafting" then MW.listTop = TOP + MW.toolbarH + 8 list:SetPoint("TOPLEFT", LEFT, -MW.listTop) end
  end
  MW.LayoutToolbar = layoutToolbar

  function MW.SetCraftProfessions(profs)
    local key = table.concat(profs, "|")
    if key == chipKey then
      for _, c in ipairs(chips) do styleChip(c, c.value == craft.profession) end
      return
    end
    chipKey = key
    for _, c in ipairs(chips) do c:Hide() end
    wipe(chips)
    local values = { "All" }
    for _, p in ipairs(profs) do values[#values + 1] = p end
    local prev
    for _, v in ipairs(values) do
      local c = chip(v, function(self) craft.profession = self.value render() end)
      c.value = v
      prev = c
      chips[#chips + 1] = c
    end
    local known = {}
    for _, p in ipairs(profs) do known[p] = true end
    if craft.profession ~= "All" and not known[craft.profession] then craft.profession = "All" end
    for _, c in ipairs(chips) do styleChip(c, c.value == craft.profession) end
    layoutToolbar()
  end

  -- Footer
  local footLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  footLine:SetHeight(1)
  footLine:SetPoint("BOTTOMLEFT", SIDEBAR + 1, FOOT)
  footLine:SetPoint("BOTTOMRIGHT", -1, FOOT)
  local reset = W.Button(win, 120, "New session", function() ns.Session.Reset() render() end)
  reset:SetPoint("BOTTOMLEFT", LEFT, 13)
  local pause = W.Button(win, 100, "Pause", function() ns.Session.TogglePause() render() end)
  pause:SetPoint("LEFT", reset, "RIGHT", 6, 0)
  win.pause = pause
  -- Only time inside a farm session counts toward the Farms tab.
  local farm = W.Button(win, 160, "Start farm session", function() ns.Segments.ToggleFarm() render() end, true)
  farm:SetPoint("LEFT", pause, "RIGHT", 6, 0)
  win.farm = farm
  farm:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Farm session", 1, 0.82, 0)
    GameTooltip:AddLine("Start one when you begin farming and stop it when you are done. Only that time and loot count toward your farms and best farm, so questing and leveling stay out of it.", 1, 1, 1, true)
    GameTooltip:AddLine("Your normal session keeps running either way.", 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end)
  farm:HookScript("OnLeave", GameTooltip_Hide)
  local hint = W.Text(win, 11, 0.5, 0.5, 0.55, "RIGHT")
  local prices = {}
  if ns.Prices.HasTSM() then prices[#prices + 1] = "TSM" end
  if ns.Prices.HasAuctionator() then prices[#prices + 1] = "Auctionator" end
  hint:SetText((#prices > 0 and ("Prices: " .. table.concat(prices, ", ")) or "Prices: vendor only") .. "   /loa help")

  -- Resizing: drag the bottom-right corner.
  local function layoutCards()
    local cardW = (win:GetWidth() - LEFT - RIGHT - (#cards - 1) * 8) / #cards
    for i, c in ipairs(cards) do
      c:SetWidth(cardW)
      c:ClearAllPoints()
      c:SetPoint("TOPLEFT", LEFT + (i - 1) * (cardW + 8), -88)
    end
  end
  win:SetResizable(true)
  if win.SetResizeBounds then win:SetResizeBounds(MIN_W, MIN_H, 1600, 1200)
  elseif win.SetMinResize then win:SetMinResize(MIN_W, MIN_H) win:SetMaxResize(1600, 1200) end
  local grip = CreateFrame("Button", nil, win)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    win:StopMovingOrSizing()
    ns.db.winSize = { math.floor(win:GetWidth() + 0.5), math.floor(win:GetHeight() + 0.5) }
    local point, _, rel, x, y = win:GetPoint()
    ns.db.winPos = { point, rel, x, y }
    render()
  end)
  grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Drag to resize", 1, 0.82, 0)
    GameTooltip:AddLine("Right-click to reset the size", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", GameTooltip_Hide)
  grip:RegisterForClicks("RightButtonUp")
  grip:SetScript("OnClick", function()
    ns.db.winSize = nil
    win:SetSize(WIDTH, HEIGHT)
  end)
  win:SetScript("OnSizeChanged", function()
    layoutCards()
    if MW.views[activeTab] and win:IsShown() then render() else fitList(list.child:GetHeight() or 0) end
    MW.LayoutGoalBar()
    layoutToolbar()
  end)
  layoutCards()
  layoutToolbar()
  hint:ClearAllPoints()
  hint:SetPoint("BOTTOMRIGHT", -26, 22)

  win:SetScript("OnShow", render)
  win:Hide()
  selectTab(activeTab)
end

function MW.Toggle()
  if not win then build() end
  win:SetShown(not win:IsShown())
end

function MW.Show(tab)
  if not win then build() end
  win:Show()
  if tab then selectTab(tab) end
end

-- Keep the window live without rebuilding on every event.
local dirty = false
local function markDirty() dirty = true end
for _, msg in ipairs({ "MONEY", "LOOT_ITEM", "XP", "SESSION_RESET", "SEGMENT_END", "SALE", "CRAFTED", "CRAFTING_UPDATED", "STATS_IMPORTED", "PVP_MATCH", "WEALTH", "SESSION_PAUSE", "INVENTORY", "COOLDOWNS", "GOALS", "FLIPS", "FARM_SESSION", "GUIDES", "TRACKER", "FARM_TARGET", "AUCTIONS", "SELLLIST", "TRENDS" }) do ns:Listen(msg, markDirty) end
ns:Listen("READY", function()
  C_Timer.NewTicker(1, function()
    if win and win:IsShown() and (dirty or activeTab == "Session") then dirty = false render() end
  end)
end)
