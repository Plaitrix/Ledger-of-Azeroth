-- Speed meter: /loa speed [seconds]
-- Times every Ledger handler (game events and Ledger's own messages) while
-- you play, then how long each tab takes to draw and how much memory Ledger
-- uses. The report shows what to make faster first.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Perf = {}
ns.Perf = Perf

local stats, started, memStart, timer

local function memory()
  local update = (C_AddOns and C_AddOns.UpdateAddOnMemoryUsage) or UpdateAddOnMemoryUsage
  local get = (C_AddOns and C_AddOns.GetAddOnMemoryUsage) or GetAddOnMemoryUsage
  if not (update and get) then return nil end
  pcall(update)
  local ok, kb = pcall(get, "LedgerOfAzeroth")
  return ok and type(kb) == "number" and kb or nil
end
Perf.Memory = memory

local function record(key, i, ms)
  local k = key .. " #" .. i
  local s = stats[k]
  if not s then s = { n = 0, total = 0, max = 0 } stats[k] = s end
  s.n, s.total = s.n + 1, s.total + ms
  if ms > s.max then s.max = ms end
end

function Perf.Running() return started ~= nil end

function Perf.Start(secs)
  if not debugprofilestop then ns.Print("Speed meter: this game has no timer for addons.") return end
  if started then ns.Print("Speed meter is already on: /loa speed stop.") return end
  secs = math.max(10, math.min(tonumber(secs) or 60, 3600))
  stats, started, memStart = {}, debugprofilestop(), memory()
  ns.perf = record
  ns.Print("Speed meter on for " .. ns.FormatDuration(secs) .. ": play as usual (loot, open the mail, the auction house). /loa speed stop ends it early.")
  local token = started
  timer = C_Timer.After(secs, function() if started == token then Perf.Stop() end end)
end

-- How long each ledger tab takes to draw, in milliseconds.
function Perf.TabTimes()
  local MW = ns.MainWindow
  if not (MW and MW.TabNames and MW.Show and debugprofilestop) then return {} end
  local back = MW.Current and MW.Current()
  local f = MW.Frame and MW.Frame()
  local wasShown = f and f:IsShown()
  local out = {}
  for _, tab in ipairs(MW.TabNames()) do
    local t0 = debugprofilestop()
    local ok = pcall(MW.Show, tab)
    out[#out + 1] = { tab = tab, ms = debugprofilestop() - t0, ok = ok }
  end
  if back then pcall(MW.Show, back) end
  f = MW.Frame and MW.Frame()
  if f and not wasShown then f:Hide() end
  table.sort(out, function(a, b) return a.ms > b.ms end)
  return out
end

function Perf.Stop()
  if not started then ns.Print("Speed meter is off: /loa speed [seconds] starts it.") return end
  ns.perf = nil
  local elapsed = (debugprofilestop() - started) / 1000
  started = nil
  local list, sum = {}, 0
  for k, s in pairs(stats) do list[#list + 1] = { k = k, s = s } sum = sum + s.total end
  table.sort(list, function(a, b) return a.s.total > b.s.total end)
  local lines = { string.format("Ledger of Azeroth %s speed meter, %s, %.0f s of play: Ledger used %.1f ms (%.2f ms a second)",
    tostring(ns.VERSION), ns.RealDate("%Y-%m-%d %H:%M"), elapsed, sum, sum / math.max(elapsed, 1)) }
  lines[#lines + 1] = "Handlers, slowest in total (calls, total ms, slowest ms):"
  for i = 1, math.min(#list, 25) do
    local e = list[i]
    lines[#lines + 1] = string.format("  %-40s %6d %9.2f %8.2f", e.k, e.s.n, e.s.total, e.s.max)
  end
  local slowOnce = {}
  for _, e in ipairs(list) do if e.s.max >= 16 then slowOnce[#slowOnce + 1] = e end end
  if #slowOnce > 0 then
    lines[#lines + 1] = "Longer than one frame (16 ms) at least once:"
    for _, e in ipairs(slowOnce) do lines[#lines + 1] = string.format("  %s: %.1f ms", e.k, e.s.max) end
  end
  local tabs = Perf.TabTimes()
  if #tabs > 0 then
    lines[#lines + 1] = "Drawing each tab (ms):"
    for _, t in ipairs(tabs) do lines[#lines + 1] = string.format("  %-14s %7.1f%s", t.tab, t.ms, t.ok and "" or " ERROR") end
  end
  local memEnd = memory()
  if memStart and memEnd then
    lines[#lines + 1] = string.format("Memory: %.0f KB at the start, %.0f KB now (%+.0f KB).", memStart, memEnd, memEnd - memStart)
  end
  local text = table.concat(lines, "\n")
  pcall(ns.SaveReport, "Ledger speed", text)
  if ns.Debug and ns.Debug.ShowText then ns.Debug.ShowText("Ledger speed meter", "Saved for the developer: /reload to keep it.", text) end
  stats = nil
  return text, sum
end

function Perf.Command(arg)
  arg = (arg or ""):lower()
  if arg == "stop" or arg == "off" then Perf.Stop() else Perf.Start(arg) end
end
