-- Minimal WoW API for the offline harness
NOW = 1000
local frames, timers, events = {}, {}, {}
local function noop() end

local methods = {}
local widgetMeta = { __index = function(_, k) return methods[k] or (type(k) == 'string' and k:match('^%u') and noop) or nil end }
local function widget(kind)
  local w = setmetatable({ kind = kind, scripts = {}, shown = true, text = '', value = 0 }, widgetMeta)
  return w
end
function methods:SetScript(n, f) self.scripts[n] = f end
function methods:GetScript(n) return self.scripts[n] end
function methods:HookScript(n, f) local o = self.scripts[n]; self.scripts[n] = function(...) if o then o(...) end f(...) end end
function methods:Show() local was = self.shown; self.shown = true; if not was and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() self.shown = false end
function methods:SetShown(s) if s then self:Show() else self:Hide() end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown end
function methods:SetText(t) self.text = t end
function methods:GetText() return self.text end
function methods:CreateTexture() return widget('Texture') end
function methods:CreateFontString() return widget('FontString') end
-- The Forever client raises an error for events it does not know
local UNKNOWN_EVENTS = { TRADE_SKILL_UPDATE = true }
function methods:RegisterEvent(e)
  if UNKNOWN_EVENTS[e] then error('Attempt to register unknown event "' .. e .. '"') end
  events[e] = events[e] or {}; events[e][self] = true
end
function methods:SetValue(v) self.value = v; if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end end
function methods:GetWidth() return 140 end
function methods:GetHeight() return 140 end
function methods:GetCenter() return 0, 0 end
function methods:GetEffectiveScale() return 1 end
function methods:IsOwned() return false end
function methods:StartMoving() end
function methods:StopMovingOrSizing() end
function methods:ClearFocus() end
function methods:SetBackdrop() end
function methods:GetFrameLevel() return 1 end
function methods:SetScale(s) self.scale = s end
function methods:GetScale() return self.scale or 1 end

function methods:SetCursorPosition(p) self.cursor = p end
function methods:GetCursorPosition() return self.cursor or 0 end
function methods:SetPropagateKeyboardInput(p) self.propagate = p end

function CreateFrame(kind, name, parent, template)
  local f = widget(kind)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end
UIParent, Minimap, GameTooltip = widget('Frame'), widget('Frame'), widget('GameTooltip')
BackdropTemplateMixin = {}
NUM_CHAT_WINDOWS = 1
ChatFrame1EditBox = widget('EditBox')
UISpecialFrames, SlashCmdList = {}, {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) CHATLOG[#CHATLOG + 1] = m end }
CHATLOG = {}
ITEM_QUALITY_COLORS = {}
for q = 0, 7 do ITEM_QUALITY_COLORS[q] = { hex = '|cff00000' .. q } end

function GetLocale() return TEST_LOCALE or 'enUS' end
function GetBuildInfo() return '1.60.1', '69893', 'Nov 1 2026', 16001 end
function GetTime() return NOW end
function GetServerTime() return math.floor(NOW) + 1700000000 end
function InCombatLockdown() return COMBAT or false end
function IsModifiedClick(kind) return kind == 'DRESSUP' and CTRL and not ALT or false end
-- The dressing room only takes what can be worn
DRESSED = {}
function DressUpItemLink(link)
  local itemId = tonumber(link:match('item:(%d+)'))
  if ITEMS[itemId] == nil or ITEMS[itemId].class ~= 4 and ITEMS[itemId].class ~= 2 then return false end
  DRESSED[#DRESSED + 1] = itemId
  return true
end
function geterrorhandler() return function(m) error(m, 0) end end
function GetCursorPosition() return 10, 10 end
function GetRealZoneText() return ZONE or 'Testzone' end
UNIT_GUIDS = {}
function UnitGUID(unit) return UNIT_GUIDS[unit] or 'Creature-0-1-2-3-99999-0000ABCDEF' end
function UnitClass() return 'Mage', 'MAGE', 8 end
function UnitRace() return 'Orc', 'Orc', 2 end
function time() return math.floor(NOW) end
ITEM_COUNTS, BANK_COUNTS = {}, {}
function GetItemCount(id, withBank) return (ITEM_COUNTS[id] or 0) + (withBank and BANK_COUNTS[id] or 0) end
SKILL_LINES = { { 'Tailoring' } }
function GetNumSkillLines() return #SKILL_LINES end
function GetSkillLineInfo(i)
  local line = SKILL_LINES[i]
  if line.header then return line[1], true, line.expanded end
  return line[1], false, nil, line[2] or 150, 0, 0, line[3] or 225
end
function GetRealmName() return 'Testrealm' end
-- The open profession window
TRADE_LINE, TRADE = { 'Tailoring', 150, 225 }, {}
function GetTradeSkillLine() return unpack(TRADE_LINE) end
function GetNumTradeSkills() return #TRADE end
function GetTradeSkillInfo(i) return TRADE[i][1], TRADE[i][2] end
function GetTradeSkillRecipeLink(i) return TRADE[i][3] end
ERR_LEARN_RECIPE_S = 'You have learned how to create a new item: %s.'
BINDING_KEY = nil
function GetBindingKey() return BINDING_KEY end
function UnitName() return 'Test Vendor' end
function GetMerchantNumItems() return 2 end
function GetMerchantItemID(i) return ({ 5772, 2605 })[i] end
function GetMerchantItemInfo(i) return 'x', 1, ({ 500, 50 })[i], 1 end
function strsplit(sep, s) local out = {}; for part in (s .. sep):gmatch('(.-)' .. sep) do out[#out + 1] = part end; return unpack(out) end
C_Timer = { After = function(d, f) timers[#timers + 1] = { at = NOW + d, f = f } end }
C_Map = { GetAreaInfo = function(id) return 'Zone' .. id end, GetBestMapForUnit = function() return 1 end,
  GetPlayerMapPosition = function() return { GetXY = function() return 0.5, 0.25 end } end }
local profNames = { [3908] = 'Tailoring', [2550] = 'Cooking' }
C_Spell = { GetSpellName = function(id) return profNames[id] or ('Spell ' .. id) end, GetSpellTexture = function() return 136243 end }

-- A simulated item server: answers late, drops some queries, never answers hidden items
ITEMS, QUERIES = {}, 0
local cached, inflight = {}, {}
local function info(id)
  local i = ITEMS[id]
  return i.name, '|cffffffff|Hitem:' .. id .. '::::::::|h[' .. i.name .. ']|h|r', i.quality or 1, i.ilvl or 10, i.minLevel or 0,
    i.typeName or 'Miscellaneous', i.subName or 'Junk', 20, i.slot or '', 134400, i.price or 0, i.class or 15, i.sub or 0,
    i.bind or 0
end
C_Item = {
  IsItemDataCachedByID = function(id) return cached[id] == true end,
  GetItemInfoInstant = function(id)
    local i = ITEMS[id]
    if not i then return nil end
    return id, i.typeName or 'Miscellaneous', i.subName or 'Junk', i.slot or '', 134400, i.class or 15, i.sub or 0
  end,
  GetItemInfo = function(id)
    local i = ITEMS[id]
    if not i then return nil end
    if cached[id] then return info(id) end
    if not inflight[id] and not i.hidden then
      QUERIES = QUERIES + 1
      -- about 6% of the queries are dropped by the server
      if (QUERIES * 7919 + id) % 101 >= 6 then inflight[id] = NOW + 0.2 end
    end
    return nil
  end,
}

-- Item tooltips as data: the name, the slots of a bag and the lines given
CONTAINER_SLOTS = '%d Slot %s'
C_TooltipInfo = {
  GetItemByID = function(id)
    local i = ITEMS[id]
    if not i then return nil end
    local lines = { { leftText = i.name } }
    if i.slots then lines[#lines + 1] = { leftText = CONTAINER_SLOTS:format(i.slots, i.subName or 'Bag') } end
    for _, text in ipairs(i.lines or {}) do lines[#lines + 1] = { leftText = text } end
    return { lines = lines }
  end,
}

function FireEvent(e, ...)
  for f in pairs(events[e] or {}) do if f.scripts.OnEvent then f.scripts.OnEvent(f, e, ...) end end
end
function Tick(dt)
  NOW = NOW + dt
  for id, at in pairs(inflight) do
    if at <= NOW then inflight[id] = nil; cached[id] = true; FireEvent('GET_ITEM_INFO_RECEIVED', id, true) end
  end
  for i = #timers, 1, -1 do
    if timers[i].at <= NOW then local t = table.remove(timers, i); t.f() end
  end
  for i = 1, #frames do
    local f = frames[i]
    if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt) end
  end
end

-- Tooltip pipeline
Enum = { TooltipDataType = { Item = 0, Unit = 2 } }
TOOLTIP_CALLS, UNIT_CALLS = {}, {}
TooltipDataProcessor = { AddTooltipPostCall = function(kind, f) local calls = kind == 2 and UNIT_CALLS or TOOLTIP_CALLS; calls[#calls + 1] = f end }
SHIFT = false
function IsShiftKeyDown() return SHIFT end
function UnitFactionGroup() return 'Horde' end
TIP = {}
function GameTooltip:AddLine(text) TIP[#TIP + 1] = text end
function GameTooltip:AddDoubleLine(left, right) TIP[#TIP + 1] = left .. '   [' .. right .. ']' end
function GameTooltip:GetOwner() return TIP_OWNER end
function ShowItemTooltip(id) TIP = {}; TIP_ITEM = id; TIP_UNIT = nil; for _, f in ipairs(TOOLTIP_CALLS) do f(GameTooltip, { id = id }) end; return TIP end

-- Tooltip owners and data refreshes
TIP_ITEM = nil
REFRESHES = 0
function GameTooltip:GetItem() if TIP_ITEM then return 'x', '|Hitem:' .. TIP_ITEM .. '::|h' end end
TIP_UNIT = nil
function ShowUnitTooltip(guid) TIP = {}; TIP_ITEM = nil; TIP_UNIT = guid; UNIT_GUIDS.mouseover = guid; for _, f in ipairs(UNIT_CALLS) do f(GameTooltip, { guid = guid }) end; return TIP end
function GameTooltip:GetUnit() if TIP_UNIT then return 'Some Creature', 'mouseover' end end
function GameTooltip:RefreshData() REFRESHES = REFRESHES + 1; if TIP_ITEM then ShowItemTooltip(TIP_ITEM) elseif TIP_UNIT then ShowUnitTooltip(TIP_UNIT) end end
function GameTooltip:IsShown() return true end

-- Addon messages
SENT = {}
-- Chat messages, which the game refuses over 255 bytes
SAID = {}
C_ChatInfo = { RegisterAddonMessagePrefix = function() return true end,
  SendChatMessage = function(text, chatType, _, target) assert(#text <= 255, #text); SAID[#SAID + 1] = { text, chatType, target } end,
  SendAddonMessage = function(prefix, text, channel, target) assert(#text <= 255); SENT[#SENT + 1] = { prefix, text, channel, target } end }
IN_GUILD = true
function IsInGuild() return IN_GUILD end
function IsInGroup() return false end
function IsInRaid() return false end
LE_PARTY_CATEGORY_INSTANCE = 2
function Ambiguate(name) return (name:gsub('%-.*$', '')) end

ADDON_VERSION = 'v1.1.1'
C_AddOns = { GetAddOnMetadata = function(_, field) if field == 'Version' then return ADDON_VERSION end end }

-- Modified clicks and links
ALT, CTRL, MOUSE_BUTTON = false, false, 'LeftButton'
function IsAltKeyDown() return ALT end
function IsControlKeyDown() return CTRL end
function GetMouseButtonClicked() return MOUSE_BUTTON end
function hooksecurefunc(owner, name, hook)
  if type(owner) == 'string' then owner, name, hook = _G, owner, name end
  local original = owner[name]
  owner[name] = function(...) local r = { original(...) }; hook(...); return unpack(r) end
end
INSERTED = {}
function HandleModifiedItemClick(link) if SHIFT and not ALT and not CTRL then return ChatEdit_InsertLink(link) end end
function ChatEdit_InsertLink(link) return ChatFrameUtil.InsertLink(link) end
ChatFrameUtil = { InsertLink = function(link) INSERTED[#INSERTED + 1] = link; return false end }
function methods:SetFocus() FOCUS = self end
function methods:HasFocus() return FOCUS == self end

-- The quest log
ACTIVE_QUESTS = {}
COMPLETED_QUESTS = {}
C_QuestLog = { IsOnQuest = function(questId) return ACTIVE_QUESTS[questId] == true end,
  IsQuestFlaggedCompleted = function(questId) return COMPLETED_QUESTS[questId] == true end }

-- Containers, what is worn, and the mail
BAGS, WORN, INBOX, OUTBOX = {}, {}, {}, {}
C_Container = {
  GetContainerNumSlots = function(bag) return BAGS[bag] and 16 or 0 end,
  GetContainerItemInfo = function(bag, slot)
    local item = BAGS[bag] and BAGS[bag][slot]
    return item and { itemID = item[1], stackCount = item[2] } or nil
  end,
}
function GetInventoryItemID(_, slot) return WORN[slot] end
function GetInboxNumItems() return #INBOX end
function GetInboxHeaderInfo(mail) return nil, nil, 'Someone', 'Subject', 0, INBOX[mail].cod or 0 end
function GetInboxItem(mail, attachment)
  local item = INBOX[mail][attachment]
  if item then return 'x', item[1], 134400, item[2] end
end
function GetSendMailItem(attachment)
  local item = OUTBOX[attachment]
  if item then return 'x', item[1], 134400, item[2] end
end
function SendMail() end
