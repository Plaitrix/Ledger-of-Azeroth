-- Ledger network: messages between players who use Ledger (addon messages,
-- which other players never see in chat). The 1.10 network (pooled prices,
-- drops and guide results) sends through here. Nothing is sent by itself
-- yet: only the tests below use it.
--
--   Net.On(kind, fn(data, sender, channel))   receive a kind of message
--   Net.Send(kind, data, channel, target)      data = a table; split into
--                                              parts of 255 letters, sent a
--                                              few a second, put back
--                                              together on the other side
--
-- Fake second player: /loa fakeplayer
-- A made-up player on a loop: what you send comes straight back to you as if
-- they sent it, late, out of order or with parts lost, so the network can
-- be tested alone. /loa fakeplayer runs the network check with them.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Net = {}
ns.Net = Net

Net.PREFIX = "LedgerNet"
local PART = 230          -- letters of data in one message
local PER_SECOND = 8
local TIMEOUT = 60

local handlers, inbox, queue = {}, {}, {}
Net.peers = {}
Net.fake = nil            -- { name, lag, drop, shuffle } while the fake player is on
local seq = 0

function Net.On(kind, fn)
  handlers[kind] = handlers[kind] or {}
  table.insert(handlers[kind], fn)
end

local function deliver(kind, data, sender, channel)
  for _, fn in ipairs(handlers[kind] or {}) do
    local ok, err = pcall(fn, data, sender, channel)
    if not ok then ns.LogError(err, "net " .. kind) end
  end
end

-- One part arrived: "kind\tid\tn/total\tdata".
local function receive(msg, channel, sender)
  if type(msg) ~= "string" or ns.IsSecret(msg) then return end
  local kind, id, n, total, data = msg:match("^([%w_]+)\t(%w+)\t(%d+)/(%d+)\t(.*)$")
  n, total = tonumber(n), tonumber(total)
  if not (kind and n and total) or total > 400 or n < 1 or n > total then return end
  local key = tostring(sender) .. ":" .. id
  local box = inbox[key]
  if not box then box = { parts = {}, got = 0, total = total, t = GetTime() } inbox[key] = box end
  if not box.parts[n] then box.parts[n], box.got = data, box.got + 1 end
  if box.got < box.total then return end
  inbox[key] = nil
  local raw = ns.Share.FromBase64(table.concat(box.parts))
  local value = raw and ns.Share.Deserialize(raw)
  if type(value) ~= "table" then return end
  deliver(kind, value, sender, channel)
end
Net.Receive = receive

-- Parts that never all came are dropped after a minute.
function Net.Sweep()
  local now, lost = GetTime(), 0
  for k, box in pairs(inbox) do if now - box.t > TIMEOUT then inbox[k] = nil lost = lost + 1 end end
  return lost
end

local function sendRaw(msg, channel, target)
  local fake = Net.fake
  if fake then
    if math.random() < (fake.drop or 0) then return end
    local lag = (fake.lag or 0) + (fake.shuffle and math.random() * 0.5 or 0)
    C_Timer.After(lag, function() if Net.fake then receive(msg, "WHISPER", fake.name) end end)
    return
  end
  if C_ChatInfo and C_ChatInfo.SendAddonMessage then
    pcall(C_ChatInfo.SendAddonMessage, Net.PREFIX, msg, channel, target)
  end
end

local ticking
local function pump()
  for _ = 1, PER_SECOND do
    local m = table.remove(queue, 1)
    if not m then ticking = nil return end
    sendRaw(m[1], m[2], m[3])
  end
  C_Timer.After(1, pump)
end

-- Returns how many parts it takes.
function Net.Send(kind, data, channel, target)
  if type(kind) ~= "string" or not kind:match("^[%w_]+$") or type(data) ~= "table" then return 0 end
  seq = (seq + 1) % 1679616
  local id = string.format("%x%x", math.floor(GetTime()) % 4096, seq)
  local enc = ns.Share.ToBase64(ns.Share.Serialize(data))
  local total = math.max(1, math.ceil(#enc / PART))
  local parts = {}
  for n = 1, total do parts[n] = kind .. "\t" .. id .. "\t" .. n .. "/" .. total .. "\t" .. enc:sub((n - 1) * PART + 1, n * PART) end
  if Net.fake and Net.fake.shuffle then
    for i = #parts, 2, -1 do local j = math.random(i) parts[i], parts[j] = parts[j], parts[i] end
  end
  for _, p in ipairs(parts) do queue[#queue + 1] = { p, channel or "WHISPER", target } end
  if not ticking then ticking = true pump() end
  return total
end

ns:On("CHAT_MSG_ADDON", function(_, prefix, msg, channel, sender)
  if prefix ~= Net.PREFIX or Net.fake then return end
  receive(msg, channel, sender)
end)
ns:Listen("READY", function()
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, Net.PREFIX) end
end)

-- Which Ledger version someone uses (sent by the 1.10 network).
Net.On("hello", function(data, sender)
  if type(data.v) == "string" and #data.v < 20 then Net.peers[sender] = { v = data.v, t = time() } end
end)

---------------------------------------------------------------------------
-- The fake second player and the network check
---------------------------------------------------------------------------
function Net.FakeOn(opts)
  opts = opts or {}
  Net.fake = { name = "Fake Friend-Test", lag = opts.lag or 0.2, drop = opts.drop or 0, shuffle = opts.shuffle ~= false }
end
function Net.FakeOff() Net.fake = nil end

-- Sends a hello and a big message (a few kilobytes) to the fake player and
-- checks both come back whole. Then once more with parts lost, which must
-- never give a broken message. onDone(text, problems).
function Net.Check(onDone)
  local results, problems = {}, 0
  local big = { kind = "test", rows = {} }
  for i = 1, 40 do big.rows[i] = { id = 2000 + i, name = "Item " .. i, price = i * 137, note = "price seen at the auction house" } end
  local got = {}
  Net.On("nettest", function(data, sender) got[#got + 1] = { data = data, sender = sender } end)
  local function same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
  end
  Net.FakeOn({ shuffle = true, lag = 0.1 })
  local parts = Net.Send("nettest", big, "WHISPER", "Fake Friend-Test")
  Net.Send("hello", { v = tostring(ns.VERSION) }, "WHISPER", "Fake Friend-Test")
  local waitFor = math.ceil(parts / PER_SECOND) + 2
  C_Timer.After(waitFor, function()
    local ok = got[1] and same(got[1].data, big)
    results[#results + 1] = (ok and "ok" or "PROBLEM") .. ": a message in " .. parts .. " parts, sent out of order, came back " .. (ok and "whole" or "broken or not at all")
    if not ok then problems = problems + 1 end
    local hello = Net.peers["Fake Friend-Test"]
    results[#results + 1] = (hello and "ok" or "PROBLEM") .. ": the fake player's Ledger version " .. (hello and ("is " .. hello.v) or "did not arrive")
    if not hello then problems = problems + 1 end
    -- Lost parts: nothing broken may arrive.
    local before = #got
    Net.FakeOn({ shuffle = true, lag = 0.1, drop = 0.5 })
    local p2 = Net.Send("nettest", big, "WHISPER", "Fake Friend-Test")
    C_Timer.After(math.ceil(p2 / PER_SECOND) + 2, function()
      local broken = false
      for i = before + 1, #got do if not same(got[i].data, big) then broken = true end end
      results[#results + 1] = (broken and "PROBLEM" or "ok") .. ": with half the parts lost, " .. (#got > before and "it still came whole" or "nothing broken arrived")
      if broken then problems = problems + 1 end
      Net.FakeOff()
      Net.peers["Fake Friend-Test"] = nil
      handlers.nettest = nil
      local text = "Ledger network check with a fake second player: " .. (problems == 0 and "fine" or (problems .. " problems")) .. "\n" .. table.concat(results, "\n")
      pcall(ns.SaveReport, "Ledger network check", text)
      if onDone then onDone(text, problems) else ns.Print(text) end
    end)
  end)
end

function Net.Command(arg)
  arg = (arg or ""):lower()
  if arg == "off" then Net.FakeOff() ns.Print("Fake second player is gone.") return end
  ns.Print("Network check with a fake second player (a few seconds)...")
  Net.Check()
end
