-- /loa selftest: checks that the game gives Ledger what it needs (the APIs
-- it calls, its fonts and art, its saved data) and lists anything missing,
-- in a copyable window for bug reports. Also the error catcher: the first
-- Ledger error of a session shows a small popup that says how to report it.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local ST = {}
ns.SelfTest = ST

local function has(path)
  local t = _G
  for part in path:gmatch("[^%.]+") do
    if type(t) ~= "table" then return false end
    t = t[part]
  end
  return t ~= nil
end

-- What Ledger uses, and what breaks without it.
local APIS = {
  { "C_Container.GetContainerItemInfo", "bags, sell list, mail" },
  { "C_Container.GetContainerNumFreeSlots", "free bag slots" },
  { "C_Item.GetItemInfo", "item names and prices" },
  { "C_Item.GetItemStats", "suggested gear" },
  { "C_Map.GetBestMapForUnit", "zones, pins, routes" },
  { "C_Map.GetPlayerMapPosition", "pins, routes, quest spots" },
  { "C_Reputation.GetNumFactions", "Reputation tab" },
  { "C_Reputation.GetWatchedFactionData", "HUD reputation widget" },
  { "C_QuestLog.GetQuestObjectives", "quest objective spots" },
  { "C_QuestLog.GetInfo", "quest objective spots" },
  { "C_TradeSkillUI.GetRecipeSchematic", "crafting" },
  { "C_AuctionHouse.PostItem", "auction tracking" },
  { "C_Timer.NewTicker", "everything that updates" },
  { "GetSavedInstanceInfo", "lockouts on the Characters tab" },
  { "ColorPickerFrame", "theme colors" },
  { "IsInInstance", "HUD layouts by situation" },
  { "TSM_API", "TSM prices (optional)" },
  { "Auctionator.API.v1", "Auctionator prices (optional)" },
}

-- Limits for /loa selftest. Set from a year of demo data in tests/t_perf.lua
-- (see tests/out/perf.txt) with room to spare.
ST.BUDGET = { readyMs = 250, memoryKB = 60000, dataKB = 20000 }

function ST.Run()
  local lines, bad = {}, 0
  local function add(ok, text)
    lines[#lines + 1] = (ok and "OK   " or "MISS ") .. text
    if not ok then bad = bad + 1 end
  end
  local _, build, _, iface = GetBuildInfo()
  lines[#lines + 1] = "Ledger of Azeroth " .. tostring(ns.VERSION) .. "  client " .. tostring(build) .. "  interface " .. tostring(iface)
  lines[#lines + 1] = ""
  lines[#lines + 1] = "Game functions:"
  for _, a in ipairs(APIS) do add(has(a[1]), a[1] .. "  (" .. a[2] .. ")") end

  lines[#lines + 1] = ""
  lines[#lines + 1] = "Fonts and art:"
  local probe = CreateFrame("Frame")
  local fs = probe:CreateFontString(nil, "OVERLAY")
  if ns.Theme.WarmFonts then ns.Theme.WarmFonts() end
  for _, f in ipairs(ns.Theme.FONTS) do
    if f[3] then
      fs:SetFont(STANDARD_TEXT_FONT, 12, "")
      local ok = pcall(fs.SetFont, fs, f[3], 12, "")
      local got = fs.GetFont and fs:GetFont()
      local want = f[3]:match("[^\\]+$"):lower()
      local good = ok and type(got) == "string" and got:lower():find(want, 1, true) ~= nil
      if not good then
        -- A new string can come back empty while the font is there: ask the
        -- one Ledger keeps loaded.
        local kept = ns.Theme.preload[f[1]]
        got = kept and kept.GetFont and kept:GetFont()
        good = type(got) == "string" and got:lower():find(want, 1, true) ~= nil
      end
      add(good, "font " .. f[2])
    end
  end
  local tex = probe:CreateTexture()
  for _, name in ipairs({ "round_fill", "cut_fill", "scoop_fill", "notch_fill", "step_fill", "ornate_fill", "round_stroke1", "glow_corner", "bg_stone", "bg_parchment", "seal", "ribbon", "vignette" }) do
    local ok = tex:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\" .. name)
    add(ok ~= false, "texture " .. name)
  end
  add(probe.SetClipsChildren ~= nil, "frame clipping (sidebar corners)")

  lines[#lines + 1] = ""
  lines[#lines + 1] = "Checks for coming features (to plan what Ledger can build):"
  for _, l in ipairs(ST.Probes()) do lines[#lines + 1] = "     " .. l end

  lines[#lines + 1] = ""
  lines[#lines + 1] = "Saved data:"
  local db = ns.db or {}
  local chars = 0
  for _ in pairs(db.chars or {}) do chars = chars + 1 end
  add(chars > 0, chars .. " characters")
  add(type(db.settings) == "table", "settings")
  local function count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end
  lines[#lines + 1] = "     runs " .. #(db.runs or {}) .. ", farms " .. count(db.farms) .. ", item origins " .. count(db.itemOrigin) ..
    ", quests seen " .. count(db.questData) .. ", bosses " .. count(db.bossDrops)
  lines[#lines + 1] = "     theme " .. tostring(ns.Theme.Get().id) .. ", HUD layout " .. tostring(select(2, ns.HUD.Active()))
  -- Performance budget: start-up time, memory and data size against limits.
  local _, bytes = ns.Backup.Sizes()
  local mem = ns.Perf and ns.Perf.Memory and ns.Perf.Memory()
  local B = ST.BUDGET
  local kb = math.floor(bytes / 1024 + 0.5)
  add(not ns.readyMs or ns.readyMs <= B.readyMs, "start-up " .. (ns.readyMs and (math.floor(ns.readyMs + 0.5) .. " ms") or "not measured") .. " (budget " .. B.readyMs .. " ms)")
  add(not mem or mem <= B.memoryKB, "memory " .. (mem and (math.floor(mem + 0.5) .. " KB") or "unknown") .. " (budget " .. B.memoryKB .. " KB)")
  add(kb <= B.dataKB, "saved data about " .. kb .. " KB (budget " .. B.dataKB .. " KB)")
  if ns.FarmLots then
    local c = ns.FarmLots.Counts()
    lines[#lines + 1] = "     farm lots: " .. c.lots .. " open lots of " .. c.items .. " items, " .. c.farms .. " farms with sales"
  end

  lines[#lines + 1] = ""
  pcall(ns.ReadBugGrabber)
  local errs = ns.errors or {}
  lines[#lines + 1] = "Catches its own errors: " .. (ST.CatchesErrors() and "yes" or "NO") ..
    (_G["BugGrabber"] and (", BugGrabber " .. (ns.bugGrabber and "connected" or "loaded but not connected")) or ", no BugGrabber")
  lines[#lines + 1] = "Errors this session: " .. #errs
  for i = 1, math.min(#errs, 5) do
    local e = errs[i]
    lines[#lines + 1] = "  " .. date("%H:%M:%S", e.t) .. "  " .. tostring(e.where) .. ": " .. tostring(e.err):sub(1, 300)
  end
  table.insert(lines, 2, bad == 0 and "Everything Ledger needs is here." or (bad .. " things are missing (see MISS below). Optional ones are fine to miss."))
  -- Every game name Ledger's code uses (list written by tools/api/check_api.py
  -- before each update). Missing ones usually have a fallback; the developer
  -- checks each one.
  if ns.API_USED then
    local missing = {}
    for _, name in ipairs(ns.API_USED) do if not has(name) then missing[#missing + 1] = name end end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Game names used by Ledger: " .. #ns.API_USED .. ", not in this game: " .. #missing ..
      (#missing > 0 and (" (most have a fallback): " .. table.concat(missing, ", ")) or "")
  end
  return table.concat(lines, "\n"), bad
end

-- Read-only checks of game functions later features would use. Nothing is
-- changed in the game: a waypoint is not set, nothing is learned.
local PREFIX = "LedgerST"
ST.selfMsg = nil -- nil = not sent, else { sent = {how = result}, got = {how = true} }
ns:On("CHAT_MSG_ADDON", function(_, prefix, msg, channel)
  if prefix == PREFIX and type(ST.selfMsg) == "table" and type(msg) == "string" then
    ST.selfMsg.got[msg] = channel or true
  end
end)

-- Channel chat (trade chat radar later): is the text readable to addons?
ST.channel = nil -- nil = no message seen yet, else "readable" or "secret"
ns:On("CHAT_MSG_CHANNEL", function(_, text)
  if ST.channel then return end
  local secret = type(issecretvalue) == "function" and issecretvalue(text)
  ST.channel = (secret or type(text) ~= "string") and "secret" or "readable"
end)

local function try(fn, ...)
  if type(fn) ~= "function" then return "missing" end
  local ok, a, b = pcall(fn, ...)
  if not ok then return "error: " .. tostring(a):sub(1, 80) end
  if b ~= nil then return tostring(a) .. ", " .. tostring(b) end
  return tostring(a)
end
local function count(fn, ...)
  if type(fn) ~= "function" then return "missing" end
  local ok, t = pcall(fn, ...)
  if not ok then return "error: " .. tostring(t):sub(1, 80) end
  return type(t) == "table" and tostring(#t) or tostring(t)
end

function ST.Probes()
  local out = {}
  local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  out[#out + 1] = "map " .. tostring(map)
  -- 1. Waypoints.
  out[#out + 1] = "waypoint: SetUserWaypoint " .. (has("C_Map.SetUserWaypoint") and "yes" or "no") ..
    ", SetSuperTrackedUserWaypoint " .. (has("C_SuperTrack.SetSuperTrackedUserWaypoint") and "yes" or "no") ..
    ", can set on this map " .. (map and C_Map.CanSetUserWaypointOnMap and try(C_Map.CanSetUserWaypointOnMap, map) or "?")
  -- 2. Quests on the map.
  if map then
    if C_QuestLine and C_QuestLine.RequestQuestLinesForMap then pcall(C_QuestLine.RequestQuestLinesForMap, map) end
    out[#out + 1] = "quests on map " .. count(C_QuestLog and C_QuestLog.GetQuestsOnMap, map) ..
      ", quest lines " .. count(C_QuestLine and C_QuestLine.GetAvailableQuestLines, map) .. " (run again if 0: the game loads them)"
  end
  -- 3. Addon messages to yourself, several ways. Each message names its way,
  -- and the result code of each send is kept (0 = success).
  if ST.selfMsg == nil then
    local C = C_ChatInfo
    if C and C.RegisterAddonMessagePrefix and C.SendAddonMessage then
      local okReg, reg = pcall(C.RegisterAddonMessagePrefix, PREFIX)
      local st = { sent = {}, got = {}, reg = okReg and tostring(reg) or "error" }
      ST.selfMsg = st
      local name, realm = UnitFullName and UnitFullName("player")
      local short = UnitName("player")
      local full = name and realm and realm ~= "" and (name .. "-" .. realm) or nil
      local function try(how, chan, target)
        local ok, res = pcall(C.SendAddonMessage, PREFIX, how, chan, target)
        st.sent[how] = ok and tostring(res) or "error"
      end
      try("w-short", "WHISPER", short)
      if full and full ~= short then try("w-full", "WHISPER", full) end
      -- Forever names have a first and a last name: try the whole name too.
      local whole = ns.charKey and ns.charKey:match("^([^%-]+)")
      if whole and whole ~= short and whole ~= full then try("w-name", "WHISPER", whole) end
      local gun = GetUnitName and GetUnitName("player", true)
      if gun and gun ~= short and gun ~= full and gun ~= whole then try("w-unit", "WHISPER", gun) end
      if IsInGuild and IsInGuild() then try("guild", "GUILD") end
      if IsInGroup and IsInGroup() then try("party", "PARTY") end
      out[#out + 1] = "addon message to yourself: sent (prefix registered " .. st.reg .. "), run /loa selftest again to see what arrived"
    else
      out[#out + 1] = "addon message to yourself: C_ChatInfo.SendAddonMessage missing"
    end
  else
    local st, parts = ST.selfMsg, {}
    for how, res in pairs(st.sent) do
      parts[#parts + 1] = how .. " sent " .. res .. (st.got[how] and " ARRIVED" or " not arrived")
    end
    table.sort(parts)
    out[#out + 1] = "addon messages (" .. (UnitName("player") or "?") .. "): " .. table.concat(parts, ", ")
  end
  -- 4. Talents.
  out[#out + 1] = "talents: GetNumTalentTabs " .. try(GetNumTalentTabs) .. ", LearnTalent " .. (type(LearnTalent) == "function" and "yes" or "no") ..
    ", C_ClassTalents.GetActiveConfigID " .. (C_ClassTalents and try(C_ClassTalents.GetActiveConfigID) or "missing")
  -- 4b. Talent loadout strings (read only): can guides carry the game's own?
  do
    local CT, TR = C_ClassTalents, C_Traits
    local cfg = CT and CT.GetActiveConfigID and select(2, pcall(CT.GetActiveConfigID))
    local str = cfg and TR and TR.GenerateImportString and select(2, pcall(TR.GenerateImportString, cfg))
    local ver = TR and TR.GetLoadoutSerializationVersion and select(2, pcall(TR.GetLoadoutSerializationVersion))
    local spec = GetSpecialization and GetSpecializationInfo and select(2, pcall(function() return (GetSpecializationInfo(GetSpecialization())) end))
    local ids = CT and CT.GetConfigIDsBySpecID and select(2, pcall(CT.GetConfigIDsBySpecID, spec))
    out[#out + 1] = "talent loadouts: import string " .. (type(str) == "string" and (#str .. " letters") or "none") ..
      ", version " .. tostring(ver) .. ", saved loadouts " .. (type(ids) == "table" and #ids or "none") ..
      ", ViewLoadout " .. (CT and CT.ViewLoadout and "yes" or "no") .. ", ImportLoadout " .. (CT and CT.ImportLoadout and "yes" or "no")
  end
  -- 5. Guild bank.
  out[#out + 1] = "guild bank: enabled " .. (C_GuildBank and try(C_GuildBank.IsGuildBankEnabled) or "missing") ..
    ", GetGuildBankMoney " .. try(GetGuildBankMoney) .. ", QueryGuildBankLog " .. (type(QueryGuildBankLog) == "function" and "yes" or "no")
  -- 6. Text to speech.
  out[#out + 1] = "text to speech voices " .. count(C_VoiceChat and C_VoiceChat.GetTtsVoices) ..
    ", SpeakText " .. (has("C_VoiceChat.SpeakText") and "yes" or "no")
  -- 7. Auctionator.
  out[#out + 1] = "Auctionator: MultiSearch " .. (has("Auctionator.API.v1.MultiSearch") and "yes" or "no") ..
    ", CreateShoppingList " .. (has("Auctionator.API.v1.CreateShoppingList") and "yes" or "no")
  -- 8. Channel chat and vignettes (rares).
  out[#out + 1] = "channel chat text: " .. (ST.channel or "no channel message seen yet (join a channel, run again)") ..
    ", issecretvalue " .. (type(issecretvalue) == "function" and "exists" or "missing")
  out[#out + 1] = "vignettes near you: " .. count(C_VignetteInfo and C_VignetteInfo.GetVignettes)
  out[#out + 1] = "Screenshot " .. (type(Screenshot) == "function" and "yes" or "no") ..
    ", PlaySoundFile " .. (type(PlaySoundFile) == "function" and "yes" or "no") ..
    ", texture rotation " .. ((CreateFrame("Frame"):CreateTexture()).SetRotation and "yes" or "no")
  return out
end

function ST.Show()
  local text = ST.Run()
  ns.Debug.ShowText("Ledger self-test", "Press Ctrl+C to copy it into a bug report.", text)
end

-- Does an error in a script of ours really reach Ledger's error list? Breaks
-- a hidden frame's script on purpose; nothing is kept or passed on.
function ST.CatchesErrors()
  local got
  local real = ns.LogError
  ns.LogError = function(err) got = tostring(err) end
  local f = ns.CreateFrame("Frame")
  f:Hide()
  f:SetScript("OnShow", function() error("on purpose") end)
  pcall(f.Show, f)
  f:Hide()
  ns.LogError = real
  return got ~= nil and got:find("on purpose", 1, true) ~= nil
end
ns:Listen("READY", function()
  -- Popups are the game's frames: their buttons are guarded here.
  for key, d in pairs(StaticPopupDialogs or {}) do
    if type(key) == "string" and key:find("^LEDGEROFAZEROTH") and type(d) == "table" and not d.ledgerGuarded then
      d.ledgerGuarded = true
      for _, name in ipairs({ "OnAccept", "OnShow", "OnHide", "OnCancel", "EditBoxOnEnterPressed", "EditBoxOnEscapePressed" }) do
        if type(d[name]) == "function" then d[name] = ns.Guard(d[name], "popup " .. key) end
      end
    end
  end
  if ns.Sim and not ST.simAdded then
    ST.simAdded = true
    ns.Sim.Add("errorcatch", "An error in one of Ledger's own scripts is caught", {}, function()
      if not ST.CatchesErrors() then return false, "the error was not caught" end
      return true
    end)
  end
end)

-- The error catcher's popup: once per session, out of the way.
local told = false
ns.OnError = function(err, where)
  if told or not ns.Toast or not ns.db then return end
  told = true
  ns.After(1, function()
    ns.Toast(nil, "Ledger hit an error", "Click here to copy the bug report (or type /loa bug). Ledger keeps working.", nil,
      function() ns.Debug.Show() end, 14)
  end)
end
