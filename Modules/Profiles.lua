-- Profiles: named copies of all of Ledger's settings (look, HUD, options).
-- Save the current settings as a profile, load one, give a character its
-- own profile (it loads at login and keeps your changes), or share one as
-- text (LOAP1). Your data (gold, loot, runs...) is never part of a profile.
local _, ns = ...
local P = {}
ns.Profiles = P

-- Settings that belong to the moment, not to a profile.
local SKIP = { lastTab = true, viewChar = true, newsSeen = true, welcomeShown = true }

local function copy(v, depth)
  if type(v) ~= "table" then return v end
  if (depth or 0) > 8 then return nil end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x, (depth or 0) + 1) end
  return out
end

local function snapshot()
  local out = {}
  for k, v in pairs(ns.db.settings) do if not SKIP[k] then out[k] = copy(v) end end
  return out
end

local function apply(t)
  local s = ns.db.settings
  for k in pairs(s) do if not SKIP[k] and t[k] == nil then s[k] = nil end end
  for k, v in pairs(t) do if not SKIP[k] then s[k] = copy(v) end end
end

local function store()
  ns.db.profiles = ns.db.profiles or {}
  return ns.db.profiles
end

function P.List()
  local out = {}
  for name in pairs(store()) do out[#out + 1] = name end
  table.sort(out)
  return out
end

function P.Save(name)
  if type(name) ~= "string" or name == "" then return false end
  store()[name] = snapshot()
  return true
end

-- Load a profile into the settings. A /reload afterwards redraws everything.
function P.Load(name)
  local t = store()[name]
  if not t then return false end
  apply(t)
  ns.db.activeProfile = name
  if ns.Theme then ns.Theme.Load() end
  return true
end

function P.Delete(name)
  ns.db.profileFor = ns.db.profileFor or {}
  if ns.Undo then ns.Undo.Keep("Deleted a profile", { store(), ns.db.profileFor }) end
  store()[name] = nil
  for key, n in pairs(ns.db.profileFor or {}) do if n == name then ns.db.profileFor[key] = nil end end
end

-- The profile this character uses (nil = the shared settings).
function P.For(key) return ns.db.profileFor and ns.db.profileFor[key or ns.charKey] end
function P.SetFor(name, key)
  ns.db.profileFor = ns.db.profileFor or {}
  ns.db.profileFor[key or ns.charKey] = name
  if name then P.Load(name) end
end

function P.Export(name)
  local t = store()[name]
  if not t then return nil end
  return ns.Share.Encode("LOAP1", { n = name, s = t })
end

function P.Import(text, name)
  local tag, t = ns.Share.Decode(text or "")
  if tag ~= "LOAP1" or type(t) ~= "table" or type(t.s) ~= "table" then return false, "That is not a Ledger profile (it starts with LOAP1)." end
  -- Only plain settings: no character names (bank alts, mail targets) from someone else.
  local clean = {}
  for k, v in pairs(t.s) do
    if type(k) == "string" and not SKIP[k] and k ~= "bankAlts" and k ~= "mailTargets" and k ~= "wanted" and k ~= "wish" and k ~= "bis" then clean[k] = copy(v) end
  end
  name = name or (type(t.n) == "string" and t.n:sub(1, 30)) or "Shared profile"
  store()[name] = clean
  return true, "Profile \"" .. name .. "\" added. Load it under Options > Data > Profiles.", name
end

-- At login: a character with its own profile loads it; on logout your
-- changes go back into that profile.
ns:Listen("READY", function()
  local name = P.For()
  if name and store()[name] then
    apply(store()[name])
    ns.db.activeProfile = name
    if ns.Theme then ns.Theme.Load() end
  end
end)
ns:On("PLAYER_LOGOUT", function()
  local name = P.For()
  if name and store()[name] then store()[name] = snapshot() end
end)
