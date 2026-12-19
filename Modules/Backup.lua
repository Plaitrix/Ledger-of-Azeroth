-- Backup string and data sizes (Options > Data).
--   /loa backup          one line of text with all of Ledger's data
--   /loa restore         paste a backup; it asks before it replaces anything,
--                        and /loa undo puts the old data back
--   /loa datasize        how big each kind of record is
local _, ns = ...
local B = {}
ns.Backup = B

local TAG = "LOAK1"
-- Left out of a backup: test recordings (big, and only for the developer).
local SKIP = { devRecordings = true }

local function copy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local o = {}
  seen[t] = o
  for k, v in pairs(t) do o[k] = copy(v, seen) end
  return o
end

function B.Make()
  local data = {}
  for k, v in pairs(ns.db) do if not SKIP[k] then data[k] = v end end
  return ns.Share.Encode(TAG, { v = ns.VERSION, t = ns.Time(), who = ns.charKey, db = data }, true)
end

-- Returns the backup's table, or nil and a message for the player.
function B.Read(text)
  local tag, value = ns.Share.Decode(text, true)
  if not tag then return nil, value end
  if tag ~= TAG or type(value) ~= "table" or type(value.db) ~= "table" then
    return nil, "That is not a Ledger of Azeroth backup. A backup starts with " .. TAG .. "."
  end
  if type(value.db.chars) ~= "table" or type(value.db.settings) ~= "table" then
    return nil, "The backup has no characters or settings in it."
  end
  return value
end

-- Replace the data with a backup, in place (so every part of Ledger keeps
-- working), keeping a copy for /loa undo.
function B.Restore(value)
  if ns.Undo then ns.Undo.Keep("Restored a backup", { ns.db }) end
  local keepDev = ns.db.devRecordings
  ns.Undo.Restore(ns.db, value.db)
  ns.db.devRecordings = keepDev
  ns.SafeRefresh()
end

function B.Show()
  local ok, text = pcall(B.Make)
  if not ok then ns.Print("|cffff8080The backup could not be made: " .. tostring(text) .. "|r") return end
  ns.Debug.ShowText("Backup of all Ledger data (" .. math.floor(#text / 1024 + 0.5) .. " KB)",
    "Press Ctrl+C to copy, and keep it in a text file. /loa restore reads it back.", text, nil, true)
end

StaticPopupDialogs["LEDGEROFAZEROTH_RESTORE"] = {
  text = "%s", button1 = YES or "Yes", button2 = NO or "No",
  OnAccept = function(_, value) B.Restore(value) ns.Print("Backup restored. /loa undo puts your old data back. A /reload is a good idea now.") end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3, showAlert = true,
}

function B.ShowRestore()
  ns.Debug.ShowText("Restore a backup", "Paste the backup here (Ctrl+V), then press Restore.", "",
    { "Restore", function(text)
      local value, msg = B.Read(text)
      if not value then return false, msg end
      local n = 0
      for _ in pairs(value.db.chars) do n = n + 1 end
      local when = value.t and date("%Y-%m-%d %H:%M", value.t) or "an unknown day"
      StaticPopup_Show("LEDGEROFAZEROTH_RESTORE", "Replace all Ledger data with the backup from " .. when
        .. " (version " .. tostring(value.v or "?") .. ", " .. n .. " characters)?", nil, value)
      return true
    end, "It asks before it replaces anything, and /loa undo puts your data back until you /reload." })
end

---------------------------------------------------------------------------
-- Data sizes
---------------------------------------------------------------------------
local NAMES = {
  chars = "Characters (gold ledger, bags, quests, levels)", sales = "Sales", auctions = "Your auctions", runs = "Runs",
  sessions = "Sessions", farmSessions = "Farm sessions", farms = "Farm zones", nodes = "Your gathered nodes",
  crafting = "Recipes", priceHist = "Price history", priceWatch = "Price watch list", itemLog = "Loot counts",
  itemOrigin = "Item origins (recorder)", questData = "Quest data (recorder)", bossDrops = "Boss drops (recorder)",
  guides = "Guides", guideResults = "Guide results", routes = "Routes", farmLots = "Farm lots", flips = "Flips",
  skinning = "Skinning", pvp = "PvP matches", itemNames = "Item names", itemNamesById = "Item names by id",
  devRecordings = "Test recordings (developer)", settings = "Settings", alerts = "Alert history",
}

local function count(v, seen)
  if type(v) ~= "table" then
    return 0, type(v) == "string" and (#v + 4) or 9
  end
  seen = seen or {}
  if seen[v] then return 0, 0 end
  seen[v] = true
  local n, bytes = 0, 8
  for k, x in pairs(v) do
    n = n + 1
    local _, kb = count(k, seen)
    local _, xb = count(x, seen)
    bytes = bytes + kb + xb
  end
  return n, bytes
end

-- { { key, name, entries, bytes } }, biggest first, and the total bytes.
function B.Sizes()
  local out, total = {}, 0
  for k, v in pairs(ns.db) do
    if type(v) == "table" then
      local n, bytes = count(v)
      total = total + bytes
      out[#out + 1] = { k, NAMES[k] or k, n, bytes }
    end
  end
  table.sort(out, function(a, b) return a[4] > b[4] end)
  return out, total
end

function B.SizeText()
  local list, total = B.Sizes()
  local lines = { string.format("Ledger of Azeroth %s data: about %d KB in all (the saved file on disk is larger).", ns.VERSION, math.floor(total / 1024 + 0.5)), "" }
  for _, e in ipairs(list) do
    lines[#lines + 1] = string.format("%6d KB  %6d entries  %s", math.floor(e[4] / 1024 + 0.5), e[3], e[2])
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "Options > Data has a button to clear each kind. Test recordings can go with /loa datasize clear."
  return table.concat(lines, "\n"), total
end

function B.ShowSizes()
  local text = B.SizeText()
  ns.Debug.ShowText("Data sizes", "How much each kind of record takes, biggest first.", text, nil, true)
end

function B.ClearDev()
  if ns.Undo then ns.Undo.Keep("Cleared the test recordings", { ns.db }) end
  ns.db.devRecordings = nil
  ns.Print("Test recordings cleared.")
end

ns:Listen("READY", function()
  if not ns.Sim or B.simAdded then return end
  B.simAdded = true
  ns.Sim.Add("backup", "A backup reads back to the same data", {}, function()
    local text = B.Make()
    local value, msg = B.Read(text)
    if not value then return false, msg end
    if ns.Share.Serialize(value.db, true) ~= ns.Share.Serialize((function()
      local d = {} for k, v in pairs(ns.db) do if not SKIP[k] then d[k] = v end end return d end)(), true) then
      return false, "the backup differs from the data"
    end
    return true
  end)
end)

B.Copy = copy
