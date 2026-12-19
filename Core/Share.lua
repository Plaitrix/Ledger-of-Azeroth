-- Share strings: a table packed into one line of plain text that can be
-- copied out of the game and pasted into another player's game.
--
--   TAG!base64 data!checksum
--
-- The data is a small serializer of our own (strings, numbers, booleans
-- and nested tables), then base64, so the line has no characters that chat
-- or edit boxes treat specially. The checksum catches a line that was only
-- partly copied. Decoding never runs code: it only builds plain tables, with
-- limits on size and depth.
local _, ns = ...
local Share = {}
ns.Share = Share

---------------------------------------------------------------------------
-- Serializer
--   string  s<length>:<bytes>
--   number  n<number>;
--   boolean T / F
--   table   { key value key value ... }
---------------------------------------------------------------------------
local SER_DEPTH = 8
local function ser(v, out, depth)
  local t = type(v)
  if t == "string" then
    out[#out + 1] = "s" .. #v .. ":" .. v
  elseif t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then v = 0 end
    -- Whole numbers exactly, others to 6 decimals (map coordinates need 4).
    if v == math.floor(v) and math.abs(v) < 1e15 then out[#out + 1] = string.format("n%d;", v)
    else out[#out + 1] = "n" .. string.format("%.6f", v):gsub("0+$", "") .. ";" end
  elseif t == "boolean" then
    out[#out + 1] = v and "T" or "F"
  elseif t == "table" then
    if depth > SER_DEPTH then error("too deep") end
    out[#out + 1] = "{"
    -- Sorted keys, so the same table always gives the same text.
    local keys = {}
    for k in pairs(v) do
      local kt = type(k)
      if kt == "string" or kt == "number" then keys[#keys + 1] = k end
    end
    table.sort(keys, function(a, b)
      local ta, tb = type(a), type(b)
      if ta ~= tb then return ta == "number" end
      return a < b
    end)
    for _, k in ipairs(keys) do
      local val = v[k]
      local vt = type(val)
      if vt == "string" or vt == "number" or vt == "boolean" or vt == "table" then
        ser(k, out, depth + 1)
        ser(val, out, depth + 1)
      end
    end
    out[#out + 1] = "}"
  end
end

-- big: a whole-data backup (deeper tables allowed).
function Share.Serialize(v, big)
  local out = {}
  SER_DEPTH = big and 24 or 8
  local ok, err = pcall(ser, v, out, 0)
  SER_DEPTH = 8
  if not ok then error(err, 0) end
  return table.concat(out)
end

local MAX_STRING, MAX_ITEMS, MAX_DEPTH = 20000, 40000, 8

-- Returns the value, or nil and a reason.
-- big: your own whole-data backup, with much higher limits (it still only
-- builds plain tables).
function Share.Deserialize(s, big)
  if type(s) ~= "string" then return nil, "no text" end
  local MAX_STRING, MAX_ITEMS, MAX_DEPTH = MAX_STRING, MAX_ITEMS, MAX_DEPTH
  if big then MAX_STRING, MAX_ITEMS, MAX_DEPTH = 400000, 20000000, 24 end
  local pos, count = 1, 0
  local read
  read = function(depth)
    count = count + 1
    if count > MAX_ITEMS then error("too big") end
    local c = s:sub(pos, pos)
    if c == "s" then
      local len, rest = s:match("^s(%d+):()", pos)
      len = tonumber(len)
      if not len or len > MAX_STRING then error("bad string") end
      local str = s:sub(rest, rest + len - 1)
      if #str ~= len then error("cut off") end
      pos = rest + len
      return str
    elseif c == "n" then
      local num, rest = s:match("^n([%-%d%.e+]+);()", pos)
      num = tonumber(num)
      if not num then error("bad number") end
      pos = rest
      return num
    elseif c == "T" then pos = pos + 1 return true
    elseif c == "F" then pos = pos + 1 return false
    elseif c == "{" then
      if depth >= MAX_DEPTH then error("too deep") end
      pos = pos + 1
      local t = {}
      while true do
        if pos > #s then error("cut off") end
        if s:sub(pos, pos) == "}" then pos = pos + 1 return t end
        local k = read(depth + 1)
        if type(k) ~= "string" and type(k) ~= "number" then error("bad key") end
        t[k] = read(depth + 1)
      end
    end
    error("bad data")
  end
  local ok, v = pcall(read, 0)
  if not ok then return nil, "damaged" end
  if pos <= #s then return nil, "damaged" end
  return v
end

---------------------------------------------------------------------------
-- Base64 (plain Lua 5.1, no bit library needed)
---------------------------------------------------------------------------
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DEC = {}
for i = 1, 64 do DEC[B64:byte(i)] = i - 1 end

function Share.ToBase64(s)
  local out = {}
  for i = 1, #s, 3 do
    local a, b, c = s:byte(i, i + 2)
    local n = a * 65536 + (b or 0) * 256 + (c or 0)
    local c1, c2, c3, c4 = math.floor(n / 262144), math.floor(n / 4096) % 64, math.floor(n / 64) % 64, n % 64
    out[#out + 1] = B64:sub(c1 + 1, c1 + 1) .. B64:sub(c2 + 1, c2 + 1) ..
      (b and B64:sub(c3 + 1, c3 + 1) or "=") .. (c and B64:sub(c4 + 1, c4 + 1) or "=")
  end
  return table.concat(out)
end

function Share.FromBase64(s)
  s = s:gsub("[^%w%+/=]", "")
  if #s % 4 ~= 0 then return nil end
  local out = {}
  for i = 1, #s, 4 do
    local a, b, c, d = DEC[s:byte(i)], DEC[s:byte(i + 1)], DEC[s:byte(i + 2)], DEC[s:byte(i + 3)]
    if not (a and b) then return nil end
    local n = a * 262144 + b * 4096 + (c or 0) * 64 + (d or 0)
    local x, y, z = math.floor(n / 65536), math.floor(n / 256) % 256, n % 256
    out[#out + 1] = string.char(x) .. (c and string.char(y) or "") .. (d and string.char(z) or "")
  end
  return table.concat(out)
end

-- Short checksum (4 base-36 digits) of a text.
local function checksum(s)
  local h = 7
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 1679616 end
  local digits, out = "0123456789abcdefghijklmnopqrstuvwxyz", ""
  for _ = 1, 4 do
    local d = h % 36
    out = digits:sub(d + 1, d + 1) .. out
    h = math.floor(h / 36)
  end
  return out
end

function Share.Encode(tag, value, big)
  local data = Share.ToBase64(Share.Serialize(value, big))
  return tag .. "!" .. data .. "!" .. checksum(data)
end

-- Returns tag, value; or nil and a message for the player.
function Share.Decode(text, big)
  text = (text or ""):gsub("%s+", "")
  local tag, data, sum = text:match("^(%u+%d+)!([%w%+/=]+)!(%w+)$")
  if not tag then return nil, "That is not a Ledger of Azeroth text. Copy the whole line." end
  if checksum(data) ~= sum:lower() then return nil, "The text is cut off or changed. Copy the whole line again." end
  local raw = Share.FromBase64(data)
  if not raw then return nil, "The text is damaged." end
  local value = Share.Deserialize(raw, big)
  if type(value) ~= "table" then return nil, "The text is damaged." end
  return tag, value
end

-- Plain text from someone else: no escape codes (colors, textures, links),
-- no line breaks unless allowed, and a length limit.
function Share.CleanText(s, maxLen, keepLines)
  if type(s) ~= "string" then return nil end
  s = s:gsub("|", "/"):gsub("\r", "")
  if not keepLines then s = s:gsub("\n", " ") end
  s = s:gsub("%c", function(c) return c == "\n" and c or "" end)
  if maxLen and #s > maxLen then
    s = s:sub(1, maxLen)
    -- Never leave half a character (UTF-8) at the end.
    local tail = s:match("[\192-\255][\128-\191]*$")
    if tail then
      local b = tail:byte(1)
      local need = b >= 240 and 4 or b >= 224 and 3 or 2
      if #tail < need then s = s:sub(1, #s - #tail) end
    end
  end
  return s
end
