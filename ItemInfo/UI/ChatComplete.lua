local _, ns = ...

-- Completes item names in the chat: typing '[' and the start of a name lists
-- the items that match, and the one picked is written as its link.
--
-- Tab or a click writes an item, the arrows (or Shift-Tab) move through the
-- list, Enter writes it too and Escape closes the list.
--
-- The way it listens to the chat and takes over keys is adapted from
-- ItemAutocomplete by Elliott Linder (MIT), see NOTICE.md.

local GetItemInfo = ns.GetItemInfo
local Scanner = ns.Scanner

local ChatComplete = {}
ns.ChatComplete = ChatComplete

local ROWS = 8
local ROW_HEIGHT = 18
local WIDTH, PADDING = 320, 8
local MIN_LETTERS = 2

-- Lines of these are macro code, where '[' starts a condition or an index
local CODE_COMMANDS = {
  run = true, script = true, dump = true, cast = true, use = true,
  castsequence = true, castrandom = true, userandom = true,
}

------------------------------------------
-- Matching
------------------------------------------

-- Returns where the '[' being typed stands and the text after it, or nil if
-- the cursor is not in such a text
local function FindQuery(text, cursor)
  local before = text:sub(1, cursor)
  local start = before:match('.*()%[')

  if start == nil then
    return nil
  end

  -- A ']' closes it, as in a link already written, whose codes hold a '|'
  local query = before:sub(start + 1)
  if query:find('[%]|]') then
    return nil
  end

  -- Letters, not bytes: those of other scripts take more than one
  local _, letters = query:gsub('[^\128-\191]', '')
  if letters < MIN_LETTERS then
    return nil
  end

  local command = before:match('^/(%a+)')
  if command ~= nil and CODE_COMMANDS[command:lower()] then
    return nil
  end

  return start, query
end

-- Returns how well a name matches, the lower the better, or nil if it doesn't
local function Rank(name, query)
  local first = name:find(query, 1, true)

  if first == nil then
    return nil
  elseif first == 1 then
    return #name == #query and 1 or 2
  end

  -- The start of a later word comes before the middle of one
  while first ~= nil do
    if name:find('^[%s%-%(:]', first - 1) then
      return 3
    end

    first = name:find(query, first + 1, true)
  end

  return 4
end

local function IsBetter(a, b)
  if a.rank ~= b.rank then
    return a.rank < b.rank
  elseif a.name ~= b.name then
    return a.name < b.name
  end

  -- Items of the same name: the higher item level first
  if a.itemLevel ~= b.itemLevel then
    return a.itemLevel > b.itemLevel
  end

  return a.itemId < b.itemId
end

-- Returns the best matching item IDs, at most 'limit' of them
function ChatComplete:Find(text, limit)
  local query = ns.Lower(text)
  local best = {}
  local itemIds = Scanner:GetItems()

  for index = 1, #itemIds do
    local itemId = itemIds[index]
    local name = ns.DB:GetLowerName(itemId)
    local rank = Rank(name, query)

    -- An item only known by the name of the raid data has no link yet
    if rank ~= nil and Scanner:GetQuality(itemId) ~= nil then
      local entry = { itemId = itemId, rank = rank, name = name, itemLevel = Scanner:GetItemLevel(itemId) or 0 }

      if #best < limit or IsBetter(entry, best[#best]) then
        local position = #best + 1

        while position > 1 and IsBetter(entry, best[position - 1]) do
          position = position - 1
        end

        table.insert(best, position, entry)
        best[limit + 1] = nil
      end
    end
  end

  for index = 1, #best do
    best[index] = best[index].itemId
  end

  return best
end

------------------------------------------
-- The list
------------------------------------------

-- The game blocks a chat message holding text of an addon while it restricts
-- the chat, e.g. during an encounter
local function IsChatRestricted()
  local actions, types = _G.C_RestrictedActions, _G.Enum and Enum.AddOnRestrictionType

  return actions ~= nil and actions.IsAddOnRestrictionActive ~= nil and types ~= nil and types.Chat ~= nil
    and actions.IsAddOnRestrictionActive(types.Chat) == true
end

function ChatComplete:_Create()
  local frame = ns.Theme:CreateFrame('ItemInfoChatComplete', UIParent)
  frame:SetFrameStrata('FULLSCREEN_DIALOG')
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  ns.Theme:Skin(frame, 'menu')
  frame:Hide()

  frame.rows = {}

  for index = 1, ROWS do
    local row = CreateFrame('Button', nil, frame)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint('TOPLEFT', PADDING, -PADDING - (index - 1) * ROW_HEIGHT)
    row:SetPoint('RIGHT', -PADDING, 0)

    row.selected = row:CreateTexture(nil, 'BACKGROUND')
    row.selected:SetAllPoints()
    ns.Theme:Paint(row.selected, 'rowSelected')

    row.icon = row:CreateTexture(nil, 'ARTWORK')
    row.icon:SetSize(ROW_HEIGHT - 2, ROW_HEIGHT - 2)
    row.icon:SetPoint('LEFT', 1, 0)

    row.level = row:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
    row.level:SetPoint('RIGHT', -2, 0)

    row.text = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
    row.text:SetPoint('LEFT', row.icon, 'RIGHT', 4, 0)
    row.text:SetPoint('RIGHT', row.level, 'LEFT', -4, 0)
    row.text:SetJustifyH('LEFT')
    row.text:SetWordWrap(false)

    row:SetScript('OnEnter', function()
      self:_SetSelected(index)
      self:_ShowTooltip(index)
    end)
    row:SetScript('OnLeave', function()
      self:_HideTooltip()
    end)
    row:SetScript('OnClick', function()
      self:Accept(index)
    end)

    frame.rows[index] = row
  end

  frame.hint = frame:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  frame.hint:SetPoint('BOTTOMLEFT', PADDING + 1, PADDING)
  frame.hint:SetText(ns.L['Tab: insert, arrows: choose, Esc: close'])

  frame:SetScript('OnHide', function()
    self:_HideTooltip()
    self:_StopKeys()
  end)

  -- A frame of its own gets the keys before the chat does, only while the list
  -- is open
  local keys = CreateFrame('Frame', nil, frame)
  keys:SetFrameStrata('FULLSCREEN_DIALOG')
  keys:SetScript('OnKeyDown', function(_, key)
    self:_OnKeyDown(key)
  end)
  keys:SetScript('OnKeyUp', function()
    self:_PassKeys(true)
  end)
  keys:Hide()

  self.frame, self.keys = frame, keys
end

-- Lets the key pressed go on to the chat, or keeps it. The game only allows
-- changing this out of combat.
function ChatComplete:_PassKeys(isPassed)
  if not InCombatLockdown() then
    self.keys:SetPropagateKeyboardInput(isPassed)
  end
end

-- In combat the keys can't be taken over, a click still picks an item
function ChatComplete:_StartKeys()
  if InCombatLockdown() then
    self:_StopKeys()
    return
  end

  self.keys:EnableKeyboard(true)
  self:_PassKeys(true)
  self.keys:Show()
end

function ChatComplete:_StopKeys()
  self.keys:Hide()
end

function ChatComplete:_OnKeyDown(key)
  local count = #self.results
  local isTaken = true

  if key == 'DOWN' or (key == 'TAB' and IsShiftKeyDown()) then
    self:_Choose(self.selected % count + 1)
  elseif key == 'UP' then
    self:_Choose((self.selected - 2) % count + 1)
  elseif key == 'TAB' or key == 'ENTER' or key == 'NUMPADENTER' then
    self:_PassKeys(false)
    self:Accept(self.selected)
    return
  elseif key == 'ESCAPE' then
    self:_PassKeys(false)
    self:Close()
    return
  else
    isTaken = false
  end

  self:_PassKeys(not isTaken)
end

function ChatComplete:_ShowTooltip(index)
  local row = self.frame.rows[index]

  GameTooltip:SetOwner(row, 'ANCHOR_RIGHT')
  GameTooltip:SetItemByID(row.itemId)
  GameTooltip:Show()
  self.hasTooltip = true
end

-- Only closes a tooltip the list opened, not one of something else
function ChatComplete:_HideTooltip()
  if self.hasTooltip then
    self.hasTooltip = false
    GameTooltip:Hide()
  end
end

-- Moves to an item with the keys, its tooltip shows as on a mouseover
function ChatComplete:_Choose(selected)
  self:_SetSelected(selected)
  self:_ShowTooltip(selected)
end

function ChatComplete:_SetSelected(selected)
  self.selected = selected

  for index = 1, ROWS do
    self.frame.rows[index].selected:SetShown(index == selected)
  end
end

function ChatComplete:_Render()
  for index = 1, ROWS do
    local row = self.frame.rows[index]
    local itemId = self.results[index]

    row.itemId = itemId
    row:SetShown(itemId ~= nil)

    if itemId ~= nil then
      -- Asked now, so that the link is there once the item is picked
      GetItemInfo(itemId)

      local itemLevel = Scanner:GetItemLevel(itemId) or 0

      row.icon:SetTexture(ns.DB:GetIcon(itemId))
      row.text:SetText(ns.QualityColor(Scanner:GetQuality(itemId)) .. Scanner:GetName(itemId) .. '|r')
      row.level:SetText(itemLevel > 0 and itemLevel or '')
    end
  end

  -- The hint takes a line below the items
  self.frame:SetSize(WIDTH, 2 * PADDING + (#self.results + 1) * ROW_HEIGHT)
end

function ChatComplete:_Open(editBox, results)
  if self.frame == nil then
    self:_Create()
  end

  self:_HideTooltip()
  self.editBox, self.results = editBox, results
  self:_Render()
  self:_SetSelected(1)

  self.frame:ClearAllPoints()
  self.frame:SetPoint('BOTTOMLEFT', editBox, 'TOPLEFT', 0, 2)
  self.frame:Show()
  self:_StartKeys()
end

function ChatComplete:Close()
  if self.frame ~= nil then
    self.frame:Hide()
  end
end

function ChatComplete:IsOpen()
  return self.frame ~= nil and self.frame:IsShown()
end

-- Writes an item of the list as its link, in place of the text typed
function ChatComplete:Accept(index)
  local editBox, itemId = self.editBox, self.results[index]
  local text, cursor = editBox:GetText(), editBox:GetCursorPosition()
  local start = FindQuery(text, cursor)
  local link = itemId ~= nil and select(2, GetItemInfo(itemId))

  -- The game has not told the item yet, the list stays for another try
  if start == nil or not link then
    return false
  end

  local head = text:sub(1, start - 1) .. link

  editBox:SetText(head .. text:sub(cursor + 1))
  editBox:SetCursorPosition(#head)
  self:Close()

  return true
end

------------------------------------------
-- The chat
------------------------------------------

function ChatComplete:_OnTextChanged(editBox)
  local text = editBox:GetText()

  if not self:IsEnabled() or ns.IsSecret(text) or IsChatRestricted() then
    self:Close()
    return
  end

  local start, query = FindQuery(text, editBox:GetCursorPosition())
  local results = start and self:Find(query, ROWS)

  if results == nil or #results == 0 then
    self:Close()
    return
  end

  self:_Open(editBox, results)
end

-- The boxes are only listened to, their own scripts run as before
function ChatComplete:_Hook(editBox)
  if editBox == nil or self.hooked[editBox] then
    return
  end

  self.hooked[editBox] = true

  editBox:HookScript('OnTextChanged', function(box, isUserInput)
    if isUserInput then
      self:_OnTextChanged(box)
    end
  end)

  local function CloseFor(box)
    if box == self.editBox then
      self:Close()
    end
  end

  editBox:HookScript('OnEditFocusLost', CloseFor)
  editBox:HookScript('OnHide', CloseFor)
end

function ChatComplete:_HookAll()
  for index = 1, _G.NUM_CHAT_WINDOWS or 10 do
    self:_Hook(_G['ChatFrame' .. index .. 'EditBox'])
  end

  -- Those of whisper windows opened later
  for _, name in ipairs(_G.CHAT_FRAMES or {}) do
    self:_Hook(_G[name .. 'EditBox'])
  end
end

-- ItemAutocomplete does the same, two lists would lie over each other
local function HasItemAutocomplete()
  local IsAddOnLoaded = (_G.C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
  return IsAddOnLoaded ~= nil and IsAddOnLoaded('ItemAutocomplete') == true
end

function ChatComplete:IsEnabled()
  return self.options.enabled ~= false and not HasItemAutocomplete()
end

-- Turns the completion on or off, returns whether it's on
function ChatComplete:Toggle()
  self.options.enabled = self.options.enabled == false

  if not self.options.enabled then
    self:Close()
  end

  return self.options.enabled
end

function ChatComplete:Init(saved)
  saved.chatComplete = saved.chatComplete or {}
  self.options = saved.chatComplete
  self.hooked = {}

  self:_HookAll()

  if _G.FCF_OpenTemporaryWindow then
    hooksecurefunc('FCF_OpenTemporaryWindow', function()
      self:_HookAll()
    end)
  end

  -- Told just before combat begins, when the keys can still be given back
  ns.On('PLAYER_REGEN_DISABLED', function()
    if self.keys ~= nil then
      self:_PassKeys(true)
      self:_StopKeys()
    end
  end)
end
