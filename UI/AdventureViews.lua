-- Reputation tab as cards: gains today and this week, goals, the picked
-- faction with its bar, pace, goal and alts, and every faction by group.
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
local function n(v) return BreakUpLargeNumbers(math.floor((v or 0) + 0.5)) end
local function signed(v) return (v >= 0 and "+" or "-") .. n(math.abs(v)) end
local DIM = C.Hex(C.DIM)

---------------------------------------------------------------------------
-- Reputation
---------------------------------------------------------------------------
local Rp = {}
MW.views.Reputation = Rp
local ui = MW.repUI or { pick = false, folded = {} }
MW.repUI = ui

local function standingText(f)
  local R = ns.Reputation
  return C.Hex(R.Color(f.reaction)) .. R.Name(f.reaction) .. "|r"
end

function Rp:Build(f)
  self.f = f
  self.strip = C.Strip(f, 4)
  self.gain = C.Breakdown(f, C.GOLD)
  self.goals = C.List(f)
  self.note = C.Card(f)
  self.note.text = C.Para(self.note, 12, C.SUB)
  self.note.text:SetPoint("TOPLEFT", self.note, "TOPLEFT", 14, -14)
  self.groups = C.Pool(function() return C.List(f) end)
  -- Picked faction.
  local d = C.Card(f)
  self.detail = d
  d.box = C.IconBox(d, 30)
  d.box:SetPoint("TOPLEFT", d, "TOPLEFT", 14, -14)
  d.cap = C.Label(d)
  d.cap:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -14)
  d.title = W.Text(d, 15, 1, 1, 1)
  d.title:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -28)
  d.close = W.Button(d, 70, "Close", function() ui.pick = false MW.Refresh() end)
  d.close:SetHeight(24)
  d.close:SetPoint("TOPRIGHT", d, "TOPRIGHT", -14, -14)
  d.watch = W.Button(d, 150, "Show on the rep bar", function() if ui.pick then ns.Reputation.Watch(ui.pick) MW.Refresh() end end)
  d.watch:SetHeight(24)
  d.watch:SetPoint("TOPRIGHT", d.close, "TOPLEFT", -8, 0)
  d.bar = C.Bar(d, 10)
  d.barText = W.Text(d, 11, C.SUB[1], C.SUB[2], C.SUB[3])
  d.minis = C.Minis(d, 4)
  d.goalCap = C.Label(d)
  d.goal = C.Switch(d, { { 0, "No goal" }, { 5, "Friendly" }, { 6, "Honored" }, { 7, "Revered" }, { 8, "Exalted" } },
    function() return ui.pick and ns.Reputation.Goal(ui.pick) or 0 end,
    function(v) if ui.pick then ns.Reputation.SetGoal(ui.pick, v) MW.Refresh() end end)
  d.src = C.Breakdown(d, C.BLUE)
  d.alts = C.List(d)
end

function Rp:Detail(w, y, f)
  local R, d = ns.Reputation, self.detail
  place(d, self.f, 0, y)
  d:SetWidth(w)
  d.box:SetIcon("banner", R.Color(f.reaction))
  d.cap:SetText(C.Caption("Reputation", f.group and { f.group } or nil))
  d.title:SetText(f.name .. "  " .. standingText(f) .. (f.war and ("  |cffd05050at war|r") or ""))
  d.title:SetWidth(w - 54 - 260)
  d.watch:SetShown(not ns.IsViewingOther() and not f.watched)
  local done, need, frac = R.Progress(f)
  place(d.bar, d, 16, 62)
  local col = R.Color(f.reaction)
  d.bar:Set(w - 32, { { frac, col } })
  local barText = f.reaction == 8 and "Exalted: the top of the ladder" or (n(done) .. " / " .. n(need) .. " to " .. R.Name((f.reaction or 4) + 1))
  d.barText:SetText(barText)
  place(d.barText, d, 16, 78)
  local today = R.Today()[f.id]
  local week = R.Week()[f.id]
  local ph = (not ns.IsViewingOther()) and R.PerHour(f.id)
  local eta = (not ns.IsViewingOther()) and R.ETA(f)
  place(d.minis, d, 16, 100)
  d.minis:Set(w - 32, {
    { "Today", today and signed(today.n) or "-" },
    { "Last 7 days", week and signed(week.n) or "-" },
    { "Per hour", ph and n(ph) or "-", "Per hour", "Rep this session divided by the session time." },
    { "Next standing", eta and ns.FormatDuration(eta):gsub(" %d+s$", "") or "-", "Next standing", "At this session's pace." },
  })
  local yy = 100 + C.MINI_H + 12
  d.goalCap:SetText(C.Caption("Goal"))
  place(d.goalCap, d, 16, yy + 5)
  d.goal.Refresh()
  place(d.goal, d, 60, yy)
  local goal = R.Goal(f.id)
  d.goal:SetShown(not ns.IsViewingOther())
  d.goalCap:SetShown(not ns.IsViewingOther())
  if not ns.IsViewingOther() then
    yy = yy + 34
    if goal and f.reaction < goal then
      local left = R.ToGoal(f, goal)
      d.barText:SetText(barText .. "    " .. DIM .. "goal " .. R.Name(goal) .. ": " .. n(left) .. " to go" ..
        (ph and (", about " .. ns.FormatDuration(left * 3600 / ph):gsub(" %d+s$", "")) or "") .. "|r")
    end
  end
  local half = w >= 640
  local cw = half and math.floor((w - 16 - GAP) / 2) or (w - 16)
  local src = week and {
    { icon = "quest", name = "Quests", value = math.max(week.quest, 0) },
    { icon = "door", name = "Dungeons and raids", value = math.max(week.instance, 0) },
    { icon = "sword", name = "Open world (kills, turn-ins)", value = math.max(week.world, 0) },
  } or {}
  for i = #src, 1, -1 do src[i].text = n(src[i].value) if src[i].value <= 0 then table.remove(src, i) end end
  place(d.src, d, 8, yy)
  local h1 = d.src:Set(cw, { "Where it came from", { "last 7 days" } }, nil, src, "Nothing gained in the last 7 days.")
  local rows = {}
  for _, a in ipairs(R.Alts(f.id)) do
    local dn, nd = R.Progress(a)
    rows[#rows + 1] = { icon = "person", iconColor = a.key == ns.ViewKey() and C.GOLD or nil, name = ns.CharLabel(a.key),
      sub = (a.reaction == 8 and "" or (n(dn) .. " / " .. n(nd))), vals = { standingText(a) } }
  end
  local h2
  if half then
    place(d.alts, d, 8 + cw + GAP, yy)
    h2 = d.alts:Set(w - 16 - cw - GAP, { caption = "Your characters", cols = { { "", 90 } }, rows = rows })
    yy = yy + math.max(h1, h2) + 8
  else
    yy = yy + h1 + 8
    place(d.alts, d, 8, yy)
    yy = yy + d.alts:Set(cw, { caption = "Your characters", cols = { { "", 90 } }, rows = rows }) + 8
  end
  d.alts:Show() d.src:Show()
  d:SetHeight(yy + 4)
  d:Show()
  return yy + 4
end

function Rp:Render(w)
  local R, f = ns.Reputation, self.f
  local list = R.List()
  local byId = {}
  for _, e in ipairs(list) do byId[e.id] = e end
  local today, week = R.Today(), R.Week()
  local tSum, tN, wSum, exalted = 0, 0, 0, 0
  for _, g in pairs(today) do if g.n > 0 then tSum, tN = tSum + g.n, tN + 1 end end
  for _, g in pairs(week) do if g.n > 0 then wSum = wSum + g.n end end
  for _, e in ipairs(list) do if e.reaction == 8 then exalted = exalted + 1 end end
  local best, bestPH
  if not ns.IsViewingOther() then
    for id in pairs(R.session.gains) do
      local ph = R.PerHour(id)
      if ph and (not bestPH or ph > bestPH) and byId[id] then best, bestPH = byId[id], ph end
    end
  end
  self.strip:Set(w, {
    { "Gained today", n(tSum), tN == 1 and "1 faction" or (tN .. " factions") },
    { "Last 7 days", n(wSum), "all factions" },
    { "Best this session", bestPH and (n(bestPH) .. DIM .. "/h|r") or "-", best and best.name or "gain some rep to see it" },
    { "Exalted", tostring(exalted), "of " .. #list .. " factions" },
  })
  place(self.strip, f, 0, 0)
  local y = C.STRIP_H + GAP

  if #list == 0 then
    self.note.text:SetText("No reputations read yet. They load when you log in on a character; open your reputation window once if this stays empty.")
    place(self.note, f, 0, y)
    self.note:SetWidth(w)
    local h = self.note.text.Fit(w - 28) + 28
    self.note:SetHeight(h)
    self.note:Show()
    self.gain:Hide() self.goals:Hide() self.detail:Hide() self.groups.HideFrom(1)
    return y + h + 6
  end
  self.note:Hide()

  local sel = ui.pick and byId[ui.pick]
  if ui.pick and not sel then ui.pick = false end
  if sel then y = y + self:Detail(w, y, sel) + GAP else self.detail:Hide() end

  -- Goals of the character you play.
  local grows = {}
  if not ns.IsViewingOther() then
    for id, goal in pairs(ns.db.settings.repGoals and ns.db.settings.repGoals[ns.charKey] or {}) do
      local e = byId[id]
      if e then
        local left = R.ToGoal(e, goal)
        local ph = R.PerHour(id)
        grows[#grows + 1] = { icon = "star", iconColor = C.GOLD, name = e.name, sub = standingText(e) .. "  to  " .. R.Name(goal)
          .. (ph and (C.SEP .. "about " .. ns.FormatDuration(left * 3600 / ph):gsub(" %d+s$", "") .. " at this pace") or ""),
          vals = { n(left) }, onClick = function() ui.pick = id MW.Refresh() end }
      end
    end
    table.sort(grows, function(a, b) return a.name < b.name end)
  end
  if #grows > 0 then
    place(self.goals, f, 0, y)
    y = y + self.goals:Set(w, { caption = { "Goals", { "set one on a faction" } }, cols = { { "Rep to go", 90 } }, rows = grows }) + GAP
    self.goals:Show()
  else
    self.goals:Hide()
  end

  -- Gains this week.
  local entries = {}
  for id, g in pairs(week) do
    local e = byId[id]
    if e and g.n > 0 then
      local t = today[id]
      entries[#entries + 1] = { icon = "banner", iconColor = R.Color(e.reaction), name = e.name, value = g.n,
        side = t and t.n > 0 and ("+" .. n(t.n) .. " today") or "", text = "+" .. n(g.n) }
    end
  end
  table.sort(entries, function(a, b) return a.value > b.value end)
  place(self.gain, f, 0, y)
  y = y + self.gain:Set(w, { "Gained", { "last 7 days" } }, "+" .. n(wSum), entries, "No reputation gained in the last 7 days.") + GAP
  self.gain:Show()

  -- Every faction by group, A to Z.
  local groups, order = {}, {}
  for _, e in ipairs(list) do
    local gname = e.group or "Other"
    if not groups[gname] then groups[gname] = {} order[#order + 1] = gname end
    table.insert(groups[gname], e)
  end
  for i, gname in ipairs(order) do
    local rows = {}
    local folded = ui.folded[gname]
    if not folded then
      for _, e in ipairs(groups[gname]) do
        local dn, nd = R.Progress(e)
        local t = today[e.id]
        rows[#rows + 1] = { icon = "banner", iconColor = R.Color(e.reaction), name = e.name .. (e.war and "  |cffd05050at war|r" or ""),
          sub = (e.reaction == 8 and "top standing" or (n(dn) .. " / " .. n(nd) .. " to " .. R.Name((e.reaction or 4) + 1)))
            .. (t and t.n ~= 0 and (C.SEP .. signed(t.n) .. " today") or "") .. ((R.Goal(e.id) and not ns.IsViewingOther()) and (C.SEP .. "goal " .. R.Name(R.Goal(e.id))) or ""),
          vals = { standingText(e) }, onClick = function() ui.pick = (ui.pick ~= e.id) and e.id or false MW.Refresh() end }
      end
    end
    local card = self.groups(i)
    place(card, f, 0, y)
    y = y + card:Set(w, { caption = { gname, { #groups[gname] .. (#groups[gname] == 1 and " faction" or " factions") } }, note = not folded and "click one for details" or nil,
      cols = { { "", 90 } }, rows = rows, onCaption = function() ui.folded[gname] = not folded or nil MW.Refresh() end, collapsed = folded }) + GAP
    card:Show()
  end
  self.groups.HideFrom(#order + 1)
  return y - GAP + 6
end

---------------------------------------------------------------------------
-- Shared bits for the Characters and Leveling tabs
---------------------------------------------------------------------------
local function short(sec)
  sec = math.floor(sec or 0)
  if sec < 60 then return sec > 0 and "<1m" or "0m" end
  local h, m = math.floor(sec / 3600), math.floor((sec % 3600) / 60)
  if h >= 100 then return BreakUpLargeNumbers(h) .. "h" end
  if h > 0 then return h .. "h " .. m .. "m" end
  return m .. "m"
end
local function ago(t)
  if not t then return "never" end
  local d = time() - t
  if d < 120 then return "just now" end
  if d < 3600 then return math.floor(d / 60) .. " min ago" end
  if d < 86400 then return math.floor(d / 3600) .. " h ago" end
  local days = math.floor(d / 86400)
  return days == 1 and "yesterday" or (days .. " days ago")
end
local function coins(c) return ns.FormatCoins(c or 0, (c or 0) >= 10000) end
local function hint(text) return function(tt) tt:AddLine(text, 0.6, 0.6, 0.64, true) end end
local function classColor(c)
  local cc = c and c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
  return cc and { cc.r, cc.g, cc.b } or nil
end
local function restedPct(c)
  if not (c.rested and c.xpMax and c.xpMax > 0) then return nil end
  -- Rested keeps growing while a character is logged out.
  local rested = ns.Upkeep and ns.Upkeep.RestedNow(c) or c.rested
  return math.min(150, math.floor(rested * 100 / c.xpMax + 0.5))
end
local function cardButton(parent, width, text, onClick)
  local b = W.Button(parent, width, text, onClick)
  b:SetHeight(24)
  return b
end

---------------------------------------------------------------------------
-- Characters: every character at a glance, time played, lockouts and the
-- keep-stocked rules for the picked one.
---------------------------------------------------------------------------
local Cv = {}
MW.views.Characters = Cv
local chUI = MW.charUI or { pick = false }
MW.charUI = chUI

StaticPopupDialogs["LEDGEROFAZEROTH_KEEP"] = {
  text = "Keep how many of which item on %s? Type the amount and the item name or ID, for example: 20 Heavy Leather. Your other characters top it up from the Send to alts panel whenever it runs low.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 80,
  OnAccept = function(self, key)
    local box = self.editBox or self.EditBox
    MW.AddKeepStocked(key, box and box:GetText())
  end,
  EditBoxOnEnterPressed = function(self, key)
    MW.AddKeepStocked(key, self:GetText())
    self:GetParent():Hide()
  end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

function MW.AddKeepStocked(key, text)
  if type(text) ~= "string" then return end
  local qty, rest = text:match("^%s*(%d+)%s*[xX]?%s+(.+)$")
  local id = rest and ns.Mailer.ItemFromText(rest)
  if not (qty and id) then
    ns.Print("Could not read that. Type an amount and an item you have seen, for example: 20 Heavy Leather")
    return
  end
  ns.Inventory.Want(id, tonumber(qty), key, true)
  ns.Print("Keeping " .. qty .. " " .. ns.Inventory.Name(id) .. " stocked on " .. ns.CharLabel(key) .. ".")
  MW.Refresh()
end

function Cv:Build(f)
  self.f = f
  self.strip = C.Strip(f, 4)
  self.list = C.List(f)
  self.locks = C.List(f)
  self.time = C.Breakdown(f, C.BLUE)
  local d = C.Card(f)
  self.detail = d
  d.box = C.IconBox(d, 30)
  d.box:SetPoint("TOPLEFT", d, "TOPLEFT", 14, -14)
  d.cap = C.Label(d)
  d.cap:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -14)
  d.title = W.Text(d, 15, 1, 1, 1)
  d.title:SetPoint("TOPLEFT", d, "TOPLEFT", 54, -28)
  d.close = cardButton(d, 70, "Close", function() chUI.pick = false MW.Refresh() end)
  d.close:SetPoint("TOPRIGHT", d, "TOPRIGHT", -14, -14)
  d.played = cardButton(d, 120, "Read /played", function() ns.Characters.AskPlayed() end)
  d.played:SetPoint("TOPRIGHT", d.close, "TOPLEFT", -8, 0)
  d.keep = cardButton(d, 150, "Keep an item stocked", function()
    if chUI.pick then StaticPopup_Show("LEDGEROFAZEROTH_KEEP", ns.CharLabel(chUI.pick), nil, chUI.pick) end
  end)
  d.keep:SetPoint("TOPRIGHT", d.played, "TOPLEFT", -8, 0)
  d.minis = C.Minis(d, 4)
  d.split = C.Breakdown(d, C.BLUE)
  d.profs = C.List(d)
  d.locks = C.List(d)
  d.stock = C.List(d)
end

local function weekSplit(key)
  local p = ns.Characters.Played(key, ns.Characters.WeekKey())
  return p
end
local function splitEntries(p)
  local e = {
    { icon = "pick", name = "Farming (farm sessions)", value = p.farm },
    { icon = "door", name = "Dungeons, raids and battlegrounds", value = p.instance },
    { icon = "globe", name = "Out in the world", value = p.world },
    { icon = "hourglass", name = "Away (AFK)", value = p.afk },
  }
  for i = #e, 1, -1 do
    if (e[i].value or 0) < 60 then table.remove(e, i) else e[i].text = short(e[i].value) end
  end
  return e
end

function Cv:Detail(w, y, key)
  local Ch, d, c = ns.Characters, self.detail, ns.db.chars[key]
  place(d, self.f, 0, y)
  d:SetWidth(w)
  d.box:SetIcon("person", classColor(c) or C.GOLD)
  d.cap:SetText(C.Caption("Character", { key == ns.charKey and "you are on this one" or ("last seen " .. ago(c.lastSeen)) }))
  d.title:SetText(ns.CharLabel(key) .. "  " .. DIM .. "level " .. (c.level or "?") .. (c.race and (" " .. c.race) or "") .. "|r")
  d.title:SetWidth(w - 54 - 380)
  d.played:SetShown(key == ns.charKey)
  local week = weekSplit(key)
  local total = Ch.Total(key)
  local rp = restedPct(c)
  place(d.minis, d, 16, 62)
  d.minis:Set(w - 32, {
    { "Gold", coins(c.gold) },
    { "Played in total", total and short(total) or "-", "Played in total", "From /played. Use the Read /played button (the game prints the line in chat), or turn it on at login in Options." },
    { "Played this week", short(week.t), "Played this week", "The last 7 days, counted by Ledger while you play." },
    { "Rested", rp and (rp .. "%" .. DIM .. " of a level|r") or "-" },
  })
  local yy = 62 + C.MINI_H + 12
  local half = w >= 640
  local cw = half and math.floor((w - 16 - GAP) / 2) or (w - 16)
  -- Left: time split. Right: professions.
  place(d.split, d, 8, yy)
  local h1 = d.split:Set(cw, { "Time this week", { "what you did" } }, short(week.t), splitEntries(week), "No play time counted in the last 7 days.")
  local prows = {}
  for _, p in ipairs(c.professions or {}) do
    prows[#prows + 1] = { icon = "anvil", name = p.name, vals = { (p.level or "?") .. DIM .. " / " .. (p.max or "?") .. "|r" } }
  end
  local x2, y2 = 8, yy
  if half then x2 = 8 + cw + GAP else y2 = yy + h1 + 8 end
  place(d.profs, d, x2, y2)
  local h2 = d.profs:Set(half and (w - 16 - cw - GAP) or cw, { caption = "Professions", cols = { { "Skill", 90 } }, rows = prows,
    empty = "None read yet. Log in on this character once." })
  yy = half and (yy + math.max(h1, h2) + 8) or (y2 + h2 + 8)
  -- Lockouts.
  local lrows = {}
  for _, l in ipairs(Ch.Lockouts()) do
    if l.key == key then
      lrows[#lrows + 1] = { icon = l.raid and "skull" or "door", name = l.name, sub = (l.diff or "") .. ((l.total or 0) > 0 and (C.SEP .. (l.killed or 0) .. "/" .. l.total .. " bosses") or ""),
        vals = { short(l.reset - time()) } }
    end
  end
  place(d.locks, d, 8, yy)
  yy = yy + d.locks:Set(w - 16, { caption = "Lockouts", cols = { { "Resets in", 90 } }, rows = lrows, empty = "No saved instances." }) + 8
  -- Keep stocked.
  local srows = {}
  local Inv = ns.Inventory
  for _, wt in ipairs(Inv.Wants()) do
    if wt.key == key and wt.keep then
      local a, b = Inv.Count(key, wt.id)
      srows[#srows + 1] = { gameIcon = select(10, ns.GetItemInfo(wt.id)) or 134400, name = Inv.Name(wt.id),
        sub = "keep " .. wt.qty .. C.SEP .. "has " .. (a + b), vals = { wt.missing > 0 and ("|cffff8040" .. wt.missing .. " short|r") or "|cff40ff40stocked|r" },
        link = ns.Prices.LinkFor(wt.id), tip = hint("Right-click for options, such as to stop keeping it stocked."),
        menu = { { sep = true }, { text = "Stop keeping it stocked", fn = function() Inv.Want(wt.id, 0, key) MW.Refresh() end } } }
    end
  end
  table.sort(srows, function(a, b) return a.name < b.name end)
  place(d.stock, d, 8, yy)
  yy = yy + d.stock:Set(w - 16, { caption = { "Keep stocked", { "your alts top it up by mail" } }, note = #srows > 0 and "right-click to remove" or nil,
    cols = { { "", 90 } }, rows = srows, empty = "Nothing yet. Use Keep an item stocked, for example 20 potions or a stack of reagents." }) + 8
  d.split:Show() d.profs:Show() d.locks:Show() d.stock:Show()
  d:SetHeight(yy + 4)
  d:Show()
  return yy + 4
end

function Cv:Render(w)
  local Ch, f = ns.Characters, self.f
  local list = Ch.List()
  local gold, weekT, levels = 0, 0, 0
  for _, e in ipairs(list) do
    gold = gold + (e.c.gold or 0)
    weekT = weekT + weekSplit(e.key).t
    levels = levels + (e.c.level or 0)
  end
  local inst = Ch.InstancesThisHour()
  self.strip:Set(w, {
    { "Characters", tostring(#list), levels .. " levels in total" },
    { "Gold on all", coins(gold), "carried, not counting bags and banks" },
    { "Played this week", short(weekT), "all characters, counted by Ledger" },
    { "Instances this hour", tostring(inst), inst >= 4 and "|cffff8040close to the usual cap of 5|r" or "the usual cap is 5 an hour",
      tip = hint("Dungeons and raids entered in the last hour on your account. Classic caps this at 5 an hour; Forever has not been checked.") },
  })
  place(self.strip, f, 0, 0)
  local y = C.STRIP_H + GAP
  if chUI.pick and not ns.db.chars[chUI.pick] then chUI.pick = false end
  if chUI.pick then y = y + self:Detail(w, y, chUI.pick) + GAP else self.detail:Hide() end

  local rows = {}
  for _, e in ipairs(list) do
    local c, key = e.c, e.key
    local rp = restedPct(c)
    local xpPct = c.xpMax and c.xpMax > 0 and math.floor((c.xp or 0) * 100 / c.xpMax) or nil
    local parts = { "level " .. (c.level or "?") .. (xpPct and xpPct > 0 and (" (" .. xpPct .. "%)") or "") }
    if c.zone then parts[#parts + 1] = c.zone end
    parts[#parts + 1] = key == ns.charKey and "|cff40ff40playing now|r" or ago(c.lastSeen)
    if rp and rp > 0 then parts[#parts + 1] = "|cff6fa8ff" .. rp .. "% rested|r" end
    local nl = 0
    for _, l in ipairs(Ch.Lockouts()) do if l.key == key then nl = nl + 1 end end
    if nl > 0 then parts[#parts + 1] = nl .. (nl == 1 and " lockout" or " lockouts") end
    rows[#rows + 1] = { icon = "person", iconColor = classColor(c), name = ns.CharLabel(key), sub = table.concat(parts, C.SEP),
      vals = { short(weekSplit(key).t), coins(c.gold) },
      onClick = function() chUI.pick = (chUI.pick ~= key) and key or false MW.Refresh() end }
  end
  place(self.list, f, 0, y)
  y = y + self.list:Set(w, { caption = { "Your characters", { "playing now first, then by level" } }, note = "click one for details",
    cols = { { "This week", 90 }, { "Gold", 110 } }, rows = rows }) + GAP
  self.list:Show()

  -- Account time split this week.
  local sum = { t = 0, farm = 0, instance = 0, world = 0, afk = 0 }
  for _, e in ipairs(list) do
    local p = weekSplit(e.key)
    for k in pairs(sum) do sum[k] = sum[k] + (p[k] or 0) end
  end
  place(self.time, f, 0, y)
  y = y + self.time:Set(w, { "Where the time went", { "last 7 days, all characters" } }, short(sum.t), splitEntries(sum), "No play time counted yet. Ledger counts it from 1.5.0 on.") + GAP
  self.time:Show()

  -- Lockouts on every character.
  local lrows = {}
  for _, l in ipairs(Ch.Lockouts()) do
    lrows[#lrows + 1] = { icon = l.raid and "skull" or "door", name = l.name .. (l.diff and l.diff ~= "" and (DIM .. "  " .. l.diff .. "|r") or ""),
      sub = ns.CharLabel(l.key) .. ((l.total or 0) > 0 and (C.SEP .. (l.killed or 0) .. "/" .. l.total .. " bosses") or ""), vals = { short(l.reset - time()) } }
  end
  place(self.locks, f, 0, y)
  y = y + self.locks:Set(w, { caption = { "Lockouts", { "soonest reset first" } }, cols = { { "Resets in", 90 } }, rows = lrows,
    empty = "No saved instances on any character. They are read when you log in on each one." }) + GAP
  self.locks:Show()
  return y - GAP + 6
end

---------------------------------------------------------------------------
-- Leveling: this level, a journal of past levels and what quests paid.
---------------------------------------------------------------------------
local Lv = {}
MW.views.Leveling = Lv

function Lv:Build(f)
  self.f = f
  self.strip = C.Strip(f, 4)
  self.mix = C.Breakdown(f, C.BLUE)
  self.journal = C.List(f)
  self.qcard = C.Card(f)
  self.qcard.cap = C.Label(self.qcard)
  self.qcard.cap:SetPoint("TOPLEFT", self.qcard, "TOPLEFT", 14, -12)
  self.qcard.minis = C.Minis(self.qcard, 4)
  self.quests = C.List(f)
  self.log = C.List(f)
end

function Lv:Render(w)
  local L, f = ns.Leveling, self.f
  local c = ns.ViewChar()
  local mine = not ns.IsViewingOther()
  local S = ns.Session
  local level = c.level or (mine and ns.MyLevel()) or 0
  local xp, xpMax = c.xp or 0, c.xpMax or 0
  if mine and UnitXP then xp, xpMax = UnitXP("player"), UnitXPMax("player") end
  local pct = xpMax > 0 and math.floor(xp * 100 / xpMax) or 0
  local xph = mine and S and S.XPPerHour() or 0
  local ttl = mine and S and S.TimeToLevel() or nil
  local rp = restedPct(c)
  local maxed = xpMax == 0 or (GetMaxPlayerLevel and level >= GetMaxPlayerLevel())
  self.strip:Set(w, {
    { "Level", tostring(level), maxed and "top level" or (pct .. "% into it, " .. n(xpMax - xp) .. " XP to go") },
    { "XP per hour", xph > 0 and n(xph) or "-", "this play session" },
    { "Next level", (ttl and ttl > 0 and not maxed) and short(ttl) or "-", "at this session's pace" },
    { "Rested", rp and (rp .. "%") or "-", "of a level, doubles kill XP" },
  })
  place(self.strip, f, 0, 0)
  local y = C.STRIP_H + GAP

  -- XP mix at this level.
  local levels = L.Levels(ns.ViewKey())
  local cur
  for _, e in ipairs(levels) do if e.level == level then cur = e end end
  local mix = {}
  if cur then
    local tot = (cur.quest or 0) + (cur.kill or 0) + (cur.other or 0)
    for _, s in ipairs({ { "quest", "Quests", cur.quest }, { "sword", "Kills", cur.kill }, { "spark", "Other (exploring, gathering)", cur.other } }) do
      if (s[3] or 0) > 0 then mix[#mix + 1] = { icon = s[1], name = s[2], value = s[3], text = n(s[3]) .. " XP" } end
    end
    place(self.mix, f, 0, y)
    y = y + self.mix:Set(w, { "XP at level " .. level, { "where it came from" } }, n(tot), mix, "No XP counted at this level yet.") + GAP
    self.mix:Show()
  else
    self.mix:Hide()
  end

  -- Level journal.
  local rows = {}
  for _, e in ipairs(levels) do
    local tot = (e.quest or 0) + (e.kill or 0) + (e.other or 0)
    local qp = tot > 0 and math.floor((e.quest or 0) * 100 / tot + 0.5) or nil
    local sub = {}
    if e.done then sub[#sub + 1] = "done " .. date("%d %b", e.done) else sub[#sub + 1] = "|cff40ff40now|r" end
    if qp then sub[#sub + 1] = qp .. "% quests, " .. (100 - qp) .. "% kills and other" end
    if (e.gold or 0) > 0 then sub[#sub + 1] = coins(e.gold) .. " earned" end
    rows[#rows + 1] = { icon = e.done and "check" or "up", iconColor = not e.done and C.GOLD or nil, name = "Level " .. e.level,
      sub = table.concat(sub, C.SEP), vals = { (e.secs or 0) > 0 and short(e.secs) or "-" } }
  end
  place(self.journal, f, 0, y)
  y = y + self.journal:Set(w, { caption = { "Level journal", { "newest first" } }, cols = { { "Played", 90 } }, rows = rows,
    empty = "Levels are written down from 1.5.0 on, starting with the one you are on.", emptyIcon = "up" }) + GAP
  self.journal:Show()

  -- Quest totals.
  local q = self.qcard
  local week = L.QuestTotals(time() - 7 * 86400, ns.ViewKey())
  local all = L.QuestTotals(nil, ns.ViewKey())
  place(q, f, 0, y)
  q:SetWidth(w)
  q.cap:SetText(C.Caption("Quests", { "last 7 days" }))
  place(q.minis, q, 14, 34)
  q.minis:Set(w - 28, {
    { "Turned in", tostring(week.n), "Turned in", all.n .. " since Ledger started counting." },
    { "Quest gold", coins(week.money), "Quest gold", "Gold paid by the quests themselves. In total: " .. ns.FormatMoney(all.money, true) },
    { "Reward items", coins(week.reward), "Reward items", "What the rewards you picked are worth (auction price, else vendor)." },
    { "Per quest", week.timed > 0 and short(week.secs / week.timed) or "-", "Per quest", "From picking a quest up to turning it in, for quests done within 4 hours." },
  })
  q:SetHeight(34 + C.MINI_H + 14)
  q:Show()
  y = y + 34 + C.MINI_H + 14 + GAP

  -- Recent quests.
  local qrows = {}
  for i, r in ipairs(L.Quests(ns.ViewKey())) do
    if i > 500 then break end
    local sub = { date("%d %b %H:%M", r.t) }
    if r.zone then sub[#sub + 1] = r.zone end
    if (r.xp or 0) > 0 then sub[#sub + 1] = n(r.xp) .. " XP" end
    if r.secs and r.secs >= 30 and r.secs < 4 * 3600 then sub[#sub + 1] = short(r.secs) end
    if r.bestValue then sub[#sub + 1] = "|cffff8040a reward worth " .. ns.FormatMoney(r.bestValue, true) .. " was on offer|r" end
    qrows[#qrows + 1] = { icon = "quest", name = r.name or ("Quest " .. (r.id or "?")), sub = table.concat(sub, C.SEP),
      vals = { coins((r.money or 0) + (r.rewardValue or 0)) }, link = r.reward }
  end
  place(self.quests, f, 0, y)
  y = y + self.quests:Set(w, { caption = { "Recent quests", { "gold and reward value" } }, cols = { { "Paid", 110 } }, rows = qrows,
    empty = "No quests turned in since 1.5.0.", emptyIcon = "quest" }) + GAP
  self.quests:Show()

  -- What your quest log pays (only for the character you play).
  if mine then
    local lv = L.LogValue()
    local lrows = {}
    for i, e in ipairs(lv.list) do
      if i > 12 then break end
      if e.money + e.items > 0 then
        lrows[#lrows + 1] = { icon = "note", name = e.name or ("Quest " .. e.id), sub = e.level and ("level " .. e.level) or nil,
          vals = { coins(e.money + e.items) } }
      end
    end
    place(self.log, f, 0, y)
    y = y + self.log:Set(w, { caption = { "Your quest log", { lv.n .. " quests, about " .. ns.FormatMoney(lv.money + lv.items, true) .. " in gold and rewards" } },
      cols = { { "Worth", 110 } }, rows = lrows, empty = "Nothing in your quest log pays gold or a reward with a price." }) + GAP
    self.log:Show()
  else
    self.log:Hide()
  end
  return y - GAP + 6
end
