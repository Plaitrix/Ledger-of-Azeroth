-- Game calls that belong in the game layer (Core/Game.lua). A file may not
-- call them directly more often than it did when the layer was made
-- (tests/compat_baseline.txt); new files may not at all.
--   lua5.1 tests/compat_check.lua <root> [write]   (write: save a new baseline)
local root, mode = arg[1], arg[2]
local PATTERNS = {
  "C_Container%.%w+", "GetContainer%w+%(", "C_Item%.%w+", "[^.%w]GetItemInfo%(", "C_QuestLog%.%w+",
  "C_Map%.%w+", "C_SuperTrack%.%w+", "C_VoiceChat%.%w+", "GetRealmName%(", "UnitFullName%(",
}
local ALLOWED = { ["Core/Game.lua"] = true, ["Core/Compat.lua"] = true, ["Core/ApiUsed.lua"] = true }
local counts = {}
local toc = io.open(root .. "/LedgerOfAzeroth.toc"):read("*a")
for line in toc:gmatch("[^\r\n]+") do
  if line:match("%.lua$") and not line:match("^Libs") and not line:match("^Data") then
    local f = line:gsub("\\", "/")
    if not ALLOWED[f] then
      local src = io.open(root .. "/" .. f):read("*a")
      src = src:gsub("%-%-[^\n]*", "") -- comments don't count
      local n = 0
      for _, p in ipairs(PATTERNS) do for _ in src:gmatch(p) do n = n + 1 end end
      if n > 0 then counts[f] = n end
    end
  end
end
local path = root .. "/tests/compat_baseline.txt"
if mode == "write" then
  local names = {}
  for f in pairs(counts) do names[#names + 1] = f end
  table.sort(names)
  local out = io.open(path, "w")
  for _, f in ipairs(names) do out:write(f, " ", counts[f], "\n") end
  out:close()
  print("baseline written: " .. #names .. " files")
  return
end
local base = {}
for line in io.open(path):lines() do
  local f, n = line:match("^(%S+) (%d+)$")
  if f then base[f] = tonumber(n) end
end
local bad = 0
for f, n in pairs(counts) do
  local b = base[f] or 0
  if n > b then
    bad = bad + 1
    print(f .. ": " .. n .. " direct game calls (allowed " .. b .. "). Use ns.Game (Core/Game.lua) instead.")
  end
end
local fewer = 0
for f, b in pairs(base) do if (counts[f] or 0) < b then fewer = fewer + 1 end end
if bad > 0 then os.exit(1) end
print("COMPAT OK" .. (fewer > 0 and (" (" .. fewer .. " files use the layer more now; rerun with write to lower the baseline)") or ""))
