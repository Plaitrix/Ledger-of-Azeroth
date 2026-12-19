-- Data doctor (/loa doctor [fix]): looks through the saved data for broken
-- entries (numbers that are not numbers, amounts below zero, records that
-- point at nothing, doubles) and, with "fix", repairs or removes them.
--
-- New data parts add their own check:
--   ns.Doctor.Add(id, name, fn)
--     fn(fix) returns a list of problem lines; with fix = true it also
--     repairs them (and the lines say what it did).
local _, ns = ...
local time, date = ns.Time, ns.Date
local Doc = {}
ns.Doctor = Doc

Doc.CHECKS = {}
function Doc.Add(id, name, fn) Doc.CHECKS[#Doc.CHECKS + 1] = { id = id, name = name, fn = fn } end

local function num(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end
local function bad(v) return v ~= nil and not num(v) end

-- Removes entries of a list (array) for which test(entry) returns a reason.
local function sweep(list, test, fix, label, out)
  if type(list) ~= "table" then return end
  for i = #list, 1, -1 do
    local e = list[i]
    local why = type(e) ~= "table" and "not a record" or test(e)
    if why then
      out[#out + 1] = label .. " #" .. i .. ": " .. why .. (fix and " (removed)" or "")
      if fix then table.remove(list, i) end
    end
  end
end

---------------------------------------------------------------------------
-- Checks for what Ledger saves today
---------------------------------------------------------------------------
Doc.Add("sales", "Sales", function(fix)
  local out = {}
  sweep(ns.db.sales, function(s)
    if bad(s.gross) or bad(s.net) or bad(s.qty) or bad(s.t) then return "a number is broken" end
    if (s.qty or 1) <= 0 then return "quantity " .. tostring(s.qty) end
    if (s.gross or 0) < 0 or (s.net or 0) < 0 then return "amount below zero" end
  end, fix, "sale", out)
  return out
end)

Doc.Add("auctions", "Auction history", function(fix)
  local out = {}
  local list = ns.db.auctions
  if type(list) ~= "table" then return out end
  -- The same auction twice (same game id): keep the one that knows more.
  local seen = {}
  for i = #list, 1, -1 do
    local a = list[i]
    local key = type(a) == "table" and a.aid
    if key then
      local j = seen[key]
      if j then
        local other = list[j]
        local keepThis = (a.net or 0) > (other.net or 0)
        out[#out + 1] = "auction " .. tostring(a.name) .. ": saved twice" .. (fix and " (one removed)" or "")
        if fix then
          if keepThis then list[j] = a end
          table.remove(list, i)
          for k, v in pairs(seen) do if v > i then seen[k] = v - 1 end end
        end
      else
        seen[key] = i
      end
    end
  end
  -- Sold, but its gold never came, while a twin sale of the same item at
  -- the same price was taken from the mail later. Before 1.5.0 two equal
  -- sale mails taken together counted as one: the second sale comes back.
  local sales = ns.db.sales or {}
  for _, a in ipairs(list) do
    if type(a) == "table" and (a.pend or 0) > 0 and a.status == "sold" and a.soldAt and not a.pendGuess then
      local twin
      for _, sl in ipairs(sales) do
        if sl.kind == "auction" and sl.char == a.char and sl.name == a.name and (sl.qty or 1) == a.pend
          and sl.gross == (a.unit or 0) * a.pend and (sl.t or 0) > a.soldAt + 60 then twin = sl break end
      end
      if twin then
        out[#out + 1] = "auction " .. tostring(a.name) .. ": sold, but its sale mail was counted as a repeat of another" .. (fix and " (sale added back)" or "")
        if fix and ns.Sales and ns.Sales.Add then
          ns.Sales.Add({ t = twin.t, kind = "auction", char = a.char, name = a.name, link = twin.link, qty = a.pend,
            gross = twin.gross, net = twin.net, cut = twin.cut, soldAt = a.soldAt, repaired = true })
        end
      end
    end
  end
  sweep(list, function(a)
    if bad(a.qty) or bad(a.unit) or bad(a.t) then return "a number is broken" end
    if (a.qty or 1) <= 0 then return "quantity " .. tostring(a.qty) end
  end, fix, "auction", out)
  return out
end)

Doc.Add("days", "Gold in and out per day", function(fix)
  local out = {}
  for key, c in pairs(ns.db.chars or {}) do
    for day, d in pairs(c.days or {}) do
      if type(day) ~= "string" or not day:match("^%d%d%d%d%-%d%d%-%d%d$") then
        out[#out + 1] = ns.CharLabel(key) .. ": day key " .. tostring(day) .. " is not a date" .. (fix and " (removed)" or "")
        if fix then c.days[day] = nil end
      elseif type(d) == "table" then
        for _, side in ipairs({ "inc", "exp" }) do
          for cat, v in pairs(d[side] or {}) do
            if not num(v) or v < 0 then
              out[#out + 1] = ns.CharLabel(key) .. " " .. day .. ": " .. side .. "." .. tostring(cat) .. " = " .. tostring(v) .. (fix and " (removed)" or "")
              if fix then d[side][cat] = nil end
            end
          end
        end
        if day > ns.DayKey() then out[#out + 1] = ns.CharLabel(key) .. ": " .. day .. " lies in the future (computer clock?)" end
      end
    end
  end
  return out
end)

Doc.Add("runs", "Dungeon runs", function(fix)
  local out = {}
  sweep(ns.db.runs, function(r)
    if not num(r.duration) or r.duration <= 0 then return "no length" end
    if bad(r.coin) or bad(r.value) then return "a number is broken" end
  end, fix, "run", out)
  return out
end)

Doc.Add("sessions", "Play sessions", function(fix)
  local out = {}
  sweep(ns.db.sessions, function(s)
    if not num(s.duration) or s.duration <= 0 then return "no length" end
    if bad(s.gph) or bad(s.coin) or bad(s.value) then return "a number is broken" end
  end, fix, "session", out)
  sweep(ns.db.farmSessions, function(s)
    if not num(s.duration) or s.duration <= 0 then return "no length" end
  end, fix, "farm session", out)
  return out
end)

Doc.Add("nodes", "Nodes on the map", function(fix)
  local out = {}
  for map, list in pairs(ns.db.nodes or {}) do
    sweep(list, function(n)
      if not (num(n.x) and num(n.y)) or n.x < 0 or n.x > 1 or n.y < 0 or n.y > 1 then return "position outside the map" end
    end, fix, "node on map " .. tostring(map), out)
  end
  return out
end)

Doc.Add("crafting", "Recipes", function(fix)
  local out = {}
  local missing = 0
  for id, r in pairs(ns.db.crafting or {}) do
    if type(r) ~= "table" or not r.output or type(r.reagents) ~= "table" then
      out[#out + 1] = "recipe " .. tostring(id) .. ": no output or reagents" .. (fix and " (removed)" or "")
      if fix then ns.db.crafting[id] = nil end
    elseif r.profession == nil or r.profession == "" then
      missing = missing + 1
    end
  end
  if missing > 0 then
    local fixed = fix and ns.Crafting and ns.Crafting.RepairProfessions and ns.Crafting.RepairProfessions() or 0
    out[#out + 1] = missing .. " recipes have no profession name" ..
      (fix and (" (" .. fixed .. " named now; open the profession window for the rest)") or "")
  end
  return out
end)

Doc.Add("goals", "Gold goals", function(fix)
  local out = {}
  sweep(ns.db.goals, function(g)
    if not num(g.target) or g.target <= 0 then return "no target" end
  end, fix, "goal", out)
  return out
end)

Doc.Add("characters", "Characters", function(fix)
  local out = {}
  for key, c in pairs(ns.db.chars or {}) do
    if type(c) ~= "table" then
      out[#out + 1] = "character " .. tostring(key) .. " is not a record" .. (fix and " (removed)" or "")
      if fix then ns.db.chars[key] = nil end
    elseif c.legacy then
      out[#out + 1] = ns.CharLabel(key) .. ": old shared data from before 0.7 (move or delete it in Options > Data)"
    elseif not next(c.days or {}) and not c.gold and key ~= ns.charKey then
      out[#out + 1] = ns.CharLabel(key) .. ": nothing saved for this character"
    end
  end
  return out
end)

-- Settings that have the wrong kind of value (a word where a number belongs)
-- go back to their default.
Doc.Add("settings", "Settings", function(fix)
  local out = {}
  local defaults = ns.FreshDB and ns.FreshDB().settings or {}
  local s = ns.db.settings
  for k, v in pairs(defaults) do
    if s[k] ~= nil and type(s[k]) ~= type(v) then
      out[#out + 1] = "setting " .. k .. " is a " .. type(s[k]) .. ", should be a " .. type(v) .. (fix and " (back to default)" or "")
      if fix then s[k] = type(v) == "table" and {} or v end
    end
  end
  return out
end)

---------------------------------------------------------------------------
-- Running
---------------------------------------------------------------------------
function Doc.Run(fix)
  if not ns.db then return "Ledger is not loaded yet.", 0 end
  if ns.Sandbox and ns.Sandbox.active then return "The data doctor looks at your real data: leave " .. ns.Sandbox.active.label .. " first.", 0 end
  local lines, total = {}, 0
  for _, ch in ipairs(Doc.CHECKS) do
    local ok, res = pcall(ch.fn, fix)
    if not ok then
      lines[#lines + 1] = "ERROR in " .. ch.name .. ": " .. tostring(res)
    elseif #res > 0 then
      total = total + #res
      lines[#lines + 1] = ch.name .. ": " .. #res
      for i = 1, math.min(#res, 40) do lines[#lines + 1] = "  " .. res[i] end
      if #res > 40 then lines[#lines + 1] = "  ... and " .. (#res - 40) .. " more" end
    end
  end
  table.insert(lines, 1, "Ledger of Azeroth " .. tostring(ns.VERSION) .. " data doctor" .. (fix and " (repair)" or "") .. ": " ..
    #Doc.CHECKS .. " checks, " .. total .. " findings." .. ((not fix and total > 0) and " Type /loa doctor fix to repair them." or ""))
  if total == 0 then lines[#lines + 1] = "Everything looks healthy." end
  if fix and total > 0 and ns.Sandbox then ns.Sandbox.RefreshAll() end
  return table.concat(lines, "\n"), total
end

function Doc.Show(fix)
  local text = Doc.Run(fix)
  ns.Debug.ShowText("Ledger data doctor", "Press Ctrl+C to copy it, then paste it to the developer.", text)
end
