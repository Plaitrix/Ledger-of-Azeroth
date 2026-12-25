-- A small copy of the game's frame system for the layout check outside the
-- game: frames and font strings keep their anchors and sizes, positions are
-- worked out like the game does, and text is measured with the real letter
-- widths of Ledger's fonts (tests/fontmetrics.lua). The game's own fonts
-- (Friz Quadrata and friends) are not ours to copy, so they are measured
-- with Inter, a little wider.
--
--   local UI = dofile("tests/lib/ui.lua")(rootFolder)
--   UI.Frame        the shared methods (add your own stubs to it)
--   CreateFrame, UIParent and font objects are set as globals.
return function(root)
  local metrics = dofile(root .. "/tests/fontmetrics.lua")
  local FALLBACK, FALLBACK_SCALE = "inter-regular.ttf", 1.08

  local Frame = {}
  local noop = function() end
  Frame.__index = function(_, k) return Frame[k] or noop end
  local version = 0           -- any change to the layout bumps this
  local all = {}

  local function new(kind, parent, name)
    local o = setmetatable({}, Frame)
    rawset(o, "_t", kind)
    rawset(o, "_pts", {})
    rawset(o, "_shown", true)
    rawset(o, "_alpha", 1)
    rawset(o, "_scale", 1)
    rawset(o, "_kids", {})
    rawset(o, "_regs", {})
    rawset(o, "_scripts", {})
    rawset(o, "_name", name)
    if parent then
      rawset(o, "_parent", parent)
      if kind == "FontString" or kind == "Texture" or kind == "MaskTexture" or kind == "Line" then table.insert(rawget(parent, "_regs"), o)
      else table.insert(rawget(parent, "_kids"), o) end
    end
    all[#all + 1] = o
    version = version + 1
    return o
  end

  local function changed() version = version + 1 end

  -- Basic object things -----------------------------------------------------
  function Frame:GetObjectType() return rawget(self, "_t") end
  function Frame:IsObjectType(t) return rawget(self, "_t") == t or (t == "Frame" and rawget(self, "_t") ~= "FontString" and rawget(self, "_t") ~= "Texture") end
  function Frame:GetName() return rawget(self, "_name") end
  function Frame:GetDebugName() return rawget(self, "_name") or tostring(rawget(self, "_t")) end
  function Frame:GetParent() return rawget(self, "_parent") end
  function Frame:SetParent(p)
    local old = rawget(self, "_parent")
    if old == p then return end
    local list = old and rawget(old, (rawget(self, "_t") == "FontString" or rawget(self, "_t") == "Texture") and "_regs" or "_kids")
    if list then for i = #list, 1, -1 do if list[i] == self then table.remove(list, i) end end end
    rawset(self, "_parent", p)
    if p then table.insert(rawget(p, (rawget(self, "_t") == "FontString" or rawget(self, "_t") == "Texture") and "_regs" or "_kids"), self) end
    changed()
  end
  function Frame:GetChildren() return unpack(rawget(self, "_kids")) end
  function Frame:GetNumChildren() return #rawget(self, "_kids") end
  function Frame:GetRegions() return unpack(rawget(self, "_regs")) end
  function Frame:SetScript(n, f) rawget(self, "_scripts")[n] = f end
  function Frame:GetScript(n) return rawget(self, "_scripts")[n] end
  function Frame:HookScript(n, f)
    local s = rawget(self, "_scripts")
    local old = s[n]
    s[n] = old and function(...) old(...) f(...) end or f
  end
  local function script(self, n, ...)
    local f = rawget(self, "_scripts")[n]
    if f then f(self, ...) end
  end
  function Frame:RegisterEvent(e) local ev = Frame._events ev[e] = ev[e] or {} table.insert(ev[e], self) end
  Frame._events = {}
  function Frame:RegisterUnitEvent(e) Frame.RegisterEvent(self, e) end
  function Frame:UnregisterEvent() end
  function Frame:UnregisterAllEvents() end
  function Frame:IsEventRegistered() return false end

  -- Show, alpha, scale -------------------------------------------------------
  function Frame:Show()
    if rawget(self, "_shown") then return end
    rawset(self, "_shown", true) changed()
    if self:IsVisible() then script(self, "OnShow") end
  end
  function Frame:Hide()
    if not rawget(self, "_shown") then return end
    rawset(self, "_shown", false) changed()
    script(self, "OnHide")
  end
  function Frame:SetShown(v) if v then self:Show() else self:Hide() end end
  function Frame:IsShown() return rawget(self, "_shown") end
  function Frame:IsVisible()
    local f = self
    for _ = 1, 100 do
      if not f then return true end
      if not rawget(f, "_shown") then return false end
      f = rawget(f, "_parent")
    end
    return true
  end
  function Frame:SetAlpha(a) rawset(self, "_alpha", a) end
  function Frame:GetAlpha() return rawget(self, "_alpha") end
  function Frame:GetEffectiveAlpha()
    local a, f = 1, self
    for _ = 1, 100 do if not f then break end a = a * (rawget(f, "_alpha") or 1) f = rawget(f, "_parent") end
    return a
  end
  function Frame:SetScale(s) rawset(self, "_scale", s) changed() end
  function Frame:GetScale() return rawget(self, "_scale") end
  function Frame:GetEffectiveScale()
    local s, f = 1, self
    if rawget(self, "_t") == "FontString" or rawget(self, "_t") == "Texture" then f = rawget(self, "_parent") end
    for _ = 1, 100 do if not f then break end s = s * (rawget(f, "_scale") or 1) f = rawget(f, "_parent") end
    return s
  end
  function Frame:SetFrameStrata(s) rawset(self, "_strata", s) end
  function Frame:GetFrameStrata() return rawget(self, "_strata") or "MEDIUM" end
  function Frame:SetFrameLevel(l) rawset(self, "_level", l) end
  function Frame:GetFrameLevel() return rawget(self, "_level") or 1 end

  -- Sizes and anchors ---------------------------------------------------------
  function Frame:SetWidth(w) rawset(self, "_w", w) changed() script(self, "OnSizeChanged", w, rawget(self, "_h") or 0) end
  function Frame:SetHeight(h) rawset(self, "_h", h) changed() script(self, "OnSizeChanged", rawget(self, "_w") or 0, h) end
  function Frame:SetSize(w, h) rawset(self, "_w", w) rawset(self, "_h", h or w) changed() script(self, "OnSizeChanged", w, h or w) end
  function Frame:ClearAllPoints() rawset(self, "_pts", {}) changed() end
  function Frame:SetPoint(point, a, b, c, d)
    local rel, relPoint, x, y
    if type(a) == "number" or a == nil and b == nil then rel, relPoint, x, y = nil, point, a or 0, b or 0
    elseif type(a) == "string" and type(b) ~= "string" then rel, relPoint, x, y = a, point, b or 0, c or 0
    else rel, relPoint, x, y = a, b or point, c or 0, d or 0 end
    if type(rel) == "string" then rel = _G[rel] end
    if type(relPoint) == "number" then relPoint, x, y = point, relPoint, x end
    local pts = rawget(self, "_pts")
    for i = #pts, 1, -1 do if pts[i][1] == point then table.remove(pts, i) end end
    pts[#pts + 1] = { point, rel or rawget(self, "_parent") or UIParent, relPoint or point, x or 0, y or 0 }
    changed()
  end
  function Frame:SetAllPoints(rel)
    rel = rel or rawget(self, "_parent")
    rawset(self, "_pts", { { "TOPLEFT", rel, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0 } })
    changed()
  end
  function Frame:GetNumPoints() return #rawget(self, "_pts") end
  function Frame:GetPoint(i)
    local p = rawget(self, "_pts")[i or 1]
    if p then return p[1], p[2], p[3], p[4], p[5] end
  end

  -- Text ----------------------------------------------------------------------
  local function fontFile(path) return (tostring(path or ""):match("([^\\/]+)$") or ""):lower() end
  local function plain(t)
    t = tostring(t or "")
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|A.-|a", "WW"):gsub("|T.-|t", "WW"):gsub("||", "|")
    return t
  end
  local function lineWidth(line, file, size)
    local m = metrics[file]
    local scale = 1
    if not m then m, scale = metrics[FALLBACK], FALLBACK_SCALE end
    local w = 0
    for _, cp in utf8 and utf8.codes and utf8.codes(line) or line:gmatch("()") do end -- (Lua 5.1: no utf8)
    local i, n = 1, #line
    while i <= n do
      local c = line:byte(i)
      local cp, len = c, 1
      if c >= 0xF0 then cp, len = ((c % 8) * 262144) + ((line:byte(i + 1) or 128) % 64) * 4096 + ((line:byte(i + 2) or 128) % 64) * 64 + ((line:byte(i + 3) or 128) % 64), 4
      elseif c >= 0xE0 then cp, len = ((c % 16) * 4096) + ((line:byte(i + 1) or 128) % 64) * 64 + ((line:byte(i + 2) or 128) % 64), 3
      elseif c >= 0xC0 then cp, len = ((c % 32) * 64) + ((line:byte(i + 1) or 128) % 64), 2 end
      local adv = m.w[cp] or m.w[63] or m.upm * 0.5
      w = w + adv
      i = i + len
    end
    return w * size / m.upm * scale
  end
  local function fontOf(fs)
    local f = rawget(fs, "_font")
    if f then return f[1], f[2] end
    local obj = rawget(fs, "_fontObj")
    if obj and obj._font then return obj._font[1], obj._font[2] end
    return "Fonts\\FRIZQT__.TTF", 12
  end
  function Frame:SetFont(path, size, flags) rawset(self, "_font", { path, size or 12, flags }) changed() return true end
  function Frame:GetFont() local p, s = fontOf(self) return p, s, "" end
  function Frame:SetFontObject(o)
    if type(o) == "string" then o = _G[o] end
    rawset(self, "_fontObj", o) rawset(self, "_font", nil) changed()
  end
  function Frame:GetFontObject() return rawget(self, "_fontObj") end
  function Frame:SetText(t)
    -- As strict as the game: a table or function here is a Lua error there.
    if t ~= nil and type(t) ~= "string" and type(t) ~= "number" then error("bad argument #2 to 'SetText' (Usage: self:SetText([text])), got a " .. type(t), 2) end
    if rawget(self, "_t") == "Button" then
      local fs = rawget(self, "_fs")
      if not fs then fs = self:CreateFontString(nil, "OVERLAY", "GameFontNormal") fs:SetPoint("CENTER") rawset(self, "_fs", fs) end
      fs:SetText(t)
      return
    end
    rawset(self, "_text", t ~= nil and tostring(t) or nil) changed()
  end
  function Frame:SetFormattedText(f, ...) self:SetText(string.format(f, ...)) end
  function Frame:GetText()
    if rawget(self, "_t") == "Button" then local fs = rawget(self, "_fs") return fs and fs:GetText() end
    return rawget(self, "_text")
  end
  function Frame:GetFontString() return rawget(self, "_fs") end
  function Frame:SetFontString(fs) rawset(self, "_fs", fs) end
  function Frame:SetNormalFontObject(o) local fs = rawget(self, "_fs") if fs then fs:SetFontObject(o) end rawset(self, "_btnFont", o) end
  function Frame:SetHighlightFontObject() end
  function Frame:SetJustifyH(j) rawset(self, "_jh", j) changed() end
  function Frame:GetJustifyH() return rawget(self, "_jh") or "CENTER" end
  function Frame:SetJustifyV(j) rawset(self, "_jv", j) changed() end
  function Frame:GetJustifyV() return rawget(self, "_jv") or "MIDDLE" end
  function Frame:SetWordWrap(v) rawset(self, "_wrap", v and true or false) changed() end
  function Frame:CanWordWrap() local v = rawget(self, "_wrap") if v == nil then return true end return v end
  function Frame:SetNonSpaceWrap() end
  function Frame:SetMaxLines(n) rawset(self, "_maxLines", n) changed() end
  function Frame:SetSpacing(n) rawset(self, "_spacing", n) end

  -- Width of the text as one line (widest line when it has line breaks).
  function Frame:GetUnboundedStringWidth()
    local path, size = fontOf(self)
    local file = fontFile(path)
    local best = 0
    for line in (plain(rawget(self, "_text")) .. "\n"):gmatch("(.-)\n") do
      local w = lineWidth(line, file, size)
      if w > best then best = w end
    end
    return best
  end
  local function wrapLines(self, width)
    local path, size = fontOf(self)
    local file = fontFile(path)
    local lines = 0
    for para in (plain(rawget(self, "_text")) .. "\n"):gmatch("(.-)\n") do
      local cur = ""
      lines = lines + 1
      for word in para:gmatch("%S+") do
        local try = cur == "" and word or (cur .. " " .. word)
        if cur ~= "" and lineWidth(try, file, size) > width + 0.5 then lines = lines + 1 cur = word else cur = try end
      end
    end
    local max = rawget(self, "_maxLines")
    if max and max > 0 and lines > max then lines = max end
    return lines
  end

  -- Where everything is --------------------------------------------------------
  local SW, SH = 1920, 1080
  local cache, cacheVersion = {}, -1
  local resolving = {}
  local rect

  local function anchorX(r, p) if p:find("LEFT") then return r.l elseif p:find("RIGHT") then return r.r end return (r.l + r.r) / 2 end
  local function anchorY(r, p) if p:find("TOP") then return r.t elseif p:find("BOTTOM") then return r.b end return (r.t + r.b) / 2 end

  local function natural(self)
    local t = rawget(self, "_t")
    if t == "FontString" then
      local _, size = fontOf(self)
      local w = rawget(self, "_w")
      local tw = self:GetUnboundedStringWidth()
      return (w and w > 0) and w or tw, size * 1.15
    end
    return rawget(self, "_w"), rawget(self, "_h")
  end

  function rect(self)
    if cacheVersion ~= version then cache, cacheVersion = {}, version end
    local c = cache[self]
    if c ~= nil then return c or nil end
    if self == UIParent then c = { l = 0, r = SW, b = 0, t = SH } cache[self] = c return c end
    if resolving[self] then return nil end
    resolving[self] = true
    local pts = rawget(self, "_pts")
    local s = self:GetEffectiveScale()
    local l, r, cx, t, b, cy
    for _, p in ipairs(pts) do
      local rr = p[2] and rect(p[2])
      if rr then
        local ax, ay = anchorX(rr, p[3]) + p[4] * s, anchorY(rr, p[3]) + p[5] * s
        local me = p[1]
        if me:find("LEFT") then l = ax elseif me:find("RIGHT") then r = ax else cx = ax end
        if me:find("TOP") then t = ay elseif me:find("BOTTOM") then b = ay else cy = ay end
      end
    end
    local w, h = natural(self)
    if rawget(self, "_t") == "FontString" then
      -- Text anchored on both sides takes that width; its height is its lines.
      local width = (l and r) and (r - l) / s or w
      if width and self:CanWordWrap() and rawget(self, "_text") then
        local _, size = fontOf(self)
        local n = wrapLines(self, width)
        h = n * size * 1.15 + (n - 1) * (tonumber(rawget(self, "_spacing")) or 0)
      end
      if not (l and r) and rawget(self, "_w") == nil then w = self:GetUnboundedStringWidth() end
    end
    w, h = (w or 0) * s, (h or 0) * s
    if l and not r then r = l + w elseif r and not l then l = r - w elseif not l and not r and cx then l, r = cx - w / 2, cx + w / 2 end
    if t and not b then b = t - h elseif b and not t then t = b + h elseif not t and not b and cy then t, b = cy + h / 2, cy - h / 2 end
    resolving[self] = nil
    if not (l and r and t and b) then cache[self] = false return nil end
    c = { l = l, r = r, t = t, b = b }
    cache[self] = c
    return c
  end

  function Frame:GetLeft() local r = rect(self) return r and r.l / self:GetEffectiveScale() end
  function Frame:GetRight() local r = rect(self) return r and r.r / self:GetEffectiveScale() end
  function Frame:GetTop() local r = rect(self) return r and r.t / self:GetEffectiveScale() end
  function Frame:GetBottom() local r = rect(self) return r and r.b / self:GetEffectiveScale() end
  function Frame:GetCenter() local r = rect(self) if r then local s = self:GetEffectiveScale() return (r.l + r.r) / 2 / s, (r.t + r.b) / 2 / s end end
  function Frame:GetRect() local r = rect(self) if r then local s = self:GetEffectiveScale() return r.l / s, r.b / s, (r.r - r.l) / s, (r.t - r.b) / s end end
  function Frame:GetWidth()
    local r = rect(self)
    if r then return (r.r - r.l) / self:GetEffectiveScale() end
    local w = natural(self) return w or 0
  end
  function Frame:GetHeight()
    local r = rect(self)
    if r then return (r.t - r.b) / self:GetEffectiveScale() end
    local _, h = natural(self) return h or 0
  end
  function Frame:GetSize() return self:GetWidth(), self:GetHeight() end
  function Frame:GetStringWidth()
    local w = self:GetUnboundedStringWidth()
    local r = rect(self)
    if r and self:CanWordWrap() then local bw = (r.r - r.l) / self:GetEffectiveScale() if w > bw then return bw end end
    return w
  end
  -- The width text wraps at: its anchored width, else the width it was given
  -- (as in the game, where SetWidth alone is enough to measure wrapped text).
  local function wrapWidth(self)
    local r = rect(self)
    if r then return (r.r - r.l) / self:GetEffectiveScale() end
    return rawget(self, "_w")
  end
  function Frame:GetStringHeight()
    local _, size = fontOf(self)
    local lines, ww = 1, wrapWidth(self)
    if ww and self:CanWordWrap() then lines = wrapLines(self, ww) end
    return lines * size * 1.15 + (lines - 1) * (tonumber(rawget(self, "_spacing")) or 0)
  end
  function Frame:GetNumLines()
    local ww = wrapWidth(self)
    if ww and self:CanWordWrap() then return wrapLines(self, ww) end
    return 1
  end
  function Frame:IsTruncated()
    local r = rect(self)
    return r and not self:CanWordWrap() and self:GetUnboundedStringWidth() > (r.r - r.l) / self:GetEffectiveScale() + 0.5
  end
  function Frame:IsMouseOver() return false end
  function Frame:IsMouseEnabled() return true end
  function Frame:GetBoundsRect() return self:GetRect() end

  -- Scroll frames ---------------------------------------------------------------
  function Frame:SetScrollChild(c)
    rawset(self, "_child", c)
    c:SetParent(self)
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", self, "TOPLEFT", 0, rawget(self, "_vs") or 0)
  end
  function Frame:GetScrollChild() return rawget(self, "_child") end
  function Frame:SetVerticalScroll(v)
    rawset(self, "_vs", v)
    local c = rawget(self, "_child")
    if c then c:ClearAllPoints() c:SetPoint("TOPLEFT", self, "TOPLEFT", 0, v) end
  end
  function Frame:GetVerticalScroll() return rawget(self, "_vs") or 0 end
  function Frame:GetVerticalScrollRange()
    local c = rawget(self, "_child")
    if not c then return 0 end
    return math.max(0, c:GetHeight() - self:GetHeight())
  end
  function Frame:UpdateScrollChildRect() end

  -- Regions --------------------------------------------------------------------
  function Frame:CreateFontString(name, layer, template)
    local fs = new("FontString", self, name)
    if template then fs:SetFontObject(template) end
    return fs
  end
  function Frame:CreateTexture(name) return new("Texture", self, name) end
  function Frame:CreateMaskTexture(name) return new("MaskTexture", self, name) end
  function Frame:CreateLine(name) return new("Line", self, name) end
  function Frame:SetTextColor(r, g, b, a) rawset(self, "_tc", { r, g, b, a or 1 }) end
  function Frame:GetTextColor() local c = rawget(self, "_tc") if c then return c[1], c[2], c[3], c[4] end return 1, 0.82, 0, 1 end
  function Frame:GetTexture() return rawget(self, "_tex") end
  function Frame:SetTexture(t) rawset(self, "_tex", t) end

  -- CreateFrame and the screen -------------------------------------------------
  local KIND = { Frame = "Frame", Button = "Button", CheckButton = "CheckButton", ScrollFrame = "ScrollFrame", EditBox = "EditBox",
    Slider = "Slider", StatusBar = "StatusBar", Cooldown = "Cooldown", GameTooltip = "GameTooltip", Model = "Model",
    PlayerModel = "PlayerModel", ColorSelect = "ColorSelect", MessageFrame = "MessageFrame", ScrollingMessageFrame = "ScrollingMessageFrame" }
  local function create(kind, name, parent, template)
    local f = new(KIND[kind] or "Frame", parent or (UIParent ~= nil and UIParent) or nil, name)
    if name then _G[name] = f end
    if template and tostring(template):find("BackdropTemplate") and BackdropTemplateMixin then
      for k, v in pairs(BackdropTemplateMixin) do rawset(f, k, v) end
    end
    return f
  end
  _G.CreateFrame = create
  local up = new("Frame", nil, "UIParent")
  _G.UIParent = up
  -- Game font objects: the game's own fonts, measured with the fallback.
  local function fontObject(size)
    local o = { _font = { "Fonts\\FRIZQT__.TTF", size } }
    function o:GetFont() return self._font[1], self._font[2], "" end
    function o:SetFont(p, s) self._font = { p, s } end
    function o:SetTextColor() end
    function o:GetTextColor() return 1, 0.82, 0, 1 end
    return o
  end
  for name, size in pairs({ GameFontNormal = 12, GameFontNormalSmall = 10, GameFontNormalLarge = 16, GameFontHighlight = 12,
    GameFontHighlightSmall = 10, GameFontHighlightLarge = 16, GameFontDisable = 12, GameFontDisableSmall = 10,
    GameFontNormalHuge = 20, GameFontWhite = 12, GameFontRed = 12, GameFontGreen = 12, NumberFontNormal = 12,
    ChatFontNormal = 14, GameFontNormalMed3 = 14, SystemFont_Large = 16, GameFontHighlightMedium = 14, Game15Font = 15, Game13Font = 13,
    GameFontNormalOutline = 12, GameFontHighlightOutline = 12, NumberFontNormalSmall = 10, GameFontBlackSmall = 10,
    GameTooltipText = 12, GameTooltipTextSmall = 10, GameTooltipHeaderText = 14 }) do
    _G[name] = fontObject(size)
  end
  function _G.CreateFont(name) local o = fontObject(12) if name then _G[name] = o end return o end
  _G.GetScreenWidth = function() return SW end
  _G.GetScreenHeight = function() return SH end
  _G.GetCursorPosition = function() return 0, 0 end

  return { Frame = Frame, all = all, events = Frame._events, rect = rect, plain = plain, screen = { SW, SH },
    bump = changed }
end
