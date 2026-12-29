local ADDON, ns = ...

local L = ns.L
local Scanner = ns.Scanner

-- Scans for items in the background. An update only queries the items that
-- are missing, a rebuild discards the database first.
local function StartScan(rebuild, recheck)
  local isStarted = Scanner:Start(rebuild, function(itemCount)
    ns.Print(L['The item database has been updated (%d items).']:format(itemCount))
  end, recheck)

  if isStarted then
    ns.Print(L['Scanning items in the background, those found so far can be searched meanwhile.'])
  else
    ns.Print(L['Scanning items... %d%%']:format(math.floor(Scanner:GetProgress() * 100)))
  end
end

-- The words of '/iteminfo compare share'
local SHARE_CHANNELS = {
  party = 'party', p = 'party',
  raid = 'raid', r = 'raid',
  guild = 'guild', g = 'guild',
  whisper = 'whisper', w = 'whisper',
}

-- Handles '/iteminfo', followed by nothing, an item's name, link or ID, or a
-- command
local function OnSlashCommand(message)
  local text = ns.Trim(message or '')
  local command = text:lower()

  if text == '' then
    ns.UI:Toggle()
  elseif command == 'update' or command == 'scan' then
    StartScan(false, true)
  elseif command == 'rebuild' then
    StartScan(true)
  elseif command == 'minimap' then
    ns.MinimapButton:Toggle()
  elseif command == 'guildstatus' then
    ns.Guild:PrintStatus()
  elseif command == 'settings' or command == 'options' or command == 'config' then
    ns.TooltipSettings:Toggle()
  elseif command == 'tooltip' then
    ns.Print(ns.Tooltip:Toggle() and L['Item tooltips: on'] or L['Item tooltips: off'])
  elseif command == 'chat' then
    ns.Print(ns.ChatComplete:Toggle() and L['Item names in chat: on'] or L['Item names in chat: off'])
  elseif command == 'questitems' then
    ns.Print(ns.Tooltip:ToggleQuestItems() and L['Finished quest items in tooltips: on']
               or L['Finished quest items in tooltips: off'])
  elseif command == 'creature' or command:match('^creature%s') then
    local mode = ns.Trim(command:sub(9))

    if mode ~= '' and not ns.Tooltip:SetCreatureMode(mode) then
      ns.Print('/iteminfo creature ' .. table.concat(ns.Tooltip.CREATURE_MODES, '|'))
    else
      ns.Print(L['Creature tooltips: %s']:format(ns.Tooltip:GetCreatureModeText()))
    end
  elseif command == 'forget' or command:match('^forget%s') then
    local name = ns.Trim(text:sub(7))
    local forgotten = name ~= '' and ns.Inventory:Forget(name)

    if forgotten then
      ns.Print(L['The items of %s are forgotten.']:format(forgotten))
    else
      ns.Print('/iteminfo forget ' .. L['<name> - forget the items of a character that is gone'])
    end
  elseif command == 'wishlist' then
    ns.UI:ShowWishlist()
  elseif command == 'shop' or command == 'shopping' then
    ns.ShoppingFrame:Toggle()
  elseif command == 'map' then
    ns.Print(ns.MapPins:Toggle() and L['Wishlist pins on the map: on'] or L['Wishlist pins on the map: off'])
  elseif command == 'guild' then
    ns.Print(ns.Guild:ToggleSharing() and L['Sharing your recipes and wishlist with your guild: on']
               or L['Sharing your recipes and wishlist with your guild: off'])
  elseif command == 'professions' then
    ns.GuildFrame:Toggle()
  elseif command == 'wishlists' then
    ns.GuildWishlistFrame:Toggle()
  elseif command == 'news' then
    ns.WhatsNew:Show()
  elseif command == 'alerts' then
    ns.Print(ns.Wishlist:ToggleAlerts() and L['Wishlist alerts: on'] or L['Wishlist alerts: off'])
  elseif command == 'target' then
    local npcId = ns.Creature:GetUnitNpcId('target')

    if npcId ~= nil and ns.Creature:GetDrops(npcId) ~= nil then
      ns.UI:ShowCreature(npcId, UnitName('target'))
    else
      ns.Print(L['Nothing is known to drop from your target.'])
    end
  elseif command == 'click' or command:match('^click%s') then
    local modifier = ns.Trim(command:sub(6))
    local isSet, reason = true, nil

    if modifier ~= '' then
      isSet, reason = ns.Lookup:SetModifier(modifier)
    end

    if not isSet then
      ns.Print(reason or '/iteminfo click ' .. table.concat(ns.Lookup.MODIFIERS, '|'))
    else
      ns.Print(L['Look-up click: %s']:format(ns.Lookup:GetModifierText()))
    end
  elseif command == 'compareclick' or command:match('^compareclick%s') then
    local modifier = ns.Trim(command:sub(13))
    local isSet, reason = true, nil

    if modifier ~= '' then
      isSet, reason = ns.Lookup:SetCompareModifier(modifier)
    end

    if not isSet then
      ns.Print(reason or '/iteminfo compareclick ' .. table.concat(ns.Lookup.MODIFIERS, '|'))
    else
      ns.Print(L['Compare click: %s']:format(ns.Lookup:GetCompareModifierText()))
    end
  elseif command == 'compare share' or command:match('^compare share%s') then
    -- The name is taken as typed
    local channel, target = ns.Trim(text:sub(14)):match('^(%S*)%s*(%S*)')
    channel = SHARE_CHANNELS[channel:lower()]

    if channel == nil then
      ns.Print('/iteminfo compare share party|raid|guild|w <' .. L['name'] .. '>')
    else
      ns.Share:Send(channel, target)
    end
  elseif command == 'compare' then
    if ns.Compare:GetCount() > 0 then
      ns.CompareFrame:Toggle()
    else
      ns.Print(L['Nothing to compare yet. Add items with the Compare button beside the wishlist star.'])
    end
  elseif command == 'help' or command == '?' then
    ns.Print('/iteminfo - ' .. L['open or close the window'])
    ns.Print('/iteminfo <' .. L['name, link or ID'] .. '> - ' .. L['look up an item'])
    ns.Print('/iteminfo update - ' .. L['look for new items'])
    ns.Print('/iteminfo rebuild - ' .. L['rebuild the item database'])
    ns.Print('/iteminfo minimap - ' .. L['show or hide the minimap button'])
    ns.Print('/iteminfo settings - ' .. L['choose what item tooltips show, and how much'])
    ns.Print('/iteminfo tooltip - ' .. L['show or hide crafting info in item tooltips'])
    ns.Print('/iteminfo chat - ' .. L['turn the item names in chat on or off'])
    ns.Print('/iteminfo questitems - ' .. L['tell in item tooltips when a quest item is no longer needed'])
    ns.Print('/iteminfo click ' .. table.concat(ns.Lookup.MODIFIERS, '|') .. ' - ' ..
               L['the click that looks up an item'])
    ns.Print('/iteminfo creature ' .. table.concat(ns.Tooltip.CREATURE_MODES, '|') .. ' - ' ..
               L['what creature tooltips show of their drops'])
    ns.Print('/iteminfo target - ' .. L['list what your target drops'])
    ns.Print('/iteminfo wishlist - ' .. L['open your wishlist'])
    ns.Print('/iteminfo shop - ' .. L['open or close the shopping list'])
    ns.Print('/iteminfo compare - ' .. L['open or close the comparison'])
    ns.Print('/iteminfo compare share party|raid|guild|w <' .. L['name'] .. '> - ' ..
               L['share the comparison in chat'])
    ns.Print('/iteminfo compareclick ' .. table.concat(ns.Lookup.MODIFIERS, '|') .. ' - ' ..
               L['the click that adds an item to compare'])
    ns.Print('/iteminfo alerts - ' .. L['turn the wishlist alerts on or off'])
    ns.Print('/iteminfo map - ' .. L['show or hide wishlist pins on the world map'])
    ns.Print('/iteminfo forget ' .. L['<name> - forget the items of a character that is gone'])
    ns.Print('/iteminfo guild - ' .. L['share your recipes and wishlist with your guild, or stop'])
    ns.Print('/iteminfo professions - ' .. L['open or close the guild professions'])
    ns.Print('/iteminfo wishlists - ' .. L['open or close the guild wishlists'])
    ns.Print('/iteminfo news - ' .. L['what is new in this version'])
  else
    -- An item link, as inserted by a shift-click, or a bare item ID
    local itemId = tonumber(text:match('item:(%d+)') or text:match('^%d+$'))

    if itemId ~= nil and ns.GetItemInfoInstant(itemId) ~= nil then
      ns.UI:ShowItem(itemId)
    else
      ns.UI:Open(text)
    end
  end
end

-- The bootstrap waits for login, by then the saved variables are loaded
ns.On('PLAYER_LOGIN', function()
  -- Nothing saved yet means a fresh install, rather than an update
  local isFirstRun = _G.ItemInfoDB == nil or next(_G.ItemInfoDB) == nil

  _G.ItemInfoDB = _G.ItemInfoDB or {}
  _G.ItemInfoCharDB = _G.ItemInfoCharDB or {}
  local saved = _G.ItemInfoDB

  ns.Theme:Init(saved)
  ns.Window:Init(saved)
  Scanner:Init(saved)
  ns.DB:Init(saved)
  ns.Merchant:Init(saved)
  ns.Professions:Init(saved)
  ns.Guild:Init(saved)
  ns.Wishlist:Init(_G.ItemInfoCharDB)
  ns.Shopping:Init(_G.ItemInfoCharDB, saved)
  ns.Inventory:Init(saved)
  ns.Tooltip:Init(saved)
  ns.TooltipSettings:Init()
  ns.Lookup:Init(saved)
  ns.ChatComplete:Init(saved)
  ns.Version:Init()
  ns.MinimapButton:Init(saved)
  ns.MapPins:Init(saved)
  ns.WhatsNew:Init(saved, isFirstRun)

  _G.SLASH_ITEMINFO1 = '/iteminfo'
  _G.SLASH_ITEMINFO2 = '/ii'
  _G.SlashCmdList.ITEMINFO = OnSlashCommand

  -- The database is only scanned on its own when it's empty, to finish a
  -- scan that was interrupted, or after a patch, which may have added items.
  -- Otherwise it's updated on request.
  -- Either way, the state of the database is reported once the chat has
  -- settled after login.
  local needsScan = Scanner:IsIncomplete() or Scanner:IsStale()

  C_Timer.After(5, function()
    if needsScan then
      StartScan(false)
    else
      ns.Print(L['The item database is up to date (%d items, %d recipes).']:format(
                 Scanner:GetItemCount(), ns.DB:GetRecipeCount()))
    end
  end)
end)

-- Lets other addons and macros open the encyclopedia
_G.ItemInfo = {
  Toggle = function()
    ns.UI:Toggle()
  end,
  Search = function(text)
    ns.UI:Open(text)
  end,
  ShowItem = function(itemId)
    ns.UI:ShowItem(itemId)
  end,
  ShowWishlist = function()
    ns.UI:ShowWishlist()
  end,
  -- Adds an item to the wishlist or removes it, returns whether it's on it
  ToggleWishlist = function(itemId)
    local isWanted = ns.Wishlist:Toggle(itemId)
    ns.UI:OnWishlistChanged()
    return isWanted
  end,
  -- Adds an item to the comparison or takes it out, returns whether it's in
  ToggleCompare = function(itemId)
    return ns.Compare:Toggle(itemId)
  end,
  ShowCompare = function()
    ns.CompareFrame:Show()
  end,
  -- Used by the key binding
  LookUpHovered = function()
    ns.Lookup:LookUpHovered()
  end,
}
