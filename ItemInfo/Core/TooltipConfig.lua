local _, ns = ...

-- What item and creature tooltips show, and in which order: each section can
-- be moved, shown always, only while Shift is held, or never, cut to a number
-- of lines, and stripped of some of its details.
--
-- Only what differs from the defaults is saved, so that the defaults can
-- change in a later version, and a section added then shows up in its
-- default place in an order that was changed before.

local Config = {}
ns.TooltipConfig = Config

Config.VISIBILITY = { 'always', 'shift', 'off' }

-- The most lines a section may list, folded and unfolded
Config.MAX_LIMIT = 20
Config.MAX_EXPANDED = 40

-- The sections of item tooltips, in their default order. Those with a limit
-- are lists, the limit being how many lines are listed before the rest is
-- folded away, and 'expanded' how many while Shift is held. The labels are
-- keys of the translations.
Config.SECTIONS = {
  { key = 'finished', label = 'No longer needed for quests',
    details = { { 'names', 'Completed quests' } } },
  { key = 'recipe', label = 'Recipe you can learn',
    details = { { 'alts', 'Your other characters' } } },
  { key = 'created', label = 'Created by',
    details = { { 'reagents', 'Reagents' }, { 'source', 'Where the recipe comes from' },
                { 'status', 'Whether you know the recipe' } } },
  -- Needs Auctionator; its list is the price of each reagent
  { key = 'cost', label = 'Crafting cost', limit = 0, expanded = 10,
    details = { { 'owned', 'What you already have' }, { 'bank', 'Count the bank too' },
                { 'profit', 'Auction price and profit' } } },
  -- The bundles that fill a Waylaid Crate, needs Auctionator too
  { key = 'crate', label = 'Waylaid Crate', limit = 0, expanded = 10,
    details = { { 'owned', 'What you already have' }, { 'bank', 'Count the bank too' } } },
  { key = 'questNeeded', label = 'Needed for a quest', limit = 3, expanded = 15,
    details = { { 'zone', 'Zone and quest log' } } },
  { key = 'deciphered', label = 'Deciphering', limit = 5, expanded = 15 },
  { key = 'usedIn', label = 'Used in', limit = 5, expanded = 40,
    details = { { 'skill', 'Profession and skill' }, { 'icons', 'Profession icons' } } },
  { key = 'questReward', label = 'Quest reward', limit = 3, expanded = 15,
    details = { { 'zone', 'Zone' } } },
  -- Dungeon Set 1 and the Dungeon Set 2 piece its quest gives for it
  { key = 'upgrade', label = 'Set upgrade',
    details = { { 'owned', 'Whether you have it' }, { 'roles', "The other roles' pieces" } } },
  { key = 'soldBy', label = 'Sold by', limit = 3, expanded = 20,
    details = { { 'zone', 'Zone' }, { 'coords', 'Coordinates' }, { 'price', 'Price' } } },
  { key = 'droppedBy', label = 'Dropped by', limit = 3, expanded = 20,
    details = { { 'zone', 'Zone' }, { 'coords', 'Coordinates' }, { 'rate', 'Drop rate' } } },
  { key = 'gathered', label = 'Gathered from', limit = 3, expanded = 15,
    details = { { 'zone', 'Zone' } } },
  -- What the player's characters have of it
  { key = 'owners', label = 'Your characters', limit = 4, expanded = 15,
    details = { { 'where', 'Where they have it' } } },
  { key = 'wishlist', label = 'Wishlist' },
  { key = 'hint', label = 'Hints',
    details = { { 'click', 'The click that looks up an item' }, { 'shift', 'Hold Shift for more' } } },
}

-- The drops listed in creature tooltips, which have no order of their own
Config.CREATURE = { key = 'creature', label = 'Drops', limit = 3, expanded = 15,
                    details = { { 'rate', 'Drop rate' } } }

local sections = { creature = Config.CREATURE }
for _, section in ipairs(Config.SECTIONS) do
  sections[section.key] = section
end

-- The order the presets other than the default use: what can be bought or
-- looted first, what an item is used for last
local SHORT_ORDER = {
  'finished', 'wishlist', 'owners', 'soldBy', 'droppedBy', 'gathered', 'recipe', 'created', 'cost', 'crate', 'questNeeded', 'usedIn',
  'questReward', 'upgrade', 'deciphered', 'hint',
}

-- The presets, as they differ from the defaults
Config.PRESETS = {
  { key = 'default', label = 'Default' },
  {
    key = 'compact',
    label = 'Compact',
    spacing = false,
    order = SHORT_ORDER,
    sections = {
      questNeeded = { limit = 2 },
      deciphered = { limit = 2 },
      usedIn = { limit = 2 },
      questReward = { limit = 2 },
      soldBy = { limit = 2 },
      droppedBy = { limit = 2 },
      creature = { limit = 2 },
    },
  },
  {
    key = 'minimal',
    label = 'Minimal',
    spacing = false,
    order = SHORT_ORDER,
    sections = {
      recipe = { details = { alts = false } },
      created = { show = 'shift' },
      cost = { show = 'shift' },
      crate = { show = 'shift' },
      questNeeded = { limit = 1 },
      deciphered = { show = 'shift' },
      usedIn = { show = 'shift' },
      questReward = { show = 'shift' },
      soldBy = { limit = 1 },
      droppedBy = { show = 'shift', limit = 1 },
      hint = { details = { click = false } },
      creature = { limit = 1 },
    },
  },
}

-- Returns a section by its key
function Config:GetSection(key)
  return sections[key]
end

------------------------------------------
-- Order
------------------------------------------

-- Returns an order with every section once: those saved in their saved
-- order, the others after the section before them in the default order
local function Merge(saved)
  local order, seen = {}, {}

  for _, key in ipairs(saved or {}) do
    if sections[key] ~= nil and key ~= 'creature' and not seen[key] then
      order[#order + 1] = key
      seen[key] = true
    end
  end

  for index, section in ipairs(Config.SECTIONS) do
    if not seen[section.key] then
      local position = 1

      for before = index - 1, 1, -1 do
        local previous = Config.SECTIONS[before].key

        for at, key in ipairs(order) do
          if key == previous then
            position = at + 1
            break
          end
        end

        if position > 1 then
          break
        end
      end

      table.insert(order, position, section.key)
      seen[section.key] = true
    end
  end

  return order
end

local function IsDefaultOrder(order)
  for index, section in ipairs(Config.SECTIONS) do
    if order[index] ~= section.key then
      return false
    end
  end

  return true
end

-- Returns the keys of the sections of item tooltips, in the order they show
function Config:GetOrder()
  return self.order
end

-- Moves a section up (-1) or down (1), returns whether it moved
function Config:Move(key, delta)
  local order = self.order

  for index, current in ipairs(order) do
    if current == key then
      local target = index + delta

      if target < 1 or target > #order then
        return false
      end

      order[index], order[target] = order[target], order[index]
      self.options.order = not IsDefaultOrder(order) and { unpack(order) } or nil
      self:_Changed()
      return true
    end
  end

  return false
end

------------------------------------------
-- Values
------------------------------------------

-- Returns the saved values of a section, created when asked to
function Config:_Saved(key, create)
  local saved = self.options.sections[key]

  if saved == nil and create then
    saved = {}
    self.options.sections[key] = saved
  end

  return saved
end

-- Drops what's left empty of a section's saved values
function Config:_Prune(key)
  local saved = self.options.sections[key]

  if saved ~= nil and saved.details ~= nil and next(saved.details) == nil then
    saved.details = nil
  end

  if saved ~= nil and next(saved) == nil then
    self.options.sections[key] = nil
  end
end

-- Whether a section shows 'always', with 'shift' or is 'off'
function Config:GetShow(key)
  local saved = self:_Saved(key)
  return saved and saved.show or 'always'
end

function Config:SetShow(key, show)
  local isKnown = false

  for _, known in ipairs(self.VISIBILITY) do
    isKnown = isKnown or known == show
  end

  if not isKnown or sections[key] == nil then
    return false
  end

  self:_Saved(key, true).show = show ~= 'always' and show or nil
  self:_Prune(key)
  self:_Changed()
  return true
end

-- Returns the visibility after the given one, for a button that cycles
function Config:NextShow(show)
  for index, known in ipairs(self.VISIBILITY) do
    if known == show then
      return self.VISIBILITY[index % #self.VISIBILITY + 1]
    end
  end

  return 'always'
end

-- Returns how many lines a list shows, nil for a section that's no list
function Config:GetLimit(key)
  local saved = self:_Saved(key)
  return saved and saved.limit or sections[key].limit
end

function Config:SetLimit(key, limit)
  local section = sections[key]

  if section == nil or section.limit == nil then
    return
  end

  limit = math.max(0, math.min(self.MAX_LIMIT, math.floor(limit)))
  self:_Saved(key, true).limit = limit ~= section.limit and limit or nil
  self:_Prune(key)
  self:_Changed()
end

-- Returns how many lines a list shows while Shift is held
function Config:GetExpanded(key)
  local saved = self:_Saved(key)
  return saved and saved.expanded or sections[key].expanded
end

function Config:SetExpanded(key, expanded)
  local section = sections[key]

  if section == nil or section.expanded == nil then
    return
  end

  expanded = math.max(1, math.min(self.MAX_EXPANDED, math.floor(expanded)))
  self:_Saved(key, true).expanded = expanded ~= section.expanded and expanded or nil
  self:_Prune(key)
  self:_Changed()
end

-- Whether a section shows one of its details, they all show by default
function Config:HasDetail(key, detail)
  local saved = self:_Saved(key)
  return not (saved and saved.details and saved.details[detail] == false)
end

function Config:SetDetail(key, detail, isShown)
  if sections[key] == nil then
    return
  end

  local saved = self:_Saved(key, true)
  saved.details = saved.details or {}
  -- Only hidden details are saved
  if isShown then
    saved.details[detail] = nil
  else
    saved.details[detail] = false
  end
  self:_Prune(key)
  self:_Changed()
end

-- Whether a blank line separates the sections
function Config:HasSpacing()
  return self.options.spacing ~= false
end

function Config:SetSpacing(hasSpacing)
  if hasSpacing then
    self.options.spacing = nil
  else
    self.options.spacing = false
  end
  self:_Changed()
end

------------------------------------------
-- Presets
------------------------------------------

local function Copy(value)
  if type(value) ~= 'table' then
    return value
  end

  local copy = {}
  for key, inner in pairs(value) do
    copy[key] = Copy(inner)
  end

  return copy
end

local function Same(a, b)
  if type(a) ~= 'table' or type(b) ~= 'table' then
    return a == b
  end

  for key, value in pairs(a) do
    if not Same(value, b[key]) then
      return false
    end
  end

  for key in pairs(b) do
    if a[key] == nil then
      return false
    end
  end

  return true
end

local function FindPreset(key)
  for _, preset in ipairs(Config.PRESETS) do
    if preset.key == key then
      return preset
    end
  end
end

-- The settings as a copy that can be kept: what a preset sets
function Config:_Snapshot()
  local options = self.options

  return { sections = Copy(options.sections), order = options.order and Copy(options.order) or nil,
           spacing = options.spacing }
end

-- Puts the settings as a snapshot has them
function Config:_Restore(snapshot)
  self.options.sections = Copy(snapshot.sections) or {}
  self.options.order = snapshot.order and Copy(snapshot.order) or nil
  self.options.spacing = snapshot.spacing
  self.order = Merge(self.options.order)
  self.options.order = not IsDefaultOrder(self.order) and self.options.order or nil
  self:_Changed()
end

local function SameSnapshot(a, b)
  return Same(a.sections or {}, b.sections or {}) and Same(a.spacing, b.spacing)
    and Same(Merge(a.order), Merge(b.order))
end

-- Whether the settings are as a preset, or one saved, has them
function Config:_IsKept()
  local current = self:_Snapshot()

  for _, preset in ipairs(self.PRESETS) do
    if SameSnapshot(current, preset) then
      return true
    end
  end

  for _, saved in pairs(self.options.presets) do
    if SameSnapshot(current, saved) then
      return true
    end
  end

  return false
end

-- Before a preset replaces the settings, they are kept, unless a preset has
-- them already, so that picking one by mistake loses nothing
function Config:_KeepPrevious()
  if not self:_IsKept() then
    self.options.previous = self:_Snapshot()
  end
end

-- Puts every section as a preset has it, the default one included. Whether
-- the tooltips are on, and what creature tooltips show, is kept.
function Config:ApplyPreset(key)
  local preset = FindPreset(key)
  if preset == nil then
    return false
  end

  self:_KeepPrevious()
  self:_Restore(preset)
  return true
end

------------------------------------------
-- Saved presets
------------------------------------------

Config.MAX_SAVED = 12
Config.MAX_NAME = 24

-- Returns the names of the presets the player saved, in order
function Config:GetSaved()
  local names = {}

  for name in pairs(self.options.presets) do
    names[#names + 1] = name
  end

  table.sort(names, function(a, b)
    return a:lower() < b:lower()
  end)

  return names
end

-- Saves the settings under a name, replacing a preset of that name. Returns
-- false for a name that's empty or one too many.
function Config:SaveSaved(name)
  name = ns.Trim(name or ''):sub(1, self.MAX_NAME)

  if name == '' or (self.options.presets[name] == nil and #self:GetSaved() >= self.MAX_SAVED) then
    return false
  end

  self.options.presets[name] = self:_Snapshot()
  self:_Changed()
  return true
end

function Config:LoadSaved(name)
  local saved = self.options.presets[name]
  if saved == nil then
    return false
  end

  self:_KeepPrevious()
  self:_Restore(saved)
  return true
end

function Config:DeleteSaved(name)
  if self.options.presets[name] == nil then
    return false
  end

  self.options.presets[name] = nil
  self:_Changed()
  return true
end

-- Whether settings from before the last preset are kept
function Config:HasPrevious()
  return self.options.previous ~= nil
end

-- Brings back the settings from before the last preset, the current ones
-- taking their place
function Config:RestorePrevious()
  local previous = self.options.previous
  if previous == nil then
    return false
  end

  self.options.previous = nil
  self:_KeepPrevious()
  self:_Restore(previous)
  return true
end

-- Returns the key of the preset the sections are as, if any
function Config:GetPreset()
  local options = self.options

  for _, preset in ipairs(self.PRESETS) do
    if Same(options.sections, preset.sections or {}) and Same(options.spacing, preset.spacing)
      and Same(self.order, Merge(preset.order)) then
      return preset.key
    end
  end
end

------------------------------------------
-- Changes
------------------------------------------

-- Calls back after every change, with nothing
function Config:OnChanged(callback)
  self.listeners[#self.listeners + 1] = callback
end

function Config:_Changed()
  for _, callback in ipairs(self.listeners) do
    callback()
  end
end

-- Drops the details about the guild that earlier versions had, so that saved
-- settings are still told to be as a preset
local function DropGuildDetails(sections)
  for key, saved in pairs(type(sections) == 'table' and sections or {}) do
    if saved.details ~= nil then
      saved.details.guild, saved.details.lacking = nil, nil

      if next(saved.details) == nil then
        saved.details = nil
      end
    end

    if next(saved) == nil then
      sections[key] = nil
    end
  end
end

function Config:Init(options)
  self.options = options
  self.listeners = self.listeners or {}
  options.sections = type(options.sections) == 'table' and options.sections or {}
  options.presets = type(options.presets) == 'table' and options.presets or {}
  options.previous = type(options.previous) == 'table' and options.previous or nil

  -- The switch of earlier versions for finished quest items
  if options.questItems == false then
    self:_Saved('finished', true).show = 'off'
  end
  options.questItems = nil

  DropGuildDetails(options.sections)
  for _, preset in pairs(options.presets) do
    DropGuildDetails(preset.sections)
  end
  if options.previous ~= nil then
    DropGuildDetails(options.previous.sections)
  end

  self.order = Merge(options.order)
  options.order = not IsDefaultOrder(self.order) and options.order or nil
end
