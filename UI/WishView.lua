-- Wish list tab: gear a character wants, by slot, with the auction price
-- for items that can be bought, the farm time that price is worth, alts
-- that already hold one and where it comes from (learned as you play).
local _, ns = ...
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local GAP = 10
local DIM = C.Hex(C.DIM)
local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
local function coins(c) return ns.FormatCoins(c or 0, (c or 0) >= 10000) end
local function hours(h)
  if not h then return "-" end
  if h < 1 then return math.max(1, math.floor(h * 60 + 0.5)) .. "m" end
  return string.format("%.1fh", h)
end
local function hint(text) return function(tt) tt:AddLine(text, 0.6, 0.6, 0.64, true) end end
local function icon(id) return select(10, ns.GetItemInfo(id)) or 134400 end

local Wv = {}
MW.views["Wish list"] = Wv
local ui = MW.wishUI or { pick = false, tag = "upgrade", showGot = false, mode = "wish", list = false }
MW.wishUI = ui

local function button(parent, width, text, onClick)
  local b = W.Button(parent, width, text, onClick)
  b:SetHeight(24)
  return b
end

function Wv:Build(f)
  self.f = f
  self.mode = C.Switch(f, { { "wish", "My wish list" }, { "suggest", "Suggested gear" }, { "lists", "Player BIS lists" } },
    function() return ui.mode end, function(v) ui.mode = v MW.Refresh() end)
  self:BuildSuggest(f)
  self.strip = C.Strip(f, 4)
  -- Add bar.
  local a = C.Card(f)
  self.add = a
  a.cap = C.Label(a)
  a.cap:SetPoint("TOPLEFT", a, "TOPLEFT", 14, -12)
  a.box = C.Search(a, 260, "Item name or ID, then Enter", function() end)
  a.box:SetPoint("TOPLEFT", a, "TOPLEFT", 14, -32)
  a.box:SetScript("OnEnterPressed", function(box)
    local text = box:GetText() or ""
    local id = ns.Mailer.ItemFromText(text)
    if id then
      ns.WishList.Add(id, ui.tag, ns.charKey)
      box:SetText("")
      ui.pick = id
    else
      ns.Print("Could not find \"" .. text .. "\". Use an item you have seen, its ID, or Ctrl+Alt-click it anywhere.")
    end
    box:ClearFocus()
    MW.Refresh()
  end)
  a.tag = C.Switch(a, { { "upgrade", "Upgrade" }, { "bis", "Best in slot" } }, function() return ui.tag end, function(v) ui.tag = v end)
  a.tag:SetPoint("LEFT", a.box, "RIGHT", 10, 0)
  a.text = C.Para(a, 11, C.SUB)
  -- Picked item.
  local d = C.Card(f)
  self.detail = d
  d.box = C.IconBox(d, 30)
  d.box:SetPoint("TOPLEFT", d, "TOPLEFT", 14, -14)
  d.cap = C.Label(d)
  d.cap:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -14)
  d.title = W.Text(d, 15, 1, 1, 1)
  d.title:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -28)
  d.close = button(d, 70, "Close", function() ui.pick = false MW.Refresh() end)
  d.close:SetPoint("TOPRIGHT", d, "TOPRIGHT", -14, -14)
  d.remove = button(d, 80, "Remove", function() if ui.pick then ns.WishList.Remove(ui.pick, ns.ViewKey()) ui.pick = false MW.Refresh() end end)
  d.remove:SetPoint("TOPRIGHT", d.close, "TOPLEFT", -8, 0)
  d.got = button(d, 90, "Got it", function()
    if ui.pick then local e = ns.WishList.Get(ui.pick, ns.ViewKey()) ns.WishList.SetGot(ui.pick, not (e and e.got), ns.ViewKey()) MW.Refresh() end
  end)
  d.got:SetPoint("TOPRIGHT", d.remove, "TOPLEFT", -8, 0)
  d.save = button(d, 100, "Save for it", function() if ui.pick then ns.WishList.SaveFor(ui.pick) end end)
  d.save:SetPoint("TOPRIGHT", d.got, "TOPLEFT", -8, 0)
  d.minis = C.Minis(d, 4)
  d.tagCap = C.Label(d)
  d.tag = C.Switch(d, { { "upgrade", "Upgrade" }, { "bis", "Best in slot" } },
    function() local e = ui.pick and ns.WishList.Get(ui.pick, ns.ViewKey()) return e and e.tag or "upgrade" end,
    function(v) if ui.pick then ns.WishList.SetTag(ui.pick, v, ns.ViewKey()) MW.Refresh() end end)
  d.src = C.List(d)
  d.alts = C.List(d)
  self.list = C.List(f)
  self.gotList = C.List(f)
end

function Wv:Detail(w, y, it)
  local Wi, d = ns.WishList, self.detail
  place(d, self.f, 0, y)
  d:SetWidth(w)
  d.box:SetGameIcon(icon(it.id))
  d.cap:SetText(C.Caption("Wish", { it.slot, Wi.TAGS[it.e.tag] or "Upgrade" }))
  d.title:SetText(select(2, ns.GetItemInfo(it.id)) or it.name)
  d.title:SetWidth(w - 54 - 400)
  d.got:SetText(it.e.got and "Not yet" or "Got it")
  d.save:SetShown(it.price ~= nil and not ns.IsViewingOther() and not it.e.got)
  local trend = it.price and ns.Trends and ns.Trends.Get(it.id, it.link)
  local fh, best = Wi.FarmHours(it.price)
  local holders = ns.Inventory.WhoHas(it.id)
  local nHold = 0
  for _, h in ipairs(holders) do nHold = nHold + h.n end
  place(d.minis, d, 16, 62)
  d.minis:Set(w - 32, {
    { "Auction price", it.buyable and (it.price and coins(it.price) or "no price") or "can't be bought", "Auction price",
      it.buyable and ("From " .. (it.src or "TSM or Auctionator") .. ". Binds when equipped, so it can be bought.") or "Binds on pickup: it has to drop or be made for you." },
    { "Price trend", trend and (ns.Trends.Describe(trend)) or "-", "Price trend", "Today's price against the last 30 days." },
    { "In farm time", hours(fh), "In farm time", best and ("At your best farm, " .. best.zone .. " (" .. ns.FormatMoney(best.gph, true) .. " an hour).") or "Farm somewhere for 10 minutes or more to see this." },
    { "Your characters have", tostring(nHold), "Your characters have", "Copies in the bags, banks and mail of all your characters." },
  })
  local yy = 62 + C.MINI_H + 12
  d.tagCap:SetText(C.Caption("Kind"))
  place(d.tagCap, d, 16, yy + 5)
  d.tag.Refresh()
  place(d.tag, d, 60, yy)
  yy = yy + 34
  local half = w >= 640
  local cw = half and math.floor((w - 16 - GAP) / 2) or (w - 16)
  local srows = {}
  for _, s in ipairs(Wi.Sources(it.id)) do
    srows[#srows + 1] = { icon = s.text:find("^Sold") and "cart" or s.text:find("^Quest") and "quest" or s.text:find("^Looted") and "loot" or "skull",
      name = s.text, vals = { s.n > 1 and ("x" .. s.n) or "" } }
  end
  place(d.src, d, 8, yy)
  local h1 = d.src:Set(cw, { caption = { "Where it comes from", { "learned as you play" } }, cols = { { "Seen", 50 } }, rows = srows,
    empty = "Not seen yet. Ledger learns it when one drops in your runs or loot, or when a vendor you visit sells it." })
  local arows = {}
  for _, h in ipairs(holders) do arows[#arows + 1] = { icon = "person", name = ns.CharLabel(h.key), vals = { "x" .. h.n } } end
  local x2, y2 = 8, yy
  if half then x2 = 8 + cw + GAP else y2 = yy + h1 + 8 end
  place(d.alts, d, x2, y2)
  local h2 = d.alts:Set(half and (w - 16 - cw - GAP) or cw, { caption = "Who has one", cols = { { "", 50 } }, rows = arows,
    empty = it.buyable and "None of your characters. Ask for it on the Items tab once one does." or "None of your characters." })
  yy = half and (yy + math.max(h1, h2) + 8) or (y2 + h2 + 8)
  d.src:Show() d.alts:Show()
  d:SetHeight(yy + 4)
  d:Show()
  return yy + 4
end

function Wv:Render(w)
  self.mode.Refresh()
  place(self.mode, self.f, 0, 0)
  self.mode:Show()
  local top = 24 + GAP
  if ui.mode ~= "wish" then
    for _, k in ipairs({ "strip", "add", "detail", "list", "gotList" }) do self[k]:Hide() end
    return top + self:RenderSuggest(w, top)
  end
  self:HideSuggest()
  return top + self:RenderWish(w, top)
end

function Wv:RenderWish(w, top)
  local Wi, f = ns.WishList, self.f
  local list = Wi.List(ns.ViewKey())
  local open, got, cost, priced, unpriced = {}, {}, 0, 0, 0
  for _, it in ipairs(list) do
    if it.e.got then got[#got + 1] = it else
      open[#open + 1] = it
      if it.price then cost, priced = cost + it.price, priced + 1 elseif it.buyable then unpriced = unpriced + 1 end
    end
  end
  local fh, best = Wi.FarmHours(cost > 0 and cost or nil)
  local bis = 0
  for _, it in ipairs(open) do if it.e.tag == "bis" then bis = bis + 1 end end
  self.strip:Set(w, {
    { "Wanted", tostring(#open), bis .. " best in slot" },
    { "To buy", cost > 0 and coins(cost) or "-", priced .. (priced == 1 and " item has" or " items have") .. " an auction price" },
    { "In farm time", hours(fh), best and ("at " .. best.zone) or "farm a while to see this" },
    { "Got", tostring(#got), "ticked off when it reaches your bags" },
  })
  place(self.strip, f, 0, top)
  self.strip:Show()
  local y = top + C.STRIP_H + GAP

  -- Add bar (only for the character you play).
  local a = self.add
  if not ns.IsViewingOther() then
    place(a, f, 0, y)
    a:SetWidth(w)
    a.cap:SetText(C.Caption("Add to the wish list", { "for " .. ns.CharLabel(ns.charKey) }))
    a.tag.Refresh()
    a.text:SetText("Or Ctrl+Alt-click any item: in your bags, a chat link, the loot window or a tooltip link. Ctrl+Alt-click it again to take it off.")
    place(a.text, a, 14, 64)
    local th = a.text.Fit(w - 28)
    a:SetHeight(64 + th + 12)
    a:Show()
    y = y + 64 + th + 12 + GAP
  else
    a:Hide()
  end

  local byId = {}
  for _, it in ipairs(list) do byId[it.id] = it end
  if ui.pick and not byId[ui.pick] then ui.pick = false end
  if ui.pick then y = y + self:Detail(w, y, byId[ui.pick]) + GAP else self.detail:Hide() end

  local rows, lastSlot = {}, nil
  for _, it in ipairs(open) do
    local sub = { it.slot }
    if it.e.tag == "bis" then sub[#sub + 1] = "|cffffd100best in slot|r" end
    local srcs = Wi.Sources(it.id)
    if srcs[1] then sub[#sub + 1] = srcs[1].text end
    local holders = ns.Inventory.WhoHas(it.id)
    if holders[1] then sub[#sub + 1] = "|cff40ff40" .. ns.CharLabel(holders[1].key) .. " has one|r" end
    local val
    if not it.buyable then val = DIM .. "drop only|r" elseif it.price then val = coins(it.price) else val = DIM .. "no price|r" end
    rows[#rows + 1] = { gameIcon = icon(it.id), iconColor = nil, name = it.name, sub = table.concat(sub, C.SEP), vals = { val },
      link = it.link, tip = hint("Click for details. Right-click for options, such as to remove it."),
      menu = { { sep = true }, { text = "Remove from my wish list", fn = function()
        Wi.Remove(it.id, ns.ViewKey()) if ui.pick == it.id then ui.pick = false end MW.Refresh() end } },
      onClick = function()
        ui.pick = (ui.pick ~= it.id) and it.id or false
        MW.Refresh()
      end }
  end
  place(self.list, f, 0, y)
  y = y + self.list:Set(w, { caption = { "Wanted", { "by slot, head to toe" } }, note = #rows > 0 and "click for details" or nil,
    cols = { { "Price", 110 } }, rows = rows,
    empty = "Nothing on the wish list. Add an item above, or Ctrl+Alt-click one anywhere in the game.", emptyIcon = "star" }) + GAP
  self.list:Show()

  if #got > 0 then
    local grows = {}
    if ui.showGot then
      for _, it in ipairs(got) do
        grows[#grows + 1] = { gameIcon = icon(it.id), name = it.name, sub = it.slot, vals = { date("%d %b", it.e.got) }, link = it.link,
          onClick = function() ui.pick = (ui.pick ~= it.id) and it.id or false MW.Refresh() end }
      end
    end
    place(self.gotList, f, 0, y)
    y = y + self.gotList:Set(w, { caption = { "Got", { #got .. (#got == 1 and " item" or " items") } }, cols = { { "When", 90 } }, rows = grows,
      onCaption = function() ui.showGot = not ui.showGot MW.Refresh() end, collapsed = not ui.showGot }) + GAP
    self.gotList:Show()
  else
    self.gotList:Hide()
  end
  return y - GAP + 6 - top
end

---------------------------------------------------------------------------
-- Suggested gear and player BIS lists
---------------------------------------------------------------------------
local KIND = {
  crafted = { "anvil", "|cff6fa8ffcrafted|r" }, boe = { "coins", "|cffffd100BoE|r" }, vendor = { "cart", "vendor" },
  pvp = { "swords", "|cffd05050PvP|r" }, raid = { "skull", "|cffa335eeraid|r" }, drop = { "loot", "drop" },
}

function Wv:BuildSuggest(f)
  local h = C.Card(f)
  self.sHead = h
  h.cap = C.Label(h)
  h.cap:SetPoint("TOPLEFT", h, "TOPLEFT", 14, -12)
  h.specCap = C.Label(h)
  h.phaseCap = C.Label(h)
  h.specs = C.Pool(function() return W.Button(h, 120, "", function() end) end)
  h.phase = C.Switch(h, { { "pre", "Pre-Raid" }, { "raid", "Raid" }, { "pvp", "PvP" } },
    function() return ns.Bis.Phase() end, function(v) ns.Bis.SetPhase(v) MW.Refresh() end)
  h.text = C.Para(h, 11, C.SUB)
  h.wishAll = button(h, 170, "Add all to my wish list", function()
    local n = ns.Bis.WishAll() ns.Print(n .. " items added to the wish list as best in slot.") MW.Refresh()
  end)
  h.save = button(h, 150, "Save as my BIS list", function()
    local l = ns.Bis.SaveList() if l then ns.Print("Saved \"" .. l.name .. "\" under Player BIS lists.") ui.mode = "lists" ui.list = l.id MW.Refresh() end
  end)
  h.links = button(h, 150, "Read a BIS guide", function()
    local links, q = ns.Bis.Links()
    local t = {}
    for _, l in ipairs(links) do t[#t + 1] = l[1] .. ": " .. l[2] end
    ns.Debug.ShowText("BIS guides on the web", "Copy a link (Ctrl+C) and open it in your browser. Search for: " .. q, table.concat(t, "\n"))
  end)
  h.import = button(h, 120, "Import a list", function()
    ns.Debug.ShowText("Import a BIS list", "Paste the text here (Ctrl+V), then press Import.", "",
      { "Import", function(text)
        local ok, msg = ns.Bis.Import(text)
        if ok then ui.mode = "lists" MW.Refresh() end
        return ok, msg
      end, "BIS lists are one line of text that starts with LOAB1." })
  end)
  self.sList = C.List(f)
  self.lists = C.List(f)
  self.listItems = C.List(f)
  local lc = C.Card(f)
  self.listCard = lc
  lc.cap = C.Label(lc)
  lc.cap:SetPoint("TOPLEFT", lc, "TOPLEFT", 14, -12)
  lc.title = W.Text(lc, 15, 1, 1, 1)
  lc.title:SetPoint("TOPLEFT", lc, "TOPLEFT", 14, -28)
  lc.close = button(lc, 70, "Close", function() ui.list = false MW.Refresh() end)
  lc.close:SetPoint("TOPRIGHT", lc, "TOPRIGHT", -14, -14)
  lc.del = button(lc, 80, "Delete", function() if ui.list then ns.Bis.Delete(ui.list) ui.list = false MW.Refresh() end end)
  lc.del:SetPoint("TOPRIGHT", lc.close, "TOPLEFT", -8, 0)
  lc.share = button(lc, 80, "Share", function()
    local l = ui.list and ns.Bis.Lists()[ui.list]
    if l then ns.Debug.ShowText("Share \"" .. l.name .. "\"", "Press Ctrl+C to copy, then send it to other players. They paste it under Import a list.", ns.Bis.Export(l)) end
  end)
  lc.share:SetPoint("TOPRIGHT", lc.del, "TOPLEFT", -8, 0)
  lc.wish = button(lc, 170, "Add all to my wish list", function()
    if ui.list then local n = ns.Bis.WishList(ui.list) ns.Print(n .. " items added to the wish list as best in slot.") MW.Refresh() end
  end)
  lc.wish:SetPoint("TOPRIGHT", lc.share, "TOPLEFT", -8, 0)
end

function Wv:HideSuggest()
  for _, k in ipairs({ "sHead", "sList", "lists", "listItems", "listCard" }) do self[k]:Hide() end
end

local function slotLabel(key)
  for _, sl in ipairs(ns.Bis.SLOTS) do if sl[1] == key then return sl[3] end end
  return key
end

local function header(self, w, y)
  local B, h = ns.Bis, self.sHead
  place(h, self.f, 0, y)
  h:SetWidth(w)
  local c = ns.ViewChar()
  local cname = c and c.class and ((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c.class]) or c.class) or "?"
  h.cap:SetText(C.Caption("Your spec", { ns.CharLabel(ns.ViewKey()), cname .. ", level " .. (c and c.level or "?") }))
  local specs = B.Specs()
  local cur = B.SpecIndex()
  local x = 14
  for i, sp in ipairs(specs) do
    local b = h.specs(i)
    b:SetText((i == cur) and ("|cffffd100" .. sp[1] .. "|r") or sp[1])
    b:SetWidth(math.max(90, (#sp[1]) * 7 + 24))
    b:SetHeight(24)
    b:SetScript("OnClick", function() B.SetSpec(i) MW.Refresh() end)
    place(b, h, x, 32)
    b:Show()
    x = x + b:GetWidth() + 6
  end
  h.specs.HideFrom(#specs + 1)
  h.phase.Refresh()
  place(h.phase, h, 14, 64)
  local yy = 64 + 34
  local bx = 14
  for _, b in ipairs({ h.wishAll, h.save, h.links, h.import }) do
    place(b, h, bx, yy)
    bx = bx + b:GetWidth() + 8
    if bx > w - 100 then bx, yy = 14, yy + 30 end
  end
  if bx ~= 14 then yy = yy + 30 end
  h.text:SetText("Suggestions are picked by Ledger's own stat weights from the gear it has seen: your loot and runs, vendors you visited, recipes your characters know and items with an auction price. "
    .. "They grow as you play. Crafted soulbound items only show when this character can make them. BIS lists from guide sites are not copied into Ledger; Read a BIS guide gives you the links.")
  place(h.text, h, 14, yy + 4)
  local th = h.text.Fit(w - 28)
  if #specs == 0 then h.text:SetText("Log in on this character once so Ledger knows its class.") end
  h:SetHeight(yy + th + 16)
  h:Show()
  return yy + th + 16
end

function Wv:RenderSuggest(w, top)
  local B, f = ns.Bis, self.f
  local y = top
  y = y + header(self, w, y) + GAP
  if ui.mode == "suggest" then
    self.lists:Hide() self.listItems:Hide() self.listCard:Hide()
    local best = B.Suggest()
    local rows = {}
    local spec = B.Spec()
    for _, sl in ipairs(B.SLOTS) do
      local e = best[sl[1]]
      if e then
        local k = KIND[e.kind] or KIND.drop
        local sub = { sl[3], k[2], e.source }
        local val
        if e.equipped then val = "|cff40ff40wearing it|r"
        elseif e.gain then val = (e.gain > 0 and "|cff40ff40+" or "|cffff8040") .. math.floor(e.gain * 100 + 0.5) .. "%|r"
        else val = "-" end
        local wished = ns.WishList.Get(e.id)
        rows[#rows + 1] = { gameIcon = icon(e.id), name = ns.Inventory.Name(e.id) .. (wished and "  |cffffd100(wished)|r" or ""),
          sub = table.concat(sub, C.SEP), vals = { e.price and coins(e.price) or "", val }, link = ns.Prices.LinkFor(e.id),
          tip = hint("Click to put it on your wish list as best in slot."),
          onClick = function() if not ns.WishList.Get(e.id) then ns.WishList.Add(e.id, "bis") end ui.mode = "wish" ui.pick = e.id MW.Refresh() end }
      end
    end
    place(self.sList, f, 0, y)
    y = y + self.sList:Set(w, { caption = { "Suggested gear", { (spec and spec[1] or "?") .. ", " .. B.PHASE_NAME[B.Phase()] } },
      note = ns.IsViewingOther() and nil or "upgrade over what you wear",
      cols = { { "Price", 90 }, { "Upgrade", 80 } }, rows = rows,
      empty = "Nothing to suggest yet. Ledger needs to have seen some gear first: loot, vendors, recipes or items with an auction price." }) + GAP
    self.sList:Show()
    return y - GAP + 6 - top
  end
  -- Player lists.
  self.sList:Hide()
  local lists = B.Lists()
  local sel = ui.list and lists[ui.list]
  if ui.list and not sel then ui.list = false end
  if sel then
    local lc = self.listCard
    place(lc, f, 0, y)
    lc:SetWidth(w)
    lc.cap:SetText(C.Caption("BIS list", { sel.mine and "yours" or "shared", (sel.spec or "?") .. " " .. (sel.class and sel.class:sub(1, 1) .. sel.class:sub(2):lower() or ""), B.PHASE_NAME[sel.phase] or "" }))
    lc.title:SetText(sel.name)
    lc.title:SetWidth(w - 28 - 430)
    lc.share:SetShown(sel.mine and true or false)
    local rows = {}
    for _, sl in ipairs(B.SLOTS) do
      local id = sel.items[sl[1]]
      if id then
        local kind, src = B.Source(id)
        local k = KIND[kind or "drop"] or KIND.drop
        rows[#rows + 1] = { gameIcon = icon(id), name = ns.Inventory.Name(id), sub = sl[3] .. C.SEP .. k[2] .. (src and (C.SEP .. src) or ""),
          vals = { ns.WishList.Get(id) and "|cffffd100wished|r" or "" }, link = ns.Prices.LinkFor(id),
          tip = hint(sel.mine and "Click to wish for it. Right-click for options, such as to take it off this list." or "Click to wish for it."),
          menu = sel.mine and { { sep = true }, { text = "Take it off this list", fn = function() B.RemoveItem(sel.id, sl[1]) MW.Refresh() end } } or nil,
          onClick = function()
            if not ns.WishList.Get(id) then ns.WishList.Add(id, "bis") end
            MW.Refresh()
          end }
      end
    end
    place(self.listItems, lc, 8, 56)
    local lh = self.listItems:Set(w - 16, { caption = "Items", cols = { { "", 70 } }, rows = rows })
    self.listItems:Show()
    lc:SetHeight(56 + lh + 8)
    lc:Show()
    y = y + 56 + lh + 8 + GAP
  else
    self.listCard:Hide() self.listItems:Hide()
  end
  local rows = {}
  local myClass = B.Class()
  for id, l in pairs(lists) do
    local n = 0 for _ in pairs(l.items) do n = n + 1 end
    rows[#rows + 1] = { icon = "star", iconColor = (l.class == myClass) and C.GOLD or nil, name = l.name,
      sub = (l.spec or "?") .. " " .. (l.class and (l.class:sub(1, 1) .. l.class:sub(2):lower()) or "") .. C.SEP .. (B.PHASE_NAME[l.phase] or "") .. C.SEP .. (l.mine and "yours" or "shared with you"),
      vals = { n .. " items" }, onClick = function() ui.list = (ui.list ~= id) and id or false MW.Refresh() end,
      sortClass = l.class == myClass and 0 or 1 }
  end
  table.sort(rows, function(a, b) if a.sortClass ~= b.sortClass then return a.sortClass < b.sortClass end return a.name:lower() < b.name:lower() end)
  place(self.lists, f, 0, y)
  y = y + self.lists:Set(w, { caption = { "Player BIS lists", { "your class first" } }, cols = { { "", 80 } }, rows = rows,
    empty = "No lists yet. Save the suggestions as your own list, or import one another player shared with you.", emptyIcon = "book" }) + GAP
  self.lists:Show()
  return y - GAP + 6 - top
end
