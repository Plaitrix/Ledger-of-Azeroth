-- Vendor deals: items a merchant sells for less than they fetch on the
-- auction house after the cut and the deposit, such as limited-stock
-- recipes. They get a green glow in the merchant window, a line on their
-- tooltip, and one chat line per visit.
local _, ns = ...
local V = {}
ns.VendorDeals = V
V.byIndex, V.byId, V.list = {}, {}, {}

local function enabled() return ns.db and ns.db.settings.vendorDeals ~= false end

-- What the merchant sells at index i.
local function merchantItem(i)
  local price, stack, avail, extended
  local got = false
  if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
    local ok, r = pcall(C_MerchantFrame.GetItemInfo, i)
    if ok and type(r) == "table" then
      got, price, stack, avail, extended = true, r.price, r.stackCount, r.numAvailable, r.hasExtendedCost
    end
  end
  if not got and GetMerchantItemInfo then
    local ok, name, _, p, q, a, _, _, ext = pcall(GetMerchantItemInfo, i)
    if ok and name then got, price, stack, avail, extended = true, p, q, a, ext end
  end
  local link = GetMerchantItemLink and GetMerchantItemLink(i)
  if not got or type(link) ~= "string" or ns.IsSecret(link) then return end
  return link, ns.Safe(price), ns.Safe(stack), ns.Safe(avail), extended
end

-- A deal at merchant index i, or nil: { index, link, id, cost, net, deposit, profit, stock }.
function V.Evaluate(i)
  local link, price, stack, avail, extended = merchantItem(i)
  if not link or extended or type(price) ~= "number" or price <= 0 then return end
  local P = ns.Prices
  if P.IsBoP(link) then return end
  local ah = P.Auction(link)
  if type(ah) ~= "number" or ah <= 0 then return end
  stack = (type(stack) == "number" and stack > 0) and stack or 1
  local cost = price / stack
  local net = math.floor(ah * (1 - ns.SellHint.Cut()))
  local deposit = ns.SellHint.Deposit(P.Vendor(link))
  local profit = net - deposit - cost
  local min = (ns.db.settings.vendorDealMin or 1) * 10000
  if profit < min or profit < cost * 0.2 then return end
  return {
    index = i, link = link, id = ns.ItemIDFromLink(link), cost = cost, net = net, deposit = deposit,
    profit = profit, stock = (type(avail) == "number" and avail > 0) and avail or nil,
  }
end

function V.Scan()
  wipe(V.byIndex) wipe(V.byId) wipe(V.list)
  if not enabled() or not GetMerchantNumItems then return V.list end
  for i = 1, GetMerchantNumItems() or 0 do
    local d = V.Evaluate(i)
    if d then
      V.byIndex[i] = d
      if d.id then V.byId[d.id] = d end
      V.list[#V.list + 1] = d
    end
  end
  table.sort(V.list, function(a, b) return a.profit > b.profit end)
  return V.list
end

-- Green glow on the merchant's buttons for the deals on this page.
local function glow(b)
  if not b.ledgerDeal then
    local t = b:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    t:SetBlendMode("ADD")
    t:SetVertexColor(0.3, 1, 0.3, 0.95)
    t:SetPoint("CENTER", b, "CENTER", 0, 0)
    local w, h = b:GetWidth(), b:GetHeight()
    t:SetSize((tonumber(w) or 37) * 1.8, (tonumber(h) or 37) * 1.8)
    b.ledgerDeal = t
  end
  return b.ledgerDeal
end

function V.Paint()
  local per = MERCHANT_ITEMS_PER_PAGE or 10
  local page = MerchantFrame and MerchantFrame.page or 1
  local buying = not MerchantFrame or MerchantFrame.selectedTab == nil or MerchantFrame.selectedTab == 1
  for i = 1, per do
    local b = _G["MerchantItem" .. i .. "ItemButton"]
    if b then
      local index = (type(page) == "number" and page > 0) and ((page - 1) * per + i) or b:GetID()
      local deal = enabled() and buying and V.byIndex[index]
      if deal then glow(b):Show() elseif b.ledgerDeal then b.ledgerDeal:Hide() end
    end
  end
end

function V.Announce()
  if not enabled() or ns.db.settings.vendorDealChat == false or #V.list == 0 then return end
  local parts = {}
  for i = 1, math.min(#V.list, 3) do
    local d = V.list[i]
    parts[#parts + 1] = d.link .. " +" .. ns.FormatMoney(d.profit, true)
  end
  ns.Print("|cff40ff40" .. (#V.list == 1 and "1 vendor deal" or (#V.list .. " vendor deals")) .. " here|r (sells for more on the auction house): "
    .. table.concat(parts, ", ") .. (#V.list > 3 and ", ..." or ""))
end

local busy, announce = false, false
local function update(withChat)
  if withChat then announce = true end
  if busy then return end
  busy = true
  C_Timer.After(0.3, function()
    busy = false
    if not (MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown()) then return end
    V.Scan()
    V.Paint()
    if announce then announce = false V.Announce() end
  end)
end
ns:On("MERCHANT_SHOW", function() update(true) end)
ns:On("MERCHANT_UPDATE", function() update(false) end)
ns:On("MERCHANT_CLOSED", function() announce = false wipe(V.byIndex) wipe(V.byId) wipe(V.list) end)
-- Repaint when the merchant window turns a page or shows the buyback tab.
local hooked = false
local function hookMerchant()
  if hooked or not MerchantFrame_UpdateMerchantInfo then return end
  hooked = true
  ns.Hook("MerchantFrame_UpdateMerchantInfo", V.Paint)
  if MerchantFrame_UpdateBuybackInfo then ns.Hook("MerchantFrame_UpdateBuybackInfo", V.Paint) end
end
hookMerchant()
ns:On("MERCHANT_SHOW", hookMerchant)

ns.OnItemTooltip(function(tt, id)
  if not enabled() or not (MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown()) then return end
  local d = V.byId[id]
  if not d then return end
  tt:AddLine(" ")
  tt:AddDoubleLine("|cffe8b860Ledger:|r vendor deal", "|cff40ff40+" .. ns.FormatMoney(d.profit) .. " each|r")
  tt:AddDoubleLine("  Price here", ns.FormatMoney(d.cost), 0.8, 0.8, 0.8)
  tt:AddDoubleLine("  Auction, after the cut", ns.FormatMoney(d.net), 0.8, 0.8, 0.8)
  if d.deposit > 0 then tt:AddDoubleLine("  Deposit (lost if unsold)", ns.FormatMoney(d.deposit), 0.8, 0.8, 0.8) end
  if d.stock then tt:AddDoubleLine("  In stock", tostring(d.stock), 0.8, 0.8, 0.8) end
  if tt.Show then tt:Show() end
end)
