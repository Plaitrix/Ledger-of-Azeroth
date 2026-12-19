-- Sounds and spoken alerts.
--   Ledger has a few sounds of its own (coin, quill, page, seal, chime),
--   made for it. Each kind of alert plays one: your pick, else the theme's,
--   else the default. "game" plays the game's own alert sound instead.
--   Spoken alerts read the alert aloud with the game's text to speech.
-- settings: alertSound (false = no sounds), soundFor[kind] = sound id,
--   speak (true = read alerts aloud), speakFor[kind] (false = not this one),
--   speakVoice (voice index), speakRate (-10..10).
local _, ns = ...
local S = {}
ns.Sound = S

local PATH = "Interface\\AddOns\\LedgerOfAzeroth\\Media\\Sounds\\"
S.SOUNDS = {
  { "coin", "Coins" }, { "quill", "Quill" }, { "page", "Page turn" }, { "seal", "Wax seal" },
  { "chime", "Chime" }, { "game", "Game alert" }, { "none", "No sound" },
}
-- Kinds of alert, with their default sound.
S.KINDS = {
  { "drop", "Big drops", "coin" }, { "goal", "Goals reached", "seal" }, { "target", "Item and farm targets", "quill" },
  { "wish", "Wish list items", "chime" }, { "alert", "Other alerts", "page" },
}
local DEFAULT = {}
for _, k in ipairs(S.KINDS) do DEFAULT[k[1]] = k[3] end

local function settings() return ns.db and ns.db.settings or {} end

-- The sound an alert of this kind plays.
function S.For(kind)
  kind = DEFAULT[kind or ""] and kind or "alert"
  local st = settings()
  local pick = st.soundFor and st.soundFor[kind]
  if pick then return pick end
  local th = ns.Theme and ns.Theme.Get and ns.Theme.Get()
  if th and th.sounds and th.sounds[kind] then return th.sounds[kind] end
  return DEFAULT[kind]
end

local function gameSound(kind)
  if not PlaySound then return end
  local id = 8959 -- raid warning
  if SOUNDKIT then
    if kind == "drop" or kind == "goal" or kind == "wish" then id = SOUNDKIT.UI_EPICLOOT_TOAST or SOUNDKIT.RAID_WARNING or id
    else id = SOUNDKIT.RAID_WARNING or id end
  end
  pcall(PlaySound, id, "Master")
end

-- Play a sound by its id (coin, quill...), ignoring the settings (for previews).
function S.PlayId(id, kind)
  if id == "none" then return end
  if id == "game" then return gameSound(kind) end
  if PlaySoundFile then pcall(PlaySoundFile, PATH .. id .. ".ogg", "Master") end
end

---------------------------------------------------------------------------
-- Quiet mode: no pop-ups, sounds or speech for a while, or inside dungeons
-- and raids. Alerts still go to the alert history.
---------------------------------------------------------------------------
function ns.Quiet()
  local st = settings()
  if (st.quietUntil or 0) > ns.Time() then return true end
  if st.quietInstances and IsInInstance then
    local inside, kind = IsInInstance()
    if inside and (kind == "party" or kind == "raid") then return true end
  end
  return false
end

-- minutes: a number, 0 = off. Returns the time it ends (or nil).
function S.QuietFor(minutes)
  local st = settings()
  minutes = tonumber(minutes) or 0
  st.quietUntil = minutes > 0 and (ns.Time() + minutes * 60) or nil
  if ns.HUD and ns.HUD.Update then pcall(ns.HUD.Update) end
  return st.quietUntil
end

function S.QuietText()
  local st = settings()
  local left = (st.quietUntil or 0) - ns.Time()
  if left > 0 then return "Quiet for " .. math.ceil(left / 60) .. " more minutes." end
  if st.quietInstances then return "Quiet inside dungeons and raids." end
  return "Alerts are on."
end

function S.Play(kind)
  if ns.simulating or ns.Quiet() then return end
  if settings().alertSound == false then return end
  S.PlayId(S.For(kind), kind)
end

---------------------------------------------------------------------------
-- Spoken alerts (text to speech)
---------------------------------------------------------------------------
local function voices()
  local VC = C_VoiceChat
  if not (VC and VC.GetTtsVoices) then return {} end
  local ok, list = pcall(VC.GetTtsVoices)
  return ok and type(list) == "table" and list or {}
end
S.Voices = voices

function S.CanSpeak()
  return C_VoiceChat and C_VoiceChat.SpeakText and #voices() > 0 or false
end

-- Strip color codes, links and textures so the voice reads plain words.
local function plain(text)
  text = tostring(text or "")
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  text = text:gsub("|H.-|h%[?(.-)%]?|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", "")
  -- Coins: 12g 34s 56c reads better as words.
  text = text:gsub("(%d+)g", "%1 gold"):gsub("(%d+)s", "%1 silver"):gsub("(%d+)c", "%1 copper")
  return text
end
S.Plain = plain

function S.Say(text)
  local list = voices()
  if #list == 0 then return false end
  local st = settings()
  local v = list[st.speakVoice or 1] or list[1]
  local id = type(v) == "table" and (v.voiceID or v.voiceId or v.id) or 0
  local rate = st.speakRate or 0
  local vol = 100
  local VC = C_VoiceChat
  -- The Forever dump lists SpeakText(voiceID, text, rate, volume, overlap);
  -- older clients had a destination after the text.
  local ok = pcall(VC.SpeakText, id, plain(text), rate, vol, true)
  if not ok and Enum and Enum.VoiceTtsDestination then
    ok = pcall(VC.SpeakText, id, plain(text), Enum.VoiceTtsDestination.LocalPlayback, rate, vol)
  end
  return ok
end

function S.Speak(kind, title, text)
  if ns.simulating or ns.Quiet() then return end
  local st = settings()
  if not st.speak then return end
  kind = DEFAULT[kind or ""] and kind or "alert"
  if st.speakFor and st.speakFor[kind] == false then return end
  S.Say((title or "") .. ((text and text ~= "") and (". " .. text) or ""))
end
