-- Undo for deletes: before a goal, guide, route, wish, list, flip or a
-- whole part of the data is deleted, the tables it changes are copied. A
-- small bar shows "Undo" for 10 seconds (and /loa undo works until the next
-- delete or /reload). Undo puts every table back in place, so modules that
-- hold a reference to one keep working.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI
local W = UI.W
local U = {}
ns.Undo = U

local SHOW_SECS = 10
local last -- { label, db, saved = { { tbl, copy } }, msgs }
local bar

local function copy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local o = {}
  seen[t] = o
  for k, v in pairs(t) do o[k] = copy(v, seen) end
  return o
end

local function restoreInto(dst, src, seen)
  seen = seen or {}
  if seen[dst] then return end
  seen[dst] = true
  for k in pairs(dst) do if src[k] == nil then dst[k] = nil end end
  for k, v in pairs(src) do
    if type(v) == "table" and type(dst[k]) == "table" then restoreInto(dst[k], v, seen)
    else dst[k] = copy(v) end
  end
end

local function hideBar() if bar then bar:Hide() end end

local function showBar(label)
  if not bar then
    bar = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    bar:SetFrameStrata("DIALOG")
    bar:SetSize(320, 38)
    bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 180)
    W.Box(bar, nil, "menu")
    bar.text = W.Text(bar, 12)
    bar.text:SetPoint("LEFT", bar, "LEFT", 14, 0)
    bar.btn = W.Button(bar, 80, "Undo", function() U.Undo() end, true)
    bar.btn:SetHeight(26)
    bar.btn:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
    bar:SetScript("OnUpdate", function(self)
      if GetTime() - (self.born or 0) > SHOW_SECS then self:Hide() end
    end)
  end
  bar.text:SetText(label)
  bar.text:SetWidth(220)
  bar.born = GetTime()
  bar:Show()
end

-- label: what was deleted ("Deleted the goal"). tables: the tables the delete
-- changes (copied now). msgs: messages to fire after an undo.
function U.Keep(label, tables, msgs)
  if U.busy or not (ns.db and type(tables) == "table") then return end
  local saved = {}
  for _, t in ipairs(tables) do
    if type(t) == "table" then saved[#saved + 1] = { t, copy(t) } end
  end
  last = { label = label, db = ns.db, saved = saved, msgs = msgs }
  if ns.simulating then return end
  showBar(label)
end

-- Run fn without taking a new undo copy (a delete inside a bigger one).
function U.Inside(fn)
  local was = U.busy
  U.busy = true
  local ok, err = pcall(fn)
  U.busy = was
  if not ok then error(err, 0) end
end

function U.Has() return last ~= nil and last.db == ns.db end

function U.Undo()
  hideBar()
  if not last then ns.Print("Nothing to undo.") return false end
  if last.db ~= ns.db then last = nil ns.Print("Nothing to undo.") return false end
  for _, s in ipairs(last.saved) do restoreInto(s[1], s[2]) end
  for _, m in ipairs(last.msgs or {}) do pcall(ns.Fire, ns, m) end
  if ns.History and ns.History.Reset then ns.History.Reset() end
  if ns.Gathering and ns.Gathering.ClearMapCache then pcall(ns.Gathering.ClearMapCache) end
  if ns.Pins and ns.Pins.Refresh then pcall(ns.Pins.Refresh) end
  local label = last.label
  last = nil
  ns.Print("Undone: " .. (label or "the last delete") .. ".")
  ns.SafeRefresh()
  return true
end

U.Copy, U.Restore = copy, restoreInto
