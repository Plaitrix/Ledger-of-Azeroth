-- Small alerts at the top of the screen (big drops, targets reached):
-- an icon, a gold title and one line, gone after a few seconds. Click to
-- dismiss. Up to three show at once, newest on top.
local _, ns = ...
local CreateFrame = ns.CreateFrame or CreateFrame
local UI = ns.UI

local SHOW_SECS, FADE_SECS, MAX = 6, 1, 3
local toasts, anchor = {}, nil

local function layout()
  for i, t in ipairs(toasts) do
    t:ClearAllPoints()
    t:SetPoint("TOP", anchor, "TOP", 0, -(i - 1) * 50)
  end
end

local function remove(t)
  for i, x in ipairs(toasts) do
    if x == t then table.remove(toasts, i) break end
  end
  t:Hide()
  t.free = true
  layout()
end

local pool = {}
local function get()
  for _, t in ipairs(pool) do
    if t.free then t.free = false return t end
  end
  local W = UI.W
  local t = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
  t:SetSize(320, 44)
  t:SetFrameStrata("HIGH")
  W.Box(t, 0.94)
  t:SetBackdropBorderColor(W.ACCENT[1], W.ACCENT[2], W.ACCENT[3], 0.7)
  t.icon = t:CreateTexture(nil, "ARTWORK")
  t.icon:SetSize(30, 30)
  t.icon:SetPoint("LEFT", 8, 0)
  t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  -- Goals reached get a wax seal in place of the icon.
  t.seal = t:CreateTexture(nil, "OVERLAY")
  t.seal:SetSize(40, 40)
  t.seal:SetPoint("CENTER", t.icon, "CENTER", 0, 0)
  t.seal:SetTexture("Interface\\AddOns\\LedgerOfAzeroth\\Media\\Themes\\seal")
  t.seal:Hide()
  t.title = W.Text(t, 12, W.ACCENT[1], W.ACCENT[2], W.ACCENT[3])
  t.title:SetPoint("TOPLEFT", t.icon, "TOPRIGHT", 10, -1)
  t.title:SetPoint("RIGHT", -10, 0)
  t.text = W.Text(t, 12)
  t.text:SetPoint("BOTTOMLEFT", t.icon, "BOTTOMRIGHT", 10, 1)
  t.text:SetPoint("RIGHT", -10, 0)
  t:SetScript("OnClick", function(self)
    local fn = self.onClick
    remove(self)
    if fn then
      local ok, err = pcall(fn)
      if not ok then ns.LogError(err, "toast") end
    end
  end)
  t:SetScript("OnUpdate", function(self)
    local age = GetTime() - self.born
    local show = self.hold or SHOW_SECS
    if age > show + FADE_SECS then remove(self)
    elseif age > show then self:SetAlpha(1 - (age - show) / FADE_SECS) end
  end)
  pool[#pool + 1] = t
  return t
end

-- onClick: what a click on the alert does (it always closes it);
-- hold: seconds it stays, when not the usual few.
function ns.Toast(icon, title, text, kind, onClick, hold)
  if ns.simulating then ns.simulated = (ns.simulated or 0) + 1 return end
  if ns.Advisor then ns.Advisor.Record(icon, title, text) end
  if ns.Quiet and ns.Quiet() then return end
  if not anchor then
    anchor = CreateFrame("Frame", nil, UIParent)
    anchor:SetSize(1, 1)
    anchor:SetPoint("TOP", UIParent, "TOP", 0, -190)
  end
  if #toasts >= MAX then remove(toasts[#toasts]) end
  local t = get()
  t.icon:SetTexture(icon or "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Icon")
  local sealed = kind == "goal"
  t.seal:SetShown(sealed)
  t.icon:SetShown(not sealed)
  if sealed and ns.Theme then
    local c = ns.Theme.C("seal")
    t.seal:SetVertexColor(c[1], c[2], c[3], 1)
  end
  t.title:SetText(title or "")
  t.text:SetText(text or "")
  local w = math.max(t.title:GetStringWidth() or 0, t.text:GetStringWidth() or 0)
  t:SetWidth(math.min(math.max(w + 64, 220), 460))
  t.born = GetTime()
  t.onClick, t.hold = onClick, hold
  t:SetAlpha(1)
  table.insert(toasts, 1, t)
  layout()
  t:Show()
end
