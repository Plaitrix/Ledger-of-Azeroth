# Ledger of Azeroth: architecture and roadmap

## Target clients
- **WoW Forever (first):** interface 16001 (1.60.1). Forever runs on the modern
  client code (retail-style APIs such as C_Item, C_Map, C_Spell) with the
  Midnight addon restrictions, not on the Classic Era API.
- **Retail (later):** interface 120107 (12.1.7). Same code base; the .toc already
  lists both numbers.

## Midnight-era rules we design around
- No combat log for addons, so kills/damage/PvP stats cannot come from it.
- Inside instances during encounters, M+ and PvP matches, chat events arrive
  as "secret values" that addons cannot read. So loot is read from the loot
  window (LOOT_READY + LOOT_SLOT_CLEARED), not from loot chat messages.
- Every value that might be secret goes through `ns.Safe()` / `ns.IsSecret()`.
- Events that may not exist on a client are registered with pcall (`ns:On`).

## Layout
| File | Job |
|---|---|
| Core/Init.lua | namespace, event bus (`ns:On`), internal messages (`ns:Fire/Listen`), saved data, formatting |
| Core/Compat.lua | client detection, secret-value guards, item/spell/map wrappers |
| Core/Prices.lua | TSM (`TSM_API.GetCustomPriceValue`), Auctionator (`Auctionator.API.v1.GetAuctionPriceByItemLink`), vendor |
| Modules/Ledger.lua | every gold change, sorted by what was open (loot, vendor, mail/AH, repairs, flights, ...), stored per character per day |
| Modules/Session.lua | session gold, item value, gold per hour, XP per hour, time to level |
| Modules/Loot.lua | loot window capture, source type (mob, object, fishing, mining, ...) |
| Modules/Gathering.lua | ore/herb node positions, fishing spots, skinning yields per zone and creature type |
| Modules/Segments.lua | zone visits add up to farms (best farm by gold/h); dungeons, raids and PvP saved as runs |
| Data/Nodes.lua | GameObject ID -> node type, name, min skill (from GatherLite, MIT) |
| Libs/ | LibStub, CallbackHandler, HereBeDragons (map positions and pins); see Libs/THIRD_PARTY.md |
| UI/Pins.lua | node pins on world map and minimap |
| UI/Skin.lua, HUD.lua, MainWindow.lua | dark flat panels with gold trim, HUD bar, tabbed window |

## Saved data (LedgerOfAzerothDB, account wide)
`settings`, `chars[Name-Realm].days[YYYY-MM-DD] = {inc, exp}`, `farms[zone]`,
`runs[]`, `nodes[mapID][]`, `skinning[zone][creatureType][creature]`.

## Roadmap
1. **MVP (this version):** session gold/XP, loot list with vendor and AH value,
   gold per hour, daily/weekly/monthly profit, farms, best farm, runs, nodes,
   skinning.
2. **Sales (started in 0.1.4):** auction sales from mail invoices, vendor sales, highest sold item. Still to do: AH fees and deposits, buyouts.
   sold item, AH fees and deposits.
3. **Map (0.2.0):** node pins on world map and minimap via HereBeDragons, node types from GameObject IDs (GatherLite table), chests and fishing pools. Known spawn points (about 40,000, Wowhead data via GatherLite) shown alongside your own (0.2.1). Still to do: pin clustering.
   fishing pool detection.
4. **Crafting:** crafted items, material cost from TSM/Auctionator vs sale value.
5. **PvP/PvE stats:** battleground/arena results, honor, run history charts,
   loot per boss. Limited by the combat-log ban (no damage/kill counts).
6. **Retail port:** test on 12.x, Retail gathering spell IDs, currencies,
   M+ key levels, warband-wide totals.

## Must fix before 1.0
- Sales tab: AH sale quantity is wrong (shows x1 for a stack of 35 Copper Ore). Check how invoice/mail sale quantity is read (GetInboxInvoiceInfo count) and how stacks are summed.
