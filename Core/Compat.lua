-- Client differences (Forever 1.60.x vs Retail 12.x) and Midnight-era
-- "secret value" safety. Every read of data that Blizzard may hide from
-- addons goes through these wrappers.
local _, ns = ...

local build = select(4, GetBuildInfo())
ns.interface = build
ns.isForever = build > 16000 and build < 20000
ns.isRetail = build >= 120000

-- issecretvalue() exists on Midnight-era clients. A secret value cannot be
-- compared, concatenated or converted, so we must test before touching it.
local issecret = _G.issecretvalue
function ns.IsSecret(v)
  return issecret ~= nil and v ~= nil and issecret(v) == true
end

-- True only when a unit test (UnitIsAFK, UnitOnTaxi...) says yes and the
-- answer is not secret. In instances and boss fights the game can answer
-- with a secret boolean, which may not even be tested.
function ns.UnitYes(fn, unit)
  if type(fn) ~= "function" then return false end
  local ok, v = pcall(fn, unit or "player")
  if not ok or ns.IsSecret(v) or v == nil then return false end
  return v and true or false
end

-- Returns v, or nil if it is secret.
function ns.Safe(v)
  if ns.IsSecret(v) then return nil end
  return v
end

function ns.GetItemInfo(item)
  if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(item) end
  return GetItemInfo(item)
end

function ns.GetSpellName(spellID)
  if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(spellID) end
  if GetSpellInfo then return (GetSpellInfo(spellID)) end
end

function ns.GetPlayerMapPosition()
  if not (C_Map and C_Map.GetBestMapForUnit) then return end
  local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
  if not ok or not ns.Safe(mapID) then return end
  local ok2, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
  if not ok2 or not pos then return mapID end
  local x, y = pos:GetXY()
  if ns.IsSecret(x) or ns.IsSecret(y) then return mapID end
  return mapID, x, y
end

function ns.GetZoneName()
  local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  mapID = ns.Safe(mapID)
  if mapID then
    local info = C_Map.GetMapInfo(mapID)
    if info and info.name then return info.name, mapID end
  end
  return GetRealZoneText() or "Unknown", mapID
end

-- "Creature-0-1234-0-56-NPCID-SPAWN" -> "Creature", npcID
function ns.ParseGUID(guid)
  if type(guid) ~= "string" or ns.IsSecret(guid) then return end
  local unitType, _, _, _, _, npcID = strsplit("-", guid)
  return unitType, tonumber(npcID)
end

-- Is the mouse over a frame? MouseIsOver is missing in Forever, so fall back
-- to the frame's own IsMouseOver.
function ns.MouseOver(f)
  if not (f and f.IsVisible and f:IsVisible()) then return false end
  if MouseIsOver then return MouseIsOver(f) and true or false end
  if f.IsMouseOver then return f:IsMouseOver() and true or false end
  return false
end

-- Size for a window: bigger on big, sharp screens (where the game's UI is
-- small), never bigger than fits the screen. user is the size slider (1 = 100%).
-- Returns the scale to give the window.
function ns.FitScale(w, h, user)
  user = user or 1
  local auto = 1
  local sw, sh = UIParent and UIParent:GetWidth(), UIParent and UIParent:GetHeight()
  if not (sw and sh and sw > 0 and sh > 0) then return user end
  if ns.db and ns.db.settings and ns.db.settings.autoScale ~= false then
    -- Aim for a window about 62% of the screen high, from 100% up to 135%.
    auto = math.max(1, math.min(1.35, sh * 0.62 / h))
  end
  local fit = math.min(sw * 0.96 / w, sh * 0.94 / h)
  return math.max(0.5, math.min(auto * user, fit))
end

-- What a vendor sells at index i: link, price. Forever only has
-- C_MerchantFrame; GetMerchantItemInfo is the older clients' way.
function ns.MerchantItem(i)
  local link = GetMerchantItemLink and GetMerchantItemLink(i)
  if type(link) ~= "string" or ns.IsSecret(link) then return nil end
  local price
  if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
    local ok, r = pcall(C_MerchantFrame.GetItemInfo, i)
    if ok and type(r) == "table" then price = r.price end
  elseif GetMerchantItemInfo then
    local ok, _, _, p = pcall(GetMerchantItemInfo, i)
    if ok then price = p end
  end
  if ns.IsSecret(price) or type(price) ~= "number" then price = nil end
  return link, price
end
