-- Map notes: your own notes on the world map and minimap ("good herb loop
-- starts here", "rare spawns by the tower"). Click a note: Ledger's arrow
-- points to it. Shift-right-click: delete it.
--
--   db.mapNotes[mapID] = { { x, y, text, t }, ... }
--   /loa note <text>   a note where you stand
--   /loa note list     notes on this map
--   /loa note clear    delete the note nearest to you
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local time = ns.Time
local MN = {}
ns.MapNotes = MN

local REF = "LedgerOfAzerothNotes"
local ICON = "Interface\\Icons\\INV_Misc_Note_01"
local HBDPins = LibStub and LibStub("HereBeDragons-Pins-2.0", true)
local HBD = LibStub and LibStub("HereBeDragons-2.0", true)
local pools = { world = {}, mini = {} }
local MAX_TEXT = 120

local function list(map)
  ns.db.mapNotes = ns.db.mapNotes or {}
  if not map then return {} end
  ns.db.mapNotes[map] = ns.db.mapNotes[map] or {}
  return ns.db.mapNotes[map]
end

function MN.Add(map, x, y, text)
  text = tostring(text or ""):gsub("[|%c]", ""):sub(1, MAX_TEXT)
  if not (map and x and y) or text == "" then return nil end
  local n = { x, y, text, ns.Time() }
  local l = list(map)
  l[#l + 1] = n
  MN.Refresh()
  return n
end

function MN.Remove(map, note)
  local l = list(map)
  for i, n in ipairs(l) do if n == note then table.remove(l, i) MN.Refresh() return true end end
  return false
end

-- The note nearest to (x, y) on a map, and its distance in map units.
function MN.Nearest(map, x, y)
  local best, bestD
  for _, n in ipairs(list(map)) do
    local d = ((n[1] - x) ^ 2 + (n[2] - y) ^ 2) ^ 0.5
    if not bestD or d < bestD then best, bestD = n, d end
  end
  return best, bestD
end

local function onEnter(self)
  local n = self.note
  if not n then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:AddLine(n[3], 1, 0.82, 0, true)
  GameTooltip:AddLine(string.format("%.1f, %.1f  ·  %s", n[1] * 100, n[2] * 100, date("%Y-%m-%d", n[4] or 0)), 0.7, 0.7, 0.7)
  GameTooltip:AddLine("Click: point the arrow here. Shift-right-click: delete.", 0.5, 0.5, 0.5)
  GameTooltip:AddLine("Ledger of Azeroth note", 0.5, 0.5, 0.5)
  GameTooltip:Show()
end

local function onClick(self, button)
  local n, map = self.note, self.map
  if not n then return end
  if button == "RightButton" and IsShiftKeyDown() then
    MN.Remove(map, n)
    ns.Print("Note deleted: " .. n[3])
  elseif button == "LeftButton" and ns.Arrow then
    ns.Arrow.Set(map, n[1], n[2], n[3])
  end
end

local function pin(which, i)
  local f = pools[which][i]
  if f then return f end
  f = CreateFrame("Button", nil, UIParent)
  f:SetSize(which == "world" and 16 or 12, which == "world" and 16 or 12)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetAllPoints()
  f.icon:SetTexture(ICON)
  f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  f:SetScript("OnEnter", onEnter)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f:SetScript("OnClick", onClick)
  pools[which][i] = f
  return f
end

function MN.RefreshWorld()
  if not (HBDPins and ns.db) then return end
  HBDPins:RemoveAllWorldMapIcons(REF)
  if ns.db.settings.mapNotes == false or not (WorldMapFrame and WorldMapFrame:IsShown()) then return end
  local map = WorldMapFrame:GetMapID()
  local i = 0
  for _, n in ipairs(list(map)) do
    i = i + 1
    local f = pin("world", i)
    f.note, f.map = n, map
    HBDPins:AddWorldMapIconMap(REF, f, map, n[1], n[2], 0)
  end
  for j = i + 1, #pools.world do pools.world[j]:Hide() end
end

function MN.RefreshMinimap()
  if not (HBDPins and HBD and ns.db) then return end
  HBDPins:RemoveAllMinimapIcons(REF)
  if ns.db.settings.mapNotes == false then return end
  local map = HBD:GetPlayerZone()
  local i = 0
  for _, n in ipairs(list(map)) do
    i = i + 1
    local f = pin("mini", i)
    f.note, f.map = n, map
    HBDPins:AddMinimapIconMap(REF, f, map, n[1], n[2], false, false)
  end
  for j = i + 1, #pools.mini do pools.mini[j]:Hide() end
end

function MN.Refresh()
  pcall(MN.RefreshWorld)
  pcall(MN.RefreshMinimap)
end

function MN.Command(arg)
  arg = arg or ""
  local low = arg:lower()
  local map, x, y = ns.Game.Position()
  if low == "list" or low == "" then
    local l = list(map)
    if #l == 0 then ns.Print("No notes on this map. /loa note <text> adds one where you stand.") return end
    for _, n in ipairs(l) do ns.Print(string.format("%.1f, %.1f  %s", n[1] * 100, n[2] * 100, n[3])) end
    return
  end
  if not (map and x) then ns.Print("No map position here.") return end
  if low == "clear" or low == "delete" then
    local n, d = MN.Nearest(map, x, y)
    if not n or d > 0.05 then ns.Print("No note near you.") return end
    MN.Remove(map, n)
    ns.Print("Note deleted: " .. n[3])
    return
  end
  local n = MN.Add(map, x, y, arg)
  if n then ns.Print("Note added here: " .. n[3]) end
end

ns:Listen("READY", function()
  if ns.Pins then
    ns.Hook(ns.Pins, "RefreshWorld", MN.RefreshWorld)
    ns.Hook(ns.Pins, "RefreshMinimap", function() MN.RefreshMinimap() end)
  end
  ns.After(2, MN.Refresh, "map notes")
end)
ns:On("ZONE_CHANGED_NEW_AREA", function() ns.After(1, MN.RefreshMinimap, "map notes") end)
