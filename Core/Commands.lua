local _, ns = ...

SLASH_LEDGEROFAZEROTH1 = "/loa"
SLASH_LEDGEROFAZEROTH2 = "/ledger"
local function run(msg)
  local cmd, arg = (msg or ""):match("^(%S*)%s*(.-)$")
  cmd = cmd:lower()
  local s = ns.db.settings
  if cmd == "" then
    ns.MainWindow.Toggle()
  elseif cmd == "options" or cmd == "config" or cmd == "settings" then
    ns.Options.Open()
  elseif cmd == "backup" then
    ns.Backup.Show()
  elseif cmd == "restore" then
    ns.Backup.ShowRestore()
  elseif cmd == "datasize" or cmd == "sizes" then
    if arg == "clear" then ns.Backup.ClearDev() else ns.Backup.ShowSizes() end
  elseif cmd == "undo" then
    ns.Undo.Undo()
  elseif cmd == "quiet" then
    local a = arg:lower()
    if a == "off" or a == "0" then ns.Sound.QuietFor(0)
    elseif a == "dungeons" or a == "instances" then s.quietInstances = not s.quietInstances
    elseif a == "" and (s.quietUntil or 0) > ns.Time() then ns.Sound.QuietFor(0)
    else ns.Sound.QuietFor(tonumber(a) or 30) end
    ns.Print(ns.Sound.QuietText())
  elseif cmd == "yesterday" then
    ns.Comfort.LoginSummary(true)
  elseif cmd == "ignore" then
    if arg == "" then
      local n = 0
      for id in pairs(s.ignoreItems or {}) do n = n + 1 print("  " .. (select(2, ns.GetItemInfo(id)) or ns.db.itemNamesById[id] or ("item " .. id))) end
      ns.Print(n .. " items ignored in loot value. /loa ignore <item link> adds or removes one.")
    else
      local id = ns.ItemIDFromLink(arg) or tonumber(arg)
      if id then
        ns.SetIgnored(id, not ns.IsIgnored(id))
        ns.Print((ns.IsIgnored(id) and "Ignored in loot value: " or "Counted in loot value again: ") .. arg)
        ns.SafeRefresh()
      else
        ns.Print("Usage: /loa ignore <item link>  (Shift-click an item into the chat box)")
      end
    end
  elseif cmd == "minimap" then
    s.minimapButton = not s.minimapButton
    ns.MinimapButton.Update()
  elseif cmd == "hud" and (arg == "edit" or arg == "widgets") then
    ns.HUD.OpenEditor()
  elseif cmd == "hud" then
    ns.SetHUDShown(not s.hud)
  elseif cmd == "pins" then
    local kinds = { mining = "Mining", herbs = "Herbalism", herbalism = "Herbalism", fishing = "Fishing", chests = "Container" }
    if arg == "world" then s.pinsWorld = not s.pinsWorld ns.Print("World map pins:", s.pinsWorld and "on" or "off")
    elseif arg == "minimap" then s.pinsMinimap = not s.pinsMinimap ns.Print("Minimap pins:", s.pinsMinimap and "on" or "off")
    elseif arg:match("^size") then
      local n = tonumber(arg:match("(%d+)"))
      if n and n >= 4 and n <= 32 then s.pinSizeWorld, s.pinSizeMinimap = n, n ns.Print("Pin size:", n)
      else ns.Print("Usage: /loa pins size 4-32 (now " .. s.pinSizeWorld .. ")") end
    elseif arg:match("^alpha") then
      local n = tonumber(arg:match("([%d%.]+)"))
      if n and n > 1 then n = n / 100 end
      if n and n >= 0.1 and n <= 1 then s.pinAlpha = n ns.Print("Pin opacity:", math.floor(n * 100) .. "%")
      else ns.Print("Usage: /loa pins alpha 10-100 (now " .. math.floor(s.pinAlpha * 100) .. ")") end
    elseif arg == "auto" then
      s.pinsOnlyMyProfessions = not s.pinsOnlyMyProfessions
      ns.Print("Only show pins for my gathering professions:", s.pinsOnlyMyProfessions and "on" or "off")
    elseif arg == "known" then s.seedNodes = not s.seedNodes ns.Print("Known spawn points:", s.seedNodes and "on" or "off")
    elseif kinds[arg] then
      local k = kinds[arg]
      s.pinFilter[k] = s.pinFilter[k] == false
      ns.Print(k, "pins:", s.pinFilter[k] and "on" or "off")
    else ns.Print("Usage: /loa pins world | minimap | auto | known | mining | herbs | fishing | chests") end
    ns.Pins.Refresh()
  elseif cmd == "pause" then
    ns.Print(ns.Session.TogglePause() and "Session paused." or "Session resumed.")
  elseif cmd == "reset" and (arg == "ui" or arg == "windows" or arg == "window" or arg == "positions") then
    ns.Print(ns.UI.ResetPositions() .. " windows are back where they started.")
  elseif cmd == "reset" then
    ns.Session.Reset()
    ns.Print("New session started. (/loa reset ui puts the windows back.)")
  elseif cmd == "trim" then
    ns.Data.AskTrim(math.max(30, tonumber(arg) or 365))
  elseif cmd == "chat" then
    ns.Chat.Command(arg)
  elseif cmd == "log" then
    ns.Chat.ShowLog()
  elseif cmd == "back" then
    ns.MainWindow.Show()
    ns.MainWindow.Back()
  elseif cmd == "price" and (arg == "auto" or arg == "tsm" or arg == "auctionator" or arg == "vendor") then
    s.priceSource = arg
    ns.Print("Price source:", arg)
  elseif cmd == "tsmprice" and arg ~= "" then
    s.tsmPriceString = arg
    ns.Print("TSM price string:", arg)
  elseif cmd == "stats" and arg == "import" then
    local ok, n = ns.Stats.Import()
    ns.Print(ok and ("Imported " .. n .. " statistics.") or "Statistics are not available on this client.")
  elseif cmd == "bankalt" then
    local sub, name = arg:match("^(%S*)%s*(.-)$")
    if sub == "add" and name ~= "" then
      ns.SetBankAlt(name, true) ns.Print(name, "is now a bank alt. Gold to and from it counts as a transfer.")
    elseif sub == "remove" and name ~= "" then
      ns.SetBankAlt(name, false) ns.Print(name, "is no longer a bank alt.")
    else
      local names = {}
      for _, n in pairs(s.bankAlts) do names[#names + 1] = n end
      ns.Print("Bank alts:", #names > 0 and table.concat(names, ", ") or "none", "  (/loa bankalt add | remove <name>)")
    end
  elseif cmd == "mail" then
    ns.MailPanel.Toggle()
  elseif cmd == "pricealert" or cmd == "alertprice" then
    ns.Upkeep.Command(arg)
  elseif cmd == "collect" then
    ns.Upkeep.CollectMail()
  elseif cmd == "note" or cmd == "notes" then
    ns.MapNotes.Command(arg)
  elseif cmd == "arrow" or cmd == "way" then
    ns.Arrow.Command(arg)
  elseif cmd == "map" then
    ns.MainWindow.Show("Map")
  elseif cmd == "path" or cmd == "paths" or cmd == "patrol" then
    ns.MapLayers.Command(cmd == "patrol" and arg ~= "" and ("start patrol " .. arg) or arg)
  elseif cmd == "routes" or cmd == "route" or cmd == "nodes" then
    ns.RoutePanel.Open()
  elseif cmd == "welcome" then
    ns.ShowWelcome()
  elseif cmd == "news" or cmd == "whatsnew" or cmd == "changelog" then
    ns.Options.Open("news")
  elseif cmd == "theme" or cmd == "themes" or cmd == "appearance" then
    local T = ns.Theme
    local want = (arg or ""):lower():gsub("%s+", "")
    if want == "" then
      ns.Options.Open("appearance")
    else
      for _, tp in ipairs(T.TEMPLATES) do
        if tp.id == want or tp.theme.name:lower():gsub("%s+", "") == want then
          T.Use(tp.id, true)
          ns.Print("Theme: " .. tp.theme.name .. ".")
          return
        end
      end
      local names = {}
      for _, tp in ipairs(T.TEMPLATES) do names[#names + 1] = tp.id end
      ns.Print("Themes: " .. table.concat(names, ", ") .. ".")
    end
  elseif cmd == "card" or cmd == "share" then
    ns.ShareCard.Toggle(arg ~= "" and arg or nil)
  elseif cmd == "search" or cmd == "find" then
    ns.Search.Open(arg ~= "" and arg or nil)
  elseif cmd == "selftest" then
    ns.SelfTest.Show()
  elseif cmd == "datadump" or cmd == "dump" then
    ns.DataDump.Show(arg)
  elseif cmd == "simulate" or cmd == "sim" then
    ns.Sim.Show(arg ~= "" and arg or nil)
  elseif cmd == "shot" or cmd == "picture" then
    ns.AutoTest.Shot()
  elseif cmd == "autotest" or cmd == "layoutcheck" then
    if arg == "tour" then ns.AutoTest.Tour()
    elseif arg == "shots" or arg == "shots all" then ns.AutoTest.Shots(arg == "shots all")
    else ns.AutoTest.Run(arg == "all") end
  elseif cmd == "record" or cmd == "guiderecord" then
    ns.GuideTools.Command(arg)
  elseif cmd == "guidecheck" or cmd == "checkguide" then
    ns.GuideTools.CheckCommand(arg)
  elseif cmd == "playtest" then
    ns.GuideTools.Playtest(arg)
  elseif cmd == "findings" or cmd == "summary" then
    ns.Dev.Findings()
  elseif cmd == "speed" or cmd == "perf" then
    ns.Perf.Command(arg)
  elseif cmd == "recordevents" or cmd == "recevents" then
    ns.Replay.Command("record", arg)
  elseif cmd == "replay" then
    ns.Replay.Command("replay", arg)
  elseif cmd == "pretend" then
    ns.Sandbox.Pretend(arg)
  elseif cmd == "fakeplayer" or cmd == "netcheck" then
    ns.Net.Command(arg)
  elseif cmd == "testall" or cmd == "runall" then
    ns.Dev.TestAll()
  elseif cmd == "demo" then
    if arg == "off" then ns.Sandbox.Leave() else ns.Demo.Show(tonumber(arg)) end
  elseif cmd == "fresh" or cmd == "newplayer" then
    if arg == "off" then ns.Sandbox.Leave() else ns.Sandbox.Fresh() end
  elseif cmd == "real" or cmd == "sandbox" then
    if not ns.Sandbox.Leave() then ns.Print("You are already looking at your real data.") end
  elseif cmd == "time" or cmd == "timemachine" then
    ns.Sandbox.TimeTravel(arg)
  elseif cmd == "where" then
    if arg == "list" then ns.Dev.ShowPlaces() else ns.Dev.Where(arg) end
  elseif cmd == "events" or cmd == "watch" then
    ns.Dev.Events(arg)
  elseif cmd == "point" or cmd == "problem" then
    if arg == "list" then ns.Dev.ShowProblems() else ns.Dev.Point() end
  elseif cmd == "doctor" then
    ns.Doctor.Show(arg == "fix" or arg == "repair")
  elseif cmd == "lab" or cmd == "test" or cmd == "testlab" then
    ns.TestLab.Toggle()
  elseif cmd == "debug" or cmd == "bug" or cmd == "bugreport" then
    ns.Debug.Show()
  elseif cmd == "char" then
    if arg == "" or arg == "me" then s.viewChar = nil ns.Print("Showing your own data.")
    else
      local found
      for key in pairs(ns.db.chars) do if key:lower():find(arg:lower(), 1, true) == 1 then found = key end end
      if found then s.viewChar = (found ~= ns.charKey) and found or nil ns.Print("Showing data for", found)
      else ns.Print("No character starts with", arg) end
    end
    if ns.MainWindow then ns.MainWindow.Refresh() end
  elseif cmd == "craftgph" and tonumber(arg) then
    s.craftBenchmark, s.craftCustomGPH = "custom", tonumber(arg)
    ns.Print("Crafting must beat", arg .. "g per hour.")
  elseif cmd == "goal" then
    -- /loa goal 5000 [days] [me] [note], e.g. /loa goal 50g me Note: Dual spec
    local amount, rest = arg:match("^(%d+)[gG]?%s*(.*)$")
    if not amount then
      ns.Print("Use /loa goal <gold> [days] [me] [note]. Example: /loa goal 5000 30 Epic mount sets an account goal of 5,000g within 30 days with the note Epic mount; add me for this character only.")
    else
      local days, me
      while true do
        local word, after = rest:match("^(%S+)%s*(.*)$")
        if word and not days and word:match("^%d+$") then days, rest = tonumber(word), after
        elseif word and not me and word:lower() == "me" then me, rest = true, after
        else break end
      end
      local note = rest:gsub("^[Nn][Oo][Tt][Ee]:?%s*", "")
      local goal = ns.Goals.Add(tonumber(amount), me and ns.charKey or "account", days, note)
      local msg = ns.FormatMoney(tonumber(amount) * 10000, true) .. " " .. (me and "on this character" or "across all characters")
        .. (days and (" within " .. days .. " days") or "") .. "."
      if goal and goal.note then msg = msg .. "  Note: " .. goal.note end
      ns.Print("Gold goal added:", msg)
      if ns.MainWindow then ns.MainWindow.Show("Goals") end
    end
  elseif cmd == "export" then
    ns.Export.Show(arg)
  elseif cmd == "farm" then
    ns.Segments.ToggleFarm()
    if ns.MainWindow and ns.MainWindow.Refresh then ns.MainWindow.Refresh() end
  elseif cmd == "guides" or cmd == "guide" then
    local sub = arg:lower()
    if sub == "stop" then
      if not ns.Guides.Stop() and not ns.Guides.Running() then ns.Print("No guide is running.") end
    elseif sub == "import" then
      ns.GuideEditor.Import()
    else
      ns.MainWindow.Show("Guides")
    end
  elseif cmd == "track" then
    -- /loa track <item link or ID> [how many]
    if arg == "" then
      local list = ns.Tracker.List()
      if #list == 0 then ns.Print("You watch no items. Use /loa track <item> [how many], or Alt-click an item in the ledger window.") end
      for _, e in ipairs(list) do
        ns.Print(ns.Prices.LinkFor(e.id), ns.Tracker.Count(e.id) .. (e.target and ("/" .. e.target) or ""))
      end
    else
      local id = ns.ItemIDFromLink(arg) or tonumber(arg:match("^(%d+)"))
      local target = tonumber(arg:match("|h|r%s+(%d+)%s*$") or arg:match("^%d+%s+(%d+)%s*$") or "")
      if not id then ns.Print("Use /loa track <item link or item ID> [how many]. Shift-click an item to put its link in chat.")
      else
        ns.Tracker.Add(id, target)
        ns.Print("Watching", ns.Prices.LinkFor(id), target and ("(target " .. target .. ")") or "", "on the HUD bar.")
      end
    end
  elseif cmd == "untrack" then
    if arg == "all" then ns.Tracker.Clear() ns.Print("Stopped watching all items.")
    else
      local id = ns.ItemIDFromLink(arg) or tonumber(arg:match("^(%d+)"))
      if id then ns.Tracker.Remove(id) ns.Print("Stopped watching", ns.Prices.LinkFor(id) .. ".")
      else ns.Print("Use /loa untrack <item link or item ID>, or /loa untrack all.") end
    end
  elseif cmd == "target" then
    local _, msg = ns.Tracker.SetFarmTarget(arg)
    ns.Print(msg)
  elseif cmd == "sell" and ns.MainWindow then
    ns.MainWindow.Show("Items")
    if ns.MainWindow.SetSellList then ns.MainWindow.SetSellList(true) ns.MainWindow.Refresh() end
  elseif (cmd == "auctions" or cmd == "insights") and ns.MainWindow then
    ns.MainWindow.Show("Sales")
    if ns.MainWindow.SetSalesMode then ns.MainWindow.SetSalesMode(cmd) ns.MainWindow.Refresh() end
  elseif cmd == "farmmin" and tonumber(arg) then
    s.minFarmMinutes = tonumber(arg)
    ns.Print("Farms need at least", arg, "minutes to rank.")
  elseif ns.MainWindow and (cmd == "loot" or cmd == "profit" or cmd == "sales" or cmd == "farms" or cmd == "runs" or cmd == "gathering" or cmd == "crafting" or cmd == "stats" or cmd == "combat" or cmd == "wealth" or cmd == "goals" or cmd == "flips" or cmd == "items" or cmd == "session"
      or cmd == "reputation" or cmd == "characters" or cmd == "leveling") then
    ns.MainWindow.Show(cmd:sub(1, 1):upper() .. cmd:sub(2))
  elseif (cmd == "wish" or cmd == "wishlist") and arg ~= "" and ns.WishList then
    ns.WishList.AddText(arg)
  elseif ns.MainWindow and (cmd == "rep" or cmd == "alts" or cmd == "chars" or cmd == "wish" or cmd == "wishlist" or cmd == "xp" or cmd == "field" or cmd == "world") then
    local map = { field = "Field notes", world = "Field notes", rep = "Reputation", alts = "Characters", chars = "Characters", wish = "Wish list", wishlist = "Wish list", xp = "Leveling" }
    ns.MainWindow.Show(map[cmd])
  else
    ns.Print("Commands:")
    print("  /loa  - open or close the window")
    print("  /loa loot | profit | stats | sales | farms | runs | gathering | crafting | combat | wealth  - open a tab")
    print("  /loa rep | alts | leveling | wish  - reputation, your characters, leveling, gear wish list")
    print("  /loa wish <item>  - put an item on your wish list (or Ctrl+Alt-click it)")
    print("  /loa stats import  - re-read your character statistics from WoW")
    print("  /loa options  - open the options panel")
    print("  /loa minimap  - show or hide the minimap button")
    print("  /loa hud  - show or hide the gold-per-hour bar")
    print("  /loa pins world | minimap | auto | known | mining | herbs | fishing | chests  - turn node pins on or off")
    print("  /loa pins size <4-32> | alpha <10-100>  - pin size and opacity")
    print("  /loa pause | reset  - pause or restart the session")
    print("  /loa undo  - undo the last delete")
    print("  /loa backup | restore  - all your Ledger data as one line of text, and read it back")
    print("  /loa datasize  - how big each kind of record is")
    print("  /loa quiet [minutes | off | dungeons]  - mute alert pop-ups, sounds and speech for a while")
    print("  /loa ignore [item]  - list ignored items, or ignore an item in loot value")
    print("  /loa yesterday  - what you made yesterday")
    print("  /loa price auto | tsm | auctionator | vendor  - where auction prices come from (now: " .. s.priceSource .. ")")
    print("  /loa tsmprice <custom string>  - TSM price, e.g. dbmarket or dbminbuyout (now: " .. s.tsmPriceString .. ")")
    print("  /loa craftgph <gold>  - gold per hour crafting must beat (instead of your best farm)")
    print("  /loa char <name> | me  - show another character's data, or yours again")
    print("  /loa debug  - copyable debug report for bug reports")
    print("  /loa search [text]  - search tabs, settings, items, guides and characters")
    print("  /loa selftest  - check that the game gives Ledger everything it needs")
    print("  /loa testall  - run every test, then /reload so the developer can read the reports")
    print("  /loa demo [days] | fresh | time +1d | real  - demo data, new player view, time machine; real = your data back")
    print("  /loa where [note] | events [secs] | point | doctor [fix]  - tools for guides and bug reports")
    print("  /loa record [name|note|stop] | guidecheck [name] | playtest <name>  - make, check and try guides")
    print("  /loa pretend level 12 horde mage | speed [secs] | recordevents | replay | fakeplayer | findings  - more dev tools")
    print("  /loa chat main | tab | quiet | log  - where Ledger's own chat lines go, and the lines it wrote")
    print("  /loa reset ui  - put every Ledger window back where it started")
    print("  /loa bug  - the bug report, ready to copy (same as /loa debug)")
    print("  /loa welcome  - start the guided tour again")
    print("  /loa news  - what's new: the changes in each version")
    print("  /loa hud edit  - choose what the HUD shows (or Ctrl-click the HUD)")
    print("  /loa theme [name]  - appearance options, or switch theme (ledger, oldschool, slate, frost, neon, horde, alliance, void, contrast)")
    print("  /loa mail  - show the Send to alts panel")
    print("  /loa routes  - open the map with the Nodes & routes panel")
    print("  /loa map  - Ledger's own map, with a switch per layer (routes, paths, nodes, rares, your walk)")
    print("  /loa path start [patrol] <name> | stop | cancel | list  - record a path or a patrol by walking it")
    print("  /loa bankalt add | remove <name>  - mark a bank alt (also one on another account)")
    print("  /loa goals | flips  - open the gold goals or the flips tab")
    print("  /loa goal <gold> [days] [me] [note]  - add a gold goal (me = this character only), e.g. /loa goal 50 Dual spec")
    print("  /loa export <ledger | sales | auctions | flips | sessions | farms | zones | runs | wealth>  - copyable CSV")
    print("  /loa sell  - the sell list: what to sell where, on all characters")
    print("  /loa auctions | insights  - your auctions and posting history, or what sells and how fast")
    print("  /loa farm  - start or stop a farm session (only that time counts toward farms)")
    print("  /loa farmmin <minutes>  - shortest zone visit that counts for best farm")
    print("  /loa guides  - open the Guides tab (beta); /loa guide stop | import")
    print("  /loa track <item> [how many]  - watch an item on the HUD bar; /loa untrack <item> | all")
    print("  /loa target <200g | 45m | off>  - target for the running farm session")
  end
end

-- A /loa command's own lines always show in the main chat, wherever
-- Ledger's other lines go (Options > General > Chat lines).
SlashCmdList.LEDGEROFAZEROTH = function(msg)
  ns.Chat.Reply(run, msg)
end
