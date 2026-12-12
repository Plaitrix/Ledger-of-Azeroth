# Ledger of Azeroth

An all-in-one tracker and gold-making companion for World of Warcraft, built for **WoW Forever**. It records what you earn, loot, craft, sell and gather on every character, moves materials between your alts, maps your farming routes, and helps you decide what is worth your time.

Current version: **1.0.0** (see [CHANGELOG.md](CHANGELOG.md)). Retail support is planned.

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
| `/loa mail` | Show the Send to alts panel |
| `/loa welcome` | Start the guided tour again |
| `/loa debug` | A report you can copy into a bug report |
| `/loa help` | Every command |

The guided tour runs the first time you log in and walks through every tab.

## What is in it

- **Ledger:** gold income and spending by source, with profit per day, week, month and lifetime.
- **Sessions and farms:** gold per hour, loot value, XP per hour, session history and your best farming zones.
- **Goals, flips and export:** gold goals with pace and deadline, auction house flip profit, and CSV export of your records.
- **Sales:** auction house and vendor sales, with fees.
- **Crafting:** craft or sell raw, weighed against your farming gold per hour, plus profession cooldowns across characters.
- **Alts:** data per character, Send to alts at the mailbox, item search, wanted list, mail expiry warning, wealth per character.
- **Gathering:** node pins on the world map and minimap, show only chosen nodes, draw and share farming routes, skinning results.
- **Runs, Combat and Stats:** dungeons and raids, PvP and PvE numbers, lifetime records.

Everything in the addon is subject to change based on testing and feedback. It is in English first, and other languages will come later on request.

## Feedback

Leave a comment on the CurseForge page, or open an issue here, with what you did, what you expected and what happened. Paste the text from `/loa debug` if you can. Requests for working together with other addons are welcome. They are not a promise, but they show what to support first.

## Roadmap

- **1.0.x:** fixes from player reports.
- **1.1:** gold goals, flip tracking, CSV export.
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
