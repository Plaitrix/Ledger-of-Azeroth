-- Guides tab (beta), its own layout: a banner for the running guide, then
-- the guides as a gallery of cards ranked by measured gold per hour. Click a
-- card to open it in place: what it is, what it needs, measured results,
-- its route and items, and buttons for everything you can do with it.
local _, ns = ...
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local V = {}
MW.views.Guides = V
-- Shared with the search bar above the list (UI/MainWindow.lua).
local open = MW.guideOpen or {}          -- guide id -> opened
local filter = MW.guideFilter or { search = "", fits = true }
MW.guideOpen, MW.guideFilter = open, filter

local GAP = 10
local CARD_H = 76
local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
local function perHour(copper) return ns.FormatCoins(copper, true) .. "|cff8d8d96/h|r" end
local function plainLink(link) return type(link) == "string" and link:gsub("%[(.-)%]", "%1") or "?" end

local PROF_ICONS = { Mining = "Interface\\Icons\\Trade_Mining", Herbalism = "Interface\\Icons\\Trade_Herbalism",
  Skinning = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", Fishing = "Interface\\Icons\\Trade_Fishing" }
local function guideIcon(g)
  local id = g.items and g.items[1]
  local icon = id and select(10, ns.GetItemInfo(id))
  return icon or PROF_ICONS[g.prof] or "Interface\\Icons\\INV_Misc_Map_01"
end

local function subText(g)
  local sub = {}
  if g.prof then sub[#sub + 1] = g.prof .. (g.skill and (" " .. g.skill) or "") end
  if g.zone then sub[#sub + 1] = g.zone end
  if g.spawns then sub[#sub + 1] = g.spawns .. " spawns" end
  if not g.starter and not g.mine then sub[#sub + 1] = "shared" end
  return table.concat(sub, "  ·  ")
end

---------------------------------------------------------------------------
-- Guide card (closed)
---------------------------------------------------------------------------
local function newGuideCard(parent)
  local c = C.Card(parent, true)
  c.gid = false
  c:SetHeight(CARD_H)
  c.box = C.IconBox(c, 36)
  c.box:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -12)
  c.name = W.Text(c, 13, 1, 1, 1)
  c.name:SetPoint("TOPLEFT", c, "TOPLEFT", 58, -12)
  c.sub = W.Text(c, 10, C.SUB[1], C.SUB[2], C.SUB[3])
  c.sub:SetPoint("TOPLEFT", c, "TOPLEFT", 58, -30)
  c.gph = W.Text(c, 15, 1, 1, 1)
  c.gph:SetPoint("TOPLEFT", c, "TOPLEFT", 58, -48)
  c.price = W.Text(c, 10, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT")
  c.tag = C.Tag(c)
  c:SetScript("OnClick", function(self)
    if not self.gid then return end
    open[self.gid] = true
    MW.Refresh()
  end)
  function c.Fill(_, w, e, runId)
    local g, m = e.g, e.m
    c.gid = g.id
    c:SetWidth(w)
    c.box:SetGameIcon(guideIcon(g))
    c.name:SetText(g.name)
    c.name:SetWidth(w - 58 - 12)
    if g.id == runId then c.name:SetTextColor(C.KEPT[1], C.KEPT[2], C.KEPT[3])
    elseif e.fits then c.name:SetTextColor(1, 1, 1)
    else c.name:SetTextColor(0.62, 0.62, 0.66) end
    c.sub:SetText(subText(g))
    c.sub:SetWidth(w - 58 - 12)
    local who = m.from == "others" and "  |cff78ade0players|r" or m.from == "author" and "  |cff8d8d96author|r" or ""
    c.gph:SetText(m.best and (perHour(m.best) .. who) or "|cff8d8d96not measured yet|r")
    c.gph:SetWidth(w - 58 - 100)
    c.price:SetText(e.price > 0 and (ns.FormatCoins(e.price, true) .. " each") or "")
    c.price:SetWidth(110)
    c.price:ClearAllPoints()
    c.price:SetPoint("TOPRIGHT", c, "TOPRIGHT", -12, -52)
    if g.id == runId then
      c.tag:Set("running", C.KEPT)
      c.tag:ClearAllPoints()
      c.tag:SetPoint("TOPRIGHT", c, "TOPRIGHT", -10, -10)
      c.tag:Show()
    elseif not e.fits then
      c.tag:Set("not for you yet", C.GREY)
      c.tag:ClearAllPoints()
      c.tag:SetPoint("TOPRIGHT", c, "TOPRIGHT", -10, -10)
      c.tag:Show()
    else
      c.tag:Hide()
    end
    if c.tag:IsShown() then c.name:SetWidth(w - 58 - 12 - (c.tag.width or 60) - 8) end
    C.Select(c, g.id == runId)
  end
  return c
end

---------------------------------------------------------------------------
-- Guide card (open)
---------------------------------------------------------------------------
local function newDetail(parent)
  local d = C.Card(parent)
  d.gid = false
  d.box = C.IconBox(d, 40)
  d.box:SetPoint("TOPLEFT", d, "TOPLEFT", 14, -14)
  d.name = W.Text(d, 16, 1, 1, 1)
  d.name:SetPoint("TOPLEFT", d, "TOPLEFT", 64, -15)
  d.sub = W.Text(d, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  d.sub:SetPoint("TOPLEFT", d, "TOPLEFT", 64, -37)
  d.close = W.Button(d, 70, "Close", function() if d.gid then open[d.gid] = nil MW.Refresh() end end)
  d.close:SetHeight(24)
  d.close:SetPoint("TOPRIGHT", d, "TOPRIGHT", -14, -14)
  d.text = C.Para(d, 12, C.TEXT)
  d.warn = W.Text(d, 11, 0.85, 0.4, 0.36)
  d.capInfo = C.Label(d)
  d.info = C.Minis(d, 4)
  d.capRes = C.Label(d)
  d.res = C.Minis(d, 4)
  d.items = C.List(d)
  d.buttons = C.Pool(function()
    local b = W.Button(d, 100, "", function(self) if self.fn then self.fn() end end)
    b:SetHeight(26)
    b.fn = false
    return b
  end)
  d.others = C.List(d)
  return d
end

local function fillDetail(d, w, e, runId)
  local G = ns.Guides
  local g, m = e.g, e.m
  local running = g.id == runId
  d.gid = g.id
  d:SetWidth(w)
  C.Select(d, running)
  d.box:SetGameIcon(guideIcon(g))
  d.name:SetText(g.name .. (running and "  |cff5cc46brunning|r" or ""))
  d.name:SetWidth(w - 64 - 100)
  d.sub:SetText(subText(g))
  d.sub:SetWidth(w - 64 - 100)
  local y = 66
  local text = g.text
  if g.starter then
    text = "Every known spawn point of " .. g.nodes[1] .. " in " .. g.zone .. " (" .. g.spawns .. "), with a route through all of them. "
      .. "Start it, follow the line on your map and minimap, and gather what is up. Nodes respawn while you go around, so keep looping."
  end
  if text and text ~= "" then
    d.text:SetText(text)
    place(d.text, d, 16, y)
    y = y + d.text.Fit(w - 32) + 10
    d.text:Show()
  else
    d.text:Hide()
  end
  local fits, why = G.Fits(g)
  if not fits then
    d.warn:SetText("Not for this character yet: " .. (why or "") .. ".")
    place(d.warn, d, 16, y)
    d.warn:SetWidth(w - 32)
    d.warn:Show()
    y = y + 20
  else
    d.warn:Hide()
  end

  -- What it is about.
  local needs = {}
  if g.prof then needs[#needs + 1] = g.prof .. (g.skill and (" " .. g.skill) or "") end
  if g.levelMin or g.levelMax then needs[#needs + 1] = "level " .. (g.levelMin or 1) .. (g.levelMax and ("-" .. g.levelMax) or "+") end
  if g.faction then needs[#needs + 1] = g.faction end
  local lo, hi = G.MapLevels(g.map)
  local where = g.zone or (g.map and G.MapName(g.map))
  local r = G.RouteOf(g.id)
  local routeText = "-"
  if r then
    local yards = ns.Routes.Yards(r)
    routeText = ns.Routes.Points(r) .. " stops" .. (yards and (", " .. BreakUpLargeNumbers(math.floor(yards)) .. " yd") or "")
  elseif g.route or (g.map and g.nodes) then
    routeText = "made when you start"
  end
  d.capInfo:SetText(C.Caption("About this guide"))
  place(d.capInfo, d, 16, y)
  y = y + 18
  place(d.info, d, 16, y)
  d.info:Set(w - 32, {
    { "Zone", (where or "-") .. (lo and ("  |cff8d8d96" .. lo .. "-" .. hi .. "|r") or "") },
    { "Needs", #needs > 0 and table.concat(needs, ", ") or "nothing special" },
    { "Route", routeText },
    { "By", g.author or (g.starter and "Ledger" or "you") },
  })
  y = y + C.MINI_H + 12

  -- Measured results.
  local st = r and ns.Routes.Stats(r)
  d.capRes:SetText(C.Caption("Measured", { "gold per hour at today's prices" }))
  place(d.capRes, d, 16, y)
  y = y + 18
  place(d.res, d, 16, y)
  d.res:Set(w - 32, {
    { "Your runs", m.mine and perHour(m.mineGPH or 0) or "|cff8d8d96-|r", "Your runs",
      m.mine and (m.mine.runs .. " runs, " .. ns.FormatDuration(m.mine.time) .. ((m.mine.gathers or 0) > 0 and (", " .. m.mine.gathers .. " gathered") or ""))
      or "Start it and farm for a while: your result is saved when you stop." },
    { "Other players", m.others and perHour(m.othersGPH or 0) or "|cff8d8d96-|r", "Other players",
      m.others and (m.others.testers .. " sent results, " .. m.others.runs .. " runs, " .. ns.FormatDuration(m.others.time)) or "Nobody has sent a result yet." },
    { "The author", m.authorGPH and perHour(m.authorGPH) or "|cff8d8d96-|r", "The author's run",
      m.authorGPH and ns.FormatDuration(g.rate.time) or "The guide came without a measured run." },
    { "On the route", st and perHour(st.gph) or "|cff8d8d96-|r", "On the route",
      st and (st.laps .. " laps" .. (st.avgLap and (", " .. ns.FormatDuration(st.avgLap) .. " a lap") or "")) or "Follow its route in a farm session." },
  })
  y = y + C.MINI_H + 12

  -- Items it is about.
  local rows = {}
  for _, id in ipairs(g.items or {}) do
    local link = ns.Prices.LinkFor(id)
    local v, src = ns.Prices.Value(link, 1)
    rows[#rows + 1] = { gameIcon = select(10, ns.GetItemInfo(link or id)) or 134400, name = plainLink(link) or ("item " .. id),
      vals = { ns.FormatCoins(v or 0), src and ("|cff8d8d96" .. src .. "|r") or "" }, link = link }
  end
  if #rows > 0 then
    place(d.items, d, 8, y)
    y = y + d.items:Set(w - 16, { caption = { "Items", { "each, at today's prices" } }, cols = { { "", 100 }, { "", 80 } }, rows = rows }) + 10
    d.items:Show()
  else
    d.items:Hide()
  end

  -- Buttons.
  local acts = {}
  if running then
    acts[#acts + 1] = { "Stop and save result", function() G.Stop() MW.Refresh() end, true }
  else
    acts[#acts + 1] = { "Start this guide", function() G.Start(g.id) MW.Refresh() end, true }
  end
  if g.map and WorldMapFrame then
    acts[#acts + 1] = { "Show on the map", function()
      if not WorldMapFrame:IsShown() then if ToggleWorldMap then ToggleWorldMap() else WorldMapFrame:Show() end end
      if WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, g.map) end
    end }
  end
  if m.mine then acts[#acts + 1] = { "Send my result", function() ns.GuideEditor.ShareResult(g.id) end } end
  if not g.starter then acts[#acts + 1] = { "Share", function() ns.GuideEditor.Share(g) end } end
  if g.mine then acts[#acts + 1] = { "Change", function() ns.GuideEditor.Open(g) end }
  else acts[#acts + 1] = { "Make my own copy", function() ns.GuideEditor.CopyOf(g) end } end
  if m.mine then acts[#acts + 1] = { "Forget my results", function()
    StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", "Forget your results for \"" .. g.name .. "\"?", nil, function() G.ClearMine(g.id) MW.Refresh() end)
  end, false, true } end
  if not g.starter then acts[#acts + 1] = { "Delete", function()
    StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", "Delete the guide \"" .. g.name .. "\" and your results for it?", nil, function() G.Delete(g.id, true) MW.Refresh() end)
  end, false, true } end
  local x = 16
  for i, a in ipairs(acts) do
    local b = d.buttons(i)
    b.text:SetText(a[1])
    local bw = math.floor(C.TextWidth(b.text, 90) + 28)
    b:SetWidth(bw)
    if x > 16 and x + bw > w - 16 then x, y = 16, y + 32 end
    place(b, d, x, y)
    b.fn = a[2]
    local A = W.ACCENT
    if a[3] then b:SetBackdropBorderColor(A[1], A[2], A[3], 0.8)
    elseif a[4] then b:SetBackdropBorderColor(C.COST[1], C.COST[2], C.COST[3], 0.6)
    else b:SetBackdropBorderColor(1, 1, 1, 0.14) end
    b:Show()
    x = x + bw + 8
  end
  d.buttons.HideFrom(#acts + 1)
  y = y + 26 + 12

  -- Results other players sent.
  local orows = {}
  for _, o in ipairs(G.Others(g.id)) do
    orows[#orows + 1] = { icon = "person", name = "Result " .. (o.at and C.DayText(date("%Y-%m-%d", o.at)) or ""),
      sub = ns.FormatDuration(o.t) .. ", " .. (o.runs or 1) .. " runs" .. (o.lv and (", level " .. o.lv) or ""),
      vals = { perHour(G.PerHour({ time = o.t, coin = o.c, items = o.i }) or 0), "|cff8d8d96remove|r" },
      onClick = function() G.ForgetOther(g.id, o.k) MW.Refresh() end }
  end
  if #orows > 0 then
    place(d.others, d, 8, y)
    y = y + d.others:Set(w - 16, { caption = { "Results from players", { "click one to remove it" } }, cols = { { "Gold / h", 90 }, { "", 60 } }, rows = orows }) + 8
    d.others:Show()
  else
    d.others:Hide()
  end
  d:SetHeight(y)
  return y
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------
function V:Build(f)
  self.f = f
  local b = C.Card(f)
  self.banner = b
  b.box = C.IconBox(b, 30)
  b.box:SetPoint("TOPLEFT", b, "TOPLEFT", 14, -14)
  b.cap = C.Label(b)
  b.cap:SetPoint("TOPLEFT", b, "TOPLEFT", 54, -14)
  b.title = W.Text(b, 14, 1, 1, 1)
  b.title:SetPoint("TOPLEFT", b, "TOPLEFT", 54, -28)
  b.text = C.Para(b, 12, C.SUB)
  b.minis = C.Minis(b, 3)
  b.stop = W.Button(b, 140, "Stop and save", function() ns.Guides.Stop() MW.Refresh() end, true)
  b.stop:SetHeight(26)
  b.stop:SetPoint("TOPRIGHT", b, "TOPRIGHT", -14, -14)
  self.capOwn = C.Label(f)
  self.capStart = C.Label(f)
  self.msgOwn = C.Para(f, 12, C.DIM)
  self.msgStart = C.Para(f, 12, C.DIM)
  self.cards = C.Pool(function() return newGuideCard(f) end)
  self.details = C.Pool(function() return newDetail(f) end)
  self.foot = C.Para(f, 11, C.DIM)
end

function V:Banner(w)
  local G, b = ns.Guides, self.banner
  local g, run = G.Running()
  place(b, self.f, 0, 0)
  b:SetWidth(w)
  C.Select(b, g ~= nil)
  if g then
    b.box:SetGameIcon(guideIcon(g))
    b.title:SetText(g.name)
    b.title:SetWidth(w - 54 - 170)
    b.stop:Show()
    if run.waiting then
      b.cap:SetText(C.Caption("Ready"))
      b.stop.text:SetText("Cancel")
      b.text:SetText("The farm session starts when you get to " .. (g.zone or "the zone") .. ".")
      place(b.text, b, 54, 50)
      b.text:Show()
      b.minis:Hide()
      local h = 50 + b.text.Fit(w - 54 - 16) + 14
      b:SetHeight(h)
      return h
    end
    b.cap:SetText(C.Caption("Running"))
    b.stop.text:SetText("Stop and save")
    b.text:Hide()
    local fs = ns.Segments.Farm()
    place(b.minis, b, 16, 62)
    b.minis:Set(w - 32, {
      { "Time", fs and ns.FormatDuration(fs.time) or "-" },
      { "Gold + items", fs and ns.FormatCoins(fs.coin + fs.value) or "-" },
      { "Per hour", fs and perHour(fs.gph) or "-" },
    })
    b.minis:Show()
    b:SetHeight(62 + C.MINI_H + 12)
    return 62 + C.MINI_H + 12
  end
  b.box:SetIcon("map")
  b.cap:SetText(C.Caption("Guides", { "beta" }))
  b.title:SetText("Pick a guide, press Start and farm")
  b.title:SetWidth(w - 54 - 16)
  b.stop:Hide()
  b.minis:Hide()
  b.text:SetText("What you make is saved under the guide when you stop, so the gold per hour you see is measured, not guessed.")
  place(b.text, b, 54, 50)
  b.text:Show()
  local h = 50 + b.text.Fit(w - 54 - 16) + 14
  b:SetHeight(h)
  return h
end

-- Guides that pass the filter, best measured first.
local function entries(list, runId)
  local G = ns.Guides
  local items = {}
  for _, g in ipairs(list) do
    local fits = G.Fits(g)
    local hay = ((g.name or "") .. " " .. (g.zone or "")):lower()
    if (not filter.fits or fits or g.id == runId) and (filter.search == "" or hay:find(filter.search, 1, true)) then
      local m = G.Measured(g)
      local _, _, price = G.MainItem(g)
      items[#items + 1] = { g = g, m = m, price = price or 0, fits = fits }
    end
  end
  table.sort(items, function(a, b)
    if (a.m.best ~= nil) ~= (b.m.best ~= nil) then return a.m.best ~= nil end
    if a.m.best and b.m.best and a.m.best ~= b.m.best then return a.m.best > b.m.best end
    if a.price ~= b.price then return a.price > b.price end
    return a.g.name < b.g.name
  end)
  return items
end

-- A grid of cards; an open guide takes the full width.
function V:Grid(w, y, list, runId)
  local cols = C.Columns(w, 260, GAP, 1, 3)
  local cw = math.floor((w - (cols - 1) * GAP) / cols)
  local col = 0
  for _, e in ipairs(list) do
    if open[e.g.id] then
      if col > 0 then y, col = y + CARD_H + GAP, 0 end
      self.nd = self.nd + 1
      local d = self.details(self.nd)
      place(d, self.f, 0, y)
      y = y + fillDetail(d, w, e, runId) + GAP
      d:Show()
    else
      self.nc = self.nc + 1
      local c = self.cards(self.nc)
      place(c, self.f, col * (cw + GAP), y)
      c:Fill(cw, e, runId)
      c:Show()
      col = col + 1
      if col == cols then y, col = y + CARD_H + GAP, 0 end
    end
  end
  if col > 0 then y = y + CARD_H + GAP end
  return y
end

function V:Render(w)
  local G = ns.Guides
  local f = self.f
  local _, run = G.Running()
  local runId = run and run.id
  self.nc, self.nd = 0, 0
  local y = self:Banner(w) + 16

  self.capOwn:SetText(C.Caption("Your guides", { "made by you or shared with you" }))
  place(self.capOwn, f, 2, y)
  y = y + 20
  local own = G.Own()
  local list = entries(own, runId)
  if #list == 0 then
    self.msgOwn:SetText(#own == 0 and "None yet. Make one from a farm session (Farms tab, click a past session), press New guide, or Import one."
      or "None match. Turn off \"Fits this character\" or clear the search to see all.")
    place(self.msgOwn, f, 2, y)
    y = y + self.msgOwn.Fit(w - 4) + 14
    self.msgOwn:Show()
  else
    self.msgOwn:Hide()
    y = self:Grid(w, y, list, runId)
  end

  y = y + 6
  self.capStart:SetText(C.Caption("Starter gathering guides", { "every known spawn of a node in a zone" }))
  place(self.capStart, f, 2, y)
  y = y + 20
  list = entries(G.Starters(), runId)
  if #list == 0 then
    self.msgStart:SetText(filter.fits and "None fit this character: they are for Mining and Herbalism. Turn off \"Fits this character\" to see them all."
      or "None match the search.")
    place(self.msgStart, f, 2, y)
    y = y + self.msgStart.Fit(w - 4) + 14
    self.msgStart:Show()
  else
    self.msgStart:Hide()
    y = self:Grid(w, y, list, runId)
  end
  self.cards.HideFrom(self.nc + 1)
  self.details.HideFrom(self.nd + 1)
  for k in pairs(open) do if not G.Get(k) then open[k] = nil end end

  self.foot:SetText("Gold per hour is measured at today's prices: your own runs first, then results other players sent you, then the author's run.")
  place(self.foot, f, 2, y)
  y = y + self.foot.Fit(w - 4)
  return y + 6
end
