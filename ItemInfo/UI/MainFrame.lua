local _, ns = ...

-- The encyclopedia window: a category tree to the left, a search bar above
-- the results, and the details of the selected entry beside them.

local L = ns.L
local DB = ns.DB
local Scanner = ns.Scanner
local List = ns.List
local GetItemInfo = ns.GetItemInfo

local UI = {}
ns.UI = UI

local WIDTH, HEIGHT = 920, 560
local MIN_WIDTH, MIN_HEIGHT = 780, 440
local TREE_WIDTH, RESULTS_WIDTH = 210, 290
local TOP, BOTTOM, PADDING = 62, 30, 10
local ROW_HEIGHT = 18

local GOLD = '|cffffd100'
local GRAY = '|cff909090'
local STAR_TEXTURE = 'Interface\\TargetingFrame\\UI-RaidTargetingIcon_1'
local COMPARE_TEXTURE = 'Interface\\Buttons\\UI-PlusButton-Up'
local COMPARING_TEXTURE = 'Interface\\Buttons\\UI-CheckBox-Check'

------------------------------------------
-- Details
------------------------------------------

local function AddHeader(lines, text)
  if #lines > 0 then
    lines[#lines + 1] = { static = true }
  end

  lines[#lines + 1] = { text = text, header = true, static = true }
end

local function AddText(lines, text, right, indent)
  lines[#lines + 1] = { text = text, right = right, indent = indent, static = true }
end

-- Adds a line that opens an entry when clicked
local function AddRef(lines, ref, prefix, right, indent)
  lines[#lines + 1] = {
    text = (prefix or '') .. DB:GetColoredName(ref),
    right = right,
    icon = DB:GetIcon(ref),
    indent = indent,
    ref = ref,
  }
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

-- Returns the name of a class, e.g. 'MAGE', in the client's language
local function ClassName(class)
  local names = _G.LOCALIZED_CLASS_NAMES_MALE
  return names and names[class] or (class:sub(1, 1) .. class:sub(2):lower())
end

-- Adds the members of the guild who know a spell, those online first. A
-- click whispers them, or the character that shared an alt.
local function AddGuildCrafters(lines, spellId)
  local crafters = ns.Guild:GetCrafters(spellId)

  if #crafters == 0 then
    return
  end

  AddText(lines, L['Made in your guild by'] .. ':', nil, 1)

  for _, crafter in ipairs(crafters) do
    local whisper = crafter.online and crafter.name or crafter.by or crafter.name
    local right

    if crafter.online then
      right = '|cff40c040' .. (_G.FRIENDS_LIST_ONLINE or L['Online']) .. '|r'
    elseif whisper ~= crafter.name then
      right = GRAY .. whisper .. '|r'
    end

    lines[#lines + 1] = {
      text = crafter.online and ClassColored(crafter.name, crafter.class) or GRAY .. crafter.name .. '|r',
      right = right,
      indent = 2,
      static = true,
      whisper = whisper,
      tooltip = L['Click to whisper %s']:format(whisper),
    }
  end
end

local ALT_COLORS = { known = '|cff40c040', learnable = '|cffffffff', later = '|cff909090' }

-- Adds the player's other characters that know a spell or can learn it
local function AddAlts(lines, spellId)
  local alts = ns.Professions:GetAlts(spellId)

  if #alts == 0 then
    return
  end

  local _, required = DB:GetSpell(spellId)

  AddText(lines, L['Your other characters'] .. ':', nil, 1)

  for _, alt in ipairs(alts) do
    local name, text = ClassColored(alt.name, alt.class)

    if alt.status == 'known' then
      text = L['%s knows it']:format(name)
    elseif alt.status == 'learnable' then
      text = L['%s can learn it']:format(name)
    else
      text = L['%s can learn it at %d (has %d)']:format(name, required, alt.skill)
    end

    AddText(lines, ALT_COLORS[alt.status] .. text .. '|r', nil, 2)
  end
end

-- Adds how a spell is made: its profession, reagents and recipe. For an
-- item on the wishlist, how many of each reagent the character has.
local function AddSpell(lines, spellId, isWanted)
  local profession, skill, yellow, green, reagents, made = DB:GetSpell(spellId)
  local difficulty

  if yellow > 0 and green > 0 then
    difficulty = GRAY .. L['yellow %d, green %d']:format(yellow, green) .. '|r'
  end

  lines[#lines + 1] = {
    text = GOLD .. FormatSkill(profession, skill) .. '|r',
    right = difficulty,
    icon = DB:GetProfessionIcon(profession),
    static = true,
  }

  if made > 1 then
    AddText(lines, L['Creates %d']:format(made), nil, 1)
  end

  if #reagents > 0 then
    AddText(lines, L['Reagents'] .. ':', nil, 1)

    for index = 1, #reagents, 2 do
      local progress

      if isWanted then
        progress = ns.Wishlist:FormatProgress(ns.Wishlist:CountOf(reagents[index]), reagents[index + 1])
      end

      AddRef(lines, reagents[index], reagents[index + 1] .. 'x ', progress, 2)
    end
  end

  AddText(lines, L['Recipe'] .. ':', nil, 1)

  local recipes = DB:GetRecipeItems(spellId)
  if recipes == nil then
    AddText(lines, GRAY .. L['Taught by trainers'] .. '|r', nil, 2)
  else
    for index = 1, #recipes do
      AddRef(lines, recipes[index], nil, nil, 2)
    end
  end

  local planned = ns.Shopping:GetPlanned(spellId)

  lines[#lines + 1] = {
    text = '+ ' .. L['Add to shopping list'],
    button = true,
    right = planned > 0 and GRAY .. planned .. 'x|r' or nil,
    indent = 1,
    static = true,
    action = function()
      ns.Shopping:Change(spellId, 1)
      ns.ShoppingFrame:Show()
    end,
  }

  AddAlts(lines, spellId)
  AddGuildCrafters(lines, spellId)
end

-- Makes a line show a place on the map when clicked
local function SetPlace(line, show)
  line.action = show
  line.tooltip = (line.tooltip or line.text) .. '\n' .. GRAY .. L['Click to show on the map'] .. '|r'
end

local function SetNpcPlace(line, npcId, itemId, kind)
  if ns.MapPins:CanShowNpc(npcId) then
    SetPlace(line, function()
      ns.MapPins:ShowNpc(npcId, itemId, kind)
    end)
  end
end

local function AddNpc(lines, npcId, right, isVendor, itemId)
  local name, zone, x, y, friendly = DB:GetNpc(npcId)
  local text = name
  local level = not isVendor and DB:GetNpcLevel(npcId)

  if level then
    text = text .. GRAY .. ' (' .. level .. ')|r'
  end

  if zone ~= nil and zone ~= '' then
    text = text .. GRAY .. ' - ' .. zone

    if x >= 0 and y >= 0 then
      text = text .. string.format(' (%.1f, %.1f)', x, y)
    end

    text = text .. '|r'
  end

  -- Only vendors are bound to a faction, a hostile NPC drops for either
  if not isVendor then
    friendly = nil
  end

  if friendly == 'A' then
    text = '|cff5c88ff' .. (_G.FACTION_ALLIANCE or 'Alliance') .. '|r  ' .. text
  elseif friendly == 'H' then
    text = '|cffe03a3a' .. (_G.FACTION_HORDE or 'Horde') .. '|r  ' .. text
  end

  lines[#lines + 1] = { text = text, right = right, indent = 1, static = true, tooltip = text }
  SetNpcPlace(lines[#lines], npcId, itemId, isVendor and 'vendor' or 'drop')
end

local function AddQuestList(lines, title, quests, itemId)
  if quests == nil then
    return
  end

  AddHeader(lines, title .. ' (' .. #quests .. ')')

  for _, questId in ipairs(quests) do
    local name, _, requiredLevel, _, zone, giver = DB:GetQuest(questId)

    if DB:IsOnQuest(questId) then
      zone = '|cff40c040' .. L['In your quest log'] .. '|r'
    end

    lines[#lines + 1] = {
      text = DB:GetColoredQuestName(questId),
      right = zone,
      indent = 1,
      static = true,
      tooltip = name,
    }

    if giver ~= nil then
      local giverName, giverZone, x, y = DB:GetNpc(giver)
      local text = GRAY .. L['Quest giver'] .. ':|r ' .. giverName

      if giverZone ~= nil and x >= 0 and y >= 0 then
        text = text .. GRAY .. string.format(' (%.1f, %.1f)', x, y) .. '|r'
      end

      AddText(lines, text, requiredLevel > 1 and GRAY .. (_G.LEVEL or 'Level') .. ' ' .. requiredLevel .. '|r' or nil, 2)
      SetNpcPlace(lines[#lines], giver, itemId, 'quest')
    end
  end
end

local function AddQuests(lines, itemId)
  AddQuestList(lines, L['Needed for a quest'], DB:GetUsableQuestObjectives(itemId), itemId)
  AddQuestList(lines, L['Quest reward'], DB:GetUsableQuestRewards(itemId), itemId)
end

local function AddSources(lines, itemId)
  local vendors = DB:GetVendors(itemId)

  if vendors ~= nil then
    AddHeader(lines, L['Sold by'])

    local discounted, lowered = DB:GetDiscount(itemId)

    -- The price is the same at every vendor, it shows once above, as Buy
    -- price. Only those that ask less of the player show theirs.
    for index = 1, #vendors do
      local isLowered = discounted ~= nil and discounted[vendors[index]]
      AddNpc(lines, vendors[index], isLowered and ns.FormatMoney(lowered) or nil, true, itemId)
    end
  end

  local drops, total = DB:GetDrops(itemId)

  if drops ~= nil then
    AddHeader(lines, L['Dropped by'] .. ' (' .. total .. ')')

    -- An item with more drops than are listed is dropped anywhere, its
    -- creatures follow by name
    if total > #drops then
      AddText(lines, L['World drop, from %d different creatures']:format(total), nil, 1)

      local level = DB:GetWorldDropLevel(itemId)
      if level ~= nil then
        AddText(lines, GRAY .. (_G.LEVEL or 'Level') .. ' ' .. level .. '|r', nil, 1)
      end

      for _, npcId in ipairs(DB:GetWorldDrops(itemId) or {}) do
        AddNpc(lines, npcId, nil, false, itemId)
      end
    else
      for index = 1, #drops do
        local rate = DB:GetDropRate(itemId, drops[index])
        AddNpc(lines, drops[index], rate and DB:FormatDropRate(rate) or nil, false, itemId)
      end
    end
  end
end

local function AddGathering(lines, itemId)
  local nodes = DB:GetNodes(itemId)

  if nodes == nil then
    return
  end

  AddHeader(lines, L['Gathered from'])

  for _, node in ipairs(nodes) do
    local name, profession, skill = DB:GetNode(node)
    AddText(lines, name, GRAY .. FormatSkill(profession, skill) .. '|r', 1)

    for _, zone in ipairs(DB:GetNodeZones(node)) do
      AddText(lines, GRAY .. zone.name .. '|r', nil, 2)
      SetPlace(lines[#lines], function()
        ns.MapPins:ShowNode(node, zone, itemId)
      end)
    end
  end
end

local function AddObjects(lines, itemId)
  local objects = DB:GetObjects(itemId)

  if objects == nil then
    return
  end

  AddHeader(lines, L['Looted from'])

  for _, object in ipairs(objects) do
    AddText(lines, DB:GetObjectName(object), nil, 1)

    for _, zone in ipairs(DB:GetObjectZones(object)) do
      AddText(lines, GRAY .. zone.name .. '|r', nil, 2)
      SetPlace(lines[#lines], function()
        ns.MapPins:ShowObject(object, zone, itemId)
      end)
    end
  end
end

local function AddScrolls(lines, title, scrolls)
  if scrolls == nil then
    return
  end

  AddHeader(lines, title .. ' (' .. #scrolls .. ')')

  for _, itemId in ipairs(scrolls) do
    AddRef(lines, itemId, nil, nil, 1)
  end
end

-- Adds which of the player's characters have an item, and where
local function AddOwners(lines, itemId)
  local owners = ns.Inventory:GetOwners(itemId)

  if #owners == 0 then
    return
  end

  AddHeader(lines, L['Your characters'])

  for _, owner in ipairs(owners) do
    AddText(lines, ClassColored(owner.name, owner.class), ns.Inventory:Describe(owner), 1)
  end
end

local function BuildItemDetails(lines, itemId, wearer, wearerFaction)
  local name, _, _, itemLevel, minLevel, typeName, subTypeName, _, equipLoc, _, sellPrice =
    GetItemInfo(itemId)

  lines[#lines + 1] = {
    text = DB:GetColoredName(itemId),
    icon = DB:GetIcon(itemId),
    ref = itemId,
    header = true,
    static = true,
  }

  if name == nil then
    AddText(lines, GRAY .. L['Loading...'] .. '|r')
  else
    local slot = equipLoc ~= nil and equipLoc ~= '' and _G[equipLoc] or nil
    local kind = typeName or ''

    if subTypeName ~= nil and subTypeName ~= '' and subTypeName ~= typeName then
      kind = kind .. ' / ' .. subTypeName
    end

    AddText(lines, kind, type(slot) == 'string' and slot or nil)

    if (itemLevel or 0) > 0 then
      AddText(lines, (_G.ITEM_LEVEL or 'Item Level %d'):format(itemLevel))
    end
    if (minLevel or 0) > 0 then
      AddText(lines, (_G.ITEM_MIN_LEVEL or 'Requires Level %d'):format(minLevel))
    end

    ns.Scanner:RefreshPrice(itemId)
    AddText(lines, L['Sell price'] .. ':',
            (sellPrice or 0) > 0 and ns.FormatMoney(sellPrice) or GRAY .. L['Cannot be sold'] .. '|r')
  end

  local buyPrice = DB:FormatBuyPrice(itemId)
  if buyPrice ~= nil then
    AddText(lines, L['Buy price'] .. ':', buyPrice)
  end

  AddText(lines, GRAY .. L['Item ID: %d']:format(itemId) .. '|r')

  local taught = DB:GetTaughtSpell(itemId)
  if taught ~= nil then
    local profession, skill = DB:GetSpell(taught)

    AddHeader(lines, L['Teaches'])
    AddRef(lines, DB:GetSpellRef(taught), nil, FormatSkill(profession, skill), 1)
  end

  local createdBy = DB:GetCreatedBy(itemId)
  if createdBy ~= nil then
    AddHeader(lines, L['Created by'])

    for index = 1, #createdBy do
      AddSpell(lines, createdBy[index], ns.Wishlist:Has(itemId))
    end
  end

  AddScrolls(lines, L['May be deciphered into one of'], DB:GetDecipheredInto(itemId))
  AddScrolls(lines, L['May be deciphered from'], DB:GetDecipheredFrom(itemId))
  -- A tier token and the piece it becomes, or a set piece and its upgrade
  AddScrolls(lines, L['Upgraded from'], DB:GetUpgradedFrom(itemId))
  AddScrolls(lines, L['Upgraded with'], DB:GetSealFor(itemId))
  AddScrolls(lines, L['Upgrades into'], DB:GetUpgradedInto(itemId, wearer, wearerFaction))

  local rank, honor = DB:GetSealCost(itemId)
  if rank ~= nil then
    AddText(lines, L['Seal: PvP rank %d, %d Honor']:format(rank, honor))
  end

  local weaponRank = DB:GetWeaponRank(itemId)
  if weaponRank ~= nil then
    AddText(lines, L['PvP rank %d']:format(weaponRank))
  end

  local usedIn = DB:GetUsedIn(itemId)
  if usedIn ~= nil then
    AddHeader(lines, L['Used in'] .. ' (' .. #usedIn .. ') ' .. DB:GetProfessionIcons(usedIn))

    for index = 1, #usedIn do
      local profession, skill = DB:GetSpell(usedIn[index])
      AddRef(lines, DB:GetSpellRef(usedIn[index]), nil, FormatSkill(profession, skill), 1)
    end
  end

  AddOwners(lines, itemId)
  AddQuests(lines, itemId)
  AddGathering(lines, itemId)
  AddObjects(lines, itemId)
  AddSources(lines, itemId)
end

local function BuildSpellDetails(lines, spellId)
  lines[#lines + 1] = {
    text = DB:GetColoredName(-spellId),
    icon = DB:GetIcon(-spellId),
    ref = -spellId,
    header = true,
    static = true,
  }

  AddHeader(lines, L['Created by'])
  AddSpell(lines, spellId)
end

------------------------------------------
-- Filters
------------------------------------------

local QUALITIES = { 0, 1, 2, 3, 4, 5 }
local QUALITY_NAMES = { [0] = 'Poor', 'Common', 'Uncommon', 'Rare', 'Epic', 'Legendary' }
local FILTER_WIDTH = 220

local function QualityName(quality)
  return _G['ITEM_QUALITY' .. quality .. '_DESC'] or QUALITY_NAMES[quality]
end

-- A box for a level, which takes digits only
local function CreateLevelBox(parent, onChange)
  local box = ns.Theme:EditBox(parent)
  box:SetSize(32, 20)
  box:SetAutoFocus(false)
  box:SetNumeric(true)
  box:SetMaxLetters(2)
  box:SetJustifyH('CENTER')
  box:SetScript('OnEnterPressed', box.ClearFocus)
  box:SetScript('OnEscapePressed', box.ClearFocus)
  box:SetScript('OnTextChanged', function(_, isUserInput)
    if isUserInput then
      onChange()
    end
  end)
  return box
end

-- The panel below the filter button: the item qualities to keep, the range
-- of the level required to use an item, and whether the search names a
-- reagent to list what is made with it. The filters hold for every
-- category, until reset or the game is closed.
function UI:_CreateFilterPanel(anchor)
  local panel = ns.Theme:CreateFrame(nil, self.frame)
  panel:SetPoint('TOPRIGHT', anchor, 'BOTTOMRIGHT', 0, -2)
  panel:SetFrameLevel(self.frame:GetFrameLevel() + 20)
  panel:EnableMouse(true)
  panel:Hide()

  ns.Theme:Skin(panel, 'panel')

  local y = -PADDING
  local qualityTitle = panel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  qualityTitle:SetPoint('TOPLEFT', PADDING, y)
  qualityTitle:SetText(L['Quality'])
  y = y - 18

  self.qualityChecks = {}

  for index, quality in ipairs(QUALITIES) do
    local column, row = (index - 1) % 2, math.floor((index - 1) / 2)
    local check = ns.Theme:CheckButton(panel)
    check:SetSize(22, 22)
    check:SetPoint('TOPLEFT', PADDING - 4 + column * 100, y - row * 22)

    local label = check:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
    label:SetPoint('LEFT', check, 'RIGHT', 1, 0)
    label:SetText(ns.QualityColor(quality) .. QualityName(quality) .. '|r')

    check:SetScript('OnClick', function()
      local qualities = self.refine.qualities
      qualities[quality] = not qualities[quality] or nil
      self:_OnFilterChanged(true)
    end)

    self.qualityChecks[quality] = check
  end
  y = y - math.ceil(#QUALITIES / 2) * 22 - 8

  local levelTitle = panel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  levelTitle:SetPoint('TOPLEFT', PADDING, y)
  levelTitle:SetText(L['Required level'])
  y = y - 20

  local function OnLevelChanged()
    self.refine.minLevel = tonumber(self.minLevelBox:GetText())
    self.refine.maxLevel = tonumber(self.maxLevelBox:GetText())
    self:_OnFilterChanged()
  end

  self.minLevelBox = CreateLevelBox(panel, OnLevelChanged)
  self.minLevelBox:SetPoint('TOPLEFT', PADDING + 6, y)

  local dash = panel:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
  dash:SetPoint('LEFT', self.minLevelBox, 'RIGHT', 4, 0)
  dash:SetText('-')

  self.maxLevelBox = CreateLevelBox(panel, OnLevelChanged)
  self.maxLevelBox:SetPoint('LEFT', dash, 'RIGHT', 10, 0)
  y = y - 28

  -- Whether the search names a reagent, to list what is made with it
  local usedInCheck = ns.Theme:CheckButton(panel)
  usedInCheck:SetSize(22, 22)
  usedInCheck:SetPoint('TOPLEFT', PADDING - 4, y)
  usedInCheck.label = usedInCheck:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  usedInCheck.label:SetPoint('LEFT', usedInCheck, 'RIGHT', 1, 0)
  usedInCheck.label:SetText(L['Used in'])
  usedInCheck:SetScript('OnClick', function()
    self.refine.usedIn = not self.refine.usedIn or nil
    self:_OnFilterChanged(true)
  end)
  usedInCheck:SetScript('OnEnter', function()
    GameTooltip:SetOwner(usedInCheck, 'ANCHOR_RIGHT')
    GameTooltip:SetText(L['Used in'])
    GameTooltip:AddLine(L['Lists what is made with the items you search for, e.g. wool cloth.'], 1, 1, 1, true)
    GameTooltip:Show()
  end)
  usedInCheck:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)
  self.usedInCheck = usedInCheck
  y = y - 24

  -- Whether a search looks into the tooltips of items as well as their names
  local textCheck = ns.Theme:CheckButton(panel)
  textCheck:SetSize(22, 22)
  textCheck:SetPoint('TOPLEFT', PADDING - 4, y)
  textCheck.label = textCheck:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  textCheck.label:SetPoint('LEFT', textCheck, 'RIGHT', 1, 0)
  textCheck.label:SetText(L['Search item text'])
  textCheck:SetScript('OnClick', function()
    self.inText = not self.inText
    textCheck:SetChecked(self.inText)
    self:Search()
  end)
  textCheck:SetScript('OnEnter', function()
    GameTooltip:SetOwner(textCheck, 'ANCHOR_RIGHT')
    GameTooltip:SetText(L['Search item text'])
    GameTooltip:AddLine(L['Finds weapons, armor and bags by their tooltips too, e.g. 18 slot or hit 1%.'], 1, 1, 1, true)
    GameTooltip:Show()
  end)
  textCheck:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)
  textCheck:SetChecked(self.inText)
  self.textCheck = textCheck
  y = y - 28

  -- The types of weapons and armor to keep, chosen in a panel of their own
  local typeButton = ns.Theme:Button(panel)
  typeButton:SetSize(FILTER_WIDTH - PADDING * 2, 22)
  typeButton:SetPoint('TOPLEFT', PADDING, y)
  typeButton:SetScript('OnClick', function()
    self:_RefreshTypePanel()
    self.typePanel:SetShown(not self.typePanel:IsShown())
  end)
  typeButton:SetScript('OnEnter', function()
    GameTooltip:SetOwner(typeButton, 'ANCHOR_RIGHT')
    GameTooltip:SetText(L['Item type'])
    GameTooltip:AddLine(L['Keeps the weapons and armor of the types you pick, e.g. daggers or cloth.'], 1, 1, 1, true)
    GameTooltip:Show()
  end)
  typeButton:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)
  self.typeButton = typeButton
  y = y - 28

  local reset = ns.Theme:Button(panel)
  reset:SetSize(90, 22)
  reset:SetPoint('TOPLEFT', PADDING, y)
  reset:SetText(_G.RESET or L['Reset'])
  reset:SetScript('OnClick', function()
    self:ResetFilters()
  end)
  y = y - 22 - PADDING

  panel:SetSize(FILTER_WIDTH, -y)
  panel:SetScript('OnHide', function()
    if self.typePanel ~= nil then
      self.typePanel:Hide()
    end
  end)
  self.filterPanel = panel
  self:_CreateTypePanel(panel)
end

local TYPE_COLUMN = 150

-- The panel beside the filters lists the types of weapons and of armor, each
-- to keep or not. The rows are made once the items are sorted into types.
function UI:_CreateTypePanel(anchor)
  local panel = ns.Theme:CreateFrame(nil, self.frame)
  panel:SetPoint('TOPRIGHT', anchor, 'TOPLEFT', -2, 0)
  panel:SetFrameLevel(self.frame:GetFrameLevel() + 20)
  panel:EnableMouse(true)
  panel:Hide()

  ns.Theme:Skin(panel, 'panel')

  panel.titles, panel.checks = {}, {}
  self.typePanel = panel
end

function UI:_RefreshTypePanel()
  local panel = self.typePanel
  local choices = DB:GetTypeChoices()
  local height = 0

  for column, choice in ipairs(choices) do
    local left = PADDING + (column - 1) * TYPE_COLUMN
    local title = panel.titles[column]

    if title == nil then
      title = panel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
      panel.titles[column] = title
    end

    title:SetPoint('TOPLEFT', left, -PADDING)
    title:SetText(choice.name)

    for index, kind in ipairs(choice.types) do
      local check = panel.checks[kind.key]

      if check == nil then
        check = ns.Theme:CheckButton(panel)
        check:SetSize(22, 22)
        check.label = check:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
        check.label:SetPoint('LEFT', check, 'RIGHT', 1, 0)
        check:SetScript('OnClick', function()
          self.refine.types = self.refine.types or {}
          self.refine.types[kind.key] = not self.refine.types[kind.key] or nil
          self:_OnFilterChanged(true)
        end)
        panel.checks[kind.key] = check
      end

      local top = PADDING + 18 + (index - 1) * 22
      check:SetPoint('TOPLEFT', left - 4, -top)
      check.label:SetText(kind.name)
      check:SetChecked(self.refine.types ~= nil and self.refine.types[kind.key] == true)
      check:Show()
      height = math.max(height, top + 22)
    end
  end

  panel:SetSize(math.max(#choices, 1) * TYPE_COLUMN + PADDING, height + PADDING)
end

-- Searches again for a changed filter, at once or once the typing pauses
function UI:_OnFilterChanged(isNow)
  self:_RefreshFilterButton()

  if isNow then
    self:Search()
  else
    self.searchAt = GetTime() + 0.3
  end
end

function UI:_RefreshFilterButton()
  local count = DB:CountRefinement(self.refine)
  local text = _G.FILTER or L['Filter']

  if count > 0 then
    text = text .. ' (' .. count .. ')'
  end

  self.filterButton:SetText(text)

  for quality, check in pairs(self.qualityChecks) do
    check:SetChecked(self.refine.qualities[quality] == true)
  end

  self.usedInCheck:SetChecked(self.refine.usedIn == true)

  local typeCount = 0
  for _ in pairs(self.refine.types or {}) do
    typeCount = typeCount + 1
  end
  self.typeButton:SetText(L['Item type'] .. (typeCount > 0 and ' (' .. typeCount .. ')' or ''))

  if self.typePanel ~= nil and self.typePanel:IsShown() then
    self:_RefreshTypePanel()
  end
end

-- Returns whether the results depend on details an older database may still
-- be loading: a range of levels, or an order by levels or bag slots
function UI:_NeedsDetails()
  local order = self:_GetOrder()
  return self.refine.minLevel ~= nil or self.refine.maxLevel ~= nil or
           order == 'level' or order == 'itemLevel' or order == 'slots' or
           (self.inText and ns.Trim(self.editBox:GetText()) ~= '')
end

-- Clears the item qualities and levels the results are narrowed to
function UI:ResetFilters()
  self.refine = { qualities = {}, types = {} }

  if self.frame == nil then
    return
  end

  self.minLevelBox:SetText('')
  self.maxLevelBox:SetText('')
  self:_RefreshFilterButton()
  self:Search()
end

------------------------------------------
-- Order
------------------------------------------

local SORT_WIDTH, SORT_ROWS = 170, 8
local ARROW_UP = 'Interface\\Buttons\\Arrow-Up-Up'
local ARROW_DOWN = 'Interface\\Buttons\\Arrow-Down-Up'

-- The name of a category's own order: names, or the order a list keeps
local function DefaultOrderText(filter)
  if filter ~= nil and (filter.prof ~= nil or filter.gather ~= nil) then
    return L['Skill']
  elseif filter ~= nil and filter.npc ~= nil then
    return L['Most notable']
  elseif filter ~= nil and filter.wishlist then
    return L['Recently added']
  elseif filter ~= nil and filter.tier ~= nil then
    return L['Slot']
  elseif filter ~= nil and (filter.raid ~= nil or filter.dungeon ~= nil) then
    return L['Boss']
  elseif filter ~= nil and filter.camp then
    return L['Profession']
  elseif filter ~= nil and filter.pvp ~= nil then
    return L['Section']
  end

  return L['Name']
end

-- Returns the orders the selected category offers, its own first (key nil)
function UI:_GetOrders()
  local filter = self.filter
  local orders = { { text = DefaultOrderText(filter) } }

  if filter ~= nil and (filter.prof ~= nil or filter.gather ~= nil or filter.npc ~= nil or filter.wishlist or filter.tier ~= nil or
                         filter.raid ~= nil or filter.dungeon ~= nil or filter.pvp ~= nil or filter.camp) then
    orders[#orders + 1] = { key = 'name', text = L['Name'] }
  end

  orders[#orders + 1] = { key = 'quality', text = L['Quality'] }
  orders[#orders + 1] = { key = 'level', text = L['Required level'] }
  orders[#orders + 1] = { key = 'itemLevel', text = L['Item level'] }
  orders[#orders + 1] = { key = 'price', text = L['Sell price'] }

  -- Bags and quivers
  if filter ~= nil and (filter.class == 1 or filter.class == 11) then
    orders[#orders + 1] = { key = 'slots', text = L['Bag slots'] }
  end

  return orders
end

-- Returns the order chosen, or nil for the category's own, and its name
function UI:_GetOrder()
  for _, order in ipairs(self:_GetOrders()) do
    if order.key == self.order then
      return order.key, order.text
    end
  end

  -- The category does not offer it, e.g. bag slots for weapons
  return nil, DefaultOrderText(self.filter)
end

-- The panel below the order button lists the orders, picking the chosen one
-- again reverses it
function UI:_CreateSortPanel(anchor)
  local panel = ns.Theme:CreateFrame(nil, self.frame)
  panel:SetPoint('TOPRIGHT', anchor, 'BOTTOMRIGHT', 0, -2)
  panel:SetFrameLevel(self.frame:GetFrameLevel() + 20)
  panel:EnableMouse(true)
  panel:Hide()

  ns.Theme:Skin(panel, 'panel')

  self.sortRows = {}

  for index = 1, SORT_ROWS do
    local row = CreateFrame('Button', nil, panel)
    row:SetSize(SORT_WIDTH - PADDING * 2, ROW_HEIGHT)
    row:SetPoint('TOPLEFT', PADDING, -PADDING - (index - 1) * ROW_HEIGHT)
    ns.Theme:Highlight(row)

    row.label = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
    row.label:SetPoint('LEFT', 4, 0)
    row.arrow = row:CreateTexture(nil, 'OVERLAY')
    row.arrow:SetSize(12, 12)
    row.arrow:SetPoint('RIGHT', -4, 0)

    row:SetScript('OnClick', function()
      self:SetOrder(row.key)
      panel:Hide()
    end)

    self.sortRows[index] = row
  end

  self.sortHint = panel:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  self.sortHint:SetWidth(SORT_WIDTH - PADDING * 2)
  self.sortHint:SetJustifyH('LEFT')
  self.sortHint:SetText(L['Pick it again to reverse the order.'])

  self.sortPanel = panel
end

function UI:_RefreshSortPanel()
  local orders = self:_GetOrders()
  local current = self:_GetOrder()

  for index, row in ipairs(self.sortRows) do
    local order = orders[index]

    if order == nil then
      row:Hide()
    else
      local isCurrent = order.key == current
      row.key = order.key
      row.label:SetText((isCurrent and GOLD or '') .. order.text .. (isCurrent and '|r' or ''))
      row.arrow:SetTexture(self.descending and ARROW_DOWN or ARROW_UP)
      row.arrow:SetShown(isCurrent and order.key ~= nil)
      row:Show()
    end
  end

  self.sortHint:SetPoint('TOPLEFT', PADDING + 4, -PADDING - #orders * ROW_HEIGHT - 4)
  self.sortPanel:SetSize(SORT_WIDTH, PADDING * 2 + #orders * ROW_HEIGHT + 30)
end

function UI:_RefreshSortButton()
  local key, text = self:_GetOrder()

  self.sortButton:SetText((_G.SORT or L['Sort']) .. ': ' .. text)
  self.sortButton.arrow:SetTexture(self.descending and ARROW_DOWN or ARROW_UP)
  self.sortButton.arrow:SetShown(key ~= nil)
end

------------------------------------------
-- Tier sets
------------------------------------------

local SET_WIDTH = 236
local TIER_WIDTH = 66
local CLASS_WIDTH = 104

-- A line of text to click, gold or highlighted while chosen
local function CreateChoice(parent, width, onClick)
  local choice = CreateFrame('Button', nil, parent)
  choice:SetSize(width, ROW_HEIGHT)
  ns.Theme:Highlight(choice)
  choice.label = choice:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  choice.label:SetPoint('LEFT', 4, 0)
  choice:SetScript('OnClick', function()
    onClick(choice)
  end)
  return choice
end

local FACTIONS = { 'A', 'H' }

local function FactionName(faction)
  if faction == 'A' then
    return _G.FACTION_ALLIANCE or L['Alliance']
  end

  return _G.FACTION_HORDE or L['Horde']
end

-- The faction of the player, 'A' or 'H'
local function PlayerFaction()
  return UnitFactionGroup('player') == 'Alliance' and 'A' or 'H'
end

-- The panel below the tier sets button: a tier, the faction of the PvP sets,
-- and the class whose sets are listed or every class
function UI:_CreateSetPanel(anchor)
  local panel = ns.Theme:CreateFrame(nil, self.frame)
  panel:SetPoint('TOPRIGHT', anchor, 'BOTTOMRIGHT', 0, -2)
  panel:SetFrameLevel(self.frame:GetFrameLevel() + 20)
  panel:EnableMouse(true)
  panel:Hide()

  ns.Theme:Skin(panel, 'panel')

  local y = -PADDING
  local tierTitle = panel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  tierTitle:SetPoint('TOPLEFT', PADDING, y)
  tierTitle:SetText(L['Tier'])
  y = y - 18

  self.tierChoices = {}
  local tiers = DB:GetTiers()

  -- Three raid and dungeon tiers a row, then the PvP ones two a row
  local column, columns = 0, 3

  for index, name in ipairs(tiers) do
    local isPvp = DB:IsPvpTier(index)

    if isPvp and columns == 3 then
      columns = 2
      if column > 0 then
        column, y = 0, y - ROW_HEIGHT
      end
    end

    local width = isPvp and CLASS_WIDTH or TIER_WIDTH
    local choice = CreateChoice(panel, width, function()
      self:ShowTier(index)
    end)
    choice:SetPoint('TOPLEFT', PADDING + column * (width + (isPvp and 4 or 2)), y)
    choice.name = L[name]
    self.tierChoices[index] = choice

    column = column + 1
    if column == columns then
      column, y = 0, y - ROW_HEIGHT
    end
  end
  if column > 0 then
    y = y - ROW_HEIGHT
  end
  y = y - 8

  local factionTitle = panel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  factionTitle:SetPoint('TOPLEFT', PADDING, y)
  factionTitle:SetText(L['Faction (PvP sets)'])
  y = y - 18

  self.factionChoices = {}

  for index, faction in ipairs(FACTIONS) do
    local choice = CreateChoice(panel, CLASS_WIDTH, function()
      self:ShowTier(nil, nil, faction)
    end)
    choice:SetPoint('TOPLEFT', PADDING + (index - 1) * (CLASS_WIDTH + 4), y)
    choice.faction = faction
    self.factionChoices[index] = choice
  end
  y = y - ROW_HEIGHT - 8

  local classTitle = panel:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  classTitle:SetPoint('TOPLEFT', PADDING, y)
  classTitle:SetText(_G.CLASS or L['Class'])
  y = y - 18

  -- Every class first, then each in the order of the tiers
  local classes = { false }
  for _, set in ipairs(DB:GetTierSets(1)) do
    classes[#classes + 1] = set.class
  end
  table.sort(classes, function(a, b)
    if a == false or b == false then
      return a == false and b ~= false
    end

    return ClassName(a) < ClassName(b)
  end)

  self.classChoices = {}

  for index, class in ipairs(classes) do
    local column, row = (index - 1) % 2, math.floor((index - 1) / 2)
    local choice = CreateChoice(panel, CLASS_WIDTH, function()
      self:ShowTier(nil, class)
    end)
    choice:SetPoint('TOPLEFT', PADDING + column * (CLASS_WIDTH + 4), y - row * ROW_HEIGHT)
    choice.class = class
    choice.label:SetText(class and ClassColored(ClassName(class), class) or L['All classes'])
    self.classChoices[index] = choice
  end
  y = y - math.ceil(#classes / 2) * ROW_HEIGHT - PADDING

  panel:SetSize(SET_WIDTH, -y)
  self.setPanel = panel
end

function UI:_RefreshSetPanel()
  local filter = self.filter or {}

  for index, choice in ipairs(self.tierChoices) do
    local isChosen = filter.tier == index
    choice.label:SetText((isChosen and GOLD or '') .. choice.name .. (isChosen and '|r' or ''))

    if isChosen then
      choice:LockHighlight()
    else
      choice:UnlockHighlight()
    end
  end

  for _, choice in ipairs(self.classChoices) do
    if (choice.class or nil) == filter.class then
      choice:LockHighlight()
    else
      choice:UnlockHighlight()
    end
  end

  -- The faction only matters to PvP sets
  local isPvp = filter.tier ~= nil and DB:IsPvpTier(filter.tier)

  for _, choice in ipairs(self.factionChoices) do
    local isChosen = isPvp and choice.faction == filter.faction
    choice.label:SetText((isPvp and '' or GRAY) .. FactionName(choice.faction) .. (isPvp and '' or '|r'))

    if isChosen then
      choice:LockHighlight()
    else
      choice:UnlockHighlight()
    end
  end
end

-- Opens the window on the sets of a tier, of a class or, with false, of
-- every class, and of a faction ('A' or 'H') for PvP sets. Without them, the
-- tier, class and faction last shown, at first the latest raid tier and the
-- player's class and faction.
function UI:ShowTier(tier, class, faction)
  self:Show()

  local last = self.lastTier or
                 { tier = DB:GetLatestTier(), class = select(2, UnitClass('player')), faction = PlayerFaction() }
  tier = tier or last.tier
  faction = faction or last.faction
  if class == nil then
    class = last.class
  end
  class = class or nil

  self.lastTier = { tier = tier, class = class or false, faction = faction }
  self.selectedNode = 'tier'
  self.filter = { tier = tier, class = class, faction = faction }
  self.selected = nil
  self.history = {}
  self.editBox:SetText('')
  self:Search()
  self:_RefreshTree()
  self:_RefreshDetails()
  self:_RefreshSetPanel()
end

-- Orders the results by a key, or by the category's own order with nil. The
-- order chosen holds as well, reversed. Names go A to Z and numbers from the
-- highest at first.
function UI:SetOrder(key)
  if key ~= nil and key == self.order then
    self.descending = not self.descending
  else
    self.order = key
    self.descending = key ~= nil and key ~= 'name'
  end

  if self.frame ~= nil then
    self:_RefreshSortButton()
    self:Search()
  end
end

------------------------------------------
-- Window
------------------------------------------

function UI:_Create()
  local frame = ns.Theme:CreateFrame('ItemInfoFrame', UIParent)
  self.frame = frame

  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint('CENTER')
  frame:SetFrameStrata('HIGH')
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag('LeftButton')
  frame:SetScript('OnDragStart', frame.StartMoving)
  frame:SetScript('OnDragStop', frame.StopMovingOrSizing)
  frame:Hide()

  ns.Theme:Skin(frame, 'window')

  -- Escape closes the window
  table.insert(UISpecialFrames, 'ItemInfoFrame')

  local logo = frame:CreateTexture(nil, 'ARTWORK')
  logo:SetTexture(ns.LOGO)
  logo:SetSize(26, 26)
  logo:SetPoint('TOPLEFT', PADDING - 2, -PADDING + 5)

  local title = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
  title:SetPoint('LEFT', logo, 'RIGHT', 4, 0)
  title:SetText('ItemInfo')
  ns.Theme:OwnTitle(title)
  ns.Theme:OwnTitle(logo)

  local close = ns.Theme:CloseButton(frame)
  ns.Theme:PlaceClose(frame, close)

  -- Lists the pieces of the tier sets, rather than searching them one by one
  local setsButton = ns.Theme:Button(frame)
  setsButton:SetSize(110, 22)
  setsButton:SetPoint('TOPRIGHT', -34, -7)
  setsButton:SetText(L['Tier sets'])
  setsButton:SetScript('OnClick', function()
    self.filterPanel:Hide()
    self.sortPanel:Hide()

    if self.setPanel:IsShown() then
      self.setPanel:Hide()
    else
      if self.selectedNode ~= 'tier' then
        self:ShowTier()
      end

      self:_RefreshSetPanel()
      self.setPanel:Show()
    end
  end)
  self.setsButton = setsButton

  -- Search bar
  local left = PADDING + TREE_WIDTH + PADDING

  local back = ns.Theme:Button(frame)
  back:SetSize(70, 22)
  back:SetPoint('TOPLEFT', left, -34)
  back:SetText(_G.BACK or L['Back'])
  back:SetScript('OnClick', function()
    self:Back()
  end)
  self.backButton = back

  local search = ns.Theme:Button(frame)
  search:SetSize(90, 22)
  search:SetPoint('TOPRIGHT', -PADDING, -34)
  search:SetText(_G.SEARCH or L['Search'])
  search:SetScript('OnClick', function()
    self:Search()
  end)

  local filterButton = ns.Theme:Button(frame)
  filterButton:SetSize(90, 22)
  filterButton:SetPoint('RIGHT', search, 'LEFT', -6, 0)
  filterButton:SetScript('OnClick', function()
    self.sortPanel:Hide()
    self.setPanel:Hide()
    self.filterPanel:SetShown(not self.filterPanel:IsShown())
  end)
  self.filterButton = filterButton

  local sortButton = ns.Theme:Button(frame)
  sortButton:SetSize(160, 22)
  sortButton:SetPoint('RIGHT', filterButton, 'LEFT', -6, 0)
  sortButton:SetScript('OnClick', function()
    self.filterPanel:Hide()
    self.setPanel:Hide()

    if self.sortPanel:IsShown() then
      self.sortPanel:Hide()
    else
      self:_RefreshSortPanel()
      self.sortPanel:Show()
    end
  end)
  sortButton.arrow = sortButton:CreateTexture(nil, 'OVERLAY')
  sortButton.arrow:SetSize(12, 12)
  sortButton.arrow:SetPoint('RIGHT', -8, 0)
  self.sortButton = sortButton

  local editBox = ns.Theme:EditBox(frame)
  editBox:SetHeight(22)
  editBox:SetPoint('LEFT', back, 'RIGHT', 12, 0)
  editBox:SetPoint('RIGHT', sortButton, 'LEFT', -6, 0)
  editBox:SetAutoFocus(false)
  editBox:SetMaxLetters(60)
  editBox:SetScript('OnEnterPressed', function()
    self:Search()
    editBox:ClearFocus()
  end)
  editBox:SetScript('OnEscapePressed', editBox.ClearFocus)
  editBox:SetScript('OnTextChanged', function(_, isUserInput)
    -- The search follows the typing, after a short pause
    if isUserInput then
      self.searchAt = GetTime() + 0.3
    end
  end)
  self.editBox = editBox

  -- Lists
  local listHeight = math.floor((HEIGHT - TOP - BOTTOM) / ROW_HEIGHT) * ROW_HEIGHT
  local treeHeight = math.floor((HEIGHT - 34 - BOTTOM) / ROW_HEIGHT) * ROW_HEIGHT

  self.tree = List.New(frame, TREE_WIDTH, treeHeight, ROW_HEIGHT, function(entry)
    self:_OnTreeClick(entry)
  end)
  self.tree.frame:SetPoint('TOPLEFT', PADDING, -34)

  self.results = List.New(frame, RESULTS_WIDTH, listHeight, ROW_HEIGHT, function(entry)
    self:Select(entry.ref)
  end)
  self.results.frame:SetPoint('TOPLEFT', left, -TOP)

  local detailsWidth = WIDTH - left - RESULTS_WIDTH - PADDING * 2
  self.detailsWidth = detailsWidth

  -- Measures the name of the item shown, in the font of its row
  self.measure = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  self.measure:Hide()
  self.details = List.New(frame, detailsWidth, listHeight, ROW_HEIGHT, function(entry)
    self:Select(entry.ref)
  end)
  self.details.frame:SetPoint('TOPLEFT', left + RESULTS_WIDTH + PADDING, -TOP)

  -- Adds the item shown in the details to the wishlist, or removes it
  local star = CreateFrame('Button', nil, self.details.frame)
  star:SetSize(ROW_HEIGHT, ROW_HEIGHT)
  star:SetPoint('TOPRIGHT', -12, 0)
  star:SetFrameLevel(self.details.frame:GetFrameLevel() + 5)
  star.icon = star:CreateTexture(nil, 'OVERLAY')
  star.icon:SetSize(ROW_HEIGHT - 2, ROW_HEIGHT - 2)
  star.icon:SetPoint('RIGHT')
  star.icon:SetTexture(STAR_TEXTURE)
  -- A star alone is easily missed, the label tells what it does
  star.label = star:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
  star.label:SetPoint('RIGHT', star.icon, 'LEFT', -3, 0)
  star:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
  star:SetScript('OnClick', function()
    if self.selected ~= nil and self.selected > 0 then
      ns.Wishlist:Toggle(self.selected)
      self:OnWishlistChanged()
    end
  end)
  star:SetScript('OnEnter', function()
    GameTooltip:SetOwner(star, 'ANCHOR_RIGHT')
    GameTooltip:SetText(ns.Wishlist:Has(self.selected or 0) and L['Remove from wishlist'] or L['Add to wishlist'])
    GameTooltip:Show()
  end)
  star:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)
  star:Hide()
  self.starButton = star

  -- Puts the item shown in the details beside others, or takes it out
  local compare = CreateFrame('Button', nil, self.details.frame)
  compare:SetSize(ROW_HEIGHT, ROW_HEIGHT)
  compare:SetPoint('RIGHT', star, 'LEFT', -8, 0)
  compare:SetFrameLevel(self.details.frame:GetFrameLevel() + 5)
  compare.icon = compare:CreateTexture(nil, 'OVERLAY')
  compare.icon:SetSize(ROW_HEIGHT - 4, ROW_HEIGHT - 4)
  compare.icon:SetPoint('RIGHT')
  compare.label = compare:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
  compare.label:SetPoint('RIGHT', compare.icon, 'LEFT', -3, 0)
  compare:SetHighlightTexture('Interface\\Buttons\\UI-Common-MouseHilight', 'ADD')
  compare:SetScript('OnClick', function()
    if self.selected ~= nil and self.selected > 0 then
      ns.Compare:Toggle(self.selected)
    end
  end)
  compare:SetScript('OnEnter', function()
    local isIn = ns.Compare:Has(self.selected or 0)
    GameTooltip:SetOwner(compare, 'ANCHOR_RIGHT')
    GameTooltip:SetText(isIn and L['Remove from compare'] or L['Add to compare'])
    if ns.Compare:GetCount() > 0 then
      GameTooltip:AddLine(L['%d items to compare']:format(ns.Compare:GetCount()), 1, 1, 1)
    end
    local hint = ns.Lookup:GetCompareHint()
    if hint ~= nil then
      GameTooltip:AddLine(GRAY .. hint .. '|r')
    end
    GameTooltip:Show()
  end)
  compare:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)
  compare:Hide()
  self.compareButton = compare

  local status = frame:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  status:SetPoint('BOTTOMLEFT', left, PADDING)
  status:SetPoint('BOTTOMRIGHT', -PADDING - 12, PADDING)
  status:SetJustifyH('LEFT')
  self.status = status

  self:_CreateResizeGrips()

  -- State
  self.refine = self.refine or { qualities = {} }
  if self.inText == nil then
    self.inText = true
  end
  self:_CreateFilterPanel(filterButton)
  self:_RefreshFilterButton()
  self:_CreateSortPanel(sortButton)
  self:_CreateSetPanel(setsButton)
  self:_RefreshSortButton()
  self.expanded = { professions = true }
  self.selectedNode = 'all'
  self.filter = nil
  self.resultRefs = {}
  self.detailLines = {}
  self.history = {}

  frame:SetScript('OnShow', function()
    self:_RefreshTree()
    self:_RefreshStatus()
  end)

  frame:SetScript('OnUpdate', function(_, elapsed)
    self:_OnUpdate(elapsed)
  end)

  -- Names and details arrive from the server as they're asked for
  ns.On('GET_ITEM_INFO_RECEIVED', function()
    self.isDirty = true
  end)

  -- The wishlist puts the zone the player is in first
  ns.On('ZONE_CHANGED_NEW_AREA', function()
    if frame:IsShown() and self.filter ~= nil and self.filter.wishlist then
      self:Search(true)
    end
  end)

  self:_RefreshTree()
  self:_RefreshResults()
  self:_RefreshDetails()

  -- Scales the window and gives it the size picked before
  ns.Window:Register(frame, function()
    self:_ApplySize()
  end)
end

------------------------------------------
-- Size
------------------------------------------

-- Returns the smallest and largest size of the window on this screen
local function SizeBounds()
  local screenWidth, screenHeight = ns.Window:GetScreenSize()
  return MIN_WIDTH, MIN_HEIGHT, math.max(MIN_WIDTH, screenWidth), math.max(MIN_HEIGHT, screenHeight)
end

-- Fits the lists to a size of the window: the details take the added width,
-- and every list the added height
function UI:_Layout(width, height)
  local listHeight = math.floor((height - TOP - BOTTOM) / ROW_HEIGHT) * ROW_HEIGHT
  local treeHeight = math.floor((height - 34 - BOTTOM) / ROW_HEIGHT) * ROW_HEIGHT

  self.detailsWidth = width - (PADDING + TREE_WIDTH + PADDING) - RESULTS_WIDTH - PADDING * 2

  self.tree:SetSize(TREE_WIDTH, treeHeight)
  self.results:SetSize(RESULTS_WIDTH, listHeight)
  self.details:SetSize(self.detailsWidth, listHeight)

  -- The room beside the name of the item may have changed
  self:_RefreshDetails(true)
end

-- Sets the saved size, or the default one, as far as it fits on the screen
function UI:_ApplySize()
  local minWidth, minHeight, maxWidth, maxHeight = SizeBounds()
  local width, height = ns.Window:GetSavedSize()

  width = math.max(minWidth, math.min(width or WIDTH, maxWidth))
  height = math.max(minHeight, math.min(height or HEIGHT, maxHeight))

  if self.frame.SetResizeBounds then
    self.frame:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
  elseif self.frame.SetMinResize then
    self.frame:SetMinResize(minWidth, minHeight)
    self.frame:SetMaxResize(maxWidth, maxHeight)
  end

  self.frame:SetSize(width, height)
  self:_Layout(width, height)
end

-- The grips at the bottom corners, dragged to resize the window
function UI:_CreateResizeGrips()
  local frame = self.frame
  frame:SetResizable(true)

  local isSizing = false

  local function Stop()
    if isSizing then
      isSizing = false
      frame:StopMovingOrSizing()
      ns.Window:SaveSize(frame:GetWidth(), frame:GetHeight())
    end
  end

  local function CreateGrip(corner, x, isMirrored)
    local grip = CreateFrame('Button', nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint(corner, x, 3)
    ns.Theme:Raise(frame, grip)
    grip:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up')
    grip:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight')
    grip:SetPushedTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down')

    -- The game's grip is drawn for the bottom right corner, mirror it for the
    -- left one
    if isMirrored then
      for _, getter in ipairs({ 'GetNormalTexture', 'GetHighlightTexture', 'GetPushedTexture' }) do
        local texture = grip[getter](grip)
        if texture ~= nil then
          texture:SetTexCoord(1, 0, 0, 1)
        end
      end
    end

    grip:SetScript('OnMouseDown', function(_, button)
      if button == 'LeftButton' then
        isSizing = true
        frame:StartSizing(corner)
      end
    end)
    grip:SetScript('OnMouseUp', Stop)
    -- Escape may close the window with the button still held
    grip:SetScript('OnHide', Stop)

    return grip
  end

  self.resizeGrips = { CreateGrip('BOTTOMLEFT', 3, true), CreateGrip('BOTTOMRIGHT', -3, false) }

  frame:SetScript('OnSizeChanged', function(_, width, height)
    if isSizing then
      self:_Layout(width, height)
    end
  end)
end

function UI:_OnUpdate(elapsed)
  if self.searchAt ~= nil and GetTime() >= self.searchAt then
    self:Search()
  end

  self.elapsed = (self.elapsed or 0) + elapsed
  if self.elapsed < 0.5 then
    return
  end
  self.elapsed = 0

  if self.isDirty then
    self.isDirty = false
    self.results:Refresh()
    self:_RefreshDetails(true)
  end

  if Scanner:IsScanning() or self.wasScanning then
    self.wasScanning = Scanner:IsScanning()
    self:_RefreshTree()
    self:_RefreshStatus()
  end

  -- Items join a level filter as their levels arrive, every few seconds
  -- A backfill of items the client has may finish between two of these
  local isBackfilling = Scanner:IsBackfilling() and self:_NeedsDetails()
  local finished = Scanner:CountFinishedBackfills()
  local hasFinished = finished ~= self.backfillsSeen and self:_NeedsDetails()
  self.backfillsSeen = finished

  if isBackfilling or self.wasBackfilling or hasFinished then
    self.wasBackfilling = isBackfilling
    self.backfillTicks = (self.backfillTicks or 0) + 1

    if not isBackfilling or self.backfillTicks % 10 == 0 then
      self:Search(true)
    else
      self:_RefreshStatus()
    end
  end
end

------------------------------------------
-- Category tree
------------------------------------------

local ICONS = 'Interface\\Icons\\'

-- The icons of the item classes in the menu, by class ID
local CLASS_ICONS = {
  [0] = 'INV_Potion_54', [1] = 'INV_Misc_Bag_10', [2] = 'INV_Sword_04', [3] = 'INV_Misc_Gem_Ruby_01',
  [4] = 'INV_Chest_Chain', [5] = 'INV_Misc_Dust_01', [6] = 'INV_Ammo_Arrow_01', [7] = 'INV_Fabric_Silk_01',
  [9] = 'INV_Scroll_03', [11] = 'INV_Misc_Quiver_07', [12] = 'INV_Misc_Note_01', [13] = 'INV_Misc_Key_04',
  [15] = 'INV_Misc_Gear_01', [18] = 'INV_Misc_Coin_01',
}

local function ClassIcon(id)
  return ICONS .. (CLASS_ICONS[id] or 'INV_Misc_QuestionMark')
end

local function FactionIcon(faction)
  return ICONS .. (faction:find('Horde') and 'INV_BannerPVP_01' or 'INV_BannerPVP_02')
end

local function ByName(a, b)
  return a.name < b.name
end

function UI:_RefreshTree()
  local nodes = {}
  local classes = {}

  for _, class in pairs(DB:GetCategories()) do
    classes[#classes + 1] = class
  end
  table.sort(classes, ByName)

  nodes[#nodes + 1] = {
    key = 'all',
    text = L['All items'],
    icon = ICONS .. 'INV_Misc_Book_09',
    right = Scanner:GetItemCount(),
  }
  nodes[#nodes + 1] = {
    key = 'wishlist',
    text = L['Wishlist'],
    icon = STAR_TEXTURE,
    right = ns.Wishlist:GetCount(),
    filter = { wishlist = true },
  }

  nodes[#nodes + 1] = {
    key = 'shopping',
    text = L['Shopping list'],
    icon = ICONS .. 'INV_Misc_Bag_08',
    right = ns.Shopping:GetCount(),
    action = function()
      ns.ShoppingFrame:Toggle()
    end,
  }

  if IsInGuild() then
    nodes[#nodes + 1] = {
      key = 'guild',
      text = L['Guild professions'],
      icon = ICONS .. 'INV_Misc_Note_01',
      action = function()
        ns.GuildFrame:Toggle()
      end,
    }
    nodes[#nodes + 1] = {
      key = 'guildWishlists',
      text = L['Guild wishlists'],
      icon = STAR_TEXTURE,
      action = function()
        ns.GuildWishlistFrame:Toggle()
      end,
    }
  end

  local owned = ns.Inventory:GetItems()
  nodes[#nodes + 1] = {
    key = 'owned',
    text = L['Character items'],
    icon = ICONS .. 'INV_Box_01',
    right = #owned,
    filter = { owned = true },
  }

  -- The creature whose drops are listed, until another category is picked
  if self.selectedNode == 'npc' and self.filter ~= nil and self.filter.npc ~= nil then
    nodes[#nodes + 1] = { key = 'npc', text = self.creatureName, filter = self.filter, indent = 1 }
  end

  -- The tier sets listed, likewise
  if self.selectedNode == 'tier' and self.filter ~= nil and self.filter.tier ~= nil then
    local text = L['Tier sets'] .. ': ' .. L[DB:GetTiers()[self.filter.tier]]
    if DB:IsPvpTier(self.filter.tier) then
      text = text .. ', ' .. FactionName(self.filter.faction)
    end
    if self.filter.class ~= nil then
      text = text .. ', ' .. ClassColored(ClassName(self.filter.class), self.filter.class)
    end

    nodes[#nodes + 1] = { key = 'tier', text = text, filter = self.filter, indent = 1 }
  end

  nodes[#nodes + 1] = { key = 'separatorItems', text = L['Items'], separator = true, static = true }

  for _, class in ipairs(classes) do
    local subs = {}
    for _, sub in pairs(class.subs) do
      subs[#subs + 1] = sub
    end
    table.sort(subs, ByName)

    local key = 'class' .. class.id
    local isExpandable = #subs > 1

    nodes[#nodes + 1] = {
      key = key,
      text = class.name,
      icon = ClassIcon(class.id),
      right = class.count,
      filter = { class = class.id },
      expandable = isExpandable,
    }

    if isExpandable and self.expanded[key] then
      for _, sub in ipairs(subs) do
        nodes[#nodes + 1] = {
          key = key .. ':' .. sub.id,
          text = sub.name,
          right = sub.count,
          indent = 2,
          filter = { class = class.id, sub = sub.id },
        }
      end
    end
  end

  nodes[#nodes + 1] = { key = 'separatorLoot', text = L['Loot'], separator = true, static = true }
  nodes[#nodes + 1] = { key = 'raids', text = L['Raids'], icon = ICONS .. 'INV_Misc_Head_Dragon_01', expandable = true }

  if self.expanded.raids then
    for index, raid in ipairs(DB:GetRaids()) do
      nodes[#nodes + 1] = {
        key = 'raid' .. index,
        text = L[raid],
        indent = 2,
        filter = { raid = index },
      }
    end
  end

  nodes[#nodes + 1] = { key = 'dungeons', text = L['Dungeons'], icon = ICONS .. 'INV_Misc_Key_03', expandable = true }

  if self.expanded.dungeons then
    for index, dungeon in ipairs(DB:GetDungeons()) do
      nodes[#nodes + 1] = {
        key = 'dungeon' .. index,
        text = L[dungeon],
        indent = 2,
        filter = { dungeon = index },
      }
    end
  end

  -- The honor gear of each faction, a class under it, and then what the
  -- battleground factions sell for reputation, a battleground under it
  local classNames = DB:GetPvpWearers()
  table.sort(classNames, function(a, b)
    return ClassName(a) < ClassName(b)
  end)

  local honor, reputation = {}, {}

  for index, faction in ipairs(DB:GetPvpFactions()) do
    local battlegrounds = DB:GetPvpBattlegrounds(index)
    local children = {}

    if #battlegrounds == 0 then
      for _, class in ipairs(classNames) do
        children[#children + 1] = {
          key = class,
          text = ClassColored(ClassName(class), class),
          filter = { pvp = index, wearer = class },
        }
      end
    else
      for _, battleground in ipairs(battlegrounds) do
        children[#children + 1] = {
          key = battleground.factionId,
          text = L[battleground.name],
          filter = { pvp = index, battleground = battleground.factionId },
        }
      end
    end

    local list = #battlegrounds == 0 and honor or reputation
    list[#list + 1] = {
      key = 'pvp' .. index,
      text = L[(faction:gsub(' reputation$', ''))],
      filter = { pvp = index },
      icon = FactionIcon(faction),
      children = children,
    }
  end

  for _, heading in ipairs({ { 'separatorPvp', L['PvP gear'], honor },
                             { 'separatorReputation', L['PvP reputation'], reputation } }) do
    nodes[#nodes + 1] = { key = heading[1], text = heading[2], separator = true, static = true }

    for _, group in ipairs(heading[3]) do
      nodes[#nodes + 1] = {
        key = group.key,
        text = group.text,
        icon = group.icon,
        filter = group.filter,
        expandable = true,
      }

      for _, child in ipairs(self.expanded[group.key] and group.children or {}) do
        nodes[#nodes + 1] = {
          key = group.key .. '-' .. child.key,
          text = child.text,
          indent = 2,
          filter = child.filter,
        }
      end
    end
  end

  nodes[#nodes + 1] = { key = 'separatorCrafting', text = L['Crafting'], separator = true, static = true }
  nodes[#nodes + 1] = {
    key = 'professions',
    text = _G.TRADE_SKILLS or L['Professions'],
    icon = ICONS .. 'Trade_BlackSmithing',
    expandable = true,
  }

  if self.expanded.professions then
    for _, profession in ipairs(DB:GetProfessions()) do
      nodes[#nodes + 1] = {
        key = 'prof' .. profession,
        text = DB:GetProfessionName(profession),
        icon = DB:GetProfessionIcon(profession),
        indent = 1,
        filter = { prof = profession },
      }
    end
  end

  nodes[#nodes + 1] = { key = 'separatorGathering', text = L['Gathering'], separator = true, static = true }

  for _, profession in ipairs({ DB.HERBALISM, DB.MINING }) do
    nodes[#nodes + 1] = {
      key = 'gather' .. profession,
      text = DB:GetProfessionName(profession),
      icon = DB:GetProfessionIcon(profession),
      filter = { gather = profession },
    }
  end

  nodes[#nodes + 1] = { key = 'separatorCamping', text = L['Camping'], separator = true, static = true }
  nodes[#nodes + 1] = { key = 'camping', text = L['Camping'], icon = ICONS .. 'INV_Misc_Fish_02', filter = { camp = true } }

  for _, node in ipairs(nodes) do
    if node.expandable then
      node.text = (self.expanded[node.key] and '- ' or '+ ') .. node.text
    end

    node.selected = node.key == self.selectedNode
  end

  self.nodes = nodes
  self.tree:SetSource(#nodes, function(index)
    return nodes[index]
  end, true)
end

function UI:_OnTreeClick(node)
  -- A node that opens something else leaves the category as it is
  if node.action ~= nil then
    node.action()
    return
  end

  if node.expandable then
    -- A click on the selected node, or one without items of its own, toggles it
    if node.filter == nil or node.key == self.selectedNode or not self.expanded[node.key] then
      self.expanded[node.key] = not self.expanded[node.key]
    end
  end

  if node.filter ~= nil or node.key == 'all' then
    -- The details belong to the category they were opened from
    if node.key ~= self.selectedNode then
      self.selected = nil
      self.history = {}
      self:_RefreshDetails()
    end

    self.selectedNode = node.key
    self.filter = node.filter
    self:Search()
  end

  self:_RefreshTree()
end

------------------------------------------
-- Search results
------------------------------------------

-- Searches for the text of the search bar within the selected category.
-- The wishlist is grouped by the zones its items can be got in, under a
-- header for each.
function UI:Search(keepOffset)
  self.searchAt = nil
  local byText
  self.resultRefs, self.resultSkills, byText = DB:Search(self.editBox:GetText(), self.filter, self.refine, self.inText)
  self.resultRows = nil

  -- The entries whose names match come first, then those found by their text
  local byName, inText = {}, {}
  for _, ref in ipairs(self.resultRefs) do
    local list = byText[ref] and inText or byName
    list[#list + 1] = ref
  end

  -- An order the category does not offer gives way to its own, and returns
  -- with a category that does
  local order = self:_GetOrder()
  if order ~= nil then
    DB:SortRefs(byName, order, self.descending)
    DB:SortRefs(inText, order, self.descending)
  end
  self:_RefreshSortButton()

  local refs = {}
  for _, ref in ipairs(byName) do
    refs[#refs + 1] = ref
  end
  for _, ref in ipairs(inText) do
    refs[#refs + 1] = ref
  end
  self.resultRefs = refs

  if self.filter ~= nil and self.filter.wishlist and #self.resultRefs > 0 then
    local rows = {}

    for _, group in ipairs(ns.Wishlist:GroupByZone(self.resultRefs)) do
      local title = group.title .. GRAY .. ' (' .. #group.items .. ')|r'

      if group.isHere then
        title = title .. '  |cff40c040' .. L['You are here'] .. '|r'
      end

      rows[#rows + 1] = { header = title }

      for _, itemId in ipairs(group.items) do
        rows[#rows + 1] = itemId
      end
    end

    self.resultRows = rows
  elseif self.filter ~= nil and self.filter.tier ~= nil and #self.resultRefs > 0 then
    self.resultRows = self:_GroupBySet(self.resultRefs)
  elseif self.filter ~= nil and (self.filter.raid ~= nil or self.filter.dungeon ~= nil or self.filter.pvp ~= nil or self.filter.camp) and
           #self.resultRefs > 0 then
    self.resultRows = self:_GroupByBoss(self.resultRefs)
  elseif #inText > 0 then
    local rows = {}
    for _, ref in ipairs(byName) do
      rows[#rows + 1] = ref
    end

    rows[#rows + 1] = { header = L['Found by their text'] .. GRAY .. ' (' .. #inText .. ')' }
    for _, ref in ipairs(inText) do
      rows[#rows + 1] = ref
    end

    self.resultRows = rows
  end

  self:_RefreshResults(keepOffset)
  self:_RefreshStatus()
end

-- Lists the results under a header for each set they belong to, in the order
-- of the results
function UI:_GroupBySet(refs)
  local found = {}
  for _, ref in ipairs(refs) do
    found[ref] = true
  end

  local rows = {}

  for _, set in ipairs(DB:GetTierSets(self.filter.tier, self.filter.class, self.filter.faction)) do
    local pieces = {}
    for _, itemId in ipairs(DB:GetSetItems(set.setId)) do
      pieces[itemId] = found[itemId]
    end

    local items = {}
    for _, ref in ipairs(refs) do
      if pieces[ref] then
        items[#items + 1] = ref
      end
    end

    if #items > 0 then
      rows[#rows + 1] = {
        header = DB:GetSetName(set.setId) .. '|r  ' .. ClassColored(ClassName(set.class), set.class) ..
                   GRAY .. ' (' .. #items .. ')',
      }

      for _, itemId in ipairs(items) do
        rows[#rows + 1] = itemId
      end
    end
  end

  return rows
end

-- Lists the results of a raid under a header for each boss that drops them,
-- the bosses in order, or those of a faction's PvP gear under a header for
-- each section. The results keep their order within a boss.
function UI:_GroupByBoss(refs)
  local rows = {}

  for _, boss in ipairs(DB:GetGroups(self.filter)) do
    local loot = {}
    for _, itemId in ipairs(boss.items) do
      loot[itemId] = true
    end

    local listed = {}
    for _, ref in ipairs(refs) do
      if loot[ref] then
        listed[#listed + 1] = ref
      end
    end

    if #listed > 0 then
      rows[#rows + 1] = { header = (boss.title or L[boss.name]) .. GRAY .. ' (' .. #listed .. ')' }

      for _, itemId in ipairs(listed) do
        rows[#rows + 1] = itemId
      end
    end
  end

  return rows
end

function UI:_RefreshResults(keepOffset)
  local refs, skills = self.resultRows or self.resultRefs, self.resultSkills

  -- Each row keeps its entry for clicks and tooltips, so every entry must be
  -- a table of its own
  self.results:SetSource(#refs, function(index)
    local ref = refs[index]

    if type(ref) == 'table' then
      return { text = GOLD .. ref.header .. '|r', header = true, static = true }
    end

    local text = DB:GetColoredName(ref)
    if ref > 0 and ns.Wishlist:Has(ref) then
      text = ns.Wishlist.STAR .. ' ' .. text
    end

    return {
      ref = ref,
      text = text,
      icon = DB:GetIcon(ref),
      right = skills and skills[ref] or nil,
      selected = ref == self.selected,
    }
  end, keepOffset)
end

function UI:_RefreshStatus()
  local text

  if #self.resultRefs == 0 and DB:CountRefinement(self.refine) > 0 then
    text = L['No results with these filters.']
  elseif #self.resultRefs == 0 and self.filter == nil and ns.Trim(self.editBox:GetText()) == '' then
    text = L['Type a name to search, or pick a category.']
  elseif self.filter ~= nil and self.filter.wishlist and ns.Wishlist:GetCount() == 0 then
    text = L['Click the star of an item to add it to your wishlist.']
  elseif self.filter ~= nil and self.filter.owned and #ns.Inventory:GetItems() == 0 then
    text = L['Log in each character, and open the bank and the mailbox once.']
  elseif self.filter ~= nil and self.filter.npc ~= nil then
    text = L['Dropped by %s: %d items']:format(self.creatureName, #self.resultRefs)
  else
    text = L['%d results']:format(#self.resultRefs)
  end

  if Scanner:IsScanning() then
    text = text .. '   ' .. L['Scanning items... %d%%']:format(math.floor(Scanner:GetProgress() * 100))
  elseif Scanner:IsBackfilling() and self:_NeedsDetails() then
    text = text .. '   ' .. L['Loading item details... %d%%']:format(math.floor(Scanner:GetBackfillProgress() * 100))
  end

  self.status:SetText(text)
end

------------------------------------------
-- Selection
------------------------------------------

-- Shows the details of an entry, an item ID or a negated spell ID
function UI:Select(ref, isBack)
  if ref == nil then
    return
  end

  if not isBack and self.selected ~= nil and self.selected ~= ref then
    self.history[#self.history + 1] = self.selected

    if #self.history > 50 then
      table.remove(self.history, 1)
    end
  end

  self.selected = ref
  self:_RefreshDetails()
  self.results:Refresh()
end

function UI:Back()
  local ref = table.remove(self.history)

  if ref ~= nil then
    self:Select(ref, true)
  end
end

function UI:_RefreshDetails(keepOffset)
  local lines = {}

  if self.selected ~= nil then
    if self.selected < 0 then
      BuildSpellDetails(lines, -self.selected)
    else
      -- A seal gives the pieces of the class whose PvP gear is listed
      local filter = self.filter
      local wearer = filter ~= nil and filter.wearer or nil
      local faction = wearer and (DB:GetPvpFactions()[filter.pvp] == 'Horde' and 'H' or 'A') or nil
      BuildItemDetails(lines, self.selected, wearer, faction)
    end
  end

  for _, line in ipairs(lines) do
    line.card = line.text ~= nil
  end

  self.detailLines = lines
  self.details:SetSource(#lines, function(index)
    return lines[index]
  end, keepOffset)

  self.backButton:SetEnabled(#self.history > 0)
  self:_RefreshStar()
end

function UI:_RefreshStar()
  local itemId = self.selected

  if itemId == nil or itemId <= 0 then
    self.starButton:Hide()
    self.compareButton:Hide()
    return
  end

  local star = self.starButton
  local isWanted = ns.Wishlist:Has(itemId)

  star.icon:SetDesaturated(not isWanted)
  star.icon:SetAlpha(isWanted and 1 or 0.6)
  star.label:SetText(isWanted and L['On your wishlist'] or GRAY .. L['Add to wishlist'] .. '|r')
  star:Show()

  self:_RefreshCompareButton()
end

function UI:_RefreshCompareButton()
  local compare = self.compareButton
  local isIn = ns.Compare:Has(self.selected)

  compare.icon:SetTexture(isIn and COMPARING_TEXTURE or COMPARE_TEXTURE)
  compare.label:SetText(isIn and L['Comparing (%d)']:format(ns.Compare:GetCount())
                          or GRAY .. L['Compare'] .. '|r')
  compare:Show()

  self:_LayoutDetailButtons()
end

-- The star and compare buttons sit over the name of the item. A name too long
-- to leave room for their labels leaves their icons alone, which tell what
-- they do when hovered, and stops short of them.
function UI:_LayoutDetailButtons()
  local star, compare = self.starButton, self.compareButton

  local function Fit(button, isLabeled)
    button.label:SetShown(isLabeled)
    local width = ROW_HEIGHT + (isLabeled and (button.label:GetStringWidth() or 0) + 4 or 0)
    button:SetWidth(width)
    return width
  end

  self.measure:SetText(DB:GetColoredName(self.selected))
  local nameWidth = self.measure:GetStringWidth() or 0

  -- The row of the name, less its icon and margins
  local room = self.detailsWidth - 12 - (ROW_HEIGHT + 4) - 8
  local labeled = (star.label:GetStringWidth() or 0) + (compare.label:GetStringWidth() or 0)
                    + (ROW_HEIGHT + 4) * 2 + 8 + 12
  local isLabeled = nameWidth + labeled <= room

  local inset = Fit(star, isLabeled) + 8 + Fit(compare, isLabeled) + 6
  local header = self.detailLines[1]

  if header ~= nil and header.header and header.ref == self.selected and header.rightInset ~= inset then
    header.rightInset = inset
    self.details:Refresh()
  end
end

-- Called when the shopping list changes
function UI:OnShoppingChanged()
  if self.frame == nil then
    return
  end

  self:_RefreshTree()
  self:_RefreshDetails(true)
end

-- Called when an item is put into the comparison or taken out of it
function UI:OnCompareChanged()
  if self.frame == nil or self.selected == nil or self.selected <= 0 then
    return
  end

  self:_RefreshCompareButton()
end

-- Called when what a character has changes. Looting and moving things change
-- it many times over, the window catches up once.
function UI:OnInventoryChanged()
  if self.frame == nil or self.isInventoryPending then
    return
  end

  self.isInventoryPending = true

  C_Timer.After(0.2, function()
    self.isInventoryPending = false

    if self.filter ~= nil and self.filter.owned then
      self:Search(true)
    end

    self:_RefreshTree()
    self:_RefreshDetails(true)
  end)
end

-- Called when an item is added to the wishlist or taken off it
function UI:OnWishlistChanged()
  ns.MapPins:Refresh()

  if self.frame == nil then
    return
  end

  if self.filter ~= nil and self.filter.wishlist then
    self:Search(true)
  else
    self.results:Refresh()
  end

  self:_RefreshTree()
  self:_RefreshStar()
end

------------------------------------------
-- Public
------------------------------------------

function UI:Show()
  if self.frame == nil then
    self:_Create()
  end

  self.frame:Show()
end

function UI:Toggle()
  if self.frame ~= nil and self.frame:IsShown() then
    self.frame:Hide()
  else
    self:Show()
  end
end

-- Opens the window and searches every item for a text. Should the text be
-- the exact name of a single item, or the search have a single result, its
-- details are shown as well.
function UI:Open(text)
  self:Show()

  self.selectedNode = 'all'
  self.filter = nil
  self.editBox:SetText(text)
  self:Search()
  self:_RefreshTree()

  local ref = DB:FindExact(text)
  if ref == nil and #self.resultRefs == 1 then
    ref = self.resultRefs[1]
  end

  if ref ~= nil then
    self:Select(ref)

    for index = 1, #self.resultRefs do
      if self.resultRefs[index] == ref then
        self.results:ScrollTo(index)
        break
      end
    end
  end
end

-- Opens the window on the wishlist
function UI:ShowWishlist()
  self:Show()
  self.selectedNode = 'wishlist'
  self.filter = { wishlist = true }
  self.editBox:SetText('')
  self:Search()
  self:_RefreshTree()
end

-- Opens the window on every item a creature drops, the most notable first
function UI:ShowCreature(npcId, name)
  self:Show()

  self.creatureName = name or (DB:GetNpc(npcId))
  self.selectedNode = 'npc'
  self.filter = { npc = npcId }
  self.selected = nil
  self.history = {}
  self.editBox:SetText('')
  self:Search()
  self:_RefreshTree()
  self:_RefreshDetails()
end

-- Opens the window with the details of an item
function UI:ShowItem(itemId)
  self:Show()
  self:Select(itemId)
end

-- Opens the window, searches for the name of an item and shows its details,
-- so that items of the same name are listed alongside
function UI:SearchItem(itemId)
  local name = ns.GetItemInfo(itemId) or ns.Scanner:GetName(itemId)

  if name == nil then
    self:ShowItem(itemId)
    return
  end

  self:Open(name)

  if self.selected ~= itemId then
    self:Select(itemId)
  end
end
