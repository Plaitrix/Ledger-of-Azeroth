# Third-party code in Ledger of Azeroth

| Path | From | License |
|---|---|---|
| Data/Nodes.lua | GatherLite's node object table (`scripts/nodes.lua`), original MIT-licensed code by Wuild | MIT (below) |
| Data/SeedNodes.lua | GatherLite's pre-collected Forever node coordinates (`plugins/database/data/forever.lua`); the coordinates themselves come from Wowhead (wowhead.com) | Shipped as in GatherLite; data credit to Wowhead |
| Modules/Gathering.lua | Cast tracking approach (match UNIT_SPELLCAST_SENT / SUCCEEDED by cast GUID) adapted from GatherLite | MIT (below) |
| Modules/Mailer.lua | Item kinds for mailing (trade goods subclasses, gem and fishing lists) and the send-12-stacks-then-next mail loop, adapted from AltGlance by bizzal70 | MIT (below) |
| Modules/Cooldowns.lua | Forever cooldown spell list and the way cooldowns are read, adapted from AltGlance by bizzal70 | MIT (below) |
| Libs/LibStub | LibStub | Public domain |
| Libs/CallbackHandler-1.0 | Ace3 Development Team | Ace3 BSD-style license, see Libs/Ace3-LICENSE.txt |
| Libs/HereBeDragons | HereBeDragons 2.0 by Nevcairiel (Forever snapshot as shipped in GatherLite) | BSD |

No GPL code from GatherLite (its route/navigation plugin) is included.

## GatherLite MIT license

```
MIT License

Copyright (c) 2019 Wuild

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## AltGlance MIT license

```
MIT License

Copyright (c) 2026 bizzal70

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
