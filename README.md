# Ledger of Azeroth

An all-in-one tracker and gold-making companion for World of Warcraft, built for **WoW Forever**. It records what you earn, loot, craft, sell and gather on every character, moves materials between your alts, maps your farming routes, and helps you decide what is worth your time.

Current version: **1.4.0** (see [CHANGELOG.md](CHANGELOG.md)). Retail support is planned.

## Install

Get it from CurseForge, or by hand:

1. Download the zip from the [latest release](../../releases/latest).
2. Unpack it so the `LedgerOfAzeroth` folder sits in `World of Warcraft\_forever_\Interface\AddOns\`.
3. Start the game, or type `/reload`.

Prices come from TradeSkillMaster or Auctionator when one is installed. Without them, items are valued at the vendor price.

## Using it

| Command | What it does |
|---|---|
| `/loa` or `/ledger` | Open or close the window |
| `/loa options` | Open the options |
| `/loa routes` | Open the map with the Nodes & routes panel |
| `/loa guides` | Open the Guides tab (beta) |
| `/loa sell` | The sell list: what to sell where, on all characters |
| `/loa auctions \| insights` | Your auctions and posting history, or what sells and how fast |
| `/loa track <item> [how many]` | Watch an item on the HUD bar |
| `/loa target <200g \| 45m \| off>` | Target for the running farm session |
| `/loa mail` | Show the Send to alts panel |
| `/loa welcome` | Start the guided tour again |
| `/loa debug` | A report you can copy into a bug report |
| `/loa help` | Every command |

The guided tour runs the first time you log in and walks through every tab.

## What is in it

- **Ledger:** gold income and spending by source, with profit per day, week, month and lifetime.
- **Sessions and farms:** gold per hour, loot value, XP per hour, session history, your best farming zones, farm targets, watched items and big drop alerts.
- **Guides (beta):** farming guides ranked by measured gold per hour, starter gathering guides, your own guides from farm sessions, and sharing of guides and results as text.
- **Goals, flips and export:** gold goals with pace, deadline and a note, auction house flip profit, and CSV export of your records.
- **Selling:** a sell list across all characters (auction house or vendor, after the cut), your auctions and how each one ended, insights (how much sells, how fast, deposits lost, the best auction length), item history and price trends on tooltips, vendor deals, and every auction and vendor sale with fees.
- **Crafting:** craft or sell raw, weighed against your farming gold per hour, plus profession cooldowns across characters.
- **Alts:** data per character, Send to alts at the mailbox, item search, wanted list, mail expiry warning, wealth per character.
- **Gathering:** node pins on the world map and minimap, show only chosen nodes, draw and share farming routes, route stats, value per gather, skinning results.
- **Runs, Combat and Stats:** dungeons and raids, PvP and PvE numbers, lifetime records.

Everything in the addon is subject to change based on testing and feedback. It is in English first, and other languages will come later on request.

## Feedback

Leave a comment on the CurseForge page, or open an issue here, with what you did, what you expected and what happened. Paste the text from `/loa debug` if you can. Requests for working together with other addons are welcome. They are not a promise, but they show what to support first.

## Roadmap

- **1.3:** guides beta, watched items, drop alerts, farm targets and route stats.
- **1.4:** selling smarter: sell list, your auctions, insights, item history, price trends and vendor deals (this version).
- **Next:** more guides built from player results, tools for alts and leveling, and fixes from player reports.
- **Later:** Retail support.

## For developers

- Target client: WoW Forever, interface 16001. It runs on the modern client code with the Midnight addon restrictions: no combat log, and some values are secret inside instances, so everything that may be secret goes through `ns.Safe()` and `ns.IsSecret()`.
- `Core/` holds the event bus, saved data and prices. `Modules/` holds one feature per file. `UI/` holds the windows. `Data/` holds the node tables.
- Saved data is account wide in `LedgerOfAzerothDB`.
- Never assign Blizzard globals. It taints protected actions such as the Escape key.

## Credits

- **GatherLite** by Wuild (MIT): the gathering node list, the cast tracking approach and the pre-collected node spawn data.
- **AltGlance** by bizzal70 (MIT): the basis for the mailbox material sorting and the profession cooldown list.
- **Wowhead** (wowhead.com): the source of the known node spawn coordinates.
- **HereBeDragons** by Nevcairiel (BSD), **LibStub** and **CallbackHandler** (Ace3 team).

License texts are in [Libs/THIRD_PARTY.md](Libs/THIRD_PARTY.md).

## License

All rights reserved, with contributions welcome: see [LICENSE](LICENSE) and [CONTRIBUTING.md](CONTRIBUTING.md). Bundled third-party code keeps its own license.
