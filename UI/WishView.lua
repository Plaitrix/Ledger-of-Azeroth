-- Wish list tab: gear a character wants, by slot, with the auction price
-- for items that can be bought, the farm time that price is worth, alts
-- that already hold one and where it comes from (learned as you play).
local _, ns = ...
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
local ui = MW.wishUI or { pick = false, tag = "upgrade", showGot = false }
MW.wishUI = ui

local function button(parent, width, text, onClick)
  local b = W.Button(parent, width, text, onClick)
  b:SetHeight(24)
  return b
end

function Wv:Build(f)
  self.f = f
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
  place(self.strip, f, 0, 0)
  local y = C.STRIP_H + GAP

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
      link = it.link, tip = hint("Click for details. Right-click to remove."),
      onClick = function(btn)
        if btn == "RightButton" then Wi.Remove(it.id, ns.ViewKey()) if ui.pick == it.id then ui.pick = false end
        else ui.pick = (ui.pick ~= it.id) and it.id or false end
        MW.Refresh()
      end }
  end
  place(self.list, f, 0, y)
  y = y + self.list:Set(w, { caption = { "Wanted", { "by slot, head to toe" } }, note = #rows > 0 and "click for details" or nil,
    cols = { { "Price", 110 } }, rows = rows,
    empty = "Nothing on the wish list. Add an item above, or Ctrl+Alt-click one anywhere in the game." }) + GAP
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
  return y - GAP + 6
end
