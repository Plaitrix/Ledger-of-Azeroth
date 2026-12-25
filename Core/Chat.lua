-- Where Ledger's chat lines go: the main chat (default), a chat tab of
-- their own, or nowhere. Replies to a /loa command always show in the
-- main chat. Every line is kept in a short log for /loa log.
local _, ns = ...
local Chat = {}
ns.Chat = Chat

local PREFIX = "|cff33ccffLedger of Azeroth|r:"
local MAX_LOG = 150
Chat.MODES = { { "chat", "Main chat" }, { "tab", "Its own chat tab" }, { "quiet", "Hidden (kept in /loa log)" } }
Chat.log = {}     -- newest first: { t, text }
Chat.replying = 0 -- above 0 while a /loa command runs

local function S() return ns.db and ns.db.settings or {} end
function Chat.Mode() local m = S().chatOut return (m == "tab" or m == "quiet") and m or "chat" end
function Chat.TabName()
  local n = S().chatTab
  return (type(n) == "string" and n ~= "") and n or "Ledger"
end

local function join(...)
  local n = select("#", ...)
  local parts = {}
  for i = 1, n do parts[i] = tostring((select(i, ...))) end
  return table.concat(parts, " ")
end

-- The chat window with this name on its tab (any letter case), if there is one.
function Chat.FindTab(name)
  name = tostring(name or Chat.TabName()):lower()
  for i = 1, (NUM_CHAT_WINDOWS or 10) do
    local f = _G["ChatFrame" .. i]
    local n
    if GetChatWindowInfo then
      local ok, got = pcall(GetChatWindowInfo, i)
      if ok then n = got end
    end
    if not n and f and type(f.name) == "string" then n = f.name end
    if f and f.AddMessage and type(n) == "string" and n:lower() == name then return f, i end
  end
  return nil
end

-- Makes the tab when it is not there yet (not in combat). The new tab
-- listens to nothing else, so it only ever shows Ledger's lines.
-- Returns the frame, or nil and why.
function Chat.MakeTab()
  local f = Chat.FindTab()
  if f then return f end
  if InCombatLockdown and InCombatLockdown() then return nil, "Not in combat. Try again after the fight." end
  if not FCF_OpenNewWindow then return nil, "This game version has no way to add a chat tab from an addon. Make a tab called " .. Chat.TabName() .. " by hand (right-click a chat tab) and Ledger uses it." end
  local ok, made = pcall(FCF_OpenNewWindow, Chat.TabName())
  f = Chat.FindTab() or (ok and type(made) == "table" and made.AddMessage and made) or nil
  if not f then return nil, "The game did not make the tab. Make a tab called " .. Chat.TabName() .. " by hand and Ledger uses it." end
  if f.RemoveAllMessageGroups then pcall(f.RemoveAllMessageGroups, f)
  elseif ChatFrame_RemoveAllMessageGroups then pcall(ChatFrame_RemoveAllMessageGroups, f) end
  if f.RemoveAllChannels then pcall(f.RemoveAllChannels, f)
  elseif ChatFrame_RemoveAllChannels then pcall(ChatFrame_RemoveAllChannels, f) end
  return f
end

local function keep(text)
  table.insert(Chat.log, 1, { t = ns.Time(), text = text })
  if #Chat.log > MAX_LOG then table.remove(Chat.log) end
end

-- "chat", "tab" or "quiet": where a line printed right now would go.
function Chat.Target()
  if Chat.replying > 0 or Chat.force then return "chat" end
  local mode = Chat.Mode()
  if mode == "tab" and not Chat.FindTab() then return "chat" end
  return mode
end

function ns.Print(...)
  local text = join(...)
  keep(text)
  local to = Chat.Target()
  if to == "quiet" then return end
  if to == "tab" then
    local f = Chat.FindTab()
    local ok = f and pcall(f.AddMessage, f, PREFIX .. " " .. text)
    if ok then return end
  end
  print(PREFIX, text)
end

-- Runs fn as a reply to something the player asked for: its lines always
-- show in the main chat.
function Chat.Reply(fn, ...)
  Chat.replying = Chat.replying + 1
  local ok = ns.Try("command or button", fn, ...)
  Chat.replying = math.max(0, Chat.replying - 1)
  return ok
end

-- /loa log: the last lines, also the hidden ones.
function Chat.LogText()
  local lines = {}
  for i = #Chat.log, 1, -1 do
    local e = Chat.log[i]
    lines[#lines + 1] = ns.Date("%H:%M:%S", e.t) .. "  " .. tostring(e.text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
  end
  if #lines == 0 then lines[1] = "Ledger has not written a line since you logged in." end
  return table.concat(lines, "\n")
end
function Chat.ShowLog()
  ns.Debug.ShowText("Ledger's chat lines", "The lines Ledger wrote since login, newest last. Hidden lines are here too.", Chat.LogText(), nil, true)
end

-- /loa chat [main | tab | quiet | log]
function Chat.Command(arg)
  local a = (arg or ""):lower()
  local s = S()
  if a == "log" then Chat.ShowLog() return end
  if a == "main" or a == "chat" or a == "on" then s.chatOut = "chat"
  elseif a == "quiet" or a == "off" or a == "hide" or a == "hidden" then s.chatOut = "quiet"
  elseif a == "tab" then
    local f, why = Chat.MakeTab()
    if not f then ns.Print(why) return end
    s.chatOut = "tab"
  elseif a ~= "" then
    ns.Print("Usage: /loa chat main | tab | quiet | log")
    return
  end
  local mode = Chat.Mode()
  ns.Print("Ledger's own lines go to " .. (mode == "tab" and ("the chat tab " .. Chat.TabName()) or mode == "quiet" and "nowhere (see them with /loa log)" or "the main chat")
    .. ". Replies to /loa commands always show here.")
end

ns:Listen("READY", function()
  if not ns.Sim or Chat.simAdded then return end
  Chat.simAdded = true
  local function scenario()
    if Chat.Target() ~= "quiet" then return false, "a line would not be hidden" end
    local n = #Chat.log
    ns.Print("Simulator: a hidden line")
    if #Chat.log ~= math.min(n + 1, MAX_LOG) or Chat.log[1].text ~= "Simulator: a hidden line" then return false, "hidden line not logged" end
    local to
    Chat.Reply(function() to = Chat.Target() end)
    if to ~= "chat" then return false, "a reply would be hidden" end
    return true
  end
  ns.Sim.Add("chatquiet", "Hidden chat lines are kept in the log, replies still show", { "db.settings" }, function()
    S().chatOut = "quiet"
    -- A /loa command started the simulator, and replies to those show.
    local replying, force = Chat.replying, Chat.force
    Chat.replying, Chat.force = 0, nil
    local ok, res, why = pcall(scenario)
    Chat.replying, Chat.force = replying, force
    if not ok then error(res, 0) end
    return res, why
  end)
end)
