local _, ns = ...

-- Tells when a quest item is no longer needed by any quest, so that its bag
-- slot may be freed.
--
-- A wrong answer costs an item that cannot be got back, so the answer is
-- cautious, and when in doubt there is none. An item is only done with when:
--   * it is a quest item, bound, and less than rare,
--   * no recipe uses it,
--   * every quest known to use it, for this character's race and class, is
--     completed, at least one of them, and none is repeatable,
--   * a quest that hands it out has its next quest in the chain completed
--     too, as the item may be asked for there.
-- Quests are only judged by their completion. A quest that is merely out of
-- reach (an exclusive one done, a level too high) still counts as needed.

local DB = ns.DB
local Data = ns.Data

local QuestItems = {}
ns.QuestItems = QuestItems

local QUEST_ITEM_CLASS = 12
local RARE_QUALITY = 3
local BIND_ON_PICKUP, BIND_QUEST = 1, 4

-- The races Forever added sit above the 32nd bit of a quest's race mask
local RACE_BITS = { [95] = 2 ^ 32, [96] = 2 ^ 33 }

-- Masks exceed 32 bits, the bit library cannot handle them
local function HasBit(mask, bit)
  return math.floor(mask / bit) % 2 == 1
end

local function GetRaceBit()
  local _, _, raceId = UnitRace('player')

  if type(raceId) ~= 'number' then
    return nil
  end

  return RACE_BITS[raceId] or (raceId >= 1 and raceId <= 31 and 2 ^ (raceId - 1)) or nil
end

local function GetClassBit()
  local _, _, classId = UnitClass('player')
  return type(classId) == 'number' and classId >= 1 and 2 ^ (classId - 1) or nil
end

-- Returns whether a quest is for other races or classes only. A character
-- whose race or class is not known is taken to be able to do it.
local function IsForOthers(rule)
  local races, classes = rule[1], rule[2]
  local raceBit, classBit = GetRaceBit(), GetClassBit()

  if races > 0 and raceBit ~= nil and not HasBit(races, raceBit) then
    return true
  end

  return classes > 0 and classBit ~= nil and not HasBit(classes, classBit)
end

-- Returns the quests using an item that this character completed, if every
-- quest using it is, nil otherwise
function QuestItems:GetCompletedQuests(itemId)
  local quests = Data.questItems and Data.questItems[itemId]

  if quests == nil then
    return nil
  end

  local completed = {}

  for _, questId in ipairs(quests) do
    local rule = Data.questRules[questId]

    if rule == nil then
      return nil
    end

    if not IsForOthers(rule) then
      if rule[3] == 1 or DB:IsOnQuest(questId) or not DB:IsQuestCompleted(questId) then
        return nil
      end

      completed[#completed + 1] = questId
    end
  end

  -- Quests for other characters only: the item may have come from a trade,
  -- or the data be wrong
  if #completed == 0 then
    return nil
  end

  for _, questId in ipairs(Data.questItemGivers[itemId] or {}) do
    local rule = Data.questRules[questId]

    if rule == nil then
      return nil
    end

    local nextId = rule[4]

    if nextId > 0 and not IsForOthers(rule) and DB:IsQuestCompleted(questId) then
      local nextRule = Data.questRules[nextId]
      local isForOthers = nextRule ~= nil and IsForOthers(nextRule)

      if not isForOthers and not DB:IsQuestCompleted(nextId) then
        return nil
      end
    end
  end

  return completed
end

-- Returns the quests this character completed if an item is no longer
-- needed by any, nil if it is, or may be
function QuestItems:GetFinished(itemId)
  if Data.questItems == nil or Data.questItems[itemId] == nil then
    return nil
  end

  local _, _, quality, _, _, _, _, _, _, _, _, classId, _, bindType = ns.GetItemInfo(itemId)

  if classId ~= QUEST_ITEM_CLASS or quality == nil or quality >= RARE_QUALITY then
    return nil
  end

  -- An item that can be traded may still be sold or given away
  if bindType ~= BIND_ON_PICKUP and bindType ~= BIND_QUEST then
    return nil
  end

  if DB:GetUsedIn(itemId) ~= nil then
    return nil
  end

  return self:GetCompletedQuests(itemId)
end
