-- Guide editor: name, who it is for, route, nodes, items to watch and a
-- description. Opened from a farm session (Farms tab), from New guide on
-- the Guides tab, or to change one of your own guides.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local UI = ns.UI
local GE = {}
ns.GuideEditor = GE

local WIDTH, HEIGHT, LABEL_X, CTL_X = 760, 790, 22, 150
local frame
local cur -- { guide = draft, source = farm session record or nil, route = choice, nodesOn, itemsOn }

local function itemName(id)
  local name = ns.GetItemInfo(id)
  return name or ("item " .. id)
end

local function input(parent, width, numeric, maxLetters)
  local W = UI.W
  local box = CreateFrame("EditBox", nil, parent)
  ns.Theme.Edit(box)
  box:SetSize(width, 26)
  W.Box(box)
  box:SetFontObject(GameFontHighlightSmall)
  box:SetTextInsets(8, 8, 0, 0)
  box:SetAutoFocus(false)
  if numeric and box.SetNumeric then box:SetNumeric(true) end
  if box.SetMaxLetters then box:SetMaxLetters(maxLetters or 60) end
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnTabPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
  box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
  return box
end

local function label(text, y)
  local fs = UI.W.Text(frame, 12, 0.85, 0.85, 0.88)
  fs:SetPoint("TOPLEFT", LABEL_X, y - 6)
  fs:SetText(text)
  return fs
end

-- Route choices: none, the nodes you gathered, the guide's own, known spawns
-- of its nodes, or one of your saved routes.
local function routeOptions()
  local g, src = cur.guide, cur.source
  local opts = { { "none", "No route" } }
  local spots = 0
  for _, s in ipairs(src and src.spots or {}) do if s[1] == src.map then spots = spots + 1 end end
  if spots >= 2 then opts[#opts + 1] = { "spots", "Through the " .. spots .. " nodes you gathered" } end
  if g.route then opts[#opts + 1] = { "keep", "Keep the guide's route" } end
  if g.map and g.nodes and #g.nodes > 0 then opts[#opts + 1] = { "auto", "Through every known spawn of its nodes" } end
  for i, r in ipairs(ns.Routes.All()) do
    if not r.guide then opts[#opts + 1] = { "r:" .. i, r.name .. "  (" .. ns.Routes.MapName(r.map) .. ")" } end
  end
  return opts
end

-- Pick from the choices actually on offer, so the default always exists.
local function defaultRoute(opts)
  local have = {}
  for _, o in ipairs(opts) do have[o[1]] = true end
  for _, k in ipairs({ "keep", "spots", "auto" }) do
    if have[k] then return k end
  end
  return "none"
end

local function refreshLists()
  local g = cur.guide
  local nodes = g.nodes or {}
  frame.nodesText:SetText(#nodes > 0 and table.concat(nodes, ", ") or "|cff777777None. Pick a route made for some nodes, or gather some in a farm session first.|r")
  frame.nodesToggle:SetShown(#nodes > 0)
  local items = {}
  for _, id in ipairs(g.items or {}) do items[#items + 1] = itemName(id) end
  frame.itemsText:SetText(#items > 0 and table.concat(items, ", ") or "|cff777777None. Items come from the farm session the guide is made from.|r")
  frame.itemsToggle:SetShown(#items > 0)
  frame.nodesToggle.Refresh()
  frame.itemsToggle.Refresh()
end

local function refreshMeasured()
  local g = cur.guide
  local gph = ns.Guides.PerHour(g.rate)
  if gph then
    frame.measured:SetText(ns.FormatDuration(g.rate.time) .. " measured, " .. ns.FormatMoney(gph, true) .. "/h at today's prices" ..
      (cur.source and ("  |cff777777(farm session of " .. date("%m-%d %H:%M", cur.source.t) .. ")|r") or ""))
  else
    frame.measured:SetText("|cff777777Not measured yet. Each run of the guide adds your result.|r")
  end
end

local function build()
  local W = UI.W
  frame = CreateFrame("Frame", "LedgerOfAzerothGuideEditor", UIParent, "BackdropTemplate")
  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  W.Box(frame, 0.97)
  frame:SetBackdropColor(0.055, 0.055, 0.065, 0.98)
  frame:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.5)
  UI.MakeMovable(frame, "guideEditorPos")
  tinsert(UISpecialFrames, "LedgerOfAzerothGuideEditor")

  frame.title = W.Text(frame, 20, 1, 1, 1)
  frame.title:SetPoint("TOPLEFT", LABEL_X, -18)
  local sub = W.Text(frame, 11, 0.65, 0.65, 0.7)
  sub:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 1, -6)
  sub:SetText("Guides are shared as a line of text. Write the description in your own words.")
  local close = W.Button(frame, 30, "X", function() frame:Hide() end)
  close:SetPoint("TOPRIGHT", -12, -12)
  local line = W.Flat(frame, "BORDER", 1, 1, 1, 0.08)
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", 1, -62)
  line:SetPoint("TOPRIGHT", -1, -62)

  local y = -74
  label("Name", y)
  frame.name = input(frame, WIDTH - CTL_X - 22, false, 60)
  frame.name:SetPoint("TOPLEFT", CTL_X, y)

  y = y - 36
  label("Type", y)
  frame.kind = W.Dropdown(frame, 150, ns.Guides.KINDS, function() return cur and cur.guide.kind or "farm" end,
    function(v) cur.guide.kind = v end)
  frame.kind:SetHeight(26)
  frame.kind:SetPoint("TOPLEFT", CTL_X, y)
  local al = W.Text(frame, 12, 0.85, 0.85, 0.88)
  al:SetPoint("TOPLEFT", CTL_X + 170, y - 6)
  al:SetText("Author")
  frame.author = input(frame, WIDTH - CTL_X - 170 - 60 - 22, false, 40)
  frame.author:SetPoint("TOPLEFT", CTL_X + 230, y)
  local ah = W.Text(frame.author, 11, 0.45, 0.45, 0.5)
  ah:SetPoint("LEFT", 8, 0)
  ah:SetText("optional")
  frame.author:HookScript("OnTextChanged", function(self) ah:SetShown((self:GetText() or "") == "") end)

  y = y - 36
  label("Profession", y)
  local profs = { { "none", "None" } }
  for _, p in ipairs(ns.Guides.PROFESSIONS) do profs[#profs + 1] = { p, p } end
  frame.prof = W.Dropdown(frame, 150, profs, function() return cur and cur.guide.prof or "none" end,
    function(v) cur.guide.prof = (v ~= "none") and v or nil end)
  frame.prof:SetHeight(26)
  frame.prof:SetPoint("TOPLEFT", CTL_X, y)
  local sl = W.Text(frame, 12, 0.85, 0.85, 0.88)
  sl:SetPoint("TOPLEFT", CTL_X + 170, y - 6)
  sl:SetText("Skill")
  frame.skill = input(frame, 60, true, 3)
  frame.skill:SetPoint("TOPLEFT", CTL_X + 230, y)

  y = y - 36
  label("Level", y)
  frame.lvlMin = input(frame, 60, true, 3)
  frame.lvlMin:SetPoint("TOPLEFT", CTL_X, y)
  local to = W.Text(frame, 12, 0.85, 0.85, 0.88)
  to:SetPoint("LEFT", frame.lvlMin, "RIGHT", 8, 0)
  to:SetText("to")
  frame.lvlMax = input(frame, 60, true, 3)
  frame.lvlMax:SetPoint("LEFT", to, "RIGHT", 8, 0)
  frame.lvlHint = W.Text(frame, 11, 0.55, 0.55, 0.6)
  frame.lvlHint:SetPoint("LEFT", frame.lvlMax, "RIGHT", 12, 0)

  y = y - 36
  label("Mount", y)
  frame.mount = W.Dropdown(frame, 150, ns.Guides.MOUNTS, function() return cur and cur.guide.mount or "" end,
    function(v) cur.guide.mount = (v ~= "") and v or nil end)
  frame.mount:SetHeight(26)
  frame.mount:SetPoint("TOPLEFT", CTL_X, y)
  local gl = W.Text(frame, 12, 0.85, 0.85, 0.88)
  gl:SetPoint("TOPLEFT", CTL_X + 170, y - 6)
  gl:SetText("Players")
  frame.group = input(frame, 50, true, 2)
  frame.group:SetPoint("TOPLEFT", CTL_X + 230, y)
  local ll = W.Text(frame, 12, 0.85, 0.85, 0.88)
  ll:SetPoint("TOPLEFT", CTL_X + 300, y - 6)
  ll:SetText("Minutes a loop or run")
  frame.loop = input(frame, 50, true, 3)
  frame.loop:SetPoint("TOPLEFT", CTL_X + 440, y)

  y = y - 36
  label("Instance", y)
  frame.instance = input(frame, 180, false, 60)
  frame.instance:SetPoint("TOPLEFT", CTL_X, y)
  local rl = W.Text(frame, 12, 0.85, 0.85, 0.88)
  rl:SetPoint("TOPLEFT", CTL_X + 200, y - 6)
  rl:SetText("Reputation")
  frame.rep = input(frame, 170, false, 60)
  frame.rep:SetPoint("TOPLEFT", CTL_X + 280, y)
  local standings = { { "", "Any" } }
  for _, st in ipairs(ns.Guides.STANDINGS) do standings[#standings + 1] = { st, "to " .. st } end
  frame.standing = W.Dropdown(frame, 120, standings, function() return cur and cur.guide.standing or "" end,
    function(v) cur.guide.standing = (v ~= "") and v or nil end)
  frame.standing:SetHeight(26)
  frame.standing:SetPoint("TOPLEFT", CTL_X + 460, y)

  y = y - 36
  label("What to kill", y)
  frame.mobs = input(frame, WIDTH - CTL_X - 22, false, 480)
  frame.mobs:SetPoint("TOPLEFT", CTL_X, y)
  local mh = W.Text(frame.mobs, 11, 0.45, 0.45, 0.5)
  mh:SetPoint("LEFT", 8, 0)
  mh:SetText("Mobs or bosses, separated by commas")
  frame.mobs:HookScript("OnTextChanged", function(self) mh:SetShown((self:GetText() or "") == "") end)

  y = y - 36
  label("Bring along", y)
  frame.gear = input(frame, WIDTH - CTL_X - 22, false, 600)
  frame.gear:SetPoint("TOPLEFT", CTL_X, y)
  local bh = W.Text(frame.gear, 11, 0.45, 0.45, 0.5)
  bh:SetPoint("LEFT", 8, 0)
  bh:SetText("Item IDs or names, separated by commas. Add a note with \" - \": Swiftness Potion - for when it goes wrong")
  frame.gear:HookScript("OnTextChanged", function(self) bh:SetShown((self:GetText() or "") == "") end)

  y = y - 36
  label("Route", y)
  frame.route = W.Dropdown(frame, WIDTH - CTL_X - 22, { { "none", "No route" } }, function() return cur and cur.route or "none" end,
    function(v)
      cur.route = v
      -- A saved route made for some nodes brings them along.
      local i = tonumber(v:match("^r:(%d+)$") or "")
      local r = i and ns.Routes.All()[i]
      if r and r.nodes and not (cur.source and cur.source.spots) then
        cur.guide.nodes = ns.Guides.Copy(r.nodes)
        cur.nodesOn = true
      end
      if r then cur.guide.map = r.map end
      refreshLists()
    end)
  frame.route:SetHeight(26)
  frame.route:SetPoint("TOPLEFT", CTL_X, y)

  y = y - 36
  label("Nodes", y)
  frame.nodesToggle = W.Toggle(frame, function() return cur and cur.nodesOn end, function(v) cur.nodesOn = v end)
  frame.nodesToggle:SetPoint("TOPLEFT", CTL_X, y - 3)
  frame.nodesText = W.Text(frame, 11, 0.8, 0.8, 0.84)
  frame.nodesText:SetPoint("TOPLEFT", CTL_X + 52, y - 7)
  frame.nodesText:SetPoint("RIGHT", -22, 0)
  local nh = W.Text(frame, 10, 0.5, 0.5, 0.55)
  nh:SetPoint("TOPLEFT", CTL_X + 52, y - 21)
  nh:SetText("On: only these nodes show on the map while the guide runs.")

  y = y - 42
  label("Watch items", y)
  frame.itemsToggle = W.Toggle(frame, function() return cur and cur.itemsOn end, function(v) cur.itemsOn = v end)
  frame.itemsToggle:SetPoint("TOPLEFT", CTL_X, y - 3)
  frame.itemsText = W.Text(frame, 11, 0.8, 0.8, 0.84)
  frame.itemsText:SetPoint("TOPLEFT", CTL_X + 52, y - 7)
  frame.itemsText:SetPoint("RIGHT", -22, 0)
  local ih = W.Text(frame, 10, 0.5, 0.5, 0.55)
  ih:SetPoint("TOPLEFT", CTL_X + 52, y - 21)
  ih:SetText("On: these items show on the HUD bar while the guide runs.")

  y = y - 42
  label("Measured", y)
  frame.measured = W.Text(frame, 11, 0.85, 0.85, 0.88)
  frame.measured:SetPoint("TOPLEFT", CTL_X, y - 7)
  frame.measured:SetPoint("RIGHT", -22, 0)

  y = y - 34
  label("Description", y)
  local half = math.floor((WIDTH - 2 * LABEL_X - 12) / 2)
  local box = CreateFrame("Frame", nil, frame, "BackdropTemplate")
  W.Box(box, 0.6)
  box:SetPoint("TOPLEFT", LABEL_X, y - 24)
  box:SetPoint("BOTTOMLEFT", LABEL_X, 62)
  box:SetWidth(half)
  local scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 8, -8)
  scroll:SetPoint("BOTTOMRIGHT", -28, 8)
  local text = CreateFrame("EditBox", nil, scroll)
  ns.Theme.Edit(text)
  text:SetMultiLine(true)
  text:SetAutoFocus(false)
  text:SetFontObject(GameFontHighlightSmall)
  text:SetWidth(half - 44)
  if text.SetMaxLetters then text:SetMaxLetters(2000) end
  text:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  scroll:SetScrollChild(text)
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", function() text:SetFocus() end)
  frame.text = text
  local th = W.Text(box, 11, 0.45, 0.45, 0.5)
  th:SetPoint("TOPLEFT", 10, -10)
  th:SetText("What this guide is about and why it pays.")
  text:SetScript("OnTextChanged", function(self) th:SetShown((self:GetText() or "") == "") end)

  -- Steps: one per line, shown numbered on the guide page.
  local sl2 = W.Text(frame, 12, 0.85, 0.85, 0.88)
  sl2:SetPoint("TOPLEFT", LABEL_X + half + 12, y - 6)
  sl2:SetText("Steps  |cff777777one per line|r")
  local sbox = CreateFrame("Frame", nil, frame, "BackdropTemplate")
  W.Box(sbox, 0.6)
  sbox:SetPoint("TOPLEFT", LABEL_X + half + 12, y - 24)
  sbox:SetPoint("BOTTOMRIGHT", -22, 62)
  local sscroll = CreateFrame("ScrollFrame", nil, sbox, "UIPanelScrollFrameTemplate")
  sscroll:SetPoint("TOPLEFT", 8, -8)
  sscroll:SetPoint("BOTTOMRIGHT", -28, 8)
  local steps = CreateFrame("EditBox", nil, sscroll)
  ns.Theme.Edit(steps)
  steps:SetMultiLine(true)
  steps:SetAutoFocus(false)
  steps:SetFontObject(GameFontHighlightSmall)
  steps:SetWidth(half - 44)
  if steps.SetMaxLetters then steps:SetMaxLetters(3000) end
  steps:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  sscroll:SetScrollChild(steps)
  sbox:EnableMouse(true)
  sbox:SetScript("OnMouseDown", function() steps:SetFocus() end)
  frame.steps = steps
  local sh = W.Text(sbox, 11, 0.45, 0.45, 0.5)
  sh:SetPoint("TOPLEFT", 10, -10)
  sh:SetWidth(half - 30)
  sh:SetWordWrap(true)
  sh:SetText("Where to start, which way to go, what to kill or pick up, what to watch out for, what to sell and where.\n\n"
    .. "A step can tick itself while the guide runs. End it with one of these:\n[loot 20 Copper Ore]   [rep Stormwind Honored]\n[quest 1234]   [kill Hogger]   [go 45.2 60.8]")
  steps:SetScript("OnTextChanged", function(self) sh:SetShown((self:GetText() or "") == "") end)

  local share = W.Button(frame, 140, "Save and share", function() GE.Save(true) end, true)
  share:SetPoint("BOTTOMRIGHT", -22, 18)
  local save = W.Button(frame, 100, "Save", function() GE.Save(false) end, true)
  save:SetPoint("RIGHT", share, "LEFT", -8, 0)
  local cancel = W.Button(frame, 100, "Cancel", function() frame:Hide() end)
  cancel:SetPoint("RIGHT", save, "LEFT", -8, 0)
  frame.del = W.Button(frame, 100, "|cffff8080Delete|r", function()
    local g = cur and cur.guide
    if not (g and g.id and ns.db.guides[g.id]) then return end
    StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", "Delete the guide \"" .. g.name .. "\" and your results for it?", nil, function()
      ns.Guides.Delete(g.id, true)
      frame:Hide()
    end)
  end)
  frame.del:SetPoint("BOTTOMLEFT", 22, 18)
  frame:Hide()
end

-- guide: one of your guides (changed in place on save), a draft (new), or
-- nil. source: the farm session it is made from.
function GE.Open(guide, source)
  if not frame then build() end
  local g = ns.Guides.Copy(guide or { kind = "farm" })
  g.fromFarm = nil
  cur = { guide = g, source = source, orig = guide }
  cur.route = nil
  frame.title:SetText(guide and guide.id and ns.db.guides[guide.id] and "Change guide" or "New guide")
  frame.name:SetText(g.name or "")
  frame.author:SetText(g.author or "")
  frame.skill:SetText(g.skill and tostring(g.skill) or "")
  frame.lvlMin:SetText(g.levelMin and tostring(g.levelMin) or "")
  frame.lvlMax:SetText(g.levelMax and tostring(g.levelMax) or "")
  frame.text:SetText(g.text or "")
  frame.steps:SetText(table.concat(g.steps or {}, "\n"))
  frame.group:SetText(g.group and tostring(g.group) or "")
  frame.loop:SetText(g.loop and tostring(g.loop) or "")
  frame.instance:SetText(g.instance or "")
  frame.rep:SetText(g.rep or "")
  frame.mobs:SetText(table.concat(g.mobs or {}, ", "))
  local gear = {}
  for _, e in ipairs(g.gear or {}) do gear[#gear + 1] = tostring(e.id) .. (e.note and (" - " .. e.note) or "") end
  frame.gear:SetText(table.concat(gear, ", "))
  local lo, hi = ns.Guides.MapLevels(g.map)
  frame.lvlHint:SetText(lo and ("Zone level " .. lo .. "-" .. hi) or "")
  cur.nodesOn = g.nodes ~= nil and #g.nodes > 0
  cur.itemsOn = g.items ~= nil and #g.items > 0
  local opts = routeOptions()
  frame.route.SetOptions(opts)
  cur.route = defaultRoute(opts)
  frame.route.Refresh()
  frame.kind.Refresh()
  frame.prof.Refresh()
  frame.mount.Refresh()
  frame.standing.Refresh()
  frame.del:SetShown(g.id ~= nil and ns.db.guides[g.id] ~= nil)
  refreshLists()
  refreshMeasured()
  frame:Show()
  frame:Raise()
end

-- A new guide from a saved farm session (Farms tab).
function GE.FromFarm(rec)
  GE.Open(ns.Guides.FromFarm(rec), rec)
end

-- A copy of someone else's guide (or a starter guide) to change as your own.
function GE.CopyOf(g)
  local c = ns.Guides.Copy(g)
  c.id, c.v, c.mine, c.imported, c.starter, c.created, c.updated, c.spawns = nil, nil, nil, nil, nil, nil, nil, nil
  c.name = (g.name or "Guide"):sub(1, 53) .. " (mine)"
  GE.Open(c, nil)
end

local function num(box, lo, hi)
  local v = tonumber(box:GetText() or "")
  if v and v >= lo and v <= hi then return math.floor(v) end
end

function GE.Save(andShare)
  if not cur then return end
  local g = cur.guide
  local C = ns.Share.CleanText
  local name = C(frame.name:GetText(), 60)
  if not name or name:match("^%s*$") then ns.Print("Give the guide a name first.") return end
  g.name = name
  g.author = C(frame.author:GetText(), 40)
  if g.author == "" then g.author = nil end
  g.skill = num(frame.skill, 1, 1000)
  g.levelMin = num(frame.lvlMin, 1, 200)
  g.levelMax = num(frame.lvlMax, 1, 200)
  g.text = C(frame.text:GetText(), 2000, true)
  if g.text == "" then g.text = nil end
  g.group = num(frame.group, 1, 40)
  g.loop = num(frame.loop, 1, 600)
  local function str(box, len)
    local v = C(box:GetText(), len)
    v = v and v:gsub("^%s+", ""):gsub("%s+$", "")
    return (v and v ~= "") and v or nil
  end
  g.instance = str(frame.instance, 60)
  g.rep = str(frame.rep, 60)
  local steps = {}
  for line in ((C(frame.steps:GetText(), 3000, true) or "") .. "\n"):gmatch("(.-)\n") do
    line = line:gsub("^%s*%d+[%.%)]%s*", ""):gsub("^%s*[-*]%s*", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and #steps < 15 then steps[#steps + 1] = line:sub(1, 200) end
  end
  g.steps = #steps > 0 and steps or nil
  local mobs = {}
  for part in ((frame.mobs:GetText() or "") .. ","):gmatch("(.-),") do
    part = (C(part, 40) or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if part ~= "" and #mobs < 12 then mobs[#mobs + 1] = part end
  end
  g.mobs = #mobs > 0 and mobs or nil
  -- Bring along: item links have commas inside the brackets only rarely,
  -- so commas split the list.
  local gear, unknown = {}, {}
  for part in ((frame.gear:GetText() or "") .. ","):gmatch("(.-),") do
    local item, note = part:match("^(.-)%s+%-%s+(.+)$")
    item = (item or part):gsub("^%s+", ""):gsub("%s+$", "")
    if item ~= "" and #gear < 10 then
      local id = ns.Mailer.ItemFromText(item)
      if id then
        note = note and C(note, 60):gsub("^%s+", ""):gsub("%s+$", "")
        gear[#gear + 1] = { id = id, note = (note and note ~= "") and note or nil }
      else
        unknown[#unknown + 1] = item
      end
    end
  end
  g.gear = #gear > 0 and gear or nil
  if #unknown > 0 then ns.Print("Not found, so left out of Bring along: " .. table.concat(unknown, ", ") .. ". Use the item ID or a name Ledger has seen.") end
  local choice = cur.route or "none"
  if choice == "none" then
    g.route = nil
  elseif choice == "spots" then
    g.route = ns.Guides.RouteFromSpots(cur.source)
    g.map = cur.source.map
  elseif choice == "auto" then
    g.route = nil
  elseif choice:match("^r:") then
    local r = ns.Routes.All()[tonumber(choice:sub(3))]
    if r then g.route, g.map = ns.Routes.Export(r), r.map end
  end
  if not cur.nodesOn then g.nodes = nil end
  if not cur.itemsOn then g.items = nil end
  if g.map then g.zone = ns.Guides.MapName(g.map) or g.zone end
  g.starter, g.spawns = nil, nil
  local saved
  if cur.orig and cur.orig.id and ns.db.guides[cur.orig.id] then
    -- Change your guide in place, so its results stay with it.
    local orig = cur.orig
    for k in pairs(orig) do orig[k] = nil end
    for k, v in pairs(g) do orig[k] = v end
    saved = ns.Guides.Save(orig)
  else
    saved = ns.Guides.Save(g)
  end
  frame:Hide()
  ns.Print("Guide saved: " .. saved.name .. ". Find it on the Guides tab.")
  if andShare then GE.Share(saved) end
  if ns.MainWindow then ns.MainWindow.Show("Guides") end
end

function GE.Share(g)
  ns.Debug.ShowText("Share \"" .. g.name .. "\"",
    "Press Ctrl+C to copy, then send it to other players. They paste it under Import on the Guides tab.", ns.Guides.Export(g))
end

function GE.ShareResult(id)
  local text = ns.Guides.ExportResult(id)
  if not text then ns.Print("Run the guide for at least a minute first, then send your result.") return end
  local g = ns.Guides.Get(id)
  ns.Debug.ShowText("Your result for \"" .. (g and g.name or "?") .. "\"",
    "Press Ctrl+C to copy and send it to the guide's author. They paste it under Import on the Guides tab.", text)
end

function GE.Import()
  ns.Debug.ShowText("Import a guide or a result", "Paste the text here (Ctrl+V), then press Import.", "",
    { "Import", function(text)
      local ok, msg = ns.Guides.ImportText(text)
      if ok and ns.MainWindow then ns.MainWindow.Show("Guides") end
      return ok, msg
    end, "Guides and results are one line of text that starts with LOAG or LOAR." })
end
