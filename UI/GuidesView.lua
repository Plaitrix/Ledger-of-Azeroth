-- Guides tab (beta): a guide panel. The gallery shows guides by type
-- (gathering, kill farms, dungeons, fishing, mixed, other) as cards, best
-- measured gold per hour first. Opening one shows its guide page: what it
-- is and needs (mount, group, loop time), how to run it step by step, what
-- it was measured at, what you get, what to bring and what to kill.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local W, C = UI.W, UI.C
local MW = ns.MainWindow

local V = {}
MW.views.Guides = V
-- Shared with the search bar above the list (UI/MainWindow.lua).
-- filter.open = the guide whose page is open; filter.kind = type shown.
local filter = MW.guideFilter or { search = "", fits = true }
MW.guideFilter = filter
filter.open = filter.open or false
filter.kind = filter.kind or "all"

local GAP = 10
local CARD_H = 92
local function place(obj, parent, x, y)
  obj:ClearAllPoints()
  obj:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end
local function perHour(copper) return ns.FormatCoins(copper, true) .. "|cff8d8d96/h|r" end
local function plainLink(link) return type(link) == "string" and link:gsub("%[(.-)%]", "%1") or nil end
local DIM = C.Hex(C.DIM)
local SEP = C.SEP

local PROF_ICONS = { Mining = "Interface\\Icons\\Trade_Mining", Herbalism = "Interface\\Icons\\Trade_Herbalism",
  Skinning = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", Fishing = "Interface\\Icons\\Trade_Fishing" }
local KIND_GAME_ICON = { kill = "Interface\\Icons\\INV_Sword_04", dungeon = "Interface\\Icons\\INV_Misc_Key_03",
  fish = "Interface\\Icons\\Trade_Fishing", rep = "Interface\\Icons\\INV_Misc_Note_02", quest = "Interface\\Icons\\INV_Misc_Book_08",
  gear = "Interface\\Icons\\INV_Chest_Chain" }
local function guideIcon(g)
  local id = g.items and g.items[1]
  local icon = id and select(10, ns.GetItemInfo(id))
  return icon or PROF_ICONS[g.prof] or KIND_GAME_ICON[g.kind] or "Interface\\Icons\\INV_Misc_Map_01"
end
local function kindOf(g) return ns.Guides.KIND_PLURAL[g.kind] and g.kind or "other" end

local function groupText(n)
  if not n then return nil end
  if n == 1 then return "Solo" end
  return n .. " players"
end
local function needsText(g)
  local t = {}
  if g.prof then t[#t + 1] = g.prof .. (g.skill and (" " .. g.skill) or "") end
  if g.levelMin or g.levelMax then t[#t + 1] = "level " .. (g.levelMin or 1) .. (g.levelMax and ("-" .. g.levelMax) or "+") end
  if g.faction then t[#t + 1] = g.faction end
  return t
end
-- One line of facts under a guide's name.
local function factsLine(g)
  local t = {}
  t[#t + 1] = g.instance or g.zone
  if g.rep then t[#t + 1] = g.rep .. (g.standing and (" to " .. g.standing) or "") end
  for _, n in ipairs(needsText(g)) do t[#t + 1] = n end
  if g.mount then t[#t + 1] = (g.mount == "no" and "no mount" or g.mount == "partly" and "mount in parts" or "mount ok") end
  if g.group and g.group > 1 then t[#t + 1] = groupText(g.group) end
  if g.spawns then t[#t + 1] = g.spawns .. " spawns" end
  if not g.starter and not g.mine then t[#t + 1] = "shared" end
  return table.concat(t, SEP)
end

---------------------------------------------------------------------------
-- Gallery card
---------------------------------------------------------------------------
local function newGuideCard(parent)
  local c = C.Card(parent, true)
  c.gid = false
  c:SetHeight(CARD_H)
  c.box = C.IconBox(c, 36)
  c.box:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -12)
  c.name = W.Text(c, 13, 1, 1, 1)
  c.name:SetPoint("TOPLEFT", c, "TOPLEFT", 58, -12)
  c.kindIcon = c:CreateTexture(nil, "ARTWORK")
  c.kindIcon:SetSize(12, 12)
  c.kindIcon:SetPoint("TOPLEFT", c, "TOPLEFT", 58, -31)
  c.kind = W.Text(c, 10, C.ICON[1], C.ICON[2], C.ICON[3])
  c.kind:SetPoint("TOPLEFT", c, "TOPLEFT", 74, -31)
  c.sub = W.Text(c, 10, C.SUB[1], C.SUB[2], C.SUB[3])
  c.sub:SetPoint("TOPLEFT", c, "TOPLEFT", 58, -47)
  c.gph = W.Text(c, 14, 1, 1, 1)
  c.gph:SetPoint("TOPLEFT", c, "TOPLEFT", 58, -66)
  c.price = W.Text(c, 10, C.DIM[1], C.DIM[2], C.DIM[3], "RIGHT")
  c.tag = C.Tag(c)
  c:SetScript("OnClick", function(self)
    if not self.gid then return end
    filter.open = self.gid
    MW.Refresh()
  end)
  function c.Fill(_, w, e, runId)
    local g, m = e.g, e.m
    local G = ns.Guides
    c.gid = g.id
    c:SetWidth(w)
    c.box:SetGameIcon(guideIcon(g))
    c.name:SetText(g.name)
    if g.id == runId then c.name:SetTextColor(C.KEPT[1], C.KEPT[2], C.KEPT[3])
    elseif e.fits then c.name:SetTextColor(1, 1, 1)
    else c.name:SetTextColor(0.62, 0.62, 0.66) end
    C.SetIcon(c.kindIcon, G.KIND_ICON[kindOf(g)])
    c.kind:SetText(G.KindName(g.kind):upper() .. (g.starter and ("  " .. DIM .. "STARTER|r") or ""))
    c.sub:SetText(factsLine(g))
    c.sub:SetWidth(w - 58 - 12)
    local who = m.from == "others" and "  |cff78ade0players|r" or m.from == "author" and "  |cff8d8d96author|r" or ""
    c.gph:SetText(m.best and (perHour(m.best) .. who) or "|cff8d8d96not measured yet|r")
    c.gph:SetWidth(w - 58 - 110)
    c.price:SetText(e.price > 0 and (ns.FormatCoins(e.price, true) .. " each") or "")
    c.price:SetWidth(110)
    c.price:ClearAllPoints()
    c.price:SetPoint("TOPRIGHT", c, "TOPRIGHT", -12, -69)
    local tagW = 0
    if g.id == runId then
      c.tag:Set("running", C.KEPT) c.tag:Show()
    elseif not e.fits then
      c.tag:Set("not for you yet", C.GREY) c.tag:Show()
    else
      c.tag:Hide()
    end
    if c.tag:IsShown() then
      c.tag:ClearAllPoints()
      c.tag:SetPoint("TOPRIGHT", c, "TOPRIGHT", -10, -10)
      tagW = (c.tag.width or 60) + 8
    end
    c.name:SetWidth(w - 58 - 12 - tagW)
    C.Select(c, g.id == runId)
  end
  return c
end

---------------------------------------------------------------------------
-- Guide page
---------------------------------------------------------------------------
local function newPage(parent)
  local p = CreateFrame("Frame", nil, parent)
  -- Hero: icon, name, type, facts, buttons.
  local h = C.Card(p)
  p.hero = h
  h.box = C.IconBox(h, 48)
  h.box:SetPoint("TOPLEFT", h, "TOPLEFT", 14, -14)
  h.kindIcon = h:CreateTexture(nil, "ARTWORK")
  h.kindIcon:SetSize(12, 12)
  h.kindIcon:SetPoint("TOPLEFT", h, "TOPLEFT", 74, -15)
  h.cap = C.Label(h)
  h.cap:SetPoint("TOPLEFT", h, "TOPLEFT", 90, -15)
  h.name = W.Text(h, 17, 1, 1, 1)
  h.name:SetPoint("TOPLEFT", h, "TOPLEFT", 74, -31)
  h.sub = W.Text(h, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  h.sub:SetPoint("TOPLEFT", h, "TOPLEFT", 74, -53)
  h.warn = W.Text(h, 11, 0.9, 0.45, 0.4)
  h.back = W.Button(h, 110, "All guides", function() filter.open = false MW.Refresh() end)
  h.back:SetHeight(24)
  h.back:SetPoint("TOPRIGHT", h, "TOPRIGHT", -14, -14)
  h.buttons = C.Pool(function()
    local b = W.Button(h, 100, "", function(self) if self.fn then self.fn() end end)
    b:SetHeight(26)
    b.fn = false
    return b
  end)
  p.strip = C.Strip(p, 5)
  -- How to run it.
  local how = C.Card(p)
  p.how = how
  how.cap = C.Label(how)
  how.cap:SetPoint("TOPLEFT", how, "TOPLEFT", 14, -13)
  how.line = C.Line(how)
  how.line:SetPoint("TOPLEFT", how, "TOPLEFT", 1, -34)
  how.line:SetPoint("TOPRIGHT", how, "TOPRIGHT", -1, -34)
  how.text = C.Para(how, 12, C.TEXT)
  how.nums = C.Pool(function()
    local n = CreateFrame("Frame", nil, how, "BackdropTemplate")
    W.Box(n)
    n:SetSize(20, 20)
    n:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.14)
    n:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.5)
    n.t = W.Text(n, 10, 1, 0.9, 0.7, "CENTER")
    n.t:SetPoint("CENTER", 0, 0)
    n.check = n:CreateTexture(nil, "OVERLAY")
    n.check:SetSize(12, 12)
    n.check:SetPoint("CENTER", 0, 0)
    C.SetIcon(n.check, "check", { 0.35, 0.85, 0.4 })
    n:EnableMouse(true)
    n:SetScript("OnMouseUp", function(self) if self.index and ns.GuideSteps then ns.GuideSteps.Toggle(self.index) MW.Refresh() end end)
    n:SetScript("OnEnter", function(self)
      if not self.index then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine("Click to tick this step, or to untick it.", 1, 1, 1, true)
      GameTooltip:Show()
    end)
    n:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return n
  end)
  how.steps = C.Pool(function() return C.Para(how, 12, C.TEXT) end)
  how.empty = C.Para(how, 12, C.DIM)
  p.measured = C.List(p)
  p.items = C.List(p)
  p.gear = C.List(p)
  p.mobs = C.List(p)
  p.others = C.List(p)
  return p
end

local function fillHow(how, w, g)
  how:SetWidth(w)
  how.cap:SetText(C.Caption("How to run it"))
  local y = 44
  local text = g.text
  if g.starter then
    text = "Every known spawn point of " .. g.nodes[1] .. " in " .. g.zone .. " (" .. g.spawns .. "), with a route through all of them."
  end
  if text and text ~= "" then
    how.text:SetText(text)
    place(how.text, how, 14, y)
    y = y + how.text.Fit(w - 28) + 12
    how.text:Show()
  else
    how.text:Hide()
  end
  local steps = g.steps or {}
  local GS = ns.GuideSteps
  local rg, run = ns.Guides.Running()
  local live = rg and rg.id == g.id and run
  local cur = live and (run.step or 1)
  for i, s in ipairs(steps) do
    local p = GS and GS.Parse(s) or { text = s }
    local done = live and GS.IsDone(run, i)
    local n = how.nums(i)
    n.t:SetText(done and "" or tostring(i))
    n.check:SetShown(done and true or false)
    n.index = live and i or nil
    n:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], (i == cur) and 0.45 or 0.14)
    place(n, how, 14, y)
    n:Show()
    local para = how.steps(i)
    local extra = ""
    if p.kind then
      local prog = live and i == cur and GS.Progress(run, i, p)
      extra = "  " .. C.Hex(C.DIM) .. "(ticks itself" .. (prog and (": " .. prog) or "") .. ")|r"
    end
    local body = p.text
    if done then body = C.Hex(C.DIM) .. body .. "|r"
    elseif i == cur then body = "|cffffd100" .. body .. "|r" end
    para:SetText(body .. extra)
    place(para, how, 44, y + 3)
    para:Show()
    y = y + math.max(para.Fit(w - 44 - 14), 14) + 12
  end
  how.nums.HideFrom(#steps + 1)
  how.steps.HideFrom(#steps + 1)
  if #steps == 0 and not (text and text ~= "") then
    how.empty:SetText("The author wrote no steps. Start it and follow the route, or make your own copy and add them.")
    place(how.empty, how, 14, y)
    y = y + how.empty.Fit(w - 28) + 10
    how.empty:Show()
  else
    how.empty:Hide()
  end
  local h = y + 4
  how:SetHeight(h)
  return h
end

-- Two cards side by side when there is room, else one under the other.
local function pair(parent, w, y, a, b, fillA, fillB)
  if not b then
    place(a, parent, 0, y)
    return fillA(w)
  end
  if w >= 620 then
    local bw = math.floor((w - GAP) / 2)
    place(a, parent, 0, y)
    place(b, parent, bw + GAP, y)
    local ha, hb = fillA(bw), fillB(w - bw - GAP)
    local hh = math.max(ha, hb)
    a:SetHeight(hh) b:SetHeight(hh)
    return hh
  end
  place(a, parent, 0, y)
  local h1 = fillA(w)
  place(b, parent, 0, y + h1 + GAP)
  return h1 + GAP + fillB(w)
end

local function fillPage(p, w, e, runId)
  local G = ns.Guides
  local g, m = e.g, e.m
  local running = g.id == runId
  p:SetWidth(w)

  -- Hero.
  local h = p.hero
  place(h, p, 0, 0)
  h:SetWidth(w)
  C.Select(h, running)
  h.box:SetGameIcon(guideIcon(g))
  C.SetIcon(h.kindIcon, G.KIND_ICON[kindOf(g)])
  h.cap:SetText(C.Caption(G.KindName(g.kind), g.starter and { "starter guide" } or (g.mine and { "your guide" } or { "shared" }),
    running and "running" or nil))
  h.name:SetText(g.name)
  h.name:SetWidth(w - 74 - 130)
  local by = g.author or (g.starter and "Ledger" or (g.mine and "you" or nil))
  local where = {}
  where[#where + 1] = g.instance or g.zone
  if g.rep then
    local now = ns.Reputation and ns.Reputation.Find(g.rep)
    where[#where + 1] = g.rep .. (g.standing and (" to " .. g.standing) or "")
      .. (now and (" (you are " .. C.Hex(ns.Reputation.Color(now.reaction)) .. ns.Reputation.Name(now.reaction) .. "|r)") or "")
  end
  if by then where[#where + 1] = "by " .. by end
  h.sub:SetText(table.concat(where, SEP))
  h.sub:SetWidth(w - 74 - 130)
  local y = 76
  local fits, why = G.Fits(g)
  if not fits then
    h.warn:SetText("Not for this character yet: " .. (why or "") .. ".")
    place(h.warn, h, 74, 70)
    h.warn:SetWidth(w - 90)
    h.warn:Show()
    y = 92
  else
    h.warn:Hide()
  end
  local acts = {}
  if running then
    acts[#acts + 1] = { "Stop and save result", function() G.Stop() MW.Refresh() end, true }
    local _, grun = G.Running()
    if g.steps and #g.steps > 0 and grun and (grun.step or 1) <= #g.steps then
      acts[#acts + 1] = { "Next step", function() ns.GuideSteps.Done() MW.Refresh() end }
    end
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
    StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", "Delete the guide \"" .. g.name .. "\" and your results for it?", nil, function()
      G.Delete(g.id, true) filter.open = false MW.Refresh() end)
  end, false, true } end
  local x = 16
  for i, a in ipairs(acts) do
    local b = h.buttons(i)
    b.text:SetText(a[1])
    local bw = math.floor(C.TextWidth(b.text, 90) + 28)
    b:SetWidth(bw)
    if x > 16 and x + bw > w - 16 then x, y = 16, y + 32 end
    place(b, h, x, y)
    b.fn = a[2]
    local A = W.ACCENT
    if a[3] then b:SetBackdropBorderColor(A[1], A[2], A[3], 0.8)
    elseif a[4] then b:SetBackdropBorderColor(C.COST[1], C.COST[2], C.COST[3], 0.6)
    else b:SetBackdropBorderColor(1, 1, 1, 0.14) end
    b:Show()
    x = x + bw + 8
  end
  h.buttons.HideFrom(#acts + 1)
  y = y + 26 + 14
  h:SetHeight(y)
  y = y + GAP

  -- Facts.
  local needs = needsText(g)
  local lo, hi = G.MapLevels(g.map)
  local r = G.RouteOf(g.id)
  local loopText, loopSub = "-", "not measured yet"
  local st = r and ns.Routes.Stats(r)
  if st and st.avgLap then loopText, loopSub = ns.FormatDuration(st.avgLap), "measured"
  elseif g.loop then loopText, loopSub = g.loop .. " min", "author's guess" end
  local routeSub
  if r then
    local yards = ns.Routes.Yards(r)
    routeSub = ns.Routes.Points(r) .. " stops" .. (yards and (", " .. BreakUpLargeNumbers(math.floor(yards)) .. " yd") or "")
  elseif g.route or (g.map and g.nodes) then
    routeSub = "route made when you start"
  else
    routeSub = "no route"
  end
  p.strip:Set(w, {
    { "Where", g.instance or g.zone or "-", lo and ("zone level " .. lo .. "-" .. hi) or (g.instance and g.zone or "") },
    { "Needs", needs[1] or "Nothing", needs[2] and table.concat(needs, ", ", 2) or (#needs == 0 and "anyone can run it" or "") },
    { "Mount", g.mount and G.MOUNT_TEXT[g.mount] or "-", g.mount == "partly" and "some of it on foot" or g.mount == "no" and "on foot all the way"
      or g.mount == "yes" and "ride between spots" or "the author did not say" },
    { "Group", groupText(g.group) or "-", (g.group or 1) > 1 and "players needed" or "" },
    { "Loop", loopText, loopSub,
      tip = function(tt) tt:AddLine("Loop", 1, 0.82, 0) tt:AddLine("One loop or run: " .. loopSub .. ". Route: " .. routeSub .. ".", 1, 1, 1, true) end },
  })
  place(p.strip, p, 0, y)
  y = y + C.STRIP_H + GAP

  -- How to run it, and what it was measured at.
  local mrows = {
    { icon = "person", iconColor = m.mine and C.GOLD or nil, name = "Your runs",
      sub = m.mine and (m.mine.runs .. " runs, " .. ns.FormatDuration(m.mine.time) .. ((m.mine.gathers or 0) > 0 and (", " .. m.mine.gathers .. " gathered") or ""))
        or "start it and farm for a while", vals = { m.mine and perHour(m.mineGPH or 0) or (DIM .. "-|r") } },
    { icon = "globe", name = "Other players",
      sub = m.others and (m.others.testers .. " sent results, " .. m.others.runs .. " runs") or "nobody sent a result yet",
      vals = { m.others and perHour(m.othersGPH or 0) or (DIM .. "-|r") } },
    { icon = "note", name = "The author", sub = m.authorGPH and (ns.FormatDuration(g.rate.time) .. " measured") or "came without a measured run",
      vals = { m.authorGPH and perHour(m.authorGPH) or (DIM .. "-|r") } },
    { icon = "map", name = "On the route", sub = st and (st.laps .. " laps" .. (st.avgLap and (", " .. ns.FormatDuration(st.avgLap) .. " a lap") or "")) or "follow its route in a farm session",
      vals = { st and perHour(st.gph) or (DIM .. "-|r") } },
  }
  y = y + pair(p, w, y, p.how, p.measured,
    function(cw) return fillHow(p.how, cw, g) end,
    function(cw) return p.measured:Set(cw, { caption = { "Measured", { "gold per hour at today's prices" } }, cols = { { "", 96 } }, rows = mrows }) end) + GAP

  -- What you get, and what to bring.
  local irows = {}
  for _, id in ipairs(g.items or {}) do
    local link = ns.Prices.LinkFor(id)
    local v, src = ns.Prices.Value(link, 1)
    irows[#irows + 1] = { gameIcon = select(10, ns.GetItemInfo(link or id)) or 134400, name = plainLink(link) or ("item " .. id),
      sub = src and ("price from " .. src) or "no price yet", vals = { ns.FormatCoins(v or 0) }, link = link }
  end
  local grows = {}
  for _, e2 in ipairs(g.gear or {}) do
    local link = ns.Prices.LinkFor(e2.id)
    local have = ns.Inventory and ns.Inventory.Count and ns.Inventory.Count(ns.charKey, e2.id) or 0
    grows[#grows + 1] = { gameIcon = select(10, ns.GetItemInfo(link or e2.id)) or 134400, name = plainLink(link) or ("item " .. e2.id),
      sub = e2.note or "", vals = { (have or 0) > 0 and ("|cff5cc46b" .. have .. " with you|r") or (DIM .. "not with you|r") }, link = link }
  end
  local showGear = #grows > 0 or not g.starter
  y = y + pair(p, w, y, p.items, showGear and p.gear or nil,
    function(cw) return p.items:Set(cw, { caption = { "What you get", { "each, at today's prices" } }, cols = { { "", 96 } }, rows = irows,
      empty = "No items listed. Measured runs show what you really got." }) end,
    function(cw) return p.gear:Set(cw, { caption = { "Bring along", { "useful items and gear" } }, cols = { { "", 96 } }, rows = grows,
      empty = "Nothing special to bring." }) end) + GAP
  if not showGear then p.gear:Hide() else p.gear:Show() end
  p.items:Show()

  -- Targets: mobs for a kill farm, bosses for a dungeon.
  if g.mobs then
    local rows = {}
    for _, name in ipairs(g.mobs) do rows[#rows + 1] = { icon = g.kind == "dungeon" and "skull" or "sword", name = name } end
    place(p.mobs, p, 0, y)
    y = y + p.mobs:Set(w, { caption = g.kind == "dungeon" and "Bosses and mobs" or "What to kill", rows = rows }) + GAP
    p.mobs:Show()
  else
    p.mobs:Hide()
  end

  -- Results other players sent.
  local orows = {}
  for _, o in ipairs(G.Others(g.id)) do
    orows[#orows + 1] = { icon = "person", name = "Result " .. (o.at and C.DayText(date("%Y-%m-%d", o.at)) or ""),
      sub = ns.FormatDuration(o.t) .. ", " .. (o.runs or 1) .. " runs" .. (o.lv and (", level " .. o.lv) or ""),
      vals = { perHour(G.PerHour({ time = o.t, coin = o.c, items = o.i }) or 0), "|cff8d8d96remove|r" },
      onClick = function() G.ForgetOther(g.id, o.k) MW.Refresh() end }
  end
  if #orows > 0 then
    place(p.others, p, 0, y)
    y = y + p.others:Set(w, { caption = { "Results from players", { "click one to remove it" } }, cols = { { "Gold / h", 90 }, { "", 60 } }, rows = orows }) + GAP
    p.others:Show()
  else
    p.others:Hide()
  end
  p.hero:Show() p.strip:Show() p.how:Show() p.measured:Show()
  p:SetHeight(y)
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
  b.open = W.Button(b, 110, "Open guide", function() local g = ns.Guides.Running() if g then filter.open = g.id MW.Refresh() end end)
  b.open:SetHeight(26)
  b.open:SetPoint("TOPRIGHT", b.stop, "TOPLEFT", -8, 0)
  -- Type chips: every guide type with how many guides it has.
  self.kinds = CreateFrame("Frame", nil, f)
  self.chips = C.Pool(function()
    local c = C.Card(self.kinds, true)
    c:SetHeight(28)
    c.value = false
    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetSize(14, 14)
    c.icon:SetPoint("LEFT", c, "LEFT", 9, 0)
    c.text = W.Text(c, 11, C.TEXT[1], C.TEXT[2], C.TEXT[3])
    c.text:SetPoint("LEFT", c, "LEFT", 28, 0)
    c:SetScript("OnClick", function(selfC) filter.kind = selfC.value MW.Refresh() end)
    return c
  end)
  self.capOwn = C.Label(f)
  self.capStart = C.Label(f)
  self.msgOwn = C.Para(f, 12, C.DIM)
  self.msgStart = C.Para(f, 12, C.DIM)
  self.cards = C.Pool(function() return newGuideCard(f) end)
  self.page = newPage(f)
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
    b.title:SetWidth(w - 54 - 290)
    b.stop:Show()
    b.open:SetShown(filter.open ~= g.id)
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
  b.open:Hide()
  b.minis:Hide()
  b.text:SetText("What you make is saved under the guide when you stop, so the gold per hour you see is measured, not guessed.")
  place(b.text, b, 54, 50)
  b.text:Show()
  local h = 50 + b.text.Fit(w - 54 - 16) + 14
  b:SetHeight(h)
  return h
end

local function entry(g)
  local G = ns.Guides
  local _, _, price = G.MainItem(g)
  return { g = g, m = G.Measured(g), price = price or 0, fits = (G.Fits(g)) }
end

-- Guides that pass the filter, best measured first.
local function entries(list, runId)
  local G = ns.Guides
  local items = {}
  for _, g in ipairs(list) do
    local fits = G.Fits(g)
    local hay = ((g.name or "") .. " " .. (g.zone or "") .. " " .. (g.instance or "")):lower()
    if (not filter.fits or fits or g.id == runId) and (filter.search == "" or hay:find(filter.search, 1, true))
      and (filter.kind == "all" or kindOf(g) == filter.kind) then
      items[#items + 1] = entry(g)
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

function V:Grid(w, y, list, runId)
  local cols = C.Columns(w, 280, GAP, 1, 3)
  local cw = math.floor((w - (cols - 1) * GAP) / cols)
  local col = 0
  for _, e in ipairs(list) do
    self.nc = self.nc + 1
    local c = self.cards(self.nc)
    place(c, self.f, col * (cw + GAP), y)
    c:Fill(col == cols - 1 and (w - col * (cw + GAP)) or cw, e, runId)
    c:Show()
    col = col + 1
    if col == cols then y, col = y + CARD_H + GAP, 0 end
  end
  if col > 0 then y = y + CARD_H + GAP end
  return y
end

-- The type chips, wrapping to more lines when the window is narrow.
function V:Kinds(w, y)
  local G = ns.Guides
  local counts, all = {}, 0
  for _, list in ipairs({ G.Own(), G.Starters() }) do
    for _, g in ipairs(list) do
      local k = kindOf(g)
      counts[k] = (counts[k] or 0) + 1
      all = all + 1
    end
  end
  local items = { { "all", "All", "more", all } }
  for _, k in ipairs(G.KINDS) do items[#items + 1] = { k[1], G.KIND_PLURAL[k[1]], G.KIND_ICON[k[1]], counts[k[1]] or 0 } end
  place(self.kinds, self.f, 0, y)
  local x, yy = 0, 0
  for i, it in ipairs(items) do
    local c = self.chips(i)
    c.value = it[1]
    local on = filter.kind == it[1]
    C.SetIcon(c.icon, it[3], on and C.GOLD or (it[4] > 0 and C.ICON or C.DIM))
    c.text:SetText(it[2] .. "  " .. DIM .. it[4] .. "|r")
    if on then c.text:SetTextColor(1, 0.9, 0.7)
    elseif it[4] > 0 then c.text:SetTextColor(C.TEXT[1], C.TEXT[2], C.TEXT[3])
    else c.text:SetTextColor(C.DIM[1], C.DIM[2], C.DIM[3]) end
    local cw = math.floor(28 + C.TextWidth(c.text, 60) + 12 + 0.5)
    c:SetWidth(cw)
    if x > 0 and x + cw > w then x, yy = 0, yy + 34 end
    place(c, self.kinds, x, yy)
    C.Select(c, on)
    c:Show()
    x = x + cw + 6
  end
  self.chips.HideFrom(#items + 1)
  local h = yy + 28
  self.kinds:SetSize(w, h)
  self.kinds:Show()
  return h
end

local GALLERY = { "kinds", "capOwn", "capStart", "msgOwn", "msgStart", "foot" }

function V:Render(w)
  local G = ns.Guides
  local f = self.f
  local _, run = G.Running()
  local runId = run and run.id
  self.nc = 0
  local open = filter.open and G.Get(filter.open)
  if filter.open and not open then filter.open = false end
  -- The banner shows on a guide page only while a guide runs.
  local y = 0
  if open and not runId then self.banner:Hide() else y = self:Banner(w) + GAP self.banner:Show() end
  if open then
    for _, k in ipairs(GALLERY) do self[k]:Hide() end
    self.cards.HideFrom(1)
    place(self.page, f, 0, y)
    y = y + fillPage(self.page, w, entry(open), runId)
    self.page:Show()
    return y + 6
  end
  self.page:Hide()

  y = y + self:Kinds(w, y) + GAP

  self.capOwn:SetText(C.Caption("Your guides", { "made by you or shared with you" }))
  place(self.capOwn, f, 2, y)
  self.capOwn:Show()
  y = y + 20
  local own = G.Own()
  local list = entries(own, runId)
  if #list == 0 then
    self.msgOwn:SetText(#own == 0 and "None yet. Make one from a farm session (Farms tab, click a past session), press New guide, or Import one. "
      .. "A guide can be a gathering route, a kill farm, a dungeon run, a fishing spot or anything else that makes gold."
      or "None match. Pick another type, turn off \"Fits this character\" or clear the search.")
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
  self.capStart:Show()
  y = y + 20
  list = entries(G.Starters(), runId)
  if #list == 0 then
    self.msgStart:SetText((filter.kind ~= "all" and filter.kind ~= "gather") and "Starter guides are all gathering guides. Guides of this type come from you and other players: press New guide or Import."
      or filter.fits and "None fit this character: they are for Mining and Herbalism. Turn off \"Fits this character\" to see them all."
      or "None match the search.")
    place(self.msgStart, f, 2, y)
    y = y + self.msgStart.Fit(w - 4) + 14
    self.msgStart:Show()
  else
    self.msgStart:Hide()
    y = self:Grid(w, y, list, runId)
  end
  self.cards.HideFrom(self.nc + 1)

  self.foot:SetText("Gold per hour is measured at today's prices: your own runs first, then results other players sent you, then the author's run.")
  place(self.foot, f, 2, y)
  self.foot:Show()
  y = y + self.foot.Fit(w - 4)
  return y + 6
end
