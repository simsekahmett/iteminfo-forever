local _, ns = ...
local L = ns.L

-- Lookups over the scanned items and the static recipe & source data.
--
-- Entries are referred to by a single number: an item by its ID, and a spell
-- that creates no item (e.g. an enchant) by its negated spell ID.

local Data = ns.Data
local Scanner = ns.Scanner
local GetItemInfo = ns.GetItemInfo
local GetItemInfoInstant = ns.GetItemInfoInstant

local DB = {}
ns.DB = DB

-- Indices of a spell's fields in 'Data.spells'
local ITEM, PROF, SKILL, YELLOW, GREEN, REAGENTS, MADE = 1, 2, 3, 4, 5, 6, 7

-- The profession IDs used by the recipe data, with the spell that names them
local professions = {
  [1] = { spell = 3273, name = 'First Aid' },
  [2] = { spell = 2018, name = 'Blacksmithing' },
  [3] = { spell = 2108, name = 'Leatherworking' },
  [4] = { spell = 2259, name = 'Alchemy' },
  [5] = { spell = 2366, name = 'Herbalism' },
  [6] = { spell = 2550, name = 'Cooking' },
  [7] = { spell = 2575, name = 'Mining' },
  [8] = { spell = 3908, name = 'Tailoring' },
  [9] = { spell = 4036, name = 'Engineering' },
  [10] = { spell = 7411, name = 'Enchanting' },
  [11] = { spell = 7732, name = 'Fishing' },
  [12] = { spell = 8618, name = 'Skinning' },
  [13] = { spell = 2842, name = 'Poisons' },
}

------------------------------------------
-- Setup
------------------------------------------

function DB:Init(saved)
  saved.soldBy = saved.soldBy or {}
  saved.limited = saved.limited or {}
  saved.merchants = saved.merchants or {}
  self.saved = saved

  self.createdBy = {} -- itemId -> { spellId, ... }
  self.usedIn = {} -- itemId -> { spellId, ... }
  self.recipesFor = {} -- spellId -> { recipeItemId, ... }
  self.profSpells = {} -- profession -> { spellId, ... } sorted by skill
  self.lowerNames = {}
  self.itemClass = {}
  self.classes = {}
  self.classifiedCount = 0

  local function append(index, key, value)
    local list = index[key]

    if list == nil then
      list = {}
      index[key] = list
    end

    list[#list + 1] = value
  end

  self.decipheredInto = {} -- itemId -> { itemId, ... }
  self.decipheredFrom = {} -- itemId -> { itemId, ... }

  for _, tier in ipairs(Data.scrollTiers or {}) do
    for _, itemId in ipairs(tier.from) do
      self.decipheredInto[itemId] = tier.into
    end
    for _, itemId in ipairs(tier.into) do
      self.decipheredFrom[itemId] = tier.from
    end
  end

  self.recipeCount = 0

  for spellId, spell in pairs(Data.spells) do
    self.recipeCount = self.recipeCount + 1

    if spell[ITEM] ~= 0 then
      append(self.createdBy, spell[ITEM], spellId)
    end

    local reagents = spell[REAGENTS]
    for index = 1, #reagents, 2 do
      append(self.usedIn, reagents[index], spellId)
    end

    append(self.profSpells, spell[PROF], spellId)
  end

  for itemId, spellId in pairs(Data.recipeItems) do
    append(self.recipesFor, spellId, itemId)
  end

  local function bySkill(a, b)
    local skillA, skillB = Data.spells[a][SKILL], Data.spells[b][SKILL]

    if skillA ~= skillB then
      return skillA < skillB
    end

    return a < b
  end

  for _, list in pairs(self.profSpells) do
    table.sort(list, bySkill)
  end
  for _, list in pairs(self.createdBy) do
    table.sort(list, bySkill)
  end
  for _, list in pairs(self.usedIn) do
    table.sort(list, function(a, b)
      local profA, profB = Data.spells[a][PROF], Data.spells[b][PROF]

      if profA ~= profB then
        return profA < profB
      end

      return bySkill(a, b)
    end)
  end
  for _, list in pairs(self.recipesFor) do
    table.sort(list)
  end
end

------------------------------------------
-- Entries
------------------------------------------

-- Returns the reference of what a spell makes
function DB:GetSpellRef(spellId)
  local item = Data.spells[spellId][ITEM]
  return item ~= 0 and item or -spellId
end

function DB:GetName(ref)
  if ref < 0 then
    return ns.GetSpellName(-ref) or ('Spell #' .. -ref)
  end

  return Scanner:GetName(ref) or (GetItemInfo(ref)) or ('Item #' .. ref)
end

-- Returns an entry's name in its quality color
function DB:GetColoredName(ref)
  if ref < 0 then
    return '|cff71d5ff' .. self:GetName(ref) .. '|r'
  end

  local quality = Scanner:GetQuality(ref)
  if quality == nil then
    quality = select(3, GetItemInfo(ref))
  end

  return ns.QualityColor(quality) .. self:GetName(ref) .. '|r'
end

function DB:GetIcon(ref)
  if ref < 0 then
    return ns.GetSpellIcon(-ref)
  end

  return (select(5, GetItemInfoInstant(ref)))
end

function DB:GetLowerName(ref)
  local lowerName = self.lowerNames[ref]

  if lowerName == nil then
    lowerName = ns.Lower(self:GetName(ref))

    -- Only names that are known for certain are kept
    if ref < 0 or Scanner:GetName(ref) ~= nil then
      self.lowerNames[ref] = lowerName
    end
  end

  return lowerName
end

------------------------------------------
-- Professions
------------------------------------------

function DB:GetProfessionName(profession)
  local info = professions[profession]

  if info == nil then
    return UNKNOWN or '?'
  end

  return ns.GetSpellName(info.spell) or info.name
end

function DB:GetProfessionIcon(profession)
  local info = professions[profession]
  return info and ns.GetSpellIcon(info.spell) or nil
end

-- Returns the icons of the professions of a list of spells, as text that can
-- be embedded in a line. Each profession is listed once.
function DB:GetProfessionIcons(spellIds, size)
  local icons, seen = {}, {}

  for index = 1, #spellIds do
    local profession = Data.spells[spellIds[index]][PROF]

    if not seen[profession] then
      seen[profession] = true

      local icon = self:GetProfessionIcon(profession)
      if icon ~= nil then
        icons[#icons + 1] = string.format('|T%s:%d|t', icon, size or 14)
      end
    end
  end

  return table.concat(icons, ' ')
end

-- Returns the number of recipes known, across every profession
function DB:GetRecipeCount()
  return self.recipeCount
end

-- Returns the professions that have recipes, sorted by name
function DB:GetProfessions()
  local list = {}

  for profession in pairs(self.profSpells) do
    list[#list + 1] = profession
  end

  table.sort(list, function(a, b)
    return self:GetProfessionName(a) < self:GetProfessionName(b)
  end)

  return list
end

-- Returns the spells of a profession, sorted by skill
function DB:GetProfessionSpells(profession)
  return self.profSpells[profession]
end

-- Returns a spell's profession, required skill, the skill at which it turns
-- yellow and green (0 if unknown), its reagents and the number of items made
function DB:GetSpell(spellId)
  local spell = Data.spells[spellId]

  if spell == nil then
    return nil
  end

  return spell[PROF], spell[SKILL], spell[YELLOW], spell[GREEN], spell[REAGENTS], spell[MADE] or 1
end

function DB:GetCreatedBy(itemId)
  return self.createdBy[itemId]
end

function DB:GetUsedIn(itemId)
  return self.usedIn[itemId]
end

-- Returns the recipe items that teach a spell
function DB:GetRecipeItems(spellId)
  return self.recipesFor[spellId]
end

-- Returns the spell taught by a recipe item
function DB:GetTaughtSpell(itemId)
  return Data.recipeItems[itemId]
end

-- Returns the scrolls an undeciphered scroll may turn into, any one of them
function DB:GetDecipheredInto(itemId)
  return self.decipheredInto[itemId]
end

-- Returns the undeciphered scrolls that may turn into a scroll
function DB:GetDecipheredFrom(itemId)
  return self.decipheredFrom[itemId]
end

------------------------------------------
-- Sources
------------------------------------------

local function GetZoneName(areaId)
  if areaId ~= nil and areaId > 0 and C_Map and C_Map.GetAreaInfo then
    return C_Map.GetAreaInfo(areaId)
  end
end

-- Returns an NPC's name, zone, coordinates (-1 if unknown) and the factions
-- it's friendly to ('A', 'H' or 'AH')
function DB:GetNpc(npcId)
  local npc = Data.npcs[npcId]
  local seen = self.saved.merchants[npcId]

  if npc == nil then
    if seen == nil then
      return 'NPC #' .. npcId, nil, -1, -1, ''
    end

    return seen.name, seen.zone, seen.x or -1, seen.y or -1, ''
  end

  local name = (Data.npcNames and Data.npcNames[npcId]) or (seen and seen.name) or npc[1]
  return name, GetZoneName(npc[2]), npc[3], npc[4], npc[5]
end

-- Returns levels as text, one alone if the lowest is the highest
local function FormatLevels(low, high)
  if low == nil then
    return nil
  end

  return low == high and tostring(low) or low .. '-' .. high
end

-- Returns a creature's level or range of levels as text, nil if unknown
function DB:GetNpcLevel(npcId)
  local npc = Data.npcs[npcId]

  if npc == nil then
    return nil
  end

  return FormatLevels(npc[6], npc[7])
end

-- Returns the levels of the creatures of a world drop as text, nil if unknown
function DB:GetWorldDropLevel(itemId)
  local levels = Data.worldDropLevels and Data.worldDropLevels[itemId]

  if levels == nil then
    return nil
  end

  return FormatLevels(levels[1], levels[2])
end

-- Returns the NPCs that sell an item, and what they ask for it
function DB:GetVendors(itemId)
  local seen = self.saved.soldBy[itemId]
  local static = Data.vendors[itemId]

  if seen == nil and static == nil then
    return nil
  end

  local vendors, known = {}, {}

  if static ~= nil then
    for index = 1, #static do
      vendors[index] = static[index]
      known[static[index]] = true
    end
  end

  if seen ~= nil then
    for npcId in pairs(seen) do
      if not known[npcId] then
        vendors[#vendors + 1] = npcId
      end
    end
  end

  return vendors, self:GetBuyPrice(itemId)
end

-- Returns the vendors of an item that deal with the player's faction, or all
-- of them if none do
function DB:GetUsableVendors(itemId)
  local vendors = self:GetVendors(itemId)

  if vendors == nil then
    return nil
  end

  local faction = UnitFactionGroup('player') == 'Horde' and 'H' or 'A'
  local usable = {}

  for index = 1, #vendors do
    local _, _, _, _, friendly = self:GetNpc(vendors[index])

    if friendly == nil or friendly == '' or friendly:find(faction, 1, true) then
      usable[#usable + 1] = vendors[index]
    end
  end

  return #usable > 0 and usable or vendors
end

-- Returns the bundles of a Waylaid Crate as { itemId, count, ... }, any one of
-- which fills it, or nil for any other item
function DB:GetCrateFills(itemId)
  return Data.crates and Data.crates[itemId]
end

-- Returns what vendors ask for an item, without a reputation discount. Every
-- vendor asks the same, the discount only lowers what was seen at one, so the
-- highest price seen counts. A price of 0 seen means the vendors take
-- something else, such as honor, whatever the item table says.
function DB:GetBuyPrice(itemId)
  local seen = self.saved.soldBy[itemId]
  local known = Data.buyPrices and Data.buyPrices[itemId]
  local highest

  for _, price in pairs(seen or {}) do
    if highest == nil or price > highest then
      highest = price
    end
  end

  if highest == nil then
    return known
  elseif highest == 0 then
    return nil
  end

  return math.max(highest, known or 0)
end

-- A vendor asks less of a character its faction holds in honor, in percent.
-- Forever keeps to the discount of Classic: a higher standing gives no more.
local HONORED, DISCOUNT = 6, 10

-- Returns the player's standing with a faction, from 1, Hated, to 8, Exalted,
-- or nil if the game does not tell
local function GetStanding(factionId)
  local GetData = C_Reputation and C_Reputation.GetFactionDataByID
  local success, standing

  if GetData ~= nil then
    local info
    success, info = pcall(GetData, factionId)
    standing = success and type(info) == 'table' and info.reaction or nil
  elseif _G.GetFactionInfoByID ~= nil then
    success, _, _, standing = pcall(_G.GetFactionInfoByID, factionId)
  end

  if not success or ns.IsSecret(standing) or type(standing) ~= 'number' then
    return nil
  end

  return standing
end

-- Returns which of an item's vendors ask less of the player, as a set of NPC
-- IDs, and how much they ask, or nil if all of them ask the full price. Only
-- a price of the item table gets the discount: one merely seen at a vendor
-- may have it already.
function DB:GetDiscount(itemId)
  local price = self:GetBuyPrice(itemId)
  local factions = Data.vendorFactions

  if price == nil or factions == nil or Data.buyPrices == nil or price ~= Data.buyPrices[itemId] then
    return nil
  end

  local lowered = math.max(1, math.floor(price * (100 - DISCOUNT) / 100))
  local standings, vendors = {}, nil

  for _, npcId in ipairs(lowered < price and self:GetUsableVendors(itemId) or {}) do
    local factionId = factions[npcId]

    if factionId ~= nil then
      standings[factionId] = standings[factionId] or GetStanding(factionId) or 0

      if standings[factionId] >= HONORED then
        vendors = vendors or {}
        vendors[npcId] = true
      end
    end
  end

  return vendors, vendors and lowered
end

-- Returns the least a vendor asks of the player for an item, and what vendors
-- ask without a reputation discount
function DB:GetPlayerPrice(itemId)
  local price = self:GetBuyPrice(itemId)
  local _, lowered = self:GetDiscount(itemId)

  return lowered or price, price
end

-- Returns what vendors ask for an item as text: the least they ask of the
-- player, followed by the full price if that is more
function DB:FormatBuyPrice(itemId)
  local lowest, price = self:GetPlayerPrice(itemId)

  if price == nil then
    return nil
  elseif lowest == price then
    return ns.FormatMoney(price)
  end

  return ns.FormatMoney(lowest) .. ' |cff909090(' .. ns.FormatMoney(price) .. ')|r'
end

-- Vendors whose stock is limited whatever they sell, because they are only
-- there for a few days: those of the Darkmoon Faire, Lhara the herbalist (the
-- only seller of Dreamfoil and Golden Sansam), Professor Thaddeus Paleo,
-- Sylannia, Stamp Thunderhorn and Flik
local LIMITED_VENDORS = { [14844] = true, [14845] = true, [14846] = true, [14847] = true, [14860] = true }

-- Returns whether vendors sell an item without running out: a vendor counts
-- unless it is known to have a limited stock
function DB:IsSoldUnlimited(itemId)
  local vendors = self:GetVendors(itemId)
  local limited = self.saved.limited[itemId] or {}

  for _, npcId in ipairs(vendors or {}) do
    if not LIMITED_VENDORS[npcId] and not limited[npcId] then
      return true
    end
  end

  return false
end

-- Returns the NPCs known to drop a recipe item, and how many there are in all
function DB:GetDrops(itemId)
  local drops = Data.drops[itemId]

  if drops == nil then
    return nil
  end

  local npcs = {}
  for index = 2, #drops do
    npcs[#npcs + 1] = drops[index]
  end

  return npcs, drops[1]
end

-- Returns every creature known to drop an item that has more drops than
-- 'GetDrops' lists, sorted by name, nil if there are none
function DB:GetWorldDrops(itemId)
  local npcs = Data.worldDrops and Data.worldDrops[itemId]

  if npcs == nil then
    return nil
  end

  local named = {}
  for index = 1, #npcs do
    named[index] = { id = npcs[index], name = (self:GetNpc(npcs[index])) }
  end

  table.sort(named, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end
    return a.id < b.id
  end)

  local sorted = {}
  for index = 1, #named do
    sorted[index] = named[index].id
  end

  return sorted
end

-- Returns the chance in percent of a creature dropping an item, nil if not
-- known. Only the bosses of dungeons and raids have one.
function DB:GetDropRate(itemId, npcId)
  local rates = Data.dropRates and Data.dropRates[itemId]

  if rates == nil then
    return nil
  end

  for index = 1, #rates - 1, 2 do
    if rates[index] == npcId then
      return rates[index + 1]
    end
  end
end

-- Returns a drop rate as text
function DB:FormatDropRate(rate)
  if rate >= 10 then
    return string.format('%.0f%%', rate)
  elseif rate >= 1 then
    return string.format('%.1f%%', rate)
  end

  return string.format('%.2f%%', rate)
end

------------------------------------------
-- Quests
------------------------------------------

-- Returns the quests that reward an item, those offering it as one role's
-- choice included (DB:GetVariantQuests)
function DB:GetQuestRewards(itemId)
  return Data.questRewards and Data.questRewards[itemId] or self:GetVariantQuests(itemId)
end

-- Returns a quest's name, level, required level, faction ('A', 'H' or ''),
-- zone, and the NPC who gives it (nil if none)
function DB:GetQuest(questId)
  local quest = Data.quests[questId]

  if quest == nil then
    return nil
  end

  local name = (Data.questNames and Data.questNames[questId]) or quest[1]
  local zone = quest[5] > 0 and GetZoneName(quest[5]) or nil

  return name, quest[2], quest[3], quest[4], zone, quest[6] > 0 and quest[6] or nil
end

-- Returns the quests that ask for an item
function DB:GetQuestObjectives(itemId)
  return Data.questObjectives and Data.questObjectives[itemId] or nil
end

-- Returns whether the player is on a quest
function DB:IsOnQuest(questId)
  if C_QuestLog and C_QuestLog.IsOnQuest then
    local success, isOn = pcall(C_QuestLog.IsOnQuest, questId)
    return success and isOn == true
  end

  if _G.GetQuestLogIndexByID then
    local index = GetQuestLogIndexByID(questId)
    return index ~= nil and index > 0
  end

  return false
end

-- Returns whether the player has completed a quest
function DB:IsQuestCompleted(questId)
  local IsCompleted = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or _G.IsQuestFlaggedCompleted

  if IsCompleted == nil then
    return false
  end

  local success, isCompleted = pcall(IsCompleted, questId)
  return success and isCompleted == true
end

-- Returns the quests that the player's faction can do, or all of them if
-- none can, sorted by level
local function GetUsable(self, quests)
  if quests == nil then
    return nil
  end

  local faction = UnitFactionGroup('player') == 'Horde' and 'H' or 'A'
  local usable = {}

  for _, questId in ipairs(quests) do
    local _, _, _, questFaction = self:GetQuest(questId)

    if questFaction == '' or questFaction == faction then
      usable[#usable + 1] = questId
    end
  end

  if #usable == 0 then
    usable = { unpack(quests) }
  end

  table.sort(usable, function(a, b)
    local levelA, levelB = Data.quests[a][2], Data.quests[b][2]

    if levelA ~= levelB then
      return levelA < levelB
    end

    return a < b
  end)

  return usable
end

-- Returns the quests rewarding an item that the player's faction can do, or
-- all of them if none can, sorted by level
function DB:GetUsableQuestRewards(itemId)
  return GetUsable(self, self:GetQuestRewards(itemId))
end

-- Returns the quests asking for an item that the player's faction can do,
-- or all of them if none can, those in the quest log first, then by level
function DB:GetUsableQuestObjectives(itemId)
  local quests = GetUsable(self, self:GetQuestObjectives(itemId))

  if quests == nil then
    return nil
  end

  local active, others = {}, {}

  for _, questId in ipairs(quests) do
    table.insert(self:IsOnQuest(questId) and active or others, questId)
  end

  for _, questId in ipairs(others) do
    active[#active + 1] = questId
  end

  return active
end

-- Returns a quest's name colored by its difficulty for the player
function DB:GetColoredQuestName(questId)
  local name, level = self:GetQuest(questId)
  local color = '|cffffd100'

  if level > 0 and _G.GetQuestDifficultyColor then
    local ok, difficulty = pcall(_G.GetQuestDifficultyColor, level)

    if ok and type(difficulty) == 'table' and difficulty.r ~= nil then
      color = string.format('|cff%02x%02x%02x', difficulty.r * 255, difficulty.g * 255, difficulty.b * 255)
    end
  end

  if level > 0 then
    return color .. '[' .. level .. '] ' .. name .. '|r'
  end

  return color .. name .. '|r'
end

------------------------------------------
-- Categories
------------------------------------------

-- Sorts scanned items into their class and subclass, which the client knows
-- of without asking the server. Only items added since the last call are
-- processed.
function DB:GetCategories()
  local itemIds = Scanner:GetItems()
  local classes = self.classes

  for index = self.classifiedCount + 1, #itemIds do
    local itemId = itemIds[index]
    local _, typeName, subTypeName, _, _, classId, subClassId = GetItemInfoInstant(itemId)

    if classId ~= nil then
      subClassId = subClassId or 0
      self.itemClass[itemId] = classId * 1000 + subClassId

      local class = classes[classId]
      if class == nil then
        class = { id = classId, name = typeName or ('#' .. classId), count = 0, subs = {} }
        classes[classId] = class
      end

      local sub = class.subs[subClassId]
      if sub == nil then
        sub = { id = subClassId, name = subTypeName or ('#' .. subClassId), count = 0 }
        class.subs[subClassId] = sub
      end

      class.count = class.count + 1
      sub.count = sub.count + 1
    end
  end

  self.classifiedCount = #itemIds
  return classes
end

-- The classes whose types can be chosen in the filter: weapons and armor
DB.TYPE_CLASSES = { 2, 4 }

-- Returns the types of weapons and of armor the items come in, as
-- { { name, types = { { key, name }, ... } }, ... } by their names: a type's
-- key is the class and subclass in one number, as refine.types holds it
function DB:GetTypeChoices()
  local classes = self:GetCategories()
  local choices = {}

  for _, classId in ipairs(DB.TYPE_CLASSES) do
    local class = classes[classId]

    if class ~= nil then
      local types = {}

      for _, sub in pairs(class.subs) do
        types[#types + 1] = { key = classId * 1000 + sub.id, name = sub.name }
      end

      table.sort(types, function(a, b)
        return a.name < b.name
      end)

      choices[#choices + 1] = { name = class.name, types = types }
    end
  end

  return choices
end

------------------------------------------
-- Tier sets
------------------------------------------

-- The order of the pieces within a set, by where they are worn
local SLOT_ORDER = {
  INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CLOAK = 4, INVTYPE_CHEST = 5,
  INVTYPE_ROBE = 5, INVTYPE_WRIST = 6, INVTYPE_HAND = 7, INVTYPE_WAIST = 8, INVTYPE_LEGS = 9,
  INVTYPE_FEET = 10, INVTYPE_FINGER = 11, INVTYPE_TRINKET = 12,
}

-- Returns the names of the tiers, e.g. 'T0.5', in order
function DB:GetTiers()
  local names = {}

  for index, tier in ipairs(Data.tiers) do
    names[index] = tier[1]
  end

  return names
end

-- Returns the sets of a tier as { setId, class, faction }, those of a class
-- (e.g. 'MAGE') or, without one, of every class. A faction ('A' or 'H')
-- leaves out the PvP sets of the other; the faction of a set worn by both is
-- ''.
function DB:GetTierSets(tier, class, faction)
  local sets = {}
  local list = Data.tiers[tier] and Data.tiers[tier][2] or {}

  for index = 1, #list, 3 do
    local setClass, setFaction = list[index + 1], list[index + 2]

    if (class == nil or setClass == class) and
      (faction == nil or setFaction == '' or setFaction == faction) then
      sets[#sets + 1] = { setId = list[index], class = setClass, faction = setFaction }
    end
  end

  return sets
end

-- Returns whether a tier holds PvP sets, which differ by faction
function DB:IsPvpTier(tier)
  local list = Data.tiers[tier] and Data.tiers[tier][2] or {}

  for index = 3, #list, 3 do
    if list[index] ~= '' then
      return true
    end
  end

  return false
end

-- Returns the latest tier that is not PvP
function DB:GetLatestTier()
  for tier = #Data.tiers, 1, -1 do
    if not self:IsPvpTier(tier) then
      return tier
    end
  end

  return 1
end

-- Returns the pieces of a set, by where they are worn
function DB:GetSetItems(setId)
  local set = Data.sets[setId]

  if set == nil then
    return {}
  end

  local items = {}
  for index, itemId in ipairs(set[2]) do
    items[index] = itemId
  end

  local slots = {}
  for _, itemId in ipairs(items) do
    slots[itemId] = SLOT_ORDER[select(4, GetItemInfoInstant(itemId)) or ''] or 99
  end

  table.sort(items, function(a, b)
    if slots[a] ~= slots[b] then
      return slots[a] < slots[b]
    end

    return a < b
  end)

  return items
end

-- Returns a set's name in the client's language, if it tells it
function DB:GetSetName(setId)
  local GetItemSetInfo = (_G.C_Item and C_Item.GetItemSetInfo) or _G.GetItemSetInfo

  if GetItemSetInfo ~= nil then
    local ok, name = pcall(GetItemSetInfo, setId)

    if ok and type(name) == 'string' and name ~= '' then
      return name
    end
  end

  return Data.sets[setId] and Data.sets[setId][1] or ('Set #' .. setId)
end

------------------------------------------
-- Raids
------------------------------------------

-- Returns the names of the raids, in order
function DB:GetRaids()
  local names = {}

  for index, raid in ipairs(Data.raids or {}) do
    names[index] = raid[1]
  end

  return names
end

-- Returns the bosses of a raid as { name, items }, in order. Loot that two
-- bosses share is listed under both.
function DB:GetRaidBosses(raid)
  local bosses = {}

  for _, boss in ipairs(Data.raids and Data.raids[raid] and Data.raids[raid][2] or {}) do
    bosses[#bosses + 1] = { name = boss[1], items = boss[2] }
  end

  return bosses
end

-- Returns the names of the dungeons, in order
function DB:GetDungeons()
  local names = {}

  for index, dungeon in ipairs(Data.dungeons or {}) do
    names[index] = dungeon[1]
  end

  return names
end

-- Returns the bosses of a dungeon as { name, items }, in order
function DB:GetDungeonBosses(dungeon)
  local bosses = {}

  for _, boss in ipairs(Data.dungeons and Data.dungeons[dungeon] and Data.dungeons[dungeon][2] or {}) do
    bosses[#bosses + 1] = { name = boss[1], items = boss[2] }
  end

  return bosses
end

-- Returns the camp objects as { name, items }, a group for each profession
-- that makes some, the lowest skill first
function DB:GetCamping()
  local groups = {}

  for _, group in ipairs(Data.camping or {}) do
    groups[#groups + 1] = { name = group[1], items = group[2] }
  end

  return groups
end

-- Returns the groups a category lists its loot under, each as { name, items }:
-- the bosses of a raid or a dungeon, the professions' camp objects, or the
-- sections of a faction's PvP gear
function DB:GetGroups(filter)
  if filter.camp then
    return self:GetCamping()
  elseif filter.raid ~= nil then
    return self:GetRaidBosses(filter.raid)
  elseif filter.dungeon ~= nil then
    return self:GetDungeonBosses(filter.dungeon)
  end

  return self:GetPvpSections(filter.pvp, filter.battleground, filter.wearer)
end

-- Returns the factions that have PvP gear, in order
function DB:GetPvpFactions()
  local names = {}

  for index, faction in ipairs(Data.pvp or {}) do
    names[index] = faction[1]
  end

  return names
end

local STANDINGS = { [5] = 'Friendly', [6] = 'Honored', [7] = 'Revered', [8] = 'Exalted' }

-- Returns "faction: standing" as the game names them, the data's English
-- where it does not
local function GetStandingTitle(name, factionId, standing)
  local info = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(factionId)
  local own = info and info.name or _G.GetFactionInfoByID and _G.GetFactionInfoByID(factionId)

  return (own or name) .. ': ' .. (_G['FACTION_STANDING_LABEL' .. standing] or STANDINGS[standing])
end

-- The battleground of each faction selling for reputation: its area and
-- English name. The game has no area for the Darkspear Islands' two.
local BATTLEGROUNDS = {
  [729] = { 2597, 'Alterac Valley' }, [730] = { 2597, 'Alterac Valley' },
  [889] = { 3277, 'Warsong Gulch' }, [890] = { 3277, 'Warsong Gulch' },
  [509] = { 3358, 'Arathi Basin' }, [510] = { 3358, 'Arathi Basin' },
  [2798] = { nil, 'Darkspear Islands' }, [2799] = { nil, 'Darkspear Islands' },
}

-- Returns the battlegrounds of a group of reputation rewards as
-- { factionId, name }, in order, and none for other PvP gear
function DB:GetPvpBattlegrounds(group)
  local found, listed = {}, {}

  for _, section in ipairs(Data.pvp and Data.pvp[group] and Data.pvp[group][2] or {}) do
    local factionId = section[3]
    local battleground = BATTLEGROUNDS[factionId]

    if battleground ~= nil and not listed[factionId] then
      listed[factionId] = true
      local area, name = battleground[1], battleground[2]
      local own = area and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
      found[#found + 1] = { factionId = factionId, name = own or name }
    end
  end

  return found
end

-- The classes by their bit in the client's masks, and what each can use: the
-- armor subclasses (cloth, leather, mail, plate, shields and relics) and the
-- weapon subclasses
local WEARERS = {
  WARRIOR = { bit = 1, armor = { 1, 2, 3, 4, 6 }, weapons = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 } },
  PALADIN = { bit = 2, armor = { 1, 2, 3, 4, 6, 7 }, weapons = { 0, 1, 4, 5, 6, 7, 8 } },
  HUNTER = { bit = 4, armor = { 1, 2, 3 }, weapons = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 } },
  ROGUE = { bit = 8, armor = { 1, 2 }, weapons = { 2, 3, 4, 7, 13, 15, 16, 18 } },
  PRIEST = { bit = 16, armor = { 1 }, weapons = { 4, 10, 15, 19 } },
  SHAMAN = { bit = 64, armor = { 1, 2, 3, 6, 9 }, weapons = { 0, 1, 4, 5, 10, 13, 15 } },
  MAGE = { bit = 128, armor = { 1 }, weapons = { 7, 10, 15, 19 } },
  WARLOCK = { bit = 256, armor = { 1 }, weapons = { 7, 10, 15, 19 } },
  -- druids can train polearms in Forever
  DRUID = { bit = 1024, armor = { 1, 2, 8 }, weapons = { 4, 5, 6, 10, 13, 15 } },
}

local wearerSets

local function GetWearerSets()
  if wearerSets == nil then
    wearerSets = {}

    for class, wearer in pairs(WEARERS) do
      local sets = { armor = {}, weapons = {} }

      for kind, set in pairs(sets) do
        for _, subClassId in ipairs(wearer[kind]) do
          set[subClassId] = true
        end
      end

      wearerSets[class] = sets
    end
  end

  return wearerSets
end

-- Returns the classes the PvP gear can be narrowed to, e.g. 'MAGE'
function DB:GetPvpWearers()
  local classes = {}

  for class in pairs(WEARERS) do
    classes[#classes + 1] = class
  end
  table.sort(classes)

  return classes
end

-- Returns if a class can wear a PvP item: it is not another class's piece, nor
-- of an armor or weapon type the class cannot use
function DB:CanWear(itemId, class)
  local wearer = WEARERS[class]
  local mask = Data.pvpWearers and Data.pvpWearers[itemId]

  if mask ~= nil then
    return math.floor(mask / wearer.bit) % 2 == 1
  end

  local _, _, _, _, _, classId, subClassId = GetItemInfoInstant(itemId)
  local sets = GetWearerSets()[class]

  if classId == 2 then
    -- fishing poles and the like are anyone's
    return sets.weapons[subClassId] == true or subClassId == 14 or subClassId == 20
  elseif classId == 4 and subClassId ~= 0 then
    return sets.armor[subClassId] == true
  end

  return true
end

-- The PvP rank the vendors ask for their epic weapons, shields and tomes.
-- Neither the client nor the data tools tell it.
local WEAPON_RANK = 14

-- Returns the honor gear of a faction's vendors by the PvP rank it takes: a
-- section per rank, lowest first, of the epic pieces the seals give (with a
-- class, its own), then the rare pieces they upgrade, the weapons at theirs.
-- The seals follow in a section of their own, by rank, and what no rank is
-- known for keeps the data's sections, after those.
local function GetRankSections(sections, faction, class)
  local ranks, byRank, rest = {}, {}, {}

  local function AddRanked(rank, itemId)
    if byRank[rank] == nil then
      byRank[rank] = {}
      ranks[#ranks + 1] = rank
    end

    table.insert(byRank[rank], itemId)
  end

  local seals = {}

  for _, section in ipairs(sections) do
    for _, itemId in ipairs(section.items) do
      if Data.seals and Data.seals[itemId] then
        seals[#seals + 1] = itemId
      end
    end
  end

  table.sort(seals, function(one, other)
    local rank, otherRank = Data.seals[one][1], Data.seals[other][1]

    if rank ~= otherRank then
      return rank < otherRank
    end

    return one < other
  end)

  -- the epic pieces the seals give
  for _, sealId in ipairs(seals) do
    -- { class, faction, rare itemId, epic itemId, ... }
    local rank, list = Data.seals[sealId][1], Data.seals[sealId][3]

    for index = 1, #list, 4 do
      if list[index + 1] == faction and (class == nil or list[index] == class) then
        AddRanked(rank, list[index + 3])
      end
    end
  end

  for _, section in ipairs(sections) do
    local items, hasSeals = {}, false

    for _, itemId in ipairs(section.items) do
      local rank = section.name == 'Premier Weapons' and WEAPON_RANK or DB:GetSealCost(itemId)

      if Data.seals and Data.seals[itemId] then
        hasSeals = true
      elseif rank ~= nil then
        AddRanked(rank, itemId)
      else
        items[#items + 1] = itemId
      end
    end

    if #items > 0 then
      -- the seals have a section of their own
      local name = hasSeals and 'Premier Armor and Cloaks' or section.name
      rest[#rest + 1] = { name = name, items = items }
    end
  end

  table.sort(ranks)
  local ranked = {}

  for _, rank in ipairs(ranks) do
    ranked[#ranked + 1] = { title = L['PvP rank %d']:format(rank), items = byRank[rank] }
  end

  if #seals > 0 then
    ranked[#ranked + 1] = { name = 'Premier Emboldened Seals', items = seals }
  end

  for _, section in ipairs(rest) do
    ranked[#ranked + 1] = section
  end

  return ranked
end

-- Returns the sections of a faction's PvP gear as { name, items }, in order,
-- named like the bosses of a raid. The vendors' honor gear is told apart by
-- PvP rank, those of reputation rewards have a title of the faction and the
-- standing it takes. With a class only what it can wear is listed.
function DB:GetPvpSections(faction, factionId, class)
  local sections = {}
  local group = Data.pvp and Data.pvp[faction]
  local isReputation = false

  for _, section in ipairs(group and group[2] or {}) do
    local items = section[2]
    isReputation = isReputation or section[3] ~= nil

    if class ~= nil then
      items = {}

      for _, itemId in ipairs(section[2]) do
        if self:CanWear(itemId, class) then
          items[#items + 1] = itemId
        end
      end
    end

    if (factionId == nil or section[3] == factionId) and #items > 0 then
      sections[#sections + 1] = {
        name = section[1],
        items = items,
        title = section[3] and GetStandingTitle(section[1], section[3], section[4]) or nil,
      }
    end
  end

  if group == nil or isReputation then
    return sections
  end

  return GetRankSections(sections, group[1] == 'Horde' and 'H' or 'A', class)
end

-- Returns where a piece of gear is worn, chest and robe alike
local function GetSlot(itemId)
  local equipLoc = select(4, GetItemInfoInstant(itemId))
  return equipLoc and SLOT_ORDER[equipLoc] or nil
end

-- The pieces of one set a quest asks for and those of another it rewards,
-- built once: [questId] = { asks = { itemId, ... }, gives = { itemId, ... } }.
-- A set offering a piece per role (Data.setBases) is told apart: its quests
-- take the pieces of its base set and hand out a box to choose from, which
-- the data doesn't open (variantSet: [itemId] = setId; variantsOf: [itemId of
-- a base piece] = { setId, ... }).
local setQuests, variantSet, variantsOf

local function GetSetQuests()
  if setQuests ~= nil then
    return setQuests
  end

  setQuests, variantSet, variantsOf = {}, {}, {}

  local function Add(list, field, itemId)
    for _, questId in ipairs(list and list[itemId] or {}) do
      local quest = setQuests[questId] or { asks = {}, gives = {} }
      setQuests[questId] = quest
      quest[field][#quest[field] + 1] = itemId
    end
  end

  for _, set in pairs(Data.sets) do
    for _, itemId in ipairs(set[2]) do
      Add(Data.questObjectives, 'asks', itemId)
      Add(Data.questRewards, 'gives', itemId)
    end
  end

  for setId, baseId in pairs(Data.setBases or {}) do
    if Data.sets[setId] and Data.sets[baseId] then
      for _, itemId in ipairs(Data.sets[setId][2]) do
        variantSet[itemId] = setId
      end

      for _, itemId in ipairs(Data.sets[baseId][2]) do
        variantsOf[itemId] = variantsOf[itemId] or {}
        table.insert(variantsOf[itemId], setId)
      end
    end
  end

  return setQuests
end

-- Returns the pieces of set 'setId' worn where 'itemId' is, but for itself,
-- in the order of their IDs; nil if none or the slot isn't known
local function InSlot(setId, itemId)
  local slot, found = GetSlot(itemId), {}

  for _, other in ipairs(slot and Data.sets[setId][2] or {}) do
    if other ~= itemId and GetSlot(other) == slot then
      found[#found + 1] = other
    end
  end

  table.sort(found)
  return #found > 0 and found or nil
end

-- Returns the quests offering a piece of a set with one per role as a
-- role's choice: those taking the base set's piece worn in the same place
-- that give no other set's piece. Nil for any other item.
function DB:GetVariantQuests(itemId)
  local quests = GetSetQuests()
  local setId = variantSet[itemId]
  if setId == nil then
    return nil
  end

  local found, seen = {}, {}
  for _, baseItem in ipairs(InSlot(Data.setBases[setId], itemId) or {}) do
    for _, questId in ipairs(Data.questObjectives and Data.questObjectives[baseItem] or {}) do
      local quest = quests[questId]
      if quest and #quest.gives == 0 and Data.quests[questId] and not seen[questId] then
        seen[questId] = true
        found[#found + 1] = questId
      end
    end
  end

  table.sort(found)
  return #found > 0 and found or nil
end

-- Returns the pieces of the same set worn in the same place as one of a set
-- with a piece per role: the other roles' choices, nil for any other item
function DB:GetOtherChoices(itemId)
  GetSetQuests()
  local setId = variantSet[itemId]
  return setId and InSlot(setId, itemId) or nil
end

-- Collects the pieces worn where 'itemId' is that the quests of 'list' have
-- in 'field', in the order of their IDs
local function SameSlot(itemId, list, field)
  local slot = GetSlot(itemId)

  if slot == nil or list == nil then
    return nil
  end

  local quests, found, seen = GetSetQuests(), {}, {}

  for _, questId in ipairs(list) do
    local quest = quests[questId]

    for _, other in ipairs(quest and quest[field] or {}) do
      if other ~= itemId and not seen[other] and GetSlot(other) == slot then
        seen[other] = true
        found[#found + 1] = other
      end
    end
  end

  table.sort(found)
  return #found > 0 and found or nil
end

-- Returns the Tier 1 sets' pieces by token, built once. The sets are those of
-- the tier named T1.
local function GetTokenTables()
  if DB.tokenPieces ~= nil then
    return DB.tokenPieces
  end

  local tokenPieces = { byToken = {}, byPiece = {} }
  DB.tokenPieces = tokenPieces

  local tier
  for index, entry in ipairs(Data.tiers) do
    if entry[1] == 'T1' then
      tier = index
    end
  end

  for tokenId, token in pairs(Data.tokens or {}) do
    local slot, byClass = token[1], {}

    for _, class in ipairs(token[2]) do
      local pieces = {}

      for _, set in ipairs(tier and DB:GetTierSets(tier, class) or {}) do
        for _, itemId in ipairs(Data.sets[set.setId][2]) do
          if GetSlot(itemId) == slot then
            pieces[#pieces + 1] = itemId
            tokenPieces.byPiece[itemId] = tokenId
          end
        end
      end

      byClass[class] = pieces
    end

    tokenPieces.byToken[tokenId] = byClass
  end

  return tokenPieces
end

-- Returns the pieces a Tier 1 token becomes: those of the player's class, or
-- of every class it is for where the player's is not one of them. Nil for an
-- item that is no token.
function DB:GetTokenPieces(itemId)
  local token = Data.tokens and Data.tokens[itemId]

  if token == nil then
    return nil
  end

  local byClass = GetTokenTables().byToken[itemId]
  local own = select(2, UnitClass('player'))
  local found = {}

  for _, class in ipairs(token[2]) do
    if byClass[own] == nil or class == own then
      for _, pieceId in ipairs(byClass[class]) do
        found[#found + 1] = pieceId
      end
    end
  end

  return #found > 0 and found or nil
end

-- Returns the token a Tier 1 piece is had for, or nil
function DB:GetTokenOfPiece(itemId)
  return GetTokenTables().byPiece[itemId]
end

-- Returns the Emboldened Seals' upgrades by the piece, built once
local function GetSealTables()
  if DB.sealPieces ~= nil then
    return DB.sealPieces
  end

  local sealPieces = { byRare = {}, byEpic = {} }
  DB.sealPieces = sealPieces

  for sealId, seal in pairs(Data.seals or {}) do
    local list = seal[3]

    for index = 1, #list, 4 do
      local rare, epic = list[index + 2], list[index + 3]
      sealPieces.byRare[rare] = { seal = sealId, piece = epic }
      sealPieces.byEpic[epic] = { seal = sealId, piece = rare }
    end
  end

  return sealPieces
end

-- Returns the seal that upgrades a rare piece, as a list, or nil
function DB:GetSealFor(itemId)
  local sealed = GetSealTables().byRare[itemId]
  return sealed and { sealed.seal }
end

-- Returns the epic pieces an Emboldened Seal gives: those of the player's
-- class and faction, or of the class and faction ('A' or 'H') asked for. Nil
-- for an item that is no seal.
function DB:GetSealPieces(itemId, class, faction)
  local seal = Data.seals and Data.seals[itemId]

  if seal == nil then
    return nil
  end

  class = class or select(2, UnitClass('player'))
  faction = faction or (UnitFactionGroup('player') == 'Horde' and 'H' or 'A')
  local list, found = seal[3], {}

  for index = 1, #list, 4 do
    if list[index] == class and list[index + 1] == faction then
      found[#found + 1] = list[index + 3]
    end
  end

  return #found > 0 and found or nil
end

-- Returns the PvP rank and Honor the seal takes that an item is, or that it
-- is upgraded with or by, or nil
function DB:GetSealCost(itemId)
  local tables = GetSealTables()
  local entry = tables.byRare[itemId] or tables.byEpic[itemId]
  local seal = Data.seals and Data.seals[entry and entry.seal or itemId]

  if seal ~= nil then
    return seal[1], seal[2]
  end
end

-- Returns the PvP rank it takes to buy an item of the PvP vendors' weapons,
-- or nil
function DB:GetWeaponRank(itemId)
  if self.pvpWeapons == nil then
    self.pvpWeapons = {}

    for _, faction in ipairs(Data.pvp or {}) do
      for _, section in ipairs(faction[2]) do
        if section[1] == 'Premier Weapons' then
          for _, weaponId in ipairs(section[2]) do
            self.pvpWeapons[weaponId] = WEAPON_RANK
          end
        end
      end
    end
  end

  return self.pvpWeapons[itemId]
end

-- Returns the set pieces a quest takes to give this one, worn in the same
-- place: the Dungeon Set 1 piece a Dungeon Set 2 piece is upgraded from
function DB:GetUpgradedFrom(itemId)
  local sealed = GetSealTables().byEpic[itemId]

  if sealed ~= nil then
    return { sealed.piece, sealed.seal }
  end

  local token = self:GetTokenOfPiece(itemId)

  if token ~= nil then
    return { token }
  end

  return SameSlot(itemId, self:GetQuestRewards(itemId), 'asks')
end

-- Returns the set pieces a quest gives for this one, worn in the same place:
-- the Dungeon Set 2 pieces a Dungeon Set 1 piece is upgraded into
function DB:GetUpgradedInto(itemId, class, faction)
  local sealed = GetSealTables().byRare[itemId]

  if sealed ~= nil then
    return { sealed.piece }
  end

  local pieces = self:GetTokenPieces(itemId) or self:GetSealPieces(itemId, class, faction)

  if pieces ~= nil then
    return pieces
  end

  local found = SameSlot(itemId, Data.questObjectives and Data.questObjectives[itemId], 'gives') or {}

  GetSetQuests()

  -- and the roles' choices, offered for the base piece worn in their place
  for _, setId in ipairs(variantsOf[itemId] or {}) do
    local slot = GetSlot(itemId)

    for _, other in ipairs(slot and Data.sets[setId][2] or {}) do
      if GetSlot(other) == slot then
        found[#found + 1] = other
      end
    end
  end

  table.sort(found)
  return #found > 0 and found or nil
end

------------------------------------------
-- Search
------------------------------------------

local sortLimit = 5000

-- Returns the number of conditions a refinement holds, see DB:Search
function DB:CountRefinement(refine)
  if refine == nil then
    return 0
  end

  local count = 0

  if refine.qualities ~= nil and next(refine.qualities) ~= nil then
    count = count + 1
  end

  if refine.minLevel ~= nil or refine.maxLevel ~= nil then
    count = count + 1
  end

  if refine.usedIn then
    count = count + 1
  end

  if refine.types ~= nil and next(refine.types) ~= nil then
    count = count + 1
  end

  return count
end

-- Returns the entries made with the items whose names contain a text, as a
-- set of references. An item named exactly so stands alone, e.g. linen cloth
-- leaves out bolts of linen cloth.
function DB:GetMadeWith(query)
  local reagents, exact = {}, {}

  for itemId in pairs(self.usedIn) do
    local name = self:GetLowerName(itemId)

    if name == query then
      exact[#exact + 1] = itemId
    elseif name:find(query, 1, true) ~= nil then
      reagents[#reagents + 1] = itemId
    end
  end

  if #exact > 0 then
    reagents = exact
  end

  local made = {}
  for _, itemId in ipairs(reagents) do
    for _, spellId in ipairs(self.usedIn[itemId]) do
      made[self:GetSpellRef(spellId)] = true
    end
  end

  return made
end

-- Returns whether an entry meets a refinement. Recipes that make no item have
-- neither a quality nor a level, so they never do.
function DB:MeetsRefinement(ref, refine)
  local qualities = refine.qualities

  if qualities ~= nil and next(qualities) ~= nil then
    if ref < 0 then
      return false
    end

    local quality = Scanner:GetQuality(ref)
    if quality == nil then
      quality = select(3, GetItemInfo(ref))
    end

    if quality == nil or not qualities[quality] then
      return false
    end
  end

  local types = refine.types
  if types ~= nil and next(types) ~= nil then
    if ref < 0 then
      return false
    end

    local _, _, _, _, _, classId, subClassId = GetItemInfoInstant(ref)
    if classId == nil or not types[classId * 1000 + (subClassId or 0)] then
      return false
    end
  end

  if refine.minLevel ~= nil or refine.maxLevel ~= nil then
    if ref < 0 then
      return false
    end

    -- A scanned item awaiting its level is not asked for here, a search over
    -- thousands of them would flood the server
    local level = Scanner:GetLevel(ref)
    if level == nil and Scanner:GetName(ref) == nil then
      level = select(5, GetItemInfo(ref))
    end

    if level == nil or level < (refine.minLevel or 0) or level > (refine.maxLevel or math.huge) then
      return false
    end
  end

  return true
end

-- Returns the entries whose name contains a text, as a list of references.
--
-- The filter narrows the search to an item class ('class' and optionally
-- 'sub'), to the recipes of a profession ('prof'), to the wishlist
-- ('wishlist'), to what the player's characters have ('owned', the second
-- return value then holding how many), to what a creature drops ('npc'), to the loot of a raid ('raid',
-- an index of DB:GetRaids), to the camp objects ('camp'), to the loot of a dungeon ('dungeon', an index of
-- DB:GetDungeons), to the honor gear of a faction ('pvp', an index of
-- DB:GetPvpFactions) or to the sets of a tier
-- ('tier', an index of DB:GetTiers, and optionally 'class', e.g. 'MAGE',
-- and 'faction', 'A' or 'H').
-- For a profession, the second return value holds the skill required for
-- each entry. The wishlist, a creature's drops and the sets keep their own
-- order, the sets piece by piece.
--
-- The refinement applies to any of those: the item qualities to keep
-- ('qualities', a set) and the range of the level required to use an item
-- ('minLevel', 'maxLevel') and the types of weapons and armor ('types', a set
-- of keys of DB:GetTypeChoices). With a refinement, every item may be listed
-- without a text. With 'usedIn', the text names a reagent and what is made
-- with it is listed instead, see DB:GetMadeWith.
--
-- With 'inText', an item whose name lacks the text is found by its tooltip
-- as well, see DB:MatchesText. The last return value is the set of entries
-- found that way.
function DB:Search(text, filter, refine, inText)
  local query = ns.Lower(ns.Trim(text or ''))
  local hasQuery = query ~= ''
  local results = {}
  local byText = {}
  local matchers = hasQuery and inText and self:GetTextMatchers(query) or nil

  if self:CountRefinement(refine) == 0 then
    refine = nil
  end

  local madeWith = nil
  if refine ~= nil and refine.usedIn then
    madeWith = hasQuery and self:GetMadeWith(query) or {}
  end

  local function Matches(ref)
    if refine ~= nil and not self:MeetsRefinement(ref, refine) then
      return false
    end

    if madeWith ~= nil then
      return madeWith[ref] ~= nil
    end

    if not hasQuery or self:GetLowerName(ref):find(query, 1, true) ~= nil then
      return true
    end

    local itemText = matchers ~= nil and ref > 0 and Scanner:GetText(ref)
    if itemText and self:MatchesText(itemText, matchers) then
      byText[ref] = true
      return true
    end

    return false
  end

  if filter ~= nil and (filter.raid ~= nil or filter.dungeon ~= nil or filter.pvp ~= nil or filter.camp) then
    local seen = {}

    for _, boss in ipairs(self:GetGroups(filter)) do
      for _, itemId in ipairs(boss.items) do
        if not seen[itemId] and Matches(itemId) then
          seen[itemId] = true
          results[#results + 1] = itemId
        end
      end
    end

    return results, nil, byText
  end

  if filter ~= nil and filter.tier ~= nil then
    for _, set in ipairs(self:GetTierSets(filter.tier, filter.class, filter.faction)) do
      for _, itemId in ipairs(self:GetSetItems(set.setId)) do
        if Matches(itemId) then
          results[#results + 1] = itemId
        end
      end
    end

    return results, nil, byText
  end

  if filter ~= nil and (filter.wishlist or filter.npc ~= nil) then
    local refs = filter.wishlist and ns.Wishlist:GetItems() or ns.Creature:GetRanked(filter.npc)

    for _, ref in ipairs(refs) do
      if Matches(ref) then
        results[#results + 1] = ref
      end
    end

    return results, nil, byText
  end

  if filter ~= nil and filter.owned then
    local items, totals = ns.Inventory:GetItems()

    for _, ref in ipairs(items) do
      if Matches(ref) then
        results[#results + 1] = ref
      end
    end

    table.sort(results, function(a, b)
      return self:GetLowerName(a) < self:GetLowerName(b)
    end)

    return results, totals, byText
  end

  if filter ~= nil and filter.gather ~= nil then
    local items, skills = self:GetGathered(filter.gather)

    for _, ref in ipairs(items) do
      if Matches(ref) then
        results[#results + 1] = ref
      end
    end

    return results, skills, byText
  end

  if filter ~= nil and filter.prof ~= nil then
    local skills = {}

    for _, spellId in ipairs(self.profSpells[filter.prof] or {}) do
      local ref = self:GetSpellRef(spellId)

      if skills[ref] == nil and Matches(ref) then
        results[#results + 1] = ref
        skills[ref] = Data.spells[spellId][SKILL]
      end
    end

    return results, skills, byText
  end

  local itemIds, names = Scanner:GetItems()

  if filter ~= nil and filter.class ~= nil then
    self:GetCategories()

    local itemClass = self.itemClass
    local low = filter.class * 1000 + (filter.sub or 0)
    local high = filter.sub ~= nil and low or low + 999

    for index = 1, #itemIds do
      local itemId = itemIds[index]
      local class = itemClass[itemId]

      if class ~= nil and class >= low and class <= high and Matches(itemId) then
        results[#results + 1] = itemId
      end
    end
  elseif madeWith ~= nil then
    for ref in pairs(madeWith) do
      if Matches(ref) then
        results[#results + 1] = ref
      end
    end
  elseif hasQuery or refine ~= nil then
    for index = 1, #itemIds do
      local itemId = itemIds[index]

      if Matches(itemId) then
        results[#results + 1] = itemId
      end
    end

    -- Recipes that make no item, e.g. enchants
    for spellId, spell in pairs(Data.spells) do
      if refine == nil and spell[ITEM] == 0 and self:GetLowerName(-spellId):find(query, 1, true) ~= nil then
        results[#results + 1] = -spellId
      end
    end
  end

  if #results <= sortLimit then
    -- The names are looked up once, not at each comparison
    local names = {}
    for index = 1, #results do
      names[results[index]] = self:GetLowerName(results[index])
    end

    table.sort(results, function(a, b)
      local nameA, nameB = names[a], names[b]

      if nameA ~= nameB then
        return nameA < nameB
      end

      return a < b
    end)
  end

  return results, nil, byText
end

------------------------------------------
-- Item text
------------------------------------------

-- Returns what DB:MatchesText looks for: each word of a text. A number at the
-- start or end of a word stands for that number only, e.g. '1%' matches '1%'
-- but not '11%', and '18' not '180'.
function DB:GetTextMatchers(text)
  local matchers = {}

  for word in text:gmatch('%S+') do
    matchers[#matchers + 1] = {
      word = word,
      digitFirst = word:find('^%d') ~= nil,
      digitLast = word:find('%d$') ~= nil,
    }
  end

  return matchers
end

local BYTE_0, BYTE_9 = string.byte('0'), string.byte('9')

local function IsDigitAt(text, index)
  local byte = text:byte(index)
  return byte ~= nil and byte >= BYTE_0 and byte <= BYTE_9
end

-- Returns where a word first appears in a text from a position on, or nil
local function FindWord(text, matcher, init)
  local word = matcher.word

  while true do
    local first, last = text:find(word, init, true)

    if first == nil then
      return nil
    end

    if not (matcher.digitFirst and IsDigitAt(text, first - 1)) and
      not (matcher.digitLast and IsDigitAt(text, last + 1)) then
      return first
    end

    init = first + 1
  end
end

-- Returns whether a line of an item's text holds every word, in any order
function DB:MatchesText(itemText, matchers)
  -- Most texts lack a word anywhere, they're left out before looking at lines
  for index = 1, #matchers do
    if FindWord(itemText, matchers[index], 1) == nil then
      return false
    end
  end

  -- A single word, or a text of one line, needs no more
  if #matchers == 1 or not itemText:find('\n', 1, true) then
    return true
  end

  -- Each line in turn, without cutting it out: a word is on the line if it
  -- first appears after the line's start before its end
  local length = #itemText
  local lineStart = 1

  while lineStart <= length do
    local lineEnd = itemText:find('\n', lineStart, true) or length + 1
    local isMatch = true

    for index = 1, #matchers do
      local found = FindWord(itemText, matchers[index], lineStart)

      if found == nil or found >= lineEnd then
        isMatch = false
        break
      end
    end

    if isMatch then
      return true
    end

    lineStart = lineEnd + 1
  end

  return false
end

------------------------------------------
-- Orders
------------------------------------------

-- What results can be ordered by, beside a category's own order. Each value
-- is a number, nil when unknown or meaningless (e.g. the slots of a sword).
local orderValues = {
  name = function(self, ref)
    return self:GetLowerName(ref)
  end,
  quality = function(_, ref)
    if ref < 0 then
      return nil
    end

    return Scanner:GetQuality(ref) or select(3, GetItemInfo(ref))
  end,
  level = function(_, ref)
    return ref > 0 and Scanner:GetLevel(ref) or nil
  end,
  itemLevel = function(_, ref)
    return ref > 0 and Scanner:GetItemLevel(ref) or nil
  end,
  price = function(_, ref)
    return ref > 0 and Scanner:GetSellPrice(ref) or nil
  end,
  slots = function(_, ref)
    return ref > 0 and Scanner:GetSlots(ref) or nil
  end,
}

-- Returns whether results can be ordered by a key
function DB:IsOrder(order)
  return orderValues[order] ~= nil
end

-- Sorts a list of references in place by a key, ascending or descending.
-- Entries without a value come last either way, ties are ordered by name.
function DB:SortRefs(refs, order, descending)
  local Value = orderValues[order]
  local values, names = {}, {}

  for index = 1, #refs do
    local ref = refs[index]
    values[ref] = Value(self, ref)
    names[ref] = self:GetLowerName(ref)
  end

  table.sort(refs, function(a, b)
    local valueA, valueB = values[a], values[b]

    if (valueA == nil) ~= (valueB == nil) then
      return valueA ~= nil
    end

    if valueA ~= valueB then
      if descending then
        return valueA > valueB
      end

      return valueA < valueB
    end

    if names[a] ~= names[b] then
      return names[a] < names[b]
    end

    return a < b
  end)

  return refs
end

-- Returns the item whose name is exactly a text, if there's only one
function DB:FindExact(text)
  local query = ns.Lower(ns.Trim(text or ''))
  local itemIds = Scanner:GetItems()
  local found

  for index = 1, #itemIds do
    if self:GetLowerName(itemIds[index]) == query then
      if found ~= nil then
        return nil
      end

      found = itemIds[index]
    end
  end

  return found
end
