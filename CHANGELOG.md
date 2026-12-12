# Changelog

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
