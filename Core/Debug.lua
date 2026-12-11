-- /loa debug: a copyable report (version, client, price addons, data sizes
-- and the last errors) for bug reports.
local ADDON, ns = ...
local D = {}
ns.Debug = D

local frame
local function count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

function D.Report()
  local lines = {}
  local function add(...) lines[#lines + 1] = table.concat({ ... }, " ") end
  local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version") or "?"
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
  if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
    UpdateAddOnMemoryUsage()
    add("Memory:", string.format("%.1f MB", (GetAddOnMemoryUsage(ADDON) or 0) / 1024))
  end
  add("")
  if #ns.errors == 0 then add("No errors caught this session.") end
  for i, e in ipairs(ns.errors) do
    add(string.format("[%d] %s %s", i, date("%H:%M:%S", e.t), e.where or ""))
    add("    " .. e.err)
  end
  return table.concat(lines, "\n")
end

function D.Show()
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
    title:SetText("Ledger of Azeroth: debug report")
    local hint = ns.UI.Text(frame, "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    hint:SetText("Press Ctrl+C to copy (the text is already selected), then paste it in your bug report.")
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -52)
    scroll:SetPoint("BOTTOMRIGHT", -34, 14)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(true)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetWidth(560)
    box:SetScript("OnEscapePressed", function() frame:Hide() end)
    scroll:SetScrollChild(box)
    frame.box = box
  end
  frame.box:SetText(D.Report())
  frame:Show()
  frame.box:SetFocus()
  frame.box:HighlightText()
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

local RESETS = {
  ledger = { "Clear %s's gold ledger (all days, weeks and months)?", function()
    local c = ns.ViewChar() if c then wipe(c.days) end end },
  farms = { "Clear all farm zones and best farm?", function() wipe(ns.db.farms) end },
  runs = { "Clear all dungeon, raid and PvP runs?", function() wipe(ns.db.runs) end },
  sales = { "Clear all auction and vendor sales?", function() wipe(ns.db.sales) end },
  pvp = { "Clear all PvP matches?", function() wipe(ns.db.pvp) end },
  crafting = { "Forget all recipes and craft timings? Open a profession window to load them again.", function() wipe(ns.db.crafting) end },
  nodes = { "Forget the node spots you gathered yourself? Known spawn points stay.", function()
    wipe(ns.db.nodes) if ns.Gathering.ClearMapCache then ns.Gathering.ClearMapCache() end if ns.Pins then ns.Pins.Refresh() end end },
  skinning = { "Clear skinning records?", function() wipe(ns.db.skinning) end },
  char = { "Delete every record of %s? This cannot be undone.", function()
    local k = ns.ViewKey()
    if k == ns.charKey then wipe(ns.char.days) ns.char.statDays = nil ns.char.wowStats = nil
    else ns.db.chars[k] = nil ns.db.settings.viewChar = nil end
    for i = #ns.db.runs, 1, -1 do if ns.db.runs[i].char == k then table.remove(ns.db.runs, i) end end
    for i = #ns.db.sales, 1, -1 do if ns.db.sales[i].char == k then table.remove(ns.db.sales, i) end end
    for i = #ns.db.pvp, 1, -1 do if ns.db.pvp[i].char == k then table.remove(ns.db.pvp, i) end end
  end },
  all = { "Reset EVERYTHING in Ledger of Azeroth (all characters, settings and data) and reload the UI?", function()
    LedgerOfAzerothDB = nil
    ns.db = nil
    ReloadUI()
  end },
}

function Data.Reset(kind)
  local r = RESETS[kind]
  if not r then return end
  local text = r[1]:format(ns.ViewKey())
  StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", text, nil, function()
    r[2]()
    ns.Print("Done.")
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
