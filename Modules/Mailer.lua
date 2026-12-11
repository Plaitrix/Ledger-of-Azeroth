-- Mailer: sends materials to the right character. Each kind of material
-- (ore, herbs, cloth...) goes to the character you picked for it in
-- Options > Mail, and single items can have their own target. At the
-- mailbox the "Send to alts" panel shows what goes where; one press sends
-- it all, 12 stacks per mail.
--
-- The item kinds and the mail-sending loop are adapted from AltGlance by
-- bizzal70 (MIT, see Libs/THIRD_PARTY.md).
local _, ns = ...
local M = {}
ns.Mailer = M

local PER_MAIL = ATTACHMENTS_MAX_SEND or 12
local SUBJECT = "Ledger of Azeroth"

local CLASS = (Enum and Enum.ItemClass) or {}
local SUB = (Enum and Enum.ItemTradeGoodsSubclass) or {}
local TRADE_GOODS = CLASS.Tradegoods or 7
local WEAPON, ARMOR, GEM, RECIPE = CLASS.Weapon or 2, CLASS.Armor or 4, CLASS.Gem or 3, CLASS.Recipe or 9
local JEWELCRAFTING = SUB.Jewelcrafting or 4

-- The original game's gems and pearls (Forever files most gems under
-- trade goods, "Other").
local GEM_IDS = {}
for _, id in ipairs({ 774, 818, 1210, 1206, 1705, 1529, 3864, 7909, 7910, 12799, 12361, 12364, 12800,
  11754, 5498, 5500, 7971, 13926, 12363 }) do GEM_IDS[id] = true end
-- Fishing catches that are not named "Raw ...".
local FISH = {}
for _, n in ipairs({ "Oily Blackmouth", "Firefin Snapper", "Stonescale Eel", "Deviate Fish", "Darkclaw Lobster",
  "Winter Squid", "Lightning Eel", "Large Raw Mightfish", "Spinefin Halibut", "Feltail", "Bloodfin Catfish",
  "Small Barnacled Clam", "Thick-shelled Clam", "Big-mouth Clam", "Soft-shelled Clam" }) do FISH[n] = true end

local function goods(sub) return function(c, s) return c == TRADE_GOODS and s == sub end end
local OWN_SUB = {}
for _, s in ipairs({ SUB.MetalAndStone or 7, SUB.Herb or 9, SUB.Leather or 6, SUB.Cloth or 5,
  SUB.Enchanting or 12, SUB.Elemental or 10, JEWELCRAFTING }) do OWN_SUB[s] = true end
local function isFish(c, name)
  return type(name) == "string" and (FISH[name] or (name:sub(1, 4) == "Raw " and (c == TRADE_GOODS or c == 0)))
end

-- Order matters: the first kind that matches an item claims it.
M.KINDS = {
  { key = "fish", label = "Fishing catch", match = function(c, _, _, _, name) return isFish(c, name) end },
  { key = "ore", label = "Ore, bars and stone", match = goods(SUB.MetalAndStone or 7) },
  { key = "herb", label = "Herbs", match = goods(SUB.Herb or 9) },
  { key = "leather", label = "Leather and hides", match = goods(SUB.Leather or 6) },
  { key = "cloth", label = "Cloth", match = goods(SUB.Cloth or 5) },
  { key = "enchanting", label = "Enchanting materials", match = goods(SUB.Enchanting or 12) },
  { key = "elemental", label = "Elemental", match = goods(SUB.Elemental or 10) },
  { key = "gems", label = "Gems", match = function(c, s, _, id)
    return GEM_IDS[id] or c == GEM or (c == TRADE_GOODS and s == JEWELCRAFTING) end },
  { key = "recipes", label = "Recipes and patterns", match = function(c) return c == RECIPE end },
  { key = "disenchant", label = "Gear to disenchant (green to purple, not bound)", match = function(c, _, q)
    return (c == WEAPON or c == ARMOR) and type(q) == "number" and q >= 2 and q <= 4 end },
  { key = "other", label = "Other trade goods", match = function(c, s, _, id, name)
    return c == TRADE_GOODS and not OWN_SUB[s] and not GEM_IDS[id] and not isFish(c, name) end },
}
local KIND = {}
for _, k in ipairs(M.KINDS) do KIND[k.key] = k end
function M.KindLabel(key) return KIND[key] and KIND[key].label or key end

local function S() return ns.db.settings end
function M.Settings()
  local s = S()
  s.mailRules = s.mailRules or {}  -- [kind] = recipient
  s.mailItems = s.mailItems or {}  -- [itemID] = recipient, or false = never send
  s.mailNever = s.mailNever or {}  -- [charKey] = { [itemID] = true }: never send from that character
  if s.mailKeepOwn == nil then s.mailKeepOwn = true end
  -- Off by default: send automatically when the Send Mail tab opens, and
  -- send gold above goldKeep (gold) to goldTo unless it holds goldCap.
  if s.mailAuto == nil then s.mailAuto = false end
  if s.goldSend == nil then s.goldSend = false end
  s.goldKeep = s.goldKeep or 100
  s.goldCap = s.goldCap or 0
  return s
end

---------------------------------------------------------------------------
-- Recipients: your characters (by key) and bank alts typed in by name
-- ("alt:<name>").
---------------------------------------------------------------------------
-- The name mail goes to. Forever: the full "First Last" name (first names
-- are not unique there). Elsewhere: Name, or Name-Realm on another realm.
function M.MailName(r)
  if type(r) ~= "string" then return end
  if r:sub(1, 4) == "alt:" then return r:sub(5) end
  local c = ns.db.chars[r]
  if not c then return end
  local name, realm = r:match("^([^%-]+)%-(.*)$")
  if ns.isForever then return c.fullName or name end
  if realm and realm ~= GetRealmName() then return name .. "-" .. realm:gsub("%s", "") end
  return name
end
function M.Label(r)
  if type(r) ~= "string" then return "-" end
  if r:sub(1, 4) == "alt:" then return r:sub(5) .. " (bank alt)" end
  return ns.db.chars[r] and ns.CharLabel(r) or r
end

-- Can this character mail that one: not yourself, same faction and same
-- server when we know them.
local function reachable(key)
  if key == ns.charKey then return false end
  if key:sub(1, 4) == "alt:" then return true end
  local c, me = ns.db.chars[key], ns.char
  if not c or c.legacy then return false end
  if ns.isForever and not (c.fullName and c.fullName:find(" ")) then return false end
  if c.faction and me.faction and c.faction ~= me.faction then return false end
  if c.server and me.server and c.server ~= me.server then return false end
  return true
end
M.Reachable = reachable

-- Every recipient you can pick in options: { key, label }.
function M.Recipients(includeSelf)
  local list, seen = {}, {}
  for key, c in pairs(ns.db.chars) do
    if not c.legacy and (includeSelf or key ~= ns.charKey) then
      list[#list + 1] = { key, ns.CharLabel(key) } seen[ns.CharID(key) or key] = true
    end
  end
  for id, name in pairs(S().bankAlts or {}) do
    if not seen[id] and not seen[ns.CharID(name) or ""] then
      local mine = false
      for key in pairs(ns.db.chars) do if ns.SameChar and ns.SameChar(key, id) then mine = true end end
      if not mine then list[#list + 1] = { "alt:" .. name, name .. " (bank alt)" } end
    end
  end
  table.sort(list, function(a, b) return a[2] < b[2] end)
  return list
end

---------------------------------------------------------------------------
-- What goes where
---------------------------------------------------------------------------
-- Items this character's own recipes use (kept unless an item rule says
-- otherwise).
local function ownReagents()
  local used = {}
  for _, r in pairs(ns.db.crafting or {}) do
    if r.known and r.known[ns.charKey] then
      for _, rg in ipairs(r.reagents or {}) do used[rg[1] or rg.itemID or 0] = true end
    end
  end
  return used
end

local function bags()
  local list = { 0, 1, 2, 3, 4 }
  local idx = Enum and Enum.BagIndex
  if idx and type(idx.ReagentBag) == "number" then list[#list + 1] = idx.ReagentBag end
  return list
end

-- Who should get this item, and why: recipient, kind key (or "item").
-- Recipe items say which profession they are for (item class Recipe,
-- subclass = profession). Books (0) belong to none.
local RECIPE_PROF = { [1] = "Leatherworking", [2] = "Tailoring", [3] = "Engineering", [4] = "Blacksmithing",
  [5] = "Cooking", [6] = "Alchemy", [7] = "First Aid", [8] = "Enchanting", [9] = "Fishing",
  [10] = "Jewelcrafting", [11] = "Inscription" }
function M.RecipeProfession(classID, subID)
  if classID ~= RECIPE or not RECIPE_PROF[subID] then return end
  local english, localName = RECIPE_PROF[subID], nil
  if C_Item and C_Item.GetItemSubClassInfo then
    local ok, n = pcall(C_Item.GetItemSubClassInfo, classID, subID)
    if ok and type(n) == "string" and n ~= "" then localName = n end
  end
  return localName or english, english
end
local function hasProfession(c, a, b)
  for _, p in ipairs(c and c.professions or {}) do
    if p.name == a or p.name == b then return p.level or 0 end
  end
end
-- Does this character already know the recipe an item teaches? Recipe
-- items are named "Pattern: Red Linen Robe"; the recipe is "Red Linen Robe".
-- nil when their recipe list for the profession was never read.
function M.KnowsRecipe(c, a, b, itemName)
  local lists = c and c.knownRecipes
  local list = lists and (lists[a] or lists[b])
  if not list or type(itemName) ~= "string" then return nil end
  local recipe = itemName:match("^[^:]+:%s*(.+)$") or itemName
  return list[recipe:lower()] == true
end
-- Who should get a recipe for this profession. Returns the character, or
-- nil plus why: "self" (the character you are on has the profession and
-- does not know it), "known" (everyone with it knows it), "none".
function M.CrafterFor(a, b, itemName)
  if hasProfession(ns.char, a, b) and not M.KnowsRecipe(ns.char, a, b, itemName) then return nil, "self" end
  local best, bestLevel, anyone
  for key, c in pairs(ns.db.chars) do
    local level = not c.legacy and key ~= ns.charKey and hasProfession(c, a, b)
    if level and M.Reachable(key) then
      anyone = true
      if not M.KnowsRecipe(c, a, b, itemName) and (not best or level > bestLevel or (level == bestLevel and key < best)) then
        best, bestLevel = key, level
      end
    end
  end
  if best then return best end
  return nil, (anyone or hasProfession(ns.char, a, b)) and "known" or "none"
end

function M.TargetFor(id, classID, subID, quality, name)
  local s = M.Settings()
  local never = s.mailNever[ns.charKey]
  if never and never[id] then return nil, "never" end
  local rule = s.mailItems[id]
  if rule == false then return nil, "neverall" end
  -- Another character asked for this item (the wanted list).
  if ns.Inventory and not (s.wanted and s.wanted[ns.charKey] and s.wanted[ns.charKey][id]) then
    for key, list in pairs(s.wanted or {}) do
      if key ~= ns.charKey and list[id] and M.Reachable(key) then
        local missing = ns.Inventory.Missing(key, id) - ((M.allocated and M.allocated[key .. ":" .. id]) or 0)
        if missing > 0 then return key, "want", "Wanted by " .. M.Label(key) end
      end
    end
  end
  if rule then return rule, "item" end
  for _, k in ipairs(M.KINDS) do
    if k.match(classID, subID, quality, id, name) then
      local to = s.mailRules[k.key]
      local prof, english = M.RecipeProfession(classID, subID)
      if to == "@prof" then
        if not prof then return nil, k.key, "Not for a profession, so no one to send it to." end
        local who, why = M.CrafterFor(prof, english, name)
        if why == "self" then return nil, "keepprof", "this character has " .. prof .. " and does not know it yet" end
        if why == "known" then return nil, k.key, "All your characters with " .. prof .. " already know this one. Sell it?" end
        if not who then return nil, k.key, "None of your characters has " .. prof .. " (log in on them once)." end
        return who, k.key, prof .. " recipe"
      elseif to and prof and M.KnowsRecipe(ns.db.chars[to], prof, english, name) then
        return nil, k.key, M.Label(to) .. " already knows this one."
      end
      return to, k.key
    end
  end
end

-- The plan: { [recipient] = { stacks = { {bag, slot, id, count, link} }, items = { [id] = {link, qty, kind} } } },
-- plus kept = { [id] = { link, qty, why } } for items that stay. Items of a
-- known kind with no one picked for it are in plan.__none (never sent).
function M.Plan()
  local s = M.Settings()
  local plan, kept = {}, {}
  if not (C_Container and C_Item and C_Item.GetItemInfoInstant) then return plan, kept end
  local own = s.mailKeepOwn and ownReagents() or {}
  M.allocated = {} -- wanted items already put in this plan: [key:id] = count
  for _, bag in ipairs(bags()) do
    local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
    for slot = 1, (okN and ns.Safe(n)) or 0 do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      local id = info and ns.Safe(info.itemID)
      if id and not info.isBound and not info.isLocked then
        local ok, _, _, _, _, _, classID, subID = pcall(C_Item.GetItemInfoInstant, id)
        local link = ns.Safe(info.hyperlink)
        local name = type(link) == "string" and link:match("%[(.-)%]") or nil
        if ok then
          local to, why, note = M.TargetFor(id, classID, subID, info.quality, name)
          local count = info.stackCount or 1
          if why == "keepprof" then
            kept[id] = kept[id] or { link = link, qty = 0, why = note }
            kept[id].qty = kept[id].qty + count
          elseif why == "never" or why == "neverall" then
            kept[id] = kept[id] or { link = link, qty = 0, why = why == "never" and "on this character's never-send list"
              or "never sent from any character" }
            kept[id].qty = kept[id].qty + count
          elseif not to and why and why ~= "item" then
            local u = plan.__none or { stacks = {}, items = {} }
            plan.__none = u
            local it = u.items[id] or { link = link, qty = 0, kind = why, note = note }
            it.qty = it.qty + count
            u.items[id] = it
          elseif to and why ~= "item" and why ~= "want" and own[id] then
            kept[id] = kept[id] or { link = link, qty = 0, why = "your recipes use it" }
            kept[id].qty = kept[id].qty + count
          elseif to and reachable(to) then
            local p = plan[to] or { stacks = {}, items = {} }
            plan[to] = p
            -- A want gets only what is still missing: a bigger stack is
            -- split when it is sent (part = true).
            local part
            if why == "want" and M.CanSplit() then
              local left = ns.Inventory.Missing(to, id) - (M.allocated[to .. ":" .. id] or 0)
              if left > 0 and left < count then count, part = left, true end
            end
            p.stacks[#p.stacks + 1] = { bag = bag, slot = slot, id = id, count = count, want = why == "want", part = part }
            if why == "want" then M.allocated[to .. ":" .. id] = (M.allocated[to .. ":" .. id] or 0) + count end
            local it = p.items[id] or { link = link, qty = 0, kind = why, note = note }
            it.qty = it.qty + count
            p.items[id] = it
          end
        end
      end
    end
  end
  return plan, kept
end

---------------------------------------------------------------------------
-- Gold: everything above "keep" goes to the gold character, but never past
-- their limit (what they had when last seen plus what was sent since).
---------------------------------------------------------------------------
local POSTAGE = 30
-- Returns amount (copper) or nil, and a line that says why.
function M.GoldPlan()
  local s = M.Settings()
  if not s.goldSend then return nil end
  local to = s.goldTo
  if not to then return nil, "Gold: pick who gets it in Options > Mail." end
  if to == ns.charKey then return nil, "Gold: this is the gold character." end
  if not reachable(to) then return nil, "Gold: can't mail " .. M.Label(to) .. " from here." end
  local keep = (s.goldKeep or 0) * 10000
  local excess = GetMoney() - keep - POSTAGE
  if excess < 10000 then
    return nil, "Gold: you have less than " .. ns.FormatMoney(keep + 10000, true) .. ", nothing to send."
  end
  local c = ns.db.chars[to]
  local cap = (s.goldCap or 0) * 10000
  if cap > 0 and c and c.gold then
    local has = c.gold + (c.goldIncoming or 0)
    if has >= cap then
      return nil, "Gold: " .. M.Label(to) .. " already has " .. ns.FormatMoney(has, true) .. " (limit " .. ns.FormatMoney(cap, true) .. "), not sending."
    end
    excess = math.min(excess, cap - has)
  end
  excess = excess - excess % 10000 -- whole gold
  if excess < 10000 then return nil end
  return excess, "Gold: send " .. ns.FormatMoney(excess, true) .. " to " .. M.Label(to) .. ", keep " .. ns.FormatMoney(keep, true) .. "."
end
-- The character logged in: its real gold is known again.
ns:Listen("READY", function() if ns.char then ns.char.goldIncoming = nil end end)

-- Never-send list of this character: add or remove an item, and read it.
function M.SetNever(id, on, charKey)
  local s = M.Settings()
  local k = charKey or ns.charKey
  s.mailNever[k] = s.mailNever[k] or {}
  s.mailNever[k][id] = on and true or nil
  ns:Fire("MAILER_UPDATE")
end
function M.IsNever(id) local n = M.Settings().mailNever[ns.charKey] return n and n[id] or false end
-- "12345", an item link, or a name the addon has seen -> itemID.
function M.ItemFromText(text)
  if type(text) ~= "string" then return end
  text = text:gsub("^%s+", ""):gsub("%s+$", "")
  local id = tonumber(text) or tonumber(text:match("item:(%d+)"))
  if id then return id end
  if ns.db.itemNames and ns.db.itemNames[text] then return ns.db.itemNames[text] end
  if C_Item and C_Item.GetItemInfoInstant then
    local ok, found = pcall(C_Item.GetItemInfoInstant, text)
    if ok and type(found) == "number" then return found end
  end
end

function M.MailCount(plan)
  local n = 0
  for r, p in pairs(plan) do if r ~= "__none" then n = n + math.ceil(#p.stacks / PER_MAIL) end end
  if M.GoldPlan() then n = n + 1 end
  return n
end

---------------------------------------------------------------------------
-- Sending
---------------------------------------------------------------------------
local sending -- { order = {recipients}, mails, stacks, pending, skip = {} }

local function attachedCount()
  local n = 0
  for i = 1, PER_MAIL do
    local ok, name = pcall(GetSendMailItem, i)
    if ok and name then n = n + 1 end
  end
  return n
end

local function finish(msg)
  if sending and not msg then
    msg = ("Sent %d stack%s in %d mail%s."):format(sending.stacks, sending.stacks == 1 and "" or "s",
      sending.mails, sending.mails == 1 and "" or "s")
  end
  sending = nil
  if msg then ns.Print(msg) end
  ns:Fire("MAILER_UPDATE")
end

function M.IsSending() return sending ~= nil end
function M.IsReady() return M.ready ~= nil end

-- Send the mail that is set up, and watch that the game answers. When it
-- does not (some steps only work straight from a click), the mail stays as
-- it is and one more press on Send finishes it.
local function post(name, subject)
  sending.to, sending.subject = name, subject
  local token = {}
  sending.wait = token
  SendMail(name, subject, "")
  C_Timer.After(4, function()
    if sending and sending.wait == token then
      M.ready = sending
      sending = nil
      ns.Print("The mail is ready. Press Send once more to send it.")
      ns:Fire("MAILER_UPDATE")
    end
  end)
end

local function splitFn() return (C_Container and C_Container.SplitContainerItem) or SplitContainerItem end
function M.CanSplit() return splitFn() ~= nil and M.Settings().mailWholeStacks ~= true end

-- An empty slot in a normal bag (not a profession or reagent bag).
local function freeSlot()
  for bag = 0, 4 do
    local okF, free, family = pcall(C_Container.GetContainerNumFreeSlots, bag)
    if okF and (ns.Safe(free) or 0) > 0 and (family == nil or family == 0) then
      local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
      for slot = 1, (okN and ns.Safe(n)) or 0 do
        if not C_Container.GetContainerItemInfo(bag, slot) then return bag, slot end
      end
    end
  end
end

local sendNext
-- Stacks marked "part" are split into a free bag slot first, and the new
-- small stack is what gets mailed. Returns true while a split is settling
-- (sendNext runs again by itself).
local function prepareSplits(plan, to)
  local list = plan[to].stacks
  for i = #list, 1, -1 do
    local st = list[i]
    if st.part then
      local key = to .. ":" .. st.id
      local sp = sending.split[key]
      if not sp then
        local bag, slot = freeSlot()
        if not bag then
          table.remove(list, i)
          if not sending.noRoom then
            sending.noRoom = true
            ns.Print("Splitting a stack needs one free bag slot. Free one up to send only the wanted amount.")
          end
        else
          ClearCursor()
          splitFn()(st.bag, st.slot, st.count)
          C_Container.PickupContainerItem(bag, slot)
          if CursorHasItem() then ClearCursor() end
          sending.split[key] = { bag = bag, slot = slot, count = st.count, tries = 0 }
          C_Timer.After(0.7, sendNext)
          return true
        end
      else
        local info = C_Container.GetContainerItemInfo(sp.bag, sp.slot)
        if info and ns.Safe(info.itemID) == st.id and (info.stackCount or 1) == sp.count and not info.isLocked then
          -- Mail the split stack, and nothing else from that slot.
          for _, p in pairs(plan) do
            for j = #p.stacks, 1, -1 do
              local o = p.stacks[j]
              if o ~= st and o.bag == sp.bag and o.slot == sp.slot then table.remove(p.stacks, j) end
            end
          end
          st.bag, st.slot, st.part = sp.bag, sp.slot, nil
        elseif sp.tries < 6 then
          sp.tries = sp.tries + 1
          C_Timer.After(0.5, sendNext)
          return true
        else
          for j = #list, 1, -1 do if list[j] == st then table.remove(list, j) end end
          ns.Print("Could not split the stack, so that item was left out.")
        end
      end
    end
  end
  return false
end

sendNext = function()
  if not sending then return end
  local plan = M.Plan()
  local to
  for _, r in ipairs(sending.order) do
    if plan[r] and #plan[r].stacks > 0 and not sending.skip[r] then to = r break end
  end
  if SendMailFrame and SendMailFrame.IsShown and not SendMailFrame:IsShown() then
    return finish("Open the Send Mail tab first, then press Send again.")
  end
  -- Items done: the gold last (postage is paid by then).
  if not to and sending.gold and not sending.goldDone then
    sending.goldDone = true
    local amount = M.GoldPlan()
    local s = M.Settings()
    local name = amount and M.MailName(s.goldTo)
    if not (amount and name) then return finish() end
    if attachedCount() > 0 then return finish("The mail already has items on it. Send or clear it first.") end
    SetSendMailMoney(amount)
    sending.pending, sending.goldTo, sending.goldAmount = 0, s.goldTo, amount
    post(name, SUBJECT .. ": gold")
    return
  end
  if not to then return finish() end
  if SendMailFrame and SendMailFrame.IsShown and not SendMailFrame:IsShown() then
    return finish("Open the Send Mail tab first, then press Send again.")
  end
  if attachedCount() > 0 then
    return finish("The mail already has items on it. Send or clear it first.")
  end
  local name = M.MailName(to)
  if not name then sending.skip[to] = true return sendNext() end
  if prepareSplits(plan, to) then return end
  if #plan[to].stacks == 0 then sending.skip[to] = true return sendNext() end
  local attached, wants = 0, {}
  for _, st in ipairs(plan[to].stacks) do
    if attached >= PER_MAIL then break end
    ClearCursor()
    C_Container.PickupContainerItem(st.bag, st.slot)
    ClickSendMailItemButton(attached + 1)
    if CursorHasItem() then ClearCursor() else
      attached = attached + 1
      if st.want then wants[#wants + 1] = { id = st.id, count = st.count } end
    end
  end
  if attached == 0 then return finish("The game would not attach the items.") end
  local okP, price = pcall(GetSendMailPrice)
  if okP and ns.Safe(price) and price > GetMoney() then
    if ClearSendMail then pcall(ClearSendMail) end
    return finish("Not enough money for the postage (" .. ns.FormatMoney(price) .. ").")
  end
  sending.pending, sending.toKey, sending.wants = attached, to, wants
  post(name, SUBJECT)
end

-- Send everything in the plan (or only to one recipient), gold included
-- when it is turned on (not with "only").
function M.Send(only, quiet)
  if sending then return end
  -- A mail that was set up but did not go: this click sends it.
  if M.ready then
    local r = M.ready
    M.ready = nil
    if r.to and (attachedCount() > 0 or r.goldAmount) then
      sending = r
      if r.goldAmount then SetSendMailMoney(r.goldAmount) end
      post(r.to, r.subject or SUBJECT)
      ns:Fire("MAILER_UPDATE")
      return
    end
  end
  local plan = M.Plan()
  local order = {}
  for r in pairs(plan) do if r ~= "__none" and (not only or r == only) then order[#order + 1] = r end end
  table.sort(order)
  local gold = not only and M.GoldPlan()
  if #order == 0 and not gold then if not quiet then ns.Print("Nothing to send.") end return end
  sending = { order = order, mails = 0, stacks = 0, skip = {}, split = {}, gold = gold and true }
  sendNext()
end

ns:On("MAIL_SEND_SUCCESS", function()
  if not sending then return end
  sending.wait = nil
  sending.mails = sending.mails + 1
  sending.stacks = sending.stacks + (sending.pending or 0)
  sending.pending = nil
  if ns.Inventory then
    local key = sending.goldAmount and sending.goldTo or sending.toKey
    if key and ns.db.chars[key] then ns.Inventory.NoteMailTo(key) end
    for _, w in ipairs(sending.wants or {}) do ns.Inventory.NoteSent(sending.toKey, w.id, w.count) end
    sending.wants = nil
  end
  if sending.goldAmount then
    local c = ns.db.chars[sending.goldTo]
    if c then c.goldIncoming = (c.goldIncoming or 0) + sending.goldAmount end
    ns.Print("Sent " .. ns.FormatMoney(sending.goldAmount) .. " to " .. M.Label(sending.goldTo) .. ".")
    sending.goldAmount = nil
  end
  C_Timer.After(0.5, sendNext) -- the bags catch up first
end)
ns:On("MAIL_FAILED", function()
  if not sending then return end
  sending.wait = nil
  if ClearSendMail then pcall(ClearSendMail) end
  finish("A mail did not go, so sending stopped.")
end)
-- Automatic: once per mailbox visit, as soon as the Send Mail tab shows.
local autoTicker
local function stopAuto() if autoTicker then autoTicker:Cancel() autoTicker = nil end end
ns:On("MAIL_SHOW", function()
  stopAuto()
  if not M.Settings().mailAuto or not C_Timer.NewTicker then return end
  local tries = 0
  autoTicker = C_Timer.NewTicker(0.5, function()
    tries = tries + 1
    if tries > 600 then return stopAuto() end
    if sending or not (SendMailFrame and SendMailFrame:IsShown()) then return end
    stopAuto()
    M.Send(nil, true)
  end)
end)
ns:On("MAIL_CLOSED", function()
  stopAuto()
  M.ready = nil
  if sending then finish("The mailbox was closed, so sending stopped.") end
end)
