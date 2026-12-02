local _, ns = ...

-- Looks an item up in the window without typing its name:
--   - a click with a modifier (Alt by default) on an item anywhere in the
--     game: bags, bank, loot, vendors, the auction house, chat links,
--   - a key binding that looks up the item under the mouse,
--   - a shift-click on an item while the window's search box has focus,
--     which fills it as it does the auction house's.
--
-- Another modifier (Ctrl-Alt by default) adds the item to the comparison.
--
-- The game's functions are only ever hooked with hooksecurefunc, which runs
-- after them and never taints the buttons that call them.

local L = ns.L

local Lookup = {}
ns.Lookup = Lookup

-- The modifiers a look-up click can use, in the order they are offered
Lookup.MODIFIERS = { 'alt', 'ctrl-alt', 'shift-alt', 'off' }

local KEYS = {
  alt = { alt = true },
  ['ctrl-alt'] = { ctrl = true, alt = true },
  ['shift-alt'] = { shift = true, alt = true },
}

local LABELS = {
  alt = 'Alt',
  ['ctrl-alt'] = 'Ctrl-Alt',
  ['shift-alt'] = 'Shift-Alt',
}

local function GetItemId(link)
  if type(link) ~= 'string' or ns.IsSecret(link) then
    return nil
  end

  return tonumber(link:match('item:(%d+)'))
end

-- Returns whether exactly the keys of a modifier are held, so that another
-- modified click, a shift-click that links the item say, is left alone
local function IsHeld(modifier)
  local keys = KEYS[modifier]

  if keys == nil then
    return false
  end

  return IsAltKeyDown() == (keys.alt == true)
    and IsControlKeyDown() == (keys.ctrl == true)
    and IsShiftKeyDown() == (keys.shift == true)
end

-- Returns the modifier a look-up click uses
function Lookup:GetModifier()
  return self.options.modifier
end

-- Sets the modifier of a look-up click. Returns false for an unknown one, or
-- one the compare click uses, and then the reason.
function Lookup:SetModifier(modifier)
  if KEYS[modifier] == nil and modifier ~= 'off' then
    return false
  end

  if modifier ~= 'off' and modifier == self.options.compare then
    return false, L['That click already adds items to compare.']
  end

  self.options.modifier = modifier
  return true
end

-- Returns the modifier of a click that adds an item to the comparison
function Lookup:GetCompareModifier()
  return self.options.compare
end

-- Sets the modifier of a compare click. Returns false for an unknown one, or
-- one the look-up click uses, and then the reason.
function Lookup:SetCompareModifier(modifier)
  if KEYS[modifier] == nil and modifier ~= 'off' then
    return false
  end

  if modifier ~= 'off' and modifier == self.options.modifier then
    return false, L['That click already looks up items.']
  end

  self.options.compare = modifier
  return true
end

-- Returns whether exactly the keys of a compare click are held
function Lookup:IsCompareHeld()
  return IsHeld(self.options.compare)
end

-- Returns the line that tells how to look up an item or compare it, if a
-- click can
function Lookup:GetHint()
  local label, compare = LABELS[self.options.modifier], LABELS[self.options.compare]

  if label ~= nil and compare ~= nil then
    return L['%s-click to look up, %s-click to compare in ItemInfo']:format(label, compare)
  elseif label ~= nil then
    return L['%s-click to look up in ItemInfo']:format(label)
  end

  return self:GetCompareHint()
end

-- Returns the line that tells how to compare an item, if a click can
function Lookup:GetCompareHint()
  local compare = LABELS[self.options.compare]
  return compare and L['%s-click to compare in ItemInfo']:format(compare) or nil
end

-- Returns the modifier as shown in chat
function Lookup:GetModifierText()
  return LABELS[self.options.modifier] or L['off']
end

function Lookup:GetCompareModifierText()
  return LABELS[self.options.compare] or L['off']
end

-- Called after the game handles a modified click on an item
function Lookup:_OnModifiedClick(link)
  -- A right-click with the modifier uses or equips the item, as usual
  local button = _G.GetMouseButtonClicked and GetMouseButtonClicked()
  if button ~= nil and button ~= 'LeftButton' then
    return
  end

  local itemId = GetItemId(link)
  if itemId == nil then
    return
  end

  if IsHeld(self.options.compare) then
    -- An item already there brings the window up
    if not ns.Compare:Add(itemId) and ns.Compare:GetCount() >= 2 then
      ns.CompareFrame:Show()
    end
  elseif IsHeld(self.options.modifier) then
    ns.UI:SearchItem(itemId)
  end
end

-- Called after the game inserts a link into the chat, which a shift-click on
-- an item does
function Lookup:_OnInsertLink(link)
  local editBox = ns.UI.editBox
  if editBox == nil or not editBox:IsVisible() or not editBox:HasFocus() then
    return
  end

  local itemId = GetItemId(link)

  -- The game may pass the same link through two of its functions
  if itemId == nil or (itemId == self.lastInserted and GetTime() == self.lastInsertedAt) then
    return
  end

  self.lastInserted, self.lastInsertedAt = itemId, GetTime()
  ns.UI:SearchItem(itemId)
end

-- Looks up the item whose tooltip is shown, lists what the creature under
-- the mouse drops, or opens and closes the window when there is neither.
-- Bound to a key in the game's key bindings.
function Lookup:LookUpHovered()
  local itemId

  if GameTooltip:IsVisible() and GameTooltip.GetItem then
    local _, link = GameTooltip:GetItem()
    itemId = GetItemId(link)
  end

  if itemId ~= nil then
    ns.UI:SearchItem(itemId)
    return
  end

  local npcId = ns.Creature:GetUnitNpcId('mouseover')
  if npcId ~= nil and ns.Creature:GetDrops(npcId) ~= nil then
    ns.UI:ShowCreature(npcId, UnitName('mouseover'))
  else
    ns.UI:Toggle()
  end
end

function Lookup:Init(saved)
  saved.lookup = saved.lookup or {}
  self.options = saved.lookup

  if KEYS[self.options.modifier] == nil and self.options.modifier ~= 'off' then
    self.options.modifier = 'alt'
  end

  -- The compare click takes the first modifier the look-up click leaves
  local compare = self.options.compare
  if (KEYS[compare] == nil and compare ~= 'off') or compare == self.options.modifier then
    self.options.compare = 'off'

    for _, modifier in ipairs({ 'ctrl-alt', 'shift-alt', 'alt' }) do
      if modifier ~= self.options.modifier then
        self.options.compare = modifier
        break
      end
    end
  end

  if _G.HandleModifiedItemClick then
    hooksecurefunc('HandleModifiedItemClick', function(link)
      self:_OnModifiedClick(link)
    end)
  end

  local function OnInsertLink(link)
    self:_OnInsertLink(link)
  end

  if _G.ChatFrameUtil and ChatFrameUtil.InsertLink then
    hooksecurefunc(ChatFrameUtil, 'InsertLink', OnInsertLink)
  end

  if _G.ChatEdit_InsertLink then
    hooksecurefunc('ChatEdit_InsertLink', OnInsertLink)
  end
end

-- The texts of the key binding, in the game's key bindings window
_G.BINDING_HEADER_ITEMINFO = 'ItemInfo'
_G.BINDING_NAME_ITEMINFO_LOOKUP = L['Look up the item under the mouse']
