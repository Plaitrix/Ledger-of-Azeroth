-- Sell hint on item tooltips: auction house or vendor?
--
-- The math, per item:
--   auction = auction price - 5% cut (the deposit comes back when it sells)
--   deposit = about 15% of the vendor price per 12 hours listed; it is lost
--             when the auction runs out unsold
--   Auction house: auction - deposit > vendor (still ahead after one
--                  failed listing)
--   Auction house, small gain: auction > vendor, but one failed listing
--                  eats the difference
--   Vendor: otherwise
local _, ns = ...
local H = {}
ns.SellHint = H

local CUT = 0.05
local DEPOSIT_PER_12H = 0.15

-- Returns verdict ("ah" | "close" | "vendor" | nil), auction net, deposit, vendor.
function H.Evaluate(link)
  local P = ns.Prices
  local vendor = P.Vendor(link) or 0
  local ah = (not P.IsBoP(link)) and P.Auction(link) or nil
  if not ah or ah <= 0 then
    if vendor > 0 then return "vendor", nil, nil, vendor end
    return nil
  end
  local hours = ns.db.settings.ahHours or 24
  local net = math.floor(ah * (1 - CUT))
  local deposit = math.floor(vendor * DEPOSIT_PER_12H * hours / 12)
  if net - deposit > vendor then return "ah", net, deposit, vendor end
  if net > vendor then return "close", net, deposit, vendor end
  return "vendor", net, deposit, vendor
end

local TEXT = {
  ah = "|cff40ff40Auction house|r",
  close = "|cffffd040Auction house, small gain|r",
  vendor = "|cffffb060Vendor|r",
}

local function add(tt, link)
  if not (ns.db and ns.db.settings.sellHint ~= false and link) then return end
  local verdict, net, deposit, vendor = H.Evaluate(link)
  if not verdict then return end
  if verdict == "vendor" and not net and ns.db.settings.sellHintAlways ~= true then return end -- no auction price: nothing to compare
  tt:AddLine(" ")
  tt:AddDoubleLine("|cffe8b860Ledger:|r sell at", TEXT[verdict])
  if net then
    tt:AddDoubleLine("  Auction, after the 5% cut", ns.FormatMoney(net), 0.8, 0.8, 0.8)
    if deposit and deposit > 0 then
      tt:AddDoubleLine("  Deposit, " .. (ns.db.settings.ahHours or 24) .. "h (lost if unsold)", "about " .. ns.FormatMoney(deposit), 0.8, 0.8, 0.8)
    end
  end
  tt:AddDoubleLine("  Vendor", vendor > 0 and ns.FormatMoney(vendor) or "no vendor price", 0.8, 0.8, 0.8)
  if tt.Show then tt:Show() end
end

ns:Listen("READY", function()
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
      local id = data and data.id
      if ns.IsSecret(id) or not id then return end
      local link
      if tt.GetItem then
        local ok, _, l = pcall(tt.GetItem, tt)
        if ok and type(l) == "string" and not ns.IsSecret(l) then link = l end
      end
      add(tt, link or ns.Prices.LinkFor(id))
    end)
  elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetItem", function(tt)
      local _, link = tt:GetItem()
      add(tt, link)
    end)
  end
end)
