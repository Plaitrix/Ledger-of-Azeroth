-- Calls to functions Forever does not have must be checked first: in the same
-- top-level block, the name has to appear without a call before it is called
-- ("if Name then", "Name and Name(...)", "pcall(Name, ...)").
--   lua5.1 tests/missing_check.lua <root>
local root = arg[1]
FOREVER_LIST_ONLY = true
local NAMES = dofile(root .. "/tests/forever_missing.lua")
local bad = 0
for line in io.open(root .. "/LedgerOfAzeroth.toc"):read("*a"):gmatch("[^\r\n]+") do
  if line:match("%.lua$") and not line:match("^Libs") and not line:match("^Data") then
    local f = line:gsub("\\", "/")
    if f ~= "Core/ApiUsed.lua" then
      local n, checked = 0, {}
      for l in (io.open(root .. "/" .. f):read("*a") .. "\n"):gmatch("(.-)\r?\n") do
        n = n + 1
        l = l:gsub("%-%-.*", "")
        -- A line that starts at the margin opens a new block.
        if l:match("^%a") and not l:match("^end") and not l:match("^else") then checked = {} end
        for _, name in ipairs(NAMES) do
          local from = 1
          while true do
            local a, b = l:find("%f[%w_]" .. name .. "%f[^%w_]", from)
            if not a then break end
            local before = l:sub(a - 1, a - 1)
            if before ~= "." and before ~= ":" and before ~= '"' then
              if l:match("^%s*%(", b + 1) then
                if not checked[name] then
                  bad = bad + 1
                  print(f .. ":" .. n .. ": " .. name .. " does not exist in Forever and is called without a check")
                end
              else
                checked[name] = true
              end
            end
            from = b + 1
          end
        end
      end
    end
  end
end
if bad > 0 then os.exit(1) end
print("MISSING OK")
