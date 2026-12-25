-- /loa debug: a copyable report (version, client, price addons, data sizes
-- and the last errors) for bug reports.
local ADDON, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local D = {}
ns.Debug = D

local frame
local function count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

function D.Report()
  local lines = {}
  local function add(...) lines[#lines + 1] = table.concat({ ... }, " ") end
  local version = ns.VERSION
  local v, build, _, iface = GetBuildInfo()
  add("Ledger of Azeroth", version)
  add("Client:", v, build, iface, ns.isForever and "(Forever)" or ns.isRetail and "(Retail)" or "")
  add("Locale:", GetLocale and GetLocale() or "?", " Date:", date("%Y-%m-%d %H:%M"))
  add("Prices:", "TSM=" .. tostring(ns.Prices.HasTSM()), "Auctionator=" .. tostring(ns.Prices.HasAuctionator()),
    "source=" .. ns.db.settings.priceSource, "tsm=" .. ns.db.settings.tsmPriceString)
  local nodes = 0
  for _, l in pairs(ns.db.nodes) do nodes = nodes + #l end
  add("Data:", count(ns.db.chars) .. " chars,", #ns.db.runs .. " runs,", #ns.db.sales .. " sales,", count(ns.db.farms) .. " farms,",
    nodes .. " own nodes,", count(ns.db.crafting) .. " recipes,", #(ns.db.pvp or {}) .. " pvp matches")
  add("Stats import:", tostring(ns.Stats.Available()), ns.char and ns.char.wowStats and (ns.char.wowStats.count .. " stats") or "none")
  if ns.Auctions and ns.Auctions.Status then
    add("Auctions:", ns.Auctions.Status())
    for _, e in ipairs(ns.Auctions.log or {}) do
      add("  notice", date("%H:%M:%S", e.t), e.kind, e.src, e.text and ("[" .. e.text .. "]") or "", e.aid and ("id=" .. e.aid) or "", "->",
        e.note == "repeat" and "repeat, counted once" or (tostring(e.found or "no auction") .. (e.note and (" (" .. e.note .. ")") or "")))
    end
  end
  if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
    UpdateAddOnMemoryUsage()
    add("Memory:", string.format("%.1f MB", (GetAddOnMemoryUsage(ADDON) or 0) / 1024))
  end
  add("")
  pcall(ns.ReadBugGrabber)
  if _G["BugGrabber"] then add("BugGrabber is loaded" .. (ns.bugGrabber and ", Ledger listens to it." or ", Ledger could not connect to it.")) end
  if #ns.errors == 0 then add("No errors caught this session.") end
  for i, e in ipairs(ns.errors) do
    add(string.format("[%d] %s %s%s", i, date("%H:%M:%S", e.t), e.where or "", e.n and ("  (" .. e.n .. " times)") or ""))
    add("    " .. e.err)
    if e.stack then for line in e.stack:gmatch("[^\n]+") do add("      " .. line) end end
  end
  return table.concat(lines, "\n")
end

-- A window with selectable text: the debug report, CSV exports and share
-- texts. With accept = { label, fn }, it is a paste box instead: the button
-- hands the text to fn, which returns ok and a message.
-- Every report shown here is also kept (the newest of each kind) in the
-- saved file LedgerOfAzerothReports, written by the game at /reload or
-- logout. So test reports can be read from that file instead of pasted.
function ns.SaveReport(kind, text)
  if type(text) ~= "string" then return end
  local R = _G["LedgerOfAzerothReports"]
  if type(R) ~= "table" then R = {} _G["LedgerOfAzerothReports"] = R end
  R[kind] = { t = date("%Y-%m-%d %H:%M:%S"), version = ns.VERSION, lines = {} }
  for line in (text .. "\n"):gmatch("(.-)\n") do R[kind].lines[#R[kind].lines + 1] = line end
end

-- noSave: not a report (a backup, data sizes): don't keep a copy for the developer.
function D.ShowText(titleText, hintText, text, accept, noSave)
  if not accept and not noSave then pcall(ns.SaveReport, titleText or "report", text) end
  if not accept and type(hintText) == "string" and hintText:find("developer") then
    hintText = hintText .. " Also saved for the developer at your next /reload."
  end
  if not frame then
    local W = ns.UI.W
    frame = CreateFrame("Frame", "LedgerOfAzerothDebug", UIParent, "BackdropTemplate")
    frame:SetSize(620, 380)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    ns.UI.Panel(frame)
    ns.UI.MakeMovable(frame, "debugPos")
    tinsert(UISpecialFrames, "LedgerOfAzerothDebug")
    local title = ns.UI.Text(frame, "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    frame.title = title
    local hint = ns.UI.Text(frame, "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    frame.hint = hint
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -52)
    scroll:SetPoint("BOTTOMRIGHT", -34, 14)
    frame.scroll = scroll
    local box = CreateFrame("EditBox", nil, scroll)
    ns.Theme.Edit(box)
    box:SetMultiLine(true)
    box:SetAutoFocus(true)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetWidth(560)
    if box.SetMaxLetters then box:SetMaxLetters(0) end
    if box.SetMaxBytes then box:SetMaxBytes(0) end
    box:SetScript("OnEscapePressed", function() frame:Hide() end)
    scroll:SetScrollChild(box)
    frame.box = box
    frame.accept = W.Button(frame, 120, "", function()
      local fn = frame.acceptFn
      if not fn then return end
      local ok, msg = fn(frame.box:GetText() or "")
      if msg then ns.Print((ok and "" or "|cffff8080") .. msg .. (ok and "" or "|r")) end
      if ok then frame:Hide() end
    end, true)
    frame.accept:SetPoint("BOTTOMRIGHT", -14, 12)
    frame.note = W.Text(frame, 11, 0.6, 0.6, 0.65)
    frame.note:SetPoint("BOTTOMLEFT", 14, 22)
    frame.note:SetPoint("RIGHT", frame.accept, "LEFT", -10, 0)
  end
  frame.title:SetText(titleText)
  frame.hint:SetText(hintText)
  frame.box:SetText(text or "")
  frame.acceptFn = accept and accept[2] or nil
  frame.accept:SetShown(accept ~= nil)
  frame.note:SetShown(accept ~= nil and accept[3] ~= nil)
  frame.note:SetText(accept and accept[3] or "")
  if accept then frame.accept.text:SetText(accept[1]) end
  frame.scroll:SetPoint("BOTTOMRIGHT", -34, accept and 52 or 14)
  frame:Show()
  frame.box:SetFocus()
  if not accept then frame.box:HighlightText() end
end

function D.Show()
  D.ShowText("Ledger of Azeroth: debug report",
    "Press Ctrl+C to copy (the text is already selected), then paste it in your bug report.", D.Report())
end

---------------------------------------------------------------------------
-- Clearing data (Options > Data). Every reset asks first.
---------------------------------------------------------------------------
local Data = {}
ns.Data = Data

StaticPopupDialogs["LEDGEROFAZEROTH_CONFIRM"] = {
  text = "%s", button1 = YES or "Yes", button2 = NO or "No",
  OnAccept = function(_, fn) fn() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3, showAlert = true,
}

local function removeFor(list, k)
  for i = #list, 1, -1 do if list[i].char == k then table.remove(list, i) end end
end

local RESETS = {
  ledger = { "Clear %s's gold ledger (all days, weeks and months)?", function()
    local c = ns.ViewChar() if c then wipe(c.days) end end },
  farms = { "Clear all farm zones and best farm (all characters)?", function() wipe(ns.db.farms) wipe(ns.db.farmSessions) end },
  flips = { "Clear all flips and the list of bought items (all characters)?", function() wipe(ns.db.flips) ns:Fire("FLIPS") end },
  runs = { "Clear %s's dungeon, raid and PvP runs?", function() removeFor(ns.db.runs, ns.ViewKey()) end },
  sales = { "Clear %s's auction and vendor sales?", function() removeFor(ns.db.sales, ns.ViewKey()) end },
  pvp = { "Clear %s's PvP matches?", function() removeFor(ns.db.pvp, ns.ViewKey()) end },
  crafting = { "Forget %s's recipes? Open a profession window on that character to load them again.", function()
    local k = ns.ViewKey()
    for _, r in pairs(ns.db.crafting) do if r.known then r.known[k] = nil end end end },
  nodes = { "Forget the node spots you gathered yourself? Known spawn points stay.", function()
    wipe(ns.db.nodes) if ns.Gathering.ClearMapCache then ns.Gathering.ClearMapCache() end if ns.Pins then ns.Pins.Refresh() end end },
  skinning = { "Clear skinning records?", function() wipe(ns.db.skinning) end },
  auctions = { "Clear %s's posting history (the auctions Ledger saw you post and how they ended)?", function()
    if ns.Auctions then ns.Auctions.Forget(ns.ViewKey()) end end },
  trends = { "Clear the daily price history behind the price trends (all items)? It builds up again from your next login.", function()
    wipe(ns.db.priceHist) wipe(ns.db.priceWatch) ns:Fire("TRENDS") end },
  char = { "Delete every record of %s? This cannot be undone.", function()
    local k = ns.ViewKey()
    if k == ns.charKey then wipe(ns.char.days) ns.char.statDays = nil ns.char.wowStats = nil
    else ns.db.chars[k] = nil ns.db.settings.viewChar = nil end
    removeFor(ns.db.runs, k) removeFor(ns.db.sales, k) removeFor(ns.db.pvp, k) removeFor(ns.db.sessions, k) removeFor(ns.db.farmSessions, k)
    removeFor(ns.db.auctions or {}, k)
    for _, r in pairs(ns.db.crafting) do if r.known then r.known[k] = nil end end
  end },
  merge = { "Move the gold ledger, sales, runs, PvP matches and sessions of %s into the character you are playing now? The old entry is deleted afterwards.", function()
    Data.Merge(ns.ViewKey(), ns.charKey)
  end },
  all = { "Reset EVERYTHING in Ledger of Azeroth (all characters, settings and data) and reload the UI?", function()
    LedgerOfAzerothDB = nil
    ns.db = nil
    ReloadUI()
  end },
}

-- Move one character entry into another (for the old shared entries from
-- before 0.7). Ledger days are added up; records are re-tagged.
function Data.Merge(from, into)
  local src, dst = ns.db.chars[from], ns.db.chars[into]
  if not (src and dst) or from == into then return end
  for day, d in pairs(src.days or {}) do
    local t = dst.days[day] or {}
    dst.days[day] = t
    for _, side in ipairs({ "inc", "exp", "notes" }) do
      if d[side] then
        t[side] = t[side] or {}
        for cat, v in pairs(d[side]) do
          if type(v) == "number" then t[side][cat] = (t[side][cat] or 0) + v end
        end
      end
    end
  end
  for _, list in ipairs({ ns.db.runs, ns.db.sales, ns.db.pvp, ns.db.sessions, ns.db.farmSessions, ns.db.auctions or {} }) do
    for _, r in ipairs(list) do if r.char == from then r.char = into end end
  end
  for _, r in pairs(ns.db.crafting) do if r.known then r.known[from] = nil end end
  ns.db.chars[from] = nil
  if ns.db.settings.viewChar == from then ns.db.settings.viewChar = nil end
end

-- What each reset changes, copied first so it can be undone.
local function everyCharPart()
  local d = ns.db
  return { d.chars, d.runs, d.sales, d.pvp, d.sessions, d.farmSessions, d.auctions or {}, d.crafting, d.settings }
end
local UNDO_PARTS = {
  ledger = function() local c = ns.ViewChar() return c and { c.days } end,
  farms = function() return { ns.db.farms, ns.db.farmSessions } end,
  flips = function() return { ns.db.flips } end,
  runs = function() return { ns.db.runs } end,
  sales = function() return { ns.db.sales } end,
  pvp = function() return { ns.db.pvp } end,
  crafting = function() return { ns.db.crafting } end,
  nodes = function() return { ns.db.nodes } end,
  skinning = function() return { ns.db.skinning } end,
  auctions = function() return { ns.db.auctions or {} } end,
  trends = function() return { ns.db.priceHist, ns.db.priceWatch } end,
  char = everyCharPart,
  merge = everyCharPart,
}
local UNDO_NAMES = { ledger = "the gold ledger", farms = "farms", flips = "flips", runs = "runs", sales = "sales", pvp = "PvP matches",
  crafting = "recipes", nodes = "your nodes", skinning = "skinning records", auctions = "your auctions", trends = "price history",
  char = "a character", merge = "the merge" }
local REFRESH_AFTER = { "SESSION_RESET", "WEALTH", "FLIPS", "AUCTIONS", "TRENDS", "CRAFTING_UPDATED", "ROUTES", "CHARACTERS" }

function Data.Reset(kind)
  local r = RESETS[kind]
  if not r then return end
  local text = r[1]:format(ns.CharLabel(ns.ViewKey()))
  StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", text, nil, function()
    local keep = UNDO_PARTS[kind] and UNDO_PARTS[kind]()
    if keep and ns.Undo then ns.Undo.Keep("Cleared " .. (UNDO_NAMES[kind] or kind), keep, REFRESH_AFTER) end
    r[2]()
    ns.Print("Done.")
    if ns.MainWindow then ns.MainWindow.Refresh() end
  end)
end

-- Trim: old single records go, the totals stay. Sales, runs, PvP matches,
-- sessions, farm sessions and finished auctions older than `days` are
-- removed (auctions still up are kept). Day, week, month and lifetime gold
-- is counted from the daily ledger, which is never trimmed.
local TRIM_LISTS = { "sales", "runs", "pvp", "sessions", "farmSessions", "auctions" }
local function stampOf(r)
  return type(r) == "table" and tonumber(r.ended or r.t or r.startTime or r.time) or nil
end
-- How many records a trim would remove (dry = true), or removes them.
function Data.Trim(days, dry)
  local cutoff = ns.Time() - (tonumber(days) or 365) * 86400
  local n = 0
  for _, key in ipairs(TRIM_LISTS) do
    local list = ns.db[key]
    if type(list) == "table" then
      for i = #list, 1, -1 do
        local r = list[i]
        local t = stampOf(r)
        local active = key == "auctions" and r and r.status == "active"
        if t and t < cutoff and not active then
          n = n + 1
          if not dry then table.remove(list, i) end
        end
      end
    end
  end
  return n
end
function Data.AskTrim(days)
  days = tonumber(days) or 365
  local n = Data.Trim(days, true)
  if n == 0 then ns.Print("Nothing is older than " .. days .. " days. Nothing to trim.") return end
  StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", "Remove " .. n .. " single records older than " .. days ..
    " days (sales, runs, PvP matches, sessions, finished auctions)? Your daily, monthly and lifetime totals stay.", nil, function()
    if ns.Undo then
      local keep = {}
      for _, key in ipairs(TRIM_LISTS) do if type(ns.db[key]) == "table" then keep[#keep + 1] = ns.db[key] end end
      ns.Undo.Keep("Trimmed old records", keep, REFRESH_AFTER)
    end
    ns.Print(Data.Trim(days) .. " old records removed. /loa undo brings them back until you log out.")
    if ns.MainWindow then ns.MainWindow.Refresh() end
  end)
end

function Data.Characters()
  local list = {}
  for key, c in pairs(ns.db.chars) do
    list[#list + 1] = { key, ns.CharLabel(key) .. (c.level and ("  (" .. c.level .. ")") or "") .. (key == ns.charKey and "  - you" or "") }
  end
  table.sort(list, function(a, b) return a[1] < b[1] end)
  return list
end

ns:Listen("READY", function()
  if not ns.Sim or Data.simAdded then return end
  Data.simAdded = true
  ns.Sim.Add("trim", "Trimming drops old records and keeps new ones and open auctions", { "db.sales", "db.auctions" }, function()
    local old, new = ns.Time() - 400 * 86400, ns.Time() - 5 * 86400
    ns.db.auctions = ns.db.auctions or {}
    table.insert(ns.db.sales, { t = old, char = ns.charKey, sim = 1 })
    table.insert(ns.db.sales, { t = new, char = ns.charKey, sim = 2 })
    table.insert(ns.db.auctions, { t = old, status = "active", sim = 3 })
    table.insert(ns.db.auctions, { t = old, ended = old + 3600, status = "sold", sim = 4 })
    local would = Data.Trim(365, true)
    local did = Data.Trim(365)
    if would ~= did or did < 2 then return false, "dry run " .. would .. ", removed " .. did end
    local left = {}
    for _, key in ipairs({ "sales", "auctions" }) do for _, r in ipairs(ns.db[key]) do if r.sim then left[r.sim] = true end end end
    if left[1] or left[4] then return false, "an old record stayed" end
    if not (left[2] and left[3]) then return false, "a new record or an open auction went" end
    return true
  end)
end)
