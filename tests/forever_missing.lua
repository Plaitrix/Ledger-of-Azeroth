-- Game names the Forever client does not have, from /loa selftest in the game
-- ("not in this game: ..."). Update the list after each run on a new client.
-- With LUA_INIT=@tests/forever_missing.lua a test runs as Forever does: a stub
-- that sets one of these names is ignored, so an old call without a check
-- fails here instead of at the player's vendor. tests/missing_check.lua reads
-- the same list.
local NAMES = {
  "GetFactionInfo", "GetItemCooldown", "GetMerchantItemInfo", "GetMouseFocus", "GetNumFactions", "GetNumTalentTabs",
  "GetNumTradeSkills", "GetSpecialization", "GetSpecializationInfo", "GetSpellCooldown", "GetSpellInfo",
  "GetTradeSkillInfo", "GetTradeSkillItemLink", "GetTradeSkillLine", "GetTradeSkillNumMade", "GetTradeSkillNumReagents",
  "GetTradeSkillReagentInfo", "GetTradeSkillReagentItemLink", "GetTradeSkillRecipeLink", "GetWatchedFactionInfo",
  "IsEquippedItem", "IsPlayerAtEffectiveMaxLevel", "MAX_PLAYER_LEVEL", "MouseIsOver", "OpacitySliderFrame",
  "SetWatchedFactionIndex", "SplitContainerItem",
}
local set = {}
for _, n in ipairs(NAMES) do set[n] = true end
if not FOREVER_LIST_ONLY then
  setmetatable(_G, { __newindex = function(t, k, v) if not set[k] then rawset(t, k, v) end end })
end
return NAMES
