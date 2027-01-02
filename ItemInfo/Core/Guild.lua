local _, ns = ...

-- Gives the player's other characters their full names, from the guild's
-- roster, and takes back what earlier versions shared with the guild.
--
-- Earlier versions sent the recipes and wishlists of the player's characters
-- to the ItemInfo users of the guild, who keep them for a month. So the guild
-- is told once to forget them, over addon messages:
--
--   X1;<name>,...   forget the recipes of these characters
--   Y1;<name>,...   forget their wishlists

local Guild = {}
ns.Guild = Guild

local PREFIX = 'ItemInfo'
-- The others have forgotten by then what was not taken back
local maxAge = 30 * 24 * 60 * 60

local function Send(message)
  if C_ChatInfo and C_ChatInfo.SendAddonMessage then
    pcall(C_ChatInfo.SendAddonMessage, PREFIX, message, 'GUILD')
  end
end

-- Sends a list of names in as few messages as it fits in
local function SendNames(kind, names)
  local line = ''

  for _, name in ipairs(names) do
    if line ~= '' and #line + #name > 240 then
      Send(kind .. ';' .. line)
      line = ''
    end

    line = line == '' and name or line .. ',' .. name
  end

  Send(kind .. ';' .. line)
end

-- Reads the names of the guild's members
function Guild:_ReadRoster()
  local count = _G.GetNumGuildMembers and GetNumGuildMembers() or 0
  if count == 0 or _G.GetGuildRosterInfo == nil then
    return
  end

  local roster = {}

  for index = 1, count do
    local name, _, _, _, _, _, _, _, _, _, class = GetGuildRosterInfo(index)

    if name ~= nil then
      name = Ambiguate(name, 'none')
      local first = name:match('^[^ ]+')
      roster[first] = roster[first] or {}
      table.insert(roster[first], { name = name, class = class })
    end
  end

  self.roster = roster
end

-- Returns a character's full name. Forever's characters have a surname, which
-- the guild's roster gives, while they are saved by their first names. Of
-- several members of a first name, the class tells them apart.
function Guild:GetFullName(name, class)
  local matches = {}

  for _, member in ipairs(self.roster[name] or {}) do
    if class == nil or member.class == nil or member.class == class then
      matches[#matches + 1] = member.name
    end
  end

  return #matches == 1 and matches[1] or name
end

-- Tells the guild the player is in to forget what was shared with it, once
function Guild:_Withdraw()
  local old = self.old
  if old == nil or not IsInGuild() or InCombatLockdown() then
    return
  end

  local guildName = _G.GetGuildInfo and (GetGuildInfo('player'))
  if guildName == nil then
    return
  end

  local _, _, realm = ns.Professions:_GetPlayer()
  local key = realm .. '-' .. guildName
  if old.withdrawn[key] then
    return
  end

  local names = {}
  for name, character in pairs(ns.Professions.saved.characters[realm]) do
    if character.guild == guildName then
      names[#names + 1] = name
    end
  end

  if #names == 0 then
    return
  end

  table.sort(names)

  if old.share then
    SendNames('X1', names)
  end

  if old.shareWishlist then
    SendNames('Y1', names)
  end

  old.withdrawn[key] = true
end

-- Drops what earlier versions saved to share and received from the guild.
-- What is needed to take the sharing back is kept for a month.
function Guild:_Retire(saved)
  local old = saved.guildShare

  if old ~= nil then
    -- Whoever had stopped sharing recipes didn't share a wishlist either
    if old.shareWishlist == nil then
      old.shareWishlist = old.share
    end

    old.guilds, old.wishlists, old.tabs = nil, nil, nil
    old.withdrawn = old.withdrawn or {}
    old.since = old.since or time()

    if (old.share or old.shareWishlist) and time() - old.since <= maxAge then
      self.old = old
      return
    end
  end

  self.old, saved.guildShare = nil, nil

  for _, characters in pairs(saved.characters) do
    for _, character in pairs(characters) do
      character.guild, character.wishlist = nil, nil
    end
  end
end

function Guild:Init(saved)
  self.roster = self.roster or {}
  self:_Retire(saved)

  if not self.isListening then
    self.isListening = true

    ns.On('GUILD_ROSTER_UPDATE', function()
      self:_ReadRoster()
      self:_Withdraw()
    end)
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

    self:_Withdraw()
  end)
end
