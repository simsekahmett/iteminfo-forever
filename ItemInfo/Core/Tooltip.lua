local _, ns = ...

-- Adds information to item tooltips anywhere in the game: how the item is
-- made and what that costs, where its recipe comes from, what it is used to
-- make, which quests reward it, who sells it and what drops it.
--
-- Creature tooltips gain the few items worth knowing that the creature drops.
--
-- Which of this shows, in which order and how much of it is up to the
-- player, see TooltipConfig.

local L = ns.L
local DB = ns.DB

local Tooltip = {}
ns.Tooltip = Tooltip

local GOLD = '|cffffd100'
local GRAY = '|cff909090'
local GREEN = '|cff40c040'
local RED = '|cffff4040'

-- What each section shows, how much of it and in which order is configured in
-- TooltipConfig. Only a few small lists inside sections have limits of their
-- own.
local Config = ns.TooltipConfig

-- The vendors of a recipe listed under the item it makes
local vendorLimit = 2
-- The number of guild members listed, and how many on a line
local guildLimit = 4
local guildLimitExpanded = 20
local guildPerLine = 4
-- The number of completed quests named when a quest item is no longer needed
local finishedLimit = 2

-- What creature tooltips show: the notable drops, only those on the
-- wishlist, or nothing
Tooltip.CREATURE_MODES = { 'all', 'wishlist', 'off' }

-- Whether the tooltip being built separates its sections with blank lines,
-- and whether nothing has been added to it yet
local layout = { spacing = true, first = true }

-- Adds the blank line before a section. Without spacing, only the first
-- section keeps it, to set ItemInfo's lines apart from the game's.
local function AddSpace(tooltip)
  if layout.spacing or layout.first then
    tooltip:AddLine(' ')
  end

  layout.first = false
end

-- Returns how many lines of a list to show, and 'folded' when Shift would
-- show more, 'unfolded' while it does, or 'fixed'
local function GetLimit(key)
  local limit, expanded = Config:GetLimit(key), Config:GetExpanded(key)

  if expanded <= limit then
    return limit, 'fixed'
  elseif IsShiftKeyDown() then
    return expanded, 'unfolded'
  end

  return limit, 'folded'
end

-- Adds how many of a list are left out, returns whether Shift would show
-- them. A list cut down to its title already tells how many there are.
local function AddRest(tooltip, rest, limit, state)
  if rest <= 0 then
    return false
  end

  if state == 'folded' then
    if limit > 0 then
      tooltip:AddLine('  ' .. GRAY .. L['Hold Shift for %d more']:format(rest) .. '|r')
    end

    return true
  end

  if limit > 0 then
    tooltip:AddLine('  ' .. GRAY .. '+' .. rest .. '|r')
  end

  return false
end

local function FormatSkill(profession, skill)
  return string.format('%s (%d)', DB:GetProfessionName(profession), skill)
end

-- Returns a character's name in the color of its class
local function ClassColored(name, class)
  local color = _G.RAID_CLASS_COLORS and class and RAID_CLASS_COLORS[class]

  if color ~= nil and color.colorStr ~= nil then
    return '|c' .. color.colorStr .. name .. '|r'
  end

  return name
end

-- Adds a list of members of the guild, those online in the color of their
-- class, the others in gray. Returns whether some were hidden.
local function AddGuildMembers(tooltip, crafters, title)
  if #crafters == 0 then
    return false
  end

  local limit = IsShiftKeyDown() and guildLimitExpanded or guildLimit
  local names = {}

  for index = 1, math.min(#crafters, limit) do
    local crafter = crafters[index]
    names[#names + 1] = crafter.online and ClassColored(crafter.name, crafter.class)
      or GRAY .. crafter.name .. '|r'
  end

  local rest = #crafters - #names
  if rest > 0 then
    names[#names + 1] = GRAY .. '+' .. rest .. '|r'
  end

  for first = 1, #names, guildPerLine do
    local line = table.concat(names, ', ', first, math.min(#names, first + guildPerLine - 1))

    if first == 1 then
      line = title .. ': ' .. line
    end

    tooltip:AddLine('  ' .. line, 1, 1, 1)
  end

  return rest > 0 and limit == guildLimit
end

local function AddGuildCrafters(tooltip, spellId, title)
  return AddGuildMembers(tooltip, ns.Guild:GetCrafters(spellId), title)
end

-- Returns the player's zone and position in percent, if known
local function GetPlayerPosition()
  local zone = GetRealZoneText()
  local map = C_Map.GetBestMapForUnit('player')
  local position = map and C_Map.GetPlayerMapPosition(map, 'player')

  if position == nil then
    return zone
  end

  local x, y = position:GetXY()
  if x == nil or ns.IsSecret(x) then
    return zone
  end

  return zone, x * 100, y * 100
end

-- Sorts vendors so that those in the player's zone come first, the nearest
-- of them first
local function SortByDistance(vendors)
  local zone, playerX, playerY = GetPlayerPosition()
  local distances = {}

  for _, npcId in ipairs(vendors) do
    local _, npcZone, x, y = DB:GetNpc(npcId)
    local distance = math.huge

    if zone ~= nil and npcZone == zone then
      distance = 1e6

      if playerX ~= nil and x >= 0 and y >= 0 then
        distance = (x - playerX) ^ 2 + (y - playerY) ^ 2
      end
    end

    distances[npcId] = distance
  end

  table.sort(vendors, function(a, b)
    if distances[a] ~= distances[b] then
      return distances[a] < distances[b]
    end

    return a < b
  end)

  return distances
end

local function FormatNpc(npcId)
  local name, zone = DB:GetNpc(npcId)

  if zone ~= nil and zone ~= '' then
    return name .. GRAY .. ' - ' .. zone .. '|r'
  end

  return name
end

-- Returns a creature's level to follow its name, empty if unknown
local function NpcLevel(npcId)
  local level = DB:GetNpcLevel(npcId)

  return level and GRAY .. ' (' .. level .. ')|r' or ''
end

-- Adds the levels of the creatures of a world drop, on a line of its own so
-- that the tooltip does not get wider
local function AddWorldDropLevel(tooltip, itemId, indent)
  local level = DB:GetWorldDropLevel(itemId)

  if level ~= nil then
    tooltip:AddLine(indent .. GRAY .. (_G.LEVEL or 'Level') .. ' ' .. level .. '|r')
  end
end

-- Adds where the recipe of a spell comes from
local function AddRecipeSource(tooltip, spellId)
  local recipes = DB:GetRecipeItems(spellId)

  if recipes == nil then
    tooltip:AddLine('  ' .. L['Recipe'] .. ': ' .. GRAY .. L['Taught by trainers'] .. '|r', 1, 1, 1)
    return
  end

  local recipe = recipes[1]
  tooltip:AddLine('  ' .. L['Recipe'] .. ': ' .. DB:GetColoredName(recipe), 1, 1, 1)

  local vendors = DB:GetUsableVendors(recipe)
  if vendors ~= nil then
    for index = 1, math.min(#vendors, vendorLimit) do
      tooltip:AddLine('    ' .. L['Sold by'] .. ': ' .. FormatNpc(vendors[index]), 1, 1, 1)
    end

    if #vendors > vendorLimit then
      tooltip:AddLine('    ' .. GRAY .. '+' .. (#vendors - vendorLimit) .. '|r', 1, 1, 1)
    end
    return
  end

  local drops, total = DB:GetDrops(recipe)
  if drops ~= nil then
    if total > #drops then
      tooltip:AddLine('    ' .. GRAY ..
                        L['World drop, from %d different creatures']:format(total) .. '|r', 1, 1, 1)
      AddWorldDropLevel(tooltip, recipe, '      ')
    else
      local name, zone = DB:GetNpc(drops[1])
      local text = name .. NpcLevel(drops[1])

      if zone ~= nil and zone ~= '' then
        text = text .. GRAY .. ' - ' .. zone .. '|r'
      end

      tooltip:AddLine('    ' .. L['Dropped by'] .. ': ' .. text, 1, 1, 1)
    end
  end
end

-- The colors of where a character stands with a recipe
local STATUS_COLORS = {
  known = GRAY,
  learnable = '|cff40c040',
  later = '|cffff8040',
  none = GRAY,
}

-- Adds whether the player and, 'withAlts', their other characters on the
-- realm know a recipe or can learn it. 'Not one of your professions' is left
-- out unless 'withNone'.
local function AddStatus(tooltip, spellId, indent, withNone, withAlts)
  local Professions = ns.Professions
  local status, skill, required = Professions:GetStatus(spellId)
  if status == nil then
    return
  end

  local profession = DB:GetProfessionName((DB:GetSpell(spellId)))
  local text

  if status == 'known' then
    text = L['You already know this recipe']
  elseif status == 'learnable' then
    text = L['You can learn this recipe']
  elseif status == 'later' then
    text = L['You can learn this recipe at %s %d (you have %d)']:format(profession, required, skill)
  elseif withNone then
    text = L['Not one of your professions (%s %d)']:format(profession, required)
  end

  if text ~= nil then
    tooltip:AddLine(indent .. STATUS_COLORS[status] .. text .. '|r')
  end

  if not withAlts then
    return
  end

  for _, alt in ipairs(Professions:GetAlts(spellId)) do
    local line

    if alt.status == 'known' then
      line = L['%s knows it']:format(ClassColored(alt.name, alt.class))
    elseif alt.status == 'learnable' then
      line = L['%s can learn it']:format(ClassColored(alt.name, alt.class))
    else
      line = L['%s can learn it at %d (has %d)']:format(ClassColored(alt.name, alt.class), required, alt.skill)
    end

    tooltip:AddLine(indent .. '  ' .. STATUS_COLORS[alt.status] .. line .. '|r')
  end
end

-- Returns whether some guild members were hidden
local function AddCreatedBy(tooltip, itemId)
  local createdBy = DB:GetCreatedBy(itemId)
  local isFolded = false

  if createdBy == nil then
    return false
  end

  for _, spellId in ipairs(createdBy) do
    local profession, skill, _, _, reagents, made = DB:GetSpell(spellId)
    local title = GOLD .. FormatSkill(profession, skill) .. '|r'

    if made > 1 then
      title = title .. GRAY .. ' x' .. made .. '|r'
    end

    AddSpace(tooltip)
    tooltip:AddLine(title)

    if Config:HasDetail('created', 'reagents') then
      for index = 1, #reagents, 2 do
        tooltip:AddLine('  ' .. reagents[index + 1] .. 'x ' .. DB:GetColoredName(reagents[index]), 1, 1, 1)
      end
    end

    if Config:HasDetail('created', 'source') then
      AddRecipeSource(tooltip, spellId)
    end

    if Config:HasDetail('created', 'status') then
      AddStatus(tooltip, spellId, '  ', false, true)
    end

    if Config:HasDetail('created', 'guild') then
      isFolded = AddGuildCrafters(tooltip, spellId, L['Made in your guild by']) or isFolded
    end
  end

  return isFolded
end

-- Returns an amount of money as text, gray when its price is stale, and
-- with its sign when 'signed'
local function FormatPrice(copper, isStale, signed)
  local text = ns.FormatMoney(math.abs(copper))

  if signed then
    text = (copper < 0 and RED .. '-' or GREEN .. '+') .. '|r' .. text
  end

  return isStale and GRAY .. text .. '|r' or text
end

-- Adds one reagent with what its count costs, and what the player has of it
local function AddReagent(tooltip, reagent, hasOwned)
  local text = '  ' .. reagent.count .. 'x ' .. DB:GetColoredName(reagent.itemId)
  local price = RED .. L['no price'] .. '|r'

  if hasOwned and reagent.owned > 0 then
    text = text .. GRAY .. ' (' .. L['have %d']:format(reagent.owned) .. ')|r'
  end

  if reagent.price ~= nil then
    price = FormatPrice(reagent.price * reagent.count, reagent.isStale)

    if reagent.source == 'vendor' then
      price = GRAY .. L['vendor'] .. '|r ' .. price
    end
  end

  tooltip:AddDoubleLine(text, price, 1, 1, 1, 1, 1, 1)
end

-- Adds the cheapest bundle that fills a Waylaid Crate, Shift lists the others.
-- Returns whether some were hidden.
local function AddCrateCost(tooltip, itemId)
  local hasOwned = Config:HasDetail('crate', 'owned')
  local fills = ns.Prices:GetCrateFills(itemId, Config:HasDetail('crate', 'bank'))

  if fills == nil then
    return false
  end

  AddSpace(tooltip)
  tooltip:AddDoubleLine(GOLD .. L['Cheapest to fill'] .. '|r', FormatPrice(fills[1].cost, fills[1].isStale),
                        1, 1, 1, 1, 1, 1)

  -- The cheapest one always shows, the list's limit counts the others too
  local limit, state = GetLimit('crate')
  local shown = math.min(#fills, math.max(1, limit))

  for index = 1, shown do
    AddReagent(tooltip, fills[index], hasOwned)
  end

  return AddRest(tooltip, #fills - shown, limit, state)
end

-- Adds what crafting an item costs at the prices of the last auction house
-- scan, what is left to buy of it, and the profit of selling it. Shift lists
-- the price of each reagent. Returns whether some reagents were hidden.
local function AddCost(tooltip, itemId)
  local Prices = ns.Prices
  local hasOwned = Config:HasDetail('cost', 'owned')
  local craft = Prices:GetCheapestCraft(itemId, Config:HasDetail('cost', 'bank'))

  if craft == nil then
    return false
  end

  local title = GOLD .. L['Crafting cost'] .. '|r'
  if craft.made > 1 then
    title = title .. GRAY .. ' x' .. craft.made .. '|r'
  end

  -- With a reagent that has no price, the sums are only floors
  local function Total(copper)
    local text = FormatPrice(copper, craft.isStale)
    return craft.isComplete and text or L['at least %s']:format(text)
  end

  AddSpace(tooltip)
  tooltip:AddDoubleLine(title, Total(craft.cost), 1, 1, 1, 1, 1, 1)

  if hasOwned and craft.hasAll then
    tooltip:AddLine('  ' .. GREEN .. L['You have every reagent'] .. '|r')
  elseif hasOwned and craft.toBuy < craft.cost then
    tooltip:AddDoubleLine('  ' .. L['To buy'], Total(craft.toBuy), 1, 1, 1, 1, 1, 1)
  end

  if Config:HasDetail('cost', 'profit') and craft.isComplete then
    local profit, price, isStale = Prices:GetProfit(itemId, craft)

    if profit ~= nil then
      tooltip:AddDoubleLine('  ' .. L['Auction price'], FormatPrice(price * craft.made, isStale), 1, 1, 1, 1, 1, 1)
      tooltip:AddDoubleLine('  ' .. L['Profit'], FormatPrice(profit, isStale or craft.isStale, true),
                            1, 1, 1, 1, 1, 1)
    end
  end

  local reagents = craft.reagents
  local limit, state = GetLimit('cost')

  for index = 1, math.min(#reagents, limit) do
    AddReagent(tooltip, reagents[index], hasOwned)
  end

  return AddRest(tooltip, #reagents - math.min(#reagents, limit), limit, state)
end

-- Adds a list of NPCs under a title, those in the player's zone first, the
-- nearest of them first. The price is a text, 'lowered' tells the vendors that
-- ask less of the player, and how much. Returns whether some were hidden.
local function AddNpcList(tooltip, key, title, npcs, price, itemId, discounted, lowered)
  local distances = SortByDistance(npcs)
  local limit, state = GetLimit(key)
  local hasZone, hasCoords = Config:HasDetail(key, 'zone'), Config:HasDetail(key, 'coords')
  local hasRight = Config:HasDetail(key, itemId == nil and 'price' or 'rate')

  AddSpace(tooltip)

  -- The price is the same at every vendor but for the discount of a
  -- reputation, it shows once
  if itemId == nil and hasRight and price then
    tooltip:AddDoubleLine(GOLD .. title .. ' (' .. #npcs .. ')|r', price, 1, 1, 1, 1, 1, 1)
  else
    tooltip:AddLine(GOLD .. title .. ' (' .. #npcs .. ')|r')
  end

  for index = 1, math.min(#npcs, limit) do
    local npcId = npcs[index]
    local name, zone, x, y = DB:GetNpc(npcId)
    local text = '  ' .. name
    -- Coordinates only help in the zone the player is in
    local coords = hasCoords and distances[npcId] < 1e6 and string.format('(%.0f, %.0f)', x, y) or nil

    -- Only what drops an item tells its level, a vendor's does not matter
    if itemId ~= nil then
      text = text .. NpcLevel(npcId)
    end

    if zone ~= nil and zone ~= '' and hasZone then
      text = text .. GRAY .. ' - ' .. zone .. (coords and ' ' .. coords or '') .. '|r'
    elseif coords ~= nil then
      text = text .. GRAY .. ' ' .. coords .. '|r'
    end

    local rate = hasRight and itemId and DB:GetDropRate(itemId, npcId)

    if rate then
      tooltip:AddDoubleLine(text, DB:FormatDropRate(rate), 1, 1, 1, 1, 1, 1)
    elseif hasRight and discounted and discounted[npcId] then
      tooltip:AddDoubleLine(text, ns.FormatMoney(lowered), 1, 1, 1, 1, 1, 1)
    else
      tooltip:AddLine(text, 1, 1, 1)
    end
  end

  return AddRest(tooltip, #npcs - math.min(#npcs, limit), limit, state)
end

-- Adds the vendors that sell an item, returns whether some were hidden
local function AddSoldBy(tooltip, itemId)
  local vendors = DB:GetUsableVendors(itemId)

  if vendors == nil then
    return false
  end

  return AddNpcList(tooltip, 'soldBy', L['Sold by'], vendors, DB:FormatBuyPrice(itemId), nil,
                    DB:GetDiscount(itemId))
end

-- Adds the creatures that drop an item, returns whether some were hidden
local function AddDroppedBy(tooltip, itemId)
  local drops, total = DB:GetDrops(itemId)

  if drops == nil then
    return false
  end

  -- Those dropped by many creatures only get a summary
  if #drops == 0 then
    AddSpace(tooltip)
    tooltip:AddLine(GOLD .. L['Dropped by'] .. ':|r ' .. GRAY ..
                      L['World drop, from %d different creatures']:format(total) .. '|r')
    AddWorldDropLevel(tooltip, itemId, '  ')
    return false
  end

  return AddNpcList(tooltip, 'droppedBy', L['Dropped by'], drops, nil, itemId)
end

-- Adds the quests that reward an item, returns whether some were hidden
local function AddGathered(tooltip, itemId)
  local nodes = DB:GetNodes(itemId)

  if nodes == nil then
    return false
  end

  local limit, state = GetLimit('gathered')
  local withZone = Config:HasDetail('gathered', 'zone')

  AddSpace(tooltip)
  tooltip:AddLine(GOLD .. L['Gathered from'] .. '|r')

  for index = 1, math.min(limit, #nodes) do
    local name, profession, skill = DB:GetNode(nodes[index])
    local text = '  ' .. name .. ' ' .. GRAY .. '(' .. FormatSkill(profession, skill) .. ')|r'
    local zones = withZone and DB:GetNodeZones(nodes[index]) or {}

    if #zones > 0 then
      tooltip:AddDoubleLine(text, GRAY .. zones[1].name .. (#zones > 1 and ' +' .. (#zones - 1) or '') .. '|r')
    else
      tooltip:AddLine(text)
    end
  end

  return AddRest(tooltip, #nodes - limit, limit, state)
end

local function AddQuestRewards(tooltip, itemId)
  local quests = DB:GetUsableQuestRewards(itemId)

  if quests == nil then
    return false
  end

  local limit, state = GetLimit('questReward')
  local hasZone = Config:HasDetail('questReward', 'zone')

  AddSpace(tooltip)
  tooltip:AddLine(GOLD .. L['Quest reward'] .. ' (' .. #quests .. ')|r')

  for index = 1, math.min(#quests, limit) do
    local _, _, _, _, zone = DB:GetQuest(quests[index])

    if hasZone then
      tooltip:AddDoubleLine('  ' .. DB:GetColoredQuestName(quests[index]), zone or '', 1, 1, 1, 0.6, 0.6, 0.6)
    else
      tooltip:AddLine('  ' .. DB:GetColoredQuestName(quests[index]), 1, 1, 1)
    end
  end

  return AddRest(tooltip, #quests - math.min(#quests, limit), limit, state)
end

-- Adds the quests that ask for an item, those in the quest log first,
-- returns whether some were hidden
local function AddQuestObjectives(tooltip, itemId)
  local quests = DB:GetUsableQuestObjectives(itemId)

  if quests == nil then
    return false
  end

  local limit, state = GetLimit('questNeeded')
  local hasZone = Config:HasDetail('questNeeded', 'zone')

  AddSpace(tooltip)
  tooltip:AddLine(GOLD .. L['Needed for a quest'] .. ' (' .. #quests .. ')|r')

  for index = 1, math.min(#quests, limit) do
    local questId = quests[index]
    local _, _, _, _, zone = DB:GetQuest(questId)
    local right = zone or ''

    if DB:IsOnQuest(questId) then
      right = GREEN .. L['In your quest log'] .. '|r'
    elseif DB:IsQuestCompleted(questId) then
      right = L['Completed']
    end

    if hasZone then
      tooltip:AddDoubleLine('  ' .. DB:GetColoredQuestName(questId), right, 1, 1, 1, 0.6, 0.6, 0.6)
    else
      tooltip:AddLine('  ' .. DB:GetColoredQuestName(questId), 1, 1, 1)
    end
  end

  return AddRest(tooltip, #quests - math.min(#quests, limit), limit, state)
end

-- Returns whether the character has an item, worn, in the bags or the bank
local function IsOwned(itemId)
  if _G.IsEquippedItem and IsEquippedItem(itemId) then
    return true
  end

  return ns.Wishlist:CountOf(itemId) > 0
end

-- Adds a line naming the set pieces of one side of an upgrade
local function AddUpgradeLine(tooltip, title, items)
  if items == nil then
    return
  end

  local hasOwned = Config:HasDetail('upgrade', 'owned')
  local names = {}

  for index, itemId in ipairs(items) do
    names[index] = DB:GetColoredName(itemId)

    if hasOwned and IsOwned(itemId) then
      names[index] = names[index] .. ' ' .. GREEN .. L['(you have it)'] .. '|r'
    end
  end

  tooltip:AddLine(GOLD .. title .. ':|r ' .. table.concat(names, ', '), 1, 1, 1, true)
end

-- Adds the set piece a quest takes to give this one, those it gives for
-- this one (Dungeon Set 1 and Dungeon Set 2), and the pieces the quest
-- offers the other roles in its place
local function AddUpgrade(tooltip, itemId)
  local from, into = DB:GetUpgradedFrom(itemId), DB:GetUpgradedInto(itemId)
  local choices = Config:HasDetail('upgrade', 'roles') and DB:GetOtherChoices(itemId) or nil

  local weaponRank = DB:GetWeaponRank(itemId)

  if from == nil and into == nil and choices == nil and weaponRank == nil then
    return false
  end

  AddSpace(tooltip)
  AddUpgradeLine(tooltip, L['Upgraded from'], from)
  AddUpgradeLine(tooltip, L['Upgrades into'], into)

  local rank, honor = DB:GetSealCost(itemId)
  if rank ~= nil then
    tooltip:AddLine(L['Seal: PvP rank %d, %d Honor']:format(rank, honor), 1, 1, 1, true)
  end
  if weaponRank ~= nil then
    tooltip:AddLine(L['PvP rank %d']:format(weaponRank), 1, 1, 1, true)
  end

  AddUpgradeLine(tooltip, L['Other roles'], choices)
  return false
end

-- Returns a quest's name, from ItemInfo's data or the game's
local function GetQuestName(questId)
  local name = DB:GetQuest(questId)

  if name == nil and C_QuestLog and C_QuestLog.GetTitleForQuestID then
    local success, title = pcall(C_QuestLog.GetTitleForQuestID, questId)
    name = success and type(title) == 'string' and title ~= '' and title or nil
  end

  return name
end

-- Adds that a quest item is no longer needed, and the quests completed
local function AddFinished(tooltip, itemId)
  local quests = ns.QuestItems:GetFinished(itemId)

  if quests == nil then
    return false
  end

  AddSpace(tooltip)
  tooltip:AddLine(GREEN .. L['No longer needed for quests'] .. '|r')

  if not Config:HasDetail('finished', 'names') then
    return false
  end

  local names = {}

  for _, questId in ipairs(quests) do
    local name = GetQuestName(questId)

    if name ~= nil and #names < finishedLimit then
      names[#names + 1] = name
    end
  end

  if #names == 0 then
    tooltip:AddLine('  ' .. GRAY .. L['Every quest that uses it is completed.'] .. '|r', 1, 1, 1)
    return false
  end

  local text = table.concat(names, ', ')

  if #quests > #names then
    text = text .. ' +' .. (#quests - #names)
  end

  tooltip:AddLine('  ' .. GRAY .. L['Completed: %s']:format(text) .. '|r', 1, 1, 1)
  return false
end

-- Adds the recipes an item is a reagent of, returns whether some were hidden
local function AddUsedIn(tooltip, itemId)
  local usedIn = DB:GetUsedIn(itemId)

  if usedIn == nil then
    return false
  end

  local limit, state = GetLimit('usedIn')
  local hasSkill = Config:HasDetail('usedIn', 'skill')
  local title = GOLD .. L['Used in'] .. ' (' .. #usedIn .. ')|r'

  if Config:HasDetail('usedIn', 'icons') then
    title = title .. ' ' .. DB:GetProfessionIcons(usedIn)
  end

  AddSpace(tooltip)
  tooltip:AddLine(title)

  for index = 1, math.min(#usedIn, limit) do
    local name = '  ' .. DB:GetColoredName(DB:GetSpellRef(usedIn[index]))

    if hasSkill then
      local profession, skill = DB:GetSpell(usedIn[index])
      tooltip:AddDoubleLine(name, FormatSkill(profession, skill), 1, 1, 1, 0.6, 0.6, 0.6)
    else
      tooltip:AddLine(name, 1, 1, 1)
    end
  end

  return AddRest(tooltip, #usedIn - math.min(#usedIn, limit), limit, state)
end

-- Adds a list of scrolls under a title, returns whether some were hidden
local function AddScrollList(tooltip, title, scrolls)
  if scrolls == nil then
    return false
  end

  local limit, state = GetLimit('deciphered')

  AddSpace(tooltip)
  tooltip:AddLine(GOLD .. title .. ' (' .. #scrolls .. ')|r')

  for index = 1, math.min(#scrolls, limit) do
    local icon = DB:GetIcon(scrolls[index])
    local iconText = icon and string.format('|T%s:0|t ', icon) or ''

    tooltip:AddLine('  ' .. iconText .. DB:GetColoredName(scrolls[index]), 1, 1, 1)
  end

  return AddRest(tooltip, #scrolls - math.min(#scrolls, limit), limit, state)
end

-- Adds what a mage may decipher an item into, or from, returns whether some
-- were hidden
local function AddDeciphered(tooltip, itemId)
  local isFolded = AddScrollList(tooltip, L['May be deciphered into one of'], DB:GetDecipheredInto(itemId))
  return AddScrollList(tooltip, L['May be deciphered from'], DB:GetDecipheredFrom(itemId)) or isFolded
end

-- Adds whether the player and their other characters know the recipe an
-- item teaches, or can learn it, and who knows it in the guild. Returns
-- whether some guild members were hidden.
local function AddRecipeStatus(tooltip, itemId)
  local spellId = DB:GetTaughtSpell(itemId)
  if spellId == nil or ns.Professions:GetStatus(spellId) == nil then
    return false
  end

  AddSpace(tooltip)
  AddStatus(tooltip, spellId, '', true, Config:HasDetail('recipe', 'alts'))

  local isFolded = false

  if Config:HasDetail('recipe', 'guild') then
    isFolded = AddGuildCrafters(tooltip, spellId, L['Known in your guild by'])
  end

  if Config:HasDetail('recipe', 'lacking') then
    isFolded = AddGuildMembers(tooltip, ns.Guild:GetLacking(spellId), L["Guild members who don't know it"])
      or isFolded
  end

  return isFolded
end

-- Adds whether an item is on the wishlist, or a reagent of one on it
local function AddWishlist(tooltip, itemId)
  local Wishlist = ns.Wishlist
  local isWanted = Wishlist:Has(itemId)
  local needs, have = Wishlist:GetNeeds(itemId)

  local wanting = Config:HasDetail('wishlist', 'guild') and ns.Guild:GetWanting(itemId) or {}

  if not isWanted and needs == nil and #wanting == 0 then
    return false
  end

  AddSpace(tooltip)

  if isWanted then
    tooltip:AddLine(Wishlist.STAR .. ' ' .. GOLD .. L['On your wishlist'] .. '|r')
  end

  for _, need in ipairs(needs or {}) do
    tooltip:AddLine(Wishlist.STAR .. ' ' .. L['Wanted for %s: %s']:format(
                      DB:GetColoredName(need.itemId), Wishlist:FormatProgress(have, need.count)), 1, 1, 1)
  end

  return AddGuildMembers(tooltip, wanting, L['Wanted in your guild by'])
end

-- Returns whether ItemInfo adds anything to the tooltip of an item
local function HasInfo(itemId)
  return DB:GetCreatedBy(itemId) ~= nil or DB:GetUsedIn(itemId) ~= nil
    or DB:GetUsableQuestRewards(itemId) ~= nil or DB:GetQuestObjectives(itemId) ~= nil
    or DB:GetVendors(itemId) ~= nil
    or DB:GetDrops(itemId) ~= nil
    or DB:GetDecipheredInto(itemId) ~= nil or DB:GetDecipheredFrom(itemId) ~= nil
    or DB:GetUpgradedFrom(itemId) ~= nil or DB:GetUpgradedInto(itemId) ~= nil
    or DB:GetWeaponRank(itemId) ~= nil
    or DB:GetOtherChoices(itemId) ~= nil
    or DB:GetCrateFills(itemId) ~= nil
end

-- Adds which of the player's characters have an item, returns whether some
-- were hidden. What only the character logged in carries goes without saying.
local function AddOwners(tooltip, itemId)
  local owners = ns.Inventory:GetOwners(itemId)
  local first = owners[1]

  if first == nil or #owners == 1 and first.isPlayer and first.bank == 0 and first.mail == 0 then
    return false
  end

  local total = 0
  for _, owner in ipairs(owners) do
    total = total + owner.total
  end

  local limit, state = GetLimit('owners')
  local hasWhere = Config:HasDetail('owners', 'where')

  AddSpace(tooltip)
  tooltip:AddDoubleLine(GOLD .. L['Your characters'] .. '|r', total, 1, 1, 1, 1, 1, 1)

  for index = 1, math.min(#owners, limit) do
    local owner = owners[index]
    tooltip:AddDoubleLine('  ' .. ClassColored(owner.name, owner.class),
                          hasWhere and ns.Inventory:Describe(owner) or owner.total, 1, 1, 1, 0.8, 0.8, 0.8)
  end

  return AddRest(tooltip, #owners - math.min(#owners, limit), limit, state)
end

-- Adds the click that opens the item in the window, and that Shift shows
-- the sections kept for it
local function AddHints(tooltip, itemId, hasMore)
  local hint = Config:HasDetail('hint', 'click') and ns.Lookup:GetHint() or nil
  hint = hint ~= nil and HasInfo(itemId) and hint or nil
  hasMore = hasMore and Config:HasDetail('hint', 'shift')

  if hint == nil and not hasMore then
    return false
  end

  AddSpace(tooltip)

  if hasMore then
    tooltip:AddLine(GRAY .. L['Hold Shift for more'] .. '|r')
  end

  if hint ~= nil then
    tooltip:AddLine(GRAY .. hint .. '|r')
  end

  return false
end

-- The sections of item tooltips by their keys in TooltipConfig. Each adds
-- its lines and returns whether Shift would show more of them.
local SECTIONS = {
  finished = AddFinished,
  recipe = AddRecipeStatus,
  created = AddCreatedBy,
  cost = AddCost,
  crate = AddCrateCost,
  questNeeded = AddQuestObjectives,
  deciphered = AddDeciphered,
  usedIn = AddUsedIn,
  questReward = AddQuestRewards,
  upgrade = AddUpgrade,
  soldBy = AddSoldBy,
  gathered = AddGathered,
  droppedBy = AddDroppedBy,
  owners = AddOwners,
  wishlist = AddWishlist,
}

-- Stands in for a tooltip, to tell whether a section would add anything
local counter = { lines = 0 }

function counter:AddLine()
  self.lines = self.lines + 1
end

counter.AddDoubleLine = counter.AddLine

local function HasLines(add, itemId)
  local first = layout.first
  counter.lines = 0
  add(counter, itemId)
  layout.first = first
  return counter.lines > 0
end

------------------------------------------
-- Hooks
------------------------------------------

-- Adds every section to the tooltip of an item, in the configured order.
-- 'GameTooltip' remembers whether Shift would unfold some of it.
function Tooltip:_OnItem(tooltip, itemId)
  if tooltip ~= self.preview then
    self.folded = nil
  end

  if not self.options.enabled or itemId == nil or ns.IsSecret(itemId) then
    return
  end

  local isShiftDown = IsShiftKeyDown()
  local order = Config:GetOrder()
  local shown, isFolded, hasMore = {}, false, false

  layout.spacing, layout.first = Config:HasSpacing(), true

  -- The sections kept for Shift are only looked at, for the hint that tells
  -- about them
  for _, key in ipairs(order) do
    local show = Config:GetShow(key)

    if show == 'always' or show == 'shift' and isShiftDown then
      shown[key] = true
    elseif show == 'shift' and SECTIONS[key] ~= nil and HasLines(SECTIONS[key], itemId) then
      hasMore = true
    end
  end

  for _, key in ipairs(order) do
    if shown[key] and key == 'hint' then
      AddHints(tooltip, itemId, hasMore)
    elseif shown[key] then
      isFolded = SECTIONS[key](tooltip, itemId) or isFolded
    end
  end

  if (isFolded or hasMore) and tooltip == GameTooltip then
    self.folded = { owner = tooltip:GetOwner(), itemId = itemId }
  end

  if tooltip == GameTooltip and HasInfo(itemId) then
    self.lastItem = itemId
  end
end

-- Adds the notable items a creature drops, returns whether some were hidden
function Tooltip:_OnUnit(tooltip, npcId)
  local mode = self.options.creature

  if not self.options.enabled or mode == 'off' or npcId == nil then
    return false
  end

  local notable, total = ns.Creature:GetNotable(npcId)
  if notable == nil or #notable == 0 then
    return false
  end

  local Wishlist = ns.Wishlist
  local limit, state = GetLimit('creature')
  local hasRate = Config:HasDetail('creature', 'rate')
  local shown, others = {}, 0

  -- Items on the wishlist are always listed, on top of the limit
  for _, itemId in ipairs(notable) do
    if Wishlist:Has(itemId) then
      shown[#shown + 1] = itemId
    elseif mode == 'all' and others < limit then
      shown[#shown + 1] = itemId
      others = others + 1
    end
  end

  if #shown == 0 and (mode ~= 'all' or limit > 0) then
    return false
  end

  tooltip:AddLine(' ')
  tooltip:AddLine(GOLD .. L['Drops'] .. ' (' .. total .. ')|r')

  for _, itemId in ipairs(shown) do
    local prefix = Wishlist:Has(itemId) and Wishlist.STAR .. ' ' or ''
    local _, _, _, _, icon = ns.GetItemInfoInstant(itemId)
    local iconText = icon and string.format('|T%s:0|t ', icon) or ''

    local rate = hasRate and DB:GetDropRate(itemId, npcId)

    if rate then
      tooltip:AddDoubleLine('  ' .. prefix .. iconText .. DB:GetColoredName(itemId),
                            DB:FormatDropRate(rate), 1, 1, 1, 1, 1, 1)
    else
      tooltip:AddLine('  ' .. prefix .. iconText .. DB:GetColoredName(itemId), 1, 1, 1)
    end
  end

  if mode ~= 'all' then
    return false
  end

  local isFolded = AddRest(tooltip, #notable - #shown, limit, state)

  local key = _G.GetBindingKey and GetBindingKey('ITEMINFO_LOOKUP')
  if key ~= nil and total > #shown then
    tooltip:AddLine('  ' .. GRAY .. L['%s: every drop in ItemInfo']:format(key) .. '|r')
  end

  return isFolded
end

-- Returns the creature ID of the unit a tooltip shows
local function GetTooltipNpcId(tooltip, data)
  local guid = type(data) == 'table' and data.guid or nil

  if guid == nil and tooltip.GetUnit then
    local _, unit = tooltip:GetUnit()
    guid = unit ~= nil and not ns.IsSecret(unit) and UnitGUID(unit) or nil
  end

  return ns.Creature:GetNpcId(guid)
end

-- Returns what the game tooltip shows now, as its fold would record it
local function GetShown()
  local _, link = GameTooltip:GetItem()
  local itemId = link ~= nil and not ns.IsSecret(link) and tonumber(link:match('item:(%d+)')) or nil

  if itemId ~= nil then
    return itemId, nil
  end

  return nil, GetTooltipNpcId(GameTooltip)
end

-- A displayed tooltip does not rebuild by itself, so when Shift is pressed it
-- is asked to fetch its data again, which unfolds the lists.
--
-- The frame that owns the tooltip is never asked to show it again by calling
-- its OnEnter script: for an action button, that taints it, and the game then
-- blocks the button's next use (a macro's /use, say) and blames ItemInfo.
function Tooltip:_OnModifier(key)
  if key ~= 'LSHIFT' and key ~= 'RSHIFT' then
    return
  end

  local fold = self.folded or self.unfolded
  if fold == nil then
    return
  end

  if InCombatLockdown() or not GameTooltip:IsShown() or not GameTooltip.RefreshData then
    self.unfolded = nil
    return
  end

  -- Only the tooltip that was folded, still showing the same item or creature
  local itemId, npcId = GetShown()

  if GameTooltip:GetOwner() ~= fold.owner or itemId ~= fold.itemId or npcId ~= fold.npcId then
    self.folded, self.unfolded = nil, nil
    return
  end

  -- The list folds again once the key is released
  self.unfolded = IsShiftKeyDown() and fold or nil
  pcall(GameTooltip.RefreshData, GameTooltip)
end

function Tooltip:Init(saved)
  saved.tooltip = saved.tooltip or { enabled = true }
  self.options = saved.tooltip
  self.options.creature = self.options.creature or 'all'
  Config:Init(self.options)

  local function OnItem(tooltip, data)
    if tooltip ~= GameTooltip and tooltip ~= _G.ItemRefTooltip and tooltip ~= self.preview then
      return
    end

    local itemId = type(data) == 'table' and data.id or nil

    if itemId == nil and tooltip.GetItem then
      local _, link = tooltip:GetItem()
      itemId = link and tonumber(link:match('item:(%d+)'))
    end

    -- A failure here must never break the game's tooltips
    local success, message = pcall(self._OnItem, self, tooltip, itemId)
    if not success then
      geterrorhandler()(message)
    end
  end

  -- The modern client builds tooltips from data, the legacy script hook is
  -- only there for clients without it
  local function OnUnit(tooltip, data)
    if tooltip ~= GameTooltip then
      return
    end

    -- An item tooltip's fold must not survive into a creature's
    self.folded = nil

    local success, message = pcall(function()
      local npcId = GetTooltipNpcId(tooltip, data)

      if self:_OnUnit(tooltip, npcId) then
        self.folded = { owner = tooltip:GetOwner(), npcId = npcId }
      end
    end)

    if not success then
      geterrorhandler()(message)
    end
  end

  if _G.TooltipDataProcessor and _G.Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItem)

    if Enum.TooltipDataType.Unit ~= nil then
      TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, OnUnit)
    end
  else
    pcall(GameTooltip.HookScript, GameTooltip, 'OnTooltipSetItem', OnItem)
    pcall(GameTooltip.HookScript, GameTooltip, 'OnTooltipSetUnit', OnUnit)
  end

  ns.On('MODIFIER_STATE_CHANGED', function(key)
    self:_OnModifier(key)
  end)

  GameTooltip:HookScript('OnHide', function()
    self.folded, self.unfolded = nil, nil
  end)
end

-- Turns the tooltip information on or off, returns whether it's on
function Tooltip:Toggle()
  self.options.enabled = not self.options.enabled
  return self.options.enabled
end

-- Turns on or off telling when a quest item is no longer needed, returns
-- whether it's on
function Tooltip:ToggleQuestItems()
  local isOn = Config:GetShow('finished') == 'off'
  Config:SetShow('finished', isOn and 'always' or 'off')
  return isOn
end

-- Sets what creature tooltips show, returns false for an unknown mode
function Tooltip:SetCreatureMode(mode)
  for _, known in ipairs(self.CREATURE_MODES) do
    if mode == known then
      self.options.creature = mode
      return true
    end
  end

  return false
end

function Tooltip:GetCreatureMode()
  return self.options.creature
end

-- Returns the creature mode as shown in chat
function Tooltip:GetCreatureModeText()
  local texts = { all = L['notable drops'], wishlist = L['wishlist only'], off = L['off'] }
  return texts[self.options.creature]
end
