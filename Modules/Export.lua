-- CSV export: turns the saved records into comma-separated text you can
-- copy out of the game and paste into a spreadsheet. Money is in gold with
-- decimals (1.2345 = 1g 23s 45c), dates are YYYY-MM-DD HH:MM.
local _, ns = ...
local time, date = ns.Time, ns.Date
local E = {}
ns.Export = E

local function gold(copper) return string.format("%.4f", (copper or 0) / 10000) end
local function stamp(t) return t and date("%Y-%m-%d %H:%M", t) or "" end
local function minutes(sec) return string.format("%.1f", (sec or 0) / 60) end

local function cell(v)
  if v == nil then return "" end
  v = tostring(v)
  if v:find("[,\"\n]") then v = '"' .. v:gsub('"', '""') .. '"' end
  return v
end

local function csv(header, rows)
  local out = { table.concat(header, ",") }
  for _, r in ipairs(rows) do
    local cells = {}
    for i = 1, #header do cells[i] = cell(r[i]) end
    out[#out + 1] = table.concat(cells, ",")
  end
  return table.concat(out, "\n"), #rows
end

-- Item name without color codes or link markup.
local function plain(link, name)
  if type(name) == "string" and name ~= "" then return name end
  if type(link) == "string" then return link:match("%[(.-)%]") or link end
  return ""
end

local function label(key) return key and ns.CharLabel(key) or "" end

local BUILD = {}

-- One line per character, day and category.
BUILD.ledger = function()
  local rows = {}
  for key, c in pairs(ns.db.chars) do
    for day, b in pairs(c.days or {}) do
      local cats = {}
      for cat in pairs(b.inc or {}) do cats[cat] = true end
      for cat in pairs(b.exp or {}) do cats[cat] = true end
      for cat in pairs(cats) do
        local inc, exp = (b.inc and b.inc[cat]) or 0, (b.exp and b.exp[cat]) or 0
        rows[#rows + 1] = { day, label(key), (ns.Ledger.CATEGORY_NAMES and ns.Ledger.CATEGORY_NAMES[cat]) or cat, gold(inc), gold(exp), gold(inc - exp) }
      end
    end
  end
  table.sort(rows, function(a, b)
    if a[1] ~= b[1] then return a[1] > b[1] end
    if a[2] ~= b[2] then return a[2] < b[2] end
    return a[3] < b[3]
  end)
  return csv({ "Date", "Character", "Category", "Income (g)", "Spent (g)", "Net (g)" }, rows)
end

BUILD.sales = function()
  local rows = {}
  for _, s in ipairs(ns.db.sales) do
    rows[#rows + 1] = { stamp(s.t), label(s.char), s.kind == "auction" and "Auction house" or "Vendor", plain(s.link, s.name),
      s.qty or 1, gold(s.gross), gold(s.cut), gold(s.net), s.buyer }
  end
  return csv({ "Date", "Character", "Where", "Item", "Quantity", "Price (g)", "AH cut (g)", "Received (g)", "Buyer" }, rows)
end

BUILD.sessions = function()
  local rows = {}
  for _, s in ipairs(ns.db.sessions) do
    rows[#rows + 1] = { stamp(s.t), label(s.char), s.zone, minutes(s.duration), gold(s.coin), gold(s.value), gold(s.gph), gold(s.net), s.xp or 0 }
  end
  return csv({ "Start", "Character", "Main zone", "Minutes", "Looted gold (g)", "Item value (g)", "Gold per hour (g)", "Net gold change (g)", "XP" }, rows)
end

BUILD.farms = function()
  local rows = {}
  for _, s in ipairs(ns.db.farmSessions or {}) do
    rows[#rows + 1] = { stamp(s.t), label(s.char), s.zone, minutes(s.duration), gold(s.coin), gold(s.value), gold(s.gph) }
  end
  return csv({ "Start", "Character", "Main zone", "Minutes", "Looted gold (g)", "Item value (g)", "Gold per hour (g)" }, rows)
end

BUILD.zones = function()
  local rows = {}
  for zone, f in pairs(ns.db.farms) do
    rows[#rows + 1] = { zone, minutes(f.time), f.visits or 0, gold(f.coin), gold(f.value), gold(ns.PerHour((f.coin or 0) + (f.value or 0), f.time or 0)) }
  end
  table.sort(rows, function(a, b) return tonumber(a[6]) > tonumber(b[6]) end)
  return csv({ "Zone", "Minutes farmed", "Visits", "Looted gold (g)", "Item value (g)", "Gold per hour (g)" }, rows)
end

BUILD.runs = function()
  local rows = {}
  for _, r in ipairs(ns.db.runs) do
    rows[#rows + 1] = { stamp(r.startTime), label(r.char), r.type, r.instance, r.difficulty, minutes(r.duration),
      gold(r.coin), gold(r.value), r.xp or 0, r.bosses and #r.bosses or 0 }
  end
  return csv({ "Start", "Character", "Type", "Instance", "Difficulty", "Minutes", "Looted gold (g)", "Item value (g)", "XP", "Bosses" }, rows)
end

BUILD.flips = function()
  local rows = {}
  for _, d in ipairs(ns.Flips.Done()) do
    rows[#rows + 1] = { stamp(d.t), label(d.char), plain(d.link, d.name), d.qty, gold(d.cost), gold(d.sold), gold(d.profit),
      d.days and string.format("%.1f", d.days) or "" }
  end
  return csv({ "Sold", "Character", "Item", "Quantity", "Bought for (g)", "Sold for after cut (g)", "Profit (g)", "Days held" }, rows)
end

BUILD.wealth = function()
  local rows = {}
  for _, d in ipairs(ns.Wealth.History(90)) do
    if d.known then rows[#rows + 1] = { d.key, gold(d.gold), gold(d.worth - d.gold), gold(d.worth) } end
  end
  return csv({ "Date", "Gold (g)", "Item value (g)", "Net worth (g)" }, rows)
end

-- value, label: used by the options dropdown and /loa export.
-- Auctions you posted, newest first, and how they ended.
BUILD.auctions = function()
  local rows = {}
  if ns.Auctions then
    for _, r in ipairs(ns.Auctions.List()) do
      local status = r.status
      if status ~= "sold" and status ~= "active" and (r.sold or 0) > 0 then status = "partly sold, then " .. status end
      rows[#rows + 1] = {
        stamp(r.t), label(r.char), plain(r.link, r.name), r.qty, gold(r.unit), r.hours, gold(r.deposit), status,
        r.sold or 0, gold(r.net), gold(r.pendNet or 0), stamp(r.ended), r.soldAt and minutes(r.soldAt - r.t) or "",
      }
    end
  end
  return csv({ "Posted", "Character", "Item", "Quantity", "Price each (g)", "Hours", "Deposit (g)", "Result",
    "Sold", "Earned after cut (g)", "Waiting in the mail (g)", "Ended", "Minutes to sell" }, rows)
end

E.KINDS = {
  { "ledger", "Gold ledger (per day and source)" },
  { "sales", "Sales" },
  { "auctions", "Your auctions (posting history)" },
  { "flips", "Flips" },
  { "sessions", "Sessions" },
  { "farms", "Farm sessions" },
  { "zones", "Farm zones" },
  { "runs", "Dungeon and PvP runs" },
  { "wealth", "Net worth, last 90 days" },
}

function E.Label(kind)
  for _, k in ipairs(E.KINDS) do if k[1] == kind then return k[2] end end
end

-- Returns the CSV text and the number of data rows, or nil for an unknown kind.
function E.Build(kind)
  local fn = BUILD[kind]
  if not fn then return nil end
  return fn()
end

function E.Show(kind)
  local text, n = E.Build(kind)
  if not text then
    local names = {}
    for _, k in ipairs(E.KINDS) do names[#names + 1] = k[1] end
    ns.Print("Export one of:", table.concat(names, ", "))
    return false
  end
  ns.Debug.ShowText("Export: " .. E.Label(kind) .. " (" .. n .. " rows)",
    "Press Ctrl+C to copy (the text is already selected), then paste it into a spreadsheet or a .csv file.", text)
  return true
end
