-- Loot capture from the loot window. Slots are read when the window opens
-- (LOOT_READY) and counted when each slot is taken (LOOT_SLOT_CLEARED), so
-- the addon does not need to parse loot chat messages, which Midnight-era
-- clients may hide from addons inside instances.
local _, ns = ...
local time, date = ns.Time, ns.Date
local Loot = {}
ns.Loot = Loot

local pending = {}   -- [slot] = { link, qty, sourceGUID }
local context        -- what we are looting: mob, object, fishing, mining, ...
local lootActive = false

local ITEM_SLOT = (Enum and Enum.LootSlotType and Enum.LootSlotType.Item) or 1
local MONEY_SLOT = (Enum and Enum.LootSlotType and Enum.LootSlotType.Money) or 2
local moneySlots = {}

local function sourceKind(guid)
  local unitType = ns.ParseGUID(guid)
  if unitType == "Creature" or unitType == "Vehicle" then return "mob" end
  if unitType == "GameObject" then return "object" end
  if unitType == "Item" then return "container" end
  return "other"
end

local function snapshot()
  wipe(pending)
  wipe(moneySlots)
  local n = GetNumLootItems()
  if ns.IsSecret(n) then return end
  -- The gathering module claims the loot if we just cast Mining, Skinning, etc.
  -- LOOT_READY can fire more than once per window, so only claim once.
  local fresh = not lootActive
  lootActive = true
  for slot = 1, n do
    local slotType = GetLootSlotType(slot)
    if slotType == MONEY_SLOT then moneySlots[slot] = true end
    if slotType == ITEM_SLOT then
      local link = ns.Safe(GetLootSlotLink(slot))
      local _, _, qty = GetLootSlotInfo(slot)
      local guid = ns.Safe((GetLootSourceInfo(slot)))
      if link then
        pending[slot] = { link = link, qty = ns.Safe(qty) or 1, guid = guid }
      end
    end
  end
  if fresh then
    context = ns.Gathering and ns.Gathering.ClaimLoot(pending) or nil
    if not context and IsFishingLoot and IsFishingLoot() then context = ns.Gathering.FishingContext() end
    if context and context.onOpen then context.onOpen(context, pending) end
  end
end

ns:On("LOOT_READY", snapshot)
ns:On("LOOT_OPENED", function() if not next(pending) then snapshot() end end)

-- Items that reach the bags can be reported by more than one event (e.g. a
-- boss item taken from the loot window also fires ENCOUNTER_LOOT_RECEIVED).
-- Count each link at most once per couple of seconds.
local recent = {}
local DIRECT = { quest = true, roll = true, boss = true }
local function record(link, qty, src, guid, ctx)
  local now = GetTime()
  local last = recent[link]
  local direct = DIRECT[src] or (last and DIRECT[last.src])
  if direct and last and now - last.t < 3 and last.qty == qty and last.src ~= src then return end
  recent[link] = { t = now, qty = qty, src = src }
  local entry = {
    t = time(),
    link = link,
    itemID = ns.ItemIDFromLink(link),
    qty = qty,
    src = src,
    guid = guid,
    zone = (ns.GetZoneName()),
  }
  ns:Fire("LOOT_ITEM", entry, ctx)
end
Loot.Record = record -- the simulator loots through here too

ns:On("LOOT_SLOT_CLEARED", function(_, slot)
  if moneySlots[slot] then
    moneySlots[slot] = nil
    ns.Ledger.ExpectGain("loot", 3)
  end
  local p = pending[slot]
  if not p then return end
  pending[slot] = nil
  record(p.link, p.qty, context and context.kind or sourceKind(p.guid), p.guid, context)
end)

-- A slot's contents changed while the window is open (e.g. stack updated).
ns:On("LOOT_SLOT_CHANGED", function(_, slot)
  slot = ns.Safe(slot)
  if not slot or not lootActive then return end
  local link = ns.Safe(GetLootSlotLink(slot))
  if not link then return end
  local _, _, qty = GetLootSlotInfo(slot)
  local guid = ns.Safe((GetLootSourceInfo(slot)))
  pending[slot] = { link = link, qty = ns.Safe(qty) or 1, guid = guid }
end)

-- Items that skip the loot window and go straight to the bags.
ns:On("QUEST_LOOT_RECEIVED", function(_, _, link, qty)
  link = ns.Safe(link)
  if link then record(link, ns.Safe(qty) or 1, "quest") end
end)

ns:On("LOOT_ITEM_ROLL_WON", function(_, link, qty)
  link = ns.Safe(link)
  if link then record(link, ns.Safe(qty) or 1, "roll") end
end)

-- Personal loot from bosses. The 5th argument is named itemName in the
-- API docs but on Retail it is the receiving player's name (GUESS: same in
-- Forever), so we keep only our own drops.
ns:On("ENCOUNTER_LOOT_RECEIVED", function(_, _, _, link, qty, who)
  link, who = ns.Safe(link), ns.Safe(who)
  if not link or not who then return end
  local me = UnitName("player")
  if who ~= me and Ambiguate(who, "short") ~= me then return end
  record(link, ns.Safe(qty) or 1, "boss")
end)

ns:On("LOOT_CLOSED", function()
  wipe(pending)
  context = nil
  lootActive = false
end)
