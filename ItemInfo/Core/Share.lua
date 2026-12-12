local _, ns = ...

-- Shares the comparison in chat, so that players without ItemInfo can read it
-- too: the reference's link, then a line for each other item with its link and
-- how its stats differ from the reference's.
--
-- Chat takes no colors of addons and no columns, so a difference is told by
-- its sign, and a stat only one of two items has is a difference as well.

local L = ns.L
local Compare = ns.Compare

local Share = {}
ns.Share = Share

-- The channels a comparison can be shared in
Share.CHANNELS = { 'party', 'raid', 'guild', 'whisper' }

local PREFIX = '[ItemInfo] '
-- The reference and the items compared with it, so as not to flood the chat
local MAX_ITEMS = 5
-- A chat message holds this many bytes, links included
local MAX_BYTES = 255
-- An effect told in words is cut to about this many bytes
local MAX_SENTENCE = 60
-- A comparison is shared at most this often, in seconds
local COOLDOWN = 5

local TRIGGERS = {
  { 'ITEM_SPELL_TRIGGER_ONEQUIP', 'Equip:' },
  { 'ITEM_SPELL_TRIGGER_ONUSE', 'Use:' },
  { 'ITEM_SPELL_TRIGGER_ONPROC', 'Chance on hit:' },
}

------------------------------------------
-- Differences
------------------------------------------

-- Returns a text of a tooltip as chat takes it: without textures, colors or
-- escapes, on one line
local function Clean(text)
  text = text:gsub('|T.-|t', ''):gsub('|A.-|a', ''):gsub('|cn.-:', '')
  text = text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('|', '')
  return ns.Trim((text:gsub('%s+', ' ')))
end

-- Returns an effect without what triggers it, and whether it had one
local function StripTrigger(text)
  for _, trigger in ipairs(TRIGGERS) do
    local prefix = _G[trigger[1]] or trigger[2]

    if text:sub(1, #prefix) == prefix then
      return ns.Trim(text:sub(#prefix + 1)), true
    end
  end

  return text, false
end

-- Cuts a long text, between two letters
local function Shorten(text)
  -- The list goes on after it, so it doesn't end a sentence
  text = text:gsub('%.$', '')

  if #text <= MAX_SENTENCE then
    return text
  end

  local length = MAX_SENTENCE

  -- A byte of 128 to 191 continues the letter before it
  while length > 0 and (text:byte(length + 1) or 0) >= 128 and text:byte(length + 1) < 192 do
    length = length - 1
  end

  return ns.Trim(text:sub(1, length)) .. '...'
end

-- Returns the name of the stat of a line that is a number and a name, as
-- '+14 Stamina', '45 Armor', '(12.3 damage per second)' or 'Speed 2.60', and
-- the percent sign of the number. Nothing for a sentence.
local function GetStatName(text)
  local inner = text:match('^%((.*)%)$') or text

  local percent, name = inner:match('^[%+%-]?%d[%d%.,]*(%%?)%s*(%D-)$')

  if name == nil or name == '' then
    name, percent = inner:match('^(%D-)%s*[%+%-]%d[%d%.,]*(%%?)$')
  end

  if name == nil or name == '' then
    name, percent = inner:match('^(%D-)%s+%d[%d%.,]*(%%?)$')
  end

  if name == nil or name == '' then
    return nil
  end

  return (name:gsub('%.$', '')), percent
end

-- Adds to a list what a row tells of an item against the reference
local function AddDifference(parts, row, index)
  local cell, reference = row.cells[index], row.cells[1]
  local any = cell or reference

  if any == nil then
    return
  end

  -- A stat with a number
  if any.value ~= nil then
    local isInBoth = cell ~= nil and reference ~= nil

    -- A speed or a requirement only one of them has tells nothing
    if not isInBoth and row.isHigherBetter == nil then
      return
    end

    local difference = (cell and cell.value or 0) - (reference and reference.value or 0)

    if math.abs(difference) < 0.005 then
      return
    end

    local number = Compare.FormatNumber(difference)

    if row.label ~= nil then
      parts[#parts + 1] = number .. ' ' .. row.label
      return
    end

    local text = StripTrigger(Clean(any.text))
    local name, percent = GetStatName(text)

    if name ~= nil then
      parts[#parts + 1] = number .. percent .. ' ' .. name
    elseif isInBoth then
      parts[#parts + 1] = Shorten(text) .. ' (' .. number .. ')'
    else
      parts[#parts + 1] = (cell and '+ ' or '- ') .. Shorten(text)
    end

    return
  end

  -- An effect told in words, such as a use of a trinket: what only one has
  if cell ~= nil and reference ~= nil and cell.text == reference.text then
    return
  end

  for _, side in ipairs({ { cell, '+ ' }, { reference, '- ' } }) do
    if side[1] ~= nil then
      local text, isEffect = StripTrigger(Clean(side[1].text))

      if isEffect then
        parts[#parts + 1] = side[2] .. Shorten(text)
      end
    end
  end
end

------------------------------------------
-- Messages
------------------------------------------

-- Adds the lines of an item: its link and its differences, in as many
-- messages as they take
local function AddLines(messages, link, parts)
  local line, isEmpty = PREFIX .. link .. ':', true

  for _, part in ipairs(parts) do
    local longer = line .. (isEmpty and ' ' or ', ') .. part

    if #longer > MAX_BYTES then
      messages[#messages + 1] = line
      longer = PREFIX .. '... ' .. part
    end

    line, isEmpty = longer, false
  end

  messages[#messages + 1] = line
end

-- Returns the chat messages that tell the comparison of a list of items, or
-- nil while the client has not received them all
function Share:BuildMessages(items)
  local shared, links, isMissing = {}, {}, false

  for index = 1, math.min(#items, MAX_ITEMS) do
    local _, link = ns.GetItemInfo(items[index])
    shared[index] = items[index]
    links[index] = link
    isMissing = isMissing or link == nil
  end

  local rows, isLoading = Compare:BuildRows(shared)

  if isMissing or isLoading then
    return nil
  end

  local messages = { PREFIX .. L['Comparing against %s']:format(links[1]) }

  for index = 2, #shared do
    local parts = {}

    for _, row in ipairs(rows) do
      if row.key == 'itemLevel' or row.key:sub(1, 4) == 'tip:' then
        AddDifference(parts, row, index)
      end
    end

    if #parts == 0 then
      parts[1] = L['no stat difference']
    end

    AddLines(messages, links[index], parts)
  end

  if #items > MAX_ITEMS then
    messages[#messages + 1] = PREFIX .. L['%d more items not shown']:format(#items - MAX_ITEMS)
  end

  return messages
end

------------------------------------------
-- Sending
------------------------------------------

-- Returns the chat channel to send in, or nil and why not
local function GetChatType(channel, target)
  if channel == 'guild' then
    if not IsInGuild() then
      return nil, L['You are not in a guild.']
    end

    return 'GUILD'
  elseif channel == 'whisper' then
    if target == nil or target == '' then
      return nil, L['Enter a name to whisper.']
    end

    return 'WHISPER'
  end

  -- A group of the group finder talks in a channel of its own
  if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
    return 'INSTANCE_CHAT'
  end

  if channel == 'raid' then
    if not IsInRaid() then
      return nil, L['You are not in a raid.']
    end

    return 'RAID'
  end

  if not IsInGroup() then
    return nil, L['You are not in a group.']
  end

  return 'PARTY'
end

-- Returns whether the comparison can be shared in a channel now
function Share:IsAvailable(channel)
  return channel == 'whisper' or GetChatType(channel) ~= nil
end

-- Sends the comparison in 'party', 'raid', 'guild' or 'whisper', the latter
-- to a player. Returns whether it was sent, and tells in chat why not.
function Share:Send(channel, target)
  local items = Compare:GetItems()

  if #items < 2 then
    ns.Print(L['Add another item to compare it with.'])
    return false
  end

  local chatType, reason = GetChatType(channel, target)

  if chatType == nil then
    ns.Print(reason)
    return false
  end

  if self.sentAt ~= nil and GetTime() - self.sentAt < COOLDOWN then
    ns.Print(L['Wait a few seconds before sharing again.'])
    return false
  end

  local messages = self:BuildMessages(items)

  if messages == nil then
    ns.Print(L['Still loading the items, try again in a moment.'])
    return false
  end

  local send = C_ChatInfo and C_ChatInfo.SendChatMessage or _G.SendChatMessage

  for _, message in ipairs(messages) do
    send(message, chatType, nil, chatType == 'WHISPER' and target or nil)
  end

  self.sentAt = GetTime()
  return true
end
