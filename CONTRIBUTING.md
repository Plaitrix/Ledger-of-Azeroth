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

## Testing new features

Every feature ships with its own tests, so testing stays fast as Ledger grows:

- **Simulator** (`/loa simulate`): add a scenario with `ns.Sim.Add(id, name, expect, run)` that plays the feature's game moment through the real code and names the saved data it must change. The player's data is copied first and put back afterwards.
- **Test lab** (`/loa lab`): add a row with `ns.TestLab.Add(id, name, whatToLookFor, buttonText, fn)` for anything a person has to see or hear (popups, sounds, the arrow).
- **Layout check** (`/loa autotest`, `/loa autotest all`): needs nothing. New tabs and options pages are checked automatically for errors, overlapping or faint text and overlapping buttons.
- **Demo data** (`/loa demo`): add a part with `ns.Demo.Add(id, fn)` that fills the feature's saved data for one made-up day (`fn(c)` runs once per day, oldest first; `c.rnd`, `c.chance`, `c.item`, `c.played`). Every tab then has something to show without playing for weeks.
- **Data doctor** (`/loa doctor`): add a check with `ns.Doctor.Add(id, name, fn)` for the feature's saved data; `fn(fix)` returns problem lines and repairs them when `fix` is true.
- **Time**: read the time with `ns.Time()` / `ns.Date()` (every file starts with `local time, date = ns.Time, ns.Date`), so the time machine (`/loa time +1d`) can test day, week and month changes.
- **Timers**: use `ns.After(sec, fn)` and `ns.Ticker(sec, fn)`, never `C_Timer.After` / `C_Timer.NewTicker` directly, so an error in the callback lands in `/loa debug` and the error popup even when an error addon such as BugSack owns the game's error handler.
- **Theme colors**: paint text with the shared colors (`C.TEXT`, `C.SUB`, `W.ACCENT`...) or grays; never keep a copy of one, or the text keeps the old theme's color after a theme change.
- **Game functions**: run `python3 tools/api/check_api.py . <WoW-APIs-list>/data/forever.json` before each update. It checks every `C_` function against the Forever dump and writes `Core/ApiUsed.lua`, which `/loa selftest` checks in the game.
- **Guides**: the guide checker (`/loa guidecheck`) and playtest (`/loa playtest`) know every step check in `Modules/GuideSteps.lua`. A new kind of check gets a line in `GT.Check` and a way to play it in `GT.Playtest` (`Modules/GuideTools.lua`).
- **Your level**: read it with `ns.MyLevel()`, not `UnitLevel("player")`, where it decides what to show, so `/loa pretend` works.
- **Network**: send with `ns.Net.Send(kind, table, channel, target)` and receive with `ns.Net.On(kind, fn)`. `/loa fakeplayer` and `t_tools2.lua` test it with a fake second player.
- **Outside the game**: `bash tests/run.sh <WoW-APIs-list folder>` runs everything GitHub runs on each push: syntax, globals, luacheck (typos), combat log, game functions and every test in `tests/`. `tests/t_layout.lua <addon> all` is the layout check in every theme with the real letter widths of Ledger's fonts (`tests/lib/ui.lua`); its report is `tests/out/layout.txt`. After changing a font, run `python3 tools/fonts/metrics.py`.
- **Run everything** (`/loa testall`): self-test, simulator, data doctor and the layout check in every theme, then one summary. Every report is saved in `LedgerOfAzerothReports` at the next `/reload`.

## Releases

GitHub makes the zip by itself (`.github/workflows/release.yml`), after every check passes, and only when a build is needed. A push that does not raise the build number builds nothing, so testers and CurseForge followers are not flooded with builds.

- **Alpha, beta and release candidate**: set `## X-Release-Type: alpha`, `beta` or `rc` in the `.toc`. Raise `## X-Build` only when a batch of changes is ready to test. The push that raises it makes the pre-release `v<Version>-beta<X-Build>` on GitHub and uploads it to CurseForge as Alpha or Beta (rc goes up as Beta).
- **Stable**: never by itself. The owner gives the go in GitHub under Actions > Release > Run workflow, typing the version from the `.toc`. It is released on GitHub and uploaded to CurseForge as Release.
- **CurseForge setup**: the repository secret `CURSE` or `CF_API_KEY` (a CurseForge API token) and `## X-Curse-Project-ID: <id>` in the `.toc`. Without them the CurseForge step is skipped. If CurseForge has no game version named like the client (`1.60.1`), set the repository variable `CF_GAME_VERSIONS` to its id.

## Calling the game

Ask the game for names, realms, bags, items, quests, maps, waypoints and speech through `ns.Game` (Core/Game.lua), not with `C_Container`, `C_Item`, `C_QuestLog`, `C_Map` and the like. The Retail port then only changes that file. `tests/compat_check.lua` (part of `tests/run.sh`) fails when a file calls those functions directly more often than in `tests/compat_baseline.txt`. When you move old code over, lower the baseline with `lua5.1 tests/compat_check.lua . write`.

Forever lacks some old game functions. `tests/forever_missing.lua` lists them (from `/loa selftest` in the game): every test runs without them, and `tests/missing_check.lua` fails on a call that does not check first. After each selftest on a new client, compare its "not in this game" line with the list.
