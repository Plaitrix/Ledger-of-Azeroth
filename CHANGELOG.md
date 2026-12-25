# Changelog

## 1.5.5

**Ledger's own arrow** (`/loa arrow`)
- A small arrow on screen in your theme's color, with yards and time to arrive under it in a bold font and no box behind it. Pick another font in Options > Map Pins > Arrow. It points to a guide's next "go to" step and moves on by itself, follows a route stop by stop (map panel: click a route, Follow with the arrow), or points where you say: `/loa arrow 45 60 [name]`, `/loa arrow route <name>`, `/loa arrow clear`.
- It is Ledger's own frame: drag it anywhere, right-click clears it. The game's map marker is only an option (`/loa arrow game`, Options > Map Pins > Arrow).

**Field notes** (new tab in Adventure, `/loa field`)
- **Vendor prices:** every vendor you open is remembered; item tooltips say what a vendor sells the item for and where.
- **Trainer costs:** visit your trainer once and Ledger tells you what the next levels cost, at the trainer and on each level up.
- **Mob drops:** what each mob dropped for you, per looted kill, on the mob's tooltip and in the tab.
- **Rares:** a popup when a rare shows on your minimap, target or nameplates; where and when you saw it and how often you killed it. Click one in the tab for the arrow. Options: alert on or off, point the arrow at it.
- **Flights:** cost and measured time of each flight; you are told the time when you take off.
- **Fishing:** catches, pool catches and catches per hour by zone.
- **Deaths:** where, when and at what level.
- **Node respawns:** a node's map tooltip says when it is probably back. A rough guess: layers make it unreliable, so it only shows after enough sightings on the same layer.

**Upkeep** (Options > Tracking > Upkeep)
- **Repair at vendors** and **sell grey items**: both off by default, because many addons do this. When on, Ledger still leaves it to an addon made for it. Grey items sell 12 at most each visit, so all can be bought back; items on your keep list stay.
- **Worn gear warning** at a percent you choose (20% by default, 0 turns it off).
- **Collect all** button in the mailbox (`/loa collect`): money and items from every letter, cash on delivery skipped.
- **Price alerts:** `/loa pricealert [item] <5g` or `>20g`; a popup when the auction price crosses it. Also in an item's right-click menu.
- **Rested XP of alts** keeps growing while they are logged out.

**Map and HUD**
- **Map notes:** `/loa note <text>` puts a note where you stand, on the world map and minimap. Click it for the arrow.
- **HUD widgets:** Reset timers (daily and weekly) and Durability.

**Where you walked** (the first part of the archive map)
- Field notes lists the days Ledger has a trail for. Click a day and the walk is drawn on the world map as a thin line (no line across a flight, hearth or portal).
- The map's Nodes & routes panel has a new section: Show today, and Make a route, which turns the longest walk of that day on that map into a farming route (a loop when you ended where you started).

**Ledger's own map** (new tab in Farming, `/loa map`)
- The zone you are in as a picture inside the Ledger window: mouse wheel zooms at the mouse, dragging moves it, your arrow shows where you stand, coordinates show under the mouse. Zoom out to the continent and click a zone to open it; the zone list offers the maps Ledger has something on.
- **Layers** you switch on and off, each with a count: farming routes, paths and patrols, where you walked (pick the day), nodes (with your node filter), rares (every sighting, joined by a line), flight points, map notes, the steps of the guide you run (numbered and joined), and, off until you want them, vendors, deaths and what happened where from your timeline.
- Click a pin and Ledger's arrow points there. Right-click a pin or the map for more: a note here, the arrow here, start a path here.
- **Paths and patrols:** draw a path click by click (right-click takes the last point away), or walk it and let Ledger write it down (Walk a path on the tab, or `/loa path start [patrol] <name>`, then `/loa path stop`). A patrol of a rare or an NPC is drawn in red with arrows. A path can become a farming route, be followed with the arrow, and deleting one can be undone.
- Field notes: right-click a rare, a note or a walked day to open it on this map.
- **Vendors, trainers and town services** (innkeepers, banks, auction houses, stables, mailboxes) as layers of their own. Ledger ships no list: it learns each one when you open them, point at one close by, or ask a guard for the way, and remembers what vendors sell and which skills wait at your trainer. A guard's marker says what you asked for ("Fishing trainer"), so it lands in the right layer.
- Built as one map widget fed by layers, so guides, node farms and the archive (2.6) put their own things on it without a new map each.

**Comfort**
- **Back button** next to Alerts, and mouse button 4 on the window: back to the tab you came from. `/loa back`.
- **Pages in long lists:** 50 rows at a time with Previous and Next. Sales, auctions, runs, flips, loot, quests, PvP matches and sessions now reach back up to 300 to 1000 rows where they stopped at 15 to 200.
- **Empty lists** show a drawing, a line of help and, where it makes sense, a start button (Start a farm session, Open routes, Add a note here).
- **HUD gauges:** Gold per hour dial, Gold goal ring, Reputation ring and Level ring in the HUD editor.
- **Chat lines:** Options > General > Chat lines, or `/loa chat main | tab | quiet | log`. A chat tab called Ledger is made for you. Replies to `/loa` commands and to buttons you press always show in the main chat. `/loa log` lists what Ledger wrote since login, hidden lines too.
- **Reset windows:** `/loa reset ui`, or Options > General > Windows.
- **Minimap button:** can be locked; Ledger is listed in the game's addon menu where the client has one.
- **Bug report in one click:** click the error popup, or `/loa bug`.
- **Trim old records:** Options > Data, or `/loa trim [days]`. Removes single sales, runs, PvP matches, sessions and finished auctions older than 365 days; totals stay; `/loa undo` brings them back.

**Works with other addons**
- Auto repair and sell junk step aside when ElvUI or Leatrix Plus has its own switch for it on (and for Dejunk).
- The Collect all button is left out when Postal or another open-all mail addon is loaded.
- Every hook on a game function is guarded, so an error in Ledger cannot disturb the game's own code or another addon's.

**Recording for later**
- Where you walked (a light trail per zone and day, 21 days kept) and a timeline of rares, bosses, levels, deaths, flights, groups and trades. The trail shows on the map (above); the timeline is for the archive later. Names of other players stay in your own saved file.

- **Skill points:** which recipe, node or skinned mob gave a profession point, at which skill, and how many tries it took. Listed in Field notes; later the base for crafting guides (the cheapest way to level a profession).
- **Boss fights:** how long each boss fight took and how many tries failed, per run (in the run's details) and per boss over time.
- **Lost time in a farm session:** seconds at vendors, mail, bank or auction house, on flights, in a city, dead, AFK or paused, and seconds with full bags. Told when a farm session ends and on a past session's tooltip, with gold per hour over the whole trip. The base for honest gold per hour in 1.6.0.

**Fixes**
- **Errors are caught by Ledger itself:** clicks, tooltips, popups, menus and drawing run guarded, so they show in `/loa bug` with where they happened, also when BugGrabber or BugSack owns the game's error handler. A tab that runs into an error says so instead of staying half drawn.
- Errors inside Ledger's timers now show in `/loa debug` and the error popup, also with an error addon such as BugSack installed.
- The sidebar fits more tabs: rows get a little lower when the window is short.

**Under the hood**
- **Farm lots:** every stack you loot is remembered with the farm session it came from. When an item sells, the oldest stacks go first, and the money is credited to their farm. 1.6.0 uses this for real gold per hour; loot from before 1.5.5 counts as unknown origin.
- **Backup:** `/loa backup` gives all your Ledger data as one line of text; `/loa restore` reads it back, asks first, and `/loa undo` puts your old data back. Also in Options > Data.
- **Data sizes:** `/loa datasize` (or Options > Data) shows how big each kind of record is.
- **One layer for the game:** new code asks the game for names, bags, items, quests, maps and the waypoint arrow through one file, so the Retail version later changes only that file. A check stops new code from going around it.
- **Performance budget:** `/loa selftest` shows Ledger's start-up time, memory and data size against set limits. A test plays a year of made-up data to keep it fast.

## 1.5.2

**Fixes**
- No more Lua error when you open a vendor that sells gear. The wish list and suggested gear learn vendor prices again.
- Wish list items you are wearing are ticked off again.

## 1.5.1

**Fixes**
- No more Lua errors in dungeons on boss pulls: the game can hide whether you are AFK there, and Ledger now reads that safely (also for flights, players and a guide target's death).
- A session that paused by itself (in a city, on a flight or AFK) now resumes by itself after a /reload too. Before, it stayed paused until you resumed it by hand.
- Theme backgrounds reach the edges again on the HUD and boxes with shaped corners, without a plain band around them.

## 1.5.0

**Themes** (Options > Appearance, `/loa theme`)
- The new default look is the **Ledger Book**: parchment pages, numbers in ink, a red ribbon bookmark on the open tab and on pinned tabs, and a wax seal on goals you reached.
- 23 themes in all: Ledger Book, Ledger Book Night (dark pages), Neon Ledger (black pages with neon green), Ledger Classic (the old look), Old School, Slate, Frost, Neon, Horde, Alliance, Void, Paper (clean and light), Tavern (dark wood and leather), Workshop (brass and leather), Blueprint (an engineer's plan), Arcane Glass (stained glass), Moonlit (silver and marble), Runestone (stone with glowing rune brackets), Grove (leaf-shaped wood and moss panels), Bazaar (striped, ticket-notched, folder tabs), Titan Forge (hex steel plates, beveled corners), Lacquer (red lacquer and jade screens) and High contrast. They change the ledger window, the options, the HUD and the small windows, with their own fonts, corner shapes, borders, textures, glow and sidebar style.
- Corner shapes: square, rounded, cut, slanted, scooped, notched, pixel steps and ornate. Textures: parchment, paper, leather, wood, stone, iron, linen, marble, stained glass, blueprint grid, nebula, frost and more, or your own art.
- Change any part: colors, the three fonts (fonts from other addons through LibSharedMedia too), corners, border thickness, the selected-tab style (now also a ribbon bookmark), darker edges and glow.
- Digits in Ledger's own fonts are all the same width, so amounts line up in columns. New font: EB Garamond.
- Light themes darken bright text colors (item quality colors too) so they stay readable on the page.
- Map pins and route lines follow the theme: a ring and glow around pins, routes drawn as ribbons with arrows that show the way, and the first route color is the theme's.
- Text size, window opacity, color-blind friendly colors (blue and orange for gains and losses).
- Save your own themes, give a character its own theme, and share themes as a line of text (LOAT1).

**Sounds, spoken alerts and the share card**
- Ledger has its own sounds now: coins for a big drop, a wax seal for a goal reached, a quill for targets, a chime for wish list items and a page turn for other alerts. Pick another per alert, or the game's sound (Options > Tracking > Alerts).
- Read alerts aloud: the game's text to speech says each alert out loud, with your pick of voice and speed. Off by default.
- Share card (the button in the window footer, or `/loa card`): today, this week, this month or this session as a designed card for screenshots. Take picture hides everything else for a moment and saves the screenshot.
- `/loa shot` takes a clean picture of the open Ledger window: only the window, on a plain backdrop, ready for a web page.

**Your own HUD** (Ctrl-click the HUD, or `/loa hud edit`)
- 16 widgets: gold per hour, session time, today, week, month, lifetime, gold on the character, farm session, XP, guide step, watched items, watched reputation, gold goal, free bag slots, best move now, next cooldown and unread alerts.
- One line or cards, side by side or stacked, size, lock, click-through, fading when you are not pointing at it, and show, fade or hide in combat. Thin progress bars under XP, reputation, goals, guide steps and farm targets.
- A layout for farming, dungeons and raids, questing, or battlegrounds, and the HUD switches by itself. Share layouts as text (LOAH1).
- Right-click a number at the top of the ledger window to pin it to the HUD. Hover the HUD or a number to see how it is counted.

**Best move now and alerts**
- The Alerts button in the window header lists the most useful things to do now (full bags, a ready cooldown, mail about to expire, items worth selling, a gold goal falling behind, your best farm) and the last 50 popups. Alt-click the HUD to go to the best move.

**Combat and Activity**
- the Combat tab now shows only PvP and PvE numbers from WoW's statistics. Everything else WoW counts (auctions, skills, quests, travel and more) moved to a new Activity tab.

**Search**
- The ledger window has a search box at the top of the sidebar: tabs, characters, guides and items on all your characters.
- The options window has its own search box: it finds settings and takes you to them (the page opens, scrolls to the setting and flashes it).
- `/loa search` or a key binding opens one box that searches both.

**Sidebar, window and profiles**
- Right-click a tab to pin it to the top; key bindings open pinned tabs 1 to 5. Hide tabs you never use, pick the tab the window opens on, scale the window, and let it fade while you move (Options > General).
- Profiles: save all settings under a name, load them, give a character its own profile, and share profiles as text (LOAP1). Your data is never part of a profile.

**For bug reports**
- `/loa selftest` checks that the game gives Ledger the functions, fonts and art it needs, and checks a few game functions for later features (waypoints, quests on the map, talents, guild bank, text to speech, Auctionator).
- The first Ledger error of a session shows a popup that says how to copy it (`/loa debug`).
- Ledger quietly starts recording where items come from, quest givers and objective spots, quest pay and time, boss drops and run times, for features in later versions.

**Tools for testing and guides**
- `/loa testall` runs the self-test, the simulator, the data doctor and the layout check in every theme at once, and saves one report.
- `/loa demo [days]` fills every tab with made-up play so you can see the whole addon; `/loa real` brings your own data back (logging out does too).
- `/loa fresh` shows Ledger as a new player sees it, and `/loa time +1d` (or +3h, +2w, +1m) jumps the clock ahead to try daily, weekly and monthly parts. Both use a copy of your data.
- `/loa where [note]` saves the spot you stand on, your target and the item under the mouse, for writing guides.
- `/loa events [seconds]` logs what the game tells Ledger, `/loa point` lets you Alt-click a wrong-looking part of the window and describe it, and `/loa doctor [fix]` finds and repairs broken records.
- The self-test also lists the game functions Ledger uses that are missing in this game.
- Guide recorder (`/loa record <name>`, `/loa record note <text>`, `/loa record stop`): play a guide once and Ledger writes its steps from your quests, loot, kills and notes, with checks that tick by themselves.
- Guide checker (`/loa guidecheck`) finds mistakes before you share a guide, and guide playtest (`/loa playtest <guide>`) plays every step on a copy of your data.
- `/loa pretend level 12 horde mage mining 150` shows guides, dungeons and gear as for another character. `/loa speed` measures which part of Ledger takes the most time. `/loa recordevents` and `/loa replay` record a bug once and play it back. `/loa findings` puts everything the tools found on one page.

**New look**
- Every tab of the ledger window is now cards and bars instead of tables. Money shows with coin icons, leaves out copper from 1 gold and silver from 100 gold, and skips zero parts.
- The sidebar groups the tabs into Money, Farming, Selling and Adventure, A to Z inside each group. Lists inside the tabs are A to Z where that reads best, and best first where you pick from them (recipes, sales, zones).
- **Stats:** this character or all characters, lifetime, this year or this month. Where your money came from and where it went, your records as tiles, and WoW's statistics as categories you can open or search.
- **Wealth:** net worth and what it is made of, a chart of the last 7, 30 or 90 days, and a card per character with its most valuable items.
- **Session, Loot, Profit, Goals, Flips, Farms, Runs, Gathering, Combat, Items, Sales and Crafting** all use the same cards. Long lists fold away with a click on their title, and Alt-click on an item row watches it on the HUD bar.
- The options pages use the same cards, and the About page groups the commands.

**Guides**
- Guides now come in types: gathering, kill farms, dungeons, reputation, quests, gear, fishing and mixed, with a chip for each type above the gallery.
- Each guide has its own page: where to go, what you need, whether you can mount, group size and loop time, the steps, what you get, what to bring along (with how many you carry), what to kill, and results from players.
- The guide editor has fields for all of it: mount, players, minutes a loop, instance, reputation and standing, mobs to kill and items to bring.
- **Steps that tick themselves:** end a step with `[loot 20 Copper Ore]`, `[rep Stormwind Honored]`, `[quest 1234]`, `[kill Hogger]` or `[go 45.2 60.8]` and it ticks itself while the guide runs. Other steps tick with the Next step button or a click on the step number. The current step shows on the HUD bar.
- A reputation guide shows your standing with its faction.

**Reputation** (new tab, `/loa rep`)
- Rep gained today and in the last 7 days, and where it came from: quests, dungeons and raids, or the open world.
- Click a faction for its progress, rep per hour this session, time to the next standing, your other characters' standing, and a button to show it on the game's reputation bar.
- Set a goal (Friendly to Exalted) and see how much is left and how long it takes at your pace.
- A popup and sound when a faction reaches a new standing (Options > Tracking).

**Characters** (new tab, `/loa alts`)
- Every character at a glance: level, gold, zone, rested XP, last seen, lockouts, and play time this week.
- Ledger now counts your play time per day and what you did: farming, instances, the open world or away.
- /played totals: use the Read /played button, or read it at login (Options > Tracking; the game prints the lines in chat).
- Lockouts on all characters, soonest reset first, and how many instances you entered this hour.
- **Keep stocked:** keep an amount of an item on a character, and your alts top it up from the Send to alts panel whenever it runs low.

**Leveling** (new tab, `/loa leveling`)
- XP per hour, time to the next level and rested XP.
- A journal of every level from now on: how long it took, how much XP came from quests, kills and other, and the gold you made.
- Quests: how many you turned in, the gold they paid, what the rewards you picked are worth, and how long a quest takes you. Plus what the quests in your log pay.
- On the quest reward screen a coin marks the reward worth the most (Options > Tracking).

**Wish list** (new tab, `/loa wish`)
- Ctrl+Alt-click any item in your bags, a chat link or the loot window, or use `/loa wish <item>`, to put it on your wish list as an upgrade or best in slot.
- Items that can be bought show their auction price and trend, and the farm time that price is worth at your best farm. Save for it turns the price into a gold goal.
- Where it comes from is learned as you play: boss drops in your runs, your own loot, and vendors that sell it. A wished item that drops pops up, and an item that reaches your bags is ticked off.
- Item tooltips say who wants an item.
- **Suggested gear:** pick your spec and a phase (Pre-Raid, Raid or PvP). Ledger suggests the best item per slot from the gear it has seen (your loot and runs, vendors you visited, recipes your characters know, items with an auction price), scored with its own stat weights, with the upgrade over what you wear. Each item says whether it is crafted, BoE, PvP, a raid drop, a vendor item or a drop. Crafted soulbound items only show when that character can make them. Two-handers are weighed against a main hand plus off hand.
- **Player BIS lists:** save the suggestions as your own list, share it as a line of text (LOAB1), import lists other players share, and add a whole list to your wish list. Read a BIS guide gives links to Wowhead and Icy Veins; their lists are not copied into Ledger.

**Runs**
- Runs keep the level they were run at. The Runs tab ranks the dungeons your characters ran near your level by XP per hour, or by gold per hour at the top level.

**Small comforts**
- **Undo:** deleting a goal, guide, route, wish, gear list, flip, profile or a whole part of your data (Options > Data) shows an Undo button for 10 seconds. `/loa undo` works until the next delete or `/reload`.
- **Right-click an item** in any list of the ledger window for a menu: link it in chat, watch it on the HUD bar, put it on your wish list, keep it out of the sell list, or ignore it in loot value.
- **Ignore list:** ignored items are worth nothing in your loot value, sessions and farms (quest junk, your own crafted mats). Options > Prices lists and clears them, or `/loa ignore`.
- **Sort by a column:** click a column header to sort a list biggest first, then smallest first, then back. Each list remembers it. Each tab also remembers how far down you scrolled.
- **One period for every tab:** pick Today, Week, Month or Lifetime on Combat, Stats or the Sales insights, and the others follow (a tab without that period uses the next longer one).
- **Quiet mode:** no alert pop-ups, sounds or speech for 30 minutes to 2 hours, or always inside dungeons and raids (Options > Tracking, `/loa quiet [minutes | off | dungeons]`). Alerts still go to the alert history.
- **Short numbers** (Options > General): 12.4k gold instead of 12,431g 22s 5c.
- **Yesterday at login:** one chat line at your first login of the day with what you made yesterday and your best farm (`/loa yesterday`, can be turned off).
- **Quick menu:** right-click the minimap button to open the ledger, options or search, start a farm session, pause, turn the HUD and map pins on or off, go quiet, or undo.
- **Item tooltips** also show the last price you sold an item for and how many you have on all your characters.
- **Windows snap** to the screen edges and to each other when you let go of them close by (Options > General).
- **Data feed:** with Titan Panel, ElvUI, Bazooka or another LibDataBroker bar, a Ledger entry shows today's gold and gold per hour; left-click opens the ledger, right-click the quick menu.

**What's New**
- After an update, a small window shows what changed in the new version, once. It waits until you are out of combat, and a new install gets the welcome tour instead.
- The notes for every version are on a new What's New page in the options (`/loa news`), one card per version, where you can also turn the window off.

**Fixes**
- WoW statistics on the Stats tab show their parent category (such as Character: Wealth), so two categories with the same name can be told apart.
- Item tooltips show only the sold count when nothing was tracked as looted.
- Battleground runs on the Runs tab use the PvP icon.
- Text colors are right again after you switch themes (some names stayed in the old theme's color), and theme names in the gallery are readable on dark themes.
- Recipes saved without a profession get their profession back.
- Two sales of the same item at the same price, taken from the mail together, count as two sales again (one was taken for a repeat). `/loa doctor fix` adds back sales lost this way.
- The open tab's name is readable on the ribbon in Ledger Book Night (it was dark ink on a dark ribbon), and the BETA badge on Guides follows the tab's colors.
- Long paragraphs in the options no longer run into the next one after you pick a theme with larger letters.
- Item names in their quality colors are readable on every theme: on light pages they are inked darker, on dark themes dim colors are lifted so they read on cards too.
- Ledger Book captions and small lines use a darker ink, and the HUD bar uses the theme's own colors.
- Highlighted buttons (such as Sales and 30 days) take the new theme's color right away when you switch themes.
- The HUD's shaped corners no longer show dark squares, and the selected sidebar icon is no longer a black box on solid tabs.
- Ledger's own fonts are loaded at login, so the first theme switch shows them right away.

## 1.4.0

**Selling smarter**
- **Sell list:** the Items tab has a new Sell list button (or `/loa sell`). It shows everything in your characters' bags and banks, sorted into "Sell on the auction house" and "Sell to a vendor", with what you get after the auction house cut. It uses the same math as the sell hint on tooltips. Click an item to see who holds it, the cut, the deposit and the vendor price. Mark an item Keep to hide it from the list. Soulbound copies go to the vendor part. A character's bank counts once you have opened it on that character.
- **Your auctions:** the Sales tab has a new Your auctions view (or `/loa auctions`). It lists every auction you post, with the time left on the ones that are up. A posting history shows how each one ended: sold, partly sold, expired or cancelled.
- **Sold right away:** when the game tells you an auction sold ("A buyer has been found for your auction of..."), it counts as sold at once, marked "(mail)" until you take the gold from the mailbox. When only part of a stack sells, the game does not say how much: one item counts until the mail says how many.
- **Insights** (or `/loa insights`): how many items you posted and sold, how much of what you post sells, how long it takes, what you earned after the cut (and how much of it is still waiting in the mail), and the deposits and cancel fees you lost, for this month and all time. The same numbers per auction length, with the length that works best for you, and per item, in items posted and sold.
- **Item history on tooltips:** how many of an item you looted and sold, your average auction sale and when you last sold one, and how much of what you posted sold.
- **Price trends:** Ledger saves a daily price for the items you loot, post, sell or watch. It compares today's price with the last 30 days, and uses TSM's 60-day price until it has 5 days. A price 20% or more above that is marked as a good time to sell, on tooltips and in the sell list.
- **Vendor deals:** merchant items that sell for more on the auction house, after the cut and the deposit, get a green glow, a tooltip line and one chat line per visit. Limited-stock recipes are the classic case. Set the smallest profit (1g by default) in Options > Prices.

**Other**
- Export your posting history as CSV with `/loa export auctions`.
- Clear your posting history or the price history in Options > Data.
- Auctions are tracked from this version on, and so are the looted counts on tooltips. Sales go back as far as your sales list.
- Turn the new tooltip lines off in Options > Prices, and auction tracking in Options > Tracking.

## 1.3.1

**Gold goals**
- Write a note on a gold goal, such as Dual spec or Epic mount. Type it in the new Note box on the Goals tab, or add it to the command: `/loa goal 50 Dual spec`. The note shows under the goal; click it to change it, or use Add a note on older goals.
- Reaching a gold goal now pops up at the top of the screen with a sound, like the big drop alert, as well as the line in chat. The popup and the chat line include the note. The sound follows Options > Tracking > Sound with alerts.

## 1.3.0

**Guides (beta)**
- New Guides tab with farming guides, ranked by gold per hour at today's TSM or Auctionator prices. This part is a beta: the guides will grow over time as players test them and send in results.
- Start a guide and Ledger sets it up for you: its route is shown on the map, only its nodes are pinned, its items are watched on the HUD bar, and a farm session starts as soon as you get to the zone (travel time does not count). Stop it with the same button or `/loa guide stop` and everything is put back.
- Every run is saved under the guide, so each guide shows the gold per hour you really made, next to the numbers from other players or from the author when you have them.
- Starter gathering guides for every ore and herb zone with enough known spawn points, filtered by your level, faction and profession skill ("Fits this character").
- Make your own guide from a past farm session (click it on the Farms tab), or start a new one from scratch. You can set the route, nodes, items, level range, skill and a description.
- Share a guide or your result with other players as a line of text, and import theirs with the Import button or `/loa guide import`. A result holds only time, gold, items, level and a random number, no names.

**Farming**
- Watch items on the HUD bar, with an optional target ("20 of 20"). Alt-click an item in the ledger window, or use `/loa track <item> [how many]` and `/loa untrack`.
- Big drop alert: a small popup and sound when a single drop is worth 25g or more. Change the amount, or turn it and the sound off, in Options > Tracking. The Session tab shows your best drop.
- Farm targets: set a gold or time target for a farm session ("200g", "45m", "1h30m") on the Farms tab or with `/loa target`, and get an alert when you reach it.
- Value per gather: what each node type is worth on average, on the Gathering tab and in the pin tooltips.
- Route stats: laps, average and best lap time, and gold per hour for each route you follow during a farm session, on the Farms tab and in the route list. A chat line for each lap can be turned off in Options > Tracking.

**Other**
- The welcome tour and the About page include the Guides tab and the new commands.

## 1.2.0

**Gold goals**
- New Goals tab: set a gold target for all your characters together or for one character, with an optional deadline. You see a progress bar, how much gold you gain per day (based on the last 7 days), when you will get there at that pace, and whether you are on track for the deadline.
- Add goals in the tab or with `/loa goal <gold> [days] [me]`. You get a chat message when a goal is reached.

**Flip tracking**
- New Flips tab: items you buy on the auction house and sell there again are matched, oldest buy first. Each flip shows what you paid, what it sold for after the auction house cut, and the profit.
- Also shows profit this month and all time, and the gold tied up in items you bought but have not sold yet. Click an unsold item to drop it from the list if it was not meant as a flip.
- Buys are read when you take the item out of the "Auction won" mail, sales when you collect the gold. Tracking starts with this version and can be turned off in Options > Tracking.

**CSV export**
- Export the gold ledger, sales, flips, sessions, farm sessions, farm zones, runs or your net worth history as CSV text. Open it from Options > Data > Export or with `/loa export <what>`, copy with Ctrl+C and paste into a spreadsheet.

**Other**
- `/loa goals`, `/loa flips`, `/loa items` and `/loa session` open those tabs.
- The window's smallest height is a little larger to fit the two new tabs.
- The rows in the window now line up with the cards above them, and the scrollbar only shows when a list is longer than the window.
- The search boxes, filter buttons and the new goal inputs all have the same height, and the goal inputs shrink with the window.

## 1.1.0

**New look**
- The Ledger window now has the same design as the options window: tabs in a sidebar on the left with icons, a big title that says what each tab shows, flat buttons and cleaner rows. It is a bit larger by default and can still be resized.

**Farm sessions**
- Farms no longer count all the time. Press Start farm session (bottom of the window, `/loa farm`, a key binding, or Shift-click the gold-per-hour bar) when you begin farming and stop it when you are done. Only that time and loot count toward your farm zones and best farm, so questing and leveling no longer look like a farm.
- The farm clock stops while the session is paused (AFK, flight paths, cities). Past farm sessions are listed on the Farms tab.
- Your normal play session works as before. Farm zones recorded before this update are kept; clear them in Options > Data if they include leveling time.

**Map**
- Node pins on the minimap fade out when you are close to them (60 yards by default), so the dot from Find Minerals or Find Herbs is not covered. Routes stay visible. Change the distance or turn it off in Options > Map Pins.

**Fixes**
- Gold spent at a class or profession trainer could be filed under Mail when the mailbox had been used earlier. Spending is now only tied to a vendor, mailbox, auction house or trainer while that window is really open.

## 1.0.0

First public release, for WoW Forever.

Everything in the addon is subject to change based on testing and feedback.

**Ledger**
- Gold income and spending by source, with profit per day, week, month and lifetime.
- Auction house sales read from mail, with the right stack sizes and fees.
- Vendor sales, repairs, flights, quests, trades and mail.
- Gold moved between your own characters and bank alts is not counted as profit.

**Sessions and farming**
- Gold per hour, loot value, XP per hour and time to level.
- Session summary when a session ends, and a history of past sessions.
- The session pauses while you are AFK, in a capital city or on a flight path.
- Best farms by zone, per character and for the account.

**Crafting**
- Craft or sell raw, weighed against your farming gold per hour.
- Professions per character and who can craft what.
- Profession cooldowns across characters.

**Alts**
- Separate data for every character, with a character picker in the window.
- Send to alts at the mailbox: materials by kind or by item, recipes to the right profession, optional gold and automatic sending, never-send list.
- Item search across characters, alt counts on item tooltips, wanted list (mails the exact amount) and mail expiry warning.
- Wealth tab with gold and item worth per character.

**Gathering**
- Node pins on the world map and minimap, with about 40,000 known spawns.
- Show only chosen node types.
- Farming routes: draw them or make them from nodes, and share them as text.
- Skinning results by creature and zone.

**Other**
- Runs tab for dungeons and raids, Combat tab for PvP and PvE, Stats tab.
- Sell hint on item tooltips: auction house or vendor.
- HUD bar, minimap button, key bindings, guided tour.
- Prices from TradeSkillMaster or Auctionator, or the vendor price.
