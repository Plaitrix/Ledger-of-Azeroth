-- Tools for making guides and for telling the developer what the game does.
--   /loa where [note]   where you stand, your target, the item under the mouse
--   /loa events [secs]  what the game tells addons while you do something
--   /loa point          point at anything on screen and say what is wrong
-- Everything lands in a report (kept for the developer at /reload).
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local Dev = {}
ns.Dev = Dev

local function safeText(v, max)
  if v == nil then return "nil" end
  if ns.IsSecret(v) then return "(secret)" end
  local t = type(v)
  if t == "number" or t == "boolean" then return tostring(v) end
  if t == "string" then
    if v:find("^Player%-") then return "(player)" end
    v = v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H(.-)|h(.-)|h", "%2<%1>"):gsub("[\r\n]", " ")
    if #v > (max or 70) then v = v:sub(1, max or 70) .. "..." end
    return '"' .. v .. '"'
  end
  return "(" .. t .. ")"
end

local function list(key, max)
  ns.db[key] = ns.db[key] or {}
  local l = ns.db[key]
  while #l > max do table.remove(l, 1) end
  return l
end

---------------------------------------------------------------------------
-- Where am I
---------------------------------------------------------------------------
function Dev.Position()
  local zone, mapID = ns.GetZoneName()
  local x, y
  if mapID and C_Map and C_Map.GetPlayerMapPosition then
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if ok and pos and pos.GetXY then
      local px, py = pos:GetXY()
      x, y = ns.Safe(px), ns.Safe(py)
    end
  end
  local sub = GetSubZoneText and ns.Safe(GetSubZoneText()) or nil
  return { zone = zone, map = mapID, sub = (sub and sub ~= "") and sub or nil, x = x, y = y }
end

local function unitLine(unit)
  if not (UnitExists and UnitExists(unit)) then return nil end
  local name = ns.Safe(UnitName(unit))
  local kind, id = ns.ParseGUID(UnitGUID and UnitGUID(unit))
  if kind == "Player" then return "a player" end -- other players stay out of reports
  return tostring(name or "?") .. (id and (" #" .. id) or "") .. (kind and kind ~= "Creature" and (" (" .. kind .. ")") or "")
end

local function tooltipItem()
  if not (GameTooltip and GameTooltip.IsShown and GameTooltip:IsShown() and GameTooltip.GetItem) then return nil end
  local ok, name, link = pcall(GameTooltip.GetItem, GameTooltip)
  if not ok or type(link) ~= "string" or ns.IsSecret(link) then return nil end
  local id = ns.ItemIDFromLink(link)
  return tostring(ns.Safe(name) or "?") .. (id and (" #" .. id) or "")
end

function Dev.WhereLine(note)
  local p = Dev.Position()
  local parts = { p.zone .. (p.sub and (" / " .. p.sub) or "") .. " (map " .. tostring(p.map or "?") .. ")" }
  parts[#parts + 1] = p.x and string.format("%.1f, %.1f", p.x * 100, p.y * 100) or "no coordinates here"
  local target, mouse, item = unitLine("target"), unitLine("mouseover"), tooltipItem()
  if target then parts[#parts + 1] = "target " .. target end
  if mouse and mouse ~= target then parts[#parts + 1] = "mouse over " .. mouse end
  if item then parts[#parts + 1] = "item " .. item end
  if note and note ~= "" then parts[#parts + 1] = "note: " .. note end
  return table.concat(parts, " | "), p
end

function Dev.Where(note)
  local line = Dev.WhereLine(note)
  local l = list("devPlaces", 300)
  l[#l + 1] = ns.RealDate("%m-%d %H:%M") .. "  " .. line
  ns.Print(line)
  pcall(ns.SaveReport, "Ledger places", "Places saved with /loa where (oldest first)\n" .. table.concat(l, "\n"))
end

function Dev.ShowPlaces()
  local l = list("devPlaces", 300)
  ns.Debug.ShowText("Ledger places", "Press Ctrl+C to copy it, then paste it to the developer.",
    #l > 0 and table.concat(l, "\n") or "Nothing yet. Stand somewhere and type /loa where.")
end

---------------------------------------------------------------------------
-- Event watcher
---------------------------------------------------------------------------
-- The combat log is never watched, and of the chat only the game's own
-- lines (loot, money, system): nothing other players say.
local EVENTS = {
  "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_COMPLETE", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_FINISHED",
  "QUEST_LOG_UPDATE", "QUEST_WATCH_UPDATE", "QUEST_LOOT_RECEIVED", "QUEST_GREETING", "QUEST_ITEM_UPDATE", "QUEST_POI_UPDATE",
  "UNIT_QUEST_LOG_CHANGED", "QUESTLINE_UPDATE", "GOSSIP_SHOW", "GOSSIP_CLOSED",
  "MAIL_SHOW", "MAIL_CLOSED", "MAIL_INBOX_UPDATE", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "UPDATE_PENDING_MAIL", "CLOSE_INBOX_ITEM",
  "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_AUCTION_CREATED", "AUCTION_HOUSE_PURCHASE_COMPLETED", "OWNED_AUCTIONS_UPDATED",
  "AUCTION_CANCELED", "AUCTION_HOUSE_SHOW_NOTIFICATION", "AUCTION_HOUSE_SHOW_ERROR", "COMMODITY_PURCHASE_SUCCEEDED", "BIDS_UPDATED",
  "AUCTION_OWNED_LIST_UPDATE", "AUCTION_ITEM_LIST_UPDATE", "NEW_AUCTION_UPDATE",
  "MERCHANT_SHOW", "MERCHANT_CLOSED", "MERCHANT_UPDATE", "TRAINER_SHOW", "TRAINER_CLOSED", "TRAINER_UPDATE", "TAXIMAP_OPENED", "TAXIMAP_CLOSED",
  "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "GUILDBANKBAGSLOTS_CHANGED",
  "GUILDBANKLOG_UPDATE", "GUILDBANK_UPDATE_MONEY", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
  "TRADE_SHOW", "TRADE_CLOSED", "TRADE_MONEY_CHANGED", "TRADE_ACCEPT_UPDATE", "UI_INFO_MESSAGE", "UI_ERROR_MESSAGE",
  "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "LOOT_SLOT_CLEARED", "BAG_UPDATE_DELAYED", "ITEM_PUSH", "PLAYER_MONEY", "BAG_NEW_ITEMS_UPDATED",
  "CHAT_MSG_LOOT", "CHAT_MSG_MONEY", "CHAT_MSG_SYSTEM", "CHAT_MSG_SKILL", "CHAT_MSG_COMBAT_XP_GAIN", "CHAT_MSG_COMBAT_FACTION_CHANGE",
  "CHAT_MSG_CURRENCY", "CHAT_MSG_OPENING", "CHAT_MSG_COMBAT_HONOR_GAIN",
  "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_FACTION", "FACTION_STANDING_CHANGED", "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED",
  "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_ITEM_CRAFTED_RESULT", "CRAFTINGORDERS_SHOW_CUSTOMER",
  "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
  "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
  "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "UPDATE_INSTANCE_INFO",
  "ENCOUNTER_START", "ENCOUNTER_END", "BOSS_KILL", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE",
  "PLAYER_UNGHOST", "CHALLENGE_MODE_COMPLETED", "LFG_COMPLETION_REWARD", "LFG_UPDATE", "GROUP_ROSTER_UPDATE", "RAID_INSTANCE_WELCOME",
  "VIGNETTE_MINIMAP_UPDATED", "VIGNETTES_UPDATED", "SUPER_TRACKING_CHANGED", "USER_WAYPOINT_UPDATED", "NEW_WMO_CHUNK",
  "TRAIT_CONFIG_UPDATED", "TRAIT_CONFIG_LIST_UPDATED", "TRAIT_CONFIG_CREATED", "TRAIT_CONFIG_DELETED", "PLAYER_TALENT_UPDATE",
  "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "CONFIRM_TALENT_WIPE",
  "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INVENTORY_DURABILITY", "PLAYER_UPDATE_RESTING", "TIME_PLAYED_MSG", "PLAYER_PVP_KILLS_CHANGED",
  "UPDATE_BATTLEFIELD_STATUS", "PVP_MATCH_COMPLETE", "HONOR_XP_UPDATE", "CURRENCY_DISPLAY_UPDATE", "ACHIEVEMENT_EARNED",
  "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "NEW_TOY_ADDED", "TRANSMOG_COLLECTION_UPDATED", "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE",
  "SCREENSHOT_SUCCEEDED", "SCREENSHOT_FAILED", "VOICE_CHAT_TTS_PLAYBACK_STARTED", "VOICE_CHAT_TTS_PLAYBACK_FINISHED",
  "CHAT_MSG_ADDON", "BN_CHAT_MSG_ADDON",
}
local OWN_UNIT = { UNIT_SPELLCAST_SENT = true, UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_SUCCEEDED = true, UNIT_SPELLCAST_INTERRUPTED = true,
  UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_CHANNEL_STOP = true, UNIT_QUEST_LOG_CHANGED = true }
local NOISY = { QUEST_LOG_UPDATE = true, BAG_UPDATE_DELAYED = true, UPDATE_FACTION = true, GUILD_ROSTER_UPDATE = true,
  GROUP_ROSTER_UPDATE = true, VIGNETTES_UPDATED = true, CURRENCY_DISPLAY_UPDATE = true, QUEST_POI_UPDATE = true }
local MAX_LOG = 800

local watch = { on = false, lines = {}, counts = {}, extra = {} }
local watchFrame
Dev.watch = watch

local function onWatched(_, event, ...)
  if not watch.on then return end
  if OWN_UNIT[event] and ... ~= "player" then return end
  -- Addon messages: only Ledger's own.
  if (event == "CHAT_MSG_ADDON" or event == "BN_CHAT_MSG_ADDON") then
    local prefix = ...
    if ns.IsSecret(prefix) or type(prefix) ~= "string" or not (prefix:find("^LOA") or prefix:find("^Ledger")) then return end
  end
  watch.counts[event] = (watch.counts[event] or 0) + 1
  if NOISY[event] and watch.counts[event] > 3 then return end -- counted, not listed
  if watch.filter and not event:find(watch.filter, 1, true) then return end
  if #watch.lines >= MAX_LOG then return end
  local args = {}
  local n = select("#", ...)
  for i = 1, math.min(n, 9) do
    local ok, text = pcall(safeText, (select(i, ...)), 60)
    args[i] = ok and text or "(?)"
  end
  watch.lines[#watch.lines + 1] = string.format("%6.1fs  %s  %s", GetTime() - watch.start, event, table.concat(args, ", "))
end

function Dev.EventsStop()
  if not watch.on then return end
  watch.on = false
  if watchFrame then watchFrame:UnregisterAllEvents() end
  local out = { "Ledger of Azeroth " .. tostring(ns.VERSION) .. " event log, " .. string.format("%.0f", GetTime() - watch.start) .. " seconds, " ..
    #watch.lines .. " lines" .. (watch.filter and (", only " .. watch.filter) or "") .. (watch.note and (", note: " .. watch.note) or "") }
  local where = Dev.WhereLine()
  out[#out + 1] = "Where: " .. where
  local counts = {}
  for e, n in pairs(watch.counts) do counts[#counts + 1] = e .. " x" .. n end
  table.sort(counts)
  out[#out + 1] = "Counts: " .. (#counts > 0 and table.concat(counts, ", ") or "nothing happened")
  if #watch.missing > 0 then out[#out + 1] = "Not in this game: " .. table.concat(watch.missing, ", ") end
  out[#out + 1] = ""
  for _, l in ipairs(watch.lines) do out[#out + 1] = l end
  ns.Debug.ShowText("Ledger event log", "Press Ctrl+C to copy it, then paste it to the developer.", table.concat(out, "\n"))
end

-- arg: seconds (default 60), "off", a part of an event name to keep only
-- those ("QUEST"), or "add EVENT_NAME" to watch one more event.
function Dev.Events(arg)
  arg = arg or ""
  if arg == "off" or arg == "stop" or (arg == "" and watch.on) then
    if watch.on then Dev.EventsStop() else ns.Print("The event watcher is not running.") end
    return
  end
  local add = arg:match("^add%s+([%w_]+)$")
  if add then
    watch.extra[add:upper()] = true
    ns.Print("Event watcher: " .. add:upper() .. " will be watched too.")
    return
  end
  if InCombatLockdown and InCombatLockdown() then ns.Print("Event watcher: leave combat first.") return end
  local secs = tonumber(arg:match("(%d+)")) or 60
  local filter = arg:match("([%a_]+)")
  watch.on, watch.lines, watch.counts, watch.start = true, {}, {}, GetTime()
  watch.filter = filter and filter:upper() or nil
  watch.missing = {}
  watchFrame = watchFrame or CreateFrame("Frame")
  watchFrame:SetScript("OnEvent", onWatched)
  local function reg(e)
    if e == "COMBAT_LOG_EVENT_UNFILTERED" or e == "COMBAT_LOG_EVENT" then return end
    local ok = pcall(watchFrame.RegisterEvent, watchFrame, e)
    if not ok then watch.missing[#watch.missing + 1] = e end
  end
  for _, e in ipairs(EVENTS) do reg(e) end
  for e in pairs(watch.extra) do reg(e) end
  ns.Print("Event watcher: watching for " .. secs .. " seconds" .. (watch.filter and (" (only " .. watch.filter .. ")") or "") ..
    ". Do the thing now; /loa events stops it sooner.")
  local started = watch.start
  ns.After(secs, function() if watch.on and watch.start == started then Dev.EventsStop() end end)
end

---------------------------------------------------------------------------
-- Point and report
---------------------------------------------------------------------------
local function focus()
  if GetMouseFoci then
    local ok, foci = pcall(GetMouseFoci)
    if ok and type(foci) == "table" then return foci[1] end
  end
  if GetMouseFocus then local ok, f = pcall(GetMouseFocus) if ok then return f end end
end

local function nameOf(f)
  if not f then return "?" end
  local ok, n = pcall(function() return (f.GetDebugName and f:GetDebugName()) or (f.GetName and f:GetName()) end)
  n = ok and n or nil
  if type(n) ~= "string" or n == "" then n = "(unnamed " .. tostring(f.GetObjectType and f:GetObjectType() or "frame") .. ")" end
  if #n > 90 then n = "..." .. n:sub(-87) end
  return n
end

local function rgb(r, g, b, a)
  if not r then return "?" end
  return string.format("%.2f %.2f %.2f", r, g, b) .. ((a and a < 0.995) and string.format(" a%.2f", a) or "")
end

-- Is this frame part of Ledger? (walks up to one of our windows)
local function ours(f)
  local n = 0
  while f and n < 40 do
    local name = f.GetName and f:GetName()
    if type(name) == "string" and name:find("LedgerOfAzeroth", 1, true) then return true end
    if (ns.MainWindow and ns.MainWindow.Frame and f == ns.MainWindow.Frame()) or (ns.Options and ns.Options.Frame and f == ns.Options.Frame()) then return true end
    f = f.GetParent and f:GetParent()
    n = n + 1
  end
  return false
end

-- The text nearest under the mouse, in this frame or the ones around it.
local function textUnder(f)
  local scale = UIParent:GetEffectiveScale()
  local cx, cy = GetCursorPosition()
  cx, cy = cx / scale, cy / scale
  local best, bestArea
  local function scan(frame, depth)
    if not frame or depth > 3 or not frame.GetRegions then return end
    for _, r in ipairs({ frame:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "FontString" and r:IsVisible() and (r:GetText() or "") ~= "" then
        local l, b, w, h = r:GetRect()
        if l and w and w > 0 then
          local s = r:GetEffectiveScale() / scale
          l, b, w, h = l * s, b * s, w * s, h * s
          if cx >= l - 2 and cx <= l + w + 2 and cy >= b - 2 and cy <= b + h + 2 and (not bestArea or w * h < bestArea) then best, bestArea = r, w * h end
        end
      end
    end
    if frame.GetChildren then for _, c in ipairs({ frame:GetChildren() }) do if c:IsVisible() then scan(c, depth + 1) end end end
  end
  scan(f, 0)
  if not best and f and f.GetParent then scan(f:GetParent(), 1) end
  return best
end

function Dev.Describe(f)
  local out = {}
  local function add(s) out[#out + 1] = s end
  add("Element: " .. nameOf(f) .. (ours(f) and "" or "  (not part of Ledger)"))
  local chain, p = {}, f and f.GetParent and f:GetParent()
  for _ = 1, 4 do if not p then break end chain[#chain + 1] = nameOf(p) p = p.GetParent and p:GetParent() end
  if #chain > 0 then add("Inside: " .. table.concat(chain, " < ")) end
  if f and f.GetSize then
    local ok, w, h = pcall(f.GetSize, f)
    if ok and w then add(string.format("Size: %.0f x %.0f, scale %.2f, level %s, strata %s", w, h, f.GetEffectiveScale and f:GetEffectiveScale() or 1,
      tostring(f.GetFrameLevel and f:GetFrameLevel() or "?"), tostring(f.GetFrameStrata and f:GetFrameStrata() or "?"))) end
  end
  if f and f.GetBackdropColor then
    local ok, r, g, b, a = pcall(f.GetBackdropColor, f)
    if ok and r then add("Background: " .. rgb(r, g, b, a)) end
    local ok2, r2, g2, b2, a2 = pcall(f.GetBackdropBorderColor, f)
    if ok2 and r2 then add("Border: " .. rgb(r2, g2, b2, a2)) end
  end
  local ok, fs = pcall(textUnder, f)
  if ok and fs then
    local font, size, flags = fs:GetFont()
    local r, g, b, a = fs:GetTextColor()
    add("Text: " .. safeText(fs:GetText(), 60))
    add("Font: " .. tostring(font and font:match("([^\\/]+)$") or font) .. ", " .. string.format("%.1f", size or 0) .. (flags and flags ~= "" and (", " .. flags) or ""))
    add("Text color: " .. rgb(r, g, b, a))
    local T = ns.Theme
    local win = T and T.current and T.current.color and (T.current.color.window or T.current.color.bg)
    if T and T.Contrast and type(win) == "table" then
      local okc, c = pcall(T.Contrast, { r, g, b }, win)
      if okc and type(c) == "number" then add(string.format("Contrast against the window: %.1f (under 4 is hard to read)", c)) end
    end
  end
  local T = ns.Theme
  local choice = T and T.Choice and T.Choice()
  add("Theme: " .. tostring(choice and choice.base or "?") .. (choice and choice.custom and next(choice.custom) and " (with own changes)" or ""))
  add("Tab: " .. tostring(ns.MainWindow and ns.MainWindow.Current and ns.MainWindow.Current() or "?") ..
    ((ns.Options and ns.Options.Frame and ns.Options.Frame() and ns.Options.Frame():IsShown()) and ", options open" or ""))
  if GetScreenWidth then add(string.format("Screen: %.0f x %.0f, UI scale %.2f", GetScreenWidth(), GetScreenHeight(), UIParent:GetEffectiveScale())) end
  if ns.Sandbox and ns.Sandbox.active then add("Sandbox: " .. ns.Sandbox.active.label) end
  return out
end

local function saveProblem(lines, note)
  local l = list("devProblems", 60)
  local entry = { "== " .. ns.RealDate("%Y-%m-%d %H:%M:%S") .. " (version " .. tostring(ns.VERSION) .. ")", "Note: " .. ((note and note ~= "") and note or "(none)") }
  for _, s in ipairs(lines) do entry[#entry + 1] = s end
  l[#l + 1] = table.concat(entry, "\n")
  local all = {}
  for i = #l, 1, -1 do all[#all + 1] = l[i] end
  pcall(ns.SaveReport, "Ledger problem reports", table.concat(all, "\n\n"))
  ns.Print("Problem saved (" .. #l .. " so far). It reaches the developer at your next /reload; a screenshot was taken too.")
end

local function noteBox(self) return self.editBox or self.EditBox end
StaticPopupDialogs["LEDGEROFAZEROTH_PROBLEM"] = {
  text = "What is wrong with this? (%s)",
  button1 = "Save", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 200, editBoxWidth = 320,
  OnAccept = function(self) local b = noteBox(self) saveProblem(self.data, b and b:GetText() or "") end,
  EditBoxOnEnterPressed = function(self)
    local popup = self:GetParent()
    saveProblem(popup.data, self:GetText() or "")
    popup:Hide()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

local pointer, marker
local function stopPointing()
  if pointer then pointer:Hide() end
  if marker then marker:Hide() end
end

-- Picks what is under the mouse right now.
function Dev.PickNow()
  local f = focus()
  if not f or f == WorldFrame then ns.Print("Point: nothing of the interface is under the mouse.") stopPointing() return end
  local ok, lines = pcall(Dev.Describe, f)
  if not ok then lines = { "Element: " .. nameOf(f), "(could not read more: " .. tostring(lines) .. ")" } end
  stopPointing()
  -- The picture first, while the screen still looks as it did.
  if Screenshot then pcall(Screenshot) end
  ns.After(0.4, function() StaticPopup_Show("LEDGEROFAZEROTH_PROBLEM", nameOf(f):sub(-40), nil, lines) end)
  return lines
end

-- /loa point: a frame follows the mouse; tap Alt on the thing that looks
-- wrong. Stops by itself after 30 seconds.
function Dev.Point()
  if pointer and pointer:IsShown() then stopPointing() ns.Print("Point: stopped.") return end
  if not pointer then
    pointer = CreateFrame("Frame", nil, UIParent)
    marker = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    marker:SetFrameStrata("TOOLTIP")
    if marker.SetBackdrop then
      marker:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
      marker:SetBackdropBorderColor(1, 0.2, 0.6, 1)
    end
    marker.label = marker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    marker.label:SetPoint("BOTTOMLEFT", marker, "TOPLEFT", 0, 2)
    marker.label:SetTextColor(1, 0.6, 0.85)
    pointer:SetScript("OnUpdate", function(self, dt)
      self.left = self.left - dt
      if self.left <= 0 then stopPointing() ns.Print("Point: stopped (30 seconds).") return end
      if IsAltKeyDown() then
        if not self.altWas then Dev.PickNow() end
        return
      end
      self.altWas = false
      local f = focus()
      if f and f ~= WorldFrame and f ~= marker and f.GetRect then
        local l, b, w, h = f:GetRect()
        if l and w then
          local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
          marker:ClearAllPoints()
          marker:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l * s, b * s)
          marker:SetSize(math.max(4, w * s), math.max(4, h * s))
          marker.label:SetText(nameOf(f):sub(-60))
          marker:Show()
          return
        end
      end
      marker:Hide()
    end)
  end
  pointer.left, pointer.altWas = 30, IsAltKeyDown()
  pointer:Show()
  ns.Print("Point: move the mouse over what looks wrong and tap Alt. Then say what is wrong with it.")
end

function Dev.ShowProblems()
  local l = list("devProblems", 60)
  local all = {}
  for i = #l, 1, -1 do all[#all + 1] = l[i] end
  ns.Debug.ShowText("Ledger problem reports", "Press Ctrl+C to copy it, then paste it to the developer.",
    #all > 0 and table.concat(all, "\n\n") or "Nothing yet. Type /loa point, move the mouse over what looks wrong and tap Alt.")
end

---------------------------------------------------------------------------
-- Findings summary: /loa findings
-- Everything the tools found, on one page: errors, the latest reports,
-- problem reports, test lab marks and what is still running.
---------------------------------------------------------------------------
function Dev.Findings(quiet)
  local L = {}
  local function add(s) L[#L + 1] = s end
  add("Ledger of Azeroth " .. tostring(ns.VERSION) .. " findings, " .. ns.RealDate("%Y-%m-%d %H:%M"))
  local errs = ns.errors or {}
  add("")
  add("Errors this session: " .. #errs)
  for i = 1, math.min(#errs, 8) do add("  " .. tostring(errs[i].where) .. ": " .. tostring(errs[i].err):sub(1, 200)) end
  local R = _G["LedgerOfAzerothReports"]
  add("")
  add("Reports (newest first):")
  local reps = {}
  if type(R) == "table" then for k, v in pairs(R) do if type(v) == "table" then reps[#reps + 1] = { k = k, v = v } end end end
  table.sort(reps, function(a, b) return tostring(a.v.t) > tostring(b.v.t) end)
  if #reps == 0 then add("  none yet: /loa testall makes them") end
  for _, e in ipairs(reps) do
    if e.k ~= "Ledger findings" then add("  " .. tostring(e.v.t) .. "  " .. e.k .. ": " .. tostring(e.v.lines and e.v.lines[1] or ""):sub(1, 160)) end
  end
  local probs = ns.db.devProblems or {}
  add("")
  add("Problem reports (/loa point): " .. #probs)
  for i = math.max(1, #probs - 4), #probs do if probs[i] then add("  " .. tostring(probs[i]):match("^[^\n]*"):sub(1, 160)) end end
  local lab = ns.db.testLab
  if lab and lab.r then
    local pass, fail, failed = 0, 0, {}
    for id, m in pairs(lab.r) do
      if m == "fail" or (type(m) == "table" and m.mark == "fail") then fail = fail + 1 failed[#failed + 1] = id
      elseif m == "pass" or (type(m) == "table" and m.mark == "pass") then pass = pass + 1 end
    end
    table.sort(failed)
    add("")
    add("Test lab (" .. tostring(lab.version) .. "): " .. pass .. " pass, " .. fail .. " fail" .. (fail > 0 and (": " .. table.concat(failed, ", ")) or ""))
  end
  add("")
  add("Saved places: " .. #(ns.db.devPlaces or {}) .. ", event recordings: " .. #(ns.db.devRecordings or {}) ..
    ", own guides: " .. #(ns.Guides and ns.Guides.Own and ns.Guides.Own() or {}))
  local on = {}
  if ns.Sandbox and ns.Sandbox.active then on[#on + 1] = ns.Sandbox.active.label end
  if ns.GuideTools and ns.GuideTools.Recording() then on[#on + 1] = "guide recorder" end
  if ns.Replay and ns.Replay.Recording() then on[#on + 1] = "event recording" end
  if ns.Perf and ns.Perf.Running() then on[#on + 1] = "speed meter" end
  if Dev.watch and Dev.watch.on then on[#on + 1] = "event watcher" end
  add("Running now: " .. (#on > 0 and table.concat(on, ", ") or "nothing"))
  local text = table.concat(L, "\n")
  pcall(ns.SaveReport, "Ledger findings", text)
  if not quiet and ns.Debug and ns.Debug.ShowText then ns.Debug.ShowText("Ledger findings", "Saved for the developer: /reload to keep it.", text) end
  return text
end

---------------------------------------------------------------------------
-- Run everything: /loa testall
-- Self-test, simulator, data doctor (looking only) and the layout check in
-- every theme, one after the other, then one summary. Every report is kept
-- for the developer at the next /reload.
---------------------------------------------------------------------------
function Dev.TestAll()
  if InCombatLockdown and InCombatLockdown() then ns.Print("Run everything: leave combat first.") return end
  if ns.AutoTest and ns.AutoTest.running then ns.Print("A test is already running.") return end
  if ns.Sandbox and ns.Sandbox.active then ns.Print("Run everything works on your real data: leave " .. ns.Sandbox.active.label .. " first.") return end
  local summary = { "Ledger of Azeroth " .. tostring(ns.VERSION) .. ", run everything, " .. ns.RealDate("%Y-%m-%d %H:%M") }
  local function step(name, fn)
    local ok, text, problems = pcall(fn)
    if not ok then
      summary[#summary + 1] = name .. ": ERROR " .. tostring(text)
      return
    end
    pcall(ns.SaveReport, "Ledger " .. name:lower(), text)
    local first = type(text) == "string" and text:match("^[^\n]*") or ""
    summary[#summary + 1] = name .. ": " .. (problems and problems > 0 and (problems .. " to look at. ") or "fine. ") .. first:gsub("^Ledger of Azeroth [%d%.]+ ", "")
  end
  ns.Print("Run everything: self-test, simulator and data doctor now, then the layout check in every theme (a few minutes). Please don't click meanwhile.")
  step("Self-test", function()
    local text = ns.SelfTest.Run()
    local fails = 0
    for line in text:gmatch("[^\n]+") do if line:find("^MISS ") then fails = fails + 1 end end
    return text, fails
  end)
  step("Simulator", function() return ns.Sim.Run() end)
  step("Data doctor", function() return ns.Doctor.Run(false) end)
  if ns.GuideTools then
    step("Guide check", function()
      local list = {}
      for _, g in pairs(ns.db.guides or {}) do list[#list + 1] = g end
      return ns.GuideTools.CheckText(list)
    end)
  end
  if not (ns.AutoTest and ns.AutoTest.Run) then
    ns.Debug.ShowText("Ledger run everything", "Saved for the developer: type /reload now.", table.concat(summary, "\n"))
    return
  end
  local function layout(netLine)
  ns.AutoTest.Run(true, function(text, problems)
    local first = text:match("^[^\n]*") or ""
    if netLine then summary[#summary + 1] = netLine end
    summary[#summary + 1] = "Layout check: " .. (problems > 0 and (problems .. " to look at. ") or "fine. ") .. first:gsub("^Ledger of Azeroth [%d%.]+ ", "")
    summary[#summary + 1] = ""
    summary[#summary + 1] = "Every full report is saved too. Type /reload now so the developer can read them."
    pcall(ns.SaveReport, "Ledger run everything", table.concat(summary, "\n"))
    pcall(Dev.Findings, true)
    ns.Debug.ShowText("Ledger run everything", "Type /reload now: then the developer can read every report.", table.concat(summary, "\n"))
  end)
  end
  -- The network check with a fake second player takes a few seconds.
  if ns.Net and ns.Net.Check then
    ns.Net.Check(function(text, problems)
      layout("Network check: " .. (problems > 0 and (problems .. " to look at.") or "fine."))
    end)
  else
    layout()
  end
end
