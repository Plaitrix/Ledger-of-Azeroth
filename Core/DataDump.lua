-- Data dump (/loa datadump [part]): everything Ledger has learned, as plain
-- text to paste to the developer. It feeds better guides (drops, kills, run
-- times, node yields, quest givers) and finds bugs in what was counted.
-- Other players' names (buyers, senders) and player GUIDs are left out.
-- Settings and price caches are left out (they say nothing new and are big).
local _, ns = ...
local time, date = ns.Time, ns.Date
local DD = {}
ns.DataDump = DD

-- Account-wide parts, then this character's and your alts' parts.
DD.DB_PARTS = {
  { "runs", "Dungeon and instance runs: kills, bosses, boss loot, items, time" },
  { "farms", "Farms: places and what they gave" },
  { "farmSessions", "Farm sessions" },
  { "sessions", "Play sessions" },
  { "itemOrigin", "Where items came from: source kinds, mob ids, zones" },
  { "questData", "Quests: givers, enders, objective spots, rewards" },
  { "bossDrops", "Boss drops" },
  { "bossTimes", "Boss fights: kills, fight time, best time, wipes" },
  { "skillUps", "Skill points: what gave a profession point, at which skill" },
  { "mapPaths", "Paths and patrols drawn or walked on the map" },
  { "instanceTimes", "Instance times" },
  { "nodeYield", "What a gather of each node gives" },
  { "nodes", "Nodes you found, by map" },
  { "skinning", "Skinning by zone and creature" },
  { "objectItems", "Items from objects" },
  { "guideResults", "Guide results" },
  { "guides", "Your guides" },
  { "sales", "Sales (buyers left out)" },
  { "auctions", "Auction history" },
  { "flips", "Flips" },
  { "crafting", "Crafting" },
  { "pvp", "PvP matches" },
  { "goals", "Goals" },
  { "itemLog", "Looted counts per item" },
  { "vendorBook", "Vendor prices and where to buy" },
  { "townBook", "Vendors, trainers and town services, where they are" },
  { "trainerBook", "Trainer costs by level" },
  { "mobBook", "Mob drops per looted kill" },
  { "flightBook", "Flight costs and times" },
  { "rareBook", "Rares seen and killed" },
  { "fishBook", "Fishing by zone" },
  { "respawn", "Node respawn samples" },
}
DD.CHAR_PARTS = {
  { "days", "Gold in and out per day" },
  { "levels", "Leveling: time, XP sources and gold per level" },
  { "quests", "Quests done" },
  { "repDays", "Reputation per day and source" },
  { "playDays", "Play time per day" },
  { "lockouts", "Lockouts" },
}

local SKIP_KEYS = { buyer = true, sender = true, from = true, to = true }

local function clean(v)
  if type(v) == "string" then
    -- Item links: keep the id and the name.
    v = v:gsub("|c%x%x%x%x%x%x%x%x|Hitem:(%d+)[^|]*|h%[(.-)%]|h|r", "%2#%1")
    v = v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " ")
    if v:find("^Player%-") then return "(player)" end
    return v
  end
  if type(v) == "number" then
    if v ~= math.floor(v) then return string.format("%.3f", v):gsub("0+$", ""):gsub("%.$", "") end
    return tostring(v)
  end
  return tostring(v)
end

local function keyText(k)
  if type(k) == "number" then
    local name = ns.db.itemNamesById and ns.db.itemNamesById[k]
    return "[" .. k .. "]" .. (type(name) == "string" and (" " .. name) or "")
  end
  return tostring(k)
end

-- Compact text: "key: value" lines, nested parts indented. Small tables of
-- plain values stay on one line.
local function write(out, t, indent, depth, budget)
  if depth > 8 then out[#out + 1] = indent .. "..." return end
  local keys = {}
  for k in pairs(t) do if not SKIP_KEYS[k] then keys[#keys + 1] = k end end
  table.sort(keys, function(a, b)
    if type(a) == type(b) then return a < b end
    return type(a) == "number"
  end)
  for _, k in ipairs(keys) do
    if #out > budget then out[#out + 1] = indent .. "... (cut)" return end
    local v = t[k]
    if type(v) == "table" then
      local flat, parts, n = true, {}, 0
      for kk, vv in pairs(v) do
        n = n + 1
        if type(vv) == "table" or n > 12 then flat = false break end
        if not SKIP_KEYS[kk] then parts[#parts + 1] = (type(kk) == "number" and #parts + 1 == kk) and clean(vv) or (keyText(kk) .. "=" .. clean(vv)) end
      end
      if flat then
        table.sort(parts)
        out[#out + 1] = indent .. keyText(k) .. ": {" .. table.concat(parts, ", ") .. "}"
      else
        out[#out + 1] = indent .. keyText(k) .. ":"
        write(out, v, indent .. "  ", depth + 1, budget)
      end
    elseif type(v) ~= "function" then
      out[#out + 1] = indent .. keyText(k) .. ": " .. clean(v)
    end
  end
end

local function count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

-- The parts there are, with how many records each holds.
function DD.Parts()
  local out = {}
  for _, p in ipairs(DD.DB_PARTS) do
    local t = ns.db[p[1]]
    if type(t) == "table" and next(t) then out[#out + 1] = { id = p[1], text = p[2], n = count(t), char = false } end
  end
  for _, p in ipairs(DD.CHAR_PARTS) do
    local n = 0
    for _, c in pairs(ns.db.chars or {}) do if type(c[p[1]]) == "table" then n = n + count(c[p[1]]) end end
    if n > 0 then out[#out + 1] = { id = p[1], text = p[2], n = n, char = true } end
  end
  return out
end

-- The dump of one part, or of all parts (only = nil). Long parts are cut at
-- about budget lines each.
function DD.Build(only, budget)
  budget = budget or 4000
  local out = {}
  out[#out + 1] = "Ledger of Azeroth " .. tostring(ns.VERSION) .. " data dump, " .. date("%Y-%m-%d %H:%M") ..
    ", client " .. tostring(select(2, GetBuildInfo())) .. ", interface " .. tostring(ns.interface)
  for _, p in ipairs(DD.Parts()) do
    if not only or only == p.id then
      out[#out + 1] = ""
      out[#out + 1] = "== " .. p.id .. " (" .. p.n .. "): " .. p.text
      local part = {}
      if p.char then
        for key, c in pairs(ns.db.chars or {}) do
          if type(c[p.id]) == "table" and next(c[p.id]) then
            part[#part + 1] = "-- " .. tostring(key) .. " (level " .. tostring(c.level) .. " " .. tostring(c.class) .. ")"
            write(part, c[p.id], "  ", 0, budget)
          end
        end
      else
        write(part, ns.db[p.id], "", 0, budget)
      end
      for _, l in ipairs(part) do out[#out + 1] = l end
    end
  end
  return table.concat(out, "\n")
end

function DD.Show(only)
  if only == "" then only = nil end
  if only == "list" then
    local lines = { "Parts you can dump one at a time with /loa datadump <part>:" }
    for _, p in ipairs(DD.Parts()) do lines[#lines + 1] = string.format("  %-14s %6d  %s", p.id, p.n, p.text) end
    ns.Debug.ShowText("Ledger data dump", "/loa datadump <part> shows one part.", table.concat(lines, "\n"))
    return
  end
  local text = DD.Build(only)
  ns.Debug.ShowText("Ledger data dump" .. (only and (": " .. only) or ""),
    "Press Ctrl+C to copy it, then paste it to the developer. " .. math.floor(#text / 1024) .. " KB. /loa datadump list shows the parts.", text)
end
