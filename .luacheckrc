-- luacheck settings (tests/run.sh and GitHub run it).
-- Only one thing is checked: names Ledger reads that are not a local, a
-- Lua function or a known game name. That catches typos (a misspelled
-- local becomes a global that is always nil). A new game function goes
-- in read_globals below.
std = "lua51"
only = { "111", "112", "113" }
exclude_files = { "Libs/", "tests/", "tools/" }
max_line_length = false
globals = { "LedgerOfAzerothDB", "SlashCmdList", "SLASH_LEDGEROFAZEROTH1", "SLASH_LEDGEROFAZEROTH2",
  "BINDING_HEADER_LEDGEROFAZEROTH",
  "BINDING_NAME_LEDGEROFAZEROTH_FARM", "BINDING_NAME_LEDGEROFAZEROTH_OPTIONS", "BINDING_NAME_LEDGEROFAZEROTH_PAUSE", "BINDING_NAME_LEDGEROFAZEROTH_PIN1", "BINDING_NAME_LEDGEROFAZEROTH_PIN2",
  "BINDING_NAME_LEDGEROFAZEROTH_PIN3", "BINDING_NAME_LEDGEROFAZEROTH_PIN4", "BINDING_NAME_LEDGEROFAZEROTH_PIN5", "BINDING_NAME_LEDGEROFAZEROTH_SEARCH", "BINDING_NAME_LEDGEROFAZEROTH_TOGGLE", "StaticPopupDialogs" }
read_globals = {
  "debugstack",  "TakeTaxiNode", "GetRepairAllCost", "CanMerchantRepair", "CanGuildBankRepair", "GetInventoryItemDurability", "C_DateAndTime", "GetSecondsUntilDailyReset", "GetSecondsUntilWeeklyReset", "IsResting", "IsInRaid", "ATTACHMENTS_MAX_RECEIVE", "InboxFrame", "NUM_CHAT_WINDOWS", "GetChatWindowInfo", "FCF_OpenNewWindow", "ChatFrame_RemoveAllMessageGroups", "ChatFrame_RemoveAllChannels", "ToggleWorldMap", "UnitIsDeadOrGhost",
  "ATTACHMENTS_MAX_SEND", "AUCTION_EXPIRED_MAIL_SUBJECT", "AUCTION_REMOVED_MAIL_SUBJECT", "Ambiguate",
  "Auctionator", "AutoLootMailItem", "BreakUpLargeNumbers", "BuybackItem", "CANCEL", "CLASS_ICON_TCOORDS",
  "CLOSE", "C_AddOns", "C_AuctionHouse", "C_ChatInfo", "C_ClassTalents", "C_Container", "C_GuildBank",
  "C_Item", "C_Map", "C_MerchantFrame", "C_PvP", "C_QuestLine", "C_QuestLog", "C_Reputation", "C_SkillInfo",
  "C_SpecializationInfo", "C_Spell", "C_SuperTrack", "C_Timer", "C_TradeSkillUI", "C_Traits",
  "C_VignetteInfo", "C_VoiceChat", "ChatEdit_InsertLink", "ClearCursor", "ClearSendMail",
  "ClickSendMailItemButton", "ColorPickerFrame", "CreateFrame", "CursorHasItem", "DELETE",
  "ERR_AUCTION_EXPIRED_S", "ERR_AUCTION_SOLD_S", "ERR_AUCTION_STARTED", "Enum", "EventRegistry",
  "GameFontHighlight", "GameFontHighlightSmall", "GameTooltip", "GameTooltip_Hide", "GetAchievementInfo",
  "GetAddOnMemoryUsage", "GetBuildInfo", "GetBuybackItemLink", "GetCategoryInfo",
  "GetCategoryNumAchievements", "GetCursorPosition", "GetFactionInfo", "GetGuildBankMoney",
  "GetInboxHeaderInfo", "GetInboxInvoiceInfo", "GetInboxNumItems", "GetInstanceInfo", "GetInventoryItemLink",
  "GetItemCooldown", "GetItemCount", "GetItemInfo", "GetItemInfoInstant", "GetItemStats", "GetLocale",
  "GetLootSlotInfo", "GetLootSlotLink", "GetLootSlotType", "GetLootSourceInfo",
  "GetMaxLevelForPlayerExpansion", "GetMaxPlayerLevel", "GetMerchantItemCostInfo", "GetMerchantItemCostItem",
  "GetMerchantItemInfo", "GetMerchantItemLink", "GetMerchantNumItems", "GetMoney", "GetMouseFoci",
  "GetMouseFocus", "GetNumFactions", "GetNumLootItems", "GetNumQuestChoices", "GetNumQuestLogChoices",
  "GetNumQuestLogRewards", "GetNumSavedInstances", "GetNumTalentTabs", "GetNumTradeSkills",
  "GetProfessionInfo", "GetProfessions", "GetQuestID", "GetQuestItemInfo", "GetQuestItemLink",
  "GetQuestLogItemLink", "GetQuestLogRewardMoney", "GetQuestReward", "GetRealZoneText", "GetRealmName",
  "GetSavedInstanceInfo", "GetScreenHeight", "GetScreenWidth", "GetSendMailItem", "GetSendMailMoney",
  "GetSendMailPrice", "GetSpecialization", "GetSpecializationInfo", "GetSpellCooldown", "GetSpellInfo",
  "GetStatistic", "GetStatisticsCategoryList", "GetSubZoneText", "GetTime", "GetTitleText",
  "GetTradeSkillInfo", "GetTradeSkillItemLink", "GetTradeSkillLine", "GetTradeSkillNumMade",
  "GetTradeSkillNumReagents", "GetTradeSkillReagentInfo", "GetTradeSkillReagentItemLink",
  "GetTradeSkillRecipeLink", "GetUnitName", "GetUnitSpeed", "GetWatchedFactionInfo", "GetXPExhaustion",
  "GetZoneText", "HandleModifiedItemClick", "HideUIPanel", "InCombatLockdown", "IsAltKeyDown",
  "IsControlKeyDown", "IsEquippedItem", "IsFishingLoot", "IsInGroup", "IsInGuild", "IsInInstance",
  "IsModifiedClick", "IsPlayerAtEffectiveMaxLevel", "IsPlayerSpell", "IsShiftKeyDown", "IsSpellKnown",
  "IsXPUserDisabled", "ItemRefTooltip", "LOCALIZED_CLASS_NAMES_MALE", "LearnTalent",
  "LedgerOfAzerothOptions", "LedgerOfAzerothShareCard", "LibStub", "MAX_PLAYER_LEVEL",
  "MERCHANT_ITEMS_PER_PAGE", "MailFrame", "MerchantFrame", "MerchantFrame_UpdateBuybackInfo",
  "MerchantFrame_UpdateMerchantInfo", "Minimap", "MouseIsOver", "NO", "OKAY", "OpacitySliderFrame",
  "PlaySound", "PlaySoundFile", "QueryGuildBankLog", "QuestInfoRewardsFrame", "RAID_CLASS_COLORS",
  "ReloadUI", "RepairAllItems", "RequestRaidInfo", "RequestTimePlayed", "SOUNDKIT", "STANDARD_TEXT_FONT",
  "STATISTICS", "Screenshot", "SendMail", "SendMailFrame", "SetSendMailMoney", "SetWatchedFactionIndex",
  "Settings", "SettingsPanel", "SplitContainerItem", "StaticPopup_Show", "TSM_API", "TakeInboxItem",
  "TakeInboxMoney", "ToggleWorldMap", "TooltipDataProcessor", "UIParent", "UISpecialFrames", "UiMapPoint",
  "UnitClass", "UnitCreatureType", "UnitExists", "UnitFactionGroup", "UnitFullName", "UnitGUID", "UnitIsAFK",
  "UnitIsDead", "UnitIsPlayer", "UnitLevel", "UnitName", "UnitOnTaxi", "UnitRace", "UnitXP", "UnitXPMax",
  "UpdateAddOnMemoryUsage", "WorldFrame", "WorldMapFrame", "YES", "amount", "date", "debugprofilestop",
  "geterrorhandler", "hooksecurefunc", "issecretvalue", "seterrorhandler", "strsplit", "tinsert", "wipe",
}
