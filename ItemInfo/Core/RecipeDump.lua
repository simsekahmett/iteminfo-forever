local _, ns = ...

-- A developer tool: reads the reagents of every recipe from the game itself.
--
-- The static recipe data comes from AtlasLoot, which lags behind when Forever
-- changes a recipe. The tooltip of a crafting spell lists its reagents even
-- when the recipe is not known, so the client is asked for each spell and the
-- answers are kept in the saved variables, from where tools/gen_data.py reads
-- them: /iteminfo dumprecipes, then /reload (or log out) to write the file.
--
-- ItemInfoDB.recipeDump = {
--   build = client build, locale = 'enUS', time = seconds,
--   spells = { [spellId] = { raw = 'Runecloth (5), ...', r = { itemId, count, ... }, miss = { 'name', ... } } },
-- }

local RecipeDump = {}
ns.RecipeDump = RecipeDump

-- Spells read in each frame, a tooltip costs little but thousands are many
local PER_FRAME = 150
-- Items asked of the server in each frame while the reagents are loaded
local LOAD_PER_FRAME = 200
-- The tooltip of a spell leaves out a reagent the client has no details of yet,
-- so every reagent is loaded first. A loading that gains nothing for this many
-- seconds ends, and the recipes are read again until they read the same.
local LOAD_PATIENCE = 6
local PASS_WAIT = 2
local MAX_PASSES = 5

-- Returns the lines of a spell's tooltip, or nil if it cannot be read
local function ReadSpellTooltip(spellId)
  local lines = {}

  if _G.C_TooltipInfo and C_TooltipInfo.GetSpellByID then
    local data = C_TooltipInfo.GetSpellByID(spellId)

    if data == nil then
      return nil
    end

    for _, line in ipairs(data.lines or {}) do
      lines[#lines + 1] = line.leftText or ''
    end
  else
    local tooltip = RecipeDump.tooltip
    if tooltip == nil then
      tooltip = CreateFrame('GameTooltip', 'ItemInfoDumpTooltip', nil, 'GameTooltipTemplate')
      RecipeDump.tooltip = tooltip
    end

    tooltip:SetOwner(_G.WorldFrame or UIParent, 'ANCHOR_NONE')
    tooltip:SetSpellByID(spellId)

    for index = 1, tooltip:NumLines() or 0 do
      local left = _G['ItemInfoDumpTooltipTextLeft' .. index]
      lines[#lines + 1] = left and left:GetText() or ''
    end
  end

  if #lines == 0 then
    return nil
  end

  return lines
end

-- The text of a line without colors, a line break being a space
local function Clean(text)
  text = text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', ''):gsub('|n', ' ')
  return ns.Trim(text)
end

-- The words that open the reagent line, e.g. 'Reagents: '
local function ReagentPrefix()
  local format = _G.SPELL_REAGENTS or 'Reagents: %s'
  return Clean(format:match('^(.-)%%s') or 'Reagents:')
end

-- Returns every item ID by its lowercase name, 0 where a name is shared
local function NamesToIds()
  local itemIds, names = ns.Scanner:GetItems()
  local byName = {}

  for index = 1, #itemIds do
    local itemId = itemIds[index]
    local key = ns.Lower(names[itemId] or '')

    if key ~= '' then
      byName[key] = byName[key] == nil and itemId or 0
    end
  end

  return byName
end

-- Reads 'Name (3), Other Name' into { itemId, count, ... } and the names that
-- could not be told. The reagents the spell had before win over the rest, so
-- that a name shared by two items is read as the one the recipe used.
local function ParseReagents(text, byName, known)
  local reagents, missing = {}, {}
  local tokens = {}

  for token in (text .. ', '):gmatch('(.-), ') do
    tokens[#tokens + 1] = token
  end

  local index = 1
  while index <= #tokens do
    local resolved = false

    -- A name may hold a comma itself, so up to three pieces are joined
    for width = 1, math.min(3, #tokens - index + 1) do
      local piece = table.concat(tokens, ', ', index, index + width - 1)
      local name, count = piece:match('^(.-)%s*%((%d+)%)$')
      name, count = name or piece, tonumber(count) or 1
      local key = ns.Lower(ns.Trim(name))
      local itemId = known[key] or (byName[key] ~= 0 and byName[key]) or nil

      if itemId ~= nil then
        reagents[#reagents + 1] = itemId
        reagents[#reagents + 1] = count
        index = index + width
        resolved = true
        break
      end
    end

    if not resolved then
      missing[#missing + 1] = tokens[index]
      index = index + 1
    end
  end

  return reagents, missing
end

-- Returns whether a dump is under way
function RecipeDump:IsRunning()
  return self.frame ~= nil and self.frame:IsShown()
end

-- Starts reading the reagents of every recipe known to ItemInfo
function RecipeDump:Start()
  if self:IsRunning() then
    ns.Print('The recipes are being read already (' .. (self.status or '') .. ').')
    return
  end

  local queue, reagents, seen = {}, {}, {}
  for spellId, spell in pairs(ns.Data.spells) do
    queue[#queue + 1] = spellId

    for index = 1, #(spell[6] or {}), 2 do
      local itemId = spell[6][index]
      if not seen[itemId] then
        seen[itemId] = true
        reagents[#reagents + 1] = itemId
      end
    end
  end
  table.sort(queue)
  table.sort(reagents)

  self.queue, self.reagents = queue, reagents
  self.phase, self.waited, self.stalled, self.loaded = 'load', 0, 0, -1
  self.index, self.passes = 1, 0
  self.status = 'loading the reagents'

  if self.frame == nil then
    self.frame = CreateFrame('Frame')
    self.frame:SetScript('OnUpdate', function(_, elapsed)
      self:_OnUpdate(elapsed or 0)
    end)
  end

  self.frame:Show()
  ns.Print(('Loading %d reagents, then reading %d recipes from the game...'):format(#reagents, #queue))
end

-- Asks for the details of the reagents the client lacks, returns how many it has
function RecipeDump:_LoadReagents()
  local have, asked = 0, 0

  for _, itemId in ipairs(self.reagents) do
    if ns.GetItemInfo(itemId) ~= nil then
      have = have + 1
    elseif asked < LOAD_PER_FRAME then
      asked = asked + 1

      if _G.C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemId)
      end
    end
  end

  return have
end

function RecipeDump:_StartPass()
  self.passes = self.passes + 1
  self.index = 1
  self.byName = NamesToIds()
  self.result = { spells = {}, count = 0, unread = 0, missing = 0 }
  self.phase = 'read'
  self.status = 'reading, pass ' .. self.passes
end

function RecipeDump:_Read(spellId)
  local lines = ReadSpellTooltip(spellId)
  local result = self.result

  if lines == nil then
    result.unread = result.unread + 1
    return
  end

  local prefix = ReagentPrefix()
  local raw

  for _, line in ipairs(lines) do
    local text = Clean(line)

    if text:sub(1, #prefix) == prefix then
      raw = ns.Trim(text:sub(#prefix + 1))
      break
    end
  end

  -- The reagents the recipe had, by name, to tell items of the same name apart
  local known = {}
  local before = ns.Data.spells[spellId][6] or {}
  for index = 1, #before, 2 do
    local key = ns.Lower(ns.DB:GetName(before[index]) or '')
    if key ~= '' then
      known[key] = before[index]
    end
  end

  local entry = { raw = raw or '', r = {} }
  if raw ~= nil then
    entry.r, entry.miss = ParseReagents(raw, self.byName, known)

    if #entry.miss == 0 then
      entry.miss = nil
    else
      result.missing = result.missing + 1
    end
  end

  result.spells[spellId] = entry
  result.count = result.count + 1
end

-- Returns how many recipes read differently than in the pass before
local function CountChanges(now, before)
  local changed = 0

  for spellId, entry in pairs(now) do
    if before[spellId] == nil or before[spellId].raw ~= entry.raw then
      changed = changed + 1
    end
  end

  return changed
end

function RecipeDump:_OnUpdate(elapsed)
  if self.phase == 'load' then
    local have = self:_LoadReagents()
    self.waited = self.waited + elapsed

    if have > self.loaded then
      self.loaded, self.stalled = have, 0
    else
      self.stalled = self.stalled + elapsed
    end

    self.status = ('loading the reagents, %d/%d'):format(have, #self.reagents)

    if have == #self.reagents or self.stalled >= LOAD_PATIENCE then
      ns.Print(('%d of %d reagents are loaded.'):format(have, #self.reagents))
      self:_StartPass()
    end
  elseif self.phase == 'read' then
    local last = math.min(self.index + PER_FRAME - 1, #self.queue)

    for index = self.index, last do
      self:_Read(self.queue[index])
    end

    self.index = last + 1

    if self.index > #self.queue then
      local changed = self.before and CountChanges(self.result.spells, self.before) or #self.queue
      self.before = self.result.spells

      if changed == 0 or self.passes >= MAX_PASSES then
        self.frame:Hide()
        self:_Finish(changed)
      else
        ns.Print(('Pass %d: %d recipes read differently, once more.'):format(self.passes, changed))
        self.phase, self.waited = 'wait', 0
      end
    end
  else
    self.waited = self.waited + elapsed

    if self.waited >= PASS_WAIT then
      self:_StartPass()
    end
  end
end

function RecipeDump:_Finish(changed)
  local result = self.result
  self.before = nil

  _G.ItemInfoDB.recipeDump = {
    build = select(2, GetBuildInfo()),
    locale = GetLocale(),
    time = GetServerTime and GetServerTime() or time(),
    passes = self.passes,
    settled = changed == 0,
    spells = result.spells,
  }

  ns.Print(('Read %d recipes in %d passes (%d with a name that could not be told, %d without a tooltip).')
             :format(result.count, self.passes, result.missing, result.unread))
  if changed > 0 then
    ns.Print(('%d recipes still read differently, the reagents of some are not loaded.'):format(changed))
  end
  ns.Print('Type /reload, or log out, to save them to the file of the saved variables.')
end
