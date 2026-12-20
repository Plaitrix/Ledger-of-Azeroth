-- Items, Sales and Crafting tabs as cards. Items: the wanted list, item
-- search across characters and the sell list. Sales: best sales and sales
-- by item, your auctions, and auction insights. Crafting: what crafting
-- must beat, cooldowns, and recipes per profession with a verdict.
local _, ns = ...
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local GAP = 10
local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
local function plainLink(link) return type(link) == "string" and link:gsub("%[(.-)%]", "%1") or nil end
local function itemIcon(x) return x and select(10, ns.GetItemInfo(x)) or nil end
local function count(n, one, many) return n == 1 and ("1 " .. one) or (n .. " " .. (many or (one .. "s"))) end
local function each(c) return ns.FormatCoins(c or 0, (c or 0) >= 10000) end
local function perHour(copper) return ns.FormatCoins(copper, true) .. "|cff8d8d96/h|r" end
local DIM = C.Hex(C.DIM)
local function hint(text) return function(tt) tt:AddLine(text, 0.6, 0.6, 0.64, true) end end
local function byName(a, b) return (a.name or ""):lower() < (b.name or ""):lower() end

-- Who holds an item: "Name 5, Other 3", the first few only.
local function holders(by, max)
  local t = {}
  for i, b in ipairs(by or {}) do
    if i > (max or 3) then t[#t + 1] = "+" .. (#by - (max or 3)) .. " more" break end
    t[#t + 1] = ns.CharLabel(b.key) .. " " .. (b.n or ((b.bags or 0) + (b.bank or 0)))
  end
  return table.concat(t, ", ")
end
local function holderRows(by)
  local rows = {}
  for _, b in ipairs(by or {}) do
    rows[#rows + 1] = { icon = "person", iconColor = b.key == ns.charKey and C.GOLD or nil,
      name = ns.CharLabel(b.key) .. (b.key == ns.charKey and ("  " .. DIM .. "you|r") or ""),
      vals = { b.bags > 0 and tostring(b.bags) or "-", b.bank > 0 and tostring(b.bank) or "-" } }
  end
  return rows
end

-- A plain card with an icon, a title and a paragraph, for empty states.
local function noteCard(parent)
  local f = C.Card(parent)
  f.box = C.IconBox(f, 30)
  f.box:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -14)
  f.title = W.Text(f, 14, 1, 1, 1)
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 54, -14)
  f.text = C.Para(f, 12, C.SUB)
  f.text:SetPoint("TOPLEFT", f, "TOPLEFT", 54, -34)
  function f.Set(_, width, icon, title, text)
    f:SetWidth(width)
    f.box:SetIcon(icon)
    f.title:SetText(title)
    f.title:SetWidth(width - 70)
    f.text:SetText(text or "")
    local h = math.max(34 + f.text.Fit(width - 70) + 14, 58)
    f:SetHeight(h)
    return h
  end
  return f
end

-- A detail card: an icon box, a caption, a title, a Close button, then
-- whatever the caller lays out from y = 60.
local function detailCard(parent, onClose)
  local d = C.Card(parent)
  d.box = C.IconBox(d, 30)
  d.box:SetPoint("TOPLEFT", d, "TOPLEFT", 14, -14)
  d.cap = C.Label(d)
  d.cap:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -14)
  d.title = W.Text(d, 15, 1, 1, 1)
  d.title:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -28)
  d.close = W.Button(d, 70, "Close", onClose)
  d.close:SetHeight(24)
  d.close:SetPoint("TOPRIGHT", d, "TOPRIGHT", -14, -14)
  return d
end

local function cardButton(parent, width, text, onClick, accent)
  local b = W.Button(parent, width, text, onClick, accent)
  b:SetHeight(26)
  return b
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
local It = {}
MW.views.Items = It
local itemUI = MW.itemUI
local sellUI = MW.sellUI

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

function It:Build(f)
  self.f = f
  self.wants = C.List(f)
  self.note = noteCard(f)
  self.found = C.List(f)
  -- Picked search result: who has it, and ask for it here.
  local d = detailCard(f, function() itemUI.open = nil MW.Refresh() end)
  self.detail = d
  d.list = C.List(d)
  d.want = cardButton(d, 220, "Want this on ...", function()
    if d.item then StaticPopup_Show("LEDGEROFAZEROTH_WANT", d.item.name, nil, d.item.id) end
  end, true)
  -- Sell list.
  self.strip = C.Strip(f, 4)
  self.ah = C.List(f)
  self.vendor = C.List(f)
  self.kept = C.List(f)
  local s = detailCard(f, function() sellUI.pick = nil MW.Refresh() end)
  self.sell = s
  s.minis = C.Minis(s, 4)
  s.text = C.Para(s, 11, C.SUB)
  s.where = C.List(s)
  s.info = C.List(s)
  s.keep = cardButton(s, 230, "Keep this item", function()
    local e = s.entry
    if e then ns.SellList.Keep(e.id, not s.isKept) sellUI.pick = nil MW.Refresh() end
  end)
end

local function hideAll(self, keep)
  for _, k in ipairs({ "wants", "note", "found", "detail", "strip", "ah", "vendor", "kept", "sell" }) do
    if not keep[k] then self[k]:Hide() end
  end
end

function It:ItemDetail(w, y, r)
  local f, d = self.f, self.detail
  place(d, f, 0, y)
  d:SetWidth(w)
  d.item = r
  if not d.box:SetGameIcon(itemIcon(r.id) or 134400) then d.box:SetIcon("bag") end
  d.cap:SetText(C.Caption("Item", { r.total .. " on " .. count(#r.by, "character") }))
  d.title:SetText(r.name)
  d.title:SetWidth(w - 54 - 100)
  place(d.list, d, 8, 60)
  local lh = d.list:Set(w - 16, { caption = "Who has it", cols = { { "Bags", 60 }, { "Bank", 60 } }, rows = holderRows(r.by) })
  d.want.text:SetText("Want this on " .. ns.CharLabel(ns.charKey) .. "...")
  place(d.want, d, 16, 60 + lh + 8)
  d.list:Show()
  local h = 60 + lh + 8 + 26 + 14
  d:SetHeight(h)
  d:Show()
  return h
end

function It:Render(w)
  if sellUI.on then return self:SellList(w) end
  hideAll(self, { wants = true, note = true, found = true, detail = true })
  local f, Inv = self.f, ns.Inventory
  local y = 0
  local wants = Inv.Wants()
  if #wants > 0 then
    local rows = {}
    for _, wt in ipairs(wants) do
      local who = Inv.WhoHas(wt.id, wt.key)
      local list = {}
      for _, h in ipairs(who) do list[#list + 1] = { key = h.key, n = h.n } end
      rows[#rows + 1] = { gameIcon = itemIcon(wt.id) or 134400, name = Inv.Name(wt.id) .. "  |cff9a9aa0x" .. wt.qty .. "|r",
        sub = "for " .. ns.CharLabel(wt.key) .. (wt.keep and (C.SEP .. "|cff6fa8ffkeep stocked|r") or "") .. C.SEP .. (#list > 0 and ("has it: " .. holders(list)) or "|cffff8040nobody has it|r"),
        vals = { wt.missing > 0 and tostring(wt.missing) or "|cff40ff40on its way|r" }, link = ns.Prices.LinkFor(wt.id),
        tip = hint("Right-click for options, such as to take it off the wanted list."),
        menu = { { sep = true }, { text = "Take it off the wanted list", fn = function() Inv.Want(wt.id, 0, wt.key) MW.Refresh() end } } }
    end
    table.sort(rows, byName)
    place(self.wants, f, 0, y)
    y = y + self.wants:Set(w, { caption = { "Wanted", { "mailed from the Send to alts panel" } }, note = "right-click to remove",
      cols = { { "Missing", 90 } }, rows = rows }) + GAP
    self.wants:Show()
  else
    self.wants:Hide()
  end

  local search = itemUI.search or ""
  if #search < 2 then
    self.found:Hide() self.detail:Hide()
    place(self.note, f, 0, y)
    y = y + self.note:Set(w, "search", "Search every character",
      "Type at least 2 letters above. Every character's bags are searched, and the bank once you opened it on that character. "
      .. "Click a result to see who has it and to ask for it on this character. Use Sell list to see what to sell and where.")
    self.note:Show()
    return y + 6
  end
  self.note:Hide()
  local found = {}
  for _, r in ipairs(Inv.Search(search)) do found[#found + 1] = r end
  table.sort(found, byName)
  local sel
  for _, r in ipairs(found) do if r.id == itemUI.open then sel = r end end
  if itemUI.open and not sel then itemUI.open = nil end
  if sel then y = y + self:ItemDetail(w, y, sel) + GAP else self.detail:Hide() end
  local rows = {}
  for i = 1, math.min(#found, 500) do
    local r = found[i]
    rows[#rows + 1] = { gameIcon = itemIcon(r.id) or 134400, iconColor = nil, name = r.name, sub = holders(r.by),
      vals = { tostring(#r.by), tostring(r.total) }, link = ns.Prices.LinkFor(r.id),
      onClick = function() itemUI.open = (itemUI.open ~= r.id) and r.id or nil MW.Refresh() end }
  end
  place(self.found, f, 0, y)
  y = y + self.found:Set(w, { caption = { "Found", { count(#found, "item") } }, note = #found > 100 and "the first 100, A to Z" or "click one for details",
    cols = { { "Characters", 76 }, { "Total", 60 } }, rows = rows, empty = "Nothing found on your characters." })
  self.found:Show()
  return y + 6
end

-- Sell list ----------------------------------------------------------------
local function sellTag(e, keptList)
  if e.bound then return DIM .. "soulbound|r" end
  if keptList or e.verdict == "vendor" then return nil end
  local change = ns.Trends and ns.Trends.Get(e.id, e.link)
  if change and change >= ns.Trends.HIGH then return "|cff40ff40high price|r" end
  if e.verdict == "close" then return "|cffffd040small gain|r" end
end

local function sellRows(list, keptList)
  local rows = {}
  for i = 1, math.min(#list, 600) do
    local e = list[i]
    local key = e.key or e.id
    local tag = sellTag(e, keptList)
    local by = {}
    for _, b in ipairs(e.by or {}) do by[#by + 1] = b end
    rows[#rows + 1] = { gameIcon = e.icon or 134400, name = e.name .. (tag and ("  " .. tag) or ""),
      sub = holders(by), vals = { tostring(e.qty), each(e.unit), ns.FormatCoins(e.total, true) }, link = e.link,
      onClick = function() sellUI.pick = (sellUI.pick ~= key) and key or nil MW.Refresh() end }
  end
  return rows
end

function It:SellDetail(w, y, e, keptList)
  local f, s = self.f, self.sell
  local H = ns.SellHint
  place(s, f, 0, y)
  s:SetWidth(w)
  s.entry, s.isKept = e, keptList and true or false
  if not s.box:SetGameIcon(e.icon or 134400) then s.box:SetIcon("bag") end
  s.cap:SetText(C.Caption(keptList and "Kept item" or (e.verdict == "vendor" and "Sell to a vendor" or "Sell on the auction house"),
    { e.qty .. " on " .. count(#(e.by or {}), "character") }))
  s.title:SetText(e.name)
  s.title:SetWidth(w - 54 - 100)
  local ah = e.verdict ~= "vendor"
  place(s.minis, s, 16, 60)
  s.minis:Set(w - 32, {
    { "Auction, each", ah and ns.FormatCoins(e.unit) or "-", "Auction house", "After the " .. math.floor(H.Cut() * 100 + 0.5) .. "% cut." },
    { "Deposit, " .. H.Hours() .. " hours", (ah and e.deposit and e.deposit > 0) and ns.FormatCoins(e.deposit) or "-", "Deposit", "Lost if it does not sell." },
    { "Vendor, each", (e.vendor and e.vendor > 0) and ns.FormatCoins(e.vendor) or "none" },
    { "You get", ns.FormatCoins(e.total, true) },
  })
  local yy = 60 + C.MINI_H + 8
  if e.bound then
    s.text:SetText("Soulbound copies: only a vendor buys them. Unbound ones are listed for the auction house.")
    place(s.text, s, 16, yy)
    yy = yy + s.text.Fit(w - 32) + 8
    s.text:Show()
  else
    s.text:Hide()
  end
  local info = {}
  for _, l in ipairs(ns.History and ns.History.Lines(e.id, e.link) or {}) do
    -- (the auction price trend means nothing for what only a vendor buys)
    if not (e.verdict == "vendor" and l[1] == "Price trend") then info[#info + 1] = { icon = "chart", name = l[1], vals = { l[2] } } end
  end
  local half = w >= 640
  local cw = half and math.floor((w - 16 - GAP) / 2) or (w - 16)
  place(s.where, s, 8, yy)
  local h1 = s.where:Set(cw, { caption = "Where", cols = { { "Bags", 50 }, { "Bank", 50 } }, rows = holderRows(e.by) })
  local h2
  if half then
    place(s.info, s, 8 + cw + GAP, yy)
    h2 = s.info:Set(w - 16 - cw - GAP, { caption = "History", cols = { { "", 150 } }, rows = info, empty = "Nothing learned about this item yet." })
    yy = yy + math.max(h1, h2) + 8
  else
    yy = yy + h1 + 8
    place(s.info, s, 8, yy)
    yy = yy + s.info:Set(cw, { caption = "History", cols = { { "", 150 } }, rows = info, empty = "Nothing learned about this item yet." }) + 8
  end
  s.where:Show() s.info:Show()
  s.keep.text:SetText(keptList and "Put it back on the sell list" or "Keep this item (hide it here)")
  place(s.keep, s, 16, yy)
  local h = yy + 26 + 14
  s:SetHeight(h)
  s:Show()
  return h
end

function It:SellList(w)
  hideAll(self, { strip = true, ah = true, vendor = true, kept = true, sell = true, note = true })
  local f = self.f
  local who = sellUI.mine and ns.ViewKey() or nil
  local data = ns.SellList.Build(who)
  local filter = itemUI.search or ""
  local function pick(list)
    local t = {}
    for _, e in ipairs(list) do if filter == "" or e.name:lower():find(filter, 1, true) then t[#t + 1] = e end end
    return t
  end
  local ah, vendor, kept = pick(data.ah), pick(data.vendor), pick(data.kept)
  self.strip:Set(w, {
    { "Sell list total", ns.FormatCoins(data.totalAH + data.totalVendor, true), who and ns.CharLabel(who) or "all characters, bags and banks" },
    { "Auction house", ns.FormatCoins(data.totalAH, true), count(#data.ah, "item") .. ", after the " .. math.floor(ns.SellHint.Cut() * 100 + 0.5) .. "% cut" },
    { "Vendor", ns.FormatCoins(data.totalVendor, true), count(#data.vendor, "item") },
    { "Kept", tostring(#data.kept), "hidden from the sell list" },
  })
  place(self.strip, f, 0, 0)
  self.strip:Show()
  local y = C.STRIP_H + GAP
  if #data.ah + #data.vendor + #data.kept == 0 then
    place(self.note, f, 0, y)
    y = y + self.note:Set(w, "cart", "Nothing to sell found",
      "Log in on each character, and open its bank once, so Ledger knows what it holds.") + GAP
    self.note:Show()
  else
    self.note:Hide()
  end
  -- The picked item, from any of the three lists.
  local sel, selKept
  for _, l in ipairs({ { ah }, { vendor }, { kept, true } }) do
    for _, e in ipairs(l[1]) do if (e.key or e.id) == sellUI.pick then sel, selKept = e, l[2] end end
  end
  if sellUI.pick and not sel then sellUI.pick = nil end
  if sel then y = y + self:SellDetail(w, y, sel, selKept) + GAP else self.sell:Hide() end
  local cols = { { "Count", 50 }, { "Each", 90 }, { "You get", 96 } }
  local loading = data.loading > 0 and (data.loading .. " items are still loading from the game. They show in a moment.") or nil
  place(self.ah, f, 0, y)
  y = y + self.ah:Set(w, { caption = { "Sell on the auction house", { count(#ah, "item") } }, note = #ah > 150 and "the first 150" or "click one for details",
    cols = cols, rows = sellRows(ah), empty = "Nothing here for the auction house.", foot = loading }) + GAP
  place(self.vendor, f, 0, y)
  y = y + self.vendor:Set(w, { caption = { "Sell to a vendor", { count(#vendor, "item") } }, note = #vendor > 150 and "the first 150" or nil,
    cols = cols, rows = sellRows(vendor), empty = "Nothing here for a vendor." }) + GAP
  self.ah:Show() self.vendor:Show()
  if #kept > 0 then
    place(self.kept, f, 0, y)
    y = y + self.kept:Set(w, { caption = { "Kept items", { count(#kept, "item") .. ", hidden from the sell list" } },
      note = sellUI.showKept and "click to fold" or "click to show",
      onCaption = function() sellUI.showKept = not sellUI.showKept MW.Refresh() end, collapsed = not sellUI.showKept,
      cols = cols, rows = sellRows(kept, true) }) + GAP
    self.kept:Show()
  else
    self.kept:Hide()
  end
  return y - GAP + 6
end

---------------------------------------------------------------------------
-- Sales
---------------------------------------------------------------------------
local Sa = {}
MW.views.Sales = Sa
local salesUI = MW.salesUI

local function monthStart() local d = date("*t") return time({ year = d.year, month = d.month, day = 1, hour = 0 }) end

function Sa:Build(f)
  self.f = f
  -- Sales
  self.strip = C.Strip(f, 3)
  self.tiles = {}
  for i = 1, 3 do self.tiles[i] = C.Tile(f) end
  self.byItem = C.Breakdown(f, C.GOLD)
  -- Your auctions
  self.aStrip = C.Strip(f, 4)
  self.up = C.List(f)
  self.hist = C.List(f)
  -- Insights
  self.caption = C.Label(f)
  self.period = C.Switch(f, { { "month", "This month" }, { "all", "All time" } }, function() return C.Period({ "month", "all" }, salesUI.period or "month") end,
    function(v) salesUI.period = v C.SetPeriod(v) MW.Refresh() end)
  self.iStrip = C.Strip(f, 5)
  self.hours = C.List(f)
  self.items = C.List(f)
  self.note = noteCard(f)
end

local GROUPS = {
  sales = { "strip", "byItem" },
  auctions = { "aStrip", "up", "hist" },
  insights = { "caption", "period", "iStrip", "hours", "items" },
}
local function showGroup(self, mode)
  for m, keys in pairs(GROUPS) do
    for _, k in ipairs(keys) do self[k]:SetShown(m == mode) end
  end
  for _, t in ipairs(self.tiles) do t:SetShown(mode == "sales") end
  self.note:Hide()
end

function Sa:Sales(w)
  local f = self.f
  local since = monthStart()
  local items = ns.Sales.ByItem(since)
  local gross, qty = 0, 0
  for _, r in ipairs(items) do gross, qty = gross + r.gross, qty + r.qty end
  self.strip:Set(w, {
    { "Sold this month", ns.FormatCoins(gross, true), "auction house and vendors" },
    { "Items sold", BreakUpLargeNumbers(qty), count(#items, "different item") },
    { "Biggest seller", items[1] and ns.FormatCoins(items[1].gross, true) or "-", items[1] and (plainLink(items[1].link) or items[1].name) or "no sales yet" },
  })
  place(self.strip, f, 0, 0)
  local y = C.STRIP_H + GAP
  local best = {
    { "Best auction, this month", "auction", since, "gavel" },
    { "Best auction, all time", "auction", nil, "star" },
    { "Best vendor sale", "vendor", nil, "vendor" },
  }
  local n = C.Columns(w, 200, GAP, 1, 3)
  local tw = math.floor((w - (n - 1) * GAP) / n)
  local rowsUsed = 0
  for i, b in ipairs(best) do
    local s = ns.Sales.Highest(b[2], b[3])
    local t = self.tiles[i]
    local col, row = (i - 1) % n, math.floor((i - 1) / n)
    rowsUsed = row + 1
    t:SetSize(i % n == 0 and (w - col * (tw + GAP)) or tw, C.TILE_H)
    place(t, f, col * (tw + GAP), y + row * (C.TILE_H + GAP))
    t:Set({ label = b[1], icon = b[4], value = s and ns.FormatCoins(s.gross, true) or "-",
      sub = s and ((plainLink(s.link) or s.name or "?") .. "  x" .. (s.qty or 1)) or "none yet",
      tip = s and s.link and function(tt) tt:SetHyperlink(s.link) end or nil })
  end
  y = y + rowsUsed * (C.TILE_H + GAP)
  local entries = {}
  for i = 1, math.min(#items, 40) do
    local r = items[i]
    entries[#entries + 1] = { gameIcon = itemIcon(r.link) or 134400, name = plainLink(r.link) or r.name, value = r.gross,
      side = "x" .. BreakUpLargeNumbers(r.qty), text = ns.FormatCoins(r.gross, true) }
  end
  place(self.byItem, f, 0, y)
  y = y + self.byItem:Set(w, { "Sold this month", { "by item" } }, ns.FormatCoins(gross, true), entries,
    "Collect auction mail or sell to a vendor to see sales.")
  return y + 6
end

function Sa:Auctions(w)
  local f, A, H = self.f, ns.Auctions, ns.History
  local recs = A.List(ns.ViewKey())
  local active, ended = {}, {}
  for _, r in ipairs(recs) do
    if r.status == "active" then active[#active + 1] = r else ended[#ended + 1] = r end
  end
  local listed, soon, sold = 0, 0, 0
  for _, r in ipairs(active) do
    listed = listed + (r.unit or 0) * (r.left or r.qty or 0)
    if A.EndOf(r) - time() < 7200 then soon = soon + 1 end
  end
  for _, r in ipairs(ended) do if r.status == "sold" then sold = sold + 1 end end
  self.aStrip:Set(w, {
    { "Up now", tostring(#active), count(#active, "auction") .. " at the auction house" },
    { "Listed value", ns.FormatCoins(listed, true), "before the cut" },
    { "Ending soon", tostring(soon), "within 2 hours" },
    { "Sold", tostring(sold), "of " .. count(#ended, "finished auction") },
  })
  place(self.aStrip, f, 0, 0)
  local y = C.STRIP_H + GAP
  local rows = {}
  for i = 1, math.min(#active, 500) do
    local r = active[i]
    local left = A.EndOf(r) - time()
    rows[#rows + 1] = { gameIcon = itemIcon(r.link) or 134400, name = plainLink(r.link) or r.name or "?",
      sub = "posted " .. date("%b %d %H:%M", r.t) .. C.SEP .. (r.hours or "?") .. " hours", link = r.link,
      vals = { r.left < r.qty and (r.left .. " of " .. r.qty) or tostring(r.qty), each(r.unit), left > 0 and H.Span(left) or (DIM .. "ending|r") } }
  end
  local cols = { { "Count", 60 }, { "Price each", 90 } }
  place(self.up, f, 0, y)
  y = y + self.up:Set(w, { caption = { "Up now", { count(#active, "auction") } }, cols = { cols[1], cols[2], { "Time left", 80 } }, rows = rows,
    empty = "No auctions up. Post something at the auction house and it shows here.", emptyIcon = "gavel" }) + GAP
  rows = {}
  for i = 1, math.min(#ended, 1000) do
    local r = ended[i]
    rows[#rows + 1] = { gameIcon = itemIcon(r.link) or 134400, name = plainLink(r.link) or r.name or "?",
      sub = date("%b %d %H:%M", r.t) .. C.SEP .. (r.hours or "?") .. " hours", link = r.link,
      vals = { tostring(r.qty), each(r.unit), A.ResultText(r) } }
  end
  place(self.hist, f, 0, y)
  y = y + self.hist:Set(w, { caption = { "Posting history", { "newest first" } }, note = "mail = the gold waits in your mailbox",
    cols = { cols[1], cols[2], { "Result", 130 } }, rows = rows,
    empty = "Finished auctions show here: sold, expired or cancelled. Ledger counts the auctions you post from version 1.4.0 on.", emptyIcon = "hourglass" })
  return y + 6
end

function Sa:Insights(w)
  local f, A, H = self.f, ns.Auctions, ns.History
  local who = ns.ViewKey()
  local p = C.Period({ "month", "all" }, salesUI.period or "month")
  local all = A.List(who)
  if #all == 0 then
    for _, k in ipairs(GROUPS.insights) do self[k]:Hide() end
    place(self.note, f, 0, 0)
    self.note:Show()
    return self.note:Set(w, "chart", "No auctions yet",
      "Ledger learns from every auction you post from now on: how much sells, how fast, and the deposits you lose.") + 6
  end
  local recs = p == "month" and A.List(who, monthStart()) or all
  self.period.Refresh()
  self.period:ClearAllPoints()
  self.period:SetPoint("TOPRIGHT", f, "TOPLEFT", w, 0)
  self.caption:SetText(C.Caption("Auctions", p == "month" and "This month" or "All time", ns.CharLabel(who)))
  place(self.caption, f, 2, 7)
  self.caption:SetWidth(math.max(w - (self.period.width or 200) - 12, 60))
  local y = 32
  local s = A.Sum(recs)
  local function pct(rate) return rate and (math.floor(rate * 100 + 0.5) .. "%") or "-" end
  self.iStrip:Set(w, {
    { "Posted", tostring(s.posts), s.active > 0 and (s.active .. " up now") or count(s.qty, "item") },
    { "Sold", pct(s.rate), s.soldQty .. " of " .. s.qty .. " items",
      tip = function(tt)
        tt:AddLine("Sold", 1, 0.82, 0)
        tt:AddLine("Share of the items in finished auctions that sold.", 1, 1, 1, true)
        tt:AddDoubleLine("Sold / expired / cancelled", (s.sold or 0) .. " / " .. (s.expired or 0) .. " / " .. (s.cancelled or 0), 0.8, 0.8, 0.8, 1, 1, 1)
        if s.partly > 0 then tt:AddDoubleLine("Partly sold", tostring(s.partly), 0.8, 0.8, 0.8, 1, 1, 1) end
      end },
    { "Time to sell", s.avgSecs and H.Span(s.avgSecs) or "-", "on average" },
    { "Earned", ns.FormatCoins(s.net, true), s.mail > 0 and (ns.FormatCoins(s.mail, true) .. " in the mail") or "after the cut" },
    { "Lost", ns.FormatCoins(s.lost + s.fees, true), s.fees > 0 and "deposits and cancel fees" or "deposits" },
  })
  place(self.iStrip, f, 0, y)
  y = y + C.STRIP_H + GAP
  local best = A.BestHours(recs)
  local rows = {}
  for _, b in ipairs(A.ByHours(recs)) do
    local top = best == b.hours
    rows[#rows + 1] = { icon = top and "star" or "clock", iconColor = top and C.GOLD or nil, name = b.hours .. " hours",
      sub = top and "|cff40ff40works best for you|r" or count(b.sum.qty, "item") .. " posted",
      vals = { tostring(b.sum.posts), pct(b.sum.rate), ns.FormatCoins(b.sum.lost + b.sum.fees, true) } }
  end
  place(self.hours, f, 0, y)
  y = y + self.hours:Set(w, { caption = "By auction length", cols = { { "Auctions", 64 }, { "Sold", 50 }, { "Lost", 90 } }, rows = rows,
    empty = "No auctions in this period." }) + GAP
  rows = {}
  for i, e in ipairs(A.ByItem(recs)) do
    if i > 500 then break end
    local si = e.sum
    local bh = A.BestHours(e.recs)
    local notes = { count(si.posts, "auction") }
    if bh then notes[#notes + 1] = "best: " .. bh .. "h" end
    local sold = (si.soldQty > 0 or si.ended > 0) and (si.soldQty .. " " .. DIM .. pct(si.qty > 0 and si.soldQty / si.qty or nil) .. "|r") or "-"
    rows[#rows + 1] = { gameIcon = itemIcon(e.link) or 134400, name = plainLink(e.link) or e.name or "?", sub = table.concat(notes, C.SEP),
      link = e.link, vals = { tostring(si.qty), sold, si.avgSecs and H.Span(si.avgSecs) or "-", ns.FormatCoins(si.lost + si.fees, true) } }
  end
  place(self.items, f, 0, y)
  y = y + self.items:Set(w, { caption = { "By item", { "most posted first" } }, note = "amounts are items",
    cols = { { "Posted", 56 }, { "Sold", 70 }, { "Sell time", 70 }, { "Lost", 80 } }, rows = rows, empty = "No auctions in this period." })
  return y + 6
end

function Sa:Render(w)
  local mode = salesUI.mode or "sales"
  showGroup(self, mode)
  if mode == "auctions" then return self:Auctions(w) end
  if mode == "insights" then return self:Insights(w) end
  return self:Sales(w)
end

---------------------------------------------------------------------------
-- Crafting
---------------------------------------------------------------------------
local Cr = {}
MW.views.Crafting = Cr
local craft = MW.craftFilter

local function showPerHour() return ns.db.settings.craftShowPerHour end
local function craftCols()
  if showPerHour() then return { { "Time", 56 }, { "Per hour", 84 }, { "Extra", 84 }, { "Verdict", 84 } } end
  return { { "Time", 56 }, { "Extra", 84 }, { "Verdict", 84 } }
end
local function craftVals(e, secs, gain)
  local timeText = secs and ns.FormatDuration(secs) or (string.format("%.1fs", e.secs) .. (e.measured and "" or "|cffffd040*|r"))
  timeText = "|cffaaaaaa" .. timeText .. "|r"
  local v = { timeText }
  if showPerHour() then v[#v + 1] = e.gph > 0 and perHour(e.gph) or (DIM .. "-|r") end
  v[#v + 1] = UI.SignedCoins(gain or e.gain, true)
  v[#v + 1] = ns.Crafting.VERDICT[e.verdict]
  return v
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
local function names(keys, except)
  local t = {}
  for _, k in ipairs(keys or {}) do if k ~= except then t[#t + 1] = ns.CharLabel(k) end end
  return table.concat(t, ", ")
end
local function craftRow(e, sub, vals, label)
  return { gameIcon = itemIcon(e.outLink) or 134400, name = (label or plainLink(e.outLink) or e.name or "?") .. (e.missingPrice and " |cffff6060!|r" or ""),
    sub = sub, vals = vals, link = e.outLink,
    tip = function(tt) tt:AddLine(" ") tt:AddLine(ns.Crafting.VerdictText(e), 1, 1, 1, true) end }
end

function Cr:Build(f)
  self.f = f
  local b = C.Card(f)
  self.bench = b
  b.box = C.IconBox(b, 30)
  b.box:SetPoint("TOPLEFT", b, "TOPLEFT", 14, -14)
  b.box:SetIcon("anvil")
  b.cap = C.Label(b)
  b.cap:SetPoint("TOPLEFT", b, "TOPLEFT", 54, -14)
  b.title = W.Text(b, 15, 1, 1, 1)
  b.title:SetPoint("TOPLEFT", b, "TOPLEFT", 54, -28)
  b.minis = C.Minis(b, 4)
  b.text = C.Para(b, 11, C.DIM)
  self.cds = C.List(f)
  self.profs = C.List(f)
  self.note = noteCard(f)
  self.bags = C.List(f)
  self.groups = C.Pool(function() return C.List(f) end)
end

function Cr:Bench(w)
  local b, Cf = self.bench, ns.Crafting
  place(b, self.f, 0, 0)
  b:SetWidth(w)
  local bench, from = Cf.Benchmark()
  if bench then
    b.cap:SetText(C.Caption("Crafting must beat", { from }))
    b.title:SetText(perHour(bench))
    b.box:SetIcon("anvil")
  else
    b.cap:SetText(C.Caption("Crafting must beat"))
    b.title:SetText("|cffffc040No farming gold per hour to compare with yet|r")
    b.box:SetIcon("hourglass", C.COST)
  end
  b.title:SetWidth(w - 70)
  local y = 54
  local s = Cf.session
  if s.crafts > 0 then
    place(b.minis, b, 54, y + 4)
    b.minis:Set(w - 54 - 16, {
      { "Crafts this session", tostring(s.crafts) },
      { "Time crafting", ns.FormatDuration(s.secs) },
      { "Extra vs raw mats", UI.SignedCoins(s.gain, true) },
      { "Per hour", showPerHour() and perHour(s.secs > 0 and s.gain * 3600 / s.secs or 0) or "-" },
    })
    b.minis:Show()
    y = y + 4 + C.MINI_H + 6
  else
    b.minis:Hide()
  end
  b.text:SetText((bench and "" or "Farm for 10 minutes in a farm session, or set a target in Options > Tracking. ")
    .. "|cffffd040*|r cast time until measured" .. C.SEP .. "|cffff6060!|r a mat has no price" .. C.SEP
    .. "Values are after the " .. ((ns.db.settings.ahNeutral and 15) or 5) .. "% auction house cut")
  place(b.text, b, 54, y)
  local h = y + b.text.Fit(w - 70) + 14
  b:SetHeight(h)
  return h
end

function Cr:Render(w)
  local f, Cf = self.f, ns.Crafting
  local all = Cf.List(craft.allChars and "*" or nil)
  local profs, seen = {}, {}
  for _, e in ipairs(all) do
    local p = e.profession or "Other"
    if not seen[p] then seen[p] = true profs[#profs + 1] = p end
  end
  table.sort(profs)
  MW.SetCraftProfessions(profs)
  local y = self:Bench(w) + GAP

  -- Profession cooldowns of every character, soonest first.
  local cds = ns.Cooldowns and ns.Cooldowns.List() or {}
  if #cds > 0 then
    local rows = {}
    for _, e in ipairs(cds) do
      rows[#rows + 1] = { icon = "hourglass", iconColor = (e.left or 0) <= 0 and C.KEPT or nil, name = e.name, sub = ns.CharLabel(e.key),
        vals = { ns.Cooldowns.LeftText(e.left) } }
    end
    local open = not craft.collapsed.__cooldowns
    place(self.cds, f, 0, y)
    y = y + self.cds:Set(w, { caption = { "Cooldowns", { count(#cds, "cooldown") .. ", all characters" } }, cols = { { "Ready", 110 } }, rows = rows,
      onCaption = function() craft.collapsed.__cooldowns = open and true or nil MW.Refresh() end, collapsed = not open }) + GAP
    self.cds:Show()
  else
    self.cds:Hide()
  end

  -- Who has which profession, A to Z.
  if craft.allChars then
    local rows = {}
    for k, c in pairs(ns.db.chars) do
      if not c.legacy then
        local t = {}
        for _, p in ipairs(c.professions or {}) do
          t[#t + 1] = p.name .. ((p.level and p.max) and (" " .. DIM .. p.level .. "/" .. p.max .. "|r") or "")
        end
        if #t > 0 then rows[#rows + 1] = { icon = "person", name = ns.CharLabel(k), sub = table.concat(t, C.SEP), sortKey = k } end
      end
    end
    table.sort(rows, function(a, b) return a.sortKey < b.sortKey end)
    place(self.profs, f, 0, y)
    y = y + self.profs:Set(w, { caption = "Your characters' professions", rows = rows, empty = "Log in on each character once to see its professions." }) + GAP
    self.profs:Show()
  else
    self.profs:Hide()
  end

  local list = {}
  for _, e in ipairs(all) do if craftMatches(e) then list[#list + 1] = e end end
  if #all == 0 or #list == 0 then
    self.bags:Hide()
    self.groups.HideFrom(1)
    place(self.note, f, 0, y)
    self.note:Show()
    if #all == 0 then
      y = y + self.note:Set(w, "anvil", "No recipes yet", craft.allChars and "Open a profession window on a character to load its recipes."
        or "Open a profession window on this character to load its recipes. Use All characters to see your alts' crafts.")
    else
      y = y + self.note:Set(w, "search", "No crafts match", "Try another profession, or turn off Worth crafting.")
    end
    return y + 6
  end
  self.note:Hide()

  -- Ready from your bags (worth crafting only), most gain first.
  local bags = {}
  for _, e in ipairs(list) do if e.canMake > 0 and e.verdict ~= "raw" then bags[#bags + 1] = e end end
  if #bags > 0 then
    table.sort(bags, function(a, b) return a.batchGain > b.batchGain end)
    local rows = {}
    for _, e in ipairs(bags) do
      rows[#rows + 1] = craftRow(e, "make " .. e.canMake .. " from the mats in your bags" .. C.SEP .. ns.FormatCoins(e.gain, true) .. " extra each",
        craftVals(e, e.batchSecs, e.batchGain), (plainLink(e.outLink) or e.name or "?") .. "  |cff9a9aa0x" .. e.canMake .. "|r")
    end
    local open = not craft.collapsed.__bags
    place(self.bags, f, 0, y)
    y = y + self.bags:Set(w, { caption = { "Ready from your bags", { count(#bags, "craft") } }, cols = craftCols(), rows = rows,
      onCaption = function() craft.collapsed.__bags = open and true or nil MW.Refresh() end, collapsed = not open }) + GAP
    self.bags:Show()
  else
    self.bags:Hide()
  end

  -- One card per profession, A to Z; inside, best verdict first.
  local groups, order = {}, {}
  for _, e in ipairs(list) do
    local p = e.profession or "Other"
    if not groups[p] then groups[p] = {} order[#order + 1] = p end
    table.insert(groups[p], e)
  end
  table.sort(order)
  for i, p in ipairs(order) do
    local g = groups[p]
    local good = 0
    for _, e in ipairs(g) do if e.verdict == "craft" then good = good + 1 end end
    local open = not craft.collapsed[p] or craft.search ~= ""
    local who = Cf.WhoHas(p)
    local rows = {}
    if open then
      for _, e in ipairs(g) do
        local sub = "makes " .. ns.FormatCoins(e.outValue, true) .. C.SEP .. "mats " .. ns.FormatCoins(e.raw, true)
        if craft.allChars and e.knownBy and #e.knownBy < #who then sub = sub .. C.SEP .. "|cff6fa8dc" .. names(e.knownBy) .. "|r" end
        rows[#rows + 1] = craftRow(e, sub, craftVals(e))
      end
    end
    local whoText = craft.allChars and names(who) or names(who, ns.ViewKey())
    local card = self.groups(i)
    place(card, f, 0, y)
    y = y + card:Set(w, { caption = { p, { count(#g, "recipe") .. ", " .. good .. " worth crafting" } },
      note = whoText ~= "" and ((craft.allChars and "" or "also: ") .. whoText) or nil, cols = craftCols(), rows = rows,
      onCaption = function() craft.collapsed[p] = not craft.collapsed[p] MW.Refresh() end, collapsed = not open }) + GAP
    card:Show()
  end
  self.groups.HideFrom(#order + 1)
  return y - GAP + 6
end
