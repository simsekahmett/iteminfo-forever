local _, ns = ...

-- Shares the recipes of the player's characters with the guild, so that a
-- tooltip tells who in the guild knows a recipe or can make an item.
--
-- The ItemInfo users of a guild exchange the recipes their characters know,
-- over addon messages, with the prefix of the version check:
--
--   S1;<name>=<digest>,...   the characters a client shares, each with a
--                            digest of its recipes
--   Q1;<name>,...            asks the owner of characters for their recipes
--   D1;<name>;<digest>;<part>;<parts>;<text>
--                            a character's recipes, to the guild, in parts
--   X1;<name>,...            the owner stopped sharing these characters
--
-- After login, a client announces its characters to the guild, and every
-- other client answers with its own, by whisper. Each side asks only for the
-- characters it has no recipes of, or older ones, so the recipes are sent
-- once, and again only when the character learns a new one.
--
-- The wishlists are shared the same way, with W1 to announce them, A1 to ask
-- for one, L1 for the list itself and Y1 to withdraw it.
--
-- A character is shared while it is in the guild the player is in now: the
-- alts of other guilds stay out of it. The recipes received are kept by realm
-- and guild, until the character has not been announced for a month.

local L = ns.L
local DB = ns.DB

local Guild = {}
ns.Guild = Guild

local PREFIX = 'ItemInfo'

-- The characters announced again after a recipe is learnt, at most this
-- often, in seconds
local announceDelay = 30
-- A character's recipes are sent to the guild at most this often
local sendInterval = 30
-- The owner of a character is asked for its recipes at most this often
local askInterval = 120
-- A character still missing is asked for again after this long, in seconds,
-- at most this many times in all
local retryDelay = 45
local maxAsks = 3
-- Addon messages are throttled by the game, they are sent one at a time
local messageInterval = 1
-- The length of the recipes in each part, leaving room for the header
local partLength = 200
-- A character's recipes are given up on when parts are still missing after
-- this long, and are not taken in more than this many parts
local partTimeout = 120
local maxParts = 60
-- Characters that have not been announced for this long are forgotten
local maxAge = 30 * 24 * 60 * 60

local DIGITS = '0123456789abcdefghijklmnopqrstuvwxyz'

local function Base36(number)
  if number == 0 then
    return '0'
  end

  local text = ''
  while number > 0 do
    local digit = number % 36
    text = DIGITS:sub(digit + 1, digit + 1) .. text
    number = math.floor(number / 36)
  end

  return text
end

-- Returns a short digest of a text, that changes whenever the text does
local function Digest(text)
  local hash = 5381

  for index = 1, #text do
    hash = (hash * 33 + text:byte(index)) % 4294967291
  end

  return Base36(hash)
end

-- Returns the recipes of a character as text: its class, then the spells
-- it knows in base 36, in order, so that the same recipes give the same text
local function Serialize(character)
  local spells = {}

  for _, known in pairs(character.known or {}) do
    for spellId in pairs(known) do
      spells[#spells + 1] = spellId
    end
  end

  table.sort(spells)

  for index, spellId in ipairs(spells) do
    spells[index] = Base36(spellId)
  end

  return (character.class or '') .. ':' .. table.concat(spells, ','), #spells
end

-- Returns the class and the known spells of a character's text, nil if it
-- is not one. Spells the recipe data doesn't list are left out.
local function Parse(text)
  local class, list = text:match('^(%u*):([%w,]*)$')
  if class == nil then
    return nil
  end

  local known = {}

  for code in list:gmatch('[^,]+') do
    local spellId = tonumber(code, 36)

    if spellId ~= nil and ns.Data.spells[spellId] ~= nil then
      known[spellId] = true
    end
  end

  return class ~= '' and class or nil, known
end

local function Changed()
  if ns.GuildFrame then
    ns.GuildFrame.isDirty = true
  end

  if ns.GuildWishlistFrame then
    ns.GuildWishlistFrame.isDirty = true
  end
end

-- Returns the items of a wishlist's text, nil if it is not one
local function ParseWishlist(text)
  local class, list = text:match('^(%u*):([%w,]*)$')
  if class == nil then
    return nil
  end

  local items = {}

  for code in list:gmatch('[^,]+') do
    local itemId = tonumber(code, 36)

    if itemId ~= nil and itemId > 0 then
      items[itemId] = true
    end
  end

  return class ~= '' and class or nil, items
end

-- Returns a character's wishlist as text, as its recipes are, and nil for a
-- character that never had one. An emptied list is still told, so that the
-- others drop the items.
local function SerializeWishlist(character)
  if character.wishlist == nil then
    return nil
  end

  local items = {}

  for itemId in pairs(character.wishlist) do
    items[#items + 1] = itemId
  end

  table.sort(items)

  for index, itemId in ipairs(items) do
    items[index] = Base36(itemId)
  end

  return (character.class or '') .. ':' .. table.concat(items, ',')
end

-- What is shared: the kinds of its messages, where what is received is kept,
-- and how a character's is written and read
local RECIPES = {
  announce = 'S1', ask = 'Q1', data = 'D1', withdraw = 'X1',
  store = 'guilds', flag = 'share', field = 'known', parse = Parse,
  serialize = function(character)
    local text, count = Serialize(character)
    return count > 0 and text or nil
  end,
}

local WISHLISTS = {
  announce = 'W1', ask = 'A1', data = 'L1', withdraw = 'Y1',
  store = 'wishlists', flag = 'shareWishlist', field = 'items', parse = ParseWishlist,
  serialize = SerializeWishlist,
}

local KINDS = { RECIPES, WISHLISTS }

-- A message the game refuses for sending too much is sent again, this many
-- times at most, this many seconds later
local maxSendTries = 6
local sendRetryDelay = 3
-- The characters still missing after every ask are asked for again this
-- often, at most this many times
local recoverInterval = 300
local maxRecoveries = 6

-- Sends an addon message, returns whether the game turned it down for
-- sending too much, so that it is worth sending again
local function Send(message, channel, target)
  if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then
    return false
  end

  local success, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, message, channel, target)
  if not success then
    return false
  end

  -- Older clients tell nothing, newer ones a number
  local results = Enum and Enum.SendAddonMessageResult
  if results ~= nil and type(result) == 'number' then
    return result == results.AddonMessageThrottle or result == results.ChannelThrottle
  end

  return false
end

local function GetGuildName()
  if not IsInGuild() then
    return nil
  end

  return _G.GetGuildInfo and (GetGuildInfo('player')) or nil
end

------------------------------------------
-- Characters
------------------------------------------

-- Returns the player's characters on the realm, by name
function Guild:_GetOwn()
  local _, _, realm = ns.Professions:_GetPlayer()
  return ns.Professions.saved.characters[realm], realm
end

-- Records the guild the player is in, and returns it. The name is not known
-- until the game has loaded the guild, which takes a while after login, and
-- on some clients longer than that. Until it is, the guild the character was
-- last seen in stands in for it, the real name replaces it when it comes.
function Guild:_ReadGuild()
  local player = ns.Professions:_GetPlayer()
  local name = GetGuildName()

  if name ~= nil then
    player.guild = name
  elseif not IsInGuild() then
    player.guild = nil
  else
    name = player.guild
  end

  self.guildName = name
  return name
end

-- Reads the guild again, and announces what is shared when the guild is a
-- different one than before, or the first to be known
function Guild:_Refresh()
  local before = self.guildName

  if self:_ReadGuild() ~= nil and before ~= self.guildName then
    self:_AnnounceAll()
  end
end

-- Looks for the guild's name again every so often, as long as the game has
-- not told it
function Guild:_WatchGuild(attempt)
  if not IsInGuild() or attempt > 12 or GetGuildName() ~= nil then
    return
  end

  C_Timer.After(10, function()
    self:_Refresh()
    self:_WatchGuild(attempt + 1)
  end)
end

-- Tells where the sharing stands, for a player who finds that it does not work
function Guild:PrintStatus()
  local own = self:_GetOwn()
  local realName = GetGuildName()
  local function Count(kind, store)
    local count = 0
    for _ in pairs(store or {}) do
      count = count + 1
    end
    return count
  end

  ns.Print(string.format('Guild: %s (the game says %s), in a guild: %s',
                         tostring(self.guildName), tostring(realName), tostring(IsInGuild() and true or false)))
  ns.Print(string.format('Sharing recipes: %s, wishlist: %s',
                         tostring(self:IsSharingRecipes()), tostring(self:IsSharingWishlist())))

  for name, character in pairs(own) do
    local _, count = Serialize(character)
    ns.Print(string.format('  %s: guild %s, %d recipes, %d wishlist items, shared: %s', name,
                           tostring(character.guild), count, Count(nil, character.wishlist),
                           tostring(self:_GetShared()[name] ~= nil)))
  end

  ns.Print(string.format('Received: %d characters with recipes, %d with a wishlist; %d messages waiting',
                         Count(nil, self:_GetStore()), Count(nil, self:_GetStore(WISHLISTS)), #self.queue))
end

-- Returns the characters of the player that are shared with the guild, by
-- name, with their text and digest: { text, digest }
function Guild:_GetShared(kind)
  local shared = {}

  if not self.saved[(kind or RECIPES).flag] or self.guildName == nil then
    return shared
  end

  for name, character in pairs(self:_GetOwn()) do
    if character.guild == self.guildName then
      local text = (kind or RECIPES).serialize(character)

      if text ~= nil then
        shared[name] = { text = text, digest = Digest(text) }
      end
    end
  end

  return shared
end

-- Returns what was received from the guild the player is in, by name: the
-- recipes, unless another kind is given
function Guild:_GetStore(kind)
  if self.guildName == nil then
    return nil
  end

  local _, realm = self:_GetOwn()
  local guilds = self.saved[(kind or RECIPES).store]
  guilds[realm] = guilds[realm] or {}
  guilds[realm][self.guildName] = guilds[realm][self.guildName] or {}

  return guilds[realm][self.guildName]
end

-- Forgets the characters that have not been announced for a long time
function Guild:_Prune()
  local now = time()

  for _, kind in ipairs(KINDS) do
    local realms = self.saved[kind.store]

    for realm, guilds in pairs(realms) do
      for guildName, characters in pairs(guilds) do
        for name, character in pairs(characters) do
          if now - (character.seen or 0) > maxAge then
            characters[name] = nil
          end
        end

        if next(characters) == nil then
          guilds[guildName] = nil
        end
      end

      if next(guilds) == nil then
        realms[realm] = nil
      end
    end
  end
end

-- Reads which members of the guild are online
function Guild:_ReadRoster()
  local count = _G.GetNumGuildMembers and GetNumGuildMembers() or 0
  if count == 0 or _G.GetGuildRosterInfo == nil then
    return
  end

  local online, roster = {}, {}

  for index = 1, count do
    local name, _, _, _, _, _, _, _, isOnline, _, class = GetGuildRosterInfo(index)

    if name ~= nil then
      name = Ambiguate(name, 'none')
      -- The first name, by which the characters are shared
      local first = name:match('^[^ ]+')
      roster[first] = roster[first] or {}
      table.insert(roster[first], { name = name, class = class })

      if isOnline then
        online[name] = true
      end
    end
  end

  self.online, self.roster = online, roster
  Changed()
  Changed()
end

-- Returns a character's full name, and whether it is online. Forever's
-- characters have a surname, which the game's roster and the sender of a
-- message give, while the characters are shared by their first names. Of
-- several members of a first name, the class tells them apart, then the
-- surname of the character that shared it, 'by'.
function Guild:_Resolve(name, class, by)
  local full = name

  if by ~= nil and by:sub(1, #name + 1) == name .. ' ' then
    full = by
  else
    local matches = {}

    for _, member in ipairs(self.roster[name] or {}) do
      if class == nil or member.class == nil or member.class == class then
        matches[#matches + 1] = member.name
      end
    end

    local surname = by ~= nil and by:match(' .+$')

    if #matches > 1 and surname then
      for _, match in ipairs(matches) do
        if match == name .. surname then
          matches = { match }
          break
        end
      end
    end

    if #matches == 1 then
      full = matches[1]
    end
  end

  return full, self.online[full] == true
end

------------------------------------------
-- Messages
------------------------------------------

-- Sends the queued messages one at a time, and none in combat, when addon
-- messages may be refused
function Guild:_Pump()
  if self.isPumping then
    return
  end

  self.isPumping = true

  local function Step()
    if InCombatLockdown() then
      C_Timer.After(2, Step)
      return
    end

    local message = self.queue[1]
    local delay = messageInterval

    if message ~= nil then
      -- A refused message stays first in line, the ones after it wait
      message[4] = (message[4] or 0) + 1

      if Send(message[1], message[2], message[3]) and message[4] < maxSendTries then
        delay = sendRetryDelay
      else
        table.remove(self.queue, 1)
      end
    end

    if #self.queue > 0 then
      C_Timer.After(delay, Step)
    else
      self.isPumping = false
    end
  end

  Step()
end

function Guild:_Queue(message, channel, target)
  self.queue[#self.queue + 1] = { message, channel, target }
  self:_Pump()
end

-- Sends a list in as few messages as it fits in
function Guild:_QueueList(kind, items, channel, target)
  local line = ''

  for _, item in ipairs(items) do
    if line ~= '' and #line + #item > 240 then
      self:_Queue(kind .. ';' .. line, channel, target)
      line = ''
    end

    line = line == '' and item or line .. ',' .. item
  end

  if line ~= '' or #items == 0 then
    self:_Queue(kind .. ';' .. line, channel, target)
  end
end

-- Returns the shared characters with their digests, in order
function Guild:_GetAnnouncement(kind)
  local items = {}

  for name, character in pairs(self:_GetShared(kind)) do
    items[#items + 1] = name .. '=' .. character.digest
  end

  table.sort(items)
  return items
end

-- Announces the shared characters and their digests. An empty announcement
-- to the guild still asks the others for theirs.
function Guild:_Announce(kind, channel, target)
  local items = self:_GetAnnouncement(kind)
  local text = table.concat(items, ',')

  -- The same announcement to the guild is not repeated so soon
  if channel == 'GUILD' then
    local last = self.announced[kind]
    if last ~= nil and text == last.text and GetTime() - last.at < announceDelay then
      return
    end

    self.announced[kind] = { text = text, at = GetTime() }
  end

  self:_QueueList(kind.announce, items, channel, target)
end

-- Announces everything shared
function Guild:_AnnounceAll()
  for _, kind in ipairs(KINDS) do
    self:_Announce(kind, 'GUILD')
  end
end

-- Sends a character's recipes or wishlist to the guild, in parts
function Guild:_SendData(kind, name)
  local character = self:_GetShared(kind)[name]
  local key = kind.data .. name
  if character == nil or GetTime() - (self.sentAt[key] or -math.huge) < sendInterval then
    return
  end

  self.sentAt[key] = GetTime()

  local text = character.text
  local parts = math.max(1, math.ceil(#text / partLength))

  for part = 1, parts do
    local slice = text:sub((part - 1) * partLength + 1, part * partLength)
    self:_Queue(string.format('%s;%s;%s;%d;%d;%s', kind.data, name, character.digest, part, parts, slice), 'GUILD')
  end
end

-- Announces the characters again once a recipe has been learnt or a wishlist
-- edited, if what they share has changed
function Guild:_QueueCheck()
  if self.isCheckQueued or self.guildName == nil then
    return
  end

  self.isCheckQueued = true
  C_Timer.After(announceDelay, function()
    self.isCheckQueued = false

    for _, kind in ipairs(KINDS) do
      local last = self.announced[kind]

      if last ~= nil and table.concat(self:_GetAnnouncement(kind), ',') ~= last.text then
        self:_Announce(kind, 'GUILD')
      end
    end
  end)
end

-- Asks a client for the characters whose data has not arrived. The data goes
-- to the whole guild, where a client in a loading screen or in combat misses
-- it, so the ones still missing are asked for again after a while.
function Guild:_Ask(kind, wanted, sender, attempt)
  local names = {}

  for name, digest in pairs(wanted) do
    local character = self:_GetStore(kind) and self:_GetStore(kind)[name]

    if character == nil or character.digest ~= digest then
      self.askedAt[kind.ask .. name] = GetTime()
      names[#names + 1] = name
    end
  end

  if #names == 0 then
    return
  end

  table.sort(names)
  self:_QueueList(kind.ask, names, 'WHISPER', sender)

  if attempt < maxAsks then
    C_Timer.After(retryDelay, function()
      self:_Ask(kind, wanted, sender, attempt + 1)
    end)
  else
    -- Given up for now, _Recover asks again later
    for _, name in ipairs(names) do
      local key = kind.ask .. name
      local before = self.pending[key]
      self.pending[key] = {
        kind = kind, name = name, digest = wanted[name], sender = sender, rounds = before and before.rounds or 0,
      }
    end
  end
end

-- Asks again for the characters that still have not arrived after all the
-- asks, as long as it is worth it: the owner may have been busy, or not have
-- known its guild yet
function Guild:_Recover()
  local asks = {}

  for key, pending in pairs(self.pending) do
    local store = self:_GetStore(pending.kind)
    local character = store and store[pending.name]

    if store == nil then
      -- The guild is not known yet, nothing can be told
    elseif (character ~= nil and character.digest == pending.digest) or pending.rounds >= maxRecoveries then
      self.pending[key] = nil
    else
      pending.rounds = pending.rounds + 1
      local id = pending.kind.ask .. ';' .. pending.sender
      asks[id] = asks[id] or { kind = pending.kind, sender = pending.sender, wanted = {} }
      asks[id].wanted[pending.name] = pending.digest
    end
  end

  for _, ask in pairs(asks) do
    self:_Ask(ask.kind, ask.wanted, ask.sender, 1)
  end
end

-- Looks for what is missing every so often, as long as the player is in a guild
function Guild:_WatchMissing()
  C_Timer.After(recoverInterval, function()
    if IsInGuild() then
      self:_Recover()
    end

    self:_WatchMissing()
  end)
end

function Guild:_OnAnnounce(kind, list, channel, sender)
  local store, own = self:_GetStore(kind), self:_GetOwn()
  if store == nil then
    return
  end

  local wanted, isWanted = {}, false

  for name, digest in list:gmatch('([^,=]+)=([%w]+)') do
    if own[name] == nil then
      local character = store[name]

      if character ~= nil and character.digest == digest then
        character.seen = time()
      elseif GetTime() - (self.askedAt[kind.ask .. name] or -math.huge) >= askInterval then
        wanted[name] = digest
        isWanted = true
      end
    end
  end

  if isWanted then
    self:_Ask(kind, wanted, sender, 1)
  end

  -- A client that just logged in is told about the characters shared here,
  -- whispers are not answered, or two clients would answer each other
  if channel == 'GUILD' and next(self:_GetShared(kind)) ~= nil then
    self:_Announce(kind, 'WHISPER', sender)
  end
end

function Guild:_OnRequest(kind, list)
  for name in list:gmatch('[^,]+') do
    self:_SendData(kind, name)
  end
end

function Guild:_OnData(kind, name, digest, part, parts, text, sender)
  local store = self:_GetStore(kind)
  if store == nil or self:_GetOwn()[name] ~= nil then
    return
  end

  if store[name] ~= nil and store[name].digest == digest then
    store[name].seen = time()
    return
  end

  if parts < 1 or parts > maxParts or part < 1 or part > parts then
    return
  end

  local key = kind.data .. ';' .. sender .. ';' .. name .. ';' .. digest
  local buffer = self.buffers[key]

  if buffer == nil or GetTime() - buffer.startedAt > partTimeout then
    buffer = { startedAt = GetTime(), parts = {}, count = 0 }
    self.buffers[key] = buffer
  end

  if buffer.parts[part] == nil then
    buffer.parts[part] = text
    buffer.count = buffer.count + 1
  end

  if buffer.count < parts then
    return
  end

  self.buffers[key] = nil
  local whole = table.concat(buffer.parts, '', 1, parts)

  if Digest(whole) ~= digest then
    return
  end

  local class, content = kind.parse(whole)
  if content ~= nil then
    store[name] = { class = class, by = sender, digest = digest, seen = time(), [kind.field] = content }
    Changed()
  end
end

function Guild:_OnWithdraw(kind, list, sender)
  local store = self:_GetStore(kind)
  if store == nil then
    return
  end

  for name in list:gmatch('[^,]+') do
    if store[name] ~= nil and store[name].by == sender then
      store[name] = nil
      Changed()
    end
  end
end

function Guild:_Receive(text, channel, sender)
  if ns.IsSecret(text) or ns.IsSecret(sender) or type(text) ~= 'string' or type(sender) ~= 'string' then
    return
  end

  local message, rest = text:match('^(%u1);(.*)$')
  if message == nil then
    return
  end

  local name = Ambiguate(sender, 'none')
  if name == UnitName('player') then
    return
  end

  -- The guild name may not have been known yet at login
  self:_Refresh()

  self.online[name] = true

  for _, kind in ipairs(KINDS) do
    if message == kind.announce then
      self:_OnAnnounce(kind, rest, channel, sender)
    elseif message == kind.ask and channel == 'WHISPER' then
      self:_OnRequest(kind, rest)
    elseif message == kind.data and channel == 'GUILD' then
      local character, digest, part, parts, slice = rest:match('^([^;]+);(%w+);(%d+);(%d+);(.*)$')

      if character ~= nil then
        self:_OnData(kind, character, digest, tonumber(part), tonumber(parts), slice, name)
      end
    elseif message == kind.withdraw and channel == 'GUILD' then
      self:_OnWithdraw(kind, rest, name)
    end
  end
end

------------------------------------------
-- Public
------------------------------------------

local function ByPresence(a, b)
  if a.online ~= b.online then
    return a.online
  end

  return a.name < b.name
end

-- Returns the guild's characters that know a spell, but the player's own,
-- those online first, then by name: { name, class, online, by }
function Guild:GetCrafters(spellId)
  local store = self:_GetStore()
  local crafters = {}

  if store == nil then
    return crafters
  end

  local own = self:_GetOwn()

  for name, character in pairs(store) do
    if own[name] == nil and character.known ~= nil and character.known[spellId] then
      local full, online = self:_Resolve(name, character.class, character.by)

      crafters[#crafters + 1] = {
        name = full,
        class = character.class,
        online = online,
        -- An alt is reached through the character that shared it
        by = character.by,
      }
    end
  end

  table.sort(crafters, ByPresence)

  return crafters
end

-- Returns how many recipes of a profession are among those known
local function CountRecipes(known, profession)
  local count = 0

  for spellId in pairs(known) do
    if DB:GetSpell(spellId) == profession then
      count = count + 1
    end
  end

  return count
end

-- Returns the guild's characters, but the player's own, that share recipes of
-- a spell's profession without knowing the spell: { name, class, online }.
-- The skill is not shared, so some of them may not be able to learn it yet.
function Guild:GetLacking(spellId)
  local store = self:_GetStore()
  local profession = DB:GetSpell(spellId)
  local lacking = {}

  if store == nil or profession == nil then
    return lacking
  end

  local own = self:_GetOwn()

  for name, character in pairs(store) do
    if own[name] == nil and character.known ~= nil and not character.known[spellId]
      and CountRecipes(character.known, profession) > 0 then
      local full, online = self:_Resolve(name, character.class, character.by)
      lacking[#lacking + 1] = { name = full, class = character.class, online = online }
    end
  end

  table.sort(lacking, ByPresence)
  return lacking
end

-- Returns who in the guild has a profession, the player's own characters in
-- it included: { name, class, online, isOwn, by, count }, and the recipes
-- learnt from an item that none of them knows, by skill
function Guild:GetProfession(profession)
  local store = self:_GetStore()
  local members, unknown, isKnown = {}, {}, {}

  if store == nil then
    return members, unknown
  end

  local own = self:_GetOwn()

  local function Add(name, character, known, isOwn)
    local count = CountRecipes(known, profession)

    if count > 0 then
      for spellId in pairs(known) do
        isKnown[spellId] = true
      end

      local full, online = self:_Resolve(name, character.class, character.by)

      members[#members + 1] = {
        name = full, class = character.class, count = count, isOwn = isOwn, by = character.by,
        online = not isOwn and online,
      }
    end
  end

  for name, character in pairs(store) do
    if own[name] == nil and character.known ~= nil then
      Add(name, character, character.known, false)
    end
  end

  for name, character in pairs(own) do
    if character.guild == self.guildName then
      Add(name, character, (character.known or {})[profession] or {}, true)
    end
  end

  if #members > 0 then
    for _, spellId in ipairs(DB:GetProfessionSpells(profession) or {}) do
      if not isKnown[spellId] and DB:GetRecipeItems(spellId) ~= nil then
        unknown[#unknown + 1] = spellId
      end
    end
  end

  table.sort(members, ByPresence)
  return members, unknown
end

-- Returns the guild's characters, but the player's own, that have an item on
-- their wishlist: { name, class, online }
function Guild:GetWanting(itemId)
  local store = self:_GetStore(WISHLISTS)
  local wanting = {}

  if store == nil then
    return wanting
  end

  local own = self:_GetOwn()

  for name, character in pairs(store) do
    if own[name] == nil and character.items ~= nil and character.items[itemId] then
      local full, online = self:_Resolve(name, character.class, character.by)
      wanting[#wanting + 1] = { name = full, class = character.class, online = online }
    end
  end

  table.sort(wanting, ByPresence)
  return wanting
end

-- Returns the guild's characters with something on their wishlist, the
-- player's own in it included: { name, class, online, isOwn, by, items }, the
-- items in order
function Guild:GetWishlists()
  local store = self:_GetStore(WISHLISTS)
  local members = {}

  if store == nil then
    return members
  end

  local own = self:_GetOwn()

  local function Add(name, character, wanted, isOwn)
    local items = {}

    for itemId in pairs(wanted or {}) do
      items[#items + 1] = itemId
    end

    if #items > 0 then
      table.sort(items)
      local full, online = self:_Resolve(name, character.class, character.by)

      members[#members + 1] = {
        name = full, class = character.class, items = items, isOwn = isOwn, by = character.by,
        online = not isOwn and online,
      }
    end
  end

  for name, character in pairs(store) do
    if own[name] == nil then
      Add(name, character, character.items, false)
    end
  end

  for name, character in pairs(own) do
    if character.guild == self.guildName then
      Add(name, character, character.wishlist, true)
    end
  end

  table.sort(members, ByPresence)
  return members
end

-- Turns the sharing of a kind on or off. Turning it off tells the guild to
-- forget what was shared so far.
function Guild:_SetShared(kind, isOn)
  if (self.saved[kind.flag] and true or false) == isOn then
    return
  end

  if isOn then
    self.saved[kind.flag] = true

    if self.guildName ~= nil then
      self:_Announce(kind, 'GUILD')
    end

    return
  end

  local names = {}
  for name in pairs(self:_GetShared(kind)) do
    names[#names + 1] = name
  end

  table.sort(names)
  if #names > 0 then
    self:_QueueList(kind.withdraw, names, 'GUILD')
  end

  self.saved[kind.flag] = false
  self.announced[kind] = nil
end

function Guild:IsSharingRecipes()
  return self.saved.share == true
end

function Guild:SetSharingRecipes(isOn)
  self:_SetShared(RECIPES, isOn and true or false)
end

function Guild:IsSharingWishlist()
  return self.saved.shareWishlist == true
end

function Guild:SetSharingWishlist(isOn)
  self:_SetShared(WISHLISTS, isOn and true or false)
end

-- Turns all sharing off, or on when none of it is, returns whether it is on
function Guild:ToggleSharing()
  local isOn = not (self:IsSharingRecipes() or self:IsSharingWishlist())

  self:SetSharingRecipes(isOn)
  self:SetSharingWishlist(isOn)
  return isOn
end

-- Whether the game's guild window gets ItemInfo's tabs
function Guild:HasTabs()
  return self.saved.tabs ~= false
end

function Guild:SetTabs(isShown)
  self.saved.tabs = isShown and true or false

  if ns.GuildFrame then
    ns.GuildFrame:UpdateTabs()
  end
end

function Guild:Init(saved)
  saved.guildShare = saved.guildShare or { share = true, guilds = {} }
  self.saved = saved.guildShare
  -- Whoever had stopped sharing recipes doesn't share a wishlist either
  if self.saved.shareWishlist == nil then
    self.saved.shareWishlist = self.saved.share
  end
  self.saved.guilds = self.saved.guilds or {}
  self.saved.wishlists = self.saved.wishlists or {}

  self.queue = self.queue or {}
  self.online = self.online or {}
  self.roster = self.roster or {}
  self.sentAt, self.askedAt, self.buffers = {}, {}, {}
  self.announced = {}
  self.pending = {}

  self:_Prune()
  self:_ReadGuild()

  -- Another addon may have loaded the guild window before this one
  if ns.GuildFrame then
    ns.GuildFrame:UpdateTabs()
  end

  if not self.isListening then
    self.isListening = true

    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
      C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    end

    ns.On('CHAT_MSG_ADDON', function(prefix, text, channel, sender)
      if prefix == PREFIX then
        pcall(self._Receive, self, text, channel, sender)
      end
    end)

    ns.On('PLAYER_GUILD_UPDATE', function()
      self:_Refresh()
    end)

    ns.On('GUILD_ROSTER_UPDATE', function()
      self:_Refresh()
      self:_ReadRoster()
    end)

    -- The recipes may have changed
    for _, event in ipairs({ 'TRADE_SKILL_CLOSE', 'CRAFT_CLOSE', 'NEW_RECIPE_LEARNED', 'CHAT_MSG_SYSTEM' }) do
      ns.On(event, function()
        self:_QueueCheck()
      end)
    end
  end

  if not self.isWatching then
    self.isWatching = true
    self:_WatchMissing()
  end

  -- After the login messages, once the guild is loaded
  C_Timer.After(15, function()
    if not IsInGuild() then
      return
    end

    if C_GuildInfo and C_GuildInfo.GuildRoster then
      C_GuildInfo.GuildRoster()
    elseif _G.GuildRoster then
      _G.GuildRoster()
    end

    if self:_ReadGuild() ~= nil then
      self:_AnnounceAll()
    end

    self:_WatchGuild(1)
  end)
end
