local _, ns = ...

-- Items put side by side, as many as wanted. The first one is the reference
-- the others are compared against.
--
-- The stats are read from the tooltips, so that every client and language
-- works the same: a line with one number, '+14 Stamina' or 'Equip: Improves
-- your chance to hit by 1%.', is a stat whose number is compared, the lines of
-- the items that read alike once their numbers are taken out line up in a row.

local L = ns.L
local DB = ns.DB
local Scanner = ns.Scanner

local Compare = {}
ns.Compare = Compare

Compare.items = {}

-- A number of a tooltip, with its sign and separators: '+14', '-5', '2.60',
-- '2,60', '1,027', '1.027'. What follows it may end the sentence: '+13.'
local NUMBER = '[%+%-]?%d[%d%.,]*'

-- Returns the value of a number of a tooltip. A separator before exactly
-- three digits groups thousands, as clients do in every language, others are
-- the decimal point.
local function ToNumber(number)
  local sign, digits = number:match('^([%+%-]?)(.*)$')
  local head, tail = digits:match('^(.-)[%.,](%d+)$')

  if head ~= nil and #tail ~= 3 then
    digits = head:gsub('[%.,]', '') .. '.' .. tail
  else
    digits = digits:gsub('[%.,]', '')
  end

  return tonumber(digits) * (sign == '-' and -1 or 1)
end

------------------------------------------
-- The list
------------------------------------------

function Compare:Has(itemId)
  for index = 1, #self.items do
    if self.items[index] == itemId then
      return true, index
    end
  end

  return false
end

function Compare:GetItems()
  return self.items
end

function Compare:GetCount()
  return #self.items
end

-- Adds an item, returns false if it was there already
function Compare:Add(itemId)
  if itemId == nil or self:Has(itemId) then
    return false
  end

  table.insert(self.items, itemId)
  self:_OnChanged(itemId)
  return true
end

function Compare:Remove(itemId)
  local isIn, index = self:Has(itemId)

  if isIn then
    table.remove(self.items, index)
    self:_OnChanged()
  end
end

-- Adds an item or takes it out, returns whether it's in
function Compare:Toggle(itemId)
  if self:Has(itemId) then
    self:Remove(itemId)
    return false
  end

  self:Add(itemId)
  return true
end

-- Makes an item the one the others are compared against
function Compare:SetReference(itemId)
  local isIn, index = self:Has(itemId)

  if isIn and index > 1 then
    table.remove(self.items, index)
    table.insert(self.items, 1, itemId)
    self:_OnChanged()
  end
end

function Compare:Clear()
  self.items = {}
  self:_OnChanged()
end

-- Called with the item added, if any. The window opens once there are two
-- items to put side by side, a single one is told of in chat.
function Compare:_OnChanged(added)
  local count = #self.items

  if added ~= nil and count == 1 then
    local _, link = ns.GetItemInfo(added)
    ns.Print(L['%s added to compare. Add another item to see them side by side.']:format(
               link or DB:GetColoredName(added)))
  end

  if added ~= nil and count >= 2 then
    ns.CompareFrame:Show()
  else
    ns.CompareFrame:Refresh()
  end

  ns.UI:OnCompareChanged()
end

------------------------------------------
-- Rows
------------------------------------------

local patterns

-- The lines that are shown elsewhere in the table, or tell nothing to compare
local function GetPatterns()
  if patterns ~= nil then
    return patterns
  end

  patterns = {}

  for _, format in ipairs({ _G.ITEM_MIN_LEVEL or 'Requires Level %d', _G.ITEM_LEVEL or 'Item Level %d',
                            _G.DURABILITY_TEMPLATE or 'Durability %d / %d' }) do
    patterns[#patterns + 1] = Scanner.FormatToPattern(format)
  end

  return patterns
end

local SKIPPED_GLOBALS = {
  'ITEM_BIND_ON_PICKUP', 'ITEM_BIND_ON_EQUIP', 'ITEM_BIND_ON_USE', 'ITEM_BIND_QUEST', 'ITEM_BIND_TO_ACCOUNT',
  'ITEM_SOULBOUND', 'ITEM_UNIQUE', 'ITEM_UNIQUE_EQUIPPABLE', 'ITEM_CONJURED', 'ITEM_STARTS_QUEST',
  -- Whether the appearance is collected, which the modern client tells
  'TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN', 'TRANSMOGRIFY_TOOLTIP_APPEARANCE_KNOWN',
  'TRANSMOGRIFY_TOOLTIP_ITEM_UNKNOWN_APPEARANCE_KNOWN',
}

-- The name of a set and how many of its pieces are worn: 'Wildheart Raiment (0/8)'
local SET_NAME = '%(%d+/%d+%)$'

-- Returns whether a text of a tooltip is left out of the comparison
local function IsSkipped(text, skipped)
  if text == '' or skipped[text] then
    return true
  end

  -- Flavor text, and the bonuses of a set should they come first
  if text:find('^"') or text:find('^%(%d+%)') then
    return true
  end

  local sellPrice = _G.SELL_PRICE or 'Sell Price'
  if text:sub(1, #sellPrice) == sellPrice then
    return true
  end

  for _, pattern in ipairs(GetPatterns()) do
    if text:find(pattern) then
      return true
    end
  end

  return false
end

local function StripColors(text)
  text = text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
  return ns.Trim(text)
end

-- Returns the stat of a text of a tooltip: the key of its row, the value of
-- its single number if it has one, and whether more of it is better
local function ParseStat(text)
  local values = {}

  local template = text:gsub(NUMBER, function(match)
    -- A period or comma after the number ends the sentence
    local number, punctuation = match:match('^(.-)([%.,]*)$')
    values[#values + 1] = ToNumber(number)
    return '#' .. punctuation
  end)

  if #values ~= 1 then
    return template, nil, nil
  end

  -- Weapon speed and requirements are neither better nor worse higher
  local speed = _G.SPEED or 'Speed'
  local requires = ((_G.ITEM_REQ_SKILL or 'Requires %s'):match('^(.-)%%') or '')
  local isNeutral = template:find(speed, 1, true) ~= nil or (requires ~= '' and template:sub(1, #requires) == requires)

  if isNeutral then
    return template, values[1], nil
  end

  return template, values[1], true
end

-- Returns the cells of an item's stats in the order of its tooltip, or nil
-- while the client has not received it
local function GetStatCells(itemId)
  local lines = Scanner:GetTooltipLines(itemId)

  if lines == nil then
    return nil
  end

  local skipped = {}
  for _, name in ipairs(SKIPPED_GLOBALS) do
    if type(_G[name]) == 'string' then
      skipped[_G[name]] = true
    end
  end

  -- The slot and kind of item are in a row of their own
  local _, _, _, _, _, typeName, subTypeName, _, equipLoc = ns.GetItemInfo(itemId)
  for _, text in ipairs({ typeName, subTypeName, equipLoc ~= nil and equipLoc ~= '' and _G[equipLoc] or nil }) do
    if type(text) == 'string' then
      skipped[text] = true
    end
  end

  local cells, seen = {}, {}

  for index = 2, #lines do
    -- What follows the name of a set is about the set, its pieces and
    -- bonuses, then the appearance and the price, not the item's stats
    if StripColors(lines[index][1] or ''):find(SET_NAME) then
      break
    end

    for side = 1, 2 do
      local text = StripColors(lines[index][side] or '')

      if not IsSkipped(text, skipped) then
        local template, value, isHigherBetter = ParseStat(text)

        -- The same line twice is two rows
        seen[template] = (seen[template] or 0) + 1
        local key = 'tip:' .. template .. (seen[template] > 1 and '#' .. seen[template] or '')

        cells[#cells + 1] = { key = key, text = text, value = value, isHigherBetter = isHigherBetter }
      end
    end
  end

  return cells
end

local function MoneyCell(copper)
  if copper == nil or copper <= 0 then
    return nil
  end

  return { text = ns.FormatMoney(copper) }
end

-- Returns the rows that compare a list of items, and whether some are still
-- loading. A row has a key, a label for those not read from a tooltip, and a
-- cell for each item that has the row, at the item's index. A cell has a text
-- and, for a stat, a value. A row of stats says whether a higher value is
-- better, true, worse, false, or neither, nil.
function Compare:BuildRows(items)
  local rows, isLoading = {}, false
  local top, stats, bottom = {}, {}, {}
  local byKey = {}

  local function AddRow(list, key, label, isHigherBetter, position)
    local row = { key = key, label = label, cells = {}, isHigherBetter = isHigherBetter }
    byKey[key] = row
    table.insert(list, position or #list + 1, row)
    return row
  end

  local kind = AddRow(top, 'kind', L['Type'])
  local itemLevel = AddRow(top, 'itemLevel', L['Item level'], true)
  local minLevel = AddRow(top, 'minLevel', L['Required level'])
  local sell = AddRow(bottom, 'sell', L['Sell price'])
  local buy = AddRow(bottom, 'buy', L['Buy price'])

  for index, itemId in ipairs(items) do
    local name, _, _, level, requiredLevel, typeName, subTypeName, _, equipLoc, _, sellPrice =
      ns.GetItemInfo(itemId)

    if name == nil then
      isLoading = true
      kind.cells[index] = { text = L['Loading...'] }
    else
      local text = typeName or ''

      if subTypeName ~= nil and subTypeName ~= '' and subTypeName ~= typeName then
        text = text .. ' / ' .. subTypeName
      end

      local slot = equipLoc ~= nil and equipLoc ~= '' and _G[equipLoc] or nil
      if type(slot) == 'string' then
        text = slot .. ', ' .. text
      end

      kind.cells[index] = { text = text }

      if (level or 0) > 0 then
        itemLevel.cells[index] = { text = tostring(level), value = level }
      end
      if (requiredLevel or 0) > 0 then
        minLevel.cells[index] = { text = tostring(requiredLevel), value = requiredLevel }
      end

      sell.cells[index] = MoneyCell(sellPrice)
    end

    buy.cells[index] = MoneyCell((DB:GetPlayerPrice(itemId)))

    -- An item's stats missing from those before it are put after the last
    -- one they share, so that the rows keep the order of the tooltips
    local cells = GetStatCells(itemId)

    if cells == nil then
      isLoading = true
    else
      local position = 0

      for _, cell in ipairs(cells) do
        local row = byKey[cell.key]

        if row == nil then
          position = position + 1
          row = AddRow(stats, cell.key, nil, cell.isHigherBetter, position)
        else
          for at = 1, #stats do
            if stats[at] == row then
              position = at
              break
            end
          end
        end

        row.cells[index] = cell
      end
    end
  end

  for _, list in ipairs({ top, stats, bottom }) do
    for _, row in ipairs(list) do
      if next(row.cells) ~= nil then
        rows[#rows + 1] = row
      end
    end
  end

  return rows, isLoading
end

-- Returns a difference with its sign: '+10', '-42', '+0.3'
function Compare.FormatNumber(difference)
  if difference == math.floor(difference) then
    return string.format('%+d', difference)
  end

  return (string.format('%+.2f', difference):gsub('0+$', ''))
end

-- Returns the difference of an item's cell to the reference's, the first
-- item, as a colored text, or nil when there's none to tell. A stat only one
-- of them has tells none, its number says it all.
function Compare:FormatDifference(row, index)
  local cell, reference = row.cells[index], row.cells[1]

  if index == 1 or cell == nil or reference == nil or cell.value == nil or reference.value == nil then
    return nil
  end

  local difference = cell.value - reference.value

  if math.abs(difference) < 0.005 then
    return nil
  end

  local text = Compare.FormatNumber(difference)

  local color = '|cff909090'
  if row.isHigherBetter ~= nil then
    color = ((difference > 0) == row.isHigherBetter) and '|cff20ff20' or '|cffff4040'
  end

  return color .. text .. '|r'
end
