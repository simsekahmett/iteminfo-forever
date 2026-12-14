local _, ns = ...

-- The window that puts the items of the comparison side by side: an item in
-- each column, their stats lined up in rows. The first column is the
-- reference, the others tell how much they differ from it. It stays in place
-- while the others scroll, when there are more than fit on screen.

local L = ns.L
local DB = ns.DB
local Compare = ns.Compare

local CompareFrame = {}
ns.CompareFrame = CompareFrame

local COLUMN_WIDTH, LABEL_WIDTH = 190, 100
local PADDING, TOP, HEADER_HEIGHT, BOTTOM = 12, 36, 50, 30
local ROW_GAP, MAX_BODY_HEIGHT, SCROLL_STEP = 3, 440, 40
local MIN_COLUMNS = 2

local GOLD = '|cffffd100'
local GRAY = '|cff909090'

local function InsertLink(link)
  if _G.ChatFrameUtil and _G.ChatFrameUtil.InsertLink then
    return _G.ChatFrameUtil.InsertLink(link)
  elseif _G.ChatEdit_InsertLink then
    return _G.ChatEdit_InsertLink(link)
  end
end

local function ShowItemTooltip(owner, itemId)
  GameTooltip:SetOwner(owner, 'ANCHOR_RIGHT')

  if GameTooltip.SetItemByID then
    GameTooltip:SetItemByID(itemId)
  else
    GameTooltip:SetHyperlink('item:' .. itemId)
  end
end

------------------------------------------
-- Window
------------------------------------------

function CompareFrame:_Create()
  local frame = CreateFrame('Frame', 'ItemInfoCompareFrame', UIParent,
                            _G.BackdropTemplateMixin and 'BackdropTemplate' or nil)
  self.frame = frame

  frame:SetSize(LABEL_WIDTH + COLUMN_WIDTH * 2 + PADDING * 2, 300)
  frame:SetPoint('CENTER', 0, 60)
  frame:SetFrameStrata('HIGH')
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag('LeftButton')
  frame:SetScript('OnDragStart', frame.StartMoving)
  frame:SetScript('OnDragStop', frame.StopMovingOrSizing)
  frame:Hide()
  ns.Window:Register(frame, function()
    self:Refresh()
  end)

  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark',
      edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
      tile = true,
      tileSize = 32,
      edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(0, 0, 0, 0.95)
  else
    local background = frame:CreateTexture(nil, 'BACKGROUND')
    background:SetAllPoints()
    background:SetColorTexture(0.05, 0.05, 0.05, 0.95)
  end

  -- Escape closes the window
  table.insert(UISpecialFrames, 'ItemInfoCompareFrame')

  local logo = frame:CreateTexture(nil, 'ARTWORK')
  logo:SetTexture(ns.LOGO)
  logo:SetSize(22, 22)
  logo:SetPoint('TOPLEFT', PADDING - 2, -8)

  local title = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
  title:SetPoint('LEFT', logo, 'RIGHT', 4, 0)
  self.title = title

  local close = CreateFrame('Button', nil, frame, 'UIPanelCloseButton')
  close:SetPoint('TOPRIGHT', -2, -2)

  local clear = CreateFrame('Button', nil, frame, 'UIPanelButtonTemplate')
  clear:SetSize(90, 20)
  clear:SetPoint('RIGHT', close, 'LEFT', -2, 0)
  clear:SetText(L['Clear all'])
  clear:SetScript('OnClick', function()
    Compare:Clear()
  end)
  self.clearButton = clear

  local share = CreateFrame('Button', nil, frame, 'UIPanelButtonTemplate')
  share:SetSize(70, 20)
  share:SetPoint('RIGHT', clear, 'LEFT', -4, 0)
  share:SetText(L['Share'])
  share:SetScript('OnClick', function()
    self:ToggleShareMenu()
  end)
  share:SetScript('OnEnter', function()
    GameTooltip:SetOwner(share, 'ANCHOR_TOP')
    GameTooltip:SetText(L['Share this comparison in chat, for players without the addon too.'], nil, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  share:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)
  self.shareButton = share

  -- Pages through the columns after the reference, when they don't all fit
  local nextButton = CreateFrame('Button', nil, frame)
  nextButton:SetSize(24, 24)
  nextButton:SetPoint('RIGHT', share, 'LEFT', -6, 0)
  nextButton:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up')
  nextButton:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down')
  nextButton:SetDisabledTexture('Interface\\Buttons\\UI-SpellbookIcon-NextPage-Disabled')
  nextButton:SetScript('OnClick', function()
    self:SetColumnOffset(self.columnOffset + 1)
  end)
  self.nextButton = nextButton

  local previousButton = CreateFrame('Button', nil, frame)
  previousButton:SetSize(24, 24)
  previousButton:SetPoint('RIGHT', nextButton, 'LEFT', -2, 0)
  previousButton:SetNormalTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up')
  previousButton:SetPushedTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down')
  previousButton:SetDisabledTexture('Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Disabled')
  previousButton:SetScript('OnClick', function()
    self:SetColumnOffset(self.columnOffset - 1)
  end)
  self.previousButton = previousButton

  local body = CreateFrame('ScrollFrame', nil, frame)
  body:SetPoint('TOPLEFT', PADDING, -(TOP + HEADER_HEIGHT))
  body:EnableMouseWheel(true)
  body:SetScript('OnMouseWheel', function(_, delta)
    -- Shift scrolls through the columns, as most lists of the game do sideways
    if IsShiftKeyDown() then
      self:SetColumnOffset(self.columnOffset - delta)
    else
      self:SetScroll(self.scroll - delta * SCROLL_STEP)
    end
  end)
  self.body = body

  local content = CreateFrame('Frame', nil, body)
  content:SetSize(1, 1)
  body:SetScrollChild(content)
  self.content = content

  local slider = CreateFrame('Slider', nil, frame)
  slider:SetOrientation('VERTICAL')
  slider:SetPoint('TOPLEFT', body, 'TOPRIGHT', 2, 0)
  slider:SetPoint('BOTTOMLEFT', body, 'BOTTOMRIGHT', 2, 0)
  slider:SetWidth(8)
  slider:SetMinMaxValues(0, 0)
  slider:SetValue(0)

  local track = slider:CreateTexture(nil, 'BACKGROUND')
  track:SetAllPoints()
  track:SetColorTexture(1, 1, 1, 0.05)

  local thumb = slider:CreateTexture(nil, 'OVERLAY')
  thumb:SetColorTexture(0.8, 0.7, 0.4, 0.8)
  thumb:SetSize(8, 32)
  slider:SetThumbTexture(thumb)

  slider:SetScript('OnValueChanged', function(_, value)
    self:SetScroll(value, true)
  end)
  self.slider = slider

  local hint = frame:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  hint:SetPoint('BOTTOMLEFT', PADDING, 10)
  hint:SetPoint('BOTTOMRIGHT', -PADDING, 10)
  hint:SetJustifyH('LEFT')
  self.hint = hint

  self.headers = {}
  self.labels = {}
  self.cells = {}
  self.stripes = {}
  self.rows = {}
  self.columns = {}
  self.columnOffset = 0
  self.scroll = 0
  self.maxScroll = 0

  frame:SetScript('OnUpdate', function()
    if self.isDirty then
      self.isDirty = false
      self:Refresh()
    end
  end)

  -- Names and stats arrive from the server as they're asked for
  ns.On('GET_ITEM_INFO_RECEIVED', function()
    if frame:IsShown() then
      self.isDirty = true
    end
  end)
end

-- The header of a column: the item's icon and name, a button that takes it
-- out, and whether it's the reference
function CompareFrame:_CreateHeader()
  local header = CreateFrame('Button', nil, self.frame)
  header:SetSize(COLUMN_WIDTH - 8, HEADER_HEIGHT - 6)
  header:RegisterForClicks('LeftButtonUp', 'RightButtonUp')

  header.background = header:CreateTexture(nil, 'BACKGROUND')
  header.background:SetAllPoints()

  local highlight = header:CreateTexture(nil, 'HIGHLIGHT')
  highlight:SetAllPoints()
  highlight:SetColorTexture(1, 1, 1, 0.08)

  header.icon = header:CreateTexture(nil, 'ARTWORK')
  header.icon:SetSize(30, 30)
  header.icon:SetPoint('TOPLEFT', 4, -4)

  header.remove = CreateFrame('Button', nil, header, 'UIPanelCloseButton')
  header.remove:SetSize(22, 22)
  header.remove:SetPoint('TOPRIGHT', 2, 2)
  header.remove:SetScript('OnClick', function()
    Compare:Remove(header.itemId)
  end)
  header.remove:SetScript('OnEnter', function()
    GameTooltip:SetOwner(header.remove, 'ANCHOR_RIGHT')
    GameTooltip:SetText(L['Remove from compare'])
    GameTooltip:Show()
  end)
  header.remove:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)

  header.name = header:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
  header.name:SetPoint('TOPLEFT', header.icon, 'TOPRIGHT', 5, 0)
  header.name:SetPoint('RIGHT', header.remove, 'LEFT', 0, 0)
  header.name:SetJustifyH('LEFT')
  header.name:SetJustifyV('TOP')
  header.name:SetHeight(26)

  header.tag = header:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  header.tag:SetPoint('BOTTOMLEFT', header.icon, 'BOTTOMRIGHT', 5, -8)
  header.tag:SetJustifyH('LEFT')

  header:SetScript('OnClick', function(_, button)
    local itemId = header.itemId

    if button == 'RightButton' then
      Compare:SetReference(itemId)
      return
    end

    -- A ctrl-click tries the item on, as elsewhere in the game
    if ns.DressUpOnClick(itemId) then
      return
    end

    -- A shift-click links the item in the chat, as elsewhere in the game
    if IsModifiedClick('CHATLINK') then
      local _, link = ns.GetItemInfo(itemId)
      if link ~= nil and InsertLink(link) then
        return
      end
    end

    ns.UI:ShowItem(itemId)
  end)
  header:SetScript('OnEnter', function()
    ShowItemTooltip(header, header.itemId)
    GameTooltip:AddLine(' ')
    GameTooltip:AddLine(GRAY .. L['Click to show in ItemInfo.'] .. '|r')
    if not header.isReference then
      GameTooltip:AddLine(GRAY .. L['Right-click an item to compare the others against it.'] .. '|r')
    end
    GameTooltip:Show()
  end)
  header:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)

  return header
end

local function CreateText(parent, template, width)
  local text = parent:CreateFontString(nil, 'ARTWORK', template)
  text:SetWidth(width)
  text:SetJustifyH('LEFT')
  text:SetJustifyV('TOP')
  return text
end

------------------------------------------
-- Sharing
------------------------------------------

-- Returns the name of the player targeted, to whisper to, or an empty text
local function GetTargetName()
  if _G.UnitIsPlayer == nil or not UnitIsPlayer('target') then
    return ''
  end

  local name, realm = UnitName('target')

  if realm ~= nil and realm ~= '' then
    name = name .. '-' .. realm
  end

  return name or ''
end

-- The menu under the Share button: a button for each channel, and a name to
-- whisper to
function CompareFrame:_CreateShareMenu()
  local menu = CreateFrame('Frame', nil, self.frame, _G.BackdropTemplateMixin and 'BackdropTemplate' or nil)
  menu:SetSize(150, 136)
  menu:SetPoint('TOPRIGHT', self.shareButton, 'BOTTOMRIGHT', 0, -2)
  menu:SetFrameStrata('DIALOG')
  menu:EnableMouse(true)
  menu:Hide()

  if menu.SetBackdrop then
    menu:SetBackdrop({
      bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark',
      edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
      tile = true,
      tileSize = 32,
      edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
  end

  local function Share(channel, target)
    if ns.Share:Send(channel, target) then
      menu:Hide()
    end
  end

  local function AddButton(text, y)
    local button = CreateFrame('Button', nil, menu, 'UIPanelButtonTemplate')
    button:SetSize(134, 22)
    button:SetPoint('TOP', 0, y)
    button:SetText(text)
    return button
  end

  menu.buttons = {}

  -- The client names the channels in its own language
  local channels = {
    { 'party', _G.PARTY or 'Party' },
    { 'raid', _G.RAID or 'Raid' },
    { 'guild', _G.GUILD or 'Guild' },
  }

  for index, channel in ipairs(channels) do
    local button = AddButton(channel[2], -8 - (index - 1) * 24)
    button:SetScript('OnClick', function()
      Share(channel[1])
    end)
    menu.buttons[channel[1]] = button
  end

  local name = CreateFrame('EditBox', nil, menu, 'InputBoxTemplate')
  name:SetSize(124, 20)
  name:SetPoint('TOP', 2, -82)
  name:SetAutoFocus(false)
  name:SetScript('OnEnterPressed', function()
    Share('whisper', ns.Trim(name:GetText()))
  end)
  name:SetScript('OnEscapePressed', function()
    name:ClearFocus()
  end)
  menu.name = name

  local whisper = AddButton(_G.WHISPER or 'Whisper', -106)
  whisper:SetScript('OnClick', function()
    Share('whisper', ns.Trim(name:GetText()))
  end)
  menu.buttons.whisper = whisper

  self.shareMenu = menu
  return menu
end

function CompareFrame:ToggleShareMenu()
  local menu = self.shareMenu or self:_CreateShareMenu()

  if menu:IsShown() then
    menu:Hide()
    return
  end

  for _, channel in ipairs(ns.Share.CHANNELS) do
    menu.buttons[channel]:SetEnabled(ns.Share:IsAvailable(channel))
  end

  local target = GetTargetName()
  if target ~= '' then
    menu.name:SetText(target)
  end

  menu:Show()
end

------------------------------------------
-- Contents
------------------------------------------

-- Returns the number of columns that fit on screen, the reference included
function CompareFrame:GetMaxColumns()
  local screen = ns.Window:GetScreenSize() * 0.95 - PADDING * 2 - LABEL_WIDTH - 12
  return math.max(MIN_COLUMNS, math.floor(screen / COLUMN_WIDTH))
end

function CompareFrame:SetColumnOffset(offset)
  local count = Compare:GetCount()
  local maxOffset = math.max(0, count - self:GetMaxColumns())

  offset = math.max(0, math.min(offset, maxOffset))

  if offset ~= self.columnOffset then
    self.columnOffset = offset
    self:Refresh()
  end
end

function CompareFrame:SetScroll(scroll, fromSlider)
  scroll = math.max(0, math.min(scroll, self.maxScroll))
  self.scroll = scroll
  self.body:SetVerticalScroll(scroll)

  if not fromSlider then
    self.slider:SetValue(scroll)
  end
end

-- Returns the text of a cell, with its difference to the reference
function CompareFrame:GetCellText(row, index)
  local cell = row.cells[index]

  -- An item without the row has an empty cell
  if cell == nil then
    return ''
  end

  local text = cell.text

  if index == 1 then
    text = '|cffffffff' .. text .. '|r'
  end

  local difference = Compare:FormatDifference(row, index)
  if difference ~= nil then
    text = text .. '  ' .. difference
  end

  return text
end

function CompareFrame:Refresh()
  if self.frame == nil then
    return
  end

  local items = Compare:GetItems()

  if #items == 0 then
    self.frame:Hide()
    return
  end

  if not self.frame:IsShown() then
    return
  end

  -- The reference, then as many of the others as fit
  local maxColumns = self:GetMaxColumns()
  self.columnOffset = math.max(0, math.min(self.columnOffset, #items - maxColumns))

  local columns = { 1 }
  for index = 2 + self.columnOffset, math.min(#items, self.columnOffset + maxColumns) do
    columns[#columns + 1] = index
  end
  self.columns = columns

  local rows = Compare:BuildRows(items)
  self.rows = rows

  local width = LABEL_WIDTH + #columns * COLUMN_WIDTH

  -- Headers
  for column, index in ipairs(columns) do
    local header = self.headers[column]
    if header == nil then
      header = self:_CreateHeader()
      self.headers[column] = header
    end

    local itemId = items[index]
    header.itemId = itemId
    header.isReference = index == 1
    header:ClearAllPoints()
    header:SetPoint('TOPLEFT', PADDING + LABEL_WIDTH + (column - 1) * COLUMN_WIDTH, -TOP)
    header.icon:SetTexture(DB:GetIcon(itemId))
    header.name:SetText(DB:GetColoredName(itemId))
    header.tag:SetText(index == 1 and GOLD .. L['Reference'] .. '|r' or '')

    if index == 1 then
      header.background:SetColorTexture(0.9, 0.7, 0.2, 0.15)
    else
      header.background:SetColorTexture(1, 1, 1, 0.04)
    end

    header:Show()
  end

  for column = #columns + 1, #self.headers do
    self.headers[column]:Hide()
  end

  -- Rows, as high as their highest cell
  local y = 0

  for rowIndex, row in ipairs(rows) do
    local label = self.labels[rowIndex]
    if label == nil then
      label = CreateText(self.content, 'GameFontNormalSmall', LABEL_WIDTH - 8)
      self.labels[rowIndex] = label
    end

    label:ClearAllPoints()
    label:SetPoint('TOPLEFT', 4, -y)
    label:SetText(row.label or '')
    label:Show()

    local height = row.label ~= nil and (label:GetStringHeight() or 12) or 0

    self.cells[rowIndex] = self.cells[rowIndex] or {}

    for column, index in ipairs(columns) do
      local cell = self.cells[rowIndex][column]
      if cell == nil then
        cell = CreateText(self.content, 'GameFontHighlightSmall', COLUMN_WIDTH - 14)
        self.cells[rowIndex][column] = cell
      end

      cell:ClearAllPoints()
      cell:SetPoint('TOPLEFT', LABEL_WIDTH + (column - 1) * COLUMN_WIDTH + 4, -y)
      cell:SetText(self:GetCellText(row, index))
      cell:Show()

      height = math.max(height, cell:GetStringHeight() or 12)
    end

    for column = #columns + 1, #self.cells[rowIndex] do
      self.cells[rowIndex][column]:Hide()
    end

    -- Every other row is shaded, to follow it across
    local stripe = self.stripes[rowIndex]
    if stripe == nil then
      stripe = self.content:CreateTexture(nil, 'BACKGROUND')
      stripe:SetColorTexture(1, 1, 1, 0.04)
      self.stripes[rowIndex] = stripe
    end

    stripe:ClearAllPoints()
    stripe:SetPoint('TOPLEFT', 0, -y + 1)
    stripe:SetSize(width, height + ROW_GAP)
    stripe:SetShown(rowIndex % 2 == 0)

    y = y + height + ROW_GAP
  end

  for rowIndex = #rows + 1, #self.labels do
    self.labels[rowIndex]:Hide()
    self.stripes[rowIndex]:Hide()

    for _, cell in ipairs(self.cells[rowIndex]) do
      cell:Hide()
    end
  end

  -- Lower on a screen that large text leaves too little of
  local _, screenHeight = ns.Window:GetScreenSize()
  local room = screenHeight - TOP - HEADER_HEIGHT - BOTTOM
  local maxHeight = room > 200 and math.min(MAX_BODY_HEIGHT, room) or MAX_BODY_HEIGHT
  local bodyHeight = math.max(20, math.min(y, maxHeight))
  self.content:SetSize(width, math.max(y, 1))
  self.body:SetSize(width, bodyHeight)
  self.maxScroll = math.max(0, y - bodyHeight)
  self.slider:SetMinMaxValues(0, self.maxScroll)
  self.slider:SetShown(self.maxScroll > 0)
  self:SetScroll(self.scroll)

  self.frame:SetSize(width + PADDING * 2 + 10, TOP + HEADER_HEIGHT + bodyHeight + BOTTOM)

  self.title:SetText(L['Compare'] .. ' (' .. #items .. ')')

  -- There is nothing to share about a single item
  self.shareButton:SetShown(#items > 1)
  if #items < 2 and self.shareMenu ~= nil then
    self.shareMenu:Hide()
  end

  local hasMore = #items > maxColumns
  self.previousButton:SetShown(hasMore)
  self.nextButton:SetShown(hasMore)
  self.previousButton:SetEnabled(self.columnOffset > 0)
  self.nextButton:SetEnabled(self.columnOffset < #items - maxColumns)

  if #items == 1 then
    self.hint:SetText(L['Add another item to compare it with.'])
  elseif hasMore then
    self.hint:SetText(L['Right-click an item to compare the others against it. Shift-scroll for more.'])
  else
    self.hint:SetText(L['Right-click an item to compare the others against it.'])
  end
end

------------------------------------------
-- Public
------------------------------------------

function CompareFrame:Show()
  if self.frame == nil then
    self:_Create()
  end

  -- A window opened again starts with the menu closed
  if not self.frame:IsShown() and self.shareMenu ~= nil then
    self.shareMenu:Hide()
  end

  self.frame:Show()
  self.frame:Raise()
  self:Refresh()
end

function CompareFrame:Toggle()
  if self.frame ~= nil and self.frame:IsShown() then
    self.frame:Hide()
  else
    self:Show()
  end
end

function CompareFrame:IsShown()
  return self.frame ~= nil and self.frame:IsShown()
end
