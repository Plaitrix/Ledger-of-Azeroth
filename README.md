# Ledger of Azeroth

An all-in-one tracker and gold-making companion for World of Warcraft, built for **WoW Forever**. It records what you earn, loot, craft, sell and gather on every character, follows your alts, reputation and leveling, maps your farming routes, and helps you decide what is worth your time.

Current version: **1.5.2**. In testing: **1.5.5 beta** (see [CHANGELOG.md](CHANGELOG.md)). Retail support is planned.

[![Checks](https://github.com/Plaitrix/Ledger-of-Azeroth/actions/workflows/checks.yml/badge.svg)](https://github.com/Plaitrix/Ledger-of-Azeroth/actions/workflows/checks.yml)

## Install

Get it from CurseForge, or by hand:

1. Download the zip from the [latest release](https://github.com/Plaitrix/Ledger-of-Azeroth/releases/latest). Want to test what is new? The newest beta is under [Releases](https://github.com/Plaitrix/Ledger-of-Azeroth/releases).
2. Unpack it so the `LedgerOfAzeroth` folder sits in `World of Warcraft\_forever_\Interface\AddOns\`.
3. Start the game, or type `/reload`.

Prices come from TradeSkillMaster or Auctionator when one is installed. Without them, items are valued at the vendor price.

## Using it

| Command | What it does |
|---|---|
| `/loa` or `/ledger` | Open or close the window |
| `/loa options` | Open the options |
| `/loa routes` | Open the map with the Nodes & routes panel |
| `/loa map` | Ledger's own map (1.5.5) |
| `/loa arrow <x> <y> [name]` | Ledger's arrow to a spot on this map (1.5.5) |
| `/loa field` | Field notes: what you learned about the world (1.5.5) |
| `/loa note <text>` | A note on the map where you stand (1.5.5) |
| `/loa collect` | Take all money and items from the open mailbox (1.5.5) |
| `/loa guides` | Open the Guides tab (beta) |
| `/loa sell` | The sell list: what to sell where, on all characters |
| `/loa auctions \| insights` | Your auctions and posting history, or what sells and how fast |
| `/loa track <item> [how many]` | Watch an item on the HUD bar |
| `/loa target <200g \| 45m \| off>` | Target for the running farm session |
| `/loa mail` | Show the Send to alts panel |
| `/loa theme [name]` | Pick a look |
| `/loa hud edit` | Change what the HUD shows |
| `/loa search [text]` | Search tabs, characters, guides, items and settings |
| `/loa record [name]` | Record a guide while you play it |
| `/loa shot` | A clean picture of the open Ledger window |
| `/loa point` | Point at what looks wrong and say why |
| `/loa testall` | Run every check at once (for testers) |
| `/loa welcome` | Start the guided tour again |
| `/loa debug` | A report you can copy into a bug report |
| `/loa help` | Every command |

The guided tour runs the first time you log in and walks through every tab.

## What is in it

- **Map and arrow (1.5.5 beta):** the zone as a picture with layers you switch on and off (routes, nodes, vendors, trainers, town services, rares, flight points, notes, where you walked), paths and patrols you draw or walk, and a small arrow that follows guides and routes. Ledger learns people and places as you play.
- **Field notes (1.5.5 beta):** vendor prices, trainer costs, drops, rares, fishing, skill points and boss fights, as you met them.
- **Comfort (1.5.5 beta):** price alerts, repair costs, low durability warning, collect all mail, and optional auto-repair and junk selling (off by default).
- **New look (1.5.0):** cards and bars, 23 themes with the Ledger Book as the default, your own HUD from 16 widgets with layouts per activity, search, alerts and a share card.
- **Ledger:** gold income and spending by source, with profit per day, week, month and lifetime.
- **Sessions and farms:** gold per hour, loot value, XP per hour, session history, your best farming zones, farm targets, watched items and big drop alerts.
- **Guides (beta):** every kind of guide (gathering, kill farms, dungeons, reputation, quests, gear, fishing) with steps that tick themselves, ranked by measured gold per hour, starter gathering guides, a guide recorder, and sharing of guides and results as text.
- **Adventure:** reputation, every character at a glance, leveling journal and XP per hour, wish list with suggested gear and shareable BIS lists, best dungeon for your level.
- **Goals, flips and export:** gold goals with pace, deadline and a note, auction house flip profit, and CSV export of your records.
- **Selling:** a sell list across all characters (auction house or vendor, after the cut), your auctions and how each one ended, insights (how much sells, how fast, deposits lost, the best auction length), item history and price trends on tooltips, vendor deals, and every auction and vendor sale with fees.
- **Crafting:** craft or sell raw, weighed against your farming gold per hour, plus profession cooldowns across characters.
- **Alts:** data per character, Send to alts at the mailbox, item search, wanted list, mail expiry warning, wealth per character.
- **Gathering:** node pins on the world map and minimap, show only chosen nodes, draw and share farming routes, route stats, value per gather, skinning results.
- **Runs, Combat, Activity and Stats:** dungeons and raids, PvP and PvE numbers, everything else the game counts, lifetime records.

Everything in the addon is subject to change based on testing and feedback. It is in English first, and other languages will come later on request.

## Feedback

Leave a comment on the CurseForge page, or open an issue here, with what you did, what you expected and what happened. Paste the text from `/loa debug` if you can. Requests for working together with other addons are welcome. They are not a promise, but they show what to support first.

## Roadmap

- **1.5:** the new look, themes, your own HUD, reputation, characters, leveling, wish list and guides of every kind. Out now (1.5.2).
- **1.5.5 (beta):** Ledger's own map and arrow, field notes about the world, and a long list of comforts.
- **Next:** honest gold per hour, a Today page with to-do lists, an advisor for your next hour, leveling and talent guides, then the Ledger network, quests, dungeons, crafting and selling.
- **Later:** Retail support, then a desktop companion app.

## For developers

- Target client: WoW Forever, interface 16001. It runs on the modern client code with the Midnight addon restrictions: no combat log, and some values are secret inside instances, so everything that may be secret goes through `ns.Safe()` and `ns.IsSecret()`.
- `Core/` holds the event bus, saved data, prices and the dev tools. `Modules/` holds one feature per file. `UI/` holds the windows and the theme engine. `Data/` holds the node tables.
- Saved data is account wide in `LedgerOfAzerothDB`. Never assign Blizzard globals: it taints protected actions such as the Escape key.
- **Tests:** `bash tests/run.sh <path to wow-apis-list>` runs what GitHub runs on every push: syntax, globals, luacheck, the game functions Ledger uses, and every test in `tests/`, including a layout check of every tab in every theme with the real widths of Ledger's fonts. In the game, `/loa testall` runs every check and saves the reports.
- **Releases** are built by GitHub only when one is needed: an alpha, beta or release candidate when the build number goes up, and a stable release only when the owner says go. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

- **GatherLite** by Wuild (MIT): the gathering node list, the cast tracking approach and the pre-collected node spawn data.
- **AltGlance** by bizzal70 (MIT): the basis for the mailbox material sorting and the profession cooldown list.
- **Wowhead** (wowhead.com): the source of the known node spawn coordinates.
- **HereBeDragons** by Nevcairiel (BSD), **LibStub** and **CallbackHandler** (Ace3 team).

License texts are in [Libs/THIRD_PARTY.md](Libs/THIRD_PARTY.md).

## License

All rights reserved, with contributions welcome: see [LICENSE](LICENSE) and [CONTRIBUTING.md](CONTRIBUTING.md). Bundled third-party code keeps its own license.
