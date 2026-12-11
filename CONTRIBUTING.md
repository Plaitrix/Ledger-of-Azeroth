# Contributing to Ledger of Azeroth

Fixes, ideas and bug reports are welcome.

## Reporting a bug

Say what you did, what you expected and what happened. Type `/loa debug` in game and paste the report it gives you. A screenshot helps.

## Sending a change

1. Fork the repository and make a branch for your change.
2. Keep a change to one thing, and describe why it is needed.
3. Test it in game on WoW Forever before you open a pull request.

A few rules the code follows:

- Never assign Blizzard globals. It taints protected actions such as the Escape key. The addon only writes its slash commands, key binding labels and `LedgerOfAzerothDB`.
- Read game values that may be secret inside instances through `ns.Safe()` and `ns.IsSecret()`.
- Register game events with `ns:On`, and hook game functions with `ns.Hook`, so an error in one feature cannot stop the others.
- Do not copy code from addons that are not MIT, BSD or public domain. If you bring in such code, add it to `Libs/THIRD_PARTY.md` with its license text.

## License of contributions

Ledger of Azeroth is All Rights Reserved (see [LICENSE](LICENSE)). By sending a contribution you allow the author to use it in the addon under those terms. You keep the credit for your work, and contributors are named in the changelog.
