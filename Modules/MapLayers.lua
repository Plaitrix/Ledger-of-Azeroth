-- Map layers: everything Ledger can put on a map, as layers anyone in the
-- addon can add. The Ledger map (UI/MapCanvas.lua, the Map tab) draws
-- whatever the switched-on layers give for the map it shows, so a new
-- feature gets map support by adding one layer here or in its own file.
--
--   ns.MapLayers.Add({
--     id = "rares", name = "Rares", icon = "skull",      -- icon: a C.ICONS name
--     tip = "one line for the layer list", on = true,      -- on by default?
--     pins = function(map, ctx) return { pin, ... } end,
--     paths = function(map, ctx) return { path, ... } end,
--     maps = function() return { [mapID] = how many } end, -- for the zone list
--   })
--   pin  = { x, y (0-1), icon = line icon name | tex = game texture,
--            color = {r,g,b}, size, title, lines = { text, ... } | tip = fn(tooltip),
--            label = short text on the pin, onClick = fn(button), arrow = true
--            (left-click points Ledger's arrow at it), key = anything }
--   path = { pts = { x1, y1, x2, y2, ... }, color = {r,g,b}, width, alpha,
--            loop, arrows, dots = true (a dot at every point), title, lines }
--   ctx  = { day = trail day, char = character key or nil, canvas = the map }
--
-- Saved paths (patrol routes of rares and NPCs, paths you drew or walked):
--   db.mapPaths[mapID] = { { name, kind = "patrol"|"path", pts = {x,y,...},
--                            npc = id, note, t, src = "draw"|"walk"|"guide" } }
local _, ns = ...
local time = ns.Time
local ML = {}
ns.MapLayers = ML

ML.LAYERS, ML.BY_ID = {}, {}
local function S() return ns.db.settings end

function ML.Add(def)
  if type(def) ~= "table" or type(def.id) ~= "string" then return end
  if ML.BY_ID[def.id] then
    for i, l in ipairs(ML.LAYERS) do if l.id == def.id then ML.LAYERS[i] = def end end
  else
    ML.LAYERS[#ML.LAYERS + 1] = def
  end
  ML.BY_ID[def.id] = def
  return def
end
function ML.List() return ML.LAYERS end

function ML.On(id)
  local v = S().mapLayers and S().mapLayers[id]
  if v == nil then
    local def = ML.BY_ID[id]
    return def and def.on ~= false or false
  end
  return v and true or false
end
function ML.Set(id, on)
  S().mapLayers = S().mapLayers or {}
  S().mapLayers[id] = on and true or false
  ns:Fire("MAP_LAYERS")
end

-- Everything the switched-on layers give for a map: pins, paths and how
-- many things each layer gave ({ [layer id] = n }: its pins, or its lines
-- when it has no pins). A layer that errors is
-- skipped and the error is logged once a minute.
ML.MAX_PINS = 1600      -- on one map, all layers together
ML.MAX_LAYER_PINS = 800 -- from one layer, so a zone full of nodes leaves room for the rest
function ML.Collect(map, ctx, only)
  local pins, paths, counts = {}, {}, {}
  if not map then return pins, paths, counts end
  ctx = ctx or {}
  for _, def in ipairs(ML.LAYERS) do
    if (only and only[def.id]) or (not only and ML.On(def.id)) then
      local n, np = 0, 0
      if def.paths then
        local ok, list = pcall(def.paths, map, ctx)
        if ok then
          for _, p in ipairs(list or {}) do
            if type(p.pts) == "table" and #p.pts >= 4 then p.layer = def.id paths[#paths + 1] = p n = n + 1 end
          end
        else ns.LogError(list, "map layer " .. def.id) end
      end
      if def.pins then
        local ok, list = pcall(def.pins, map, ctx)
        if ok then
          for _, p in ipairs(list or {}) do
            if #pins >= ML.MAX_PINS or np >= ML.MAX_LAYER_PINS then break end
            if type(p.x) == "number" and type(p.y) == "number" and p.x >= 0 and p.x <= 1 and p.y >= 0 and p.y <= 1 then
              p.layer = def.id
              pins[#pins + 1] = p
              np = np + 1
            end
          end
        else ns.LogError(list, "map layer " .. def.id) end
      end
      -- Things, not shapes: a patrol is one thing with a line and a pin.
      counts[def.id] = np > 0 and np or n
    end
  end
  return pins, paths, counts
end

-- Maps that have something on any layer: { { map, name, n }, ... }, most first.
function ML.Maps()
  local total = {}
  for _, def in ipairs(ML.LAYERS) do
    if def.maps then
      local ok, t = pcall(def.maps)
      if ok and type(t) == "table" then
        for map, n in pairs(t) do if type(map) == "number" then total[map] = (total[map] or 0) + (tonumber(n) or 1) end end
      end
    end
  end
  local out = {}
  for map, n in pairs(total) do out[#out + 1] = { map = map, n = n, name = ns.Game.MapName(map) or ("Map " .. map) } end
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  return out
end

---------------------------------------------------------------------------
-- Saved paths
---------------------------------------------------------------------------
ML.PATH_KINDS = { { "patrol", "Patrol (a rare or NPC walks it)" }, { "path", "Path (a way to walk)" } }
local function pathList(map, make)
  local db = ns.db
  if not db.mapPaths then if not make then return {} end db.mapPaths = {} end
  if not db.mapPaths[map] then if not make then return {} end db.mapPaths[map] = {} end
  return db.mapPaths[map]
end
function ML.Paths(map) return pathList(map) end

-- pts = { x1, y1, x2, y2, ... } from 0 to 1. Returns the path, or nil and why.
function ML.AddPath(map, name, pts, kind, extra)
  if type(map) ~= "number" or type(pts) ~= "table" or #pts < 4 then return nil, "A path needs at least two points." end
  local clean = {}
  for i = 1, #pts - 1, 2 do
    local x, y = tonumber(pts[i]), tonumber(pts[i + 1])
    if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
      clean[#clean + 1] = math.floor(x * 10000 + 0.5) / 10000
      clean[#clean + 1] = math.floor(y * 10000 + 0.5) / 10000
    end
  end
  if #clean < 4 then return nil, "A path needs at least two points." end
  name = tostring(name or ""):gsub("[|%c]", ""):sub(1, 40)
  if name == "" then name = "Path " .. (#pathList(map) + 1) end
  local p = { name = name, kind = (kind == "patrol") and "patrol" or "path", pts = clean, t = time() }
  for k, v in pairs(extra or {}) do if p[k] == nil then p[k] = v end end
  local list = pathList(map, true)
  list[#list + 1] = p
  ns:Fire("MAP_LAYERS")
  return p
end
function ML.RemovePath(map, path)
  local list = pathList(map)
  for i, p in ipairs(list) do
    if p == path then
      if ns.Undo then ns.Undo.Keep("Deleted a path", { list }, { "MAP_LAYERS" }) end
      table.remove(list, i)
      ns:Fire("MAP_LAYERS")
      return true
    end
  end
  return false
end

-- A saved path in the shape of a farming route, for Ledger's arrow.
function ML.AsRoute(map, p)
  return { name = p.name, map = map, pts = p.pts, loop = false }
end

-- Walking a path yourself (follow the patrol, then stop): your position is
-- read every second and the walk is saved with fewer points.
local rec
function ML.Recording() return rec end
function ML.RecordTick()
  if not rec then return false end
  local map, x, y = ns.Game.Position()
  if not (map and x and y) or map ~= rec.map then return false end
  local n = #rec.pts
  if n >= 2 and math.abs(rec.pts[n - 1] - x) < 0.0015 and math.abs(rec.pts[n] - y) < 0.0015 then return false end
  if n >= 6000 then return false end
  rec.pts[n + 1], rec.pts[n + 2] = x, y
  return true
end
function ML.RecordStart(name, kind)
  local map, x, y = ns.Game.Position()
  if not (map and x and y) then return nil, "No map position here." end
  rec = { map = map, name = name, kind = kind, pts = { x, y } }
  if not ML.ticker then ML.ticker = ns.Ticker(1, ML.RecordTick, nil, "path recorder") end
  return rec
end
function ML.RecordStop(cancel)
  local r = rec
  rec = nil
  if not r then return nil, "No path is being recorded." end
  if cancel then return nil, "Recording dropped." end
  local pairsList = {}
  for i = 1, #r.pts - 1, 2 do pairsList[#pairsList + 1] = { r.pts[i], r.pts[i + 1] } end
  local slim = ns.Archive and ns.Archive.Simplify(pairsList, 0.0025) or pairsList
  local pts = {}
  for _, p in ipairs(slim) do pts[#pts + 1] = p[1] pts[#pts + 1] = p[2] end
  return ML.AddPath(r.map, r.name, pts, r.kind, { src = "walk" })
end

-- /loa path start [patrol] <name> | stop | cancel | list
function ML.Command(arg)
  arg = arg or ""
  local low = arg:lower()
  if low == "stop" or low == "done" or low == "save" then
    local p, why = ML.RecordStop()
    ns.Print(p and ("Path saved: " .. p.name .. " (" .. (#p.pts / 2) .. " points). It shows on the Ledger map.") or why)
  elseif low == "cancel" then
    ns.Print(select(2, ML.RecordStop(true)))
  elseif low:match("^start") then
    local rest = arg:sub(6):gsub("^%s+", "")
    local kind = "path"
    if rest:lower():match("^patrol") then kind, rest = "patrol", rest:sub(7):gsub("^%s+", "") end
    local r, why = ML.RecordStart(rest, kind)
    ns.Print(r and ("Recording a " .. (kind == "patrol" and "patrol" or "path") .. ". Walk it, then type /loa path stop.") or why)
  elseif low == "list" or low == "" then
    local map = ns.Game.MapID()
    local list = map and ML.Paths(map) or {}
    if rec then ns.Print("Recording now: " .. (#rec.pts / 2) .. " points so far. /loa path stop saves it.") end
    if #list == 0 then ns.Print("No saved paths on this map. /loa path start [patrol] <name> records one as you walk; the Ledger map can draw one.") return end
    for _, p in ipairs(list) do ns.Print(p.name .. "  (" .. p.kind .. ", " .. (#p.pts / 2) .. " points)") end
  else
    ns.Print("Usage: /loa path start [patrol] <name> | stop | cancel | list")
  end
end

---------------------------------------------------------------------------
-- The layers Ledger ships with
---------------------------------------------------------------------------
local function ago(t)
  local s = time() - (t or 0)
  if s < 3600 then return math.max(1, math.floor(s / 60)) .. " min ago" end
  if s < 86400 then return math.floor(s / 3600) .. " h ago" end
  return math.floor(s / 86400) .. " d ago"
end
local function countBy(t, mapOf)
  local out = {}
  for _, e in pairs(t or {}) do
    local m = mapOf(e)
    if m then out[m] = (out[m] or 0) + 1 end
  end
  return out
end

-- Farming routes.
ML.Add({ id = "routes", name = "Routes", icon = "map", on = true, tip = "Your farming routes and a running guide's route.",
  paths = function(map)
    local out = {}
    for _, r in ipairs(ns.Routes and ns.Routes.List(map) or {}) do
      if r.show ~= false then
        local cr, cg, cb = ns.Routes.Color(r)
        local yards = ns.Routes.Yards(r)
        out[#out + 1] = { pts = r.pts, color = { cr, cg, cb }, width = 3, loop = r.loop, arrows = true, title = r.name, key = r,
          lines = { ns.Routes.Points(r) .. " stops" .. (yards and (", " .. math.floor(yards + 0.5) .. " yards") or "") .. (r.loop and ", a loop" or ", one way") } }
      end
    end
    return out
  end,
  maps = function() return countBy(ns.Routes and ns.Routes.All() or {}, function(r) return r.map end) end })

-- Saved paths: patrols and ways to walk.
ML.Add({ id = "paths", name = "Paths and patrols", icon = "boot", on = true, tip = "Patrol routes of rares and NPCs, and paths you drew or walked.",
  paths = function(map)
    local out = {}
    for _, p in ipairs(ML.Paths(map)) do
      local patrol = p.kind == "patrol"
      out[#out + 1] = { pts = p.pts, color = patrol and { 0.86, 0.36, 0.3 } or { 0.45, 0.72, 0.95 }, width = 2, alpha = 0.9, arrows = patrol, title = p.name, key = p,
        lines = { patrol and "Patrol route" or "Path", p.note } }
    end
    return out
  end,
  pins = function(map)
    local out = {}
    for _, p in ipairs(ML.Paths(map)) do
      out[#out + 1] = { x = p.pts[1], y = p.pts[2], icon = p.kind == "patrol" and "skull" or "boot", size = 14, title = p.name,
        color = p.kind == "patrol" and { 0.86, 0.36, 0.3 } or { 0.45, 0.72, 0.95 }, lines = { p.kind == "patrol" and "Start of a patrol route" or "Start of a path", p.note }, arrow = true, key = p }
    end
    return out
  end,
  maps = function()
    local out = {}
    for map, list in pairs(ns.db.mapPaths or {}) do if #list > 0 then out[map] = #list end end
    return out
  end })

-- Where you walked.
ML.Add({ id = "trail", name = "Where you walked", icon = "boot", on = true, tip = "Your walk on the chosen day, from the trail Ledger keeps.",
  paths = function(map, ctx)
    local Ar = ns.Archive
    if not Ar then return {} end
    local day = ctx.day or ns.DayKey()
    local A = ns.Theme and ns.Theme.C("accent") or { 1, 0.8, 0.3 }
    local out = {}
    for _, s in ipairs(Ar.Stretches(day, map, ctx.char)) do
      if #s >= 2 then
        local pts = {}
        for _, p in ipairs(s) do pts[#pts + 1] = p[1] pts[#pts + 1] = p[2] end
        out[#out + 1] = { pts = pts, color = { A[1], A[2], A[3] }, width = 1.5, alpha = 0.75, title = "Your walk", lines = { day } }
      end
    end
    return out
  end,
  maps = function()
    local out = {}
    for _, maps in pairs(ns.char and ns.char.trail or {}) do
      for map, pts in pairs(maps) do out[map] = math.max(out[map] or 0, 1 + math.floor(#pts / 200)) end
    end
    return out
  end })

-- Gathering nodes (your own and the known spawn points), with the node filter.
ML.Add({ id = "nodes", name = "Nodes", icon = "pick", on = true, tip = "Ore, herbs, fishing pools and chests: yours and the known spawn points. Uses your node filter.",
  pins = function(map)
    local out = {}
    local P, WB = ns.Pins, ns.WorldBook
    for _, n in ipairs(ns.Gathering and ns.Gathering.NodesForMap(map) or {}) do
      if not P or P.Shown(n) then
        out[#out + 1] = { x = n.x, y = n.y, tex = P and P.IconFor and P.IconFor(n) or nil, icon = "pick", size = n.seed and 11 or 14, dim = n.seed, title = n.name, arrow = true,
          tip = function(tt)
            tt:AddLine(n.seed and "Known spawn point" or ("Gathered here " .. (n.count or 0) .. " times"), 0.8, 0.8, 0.8)
            local line = WB and WB.NodeLine and WB.NodeLine(n)
            if line then tt:AddLine(line, 0.6, 0.8, 1, true) end
          end }
      end
    end
    return out
  end,
  maps = function()
    local out = {}
    for map, list in pairs(ns.db.nodes or {}) do if #list > 0 then out[map] = #list end end
    return out
  end })

-- Rares: every place you saw one, and the line through the sightings.
ML.Add({ id = "rares", name = "Rares", icon = "skull", on = true, tip = "Where you saw each rare. Two or more sightings are joined: that is about where it walks.",
  pins = function(map)
    local out = {}
    for npc, r in pairs(ns.db.rareBook or {}) do
      local last
      for _, s in ipairs(r.seen or {}) do if s[2] == map and s[3] and s[4] then last = s end end
      for _, s in ipairs(r.seen or {}) do
        if s[2] == map and s[3] and s[4] then
          out[#out + 1] = { x = s[3], y = s[4], icon = "skull", size = s == last and 16 or 10, dim = s ~= last, color = { 0.86, 0.36, 0.3 }, title = r.name or ("Rare " .. npc), arrow = true,
            lines = { "Seen " .. ago(s[1]) .. (s == last and " (newest)" or ""), (r.kills or 0) > 0 and ("Killed " .. r.kills .. " times") or nil } }
        end
      end
    end
    return out
  end,
  paths = function(map)
    local out = {}
    for npc, r in pairs(ns.db.rareBook or {}) do
      local pts = {}
      for _, s in ipairs(r.seen or {}) do
        if s[2] == map and s[3] and s[4] then pts[#pts + 1] = s[3] pts[#pts + 1] = s[4] end
      end
      if #pts >= 4 then
        out[#out + 1] = { pts = pts, color = { 0.86, 0.36, 0.3 }, width = 1.5, alpha = 0.45, title = (r.name or ("Rare " .. npc)) .. ": where you saw it",
          lines = { "A rough line through your sightings, oldest to newest." } }
      end
    end
    return out
  end,
  maps = function()
    local out = {}
    for _, r in pairs(ns.db.rareBook or {}) do
      local seen = {}
      for _, s in ipairs(r.seen or {}) do if s[2] and not seen[s[2]] then seen[s[2]] = true out[s[2]] = (out[s[2]] or 0) + 1 end end
    end
    return out
  end })

-- Vendors you opened, with a few of the things they sell.
local vendorCache, vendorN = nil, -1
local function vendors()
  local book = ns.db.vendorBook or {}
  local n = 0
  for _ in pairs(book) do n = n + 1 end
  if vendorCache and n == vendorN then return vendorCache end
  local by = {}
  for item, e in pairs(book) do
    for npc, v in pairs(e.v or {}) do
      if v.map and v.x and v.y then
        local key = v.map .. ":" .. npc
        local rec = by[key]
        if not rec then rec = { npc = npc, name = v.name, map = v.map, x = v.x, y = v.y, items = {} } by[key] = rec end
        rec.items[#rec.items + 1] = item
      end
    end
  end
  vendorCache, vendorN = by, n
  return by
end
ML.Add({ id = "vendors", name = "Vendors", icon = "vendor", on = false, tip = "Vendors you have opened, and what they sell.",
  pins = function(map)
    local out = {}
    for _, v in pairs(vendors()) do
      if v.map == map then
        out[#out + 1] = { x = v.x, y = v.y, icon = "vendor", size = 14, color = { 0.84, 0.66, 0.24 }, title = v.name or "Vendor", arrow = true,
          tip = function(tt)
            tt:AddLine("Sells " .. #v.items .. " items you have seen", 0.8, 0.8, 0.8)
            for i = 1, math.min(#v.items, 8) do
              local name = ns.GetItemInfo and ns.GetItemInfo(v.items[i]) or (ns.db.itemNamesById and ns.db.itemNamesById[v.items[i]])
              local price = ns.WorldBook and ns.WorldBook.VendorPrice and ns.WorldBook.VendorPrice(v.items[i])
              if name then tt:AddDoubleLine(name, price and ns.FormatMoney(price, true) or "", 1, 1, 1, 1, 1, 1) end
            end
            if #v.items > 8 then tt:AddLine("+" .. (#v.items - 8) .. " more", 0.6, 0.6, 0.64) end
          end }
      end
    end
    return out
  end,
  maps = function() return countBy(vendors(), function(v) return v.map end) end })

-- Flight points.
ML.Add({ id = "flights", name = "Flight points", icon = "flight", on = true, tip = "Flight masters on this map. Dim ones are not discovered yet.",
  pins = function(map)
    local out = {}
    for _, n in ipairs(ns.Game.TaxiNodes(map)) do
      out[#out + 1] = { x = n.x, y = n.y, icon = "flight", size = 14, dim = not n.known, color = { 0.55, 0.8, 0.5 }, title = n.name, arrow = true,
        lines = { n.known and "Flight point" or "Flight point, not discovered yet" } }
    end
    return out
  end })

-- Your map notes.
ML.Add({ id = "notes", name = "Map notes", icon = "note", on = true, tip = "Notes you put on the map (/loa note).",
  pins = function(map)
    local out = {}
    for _, n in ipairs(ns.db.mapNotes and ns.db.mapNotes[map] or {}) do
      out[#out + 1] = { x = n[1], y = n[2], icon = "note", size = 15, color = { 0.95, 0.85, 0.45 }, title = n[3], arrow = true, lines = { n[4] and ("Added " .. ago(n[4])) or nil }, key = n }
    end
    return out
  end,
  maps = function()
    local out = {}
    for map, list in pairs(ns.db.mapNotes or {}) do if #list > 0 then out[map] = #list end end
    return out
  end })

-- Where you died.
ML.Add({ id = "deaths", name = "Deaths", icon = "grave", on = false, tip = "Where this character died.",
  pins = function(map, ctx)
    local c = ctx.char and ns.db.chars[ctx.char] or ns.char
    local out = {}
    for _, d in ipairs(c and c.deaths or {}) do
      if d[2] == map and d[3] and d[4] then
        out[#out + 1] = { x = d[3], y = d[4], icon = "grave", size = 13, color = { 0.7, 0.7, 0.75 }, title = "You died here",
          lines = { ago(d[1]) .. (d[6] and (", at level " .. d[6]) or "") } }
      end
    end
    return out
  end,
  maps = function() return countBy(ns.char and ns.char.deaths or {}, function(d) return d[2] end) end })

-- The steps of the guide you run that say where to go, in order.
ML.Add({ id = "guide", name = "Guide steps", icon = "check", on = true, tip = "The \"go to\" steps of the guide you run, numbered and joined in order.",
  pins = function(map)
    local GS = ns.GuideSteps
    local g, run = ns.Guides and ns.Guides.Running()
    if not (GS and g and g.steps) or (g.map and g.map ~= map) then return {} end
    local out = {}
    for i, text in ipairs(g.steps) do
      local p = GS.Parse(text)
      if p.kind == "go" then
        local done = GS.IsDone(run, i)
        local cur = run and run.step == i
        out[#out + 1] = { x = p.x / 100, y = p.y / 100, icon = done and "check" or "star", label = tostring(i), size = cur and 18 or 14, dim = done,
          color = cur and { 1, 0.85, 0.3 } or { 0.6, 0.8, 1 }, title = "Step " .. i, lines = { p.text, done and "Done" or (cur and "This is your next step") or nil }, arrow = true }
      end
    end
    return out
  end,
  paths = function(map)
    local GS = ns.GuideSteps
    local g = ns.Guides and ns.Guides.Running()
    if not (GS and g and g.steps) or (g.map and g.map ~= map) then return {} end
    local pts = {}
    for _, text in ipairs(g.steps) do
      local p = GS.Parse(text)
      if p.kind == "go" then pts[#pts + 1] = p.x / 100 pts[#pts + 1] = p.y / 100 end
    end
    if #pts < 4 then return {} end
    return { { pts = pts, color = { 0.6, 0.8, 1 }, width = 2, alpha = 0.7, arrows = true, title = g.name, lines = { "The guide's steps in order" } } }
  end })

-- What happened where: the archive's timeline (off until you want it).
local TL_ICON = { rare = "skull", death = "grave", level = "up", boss = "swords", quest = "quest", flight = "flight", group = "person", trade = "trade", zone = "door" }
ML.Add({ id = "timeline", name = "Timeline", icon = "clock", on = false, tip = "Levels, bosses, rares, deaths and more from your timeline, where they happened.",
  pins = function(map, ctx)
    local c = ctx.char and ns.db.chars[ctx.char] or ns.char
    local out = {}
    local tl = c and c.timeline or {}
    for i = #tl, math.max(1, #tl - 600), -1 do
      local e = tl[i]
      if e[4] == map and e[5] and e[6] and e[2] ~= "zone" and e[2] ~= "group" and e[2] ~= "trade" then
        out[#out + 1] = { x = e[5], y = e[6], icon = TL_ICON[e[2]] or "clock", size = 12, color = { 0.75, 0.7, 0.9 }, title = e[3], lines = { ns.Date("%d %b %H:%M", e[1]) } }
      end
    end
    return out
  end })

ns:Listen("READY", function()
  if not ns.Sim or ML.simAdded then return end
  ML.simAdded = true
  ns.Sim.Add("mappath", "A saved path shows on the map's path layer", { "db.mapPaths" }, function()
    local p, why = ML.AddPath(1, "Sim patrol", { 0.1, 0.1, 0.2, 0.1, 0.2, 0.2 }, "patrol")
    if not p then return false, why end
    local _, paths, counts = ML.Collect(1, {}, { paths = true })
    if counts.paths ~= 1 then return false, "expected one path, got " .. tostring(counts.paths) end
    if #paths ~= 1 or paths[1].title ~= "Sim patrol" then return false, "path not drawn" end
    if ML.AddPath(1, "bad", { 0.1 }) then return false, "a one-point path was kept" end
    return true
  end)
end)
