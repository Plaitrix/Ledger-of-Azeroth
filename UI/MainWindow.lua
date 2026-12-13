-- Main window: stat cards on top, tabs, and a scrolling list per tab.
local _, ns = ...
local UI = ns.UI
local MW = {}
ns.MainWindow = MW

local WIDTH, HEIGHT, ROW_H = 960, 620, 24
local MIN_W, MIN_H = 860, 590
-- Same layout as the options window: a sidebar on the left, a big title
-- with a subtitle, then the content.
local SIDEBAR = 180
local LEFT, RIGHT = SIDEBAR + 16, 16 -- content margins
local TOP = 146                      -- first pixel under the stat cards
local FOOT = 56
local win, list, tabs, cards
local activeTab = "Session"
local TAB_ORDER = { "Session", "Loot", "Profit", "Stats", "Wealth", "Goals", "Items", "Sales", "Flips", "Farms", "Guides", "Runs", "Gathering", "Crafting", "Combat" }
local builders = {}
MW.builders = builders -- the rows of each tab (also used by the tests)
-- name, icon, subtitle (shown under the title)
local NAV = {
  Session = { "Interface\\Icons\\INV_Misc_PocketWatch_01", "Your play session: gold, loot value and XP per hour." },
  Loot = { "Interface\\Icons\\INV_Misc_Bag_08", "Everything you looted this session, by value." },
  Profit = { "Interface\\Icons\\INV_Misc_Coin_01", "Income and spending by source, per day, week and month." },
  Stats = { "Interface\\Icons\\INV_Misc_Book_11", "Lifetime totals, records and your WoW statistics." },
  Wealth = { "Interface\\Icons\\INV_Misc_Coin_17", "Gold and item value on every character." },
  Goals = { "Interface\\Icons\\Ability_Marksmanship", "Gold targets, how far along you are and when you will get there." },
  Flips = { "Interface\\Icons\\INV_Misc_Coin_04", "Items bought on the auction house and sold there again." },
  Items = { "Interface\\Icons\\INV_Box_01", "Search bags and banks on all characters, ask for items, and what to sell where." },
  Sales = { "Interface\\Icons\\INV_Scroll_03", "Your sales, your auctions, and what sells and how fast." },
  Farms = { "Interface\\Icons\\Trade_Herbalism", "Gold per hour by zone, from the farm sessions you start." },
  Guides = { "Interface\\Icons\\INV_Misc_Map_01", "Where to farm, measured in gold per hour at today's prices. Beta." },
  Runs = { "Interface\\Icons\\INV_Misc_Key_03", "Dungeons, raids and battlegrounds, with loot per boss." },
  Gathering = { "Interface\\Icons\\Trade_Mining", "Nodes gathered and skinning by zone." },
  Crafting = { "Interface\\Icons\\Trade_BlackSmithing", "Craft, sell raw, or farm instead." },
  Combat = { "Interface\\Icons\\INV_Sword_27", "PvP matches and PvE numbers." },
}

---------------------------------------------------------------------------
-- Row data helpers
---------------------------------------------------------------------------
local function plus() return "|TInterface\\Buttons\\UI-PlusButton-Up:14:14:0:0|t " end
local function minus() return "|TInterface\\Buttons\\UI-MinusButton-Up:14:14:0:0|t " end
local function header(text) return { header = true, left = text } end
local function row(left, right, icon, link) return { left = left, right = right, icon = icon, link = link } end
local function itemRow(link, qty, extra)
  local name, _, _, _, _, _, _, _, _, icon = ns.GetItemInfo(link)
  local value, source = ns.Prices.Value(link, qty)
  local right = ns.FormatMoney(value) .. (source and ("  |cff777777" .. source .. "|r") or "")
  return row((link or name or "?") .. "  |cffaaaaaax" .. qty .. "|r" .. (extra or ""), right, icon, link)
end

local function sortedItems(items)
  local arr = {}
  for _, it in pairs(items) do arr[#arr + 1] = { link = it.link, qty = it.qty, value = (ns.Prices.Value(it.link, it.qty)) } end
  table.sort(arr, function(a, b) return a.value > b.value end)
  return arr
end

---------------------------------------------------------------------------
-- Tabs
---------------------------------------------------------------------------
builders.Session = function()
  local S, out = ns.Session, {}
  local value = S.ItemValue()
  out[#out + 1] = header("This session")
  out[#out + 1] = row("Time played", ns.FormatDuration(S.Elapsed()) .. (S.paused and (" (" .. S.PauseText() .. ")") or ""))
  out[#out + 1] = row("Looted gold", ns.FormatMoney(S.coinLooted))
  out[#out + 1] = row("Looted item value", ns.FormatMoney(value))
  local best = ns.Tracker and ns.Tracker.best
  if best then
    out[#out + 1] = row("Best drop: " .. best.link .. (best.qty > 1 and ("  |cffaaaaaax" .. best.qty .. "|r") or ""), ns.FormatMoney(best.value),
      select(10, ns.GetItemInfo(best.link)), best.link)
  end
  out[#out + 1] = row("Gold per hour |cff777777(looted gold + item value)|r", ns.FormatMoney(S.GoldPerHour()))
  out[#out + 1] = row("Net gold change (all sources)", UI.SignedMoney(S.moneyNet))
  out[#out + 1] = row("Net gold per hour (all sources)", UI.SignedMoney(S.CashPerHour()))
  out[#out + 1] = header("Experience")
  out[#out + 1] = row("XP gained", BreakUpLargeNumbers(S.xp) .. (S.levelsGained > 0 and ("  (+" .. S.levelsGained .. " levels)") or ""))
  out[#out + 1] = row("XP per hour", BreakUpLargeNumbers(math.floor(S.XPPerHour())))
  local ttl = S.TimeToLevel()
  out[#out + 1] = row("Time to level", ttl and ns.FormatDuration(ttl) or "-")
  local seg = ns.Segments.Current()
  if seg then
    out[#out + 1] = header(seg.run and (seg.run .. ": " .. (seg.instance or "?")) or ("Current zone: " .. seg.zone))
    local dur = GetTime() - seg.start
    local segValue = ns.Prices.ValueOfItems(seg.items)
    out[#out + 1] = row("Time here", ns.FormatDuration(dur))
    out[#out + 1] = row("Gold + item value", ns.FormatMoney(seg.coin + segValue))
    out[#out + 1] = row("Gold per hour here", ns.FormatMoney(ns.PerHour(seg.coin + segValue, dur)))
  end
  local fs = ns.Segments.Farm()
  if fs then
    out[#out + 1] = header("Farm session")
    out[#out + 1] = row("Time farming", ns.FormatDuration(fs.time))
    out[#out + 1] = row("Gold + item value", ns.FormatMoney(fs.coin + fs.value))
    out[#out + 1] = row("Gold per hour farming", ns.FormatMoney(fs.gph))
  end
  local best = ns.Segments.BestFarm()
  if best then
    out[#out + 1] = header("Best farm")
    out[#out + 1] = row(best.zone, ns.FormatMoney(best.gph) .. "/h")
  end
  out[#out + 1] = { header = true, left = "Past sessions |cff777777(5 min or longer)|r", cols = { false, "Time", "Gold + items", "Gold / h" } }
  local shown = 0
  for _, ps in ipairs(ns.db.sessions) do
    if ps.char == ns.ViewKey() then
      shown = shown + 1
      local top = ps.top and ps.top[1]
      local d = row(date("%m-%d %H:%M", ps.t) .. "  " .. (ps.zone or "?") ..
        (top and ("  |cff777777best: |r" .. top.link) or ""), nil, nil, top and top.link)
      d.cols = { false, ns.FormatDuration(ps.duration), ns.FormatMoney(ps.coin + ps.value, true), ns.FormatMoney(ps.gph, true) }
      out[#out + 1] = d
      if shown >= 20 then break end
    end
  end
  if shown == 0 then out[#out + 1] = row("|cff888888Sessions are saved here when you start a new one.|r", "") end
  return out
end

builders.Loot = function()
  local S, out = ns.Session, {}
  out[#out + 1] = header("Looted this session (by value)  |cff777777Alt-click an item to watch it on the HUD|r")
  local items = sortedItems(S.items)
  if #items == 0 then out[#out + 1] = row("|cff888888Nothing looted yet.|r", "") end
  for _, it in ipairs(items) do out[#out + 1] = itemRow(it.link, it.qty) end
  out[#out + 1] = header("Recent loot")
  for i = 1, math.min(#S.lootLog, 60) do
    local e = S.lootLog[i]
    out[#out + 1] = itemRow(e.link, e.qty, "  |cff777777" .. date("%H:%M", e.t) .. " " .. (e.src or "") .. "|r")
  end
  return out
end

builders.Profit = function()
  local out = {}
  for _, p in ipairs({ { "day", "Today" }, { "week", "This week" }, { "month", "This month" }, { "all", "Lifetime" } }) do
    local t = ns.Ledger.Totals(p[1])
    out[#out + 1] = header(p[2] .. "  " .. UI.SignedMoney(t.net))
    out[#out + 1] = row("Income", ns.FormatMoney(t.income))
    for cat, v in pairs(t.byInc) do out[#out + 1] = row("   |cffaaaaaa" .. (ns.Ledger.CATEGORY_NAMES[cat] or cat) .. "|r", ns.FormatMoney(v)) end
    out[#out + 1] = row("Expenses", ns.FormatMoney(t.expense))
    for cat, v in pairs(t.byExp) do out[#out + 1] = row("   |cffaaaaaa" .. (ns.Ledger.CATEGORY_NAMES[cat] or cat) .. "|r", ns.FormatMoney(v)) end
    if t.notes.ahcut then
      out[#out + 1] = row("   |cff777777AH cut (taken before the sale money reached you)|r", "|cff777777" .. ns.FormatMoney(t.notes.ahcut) .. "|r")
    end
    if t.notes.transferIn or t.notes.transferOut then
      out[#out + 1] = row("   |cff777777Transfers with your characters (not counted): in " .. ns.FormatMoney(t.notes.transferIn or 0) ..
        ", out " .. ns.FormatMoney(t.notes.transferOut or 0) .. "|r", "")
    end
  end
  local all = ns.Ledger.Totals("month", true)
  out[#out + 1] = header("This month, all characters  " .. UI.SignedMoney(all.net))
  return out
end

-- Stats: lifetime ledger, records, and WoW's own statistics.
local statsOpen = {}
builders.Stats = function()
  local out, L = {}, ns.Ledger
  local rec = L.Records()
  local since = rec.first and (" |cff777777since " .. rec.first .. "|r") or ""
  local function sorted(map)
    local arr = {}
    for cat, v in pairs(map) do arr[#arr + 1] = { cat, v } end
    table.sort(arr, function(x, y) return x[2] > y[2] end)
    return arr
  end
  local function totals(label, period, all, detailed)
    local t = L.Totals(period, all)
    out[#out + 1] = header(label)
    out[#out + 1] = row("Income", ns.FormatMoney(t.income))
    if detailed then
      for _, p in ipairs(sorted(t.byInc)) do out[#out + 1] = row("   |cffaaaaaa" .. (L.CATEGORY_NAMES[p[1]] or p[1]) .. "|r", ns.FormatMoney(p[2])) end
    end
    out[#out + 1] = row("Expenses", ns.FormatMoney(t.expense))
    if detailed then
      for _, p in ipairs(sorted(t.byExp)) do out[#out + 1] = row("   |cffaaaaaa" .. (L.CATEGORY_NAMES[p[1]] or p[1]) .. "|r", ns.FormatMoney(p[2])) end
      if t.notes.ahcut then
        out[#out + 1] = row("   |cff777777AH cut (taken before the sale money reached you)|r", "|cff777777" .. ns.FormatMoney(t.notes.ahcut) .. "|r")
      end
    end
    out[#out + 1] = row(t.net >= 0 and "|cff40ff40Profit|r" or "|cffff6060Loss|r", UI.SignedMoney(t.net))
    return t
  end
  local life = totals("Lifetime, this character" .. since, "all", nil, true)
  local top
  for cat, v in pairs(life.byInc) do if not top or v > top[2] then top = { cat, v } end end
  if top then out[#out + 1] = row("Biggest income source", (L.CATEGORY_NAMES[top[1]] or top[1]) .. "  " .. ns.FormatMoney(top[2])) end
  if rec.activeDays > 0 then out[#out + 1] = row("Average per tracked day |cff777777(" .. rec.activeDays .. " days)|r", UI.SignedMoney(life.net / rec.activeDays)) end
  totals("This year", "year")
  totals("Lifetime, all characters", "all", true)

  out[#out + 1] = header("Records")
  if rec.bestDay then out[#out + 1] = row("Best day |cff777777" .. rec.bestDay.key .. "|r", UI.SignedMoney(rec.bestDay.net)) end
  if rec.worstDay and rec.worstDay.net < 0 then out[#out + 1] = row("Worst day |cff777777" .. rec.worstDay.key .. "|r", UI.SignedMoney(rec.worstDay.net)) end
  if rec.bestMonth then out[#out + 1] = row("Best month |cff777777" .. rec.bestMonth.key .. "|r", UI.SignedMoney(rec.bestMonth.net)) end
  local sale = ns.Sales.Highest("auction")
  if sale then out[#out + 1] = row("Biggest auction sale: " .. (sale.link or sale.name), ns.FormatMoney(sale.gross), sale.link and select(10, ns.GetItemInfo(sale.link)), sale.link) end
  local fs = ns.Segments.Farm()
  if fs then
    out[#out + 1] = header("Farm session")
    out[#out + 1] = row("Time farming", ns.FormatDuration(fs.time))
    out[#out + 1] = row("Gold + item value", ns.FormatMoney(fs.coin + fs.value))
    out[#out + 1] = row("Gold per hour farming", ns.FormatMoney(fs.gph))
  end
  local best = ns.Segments.BestFarm()
  if best then out[#out + 1] = row("Best farm: " .. best.zone, ns.FormatMoney(best.gph, true) .. "/h") end
  local crafts = 0
  for _, r in pairs(ns.db.crafting) do crafts = crafts + (r.crafted or 0) end
  local gathered = 0
  for _, list in pairs(ns.db.nodes) do for _, n in ipairs(list) do gathered = gathered + (n.count or 0) end end
  out[#out + 1] = row("Items crafted / nodes gathered / runs", crafts .. " / " .. gathered .. " / " .. #ns.db.runs)

  -- WoW statistics
  local ws = ns.ViewChar().wowStats
  if not ns.Stats.Available() then
    out[#out + 1] = header("Character statistics")
    out[#out + 1] = row("|cff888888This client has no Statistics to import.|r", "")
  elseif not ws then
    out[#out + 1] = header("Character statistics")
    out[#out + 1] = row("|cff888888Importing shortly after login. Or type /loa stats import.|r", "")
  else
    out[#out + 1] = header("Character statistics |cff777777(from WoW, updated " .. date("%Y-%m-%d %H:%M", ws.t) .. ")|r")
    for _, g in ipairs(ws.groups) do
      local open = statsOpen[g.name]
      if open == nil then open = (g.name:find("Wealth") or g.name:find("Gold")) and true or false end
      out[#out + 1] = { header = true, left = (open and minus() or plus()) .. g.name .. " |cff777777(" .. #g.stats .. ")|r",
        onToggle = function() statsOpen[g.name] = not open end }
      if open then
        for _, st in ipairs(g.stats) do out[#out + 1] = row("   " .. st.name, st.value) end
      end
    end
  end
  return out
end

-- Combat: PvP matches and PvE numbers from WoW's statistics.
local combatOpen = {}
local function dayStart() local d = date("*t") return time({ year = d.year, month = d.month, day = d.day, hour = 0 }) end
local function weekStart() local d = date("*t") return dayStart() - ((d.wday + 5) % 7) * 86400 end
local function monthStart() local d = date("*t") return time({ year = d.year, month = d.month, day = 1, hour = 0 }) end

builders.Combat = function()
  local out, Cb = {}, ns.Combat
  local P = { Cb.PvPTotals(dayStart()), Cb.PvPTotals(weekStart()), Cb.PvPTotals(monthStart()), Cb.PvPTotals() }
  local function line(label, fn)
    local d = row(label, nil)
    d.cols = { fn(P[1]), fn(P[2]), fn(P[3]), fn(P[4]) }
    out[#out + 1] = d
  end
  out[#out + 1] = { header = true, left = "PvP", cols = { "Today", "Week", "Month", "Lifetime" } }
  if P[4].matches == 0 then
    out[#out + 1] = row("|cff888888Play a battleground or arena to see PvP stats here.|r", "")
  else
    local n = BreakUpLargeNumbers
    line("Matches", function(t) return n(t.matches) end)
    line("Won / lost", function(t) return "|cff40ff40" .. t.wins .. "|r / |cffff6060" .. t.losses .. "|r" end)
    line("Win rate", function(t) local c = t.wins + t.losses return c > 0 and (math.floor(t.wins * 100 / c + 0.5) .. "%") or "-" end)
    line("Honorable kills", function(t) return n(t.hk) end)
    line("Killing blows", function(t) return n(t.kb) end)
    line("Deaths", function(t) return n(t.deaths) end)
    line("Honor gained", function(t) return n(t.honor) end)
    out[#out + 1] = header("By map |cff777777(lifetime)|r")
    local maps = {}
    for map, b in pairs(P[4].byMap) do maps[#maps + 1] = { map, b } end
    table.sort(maps, function(a, b) return a[2].matches > b[2].matches end)
    for _, m in ipairs(maps) do
      out[#out + 1] = row(m[1], m[2].wins .. " won of " .. m[2].matches .. "  |cff777777(" .. math.floor(m[2].wins * 100 / m[2].matches + 0.5) .. "%)|r")
    end
    out[#out + 1] = header("Last matches")
    local shown = 0
    for _, m in ipairs(ns.db.pvp) do
      if m.char == ns.ViewKey() then
        shown = shown + 1
        local res = m.won == true and "|cff40ff40Won|r" or m.won == false and "|cffff6060Lost|r" or "|cff777777?|r"
        local d = row((m.map or "?") .. "  |cff777777" .. date("%m-%d %H:%M", m.t) .. (m.duration and (", " .. ns.FormatDuration(m.duration)) or "") .. "|r", nil)
        d.cols = { false, (m.kb or "-") .. " KB", (m.hk or "-") .. " HK", res }
        out[#out + 1] = d
        if shown >= 15 then break end
      end
    end
  end

  -- PvE and everything else from statistics
  local today, tkey = Cb.StatDeltas("day")
  local week = Cb.StatDeltas("week") or {}
  local month = Cb.StatDeltas("month") or {}
  local ws = ns.char.wowStats
  if ns.IsViewingOther() then
    out[#out + 1] = header("PvE and more")
    out[#out + 1] = row("|cff888888Daily PvE numbers are only shown for the character you are playing.|r", "")
    return out
  end
  out[#out + 1] = { header = true, left = "PvE and more |cff777777(from WoW statistics)|r", cols = { false, "Today", "Week", "Month" } }
  if not ws or not today then
    out[#out + 1] = row("|cff888888Counting starts after your first statistics import (a few seconds after login).|r", "")
    return out
  end
  local any = false
  for _, g in ipairs(ws.groups) do
    local rows = {}
    for _, st in ipairs(g.stats) do
      local a, b, c = today[st.id], week[st.id], month[st.id]
      if a or b or c then
        local d = row("   " .. st.name, nil)
        local f = function(v) return v and BreakUpLargeNumbers(v) or "|cff5555550|r" end
        d.cols = { false, f(a), f(b), f(c) }
        rows[#rows + 1] = d
      end
    end
    if #rows > 0 then
      any = true
      local open = combatOpen[g.name]
      if open == nil then open = true end
      out[#out + 1] = { header = true, left = (open and minus() or plus()) .. g.name .. " |cff777777(" .. #rows .. ")|r",
        onToggle = function() combatOpen[g.name] = not open end }
      if open then for _, d in ipairs(rows) do out[#out + 1] = d end end
    end
  end
  if not any then out[#out + 1] = row("|cff888888Nothing has changed yet since " .. tkey .. ". Kill something!|r", "") end
  return out
end

-- Wealth: gold and net worth per character, account totals, and the chart.
local wealthOpen = {}
builders.Wealth = function()
  local out, Wl = {}, ns.Wealth
  if MW.DrawChart then MW.DrawChart() end
  local chars = Wl.Characters()
  local g, b, k = 0, 0, 0
  for _, c in ipairs(chars) do g, b, k = g + c.gold, b + c.bags, k + c.bank end
  out[#out + 1] = header("Account")
  out[#out + 1] = row("Gold on all characters", ns.FormatMoney(g))
  out[#out + 1] = row("Items in bags |cff777777(auction or vendor value)|r", ns.FormatMoney(b))
  out[#out + 1] = row("Items in banks |cff777777(updated when you open a bank)|r", ns.FormatMoney(k))
  out[#out + 1] = row("|cffffd700Net worth|r", ns.FormatMoney(g + b + k))
  local function change(label, key)
    local d = Wl.GoldChange(key)
    out[#out + 1] = row(label, d and UI.SignedMoney(d) or "|cff777777-|r")
  end
  out[#out + 1] = header("Account gold change |cff777777(includes transfers and purchases)|r")
  change("Today", ns.DayKey())
  change("This week", ns.WeekDayKeys()[1])
  change("This month", ns.MonthKey() .. "-01")
  out[#out + 1] = { header = true, left = "Characters |cff777777(click one for its most valuable items)|r", cols = { "Gold", "Bags", "Bank", "Total" } }
  for _, c in ipairs(chars) do
    local open = wealthOpen[c.key]
    local rec = ns.db.chars[c.key]
    local tag = (c.key == ns.charKey and " |cff777777(you)|r" or "") .. (ns.IsBankAlt(c.key) and " |cff6fa8dc(bank alt)|r" or "")
    local d = row((open and minus() or plus()) .. ns.CharLabel(c.key) .. tag, nil)
    d.cols = { ns.FormatMoney(c.gold, true), ns.FormatMoney(c.bags, true),
      c.bankScanned and ns.FormatMoney(c.bank, true) or "|cff777777?|r", ns.FormatMoney(c.total, true) }
    d.onToggle = function() wealthOpen[c.key] = not open end
    out[#out + 1] = d
    if open then
      local function list(label, top, empty)
        out[#out + 1] = row("      |cffaaaaaa" .. label .. "|r", "")
        if not top or #top == 0 then out[#out + 1] = row("          |cff777777" .. empty .. "|r", "") return end
        for _, it in ipairs(top) do
          local ir = row("          " .. (it.link or "?") .. "  |cffaaaaaax" .. it.qty .. "|r", ns.FormatMoney(it.value),
            it.link and select(10, ns.GetItemInfo(it.link)), it.link)
          out[#out + 1] = ir
        end
      end
      list("In bags", rec.bagTop, "Log in on this character to list its items.")
      list("In the bank", rec.bankTop, c.bankScanned and "Nothing of value." or "Open the bank on this character once.")
    end
  end
  out[#out + 1] = row("|cff777777Characters show up here after you log in on them once.|r", "")
  local mail = ns.Inventory and ns.Inventory.MailList() or {}
  if #mail > 0 then
    out[#out + 1] = { header = true, left = "Mail waiting |cff777777(seen when you last opened that mailbox)|r", cols = { false, "Mails", "Gold", "First expires" } }
    for _, m in ipairs(mail) do
      local d = row(ns.CharLabel(m.key) .. (m.incoming > 0 and (" |cff777777+" .. m.incoming .. " you sent|r") or ""), nil)
      d.cols = { false, tostring(m.count), m.gold > 0 and ns.FormatMoney(m.gold, true) or "|cff777777-|r", ns.Inventory.DaysText(m.expires) }
      out[#out + 1] = d
    end
  end
  return out
end

-- Items: search every character's bags and bank, and the wanted list.
local itemSearch, itemOpen = "", {}
MW.SetItemSearch = function(t) itemSearch = (t or ""):lower() end
-- Sell list mode: on, only the viewed character, open rows, kept list shown.
local sellUI = { on = false, mine = false, open = {}, showKept = false }
MW.sellUI = sellUI

-- One item of the sell list, and its details when opened.
local function sellRow(out, e, keptList)
  local key = e.key or e.id
  local open = sellUI.open[key]
  local tag = ""
  if e.bound then
    tag = "  |cff888888soulbound|r"
  elseif not keptList and e.verdict ~= "vendor" then
    local change = ns.Trends and ns.Trends.Get(e.id, e.link)
    if change and change >= ns.Trends.HIGH then tag = "  |cff40ff40high price|r"
    elseif e.verdict == "close" then tag = "  |cffffd040small gain|r" end
  end
  local d = row((open and minus() or plus()) .. e.name .. tag, nil, e.icon, e.link)
  d.cols = { false, tostring(e.qty), ns.FormatMoney(e.unit, e.unit >= 10000), ns.FormatMoney(e.total, true) }
  d.onToggle = function() sellUI.open[key] = not open end
  out[#out + 1] = d
  if not open then return end
  if e.bound then
    out[#out + 1] = row("      |cff888888Soulbound copies: only a vendor buys them. Unbound ones are listed for the auction house.|r", "")
  end
  for _, b in ipairs(e.by) do
    local parts = {}
    if b.bags > 0 then parts[#parts + 1] = b.bags .. " in bags" end
    if b.bank > 0 then parts[#parts + 1] = b.bank .. " in the bank" end
    out[#out + 1] = row("      " .. ns.CharLabel(b.key) .. (b.key == ns.charKey and " |cff777777(you)|r" or ""), table.concat(parts, ", "))
  end
  local H = ns.SellHint
  if e.verdict ~= "vendor" then
    out[#out + 1] = row("      |cff888888Auction, after the " .. math.floor(H.Cut() * 100 + 0.5) .. "% cut|r", ns.FormatMoney(e.unit) .. " each")
    if e.deposit and e.deposit > 0 then
      out[#out + 1] = row("      |cff888888Deposit for " .. H.Hours() .. " hours (lost if it does not sell)|r", ns.FormatMoney(e.deposit) .. " each")
    end
  end
  out[#out + 1] = row("      |cff888888Vendor|r", (e.vendor and e.vendor > 0) and (ns.FormatMoney(e.vendor) .. " each") or "no vendor price")
  for _, l in ipairs(ns.History and ns.History.Lines(e.id, e.link) or {}) do
    -- (the auction price trend means nothing for what only a vendor buys)
    if not (e.verdict == "vendor" and l[1] == "Price trend") then
      out[#out + 1] = row("      |cff888888" .. l[1] .. "|r", l[2])
    end
  end
  local a = row(keptList and "      Put it back on the sell list" or "      Keep this item  |cff777777(hide it from the sell list)|r", "")
  a.action = true
  a.onToggle = function() ns.SellList.Keep(e.id, not keptList) sellUI.open[key] = nil end
  out[#out + 1] = a
end

local function sellListRows()
  local out = {}
  local who = sellUI.mine and ns.ViewKey() or nil
  local data = ns.SellList.Build(who)
  local filter = itemSearch or ""
  local function pick(list)
    if filter == "" then return list end
    local t = {}
    for _, e in ipairs(list) do if e.name:lower():find(filter, 1, true) then t[#t + 1] = e end end
    return t
  end
  local ah, vendor, kept = pick(data.ah), pick(data.vendor), pick(data.kept)
  out[#out + 1] = header("Sell list |cff777777(" .. (who and ns.CharLabel(who) or "all characters") .. ", bags and banks)|r")
  if #data.ah + #data.vendor + #data.kept == 0 then
    out[#out + 1] = row("|cff888888Nothing to sell found. Log in on each character, and open its bank once, so Ledger knows what it holds.|r", "")
  else
    local function items(n) return n == 1 and "1 item" or (n .. " items") end
    out[#out + 1] = row("Auction house |cff777777(" .. items(#data.ah) .. ", after the cut)|r", ns.FormatMoney(data.totalAH, true))
    out[#out + 1] = row("Vendor |cff777777(" .. items(#data.vendor) .. ")|r", ns.FormatMoney(data.totalVendor, true))
  end
  if data.loading > 0 then
    out[#out + 1] = row("|cff888888" .. data.loading .. " items are still loading from the game. They show in a moment.|r", "")
  end
  local LIMIT = 150
  if #ah > 0 then
    out[#out + 1] = { header = true, left = "Sell on the auction house", cols = { false, "Count", "Each", "You get" } }
    for i = 1, math.min(#ah, LIMIT) do sellRow(out, ah[i]) end
  end
  if #vendor > 0 then
    out[#out + 1] = { header = true, left = "Sell to a vendor", cols = { false, "Count", "Each", "You get" } }
    for i = 1, math.min(#vendor, LIMIT) do sellRow(out, vendor[i]) end
  end
  if #kept > 0 then
    local t = row((sellUI.showKept and minus() or plus()) .. "Kept items |cff777777(" .. #kept .. ", hidden from the sell list)|r", "")
    t.onToggle = function() sellUI.showKept = not sellUI.showKept end
    out[#out + 1] = t
    if sellUI.showKept then
      for i = 1, math.min(#kept, LIMIT) do sellRow(out, kept[i], true) end
    end
  end
  return out
end
StaticPopupDialogs["LEDGEROFAZEROTH_WANT"] = {
  text = "How many %s do you want on this character? Your other characters will mail exactly that many from the Send to alts panel. 0 removes it.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 6,
  OnAccept = function(self, id)
    local box = self.editBox or self.EditBox
    local n = tonumber(box and box:GetText() or "")
    if n then ns.Inventory.Want(id, n) end
  end,
  EditBoxOnEnterPressed = function(self, id)
    local n = tonumber(self:GetText() or "")
    if n then ns.Inventory.Want(id, n) end
    self:GetParent():Hide()
  end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
builders.Items = function()
  if sellUI.on then return sellListRows() end
  local out, Inv = {}, ns.Inventory
  local wants = Inv.Wants()
  if #wants > 0 then
    out[#out + 1] = { header = true, left = "Wanted |cff777777(mailed from the Send to alts panel; click to remove)|r", cols = { false, false, "Missing", "Who has it" } }
    for _, w in ipairs(wants) do
      local link = ns.Prices.LinkFor(w.id)
      local who = {}
      for _, h in ipairs(Inv.WhoHas(w.id, w.key)) do who[#who + 1] = ns.CharLabel(h.key) .. " " .. h.n end
      local d = row(Inv.Name(w.id) .. " |cffaaaaaax" .. w.qty .. "|r |cff777777on|r " .. ns.CharLabel(w.key), nil,
        select(10, ns.GetItemInfo(w.id)), link)
      d.cols = { false, false, w.missing > 0 and tostring(w.missing) or "|cff40ff40on its way|r", #who > 0 and table.concat(who, ", ") or "|cffff8040nobody|r" }
      d.onToggle = function() Inv.Want(w.id, 0, w.key) end
      out[#out + 1] = d
    end
  end
  if #itemSearch < 2 then
    out[#out + 1] = header("Search your characters' items")
    out[#out + 1] = row("|cff888888Type at least 2 letters above. Every character's bags are searched, and the bank once you opened it on that character.|r", "")
    out[#out + 1] = row("|cff888888Click a result to see who has it and to ask for it on this character.|r", "")
    return out
  end
  local found = Inv.Search(itemSearch)
  out[#out + 1] = { header = true, left = #found .. " items found", cols = { false, false, "Characters", "Total" } }
  for i = 1, math.min(#found, 100) do
    local r = found[i]
    local open = itemOpen[r.id]
    local link = ns.Prices.LinkFor(r.id)
    local d = row((open and minus() or plus()) .. r.name, nil, select(10, ns.GetItemInfo(r.id)), link)
    d.cols = { false, false, tostring(#r.by), tostring(r.total) }
    d.onToggle = function() itemOpen[r.id] = not open end
    out[#out + 1] = d
    if open then
      for _, e in ipairs(r.by) do
        local parts = {}
        if e.bags > 0 then parts[#parts + 1] = e.bags .. " in bags" end
        if e.bank > 0 then parts[#parts + 1] = e.bank .. " in the bank" end
        out[#out + 1] = row("      " .. ns.CharLabel(e.key) .. (e.key == ns.charKey and " |cff777777(you)|r" or ""), table.concat(parts, ", "))
      end
      local ask = row("      |cff6fa8dcWant this on " .. ns.CharLabel(ns.charKey) .. "... (click)|r", "")
      ask.onToggle = function() StaticPopup_Show("LEDGEROFAZEROTH_WANT", r.name, nil, r.id) end
      out[#out + 1] = ask
    end
  end
  return out
end

-- Sales tab views: sales, your auctions, insights.
local salesUI = { mode = "sales" }
MW.salesUI = salesUI

local function auctionRows()
  local out, A, H = {}, ns.Auctions, ns.History
  local who = ns.ViewKey()
  local recs = A.List(who)
  local active, ended = {}, {}
  for _, r in ipairs(recs) do
    if r.status == "active" then active[#active + 1] = r else ended[#ended + 1] = r end
  end
  local function icon(r) return r.link and select(10, ns.GetItemInfo(r.link)) or nil end
  out[#out + 1] = { header = true, left = "Up now |cff777777(" .. #active .. ")|r", cols = { false, "Count", "Price each", "Time left" } }
  if #active == 0 then
    out[#out + 1] = row("|cff888888No auctions up. Post something at the auction house and it shows here.|r", "")
  end
  for i = 1, math.min(#active, 100) do
    local r = active[i]
    local d = row(r.link or r.name or "?", nil, icon(r), r.link)
    local left = A.EndOf(r) - time()
    d.cols = { false, r.left < r.qty and (r.left .. " of " .. r.qty) or tostring(r.qty), ns.FormatMoney(r.unit or 0, (r.unit or 0) >= 10000),
      left > 0 and H.Span(left) or "|cff888888ending|r" }
    out[#out + 1] = d
  end
  out[#out + 1] = { header = true, left = "Posting history |cff777777(newest first; mail = the gold waits in your mailbox)|r", cols = { false, "Count", "Price each", "Result" } }
  if #ended == 0 then
    out[#out + 1] = row("|cff888888Finished auctions show here: sold, expired or cancelled. Ledger counts the auctions you post from version 1.4.0 on.|r", "")
  end
  for i = 1, math.min(#ended, 200) do
    local r = ended[i]
    local d = row((r.link or r.name or "?") .. "  |cff777777" .. date("%b %d %H:%M", r.t) .. ", " .. (r.hours or "?") .. "h|r", nil, icon(r), r.link)
    d.cols = { false, tostring(r.qty), ns.FormatMoney(r.unit or 0, (r.unit or 0) >= 10000), A.ResultText(r) }
    out[#out + 1] = d
  end
  return out
end

local function insightRows()
  local out, A, H = {}, ns.Auctions, ns.History
  local who = ns.ViewKey()
  local all = A.List(who)
  if #all == 0 then
    out[#out + 1] = header("Auction insights")
    out[#out + 1] = row("|cff888888No auctions yet. Ledger learns from every auction you post from now on: how much sells, how fast, and the deposits you lose.|r", "")
    return out
  end
  local mStart = time({ year = tonumber(date("%Y")), month = tonumber(date("%m")), day = 1, hour = 0 })
  local function pct(rate) return rate and (math.floor(rate * 100 + 0.5) .. "%") or "-" end
  local function summary(label, recs)
    local s = A.Sum(recs)
    out[#out + 1] = header(label)
    out[#out + 1] = row("Auctions posted", s.posts .. (s.active > 0 and ("  |cff777777(" .. s.active .. " up now)|r") or ""))
    out[#out + 1] = row("Items posted / sold", s.qty .. " / " .. s.soldQty)
    out[#out + 1] = row("Sold |cff777777(share of the items in finished auctions)|r", pct(s.rate))
    out[#out + 1] = row("Sold / expired / cancelled", (s.sold or 0) .. " / " .. (s.expired or 0) .. " / " .. (s.cancelled or 0)
      .. (s.partly > 0 and ("  |cff777777(" .. s.partly .. " partly sold)|r") or ""))
    out[#out + 1] = row("Average time to sell", s.avgSecs and H.Span(s.avgSecs) or "-")
    out[#out + 1] = row("Earned, after the cut", ns.FormatMoney(s.net, true)
      .. (s.mail > 0 and ("  |cff777777(" .. ns.FormatMoney(s.mail, true) .. " of it waiting in the mail)|r") or ""))
    out[#out + 1] = row("Deposits lost" .. (s.fees > 0 and " and cancel fees" or ""), ns.FormatMoney(s.lost + s.fees))
  end
  summary("This month", A.List(who, mStart))
  summary("All time", all)
  local best = A.BestHours(all)
  out[#out + 1] = { header = true, left = "By auction length", cols = { false, "Auctions", "Sold", "Deposits lost" } }
  for _, b in ipairs(A.ByHours(all)) do
    local d = row(b.hours .. " hours" .. (best == b.hours and "  |cff40ff40works best for you|r" or ""), nil)
    d.cols = { false, tostring(b.sum.posts), pct(b.sum.rate), ns.FormatMoney(b.sum.lost + b.sum.fees, true) }
    out[#out + 1] = d
  end
  out[#out + 1] = { header = true, left = "By item |cff777777(most posted first; amounts are items)|r", cols = { "Posted", "Sold", "Sell time", "Lost" } }
  for i, e in ipairs(A.ByItem(all)) do
    if i > 60 then break end
    local s = e.sum
    local bh = A.BestHours(e.recs)
    local notes = {}
    if s.posts > 1 then notes[#notes + 1] = s.posts .. " auctions" end
    if bh then notes[#notes + 1] = "best: " .. bh .. "h" end
    local d = row((e.link or e.name or "?") .. (#notes > 0 and ("  |cff777777" .. table.concat(notes, ", ") .. "|r") or ""), nil,
      e.link and select(10, ns.GetItemInfo(e.link)) or nil, e.link)
    -- Sold: how many, and the share of what you posted (still-up auctions count as not sold yet).
    local sold = (s.soldQty > 0 or s.ended > 0) and (s.soldQty .. " |cff888888(" .. pct(s.qty > 0 and s.soldQty / s.qty or nil) .. ")|r") or "-"
    d.cols = { tostring(s.qty), sold, s.avgSecs and H.Span(s.avgSecs) or "-", ns.FormatMoney(s.lost + s.fees, true) }
    out[#out + 1] = d
  end
  return out
end

builders.Sales = function()
  if salesUI.mode == "auctions" then return auctionRows() end
  if salesUI.mode == "insights" then return insightRows() end
  local out = {}
  local monthStart = time({ year = tonumber(date("%Y")), month = tonumber(date("%m")), day = 1, hour = 0 })
  local function best(label, kind, since)
    local b = ns.Sales.Highest(kind, since)
    if b then
      local icon = b.link and select(10, ns.GetItemInfo(b.link))
      out[#out + 1] = row(label .. ": " .. (b.link or b.name) .. "  |cffaaaaaax" .. (b.qty or 1) .. "|r", ns.FormatMoney(b.gross), icon, b.link)
    else
      out[#out + 1] = row(label .. ": |cff888888none yet|r", "")
    end
  end
  out[#out + 1] = header("Highest sold item")
  best("Auction, this month", "auction", monthStart)
  best("Auction, all time", "auction")
  best("Vendor, all time", "vendor")
  out[#out + 1] = header("Sold this month, by item")
  local items = ns.Sales.ByItem(monthStart)
  if #items == 0 then out[#out + 1] = row("|cff888888Collect auction mail or sell to a vendor to see sales.|r", "") end
  for i = 1, math.min(#items, 80) do
    local r = items[i]
    local icon = r.link and select(10, ns.GetItemInfo(r.link))
    out[#out + 1] = row((r.link or r.name) .. "  |cffaaaaaax" .. r.qty .. "|r", ns.FormatMoney(r.gross), icon, r.link)
  end
  return out
end

---------------------------------------------------------------------------
-- Goals
---------------------------------------------------------------------------
local function perDay(copper) return ns.FormatMoney(copper, true) .. " per day" end

builders.Goals = function()
  local out = {}
  local list = ns.Goals.List()
  if #list == 0 then
    out[#out + 1] = header("Gold goals")
    out[#out + 1] = row("|cff888888No goals yet. Type a gold amount above, then press one of the Add buttons.|r", "")
    out[#out + 1] = row("|cff888888Days and the note are optional: 5000, 30 and Epic mount means reach 5,000g within 30 days for an epic mount.|r", "")
    return out
  end
  for _, d in ipairs(list) do
    local g = d.goal
    out[#out + 1] = header("Reach " .. ns.FormatMoney(g.target, true) .. "  |cff777777(" .. ns.Goals.ScopeLabel(g.scope) .. ")|r")
    if g.note then
      local n = row("|cff888888Note:|r  |cffe8b860" .. g.note .. "|r", "|cff777777click to change|r")
      n.onToggle = function() StaticPopup_Show("LEDGEROFAZEROTH_GOAL_NOTE", nil, nil, g.id) end
      out[#out + 1] = n
    end
    local bar = row(string.format("%d%%   %s of %s", math.floor(d.pct * 100), ns.FormatMoney(d.now, true), ns.FormatMoney(g.target, true)),
      d.done and "|cff66dd66Reached|r" or (ns.FormatMoney(d.left, true) .. " to go"))
    bar.bar, bar.barDone, bar.big = d.pct, d.done, true
    out[#out + 1] = bar
    if d.done then
      out[#out + 1] = row("Reached on", g.done and date("%Y-%m-%d", g.done) or "today")
    else
      if d.pace == nil then
        out[#out + 1] = row("Your pace", "|cff888888needs a day of history first|r")
      elseif d.pace <= 0 then
        out[#out + 1] = row("Your pace |cff777777(last " .. d.paceDays .. " days)|r", UI.SignedMoney(d.pace) .. " per day: no progress right now")
      else
        out[#out + 1] = row("Your pace |cff777777(last " .. d.paceDays .. " days)|r", "+" .. perDay(d.pace))
        out[#out + 1] = row("At this pace you get there in", ns.FormatDuration(d.eta) .. "  |cff777777(" .. date("%b %d", time() + d.eta) .. ")|r")
      end
      if g.deadline then
        if d.late then
          out[#out + 1] = row("Deadline", "|cffff6060passed on " .. date("%b %d", g.deadline) .. "|r")
        else
          local c = d.onTrack and "|cff66dd66" or "|cffff6060"
          out[#out + 1] = row("Deadline " .. date("%b %d", g.deadline) .. "  |cff777777(" .. math.ceil(d.daysLeft) .. " days left)|r",
            "needs " .. perDay(d.needPerDay) .. "  " .. c .. (d.onTrack and "on track" or "behind") .. "|r")
        end
      end
    end
    if not g.note then
      local an = row("|cff888888Add a note|r", "")
      an.onToggle = function() StaticPopup_Show("LEDGEROFAZEROTH_GOAL_NOTE", nil, nil, g.id) end
      out[#out + 1] = an
    end
    local rm = row("|cff888888Remove this goal|r", "")
    rm.onToggle = function() ns.Goals.Remove(g.id) end
    out[#out + 1] = rm
  end
  return out
end

---------------------------------------------------------------------------
-- Flips
---------------------------------------------------------------------------
builders.Flips = function()
  local out = {}
  local F = ns.Flips
  local monthStart = time({ year = tonumber(date("%Y")), month = tonumber(date("%m")), day = 1, hour = 0 })
  local all, month = F.Summary(), F.Summary(monthStart)
  out[#out + 1] = header("Flipping")
  out[#out + 1] = row("Profit this month |cff777777(" .. month.count .. " flips)|r", UI.SignedMoney(month.profit))
  out[#out + 1] = row("Profit all time |cff777777(" .. all.count .. " flips, " .. all.wins .. " with a profit)|r", UI.SignedMoney(all.profit))
  out[#out + 1] = row("Gold tied up in items not sold yet", ns.FormatMoney(all.open, true))
  local done = F.Done()
  out[#out + 1] = { header = true, left = "Completed flips", cols = { "Qty", "Bought", "Sold", "Profit" } }
  if #done == 0 then
    out[#out + 1] = row("|cff888888Buy an item on the auction house and sell it there again: the profit shows up here.|r", "")
    out[#out + 1] = row("|cff888888Buys are read when you take the item out of the Auction won mail, sales when you collect the gold.|r", "")
  end
  for i = 1, math.min(#done, 100) do
    local d = done[i]
    local link = d.link or (ns.Sales.Resolve(d.name)) or d.name
    local icon = d.link and select(10, ns.GetItemInfo(d.link))
    local r = row(date("%m-%d", d.t) .. "  " .. link, nil, icon, d.link)
    r.cols = { "x" .. d.qty, ns.FormatMoney(d.cost, true), ns.FormatMoney(d.sold, true), UI.SignedMoney(d.profit) }
    out[#out + 1] = r
  end
  local open = F.Open()
  out[#out + 1] = { header = true, left = "Bought, not sold yet |cff777777(click a row to drop it from the list)|r", cols = { false, false, "Qty", "Paid" } }
  if #open == 0 then out[#out + 1] = row("|cff888888Nothing waiting.|r", "") end
  for i = 1, math.min(#open, 100) do
    local o = open[i]
    local icon = o.link and select(10, ns.GetItemInfo(o.link))
    local r = row((o.link or o.name) .. "  |cff777777since " .. date("%m-%d", o.t) .. "|r", nil, icon, o.link)
    r.cols = { false, false, "x" .. o.qty, ns.FormatMoney(o.cost, true) }
    r.onToggle = function() ns.Flips.Forget(o.name) end
    out[#out + 1] = r
  end
  return out
end

local function farmRows(out, list)
  for i, f in ipairs(list) do
    local label = (i == 1 and f.qualifies and "|cffffd700★|r " or "") .. f.zone ..
      "  |cff777777" .. ns.FormatDuration(f.time) .. (f.qualifies and "" or ", too short") .. "|r"
    out[#out + 1] = row(label, ns.FormatMoney(f.gph) .. "/h")
  end
end

builders.Farms = function()
  local out = {}
  -- Farm session: click the row (or the button below) to start or stop.
  local fs = ns.Segments.Farm()
  if fs then
    local d = row("|cff66dd66Farm session running|r  " .. (fs.zone or "") .. (fs.paused and "  |cffff6060(" .. ns.Session.PauseText() .. ")|r" or "") ..
      "  |cff777777click to stop|r", ns.FormatDuration(fs.time) .. "   " .. ns.FormatMoney(fs.coin + fs.value, true) .. "   " .. ns.FormatMoney(fs.gph, true) .. "/h")
    d.notice, d.onToggle = true, function() ns.Segments.ToggleFarm() end
    out[#out + 1] = d
    local pct, text = ns.Tracker.TargetProgress(fs)
    local t = row(pct and ("Target: " .. text .. "  |cff777777click to change|r") or "|cff888888No target for this farm session. Click to set one: gold (200g) or time (45m).|r",
      pct and (math.floor(pct * 100) .. "%") or "")
    if pct then t.bar, t.barDone = pct, pct >= 1 end
    t.onToggle = function() StaticPopup_Show("LEDGEROFAZEROTH_FARM_TARGET") end
    out[#out + 1] = t
    if fs.guide then
      local g = ns.Guides.Get(fs.guide)
      out[#out + 1] = row("Guide: " .. (g and g.name or "?") .. "  |cff777777(stop the farm session to save your result)|r", "")
    end
  else
    local d = row("No farm session running. Click here to start one.", "")
    d.notice, d.onToggle = true, function() ns.Segments.ToggleFarm() end
    out[#out + 1] = d
    out[#out + 1] = row("|cff888888Only time and loot inside a farm session count toward the zones below, so questing and leveling stay out.|r", "")
  end
  out[#out + 1] = header("Zones by gold per hour |cff777777(" .. ns.CharLabel(ns.ViewKey()) .. ")|r")
  local mine = ns.Segments.FarmList(ns.ViewKey())
  if #mine == 0 then out[#out + 1] = row("|cff888888Run a farm session for a few minutes in a zone to see it here.|r", "") end
  farmRows(out, mine)
  out[#out + 1] = header("All characters |cff777777(used for best farm)|r")
  local all = ns.Segments.FarmList()
  if #all == 0 then out[#out + 1] = row("|cff888888Nothing yet.|r", "") end
  farmRows(out, all)
  -- Routes followed during farm sessions.
  local routes = {}
  for _, r in ipairs(ns.Routes.All()) do
    local st = ns.Routes.Stats(r)
    if st then routes[#routes + 1] = { r = r, st = st } end
  end
  if #ns.Routes.All() > 0 then
    out[#out + 1] = { header = true, left = "Routes |cff777777(while you follow one in a farm session)|r", cols = { false, "Laps", "Avg lap", "Gold / h" } }
    table.sort(routes, function(a, b) return a.st.gph > b.st.gph end)
    if #routes == 0 then out[#out + 1] = row("|cff888888Follow a route that shows on your map during a farm session: laps, lap times and gold per hour show up here.|r", "") end
    for _, e in ipairs(routes) do
      local d = row(e.r.name .. "  |cff777777" .. ns.Routes.MapName(e.r.map) .. ", " .. ns.FormatDuration(e.st.time) ..
        (e.st.bestLap and (", best lap " .. ns.FormatDuration(e.st.bestLap)) or "") .. "|r")
      d.cols = { false, tostring(e.st.laps), e.st.avgLap and ns.FormatDuration(e.st.avgLap) or "-", ns.FormatMoney(e.st.gph, true) }
      out[#out + 1] = d
    end
  end
  out[#out + 1] = { header = true, left = "Past farm sessions |cff777777(click one to make a guide from it)|r", cols = { false, "Time", "Gold + items", "Gold / h" } }
  local shown = 0
  for _, ps in ipairs(ns.db.farmSessions or {}) do
    if ps.char == ns.ViewKey() then
      shown = shown + 1
      local g = ps.guide and ns.Guides.Get(ps.guide)
      local d = row(date("%m-%d %H:%M", ps.t) .. "  " .. (ps.zone or "?") .. (g and ("  |cff777777guide: " .. g.name .. "|r") or "") ..
        ((ps.gathers or 0) > 0 and ("  |cff777777" .. ps.gathers .. " gathered|r") or ""))
      d.cols = { false, ns.FormatDuration(ps.duration), ns.FormatMoney(ps.coin + ps.value, true), ns.FormatMoney(ps.gph, true) }
      d.onToggle = function() ns.GuideEditor.FromFarm(ps) end
      out[#out + 1] = d
      if shown >= 20 then break end
    end
  end
  if shown == 0 then out[#out + 1] = row("|cff888888Farm sessions are saved here when you stop them.|r", "") end
  return out
end

-- Write or change the note on a gold goal (data = goal id). Empty clears it.
local function goalNoteBox(self) return self.editBox or self.EditBox end
StaticPopupDialogs["LEDGEROFAZEROTH_GOAL_NOTE"] = {
  text = "Note for this gold goal, e.g. Dual spec. Leave it empty to remove the note.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 40,
  OnShow = function(self)
    local goal = ns.Goals.Get(self.data)
    local b = goalNoteBox(self)
    if b then b:SetText(goal and goal.note or "") b:HighlightText() end
  end,
  OnAccept = function(self)
    local b = goalNoteBox(self)
    ns.Goals.SetNote(self.data, b and b:GetText() or "")
  end,
  EditBoxOnEnterPressed = function(self)
    local popup = self:GetParent()
    ns.Goals.SetNote(popup.data, self:GetText() or "")
    popup:Hide()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

StaticPopupDialogs["LEDGEROFAZEROTH_FARM_TARGET"] = {
  text = "Target for this farm session: gold (200 or 200g) or time (45m, 1h30m). Type off to clear it.",
  button1 = OKAY or "Okay", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 12,
  OnAccept = function(self)
    local b = self.editBox or self.EditBox
    local _, msg = ns.Tracker.SetFarmTarget(b and b:GetText() or "")
    ns.Print(msg)
    MW.Refresh()
  end,
  EditBoxOnEnterPressed = function(self)
    local _, msg = ns.Tracker.SetFarmTarget(self:GetText() or "")
    ns.Print(msg)
    self:GetParent():Hide()
    MW.Refresh()
  end,
  EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Guides (beta)
---------------------------------------------------------------------------
local guideOpen = {}
local guideUI = { search = "", fits = true }
MW.guideFilter = guideUI
MW.guideOpen = guideOpen

-- Long text cut into lines that fit a row.
local function wrap(text, width)
  local out = {}
  for para in ((text or "") .. "\n"):gmatch("(.-)\n") do
    local line = ""
    for word in para:gmatch("%S+") do
      if line ~= "" and #line + #word + 1 > width then out[#out + 1] = line line = word
      else line = (line == "" and word) or (line .. " " .. word) end
    end
    out[#out + 1] = line
  end
  while #out > 0 and out[#out] == "" do out[#out] = nil end
  return out
end

local function guideIcon(g)
  local id = g.items and g.items[1]
  local icon = id and select(10, ns.GetItemInfo(id))
  if icon then return icon end
  local PROF_ICONS = { Mining = "Interface\\Icons\\Trade_Mining", Herbalism = "Interface\\Icons\\Trade_Herbalism",
    Skinning = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", Fishing = "Interface\\Icons\\Trade_Fishing" }
  return PROF_ICONS[g.prof] or "Interface\\Icons\\INV_Misc_Map_01"
end

local function action(text, fn)
  local d = row("      " .. text, "")
  d.action, d.onToggle = true, fn
  return d
end

local function guideDetails(out, g, running)
  local G = ns.Guides
  local width = math.max(math.floor(((list and list.child:GetWidth() or 700) - 60) / 6.4), 40)
  local function line(text, right) out[#out + 1] = row("      " .. text, right or "") end
  -- What it is
  local text = g.text
  if g.starter then
    text = "Every known spawn point of " .. g.nodes[1] .. " in " .. g.zone .. " (" .. g.spawns .. "), with a route through all of them. " ..
      "Start it, follow the line on your map and minimap, and gather what is up. Nodes respawn while you go around, so keep looping."
  end
  for _, l in ipairs(wrap(text, width)) do line("|cffd8d8d8" .. l .. "|r") end
  local needs = {}
  if g.prof then needs[#needs + 1] = g.prof .. (g.skill and (" " .. g.skill) or "") end
  if g.levelMin or g.levelMax then needs[#needs + 1] = "level " .. (g.levelMin or 1) .. (g.levelMax and ("-" .. g.levelMax) or "+") end
  if g.faction then needs[#needs + 1] = g.faction end
  local lo, hi = G.MapLevels(g.map)
  local where = g.zone or (g.map and G.MapName(g.map))
  if where or #needs > 0 then
    line("|cff999999" .. (where and ("Zone: " .. where .. (lo and (" (level " .. lo .. "-" .. hi .. ")") or "") .. "   ") or "") ..
      (#needs > 0 and ("Needs: " .. table.concat(needs, ", ")) or "") .. (g.author and ("   By " .. g.author) or "") .. "|r")
  end
  local fits, why = G.Fits(g)
  if not fits then line("|cffff6060Not for this character yet: " .. why .. ".|r") end
  -- Measured
  local m = G.Measured(g)
  if m.mine then
    line("Your runs: " .. m.mine.runs .. ", " .. ns.FormatDuration(m.mine.time) ..
      ((m.mine.gathers or 0) > 0 and (", " .. m.mine.gathers .. " gathered") or ""), ns.FormatMoney(m.mineGPH or 0, true) .. "/h")
  end
  if m.others then
    line("Other players: " .. m.others.testers .. " sent results, " .. m.others.runs .. " runs, " .. ns.FormatDuration(m.others.time),
      ns.FormatMoney(m.othersGPH or 0, true) .. "/h")
  end
  if m.authorGPH then line("The author's run: " .. ns.FormatDuration(g.rate.time), ns.FormatMoney(m.authorGPH, true) .. "/h") end
  if not m.best then line("|cff888888Not measured yet. Start it and farm for a while: your result is saved when you stop.|r") end
  -- Route
  local r = G.RouteOf(g.id)
  if r then
    local yards = ns.Routes.Yards(r)
    local st = ns.Routes.Stats(r)
    line("Route: " .. ns.Routes.Points(r) .. " stops" .. (yards and (", " .. BreakUpLargeNumbers(math.floor(yards)) .. " yards") or "") ..
      (st and (", " .. st.laps .. " laps" .. (st.avgLap and (", " .. ns.FormatDuration(st.avgLap) .. " a lap") or "")) or ""),
      st and (ns.FormatMoney(st.gph, true) .. "/h on it") or "")
  elseif g.route or (g.map and g.nodes) then
    line("|cff999999Route: made when you start the guide.|r")
  end
  -- Items it is about, at today's prices
  for _, id in ipairs(g.items or {}) do
    local link = ns.Prices.LinkFor(id)
    local ir = itemRow(link, 1)
    ir.left = "      " .. ir.left:gsub("  |cffaaaaaax1|r", "  |cff777777each|r")
    out[#out + 1] = ir
  end
  -- What you can do
  if running then
    local d = action("|cff66dd66Stop this guide|r  |cff777777(saves your result)|r", function() G.Stop() end)
    out[#out + 1] = d
  else
    out[#out + 1] = action("Start this guide", function() G.Start(g.id) end)
  end
  if g.map and WorldMapFrame then
    out[#out + 1] = action("Show the zone on the world map", function()
      if not WorldMapFrame:IsShown() then if ToggleWorldMap then ToggleWorldMap() else WorldMapFrame:Show() end end
      if WorldMapFrame.SetMapID then pcall(WorldMapFrame.SetMapID, WorldMapFrame, g.map) end
    end)
  end
  if m.mine then out[#out + 1] = action("Send my result to the author  |cff777777(copy a line of text)|r", function() ns.GuideEditor.ShareResult(g.id) end) end
  if not g.starter then out[#out + 1] = action("Share this guide  |cff777777(copy a line of text)|r", function() ns.GuideEditor.Share(g) end) end
  if g.mine then out[#out + 1] = action("Change this guide", function() ns.GuideEditor.Open(g) end)
  else out[#out + 1] = action("Make my own copy to change", function() ns.GuideEditor.CopyOf(g) end) end
  for _, o in ipairs(G.Others(g.id)) do
    local d = row("      |cff888888Result " .. (o.at and date("%m-%d", o.at) or "") .. ": " .. ns.FormatDuration(o.t) .. ", " .. (o.runs or 1) .. " runs" ..
      (o.lv and (", level " .. o.lv) or "") .. "  (click to remove it)|r", ns.FormatMoney(G.PerHour({ time = o.t, coin = o.c, items = o.i }) or 0, true) .. "/h")
    d.onToggle = function() G.ForgetOther(g.id, o.k) end
    out[#out + 1] = d
  end
  if m.mine then out[#out + 1] = action("|cffff8080Forget my results|r", function()
    StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", "Forget your results for \"" .. g.name .. "\"?", nil, function() G.ClearMine(g.id) end)
  end) end
  if not g.starter then out[#out + 1] = action("|cffff8080Delete this guide|r", function()
    StaticPopup_Show("LEDGEROFAZEROTH_CONFIRM", "Delete the guide \"" .. g.name .. "\" and your results for it?", nil, function() G.Delete(g.id, true) end)
  end) end
end

local function guideRows(out, list_, runId)
  local G = ns.Guides
  local items = {}
  for _, g in ipairs(list_) do
    local fits = G.Fits(g)
    local hay = ((g.name or "") .. " " .. (g.zone or "")):lower()
    if (not guideUI.fits or fits or g.id == runId) and (guideUI.search == "" or hay:find(guideUI.search, 1, true)) then
      local m = G.Measured(g)
      local _, _, price = G.MainItem(g)
      items[#items + 1] = { g = g, m = m, price = price or 0, fits = fits }
    end
  end
  table.sort(items, function(a, b)
    if (a.m.best ~= nil) ~= (b.m.best ~= nil) then return a.m.best ~= nil end
    if a.m.best and b.m.best and a.m.best ~= b.m.best then return a.m.best > b.m.best end
    if a.price ~= b.price then return a.price > b.price end
    return a.g.name < b.g.name
  end)
  for _, e in ipairs(items) do
    local g, m = e.g, e.m
    local open = guideOpen[g.id]
    local running = g.id == runId
    local sub = {}
    if g.prof then sub[#sub + 1] = g.prof .. (g.skill and (" " .. g.skill) or "") end
    if g.spawns then sub[#sub + 1] = g.spawns .. " spawns" end
    if not g.starter and not g.mine then sub[#sub + 1] = "shared" end
    local d = row((open and minus() or plus()) .. (running and "|cff66dd66" or (e.fits and "" or "|cff999999")) .. g.name .. "|r" ..
      (#sub > 0 and ("  |cff777777" .. table.concat(sub, ", ") .. "|r") or "") .. (running and "  |cff66dd66running|r" or ""), nil, guideIcon(g))
    local who = m.from == "others" and " |cff6fa8dc*|r" or m.from == "author" and " |cff999999*|r" or ""
    d.cols = { false, false, e.price > 0 and ns.FormatMoney(e.price, true) or "-", m.best and (ns.FormatMoney(m.best, true) .. who) or "|cff777777-|r" }
    d.onToggle = function() guideOpen[g.id] = not open end
    out[#out + 1] = d
    if open then guideDetails(out, g, running) end
  end
  return #items
end

builders.Guides = function()
  local out, G = {}, ns.Guides
  local g, run = G.Running()
  if g and run.waiting then
    local d = row("|cffe8b860Ready:|r " .. g.name .. "  |cff777777the farm session starts when you get to " .. (g.zone or "the zone") .. "; click to cancel|r", "")
    d.notice, d.onToggle = true, function() G.Stop() end
    out[#out + 1] = d
  elseif g then
    local fs = ns.Segments.Farm()
    local d = row("|cff66dd66Running:|r " .. g.name .. "  |cff777777click to stop and save your result|r",
      fs and (ns.FormatDuration(fs.time) .. "   " .. ns.FormatMoney(fs.coin + fs.value, true) .. "   " .. ns.FormatMoney(fs.gph, true) .. "/h") or "")
    d.notice, d.onToggle = true, function() G.Stop() end
    out[#out + 1] = d
  else
    local d = row("Beta: pick a guide, press Start and farm. What you make is saved under the guide when you stop.", "")
    d.notice = true
    out[#out + 1] = d
  end
  local cols = { false, false, "Item price", "Gold / h" }
  out[#out + 1] = { header = true, left = "Your guides |cff777777(made by you or shared with you)|r", cols = cols }
  local own = G.Own()
  local n = guideRows(out, own, run and run.id)
  if #own == 0 then
    out[#out + 1] = row("|cff888888None yet. Make one from a farm session (Farms tab, click a past session), press New guide, or Import one.|r", "")
  elseif n == 0 then
    out[#out + 1] = row("|cff888888None match. Turn off \"Fits this character\" or clear the search to see all.|r", "")
  end
  out[#out + 1] = { header = true, left = "Starter gathering guides |cff777777(every known spawn of a node in a zone)|r", cols = cols }
  n = guideRows(out, G.Starters(), run and run.id)
  if n == 0 then
    out[#out + 1] = row(guideUI.fits and "|cff888888None fit this character: they are for Mining and Herbalism. Turn off \"Fits this character\" to see them all.|r"
      or "|cff888888None match the search.|r", "")
  end
  out[#out + 1] = row("|cff777777Gold / h is measured, at today's prices: white = your runs, |cff6fa8dcblue*|r|cff777777 = other players' results, grey* = the author's run.|r", "")
  return out
end

local runOpen = {}
builders.Runs = function()
  local out = {}
  local runs = ns.db.runs
  if #runs == 0 then
    out[#out + 1] = header("Dungeon, raid and PvP runs")
    out[#out + 1] = row("|cff888888No runs recorded yet. Runs shorter than a minute are not saved.|r", "")
    return out
  end
  out[#out + 1] = { header = true, left = "By instance", cols = { "Runs", "Avg time", "Avg value", "Gold / h" } }
  for _, a in ipairs(ns.Segments.RunSummary(ns.ViewKey())) do
    local d = row(a.name .. " |cff777777" .. (a.type or "") .. "|r", nil)
    d.cols = { tostring(a.runs), ns.FormatDuration(a.time / a.runs), ns.FormatMoney(a.value / a.runs, true), ns.FormatMoney(a.gph, true) }
    out[#out + 1] = d
  end
  out[#out + 1] = { header = true, left = "Run history |cff777777(click a run for loot per boss)|r", cols = { false, "Time", "Bosses", "Value" } }
  local shown = 0
  for i, r in ipairs(runs) do
    if r.char == ns.ViewKey() or (r.char == nil and not ns.IsViewingOther()) then
      shown = shown + 1
      local key = (r.startTime or i) .. (r.instance or "")
      local open = runOpen[key]
      local total = (r.coin or 0) + (r.value or 0)
      local d = row((open and minus() or plus()) .. (r.instance or "?") .. "  |cff777777" .. (r.startTime and date("%m-%d %H:%M", r.startTime) or "") ..
        ((r.difficulty and r.difficulty ~= "") and (", " .. r.difficulty) or "") .. "|r", nil)
      d.cols = { false, ns.FormatDuration(r.duration), tostring(#(r.bosses or {})), ns.FormatMoney(total) }
      d.onToggle = function() runOpen[key] = not open end
      out[#out + 1] = d
      if open then
        out[#out + 1] = row("      Looted gold / item value / XP", ns.FormatMoney(r.coin or 0) .. " / " .. ns.FormatMoney(r.value or 0) .. " / " .. BreakUpLargeNumbers(r.xp or 0))
        out[#out + 1] = row("      Gold per hour", ns.FormatMoney(ns.PerHour(total, r.duration), true) .. "/h")
        local inBoss = {}
        for _, name in ipairs(r.bosses or {}) do
          local b = r.bossLoot and r.bossLoot[name]
          local v = b and ns.Prices.ValueOfItems(b.items) or 0
          out[#out + 1] = row("      |cffffd700" .. name .. "|r" .. (b and b.at and ("  |cff777777killed at " .. ns.FormatDuration(b.at) .. "|r") or ""), ns.FormatMoney(v))
          if b then
            for _, it in ipairs(sortedItems(b.items)) do
              inBoss[ns.ItemIDFromLink(it.link) or 0] = (inBoss[ns.ItemIDFromLink(it.link) or 0] or 0) + it.qty
              local ir = itemRow(it.link, it.qty)
              ir.left = "          " .. ir.left
              out[#out + 1] = ir
            end
          end
        end
        -- Trash: everything not under a boss.
        local trash = {}
        for id, it in pairs(r.items or {}) do
          local q = it.qty - (inBoss[id] or 0)
          if q > 0 then trash[id] = { link = it.link, qty = q } end
        end
        local tv = ns.Prices.ValueOfItems(trash)
        out[#out + 1] = row("      |cffaaaaaaTrash and other loot|r", ns.FormatMoney(tv))
        for _, it in ipairs(sortedItems(trash)) do
          local ir = itemRow(it.link, it.qty)
          ir.left = "          " .. ir.left
          out[#out + 1] = ir
        end
      end
      if shown >= 60 then break end
    end
  end
  return out
end

builders.Gathering = function()
  local out = {}
  local ylds = ns.Gathering.Yields()
  if #ylds > 0 then
    out[#out + 1] = { header = true, left = "Value per gather |cff777777(what one node gives on average, at today's prices)|r", cols = { false, false, "Gathered", "Each" } }
    for _, y in ipairs(ylds) do
      local d = row(y.name .. " |cff777777" .. (y.kind or "") .. "|r")
      d.cols = { false, false, tostring(y.n), ns.FormatMoney(y.value, true) }
      out[#out + 1] = d
    end
  end
  out[#out + 1] = header("Node spawns found (spots / times gathered)")
  local nodes = ns.Gathering.NodeCounts()
  if #nodes == 0 then out[#out + 1] = row("|cff888888Mine, pick herbs or fish to start mapping.|r", "") end
  local lastZone
  for _, n in ipairs(nodes) do
    if n.zone ~= lastZone then out[#out + 1] = row("|cffffd700" .. n.zone .. "|r", "") lastZone = n.zone end
    out[#out + 1] = row("   " .. n.name .. " |cff777777" .. n.kind .. "|r", n.spots .. " / " .. n.visits)
  end
  out[#out + 1] = header("Skinning by zone and creature type")
  for zone, types in pairs(ns.db.skinning) do
    out[#out + 1] = row("|cffffd700" .. zone .. "|r", "")
    for ctype, mobs in pairs(types) do
      for mob, rec in pairs(mobs) do
        out[#out + 1] = row("   " .. mob .. " |cff777777" .. ctype .. ", " .. rec.count .. " skinned|r",
          ns.FormatMoney(ns.Prices.ValueOfItems(rec.items) / math.max(rec.count, 1)) .. " each")
        for _, it in ipairs(sortedItems(rec.items)) do
          out[#out + 1] = itemRow(it.link, it.qty)
          out[#out].left = "      " .. out[#out].left
        end
      end
    end
  end
  return out
end

-- Crafting tab state: search text, profession filter, collapsed groups.
local craft = { search = "", profession = "All", onlyGood = false, allChars = false, collapsed = {} }
MW.craftFilter = craft

local function showPerHour() return ns.db.settings.craftShowPerHour end
-- Columns fill from the right; with "Per hour" hidden the first slot is empty.
local function craftHeaderCols()
  if showPerHour() then return { "Time", "Per hour", "Extra", "Verdict" } end
  return { false, "Time", "Extra", "Verdict" }
end

local function craftMatches(e)
  if craft.profession ~= "All" and (e.profession or "Other") ~= craft.profession then return false end
  if craft.onlyGood and e.verdict ~= "craft" then return false end
  if craft.search ~= "" then
    local name = (ns.GetItemInfo(e.outLink)) or e.name or ""
    local hay = (name .. " " .. (e.name or "")):lower()
    if not hay:find(craft.search, 1, true) then return false end
  end
  return true
end

local function craftCols(e, secs, gain)
  local perHour = e.gph > 0 and (ns.FormatMoney(e.gph, true) .. "/h") or "|cff777777-|r"
  local timeText = secs and ns.FormatDuration(secs) or (string.format("%.1fs", e.secs) .. (e.measured and "" or "|cff777777*|r"))
  timeText = "|cffaaaaaa" .. timeText .. "|r"
  if not showPerHour() then return { false, timeText, UI.SignedMoney(gain or e.gain), ns.Crafting.VERDICT[e.verdict] } end
  return { timeText, perHour, UI.SignedMoney(gain or e.gain), ns.Crafting.VERDICT[e.verdict] }
end

local function names(keys, except)
  local t = {}
  for _, k in ipairs(keys or {}) do if k ~= except then t[#t + 1] = ns.CharLabel(k) end end
  return table.concat(t, ", ")
end

builders.Crafting = function()
  local C, out = ns.Crafting, {}
  local all = C.List(craft.allChars and "*" or nil)
  -- Professions for the filter chips.
  local profs, seen = {}, {}
  for _, e in ipairs(all) do
    local p = e.profession or "Other"
    if not seen[p] then seen[p] = true profs[#profs + 1] = p end
  end
  table.sort(profs)
  MW.SetCraftProfessions(profs)

  local bench, from = C.Benchmark()
  if bench then
    out[#out + 1] = row("Crafting must beat |cff777777(" .. from .. ")|r", ns.FormatMoney(bench, true) .. "/h")
  else
    out[#out + 1] = { notice = true, icon = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
      left = "|cffffc040No farming gold per hour to compare with yet.|r |cffffffffFarm for 10 minutes, or set a target in Options > Tracking.|r", right = "" }
  end
  out[#out + 1] = { big = true, right = "",
    left = "|cffffd040*|r cast time until measured    |cffff6060!|r a mat has no price    Values are after the " ..
      ((ns.db.settings.ahNeutral and 15) or 5) .. "% auction house cut" }
  local s = C.session
  if s.crafts > 0 then
    out[#out + 1] = row(s.crafts .. " crafts this session |cff777777(" .. ns.FormatDuration(s.secs) .. ")|r",
      UI.SignedMoney(s.gain) .. " |cff777777vs raw" .. (showPerHour() and (", " .. ns.FormatMoney(s.secs > 0 and s.gain * 3600 / s.secs or 0, true) .. "/h") or "") .. "|r")
  end
  -- Profession cooldowns of every character.
  local cds = ns.Cooldowns and ns.Cooldowns.List() or {}
  if #cds > 0 then
    local open = not craft.collapsed.__cooldowns
    out[#out + 1] = { header = true, toggle = "__cooldowns",
      left = (open and minus() or plus()) .. "Cooldowns |cff777777(" .. #cds .. ", all characters)|r" }
    if open then
      for _, e in ipairs(cds) do out[#out + 1] = row(e.name .. " |cff6fa8dc" .. ns.CharLabel(e.key) .. "|r", ns.Cooldowns.LeftText(e.left)) end
    end
  end
  -- Who has which profession (every character the addon knows).
  if craft.allChars then
    out[#out + 1] = header("Your characters' professions")
    local any = false
    local keys = {}
    for k, c in pairs(ns.db.chars) do if not c.legacy then keys[#keys + 1] = k end end
    table.sort(keys)
    for _, k in ipairs(keys) do
      local c, t = ns.db.chars[k], {}
      for _, p in ipairs(c.professions or {}) do
        t[#t + 1] = p.name .. ((p.level and p.max) and (" |cff777777" .. p.level .. "/" .. p.max .. "|r") or "")
      end
      if #t > 0 then any = true out[#out + 1] = row(ns.CharLabel(k), table.concat(t, ", ")) end
    end
    if not any then out[#out + 1] = row("|cff888888Log in on each character once to see its professions.|r", "") end
  end
  if #all == 0 then
    out[#out + 1] = row(craft.allChars and "|cff888888Open a profession window on a character to load its recipes.|r"
      or "|cff888888Open a profession window on this character to load its recipes. Use \"All characters\" to see your alts' crafts.|r", "")
    return out
  end

  local list = {}
  for _, e in ipairs(all) do if craftMatches(e) then list[#list + 1] = e end end
  if #list == 0 then
    out[#out + 1] = row("|cff888888No crafts match.|r", "")
    return out
  end

  -- Ready from your bags (worth crafting only).
  local bags = {}
  for _, e in ipairs(list) do if e.canMake > 0 and e.verdict ~= "raw" then bags[#bags + 1] = e end end
  if #bags > 0 then
    local key = "__bags"
    local open = not craft.collapsed[key]
    out[#out + 1] = { header = true, left = (open and minus() or plus()) .. "Ready from your bags |cff777777(" .. #bags .. ")|r",
      cols = craftHeaderCols(), toggle = key }
    if open then
      table.sort(bags, function(a, b) return a.batchGain > b.batchGain end)
      for _, e in ipairs(bags) do
        local d = row(e.outLink .. " |cffaaaaaax" .. e.canMake .. "|r", nil, select(10, ns.GetItemInfo(e.outLink)), e.outLink)
        d.cols = craftCols(e, e.batchSecs, e.batchGain)
        out[#out + 1] = d
      end
    end
  end

  -- One group per profession.
  local groups, order = {}, {}
  for _, e in ipairs(list) do
    local p = e.profession or "Other"
    if not groups[p] then groups[p] = {} order[#order + 1] = p end
    table.insert(groups[p], e)
  end
  table.sort(order)
  for _, p in ipairs(order) do
    local g = groups[p]
    local good = 0
    for _, e in ipairs(g) do if e.verdict == "craft" then good = good + 1 end end
    local open = not craft.collapsed[p] or craft.search ~= ""
    -- Who can craft these: everyone with the profession; on a recipe line
    -- only when not all of them know it.
    local who = C.WhoHas(p)
    local whoText = craft.allChars and names(who) or names(who, ns.ViewKey())
    whoText = whoText ~= "" and ((craft.allChars and " |cff6fa8dc" or " |cff777777also: |cff6fa8dc") .. whoText .. "|r") or ""
    out[#out + 1] = { header = true, cols = craftHeaderCols(), toggle = p,
      left = (open and minus() or plus()) .. p .. " |cff777777(" .. #g .. " recipes, " .. good .. " worth crafting)|r" .. whoText }
    if open then
      for _, e in ipairs(g) do
        local by = (craft.allChars and e.knownBy and #e.knownBy < #who) and ("  |cff6fa8dc" .. names(e.knownBy) .. "|r") or ""
        local d = row(e.outLink .. (e.missingPrice and " |cffff6060!|r" or "") .. by, nil, select(10, ns.GetItemInfo(e.outLink)), e.outLink)
        d.cols = craftCols(e)
        out[#out + 1] = d
      end
    end
  end
  return out
end

---------------------------------------------------------------------------
-- Frame construction
---------------------------------------------------------------------------
local rows = {}

local function getRow(i)
  if rows[i] then return rows[i] end
  local r = CreateFrame("Button", nil, list.child)
  r:SetHeight(ROW_H)
  r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
  r:SetPoint("RIGHT", list.child, "RIGHT", 0, 0)
  r.bg = r:CreateTexture(nil, "BACKGROUND")
  r.bg:SetAllPoints()
  r.bg:SetTexture("Interface\\Buttons\\WHITE8x8")
  -- Progress fill (gold goals).
  r.prog = r:CreateTexture(nil, "BORDER")
  r.prog:SetTexture("Interface\\Buttons\\WHITE8x8")
  r.prog:SetPoint("TOPLEFT", 0, -2)
  r.prog:SetPoint("BOTTOMLEFT", 0, 2)
  r.prog:Hide()
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(16, 16)
  r.icon:SetPoint("LEFT", 10, 0)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  r.left = UI.W.Text(r, 12)
  r.right = UI.W.Text(r, 12, 0.92, 0.92, 0.92, "RIGHT")
  r.right:SetPoint("RIGHT", -10, 0)
  r.left:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
  -- Optional right-aligned columns (Crafting tab).
  r.cols = {}
  local COL_W = { 46, 70, 70, 80 }
  local x = -10
  for c = 4, 1, -1 do
    local fs = UI.W.Text(r, 11, 0.92, 0.92, 0.92, "RIGHT")
    fs:SetWidth(COL_W[c])
    fs:SetPoint("RIGHT", x, 0)
    x = x - COL_W[c] - 8
    r.cols[c] = fs
  end
  r:SetScript("OnEnter", function(self)
    if not self.data or self.data.header then return end
    local c = UI.colors.bgHover
    self.bg:SetVertexColor(c[1], c[2], c[3], c[4])
    if self.data.link then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink(self.data.link)
      GameTooltip:Show()
    end
  end)
  r:SetScript("OnLeave", function(self)
    self.bg:SetVertexColor(unpack(self.baseColor or { 0, 0, 0, 0 }))
    GameTooltip:Hide()
  end)
  r:SetScript("OnClick", function(self)
    if self.data and self.data.link and IsAltKeyDown and IsAltKeyDown() and ns.Tracker then
      local id = ns.ItemIDFromLink(self.data.link)
      if id then
        local on = ns.Tracker.Toggle(id)
        if on ~= nil then ns.Print((on and "Watching " or "Stopped watching ") .. self.data.link .. (on and " on the HUD bar." or ".")) end
      end
      MW.Refresh()
      return
    end
    if self.data and self.data.onToggle then
      self.data.onToggle()
      MW.Refresh()
      return
    end
    if self.data and self.data.toggle then
      craft.collapsed[self.data.toggle] = not craft.collapsed[self.data.toggle]
      MW.Refresh()
      return
    end
    if self.data and self.data.link and IsModifiedClick("CHATLINK") then ChatEdit_InsertLink(self.data.link) end
  end)
  rows[i] = r
  return r
end

-- The rows run to the right edge, in line with the cards. The scrollbar
-- only shows, and only takes its room, when the list is longer than the
-- window.
local function fitList(contentHeight)
  -- Worked out from the window size: the list's own height is not known
  -- yet on the first frame.
  local space = (win:GetHeight() or HEIGHT) - (MW.listTop or TOP) - FOOT - 6
  local overflow = contentHeight > space + 1
  local room = overflow and 22 or 0
  list:SetPoint("BOTTOMRIGHT", -(RIGHT + room), FOOT + 6)
  list.child:SetWidth(math.max((win:GetWidth() or WIDTH) - LEFT - RIGHT - room, 1))
  local bar = list.ScrollBar
  if type(bar) == "table" and bar.SetShown then bar:SetShown(overflow) end
  if not overflow then list:SetVerticalScroll(0) end
end

local function render()
  if not win or not win:IsShown() then return end
  local data = builders[activeTab]()
  if win.pause then win.pause.text:SetText(ns.Session.paused and "Resume" or "Pause") end
  if win.farm then
    local on = ns.Segments.Farming()
    win.farm.text:SetText(on and "Stop farm session" or "Start farm session")
    local A = UI.W.ACCENT
    if on then win.farm:SetBackdropBorderColor(0.4, 0.87, 0.4, 0.9) else win.farm:SetBackdropBorderColor(A[1], A[2], A[3], 0.8) end
  end
  local stripe = 0
  for i, d in ipairs(data) do
    local r = getRow(i)
    r.data = d
    r:Show()
    local A = UI.W.ACCENT
    if d.header then
      -- Section header: accent text on a slightly lighter band.
      UI.W.Font(r.left, 12)
      r.left:SetTextColor(A[1], A[2], A[3])
      r.left:SetPoint("LEFT", 10, 0)
      r.icon:Hide()
      r.baseColor = { 1, 1, 1, 0.07 }
      stripe = 0
    else
      stripe = stripe + 1
      UI.W.Font(r.left, (d.notice or d.big) and 13 or 12)
      if d.notice or d.action then r.left:SetTextColor(A[1], A[2], A[3]) else r.left:SetTextColor(0.92, 0.92, 0.92) end
      if d.icon then
        r.icon:SetTexture(d.icon) r.icon:Show()
        r.left:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
      else
        r.icon:Hide()
        r.left:SetPoint("LEFT", 12, 0)
      end
      r.baseColor = d.notice and { 1, 0.65, 0.1, 0.16 } or (stripe % 2 == 1) and { 1, 1, 1, 0.035 } or { 1, 1, 1, 0.02 }
    end
    r.bg:SetVertexColor(unpack(r.baseColor))
    if d.bar then
      local A = UI.W.ACCENT
      local width = (list.child:GetWidth() or 0)
      r.prog:SetWidth(math.max(width * math.min(math.max(d.bar, 0), 1), 1))
      if d.barDone then r.prog:SetVertexColor(0.4, 0.87, 0.4, 0.3) else r.prog:SetVertexColor(A[1], A[2], A[3], 0.3) end
      r.prog:Show()
    else
      r.prog:Hide()
    end
    r.left:SetText(d.left or "")
    r.right:SetText(d.right or "")
    if d.cols then
      local first
      for c = 1, 4 do
        if d.cols[c] then
          r.cols[c]:SetText(d.cols[c])
          if d.header then r.cols[c]:SetTextColor(0.62, 0.62, 0.66) else r.cols[c]:SetTextColor(0.92, 0.92, 0.92) end
          r.cols[c]:Show()
          first = first or r.cols[c]
        else
          r.cols[c]:Hide()
        end
      end
      r.left:SetPoint("RIGHT", first or r.right, "LEFT", -8, 0)
    else
      for c = 1, 4 do r.cols[c]:Hide() end
      r.left:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
    end
  end
  for i = #data + 1, #rows do rows[i]:Hide() end
  list.child:SetHeight(math.max(#data * ROW_H, 1))
  fitList(#data * ROW_H)

  if win.charPick and win.charPick.Refresh then win.charPick.Refresh() end
  -- Stat cards
  local S = ns.Session
  local today, week, month = ns.Ledger.Totals("day"), ns.Ledger.Totals("week"), ns.Ledger.Totals("month")
  cards[1].value:SetText(ns.FormatMoney(S.GoldPerHour(), true) .. "/h")
  cards[2].value:SetText(UI.SignedMoney(today.net))
  cards[3].value:SetText(UI.SignedMoney(week.net))
  cards[4].value:SetText(UI.SignedMoney(month.net))
  cards[5].value:SetText(UI.SignedMoney(ns.Ledger.Totals("all").net))
end
MW.Refresh = render

local function selectTab(name)
  activeTab = name
  for _, t in ipairs(tabs) do
    local on = t.name == name
    t.sel:SetShown(on)
    t.bar:SetShown(on)
    t.text:SetTextColor(on and 1 or 0.82, on and 1 or 0.82, on and 1 or 0.84)
  end
  if win.title then
    win.title:SetText(name)
    win.subtitle:SetText(NAV[name] and NAV[name][2] or "")
  end
  local isCraft = name == "Crafting"
  if MW.toolbar then MW.toolbar:SetShown(isCraft) end
  local tbH = MW.toolbarH or 26
  local isWealth = name == "Wealth"
  local isItems = name == "Items"
  if MW.chart then MW.chart:SetShown(isWealth) end
  local isGoals = name == "Goals"
  local isGuides = name == "Guides"
  local isSales = name == "Sales"
  if MW.itemBar then MW.itemBar:SetShown(isItems) end
  if MW.salesBar then MW.salesBar:SetShown(isSales) end
  if MW.goalBar then MW.goalBar:SetShown(isGoals) end
  if MW.guideBar then MW.guideBar:SetShown(isGuides) end
  MW.listTop = TOP + (isCraft and (tbH + 8) or isWealth and (120 + 8) or (isItems or isGoals or isGuides or isSales) and (26 + 8) or 0)
  list:SetPoint("TOPLEFT", LEFT, -MW.listTop)
  list:SetVerticalScroll(0)
  render()
end

-- A toggle chip for the bars above a list.
local function paintChip(c, on)
  local W = UI.W
  if on then
    c:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
    c:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
    c.text:SetTextColor(1, 0.9, 0.7)
  else
    c:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
    c:SetBackdropBorderColor(1, 1, 1, 0.14)
    c.text:SetTextColor(0.75, 0.75, 0.75)
  end
end
local function barChip(parent, label, onClick)
  local W = UI.W
  local c = CreateFrame("Button", nil, parent)
  c:SetHeight(26)
  W.Box(c, 0.6)
  c.text = W.Text(c, 11, 0.75, 0.75, 0.75, "CENTER")
  c.text:SetPoint("CENTER")
  c.text:SetText(label)
  c:SetWidth(math.max((tonumber((c.text:GetStringWidth())) or 60) + 22, 60))
  c:SetScript("OnClick", onClick)
  paintChip(c, false)
  return c
end

local function build()
  win = CreateFrame("Frame", "LedgerOfAzerothWindow", UIParent, "BackdropTemplate")
  local W = UI.W
  local size = ns.db.winSize
  win:SetSize(math.max(size and size[1] or WIDTH, MIN_W), math.max(size and size[2] or HEIGHT, MIN_H))
  win:SetFrameStrata("HIGH")
  win:SetToplevel(true)
  W.Box(win, 0.97)
  win:SetBackdropColor(0.055, 0.055, 0.065, 0.97)
  win:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.35)
  UI.MakeMovable(win, "winPos")
  UI.RestorePos(win, "winPos", { "CENTER", "CENTER", 0, 40 })
  tinsert(UISpecialFrames, "LedgerOfAzerothWindow") -- Escape closes it

  -- Sidebar: logo, then one button per tab.
  local side = W.Flat(win, "BACKGROUND", 0.03, 0.03, 0.04, 0.85)
  side:SetPoint("TOPLEFT", 1, -1)
  side:SetPoint("BOTTOMLEFT", 1, 1)
  side:SetWidth(SIDEBAR)
  local sideLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  sideLine:SetWidth(1)
  sideLine:SetPoint("TOPLEFT", SIDEBAR, -1)
  sideLine:SetPoint("BOTTOMLEFT", SIDEBAR, 1)
  local logo = win:CreateTexture(nil, "ARTWORK")
  logo:SetSize(40, 40)
  logo:SetPoint("TOPLEFT", 16, -16)
  logo:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  local l1 = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  l1:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -2)
  l1:SetText("Ledger of")
  local l2 = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  l2:SetPoint("TOPLEFT", l1, "BOTTOMLEFT", 0, -2)
  l2:SetText("Azeroth")
  local sideTop = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  sideTop:SetHeight(1)
  sideTop:SetPoint("TOPLEFT", 1, -72)
  sideTop:SetWidth(SIDEBAR - 1)

  tabs = {}
  for i, name in ipairs(TAB_ORDER) do
    local b = CreateFrame("Button", nil, win)
    b.name = name
    b:SetSize(SIDEBAR - 1, 30)
    b:SetPoint("TOPLEFT", 1, -80 - (i - 1) * 31)
    b.sel = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.06) b.sel:SetAllPoints()
    b.hl = W.Flat(b, "BACKGROUND", 1, 1, 1, 0.03) b.hl:SetAllPoints() b.hl:Hide()
    b.bar = W.Flat(b, "ARTWORK", W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 1)
    b.bar:SetWidth(3) b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT")
    local ic = b:CreateTexture(nil, "ARTWORK")
    ic:SetSize(18, 18)
    ic:SetPoint("LEFT", 20, 0)
    ic:SetTexture(NAV[name][1])
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ic:SetDesaturated(true)
    ic:SetAlpha(0.85)
    b.text = W.Text(b, 13)
    b.text:SetPoint("LEFT", ic, "RIGHT", 12, 0)
    b.text:SetText(name)
    if name == "Guides" then
      local beta = W.Text(b, 9, 0.6, 0.6, 0.65)
      beta:SetPoint("LEFT", b.text, "RIGHT", 6, 0)
      beta:SetText("BETA")
    end
    b:SetScript("OnEnter", function(self) self.hl:Show() end)
    b:SetScript("OnLeave", function(self) self.hl:Hide() end)
    b:SetScript("OnClick", function() selectTab(name) end)
    tabs[i] = b
  end
  local version = ns.VERSION
  local ver = W.Text(win, 10, 0.5, 0.5, 0.55)
  ver:SetPoint("BOTTOMLEFT", 16, 12)
  ver:SetText("v" .. (version or "?"))

  -- Header: tab name, what the tab shows, and the window controls.
  win.title = W.Text(win, 24, 1, 1, 1)
  win.title:SetPoint("TOPLEFT", SIDEBAR + 20, -20)
  win.subtitle = W.Text(win, 12, 0.7, 0.7, 0.74)
  win.subtitle:SetPoint("TOPLEFT", win.title, "BOTTOMLEFT", 1, -6)
  local headLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  headLine:SetHeight(1)
  headLine:SetPoint("TOPLEFT", SIDEBAR + 1, -78)
  headLine:SetPoint("TOPRIGHT", -1, -78)

  local close = W.Button(win, 30, "X", function() win:Hide() end)
  close:SetPoint("TOPRIGHT", -14, -14)
  local gear = W.Button(win, 84, "Options", function() ns.Options.Open() end)
  gear:SetPoint("RIGHT", close, "LEFT", -6, 0)

  -- Which character's data the window shows.
  win.charPick = W.Dropdown(win, 200, ns.Data.Characters(), function() return ns.ViewKey() end, function(v)
    ns.db.settings.viewChar = (v ~= ns.charKey) and v or nil
    MW.Refresh()
  end)
  win.charPick:SetHeight(30)
  win.charPick:SetPoint("RIGHT", gear, "LEFT", -6, 0)
  win.charPick:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine("Character", 1, 0.82, 0)
    GameTooltip:AddLine("Every tab shows this character's data. Account totals and best farm cover all characters.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  win.charPick:SetScript("OnLeave", GameTooltip_Hide)

  -- Stat cards
  cards = {}
  local labels = { "Gold / hour", "Today", "This week", "This month", "Lifetime" }
  for i, label in ipairs(labels) do
    local c = CreateFrame("Frame", nil, win, "BackdropTemplate")
    c:SetHeight(48)
    W.Box(c, 0.5)
    c:SetBackdropColor(1, 1, 1, 0.03)
    c:SetBackdropBorderColor(1, 1, 1, 0.08)
    c.label = W.Text(c, 10, 0.62, 0.62, 0.66)
    c.label:SetPoint("TOPLEFT", 10, -8)
    c.label:SetText(label:upper())
    c.value = W.Text(c, 14, 1, 1, 1)
    c.value:SetPoint("BOTTOMLEFT", 10, 8)
    c.value:SetPoint("RIGHT", -6, 0)
    cards[i] = c
  end

  -- List
  list = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
  list:SetPoint("TOPLEFT", LEFT, -TOP)
  list:SetPoint("BOTTOMRIGHT", -RIGHT, FOOT + 6)
  list.child = CreateFrame("Frame", nil, list)
  list.child:SetSize(win:GetWidth() - LEFT - RIGHT, 1)
  list:SetScrollChild(list.child)

  -- Wealth chart: account net worth per day (gold + items), last 30 days.
  local chart = CreateFrame("Frame", nil, win, "BackdropTemplate")
  chart:SetPoint("TOPLEFT", LEFT, -TOP)
  chart:SetPoint("TOPRIGHT", -RIGHT, -TOP)
  chart:SetHeight(120)
  UI.W.Box(chart, 0.5)
  chart:SetBackdropColor(1, 1, 1, 0.02)
  chart:SetBackdropBorderColor(1, 1, 1, 0.08)
  chart:Hide()
  chart.bars = {}
  chart.label = UI.W.Text(chart, 10, 0.62, 0.62, 0.66)
  chart.label:SetPoint("TOPLEFT", 8, -6)
  chart.label:SetText("NET WORTH, LAST 30 DAYS  |cffffd700gold|r + |cff6fa8dcitems|r")
  chart.maxText = UI.W.Text(chart, 10, 0.62, 0.62, 0.66, "RIGHT")
  chart.maxText:SetPoint("TOPRIGHT", -8, -6)
  MW.chart = chart
  function MW.DrawChart()
    local h = ns.Wealth.History(30)
    local max = 1
    for _, d in ipairs(h) do if d.worth > max then max = d.worth end end
    chart.maxText:SetText("max " .. ns.FormatMoney(max, true))
    local w = (chart:GetWidth() or 600) - 16
    local bw = w / #h
    local top, height = 22, 120 - 22 - 8
    for i, d in ipairs(h) do
      local b = chart.bars[i]
      if not b then
        b = CreateFrame("Frame", nil, chart)
        b.items = b:CreateTexture(nil, "ARTWORK") b.items:SetTexture("Interface\\Buttons\\WHITE8x8")
        b.gold = b:CreateTexture(nil, "ARTWORK") b.gold:SetTexture("Interface\\Buttons\\WHITE8x8")
        b.items:SetVertexColor(0.44, 0.66, 0.86, 0.8)
        b.gold:SetVertexColor(1, 0.82, 0, 0.85)
        b:SetScript("OnEnter", function(self)
          local dd = self.day
          GameTooltip:SetOwner(self, "ANCHOR_TOP")
          GameTooltip:AddLine(dd.key, 1, 0.82, 0)
          GameTooltip:AddDoubleLine("Gold", ns.FormatMoney(dd.gold), 1, 1, 1)
          GameTooltip:AddDoubleLine("Items", ns.FormatMoney(dd.worth - dd.gold), 1, 1, 1)
          GameTooltip:AddDoubleLine("Net worth", ns.FormatMoney(dd.worth), 1, 1, 1)
          GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        chart.bars[i] = b
      end
      b.day = d
      b:ClearAllPoints()
      b:SetPoint("BOTTOMLEFT", 8 + (i - 1) * bw, 8)
      b:SetSize(math.max(bw - 2, 1), height)
      local gh = math.max(height * d.gold / max, d.gold > 0 and 1 or 0)
      local ih = math.max(height * (d.worth - d.gold) / max, 0)
      b.gold:ClearAllPoints() b.gold:SetPoint("BOTTOMLEFT") b.gold:SetPoint("BOTTOMRIGHT") b.gold:SetHeight(math.max(gh, 0.01))
      b.items:ClearAllPoints() b.items:SetPoint("BOTTOMLEFT", b.gold, "TOPLEFT") b.items:SetPoint("BOTTOMRIGHT", b.gold, "TOPRIGHT") b.items:SetHeight(math.max(ih, 0.01))
      b.gold:SetShown(gh > 0) b.items:SetShown(ih > 0)
    end
  end

  -- Items tab: one search box.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.itemBar = bar
    local box = CreateFrame("EditBox", nil, bar)
    box:SetSize(280, 26)
    box:SetPoint("LEFT", 0, 0)
    UI.W.Box(box)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    local hint = UI.Text(box, "GameFontDisableSmall")
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText("Search items on all characters")
    box:SetScript("OnTextChanged", function(self)
      local t = self:GetText() or ""
      hint:SetShown(t == "")
      itemSearch = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
      render()
    end)
    box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    -- Sell list: what to sell where, for all characters or the one you view.
    local sellChip, mineChip
    local function paint()
      paintChip(sellChip, sellUI.on)
      paintChip(mineChip, sellUI.mine)
      mineChip:SetShown(sellUI.on)
      hint:SetText(sellUI.on and "Filter the sell list" or "Search items on all characters")
    end
    sellChip = barChip(bar, "Sell list", function() sellUI.on = not sellUI.on paint() render() end)
    sellChip:SetPoint("LEFT", box, "RIGHT", 8, 0)
    mineChip = barChip(bar, "This character only", function() sellUI.mine = not sellUI.mine paint() render() end)
    mineChip:SetPoint("LEFT", sellChip, "RIGHT", 6, 0)
    MW.SetSellList = function(on) sellUI.on = on and true or false paint() end
    paint()
  end

  -- Sales tab: sales, your auctions, insights.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.salesBar = bar
    local chips, prev = {}, nil
    local function paint() for mode, c in pairs(chips) do paintChip(c, salesUI.mode == mode) end end
    for _, m in ipairs({ { "sales", "Sales" }, { "auctions", "Your auctions" }, { "insights", "Insights" } }) do
      local c = barChip(bar, m[2], function() salesUI.mode = m[1] paint() list:SetVerticalScroll(0) render() end)
      if prev then c:SetPoint("LEFT", prev, "RIGHT", 6, 0) else c:SetPoint("LEFT", 0, 0) end
      chips[m[1]], prev = c, c
    end
    MW.SetSalesMode = function(mode) if chips[mode] then salesUI.mode = mode paint() end end
    paint()
  end

  -- Goals tab: gold amount, optional days, optional note, and two Add buttons.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.goalBar = bar
    local function input(width, hintText, anchor, isText)
      local box = CreateFrame("EditBox", nil, bar)
      box:SetSize(width, 26)
      if anchor then box:SetPoint("LEFT", anchor, "RIGHT", 6, 0) else box:SetPoint("LEFT", 0, 0) end
      W.Box(box)
      box:SetFontObject(GameFontHighlightSmall)
      box:SetTextInsets(8, 8, 0, 0)
      box:SetAutoFocus(false)
      if not isText and box.SetNumeric then box:SetNumeric(true) end
      if box.SetMaxLetters then box:SetMaxLetters(isText and ns.Goals.NOTE_LETTERS or 9) end
      local hint = W.Text(box, 11, 0.5, 0.5, 0.55)
      hint:SetPoint("LEFT", 8, 0)
      hint:SetPoint("RIGHT", -8, 0) -- cut with ... when the box is narrow
      hint:SetText(hintText)
      box:SetScript("OnTextChanged", function(self) hint:SetShown((self:GetText() or "") == "") end)
      box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
      box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
      box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
      box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
      return box
    end
    local amount = input(130, "Gold, e.g. 5000")
    local days = input(100, "Days (optional)", amount)
    local note = input(180, "Note (optional), e.g. Dual spec", days, true)
    MW.goalInputs = { amount = amount, days = days, note = note }
    local function add(scope)
      local n = tonumber(amount:GetText() or "")
      if not n or n <= 0 then ns.Print("Type the gold amount for the goal first.") return end
      ns.Goals.Add(n, scope, tonumber(days:GetText() or ""), note:GetText())
      amount:SetText("") days:SetText("") note:SetText("")
      amount:ClearFocus() days:ClearFocus() note:ClearFocus()
      render()
    end
    MW.AddGoal = add
    local all = W.Button(bar, 160, "Add for all characters", function() add("account") end, true)
    all:SetHeight(26)
    all:SetPoint("LEFT", note, "RIGHT", 6, 0)
    local mine = W.Button(bar, 160, "Add for this character", function() add(ns.charKey) end)
    mine:SetHeight(26)
    mine:SetPoint("LEFT", all, "RIGHT", 6, 0)
    -- The five controls share the row, so they always fit the window: the
    -- buttons fit their labels, the number boxes take a fixed share and the
    -- note gets the rest.
    function MW.LayoutGoalBar()
      local avail = (win:GetWidth() or WIDTH) - LEFT - RIGHT - 4 * 6
      local label = math.max(tonumber((all.text:GetStringWidth())) or 0, tonumber((mine.text:GetStringWidth())) or 0)
      local bw = math.floor(math.min(math.max(label + 24, 150), 190))
      local aw = math.floor(math.min(math.max(avail * 0.17, 90), 160))
      local dw = math.floor(math.min(math.max(avail * 0.13, 80), 120))
      local nw = math.floor(math.min(math.max(avail - aw - dw - 2 * bw, 80), 360))
      amount:SetWidth(aw) days:SetWidth(dw) note:SetWidth(nw) all:SetWidth(bw) mine:SetWidth(bw)
    end
    MW.LayoutGoalBar()
  end

  -- Guides tab: search, "fits this character", New guide, Import.
  do
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", LEFT, -TOP)
    bar:SetPoint("TOPRIGHT", -RIGHT, -TOP)
    bar:SetHeight(26)
    bar:Hide()
    MW.guideBar = bar
    local box = CreateFrame("EditBox", nil, bar)
    box:SetSize(220, 26)
    box:SetPoint("LEFT", 0, 0)
    W.Box(box)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    local hint = W.Text(box, 11, 0.5, 0.5, 0.55)
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText("Search guides or zones")
    box:SetScript("OnTextChanged", function(self)
      local t = self:GetText() or ""
      hint:SetShown(t == "")
      guideUI.search = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
      render()
    end)
    box:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
    box:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)
    local fits = CreateFrame("Button", nil, bar)
    fits:SetHeight(26)
    W.Box(fits, 0.6)
    fits.text = W.Text(fits, 11, 0.75, 0.75, 0.75, "CENTER")
    fits.text:SetPoint("CENTER")
    fits.text:SetText("Fits this character")
    fits:SetWidth((fits.text:GetStringWidth() or 100) + 22)
    fits:SetPoint("LEFT", box, "RIGHT", 8, 0)
    local function paint()
      if guideUI.fits then
        fits:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
        fits:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
        fits.text:SetTextColor(1, 0.9, 0.7)
      else
        fits:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
        fits:SetBackdropBorderColor(1, 1, 1, 0.14)
        fits.text:SetTextColor(0.75, 0.75, 0.75)
      end
    end
    fits:SetScript("OnClick", function() guideUI.fits = not guideUI.fits paint() render() end)
    paint()
    local import = W.Button(bar, 90, "Import", function() ns.GuideEditor.Import() end)
    import:SetHeight(26)
    import:SetPoint("RIGHT", 0, 0)
    local new = W.Button(bar, 110, "New guide", function()
      local map = C_Map and C_Map.GetBestMapForUnit and ns.Safe(C_Map.GetBestMapForUnit("player"))
      ns.GuideEditor.Open({ kind = "farm", map = map })
    end, true)
    new:SetHeight(26)
    new:SetPoint("RIGHT", import, "LEFT", -6, 0)
  end

  -- Crafting toolbar: search box, profession chips, "worth crafting" chip.
  local tb = CreateFrame("Frame", nil, win)
  tb:SetPoint("TOPLEFT", LEFT, -TOP)
  tb:SetPoint("TOPRIGHT", -RIGHT, -TOP)
  tb:SetHeight(26)
  tb:Hide()
  MW.toolbar = tb
  local search = CreateFrame("EditBox", nil, tb)
  search:SetSize(170, 26)
  search:SetPoint("LEFT", 0, 0)
  W.Box(search)
  search:SetFontObject(GameFontHighlightSmall)
  search:SetTextInsets(22, 8, 0, 0)
  search:SetAutoFocus(false)
  local mag = search:CreateTexture(nil, "OVERLAY")
  mag:SetSize(12, 12)
  mag:SetPoint("LEFT", 6, 0)
  mag:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
  mag:SetVertexColor(0.7, 0.7, 0.7)
  local hintText = UI.Text(search, "GameFontDisableSmall")
  hintText:SetPoint("LEFT", 22, 0)
  hintText:SetText("Search crafts")
  search:SetScript("OnTextChanged", function(self)
    local t = self:GetText() or ""
    hintText:SetShown(t == "")
    craft.search = t:lower():gsub("^%s+", ""):gsub("%s+$", "")
    render()
  end)
  search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  search:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.9) end)
  search:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(1, 1, 1, 0.14) end)

  local chips, chipKey = {}, nil
  local function styleChip(c, on)
    if on then
      c:SetBackdropColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.22)
      c:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.8)
      c.text:SetTextColor(1, 0.9, 0.7)
    else
      c:SetBackdropColor(0.07, 0.07, 0.08, 0.6)
      c:SetBackdropBorderColor(1, 1, 1, 0.14)
      c.text:SetTextColor(0.75, 0.75, 0.75)
    end
  end
  local function chip(label, onClick)
    local c = CreateFrame("Button", nil, tb)
    c:SetHeight(26)
    W.Box(c, 0.6)
    c.text = W.Text(c, 11, 0.75, 0.75, 0.75, "CENTER")
    c.text:SetPoint("CENTER")
    c.text:SetText(label)
    c:SetWidth(math.max((c.text:GetStringWidth() or 40) + 18, 40))
    c:SetScript("OnClick", onClick)
    return c
  end
  local good = chip("Worth crafting", function(self)
    craft.onlyGood = not craft.onlyGood
    styleChip(self, craft.onlyGood)
    render()
  end)
  styleChip(good, false)
  local everyone = chip("All characters", function(self)
    craft.allChars = not craft.allChars
    styleChip(self, craft.allChars)
    render()
  end)
  styleChip(everyone, false)

  -- Flow layout: search box, then chips; wrap to a new line when full.
  local function layoutToolbar()
    local width = win:GetWidth() - LEFT - RIGHT
    local items = { search }
    for _, c in ipairs(chips) do items[#items + 1] = c end
    items[#items + 1] = good
    items[#items + 1] = everyone
    local x, y = 0, 0
    for i, f in ipairs(items) do
      local w = f:GetWidth()
      if i > 1 and x + w > width then x, y = 0, y - 30 end
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", tb, "TOPLEFT", x, y)
      x = x + w + (i == 1 and 8 or 4)
    end
    MW.toolbarH = -y + 26
    tb:SetHeight(MW.toolbarH)
    if activeTab == "Crafting" then MW.listTop = TOP + MW.toolbarH + 8 list:SetPoint("TOPLEFT", LEFT, -MW.listTop) end
  end
  MW.LayoutToolbar = layoutToolbar

  function MW.SetCraftProfessions(profs)
    local key = table.concat(profs, "|")
    if key == chipKey then
      for _, c in ipairs(chips) do styleChip(c, c.value == craft.profession) end
      return
    end
    chipKey = key
    for _, c in ipairs(chips) do c:Hide() end
    wipe(chips)
    local values = { "All" }
    for _, p in ipairs(profs) do values[#values + 1] = p end
    local prev
    for _, v in ipairs(values) do
      local c = chip(v, function(self) craft.profession = self.value render() end)
      c.value = v
      prev = c
      chips[#chips + 1] = c
    end
    local known = {}
    for _, p in ipairs(profs) do known[p] = true end
    if craft.profession ~= "All" and not known[craft.profession] then craft.profession = "All" end
    for _, c in ipairs(chips) do styleChip(c, c.value == craft.profession) end
    layoutToolbar()
  end

  -- Footer
  local footLine = W.Flat(win, "BORDER", 1, 1, 1, 0.08)
  footLine:SetHeight(1)
  footLine:SetPoint("BOTTOMLEFT", SIDEBAR + 1, FOOT)
  footLine:SetPoint("BOTTOMRIGHT", -1, FOOT)
  local reset = W.Button(win, 120, "New session", function() ns.Session.Reset() render() end)
  reset:SetPoint("BOTTOMLEFT", LEFT, 13)
  local pause = W.Button(win, 100, "Pause", function() ns.Session.TogglePause() render() end)
  pause:SetPoint("LEFT", reset, "RIGHT", 6, 0)
  win.pause = pause
  -- Only time inside a farm session counts toward the Farms tab.
  local farm = W.Button(win, 160, "Start farm session", function() ns.Segments.ToggleFarm() render() end, true)
  farm:SetPoint("LEFT", pause, "RIGHT", 6, 0)
  win.farm = farm
  farm:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Farm session", 1, 0.82, 0)
    GameTooltip:AddLine("Start one when you begin farming and stop it when you are done. Only that time and loot count toward your farms and best farm, so questing and leveling stay out of it.", 1, 1, 1, true)
    GameTooltip:AddLine("Your normal session keeps running either way.", 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
  end)
  farm:HookScript("OnLeave", GameTooltip_Hide)
  local hint = W.Text(win, 11, 0.5, 0.5, 0.55, "RIGHT")
  local prices = {}
  if ns.Prices.HasTSM() then prices[#prices + 1] = "TSM" end
  if ns.Prices.HasAuctionator() then prices[#prices + 1] = "Auctionator" end
  hint:SetText((#prices > 0 and ("Prices: " .. table.concat(prices, ", ")) or "Prices: vendor only") .. "   /loa help")

  -- Resizing: drag the bottom-right corner.
  local function layoutCards()
    local cardW = (win:GetWidth() - LEFT - RIGHT - (#cards - 1) * 8) / #cards
    for i, c in ipairs(cards) do
      c:SetWidth(cardW)
      c:ClearAllPoints()
      c:SetPoint("TOPLEFT", LEFT + (i - 1) * (cardW + 8), -88)
    end
  end
  win:SetResizable(true)
  if win.SetResizeBounds then win:SetResizeBounds(MIN_W, MIN_H, 1600, 1200)
  elseif win.SetMinResize then win:SetMinResize(MIN_W, MIN_H) win:SetMaxResize(1600, 1200) end
  local grip = CreateFrame("Button", nil, win)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    win:StopMovingOrSizing()
    ns.db.winSize = { math.floor(win:GetWidth() + 0.5), math.floor(win:GetHeight() + 0.5) }
    local point, _, rel, x, y = win:GetPoint()
    ns.db.winPos = { point, rel, x, y }
    render()
  end)
  grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Drag to resize", 1, 0.82, 0)
    GameTooltip:AddLine("Right-click to reset the size", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", GameTooltip_Hide)
  grip:RegisterForClicks("RightButtonUp")
  grip:SetScript("OnClick", function()
    ns.db.winSize = nil
    win:SetSize(WIDTH, HEIGHT)
  end)
  win:SetScript("OnSizeChanged", function()
    layoutCards()
    fitList(list.child:GetHeight() or 0)
    MW.LayoutGoalBar()
    layoutToolbar()
  end)
  layoutCards()
  layoutToolbar()
  hint:ClearAllPoints()
  hint:SetPoint("BOTTOMRIGHT", -26, 22)

  win:SetScript("OnShow", render)
  win:Hide()
  selectTab(activeTab)
end

function MW.Toggle()
  if not win then build() end
  win:SetShown(not win:IsShown())
end

function MW.Show(tab)
  if not win then build() end
  win:Show()
  if tab then selectTab(tab) end
end

-- Keep the window live without rebuilding on every event.
local dirty = false
local function markDirty() dirty = true end
for _, msg in ipairs({ "MONEY", "LOOT_ITEM", "XP", "SESSION_RESET", "SEGMENT_END", "SALE", "CRAFTED", "CRAFTING_UPDATED", "STATS_IMPORTED", "PVP_MATCH", "WEALTH", "SESSION_PAUSE", "INVENTORY", "COOLDOWNS", "GOALS", "FLIPS", "FARM_SESSION", "GUIDES", "TRACKER", "FARM_TARGET", "AUCTIONS", "SELLLIST", "TRENDS" }) do ns:Listen(msg, markDirty) end
ns:Listen("READY", function()
  C_Timer.NewTicker(1, function()
    if win and win:IsShown() and (dirty or activeTab == "Session") then dirty = false render() end
  end)
end)
