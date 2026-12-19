local _, ns = ...

-- The window that sets what item and creature tooltips show: a row for each
-- section, in the order they show, with its visibility and how many lines it
-- lists, then the details of the section picked. A tooltip beside the window
-- shows the result as it changes, on the last item looked at or on samples.

local L = ns.L
local Config = ns.TooltipConfig

local TooltipSettings = {}
ns.TooltipSettings = TooltipSettings

local WIDTH, PADDING, ROW_HEIGHT = 480, 14, 22
local LABEL_X, SHOW_X, LIMIT_X, EXPANDED_X = 52, 230, 330, 404

local GOLD = '|cffffd100'
local GRAY = '|cff909090'

local SHOW_TEXTS = { always = 'Always', shift = 'With Shift', off = 'Off' }
local SHOW_COLORS = { always = '|cffffffff', shift = '|cffffd100', off = GRAY }

-- Items worth a look in the preview, when none was looked at yet: cloth,
-- leather, a bar, a crafted reagent and a gem
local SAMPLES = { 2589, 2318, 2840, 4305, 818 }

local function SetTooltip(frame, title, text)
  frame:SetScript('OnEnter', function()
    GameTooltip:SetOwner(frame, 'ANCHOR_RIGHT')
    GameTooltip:SetText(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  frame:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)
end

local function CreateArrow(parent, texture, onClick)
  local button = CreateFrame('Button', nil, parent)
  button:SetSize(16, 16)
  button:SetNormalTexture('Interface\\Buttons\\Arrow-' .. texture .. '-Up')
  button:SetPushedTexture('Interface\\Buttons\\Arrow-' .. texture .. '-Down')
  button:SetDisabledTexture('Interface\\Buttons\\Arrow-' .. texture .. '-Disabled')
  button:SetScript('OnClick', onClick)
  return button
end

-- A number between a minus and a plus button, also changed by the wheel
local function CreateStepper(parent, onStep)
  local stepper = CreateFrame('Frame', nil, parent)
  stepper:SetSize(66, ROW_HEIGHT)
  stepper:EnableMouseWheel(true)
  stepper:SetScript('OnMouseWheel', function(_, delta)
    onStep(delta)
  end)

  local minus = ns.Theme:Button(stepper)
  minus:SetSize(20, 18)
  minus:SetPoint('LEFT')
  minus:SetText('-')
  minus:SetScript('OnClick', function()
    onStep(-1)
  end)

  local plus = ns.Theme:Button(stepper)
  plus:SetSize(20, 18)
  plus:SetPoint('RIGHT')
  plus:SetText('+')
  plus:SetScript('OnClick', function()
    onStep(1)
  end)

  local text = stepper:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
  text:SetPoint('CENTER')
  stepper.text = text

  return stepper
end

local function CreateCheck(parent, label, onClick)
  local check = ns.Theme:CheckButton(parent)
  check:SetSize(22, 22)
  check.label = check:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  check.label:SetPoint('LEFT', check, 'RIGHT', 1, 0)
  check.label:SetText(label)
  check:SetScript('OnClick', function()
    onClick(check:GetChecked() and true or false)
  end)
  return check
end

------------------------------------------
-- Rows
------------------------------------------

-- Creates the row of a section: its place, name, visibility and lines
function TooltipSettings:_CreateRow(section, top)
  local frame = self.frame
  local key = section.key
  local row = { key = key }

  if key ~= 'creature' then
    row.up = CreateArrow(frame, 'Up', function()
      Config:Move(key, -1)
    end)
    row.up:SetPoint('TOPLEFT', PADDING, top - 3)

    row.down = CreateArrow(frame, 'Down', function()
      Config:Move(key, 1)
    end)
    row.down:SetPoint('LEFT', row.up, 'RIGHT', 2, 0)
  end

  -- A click on the name shows the details of the section below
  local name = CreateFrame('Button', nil, frame)
  name:SetSize(SHOW_X - LABEL_X - 6, ROW_HEIGHT)
  name:SetPoint('TOPLEFT', LABEL_X, top)
  ns.Theme:Highlight(name)
  name:SetScript('OnClick', function()
    self:Select(key)
  end)
  row.name = name

  local label = name:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
  label:SetPoint('LEFT', 4, 0)
  label:SetPoint('RIGHT', -4, 0)
  label:SetJustifyH('LEFT')
  label:SetWordWrap(false)
  row.label = label

  local show = ns.Theme:Button(frame)
  show:SetSize(92, 20)
  show:SetPoint('TOPLEFT', SHOW_X, top - 1)
  show:SetScript('OnClick', function()
    if key == 'creature' then
      local tooltip = ns.Tooltip
      local modes = tooltip.CREATURE_MODES

      for index, mode in ipairs(modes) do
        if mode == tooltip:GetCreatureMode() then
          tooltip:SetCreatureMode(modes[index % #modes + 1])
          break
        end
      end

      self:_Update()
    else
      Config:SetShow(key, Config:NextShow(Config:GetShow(key)))
    end
  end)
  row.show = show

  if section.limit ~= nil then
    row.limit = CreateStepper(frame, function(delta)
      Config:SetLimit(key, Config:GetLimit(key) + delta)
    end)
    row.limit:SetPoint('TOPLEFT', LIMIT_X, top)

    row.expanded = CreateStepper(frame, function(delta)
      Config:SetExpanded(key, Config:GetExpanded(key) + delta)
    end)
    row.expanded:SetPoint('TOPLEFT', EXPANDED_X, top)
  end

  return row
end

-- Puts the rows of item tooltips in their order, and fills every row
function TooltipSettings:_UpdateRows()
  local order = Config:GetOrder()

  for index, key in ipairs(order) do
    local row = self.rows[key]
    local top = self.rowsTop - (index - 1) * ROW_HEIGHT

    row.up:ClearAllPoints()
    row.up:SetPoint('TOPLEFT', PADDING, top - 3)
    row.up:SetEnabled(index > 1)
    row.down:SetEnabled(index < #order)
    row.name:ClearAllPoints()
    row.name:SetPoint('TOPLEFT', LABEL_X, top)
    row.show:ClearAllPoints()
    row.show:SetPoint('TOPLEFT', SHOW_X, top - 1)

    if row.limit ~= nil then
      row.limit:ClearAllPoints()
      row.limit:SetPoint('TOPLEFT', LIMIT_X, top)
      row.expanded:ClearAllPoints()
      row.expanded:SetPoint('TOPLEFT', EXPANDED_X, top)
    end
  end

  for key, row in pairs(self.rows) do
    local section = Config:GetSection(key)
    local show, color

    if key == 'creature' then
      show = ns.Tooltip:GetCreatureMode()
      row.show:SetText(ns.Tooltip:GetCreatureModeText())
      color = show == 'off' and GRAY or '|cffffffff'
    else
      show = Config:GetShow(key)
      row.show:SetText(L[SHOW_TEXTS[show]])
      color = SHOW_COLORS[show]
    end

    local isSelected = key == self.selected
    row.label:SetText((isSelected and GOLD or color) .. L[section.label] .. '|r')

    if isSelected then
      row.name:LockHighlight()
    else
      row.name:UnlockHighlight()
    end

    if row.limit ~= nil then
      local limit, expanded = Config:GetLimit(key), Config:GetExpanded(key)
      row.limit.text:SetText(limit == 0 and GRAY .. '0|r' or tostring(limit))
      row.expanded.text:SetText(expanded <= limit and GRAY .. '-|r' or tostring(expanded))
    end
  end
end

------------------------------------------
-- Details
------------------------------------------

-- Shows the details of a section, to pick which of them show
function TooltipSettings:Select(key)
  self.selected = key
  self:_Update()
end

function TooltipSettings:_UpdateDetails()
  local section = Config:GetSection(self.selected)
  local details = section.details or {}

  self.detailsTitle:SetText(GOLD .. L['Details of %s']:format(L[section.label]) .. '|r')
  self.noDetails:SetShown(#details == 0)

  for index, check in ipairs(self.detailChecks) do
    local detail = details[index]

    if detail ~= nil then
      check.detail = detail[1]
      check.label:SetText(L[detail[2]])
      check:SetChecked(Config:HasDetail(section.key, detail[1]))
      check:Show()
    else
      check:Hide()
    end
  end
end

------------------------------------------
-- Preview
------------------------------------------

-- Returns the items the preview goes through: the last one looked at, then
-- the samples
function TooltipSettings:_GetPreviewItems()
  local items = {}
  local last = ns.Tooltip.lastItem

  if last ~= nil then
    items[1] = last
  end

  for _, itemId in ipairs(SAMPLES) do
    if itemId ~= last then
      items[#items + 1] = itemId
    end
  end

  return items
end

-- Moves the preview to the next (1) or the previous (-1) item
function TooltipSettings:StepPreview(delta)
  local items = self:_GetPreviewItems()
  self.previewIndex = (self.previewIndex - 1 + delta) % #items + 1
  self:_UpdatePreview()
end

function TooltipSettings:GetPreviewItem()
  local items = self:_GetPreviewItems()
  return items[math.min(self.previewIndex, #items)]
end

function TooltipSettings:_UpdatePreview()
  local preview = self.preview

  if not self.frame:IsShown() then
    preview:Hide()
    return
  end

  local itemId = self:GetPreviewItem()

  preview:SetOwner(self.frame, 'ANCHOR_NONE')
  preview:ClearAllPoints()
  preview:SetPoint('TOPLEFT', self.frame, 'TOPRIGHT', 4, 0)

  if preview.SetItemByID then
    preview:SetItemByID(itemId)
  else
    preview:SetHyperlink('item:' .. itemId)
  end

  -- Without tooltip data, the game hooks only the game tooltip
  if not (_G.TooltipDataProcessor and _G.Enum and Enum.TooltipDataType) then
    ns.Tooltip:_OnItem(preview, itemId)
  end

  preview:Show()
end

------------------------------------------
-- Window
------------------------------------------

-- The look of the windows, which changes with a reload
function TooltipSettings:_CreateThemeRow(top)
  local frame = self.frame
  local label = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  label:SetPoint('TOPLEFT', PADDING, top - 4)
  label:SetText(L['Theme'])

  local names = { classic = 'Classic', modern = 'Modern', forever = 'Forever' }
  local previous = label
  self.themeButtons = {}

  for _, theme in ipairs(ns.Theme.LIST) do
    local button = ns.Theme:Button(frame)
    button:SetSize(86, 22)
    button:SetPoint('LEFT', previous, 'RIGHT', previous == label and 10 or 4, 0)
    button:SetText(names[theme])
    button:SetScript('OnClick', function()
      ns.Theme:Set(theme)
      self:_UpdateTheme()
    end)
    self.themeButtons[theme] = button
    previous = button
  end

  local reload = ns.Theme:Button(frame)
  reload:SetSize(110, 22)
  reload:SetPoint('LEFT', previous, 'RIGHT', 14, 0)
  reload:SetText(L['Reload'])
  reload:SetScript('OnClick', function()
    local reloadUI = _G.C_UI and _G.C_UI.Reload or _G.ReloadUI
    reloadUI()
  end)
  SetTooltip(reload, L['Reload'], L['The new theme shows after a reload.'])
  self.reloadButton = reload
end

function TooltipSettings:_UpdateTheme()
  local picked = ns.Theme:Get()

  for theme, button in pairs(self.themeButtons) do
    if theme == picked then
      button:LockHighlight()
    else
      button:UnlockHighlight()
    end
  end

  self.reloadButton:SetShown(ns.Theme:NeedsReload())
end

function TooltipSettings:_Create()
  local frame = ns.Theme:CreateFrame('ItemInfoTooltipSettings', UIParent)
  self.frame = frame

  frame:SetPoint('CENTER', -160, 40)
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
  table.insert(UISpecialFrames, 'ItemInfoTooltipSettings')

  local logo = frame:CreateTexture(nil, 'ARTWORK')
  logo:SetTexture(ns.LOGO)
  logo:SetSize(22, 22)
  logo:SetPoint('TOPLEFT', PADDING - 2, -8)

  local title = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
  title:SetPoint('LEFT', logo, 'RIGHT', 4, 0)
  title:SetText(L['Tooltip settings'])

  local close = ns.Theme:CloseButton(frame)
  ns.Theme:PlaceClose(frame, close)

  -- The presets, the one the settings are as lit
  local top = -40
  local presetLabel = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  presetLabel:SetPoint('TOPLEFT', PADDING, top - 4)
  presetLabel:SetText(L['Presets'])

  self.presetButtons = {}
  local previous = presetLabel

  for _, preset in ipairs(Config.PRESETS) do
    local button = ns.Theme:Button(frame)
    button:SetSize(86, 22)
    button:SetPoint('LEFT', previous, 'RIGHT', previous == presetLabel and 10 or 4, 0)
    button:SetText(L[preset.label])
    button:SetScript('OnClick', function()
      Config:ApplyPreset(preset.key)
    end)
    self.presetButtons[preset.key] = button
    previous = button
  end

  SetTooltip(self.presetButtons.default, L['Default'], L['Everything, as ItemInfo shows it out of the box.'])
  SetTooltip(self.presetButtons.compact, L['Compact'],
             L['Where to buy or loot an item first, two lines of each list, no blank lines.'])
  SetTooltip(self.presetButtons.minimal, L['Minimal'],
             L['The nearest vendor and what matters to you. The rest shows while Shift is held.'])

  local save = ns.Theme:Button(frame)
  save:SetSize(54, 22)
  save:SetPoint('LEFT', previous, 'RIGHT', 8, 0)
  save:SetText(L['Save'])
  save:SetScript('OnClick', function()
    self:_ToggleSaveMenu()
  end)
  SetTooltip(save, L['Save preset'], L['Keep the settings as they are now under a name, to load them again later.'])

  local load = ns.Theme:Button(frame)
  load:SetSize(54, 22)
  load:SetPoint('LEFT', save, 'RIGHT', 4, 0)
  load:SetText(L['Load'])
  load:SetScript('OnClick', function()
    self:_ToggleLoadMenu()
  end)
  SetTooltip(load, L['Load preset'], L['Your saved presets, and the settings from before the last preset you picked.'])
  self.saveButton, self.loadButton = save, load

  top = top - 30
  self.spacingCheck = CreateCheck(frame, L['Blank line between sections'], function(isChecked)
    Config:SetSpacing(isChecked)
  end)
  self.spacingCheck:SetPoint('TOPLEFT', PADDING - 4, top)

  -- The text size of ItemInfo's windows, this one included
  self.textSize = CreateStepper(frame, function(delta)
    ns.Window:SetTextSize(ns.Window:GetTextSize() + delta * ns.Window.TEXT_SIZE_STEP)
    self:_UpdateTextSize()
  end)
  self.textSize:SetPoint('TOPLEFT', EXPANDED_X, top)

  local textSizeLabel = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  textSizeLabel:SetPoint('RIGHT', self.textSize, 'LEFT', -8, 0)
  textSizeLabel:SetText(L['Text size'])

  local hoverSize = CreateFrame('Frame', nil, frame)
  hoverSize:SetAllPoints(textSizeLabel)
  SetTooltip(hoverSize, L['Text size'], L['How large ItemInfo\'s windows and their text are. Drag a bottom corner of the main window to resize it.'])

  top = top - 22
  self.auctionCheck = CreateCheck(frame, L['Open the shopping list at the auction house'], function(isChecked)
    ns.Shopping:SetOpensAtAuctions(isChecked)
  end)
  self.auctionCheck:SetPoint('TOPLEFT', PADDING - 4, top)

  -- What the guild gets, and what its window shows, two to a line
  local function GuildCheck(label, column, line, set)
    local check = CreateCheck(frame, label, set)
    check:SetPoint('TOPLEFT', PADDING - 4 + column * 220, top - line * 22)
    return check
  end

  top = top - 22
  self.recipesCheck = GuildCheck(L['Share recipes with guild'], 0, 0, function(isChecked)
    ns.Guild:SetSharingRecipes(isChecked)
  end)
  self.wishlistCheck = GuildCheck(L['Share wishlist with guild'], 1, 0, function(isChecked)
    ns.Guild:SetSharingWishlist(isChecked)
  end)
  self.tabsCheck = GuildCheck(L['Tabs on the guild window'], 0, 1, function(isChecked)
    ns.Guild:SetTabs(isChecked)
  end)
  self.minimapCheck = GuildCheck(L['Minimap button'], 1, 1, function(isChecked)
    ns.MinimapButton:SetShown(isChecked)
  end)
  top = top - 22

  top = top - 28
  self:_CreateThemeRow(top)

  -- The column titles
  top = top - 28
  local function Heading(text, x, width, justify)
    local heading = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
    heading:SetPoint('TOPLEFT', x, top)
    heading:SetWidth(width)
    heading:SetJustifyH(justify or 'CENTER')
    heading:SetText(text)
    return heading
  end

  Heading(L['Item tooltips'], LABEL_X + 4, SHOW_X - LABEL_X, 'LEFT')
  Heading(L['Shown'], SHOW_X, 92)
  local limitHeading = Heading(L['Lines'], LIMIT_X, 66)
  local expandedHeading = Heading(L['With Shift'], EXPANDED_X, 66)

  local hover = CreateFrame('Frame', nil, frame)
  hover:SetAllPoints(limitHeading)
  SetTooltip(hover, L['Lines'], L['How many lines a list shows. At 0, only its title and how many there are.'])

  local hoverShift = CreateFrame('Frame', nil, frame)
  hoverShift:SetAllPoints(expandedHeading)
  SetTooltip(hoverShift, L['With Shift'], L['How many lines a list shows while Shift is held.'])

  -- A row for each section of item tooltips, then the creature tooltips
  top = top - 16
  self.rowsTop = top
  self.rows = {}

  for _, section in ipairs(Config.SECTIONS) do
    self.rows[section.key] = self:_CreateRow(section, top)
  end

  top = top - #Config.SECTIONS * ROW_HEIGHT - 8
  Heading(L['Creature tooltips'], LABEL_X + 4, SHOW_X - LABEL_X, 'LEFT')
  top = top - 16
  self.rows.creature = self:_CreateRow(Config.CREATURE, top)

  -- The details of the section picked, two to a line
  top = top - ROW_HEIGHT - 10
  self.detailsTitle = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
  self.detailsTitle:SetPoint('TOPLEFT', PADDING, top)

  self.noDetails = frame:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  self.noDetails:SetPoint('TOPLEFT', PADDING, top - 20)
  self.noDetails:SetText(GRAY .. L['This section has no details to choose from.'] .. '|r')

  self.detailChecks = {}
  top = top - 16

  for index = 1, 4 do
    local column, row = (index - 1) % 2, math.floor((index - 1) / 2)
    local check

    check = CreateCheck(frame, '', function(isChecked)
      Config:SetDetail(self.selected, check.detail, isChecked)
    end)
    check:SetPoint('TOPLEFT', PADDING - 4 + column * 220, top - row * 22)
    self.detailChecks[index] = check
  end

  -- The preview, and the items it goes through
  top = top - 2 * 22 - 12
  local previewLabel = frame:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  previewLabel:SetPoint('TOPLEFT', PADDING, top - 4)
  previewLabel:SetText(GRAY .. L['The preview shows the last item you looked at. Hold Shift to see it unfolded.'] .. '|r')
  previewLabel:SetWidth(WIDTH - PADDING * 2 - 60)
  previewLabel:SetJustifyH('LEFT')

  local nextButton = CreateFrame('Button', nil, frame)
  nextButton:SetSize(24, 24)
  nextButton:SetPoint('TOPRIGHT', -PADDING + 4, top + 2)
  nextButton:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up')
  nextButton:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down')
  nextButton:SetScript('OnClick', function()
    self:StepPreview(1)
  end)

  local previousButton = CreateFrame('Button', nil, frame)
  previousButton:SetSize(24, 24)
  previousButton:SetPoint('RIGHT', nextButton, 'LEFT', -2, 0)
  previousButton:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up')
  previousButton:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down')
  previousButton:SetScript('OnClick', function()
    self:StepPreview(-1)
  end)

  frame:SetSize(WIDTH, -top + 34)

  local preview = CreateFrame('GameTooltip', 'ItemInfoPreviewTooltip', frame, 'GameTooltipTemplate')
  self.preview = preview
  ns.Tooltip.preview = preview

  ns.Window:Register(frame)

  frame:SetScript('OnShow', function()
    self:_Update()
  end)
  frame:SetScript('OnHide', function()
    preview:Hide()

    for _, menu in ipairs({ self.saveMenu or false, self.loadMenu or false }) do
      if menu then
        menu:Hide()
      end
    end
  end)

  Config:OnChanged(function()
    if frame:IsShown() then
      self:_Update()
    end
  end)

  ns.On('MODIFIER_STATE_CHANGED', function()
    if frame:IsShown() then
      self:_UpdatePreview()
    end
  end)
end

------------------------------------------
-- Saved presets
------------------------------------------

local MENU_WIDTH = 190

function TooltipSettings:_CreateMenu(anchor, height)
  local menu = ns.Theme:CreateFrame(nil, self.frame)
  menu:SetSize(MENU_WIDTH, height)
  menu:SetPoint('TOPRIGHT', anchor, 'BOTTOMRIGHT', 0, -2)
  menu:SetFrameStrata('DIALOG')
  menu:EnableMouse(true)
  menu:Hide()
  ns.Theme:Skin(menu, 'menu')
  return menu
end

-- The name to save the settings under
function TooltipSettings:_CreateSaveMenu()
  local menu = self:_CreateMenu(self.saveButton, 78)

  local label = menu:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  label:SetPoint('TOPLEFT', 10, -10)
  label:SetText(L['Name of the preset'])

  local name = ns.Theme:EditBox(menu)
  name:SetSize(MENU_WIDTH - 24, 20)
  name:SetPoint('TOP', 2, -26)
  name:SetAutoFocus(false)
  name:SetMaxLetters(Config.MAX_NAME)
  menu.name = name

  local button = ns.Theme:Button(menu)
  button:SetSize(MENU_WIDTH - 20, 22)
  button:SetPoint('BOTTOM', 0, 8)
  button:SetText(L['Save'])
  menu.button = button

  local function Save()
    if Config:SaveSaved(name:GetText()) then
      name:SetText('')
      name:ClearFocus()
      menu:Hide()
    else
      ns.Print(L['The preset was not saved: give it a name, and keep at most %d of them.']:format(Config.MAX_SAVED))
    end
  end

  button:SetScript('OnClick', Save)
  name:SetScript('OnEnterPressed', Save)
  name:SetScript('OnEscapePressed', function()
    name:ClearFocus()
    menu:Hide()
  end)

  self.saveMenu = menu
  return menu
end

function TooltipSettings:_ToggleSaveMenu()
  local menu = self.saveMenu or self:_CreateSaveMenu()

  if self.loadMenu then
    self.loadMenu:Hide()
  end

  if menu:IsShown() then
    menu:Hide()
  else
    menu:Show()
    menu.name:SetFocus()
  end
end

-- The saved presets, and the settings from before the last preset: a click
-- loads one, the cross beside a saved one deletes it
function TooltipSettings:_CreateLoadMenu()
  local menu = self:_CreateMenu(self.loadButton, 40)
  menu.entries = {}

  menu.empty = menu:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  menu.empty:SetPoint('TOPLEFT', 10, -12)
  menu.empty:SetText(GRAY .. L['Nothing saved yet.'] .. '|r')

  self.loadMenu = menu
  return menu
end

local function CreateEntry(menu)
  local entry = CreateFrame('Frame', nil, menu)
  entry:SetSize(MENU_WIDTH - 12, ROW_HEIGHT)

  entry.load = CreateFrame('Button', nil, entry)
  entry.load:SetPoint('TOPLEFT')
  entry.load:SetPoint('BOTTOMRIGHT', -22, 0)
  ns.Theme:Highlight(entry.load)

  entry.text = entry.load:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  entry.text:SetPoint('LEFT', 4, 0)
  entry.text:SetPoint('RIGHT', -2, 0)
  entry.text:SetJustifyH('LEFT')

  entry.delete = ns.Theme:Button(entry)
  entry.delete:SetSize(18, 18)
  entry.delete:SetPoint('RIGHT', -2, 0)
  entry.delete:SetText('x')
  SetTooltip(entry.delete, L['Delete preset'], L['Removes this saved preset.'])

  return entry
end

function TooltipSettings:_UpdateLoadMenu()
  local menu = self.loadMenu or self:_CreateLoadMenu()
  local names = Config:GetSaved()
  local hasPrevious = Config:HasPrevious()
  local count = #names + (hasPrevious and 1 or 0)

  menu.empty:SetShown(count == 0)
  menu:SetHeight(math.max(count, 1) * ROW_HEIGHT + 20)

  for index = 1, math.max(count, #menu.entries) do
    local entry = menu.entries[index]

    if index > count then
      entry:Hide()
    else
      if entry == nil then
        entry = CreateEntry(menu)
        menu.entries[index] = entry
      end

      entry:SetPoint('TOPLEFT', 6, -10 - (index - 1) * ROW_HEIGHT)
      entry:Show()

      if hasPrevious and index == 1 then
        entry.text:SetText(GOLD .. L['Before the last preset'] .. '|r')
        entry.load:SetScript('OnClick', function()
          Config:RestorePrevious()
          menu:Hide()
        end)
        entry.delete:Hide()
      else
        local name = names[index - (hasPrevious and 1 or 0)]
        entry.text:SetText(name)
        entry.load:SetScript('OnClick', function()
          Config:LoadSaved(name)
          menu:Hide()
        end)
        entry.delete:SetScript('OnClick', function()
          Config:DeleteSaved(name)
          self:_UpdateLoadMenu()
        end)
        entry.delete:Show()
      end
    end
  end
end

function TooltipSettings:_ToggleLoadMenu()
  local menu = self.loadMenu or self:_CreateLoadMenu()

  if self.saveMenu then
    self.saveMenu:Hide()
  end

  if menu:IsShown() then
    menu:Hide()
  else
    self:_UpdateLoadMenu()
    menu:Show()
  end
end

function TooltipSettings:_Update()
  local preset = Config:GetPreset()

  for key, button in pairs(self.presetButtons) do
    if key == preset then
      button:LockHighlight()
    else
      button:UnlockHighlight()
    end
  end

  self.spacingCheck:SetChecked(Config:HasSpacing())
  self.auctionCheck:SetChecked(ns.Shopping:OpensAtAuctions())
  self.recipesCheck:SetChecked(ns.Guild:IsSharingRecipes())
  self.wishlistCheck:SetChecked(ns.Guild:IsSharingWishlist())
  self.tabsCheck:SetChecked(ns.Guild:HasTabs())
  self.minimapCheck:SetChecked(ns.MinimapButton:IsShown())
  self:_UpdateTheme()
  self:_UpdateTextSize()
  self:_UpdateRows()
  self:_UpdateDetails()
  self:_UpdatePreview()
end

function TooltipSettings:_UpdateTextSize()
  self.textSize.text:SetText(ns.Window:GetTextSize() .. '%')
end

function TooltipSettings:Show()
  if self.frame == nil then
    self:_Create()
  end

  -- The last item looked at comes first, each time the window opens
  self.previewIndex = 1
  self.frame:Show()
  self:_Update()
end

function TooltipSettings:Toggle()
  if self.frame ~= nil and self.frame:IsShown() then
    self.frame:Hide()
  else
    self:Show()
  end
end

-- Lists ItemInfo among the game's addon settings, with a button that opens
-- this window. Clients without that settings panel only have the commands.
function TooltipSettings:Init()
  self.selected = 'soldBy'

  local Settings = _G.Settings
  if Settings == nil or Settings.RegisterCanvasLayoutCategory == nil or Settings.RegisterAddOnCategory == nil then
    return
  end

  local canvas = CreateFrame('Frame')

  local title = canvas:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
  title:SetPoint('TOPLEFT', 16, -16)
  title:SetText(ns.ADDON)

  local text = canvas:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
  text:SetPoint('TOPLEFT', title, 'BOTTOMLEFT', 0, -10)
  text:SetText(L['Choose what item tooltips show, in which order, and how much of it.'])

  local button = ns.Theme:Button(canvas)
  button:SetSize(180, 24)
  button:SetPoint('TOPLEFT', text, 'BOTTOMLEFT', 0, -12)
  button:SetText(L['Tooltip settings'])
  button:SetScript('OnClick', function()
    if _G.SettingsPanel ~= nil and _G.HideUIPanel ~= nil then
      pcall(HideUIPanel, SettingsPanel)
    end

    self:Show()
  end)

  pcall(function()
    local category = Settings.RegisterCanvasLayoutCategory(canvas, ns.ADDON)
    Settings.RegisterAddOnCategory(category)
  end)
end
