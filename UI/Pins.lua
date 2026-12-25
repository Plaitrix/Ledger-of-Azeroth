-- Node pins on the world map and the minimap, drawn with HereBeDragons-Pins
-- (handles minimap rotation, shape, zoom and indoor maps).
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time, date = ns.Time, ns.Date
local Pins = {}
ns.Pins = Pins

local HBDPins = LibStub and LibStub("HereBeDragons-Pins-2.0", true)
local REF = "LedgerOfAzeroth"

local FALLBACK_ICONS = {
  Mining = "Interface\\Icons\\Trade_Mining",
  Herbalism = "Interface\\Icons\\Trade_Herbalism",
  Fishing = "Interface\\Icons\\Trade_Fishing",
  Container = "Interface\\Icons\\INV_Box_01",
}

-- Gathering professions by skill line: Mining 186, Herbalism 182, Fishing 356.
-- With "only my professions" on, nodes for a profession this character has
-- not learned are hidden (e.g. a miner/blacksmith sees no herbs).
local SKILL_LINES = { Mining = 186, Herbalism = 182, Fishing = 356 }
local known = {}

local function updateProfessions()
  wipe(known)
  if not (C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID) then return false end
  -- Skill data not loaded yet: show everything until it is.
  if C_SkillInfo.GetNumSkillLines and C_SkillInfo.GetNumSkillLines() == 0 then return false end
  for kind, id in pairs(SKILL_LINES) do
    local info = C_SkillInfo.GetSkillLineInfoByID(id)
    known[kind] = info and (info.rank or 0) > 0 or false
  end
  return true
end
Pins.KnownProfessions = known

local function enabled(kind)
  local s = ns.db.settings
  if s.pinFilter[kind] == false then return false end
  if s.pinsOnlyMyProfessions and SKILL_LINES[kind] and known[kind] == false then return false end
  return true
end

-- "Only these nodes": settings.nodeOnly = { [node name] = true }. Empty
-- shows every node.
function Pins.Shown(n)
  if not enabled(n.kind) then return false end
  local only = ns.db.settings.nodeOnly
  if only and next(only) and not only[n.name] then return false end
  return true
end
Pins.KindEnabled = enabled

local function itemIcon(itemID)
  if not itemID then return end
  if C_Item and C_Item.GetItemIconByID then
    local icon = C_Item.GetItemIconByID(itemID)
    if icon then return icon end
  end
  local getInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  return getInstant and select(5, getInstant(itemID))
end

-- Icon of the item a node gives: what you looted there, else what you have
-- looted from that node type, else its known main yield, else the profession.
local function iconFor(n)
  local icon = itemIcon(n.itemID)
    or itemIcon(n.objectID and ns.db.objectItems[n.objectID])
  if icon then return icon end
  local info = n.objectID and ns.NodeDB[n.objectID]
  if info and info[4] then
    if type(info[4]) == "number" then icon = itemIcon(info[4]) else icon = info[4] end
    if icon then return icon end
  end
  return FALLBACK_ICONS[n.kind] or "Interface\\Icons\\INV_Misc_QuestionMark"
end
Pins.IconFor = iconFor

local function onEnter(self)
  local n = self.node
  if not n then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(n.name, 1, 0.82, 0)
  local db = n.objectID and ns.NodeDB[n.objectID]
  local kindLine = n.kind
  if db and db[3] then kindLine = kindLine .. "  (skill " .. db[3] .. ")" end
  GameTooltip:AddLine(kindLine, 0.8, 0.8, 0.8)
  -- Skill-up colors (Classic rules): orange from the required skill,
  -- yellow at +25, green at +50, grey at +100.
  local req = db and db[3]
  if req and (n.kind == "Mining" or n.kind == "Herbalism") then
    GameTooltip:AddLine(string.format("|cffff8040%d-%d|r  |cffffff00%d-%d|r  |cff40c040%d-%d|r  |cff9d9d9d%d+|r",
      req, req + 24, req + 25, req + 49, req + 50, req + 99, req + 100))
    local info = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID and C_SkillInfo.GetSkillLineInfoByID(SKILL_LINES[n.kind])
    local rank = info and info.rank
    if rank and rank > 0 then
      local color, word
      if rank < req then color, word = "ff4040", "too low"
      elseif rank < req + 25 then color, word = "ff8040", "orange, always a skill-up"
      elseif rank < req + 50 then color, word = "ffff00", "yellow, usually a skill-up"
      elseif rank < req + 100 then color, word = "40c040", "green, sometimes a skill-up"
      else color, word = "9d9d9d", "grey, no skill-up" end
      GameTooltip:AddLine(string.format("Your skill %d: |cff%s%s|r", rank, color, word), 1, 1, 1)
    end
  end
  if n.seed then
    GameTooltip:AddLine("Known spawn point (Wowhead data)", 0.7, 0.7, 0.7)
  else
    GameTooltip:AddLine(string.format("You gathered here %d time%s", n.count, n.count == 1 and "" or "s"), 1, 1, 1)
  end
  local avg, gathered = ns.Gathering.Yield(n.name)
  if avg then
    GameTooltip:AddLine(string.format("Worth %s a gather on average (%d gathered)", ns.FormatMoney(avg, true), gathered), 1, 1, 1)
  end
  if n.last then GameTooltip:AddLine("Last seen " .. date("%Y-%m-%d %H:%M", n.last), 0.6, 0.6, 0.6) end
  if ns.WorldBook and not n.seed then
    local line, r, g, b = ns.WorldBook.NodeLine(n)
    if line then GameTooltip:AddLine(line, r, g, b, true) end
  end
  GameTooltip:AddLine("Ledger of Azeroth", 0.5, 0.5, 0.5)
  GameTooltip:Show()
end

local pools = { world = {}, mini = {} }

-- Round, borderless pins: the item icon is cut to a circle with a mask so it
-- reads as a small marker instead of a square button.
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local function getPin(which, i)
  local pool = pools[which]
  local f = pool[i]
  if not f then
    f = CreateFrame("Frame", nil, UIParent)
    f.shadow = f:CreateTexture(nil, "BACKGROUND")
    f.shadow:SetPoint("TOPLEFT", -1, 1)
    f.shadow:SetPoint("BOTTOMRIGHT", 1, -1)
    f.shadow:SetColorTexture(0, 0, 0, 0.55)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    if f.CreateMaskTexture then
      local mask = f:CreateMaskTexture()
      mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
      mask:SetAllPoints(f.icon)
      f.icon:AddMaskTexture(mask)
      local mask2 = f:CreateMaskTexture()
      mask2:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
      mask2:SetAllPoints(f.shadow)
      f.shadow:AddMaskTexture(mask2)
    end
    -- Theme parts: a ring around the icon and a soft glow behind it.
    local ART = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\"
    f.glow = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    f.glow:SetTexture(ART .. "glow_disc")
    f.glow:SetPoint("CENTER")
    if f.glow.SetBlendMode then f.glow:SetBlendMode("ADD") end
    f.ring = f:CreateTexture(nil, "OVERLAY")
    f.ring:SetTexture(ART .. "pin_ring")
    f.ring:SetPoint("TOPLEFT", -2, 2)
    f.ring:SetPoint("BOTTOMRIGHT", 2, -2)
    f:EnableMouse(true)
    f:SetScript("OnEnter", onEnter)
    f:SetScript("OnLeave", GameTooltip_Hide)
    pool[i] = f
  end
  local s = ns.db.settings
  local size = which == "world" and s.pinSizeWorld or s.pinSizeMinimap
  -- Pins follow the theme: size, ring and glow.
  local T = ns.Theme
  local m = T and T.Get and T.Get().map or {}
  size = size * (m.scale or 1)
  f:SetSize(size, size)
  local pc, ac = T and T.C("pin") or { 1, 1, 1 }, T and T.C("accent") or { 1, 1, 1 }
  f.ring:SetVertexColor(pc[1], pc[2], pc[3], m.ring or 0)
  f.ring:SetShown((m.ring or 0) > 0)
  f.glow:SetSize(size * 2, size * 2)
  f.glow:SetVertexColor(ac[1], ac[2], ac[3], m.glow or 0)
  f.glow:SetShown((m.glow or 0) > 0)
  return f
end

local HBD = LibStub and LibStub("HereBeDragons-2.0", true)

local function fill(which, mapID, add)
  local i = 0
  for _, n in ipairs(ns.Gathering.NodesForMap(mapID)) do
    if Pins.Shown(n) then
      i = i + 1
      local f = getPin(which, i)
      f.node = n
      f.icon:SetTexture(iconFor(n))
      local a = ns.db.settings.pinAlpha
      f:SetAlpha(n.seed and a * 0.75 or a)
      add(f, n)
    end
  end
  for j = i + 1, #pools[which] do pools[which][j]:Hide() end
  return i
end

-- World map: only the map being viewed (there are ~40,000 known spawns).
function Pins.RefreshWorld()
  if not HBDPins or not ns.db then return end
  HBDPins:RemoveAllWorldMapIcons(REF)
  if not ns.db.settings.pinsWorld or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
  local mapID = WorldMapFrame:GetMapID()
  fill("world", mapID, function(f, n)
    HBDPins:AddWorldMapIconMap(REF, f, mapID, n.x, n.y, 0)
  end)
end

-- Minimap: only the zone the player is in.
local miniMap
function Pins.RefreshMinimap(force)
  if not HBDPins or not ns.db then return end
  local mapID = HBD and HBD:GetPlayerZone()
  if mapID == miniMap and not force then return end
  miniMap = mapID
  HBDPins:RemoveAllMinimapIcons(REF)
  Pins.miniCount = 0
  if not ns.db.settings.pinsMinimap or not mapID then return end
  Pins.miniCount = fill("mini", mapID, function(f, n)
    f.near = nil
    f:EnableMouse(true)
    HBDPins:AddMinimapIconMap(REF, f, mapID, n.x, n.y, false, false)
  end)
  Pins.HideNear()
end

-- Minimap pins close to you fade out, so the game's own tracking dot (Find
-- Minerals, Find Herbs) is not covered and you can see whether the node is
-- really up. settings.pinHideYards = 0 turns this off. Routes are not pins
-- and stay.
function Pins.HideNear()
  local n = Pins.miniCount or 0
  if n == 0 or not HBD or not ns.db then return end
  local yards = ns.db.settings.pinHideYards or 0
  local pool = pools.mini
  local px, py, w, h
  if yards > 0 and miniMap then
    px, py = HBD:GetPlayerZonePosition()
    w, h = HBD:GetZoneSize(miniMap)
  end
  local active = px and py and w and h and w > 0 and h > 0
  local limit = yards * yards
  local alpha = ns.db.settings.pinAlpha
  for i = 1, n do
    local f = pool[i]
    local node = f.node
    if node and (f.near or f:IsShown()) then
      local near = false
      if active then
        local dx, dy = (node.x - px) * w, (node.y - py) * h
        near = dx * dx + dy * dy < limit
      end
      if near ~= (f.near or false) then
        f.near = near or nil
        f:SetAlpha(near and 0 or (node.seed and alpha * 0.75 or alpha))
        f:EnableMouse(not near)
      end
    end
  end
end

function Pins.Refresh()
  ns.Gathering.ClearMapCache()
  Pins.RefreshWorld()
  Pins.RefreshMinimap(true)
end

local pending = false
local function queueRefresh()
  if pending then return end
  pending = true
  ns.After(0.5, function() pending = false Pins.RefreshWorld() Pins.RefreshMinimap(true) end)
end

local function hookWorldMap()
  if not WorldMapFrame or Pins.hooked then return end
  Pins.hooked = true
  WorldMapFrame:HookScript("OnShow", ns.Guard(Pins.RefreshWorld, "map pins"))
  if WorldMapFrame.OnMapChanged then ns.Hook(WorldMapFrame, "OnMapChanged", Pins.RefreshWorld) end
end
ns:On("ADDON_LOADED", function(_, name) if name == "Blizzard_WorldMap" then hookWorldMap() end end)
ns:On("ZONE_CHANGED_NEW_AREA", function() Pins.RefreshMinimap() end)
ns:On("ZONE_CHANGED", function() Pins.RefreshMinimap() end)
ns:On("ZONE_CHANGED_INDOORS", function() Pins.RefreshMinimap() end)

-- Skill data can arrive a little after login; refresh pins when it changes.
local function onSkills()
  local before = (known.Mining and 1 or 0) + (known.Herbalism and 2 or 0) + (known.Fishing and 4 or 0)
  updateProfessions()
  local after = (known.Mining and 1 or 0) + (known.Herbalism and 2 or 0) + (known.Fishing and 4 or 0)
  if before ~= after then Pins.Refresh() end
end
ns:On("SKILL_LINES_CHANGED", onSkills)
ns:On("LEARNED_SPELL_IN_TAB", onSkills)
ns:On("SPELLS_CHANGED", onSkills)

ns:Listen("READY", function()
  if ns.Theme and ns.Theme.OnChange then ns.Theme.OnChange(function() Pins.Refresh() if ns.RoutePanel and ns.RoutePanel.DrawWorld then pcall(ns.RoutePanel.DrawWorld) end end) end
  ns.Ticker(0.25, Pins.HideNear) hookWorldMap() updateProfessions() ns.After(1, function() updateProfessions() Pins.Refresh() end) end)
ns:Listen("NODE_ADDED", queueRefresh)
