local _, ns = ...

-- What the player's characters own: worn, in the bags, in the bank and in the
-- mailbox, kept account wide, by realm.
--
-- The game only tells about the character logged in, and about its bank and
-- mail only while they are open. So each character's counts are written down
-- as they are seen, and the others are read from what was written last. Items
-- mailed to one of the player's own characters are added to its mail right
-- away, so that they don't go missing on the way.

local L = ns.L

local Inventory = {}
ns.Inventory = Inventory

-- Where an item can be, in the order it is told
Inventory.PLACES = { 'bags', 'bank', 'mail', 'worn' }

local LAST_WORN_SLOT = 19

-- Whether the bank and the mailbox are open
local isBankOpen, isMailOpen = false, false
-- The mail being sent to one of the player's characters
local sending

local function Changed()
  if ns.UI.OnInventoryChanged then
    ns.UI:OnInventoryChanged()
  end
end

------------------------------------------
-- Characters
------------------------------------------

local function GetRealm()
  return GetRealmName() or '?'
end

-- Returns the characters saved for the player's realm, by name
function Inventory:_GetRealmCharacters()
  local realm = GetRealm()
  self.saved[realm] = self.saved[realm] or {}
  return self.saved[realm]
end

function Inventory:_GetPlayer()
  local characters, name = self:_GetRealmCharacters(), UnitName('player') or '?'
  local player = characters[name]

  if player == nil then
    player = { bags = {}, bank = {}, mail = {}, worn = {} }
    characters[name] = player
  end

  player.class = select(2, UnitClass('player')) or player.class
  return player, name
end

-- Forgets a character that is gone, returns its name if one was saved. The
-- character logged in stays.
function Inventory:Forget(name)
  local characters = self:_GetRealmCharacters()
  local wanted = ns.Lower(ns.Trim(name or ''))

  for saved in pairs(characters) do
    if ns.Lower(saved) == wanted and saved ~= UnitName('player') then
      characters[saved] = nil
      Changed()
      return saved
    end
  end
end

------------------------------------------
-- Reading
------------------------------------------

local function Add(counts, itemId, count)
  if itemId ~= nil and not ns.IsSecret(itemId) then
    counts[itemId] = (counts[itemId] or 0) + (count or 1)
  end
end

local function GetSlotCount(bag)
  local get = (C_Container and C_Container.GetContainerNumSlots) or _G.GetContainerNumSlots
  return get and get(bag) or 0
end

local function GetSlot(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local info = C_Container.GetContainerItemInfo(bag, slot)

    if info ~= nil then
      return info.itemID, info.stackCount
    end
  elseif _G.GetContainerItemID then
    local _, count = GetContainerItemInfo(bag, slot)
    return GetContainerItemID(bag, slot), count
  end
end

-- Returns what some containers hold, or nil if none of them can be seen
local function ReadContainers(containers)
  local counts, slots = {}, 0

  for _, bag in ipairs(containers) do
    for slot = 1, GetSlotCount(bag) do
      slots = slots + 1
      Add(counts, GetSlot(bag, slot))
    end
  end

  return slots > 0 and counts or nil
end

-- The containers the character carries
local function GetBags()
  local bags = {}

  for bag = 0, (_G.NUM_BAG_SLOTS or 4) + (_G.NUM_REAGENTBAG_SLOTS or 0) do
    bags[#bags + 1] = bag
  end

  if _G.KEYRING_CONTAINER ~= nil then
    bags[#bags + 1] = KEYRING_CONTAINER
  end

  return bags
end

-- The containers of the character's own bank. Clients number them differently,
-- and the bank the whole account shares is left out: it is no character's.
local function GetBankContainers()
  local carried, containers, seen = {}, {}, {}

  for _, bag in ipairs(GetBags()) do
    carried[bag] = true
  end

  local function Include(bag)
    if not carried[bag] and not seen[bag] then
      seen[bag] = true
      containers[#containers + 1] = bag
    end
  end

  local index = _G.Enum and Enum.BagIndex

  if index ~= nil then
    for name, bag in pairs(index) do
      if name == 'Bank' or name:find('^BankBag') or name:find('^CharacterBankTab') then
        Include(bag)
      end
    end
  end

  -- Without those names, the bank and the bags that follow the carried ones
  if #containers == 0 then
    Include(_G.BANK_CONTAINER or -1)

    local first = (_G.NUM_BAG_SLOTS or 4) + (_G.NUM_REAGENTBAG_SLOTS or 0) + 1
    for bag = first, first + (_G.NUM_BANKBAGSLOTS or 7) - 1 do
      Include(bag)
    end
  end

  return containers
end

function Inventory:ScanBags()
  local counts = ReadContainers(GetBags())

  if counts ~= nil then
    self:_GetPlayer().bags = counts
    Changed()
  end
end

function Inventory:ScanWorn()
  if _G.GetInventoryItemID == nil then
    return
  end

  local counts = {}

  for slot = 1, LAST_WORN_SLOT do
    Add(counts, GetInventoryItemID('player', slot))
  end

  self:_GetPlayer().worn = counts
  Changed()
end

function Inventory:ScanBank()
  if not isBankOpen then
    return
  end

  local counts = ReadContainers(GetBankContainers())

  if counts ~= nil then
    self:_GetPlayer().bank = counts
    Changed()
  end
end

-- Only the mails the game lists are counted, the newest fifty or so. What is
-- to be paid for on delivery isn't the character's yet.
function Inventory:ScanMail()
  if not isMailOpen or _G.GetInboxNumItems == nil then
    return
  end

  local counts = {}

  for mail = 1, GetInboxNumItems() or 0 do
    local cod = select(6, GetInboxHeaderInfo(mail)) or 0

    if cod == 0 then
      for attachment = 1, _G.ATTACHMENTS_MAX_RECEIVE or 16 do
        local _, itemId, _, count = GetInboxItem(mail, attachment)
        Add(counts, itemId, count)
      end
    end
  end

  self:_GetPlayer().mail = counts
  Changed()
end

------------------------------------------
-- Mail between characters
------------------------------------------

-- Returns the player's other character a mail is addressed to, if any
function Inventory:_FindRecipient(recipient)
  if type(recipient) ~= 'string' then
    return nil
  end

  local name, realm = ns.Trim(recipient):match('^([^%-]+)%-?(.*)$')

  if name == nil or realm ~= '' and ns.Lower((realm:gsub('%s', ''))) ~= ns.Lower((GetRealm():gsub('%s', ''))) then
    return nil
  end

  for saved, character in pairs(self:_GetRealmCharacters()) do
    if ns.Lower(saved) == ns.Lower(name) and saved ~= UnitName('player') then
      return character
    end
  end
end

function Inventory:_OnSend(recipient)
  sending = nil

  local character = self:_FindRecipient(recipient)
  local isPaidFor = _G.GetSendMailCOD ~= nil and (GetSendMailCOD() or 0) > 0

  if character == nil or isPaidFor or _G.GetSendMailItem == nil then
    return
  end

  local items = {}

  for attachment = 1, _G.ATTACHMENTS_MAX_SEND or 12 do
    local _, itemId, _, count = GetSendMailItem(attachment)
    Add(items, itemId, count)
  end

  sending = { character = character, items = items }
end

function Inventory:_OnSent()
  if sending == nil then
    return
  end

  local mail = sending.character.mail or {}

  for itemId, count in pairs(sending.items) do
    Add(mail, itemId, count)
  end

  sending.character.mail = mail
  sending = nil
  Changed()
end

------------------------------------------
-- Looking up
------------------------------------------

-- Returns who has an item: { name, class, isPlayer, total, bags, bank, mail,
-- worn } each, the character logged in first, the others by name
function Inventory:GetOwners(itemId)
  local owners = {}
  local player = UnitName('player')

  for name, character in pairs(self:_GetRealmCharacters()) do
    local owner = { name = name, class = character.class, isPlayer = name == player, total = 0 }

    for _, place in ipairs(self.PLACES) do
      owner[place] = character[place] and character[place][itemId] or 0
      owner.total = owner.total + owner[place]
    end

    if owner.total > 0 then
      owners[#owners + 1] = owner
    end
  end

  table.sort(owners, function(a, b)
    if a.isPlayer ~= b.isPlayer then
      return a.isPlayer
    end

    return a.name < b.name
  end)

  return owners
end

local PLACE_TEXTS = { bags = 'Bags %d', bank = 'Bank %d', mail = 'Mail %d', worn = 'Worn %d' }

-- Returns where an owner has the item, e.g. 'Bags 3, Bank 20'
function Inventory:Describe(owner)
  local parts = {}

  for _, place in ipairs(self.PLACES) do
    if owner[place] > 0 then
      parts[#parts + 1] = L[PLACE_TEXTS[place]]:format(owner[place])
    end
  end

  return table.concat(parts, ', ')
end

-- Returns every item any character has, and how many of each
function Inventory:GetItems()
  local items, totals = {}, {}

  for _, character in pairs(self:_GetRealmCharacters()) do
    for _, place in ipairs(self.PLACES) do
      for itemId, count in pairs(character[place] or {}) do
        if totals[itemId] == nil then
          items[#items + 1] = itemId
          totals[itemId] = 0
        end

        totals[itemId] = totals[itemId] + count
      end
    end
  end

  table.sort(items)
  return items, totals
end

------------------------------------------
-- Events
------------------------------------------

local function IsInteraction(kind, name)
  local types = _G.Enum and Enum.PlayerInteractionType
  return types ~= nil and types[name] ~= nil and kind == types[name]
end

function Inventory:Init(saved)
  saved.inventory = saved.inventory or {}
  self.saved = saved.inventory
  isBankOpen, isMailOpen, sending = false, false, nil

  -- A failure must never break the bags, the bank or the mail
  local function On(event, method)
    ns.On(event, function(...)
      local success, message = pcall(method, ...)
      if not success then
        geterrorhandler()(message)
      end
    end)
  end

  local function CloseBank()
    isBankOpen = false
  end

  local function CloseMail()
    isMailOpen = false
  end

  On('PLAYER_ENTERING_WORLD', function()
    self:ScanBags()
    self:ScanWorn()
  end)

  On('BAG_UPDATE_DELAYED', function()
    self:ScanBags()
    self:ScanBank()
  end)

  On('PLAYER_EQUIPMENT_CHANGED', function()
    self:ScanWorn()
  end)

  On('BANKFRAME_OPENED', function()
    isBankOpen = true
    self:ScanBank()
  end)

  On('BANKFRAME_CLOSED', CloseBank)

  On('PLAYERBANKSLOTS_CHANGED', function()
    self:ScanBank()
  end)

  On('MAIL_SHOW', function()
    isMailOpen = true
  end)

  -- The inbox is only known once it has arrived from the server
  On('MAIL_INBOX_UPDATE', function()
    self:ScanMail()
  end)

  On('MAIL_CLOSED', CloseMail)

  On('PLAYER_INTERACTION_MANAGER_FRAME_HIDE', function(kind)
    if IsInteraction(kind, 'Banker') then
      CloseBank()
    elseif IsInteraction(kind, 'MailInfo') then
      CloseMail()
    end
  end)

  On('MAIL_SEND_SUCCESS', function()
    self:_OnSent()
  end)

  On('MAIL_FAILED', function()
    sending = nil
  end)

  if _G.hooksecurefunc and _G.SendMail then
    hooksecurefunc('SendMail', function(recipient)
      local success, message = pcall(self._OnSend, self, recipient)
      if not success then
        geterrorhandler()(message)
      end
    end)
  end

  self:ScanBags()
  self:ScanWorn()
end
