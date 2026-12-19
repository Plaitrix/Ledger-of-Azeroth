-- Record and replay: /loa recordevents [minutes] | stop, /loa replay [n] [speed]
-- Records the game events Ledger listens to while you play (a mail run, a
-- dungeon, an auction house visit), then plays them back through Ledger on
-- a copy of your data, as often as needed, to find where a number went
-- wrong. Recordings are also saved for the developer, who plays them in
-- Ledger's tests.
--
-- Kept out: chat (other than your own loot, money and system lines), other
-- players' names (they become "Someone") and player ids.
local _, ns = ...
local time, date = ns.Time, ns.Date
local RP = {}
ns.Replay = RP

local MAX_EVENTS, MAX_KEPT = 3000, 3
local CHAT_OK = { CHAT_MSG_LOOT = true, CHAT_MSG_MONEY = true, CHAT_MSG_SYSTEM = true, CHAT_MSG_CURRENCY = true,
  CHAT_MSG_SKILL = true, CHAT_MSG_COMBAT_XP_GAIN = true, CHAT_MSG_COMBAT_FACTION_CHANGE = true, CHAT_MSG_OPENING = true,
  CHAT_MSG_TRADESKILLS = true, CHAT_MSG_COMBAT_HONOR_GAIN = true }
-- Your own lines only: other players' loot and skill-ups say their name.
local OWN_ONLY = { CHAT_MSG_LOOT = true, CHAT_MSG_SKILL = true, CHAT_MSG_TRADESKILLS = true, CHAT_MSG_OPENING = true }

local cur, myName

local function clean(v)
  local t = type(v)
  if t == "number" or t == "boolean" or t == "nil" then
    if ns.IsSecret(v) then return "<secret>" end
    return v
  end
  if t == "string" then
    if ns.IsSecret(v) then return "<secret>" end
    v = v:gsub("Player%-%d+%-%x+", "Player-0-0")
    v = v:gsub("|Hplayer:[^|]*|h%[?([^%]|]*)%]?|h", function(n) return n == myName and n or "Someone" end)
    return v
  end
  return "<" .. t .. ">"
end

local function onEvent(event, ...)
  if not cur or event == "PLAYER_LOGOUT" then return end
  if event:find("^CHAT_MSG_") then
    if not CHAT_OK[event] then return end
    local msg = ...
    if OWN_ONLY[event] and type(msg) == "string" and not ns.IsSecret(msg) and not msg:find("^You") then return end
  end
  if #cur.ev >= MAX_EVENTS then RP.Stop() return end
  local n = select("#", ...)
  local e = { t = math.floor((GetTime() - cur.t0) * 100 + 0.5) / 100, e = event }
  for i = 1, math.min(n, 12) do
    local v = clean((select(i, ...)))
    -- Chat events carry the sender's name in their 2nd and 5th place.
    if event:find("^CHAT_MSG_") and (i == 2 or i == 5) and type(v) == "string" and v ~= "" and v ~= myName and v:sub(1, #(myName or "") + 1) ~= (myName or "") .. "-" then v = "Someone" end
    e[i] = v
  end
  e.n = math.min(n, 12)
  cur.ev[#cur.ev + 1] = e
end

function RP.Recording() return cur ~= nil end

function RP.Start(minutes)
  if cur then ns.Print("Already recording events: /loa recordevents stop.") return end
  if ns.Sandbox and ns.Sandbox.active then ns.Print("Record events on your real play: leave " .. ns.Sandbox.active.label .. " first.") return end
  myName = UnitName and ns.Safe(UnitName("player")) or nil
  minutes = math.max(1, math.min(tonumber(minutes) or 10, 60))
  cur = { t0 = GetTime(), at = time(), ev = {}, money = GetMoney and ns.Safe(GetMoney()) or 0, zone = (ns.GetZoneName()) }
  ns.recording = onEvent
  local token = cur
  C_Timer.After(minutes * 60, function() if cur == token then RP.Stop() end end)
  ns.Print("Recording what the game tells Ledger for up to " .. minutes .. " minutes (/loa recordevents stop ends it). Do the thing that went wrong now.")
end

-- The recording as text: one event a line.
local function asText(r)
  local lines = { string.format("Ledger events recorded %s in %s, %d events, start money %s",
    date("%Y-%m-%d %H:%M", r.at), tostring(r.zone), #r.ev, tostring(r.money)) }
  for _, e in ipairs(r.ev) do
    local args = {}
    for i = 1, e.n or 0 do
      local v = e[i]
      args[i] = type(v) == "string" and string.format("%q", v) or tostring(v)
    end
    lines[#lines + 1] = string.format("%.2f %s %s", e.t, e.e, table.concat(args, ", "))
  end
  return table.concat(lines, "\n")
end
RP.AsText = asText

function RP.Stop()
  if not cur then ns.Print("Not recording events: /loa recordevents [minutes] starts it.") return end
  ns.recording = nil
  local r = cur
  cur = nil
  r.t0 = nil
  r.secs = r.ev[#r.ev] and r.ev[#r.ev].t or 0
  ns.db.devRecordings = ns.db.devRecordings or {}
  table.insert(ns.db.devRecordings, 1, r)
  while #ns.db.devRecordings > MAX_KEPT do table.remove(ns.db.devRecordings) end
  pcall(ns.SaveReport, "Ledger event recording", asText(r))
  ns.Print("Recorded " .. #r.ev .. " events in " .. ns.FormatDuration(math.max(1, r.secs)) ..
    ". /loa replay plays them back on a copy of your data; /reload keeps them for the developer.")
  return r
end

-- Plays a recording back through Ledger on a copy of your data.
-- speed: 1 = as it happened, 10 = ten times faster (waits are cut to 2 s).
function RP.Play(index, speed, onDone)
  local list = ns.db.devRecordings or {}
  local r = list[tonumber(index) or 1]
  if not r then ns.Print("No recording " .. tostring(index or 1) .. ". /loa recordevents starts one.") return end
  speed = math.max(1, math.min(tonumber(speed) or 10, 1000))
  local ok, why = ns.Sandbox.Enter("replay", "Replay")
  if not ok then ns.Print(why) return end
  -- The copy keeps the recording too, but play from our own handle.
  local events = r.ev
  local before = {}
  for k, v in pairs(ns.db) do before[k] = ns.Sim and ns.Sim.Sig and ns.Sim.Sig(v) or 0 end
  local firstError = ns.errors[1]
  ns.simulating = true
  local i, played = 0, 0
  ns.Print("Replaying " .. #events .. " events at " .. speed .. "x on a copy of your data.")
  local function finish()
    ns.simulating = false
    local errs = {}
    for _, e in ipairs(ns.errors) do
      if e == firstError then break end
      errs[#errs + 1] = "ERROR " .. tostring(e.where) .. ": " .. tostring(e.err)
    end
    local changed = {}
    for k, v in pairs(ns.db) do
      if ns.Sim and ns.Sim.Sig and before[k] ~= ns.Sim.Sig(v) then changed[#changed + 1] = "db." .. k end
    end
    table.sort(changed)
    local lines = { "Replay of " .. played .. (played == 1 and " event (" or " events (") .. date("%Y-%m-%d %H:%M", r.at) .. "): " .. #errs .. " errors",
      "Changed: " .. (#changed > 0 and table.concat(changed, ", ") or "nothing") }
    for _, l in ipairs(errs) do lines[#lines + 1] = l end
    local text = table.concat(lines, "\n")
    pcall(ns.SaveReport, "Ledger replay", text)
    ns.Sandbox.RefreshAll()
    if onDone then onDone(text, #errs)
    else ns.Print(lines[1] .. ". You are looking at the result: click the banner or /loa real for your own data.") end
  end
  local function step()
    while true do
      i = i + 1
      local e = events[i]
      if not e or not (ns.Sandbox.active and ns.Sandbox.active.kind == "replay") then finish() return end
      ns.Dispatch(e.e, unpack(e, 1, e.n or 0))
      played = played + 1
      local nextE = events[i + 1]
      if not nextE then finish() return end
      local wait = math.min((nextE.t - e.t) / speed, 2)
      if wait > 0.01 then C_Timer.After(wait, step) return end
    end
  end
  step()
end

function RP.Command(cmd, arg)
  if cmd == "replay" then
    local n, sp = (arg or ""):match("^(%d*)%s*(%d*)")
    RP.Play(tonumber(n), tonumber(sp))
  else
    local a = (arg or ""):lower()
    if a == "stop" or a == "off" then RP.Stop() else RP.Start(a) end
  end
end
