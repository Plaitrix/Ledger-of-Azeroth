-- /loa selftest: checks that the game gives Ledger what it needs (the APIs
-- it calls, its fonts and art, its saved data) and lists anything missing,
-- in a copyable window for bug reports. Also the error catcher: the first
-- Ledger error of a session shows a small popup that says how to report it.
local _, ns = ...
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
  { "MouseIsOver", "HUD idle fade" },
  { "IsInInstance", "HUD layouts by situation" },
  { "TSM_API", "TSM prices (optional)" },
  { "Auctionator.API.v1", "Auctionator prices (optional)" },
}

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
  for _, f in ipairs(ns.Theme.FONTS) do
    if f[3] then
      fs:SetFont(STANDARD_TEXT_FONT, 12, "")
      local ok = pcall(fs.SetFont, fs, f[3], 12, "")
      local got = fs.GetFont and fs:GetFont()
      add(ok and type(got) == "string" and got:lower():find(f[3]:match("[^\\]+$"):lower(), 1, true) ~= nil, "font " .. f[2])
    end
  end
  local tex = probe:CreateTexture()
  for _, name in ipairs({ "round_fill", "cut_fill", "round_stroke1", "glow_corner", "bg_stone", "vignette" }) do
    local ok = tex:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\" .. name)
    add(ok ~= false, "texture " .. name)
  end
  add(probe.SetClipsChildren ~= nil, "frame clipping (sidebar corners)")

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

  lines[#lines + 1] = ""
  local errs = ns.errors or {}
  lines[#lines + 1] = "Errors this session: " .. #errs
  for i = 1, math.min(#errs, 5) do
    local e = errs[i]
    lines[#lines + 1] = "  " .. date("%H:%M:%S", e.t) .. "  " .. tostring(e.where) .. ": " .. tostring(e.err):sub(1, 300)
  end
  table.insert(lines, 2, bad == 0 and "Everything Ledger needs is here." or (bad .. " things are missing (see MISS below). Optional ones are fine to miss."))
  return table.concat(lines, "\n"), bad
end

function ST.Show()
  local text = ST.Run()
  ns.Debug.ShowText("Ledger self-test", "Press Ctrl+C to copy it into a bug report.", text)
end

-- The error catcher's popup: once per session, out of the way.
local told = false
ns.OnError = function(err, where)
  if told or not ns.Toast or not ns.db then return end
  told = true
  C_Timer.After(1, function()
    ns.Toast(nil, "Ledger hit an error", "Type /loa debug to copy the details for a bug report. Ledger keeps working.")
  end)
end
