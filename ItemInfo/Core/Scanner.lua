local _, ns = ...

-- Builds the item database by asking the client for every item it knows of.
--
-- The scanning approach (probing the client's item table, pacing the queries
-- to what the server answers, and rechecking unanswered items) is adapted from
-- ItemAutocomplete by Elliott Linder (MIT), see NOTICE.md.

local GetItemInfo = ns.GetItemInfo
local GetItemInfoInstant = ns.GetItemInfoInstant

local Scanner = {}
ns.Scanner = Scanner

local const = {
  -- Local existence checks per frame, these never reach the server
  checksPerFrame = 2000,
  -- The scan ends after this many IDs without an item, but never before
  -- 'minEnd' since the item table has gaps wider than that
  gap = 50000,
  minEnd = 350000,
  -- The server drops item queries when flooded, so those awaiting an answer
  -- are capped. Some are never answered (items hidden until they first drop),
  -- thus a query only counts towards the cap whilst younger than 'liveTime'.
  limitInitial = 20,
  limitMin = 5,
  limitMax = 100,
  pendingMax = 1000,
  liveTime = 1,
  timeout = 5,
  attempts = 3,
  dropShare = 0.1,
  -- Unanswered items are skipped by a scan for a day, unless it's asked to
  -- recheck them. They are revealed as they drop on the server.
  recheckTime = 86400,
  version = 1,
  -- Details missing from an older database are asked of the server at this
  -- pace, in this many passes since some queries are dropped. Items the
  -- client has are read at once, for at most this many milliseconds a frame
  -- (or this many items, without a clock).
  backfillPerSecond = 60,
  backfillPasses = 3,
  backfillFrameTime = 2,
  backfillFrameItems = 100,
  -- The details a finished backfill has looked for. Raised when a detail is
  -- added, so that a login looks for it once.
  backfillVersion = 1,
}

-- Names of items left in the client by the developers
local devPatterns = {
  'Monster %-', 'Monster,', 'DEPRECATED', 'Dep[rt][ie]cated', 'DEBUG', '%(old%d?%)',
  '[ %(]test[%) ]', '^test ', 'Test[%u) ]', 'Test$', 'Test_', 'TEST', 'UNUSED',
  '^Unused ', '^zz',
}

-- Bags and quivers, whose tooltips tell their number of slots
local SLOT_CLASSES = { [1] = true, [11] = true }
-- Those, weapons and armor, whose tooltips can be searched
local TEXT_CLASSES = { [1] = true, [2] = true, [4] = true, [11] = true }

-- Turns a format of the client, e.g. '%d Slot %s', into a pattern capturing
-- its number
local function FormatToPattern(format)
  local pattern = format:gsub('([%^%$%(%)%.%[%]%*%+%-%?])', '%%%1')
  -- '%d', '%s' and their numbered forms such as '%1$d'
  pattern = pattern:gsub('%%%d?%%?%$?([ds])', function(kind)
    return kind == 'd' and '\001' or '\002'
  end)
  pattern = pattern:gsub('\001', '(%%d+)'):gsub('\002', '.+')
  return '^' .. pattern .. '$'
end

local slotPattern

-- Returns the lines of an item's tooltip as { left, right } texts, or nil if
-- the tooltip cannot be read yet
local function ReadTooltip(itemId)
  local lines = {}

  if _G.C_TooltipInfo and C_TooltipInfo.GetItemByID then
    local data = C_TooltipInfo.GetItemByID(itemId)

    for _, line in ipairs(data and data.lines or {}) do
      lines[#lines + 1] = { line.leftText or '', line.rightText or '' }
    end
  else
    local scanner = Scanner.tooltip
    if scanner == nil then
      scanner = CreateFrame('GameTooltip', 'ItemInfoScanTooltip', nil, 'GameTooltipTemplate')
      Scanner.tooltip = scanner
    end

    scanner:SetOwner(_G.WorldFrame or UIParent, 'ANCHOR_NONE')
    scanner:SetItemByID(itemId)

    for index = 1, scanner:NumLines() or 0 do
      local left = _G['ItemInfoScanTooltipTextLeft' .. index]
      local right = _G['ItemInfoScanTooltipTextRight' .. index]
      lines[#lines + 1] = { left and left:GetText() or '', right and right:GetText() or '' }
    end
  end

  -- An item the client has not received yet shows a placeholder
  local first = lines[1] and lines[1][1]
  if first == nil or first == '' or first == _G.RETRIEVING_ITEM_INFO then
    return nil
  end

  return lines
end

-- Returns the number of slots a tooltip tells, or 0
local function SlotsOf(lines)
  slotPattern = slotPattern or FormatToPattern(_G.CONTAINER_SLOTS or '%d Slot %s')

  for index = 1, #lines do
    local slots = lines[index][1]:match(slotPattern)

    if slots ~= nil then
      return tonumber(slots)
    end
  end

  return 0
end

-- Returns the text of a tooltip below the name to search in: in lower case,
-- without colors, a line of it on each line
local function TextOf(lines)
  local texts = {}

  for index = 2, #lines do
    local text = ns.Trim(lines[index][1] .. ' ' .. lines[index][2])
    text = text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')

    if text ~= '' then
      texts[#texts + 1] = ns.Lower(text)
    end
  end

  return table.concat(texts, '\n')
end

local function IsDevItem(name)
  for index = 1, #devPatterns do
    if name:find(devPatterns[index]) then
      return true
    end
  end

  return false
end

------------------------------------------
-- Setup
------------------------------------------

-- Item names differ by locale, so each locale has a database of its own
function Scanner:Init(saved)
  saved.items = saved.items or {}

  local locale = GetLocale()
  local db = saved.items[locale]

  if db == nil or db.version ~= const.version then
    db = { version = const.version }
    saved.items[locale] = db
  end

  db.names = db.names or {}
  db.quality = db.quality or {}
  db.level = db.level or {}
  db.itemLevel = db.itemLevel or {}
  db.slots = db.slots or {}
  db.text = db.text or {}
  db.price = db.price or {}
  db.unavailable = db.unavailable or {}

  self.db = db
  self.build = tonumber((select(2, GetBuildInfo()))) or 0
  self.itemIds = {}
  self.listeners = {}

  -- Loot the game keeps hidden until it has dropped is never answered by the
  -- server. Its name is known from the raid data, so that it can be found;
  -- the game's own details replace it once the client has the item.
  for itemId, name in pairs(ns.Data.hiddenNames or {}) do
    if db.names[itemId] == nil then
      db.names[itemId] = name
    end
  end

  for itemId in pairs(db.names) do
    self.itemIds[#self.itemIds + 1] = itemId
  end
  table.sort(self.itemIds)

  -- A patch may make items available, only dev items (0) stay excluded
  if db.build ~= nil and db.build ~= self.build then
    for itemId, since in pairs(db.unavailable) do
      if since ~= 0 then
        db.unavailable[itemId] = nil
      end
    end
  end

  self:_Reset()

  self.frame = CreateFrame('Frame')
  self.frame:Hide()
  self.frame:SetScript('OnUpdate', function()
    self:_OnUpdate()
  end)

  ns.On('GET_ITEM_INFO_RECEIVED', function(itemId, success)
    self:_OnItemInfoReceived(itemId, success)
  end)

  self.backfillFrame = CreateFrame('Frame')
  self.backfillFrame:Hide()
  self.backfillFrame:SetScript('OnUpdate', function(_, elapsed)
    self:_OnBackfillUpdate(elapsed)
  end)

  -- Once finished, a backfill is not looked for again at each login: what it
  -- could not learn is learned when the client receives the item
  if db.backfilled ~= const.backfillVersion then
    self:StartBackfill()
  end
end

-- Registers a function called with the ID of every item added
function Scanner:OnItemAdded(callback)
  self.listeners[#self.listeners + 1] = callback
end

------------------------------------------
-- Queries
------------------------------------------

function Scanner:GetName(itemId)
  return self.db.names[itemId]
end

function Scanner:GetQuality(itemId)
  return self.db.quality[itemId]
end

-- Returns the level required to use an item, 0 if none, or nil if unknown
function Scanner:GetLevel(itemId)
  return self.db.level[itemId]
end

-- Returns the item level of an item, or nil if unknown
function Scanner:GetItemLevel(itemId)
  return self.db.itemLevel[itemId]
end

-- Returns the text of an item's tooltip below its name, in lower case and a
-- line of it on each line, or nil if not known or not kept for such items
function Scanner:GetText(itemId)
  return self.db.text[itemId]
end

-- Returns the number of slots of a bag or quiver, nil for other items and
-- those not known yet
function Scanner:GetSlots(itemId)
  local slots = self.db.slots[itemId]
  return slots ~= 0 and slots or nil
end

-- Returns the price a vendor pays for an item, or nil if it cannot be sold
-- Returns the lines of an item's tooltip as { left, right } texts, or nil if
-- the client has not received the item yet
function Scanner:GetTooltipLines(itemId)
  return ReadTooltip(itemId)
end

Scanner.FormatToPattern = FormatToPattern

function Scanner:GetSellPrice(itemId)
  return self.db.price[itemId]
end

-- Returns the sorted list of item IDs and their names, the list is only ever
-- appended to
function Scanner:GetItems()
  return self.itemIds, self.db.names
end

function Scanner:GetItemCount()
  return #self.itemIds
end

function Scanner:IsScanning()
  return self.thread ~= nil
end

-- Returns whether the database is empty, or a scan was left unfinished
function Scanner:IsIncomplete()
  if self.db.scan ~= nil then
    return true
  end

  -- The names given by the raid data do not count, only what the client told
  local hidden = ns.Data.hiddenNames or {}

  for itemId in pairs(self.db.names) do
    if hidden[itemId] == nil or self.db.quality[itemId] ~= nil then
      return false
    end
  end

  return true
end

-- Returns whether the client was patched since the database was last updated
function Scanner:IsStale()
  return self.db.build ~= nil and self.db.build ~= self.build
end

-- Returns how far the scan has come, between 0 and 1
function Scanner:GetProgress()
  local scan = self.db.scan

  if scan == nil then
    return 1
  end

  local total = self:_GetEnd(scan)
  self.progress = math.max(self.progress or 0, math.min(1, scan.nextId / total))
  return self.progress
end

------------------------------------------
-- Scanning
------------------------------------------

-- Adds an item whose info the client has, returns whether it was added
function Scanner:Add(itemId)
  local name, _, quality, itemLevel, minLevel, _, _, _, _, _, sellPrice, classId = GetItemInfo(itemId)

  if name == nil or name == '' then
    return false
  end

  local db = self.db

  if IsDevItem(name) then
    db.unavailable[itemId] = 0
    return false
  end

  local isNew = db.names[itemId] == nil

  db.names[itemId] = name
  db.quality[itemId] = quality
  db.level[itemId] = minLevel or 0
  db.itemLevel[itemId] = itemLevel or 0

  if TEXT_CLASSES[classId] then
    local lines = ReadTooltip(itemId)
    db.text[itemId] = lines and TextOf(lines) or nil

    if SLOT_CLASSES[classId] then
      db.slots[itemId] = lines and SlotsOf(lines) or nil
    end
  end
  db.price[itemId] = (sellPrice or 0) > 0 and sellPrice or nil
  db.unavailable[itemId] = nil

  if isNew then
    self.itemIds[#self.itemIds + 1] = itemId

    for index = 1, #self.listeners do
      self.listeners[index](itemId)
    end
  end

  return true
end

-- Takes over the price the game now tells for a known item. A hotfix changes
-- prices without a new build, so one scanned earlier may be out of date.
function Scanner:RefreshPrice(itemId)
  local name, _, _, _, _, _, _, _, _, _, sellPrice = GetItemInfo(itemId)

  if name ~= nil and self.db.names[itemId] ~= nil then
    self.db.price[itemId] = (sellPrice or 0) > 0 and sellPrice or nil
  end
end

-- Starts scanning in the background. Only items missing from the database
-- are queried, unless it's rebuilt. With 'recheck', items the server did not
-- answer before are queried again regardless of when they last were.
function Scanner:Start(rebuild, onFinish, recheck)
  if self:IsScanning() then
    return false
  end

  local db = self.db

  if recheck then
    for itemId, since in pairs(db.unavailable) do
      if since ~= 0 then
        db.unavailable[itemId] = nil
      end
    end
  end

  if rebuild then
    -- Fresh tables are used since a search may be traversing the current ones
    db.names, db.quality, db.level, db.itemLevel, db.slots, db.text, db.price, db.unavailable =
      {}, {}, {}, {}, {}, {}, {}, {}
    db.scan = nil
    self.itemIds = {}
  end

  db.scan = db.scan or { unresolved = {} }

  -- A scan interrupted by a patch starts over, known items are not queried
  local scan = db.scan
  if scan.build ~= self.build then
    scan.build = self.build
    scan.nextId = 1
    scan.highestId = 0
  end

  -- Requests left unanswered by a previous session are sent again
  self:_Reset()
  for itemId, attempts in pairs(scan.unresolved) do
    if attempts >= const.attempts then
      db.unavailable[itemId] = GetServerTime()
      scan.unresolved[itemId] = nil
    else
      self.attempts[itemId] = attempts
      self.retries[#self.retries + 1] = itemId
    end
  end

  self.onFinish = onFinish
  self.thread = coroutine.create(function()
    self:_Run()
  end)
  self.frame:Show()

  return true
end

function Scanner:_Reset()
  self.pending = {}
  self.pendingCount = 0
  self.live = {}
  self.liveCount = 0
  self.attempts = {}
  self.retries = {}
  self.retried = {}
  self.limit = const.limitInitial
  self.window = { startedAt = GetTime(), answered = 0, retriesAnswered = 0 }
  self.progress = nil
end

function Scanner:_GetEnd(scan)
  return math.max(math.max(scan.highestId, self.db.highestId or 0) + const.gap, const.minEnd)
end

function Scanner:_OnUpdate()
  local thread = self.thread

  if thread == nil then
    self.frame:Hide()
    return
  end

  local success, message = coroutine.resume(thread)

  if coroutine.status(thread) == 'dead' then
    self.thread = nil
    self.frame:Hide()

    if not success then
      geterrorhandler()(message)
    elseif self.onFinish ~= nil then
      self.onFinish(self:GetItemCount())
    end
  end
end

function Scanner:_EndLive(itemId)
  if self.live[itemId] then
    self.live[itemId] = nil
    self.liveCount = self.liveCount - 1
  end
end

function Scanner:_Complete(itemId)
  self:_EndLive(itemId)
  self.pending[itemId] = nil
  self.pendingCount = self.pendingCount - 1
  self.attempts[itemId] = nil
  self.retried[itemId] = nil
end

function Scanner:_Resolve(itemId)
  local scan = self.db.scan

  if scan ~= nil then
    scan.unresolved[itemId] = nil
  end
end

function Scanner:_IsUnavailable(itemId)
  local since = self.db.unavailable[itemId]

  if since == nil then
    return false
  end

  return since == 0 or GetServerTime() - since < const.recheckTime
end

function Scanner:_OnItemInfoReceived(itemId, success)
  if self.pending[itemId] == nil then
    -- The client also receives the info of items encountered in the world.
    -- Of those already known only the price is taken over, reading a tooltip
    -- takes a while.
    if success then
      if self.db.names[itemId] == nil or self:_IsMissing(itemId) then
        self:Add(itemId)
      else
        self:RefreshPrice(itemId)
      end
    end
    return
  end

  -- The info may arrive before it can be read, the request then times out and
  -- is sent again.
  if success and not self:Add(itemId) and not self.db.unavailable[itemId] then
    return
  end

  -- The server refuses to return the item, or it does not exist
  if not success then
    self.db.unavailable[itemId] = GetServerTime()
  end

  local window = self.window
  window.answered = window.answered + 1
  if self.retried[itemId] then
    window.retriesAnswered = window.retriesAnswered + 1
  end

  self:_Complete(itemId)
  self:_Resolve(itemId)
  self.limit = math.min(const.limitMax, self.limit + 1 / self.limit)
end

function Scanner:_Expire()
  local now = GetTime()

  for itemId, requestedAt in pairs(self.pending) do
    local age = now - requestedAt

    if age > const.timeout then
      local attempts = self.attempts[itemId]
      self:_Complete(itemId)

      if attempts < const.attempts then
        self.attempts[itemId] = attempts
        self.retries[#self.retries + 1] = itemId
      else
        -- The server won't answer, e.g. an item that is still hidden
        self.db.unavailable[itemId] = GetServerTime()
        self:_Resolve(itemId)
      end
    elseif age > const.liveTime then
      self:_EndLive(itemId)
    end
  end

  -- Dropped queries are answered on retry, a timeout later, so the cap is
  -- lowered at most once per timeout.
  local window = self.window
  if now - window.startedAt > const.timeout then
    if window.retriesAnswered > const.dropShare * window.answered then
      self.limit = math.max(const.limitMin, self.limit / 2)
    end

    self.window = { startedAt = now, answered = 0, retriesAnswered = 0 }
  end
end

-- Requests an item from the server if it's missing, returns whether it was
function Scanner:_Request(itemId, scan)
  local db = self.db
  local isKnown = db.names[itemId] ~= nil or self:_IsUnavailable(itemId)

  if not isKnown and GetItemInfoInstant(itemId) == nil then
    self:_Resolve(itemId)
    return false
  end

  -- Known items count as well, otherwise a scan would end prematurely
  scan.highestId = math.max(scan.highestId, itemId)

  if self.pending[itemId] ~= nil then
    return false
  end

  if isKnown then
    self:_Resolve(itemId)
    return false
  end

  -- An item due for a recheck is only queried once, most are still hidden
  if db.unavailable[itemId] ~= nil and self.attempts[itemId] == nil then
    self.attempts[itemId] = const.attempts - 1
  end

  db.unavailable[itemId] = nil

  if self:Add(itemId) or db.unavailable[itemId] then
    self:_Resolve(itemId)
    return false
  end

  self.pending[itemId] = GetTime()
  self.pendingCount = self.pendingCount + 1
  self.live[itemId] = true
  self.liveCount = self.liveCount + 1
  self.attempts[itemId] = (self.attempts[itemId] or 0) + 1
  scan.unresolved[itemId] = self.attempts[itemId]
  return true
end

function Scanner:_Run()
  local db = self.db
  local scan = db.scan
  local isExhausted = false

  while not isExhausted or self.pendingCount > 0 or #self.retries > 0 do
    self:_Expire()

    -- Item queries are held back during combat
    if not InCombatLockdown() then
      local checks = 0

      while checks < const.checksPerFrame and self.liveCount < math.floor(self.limit) and
        self.pendingCount < const.pendingMax do
        local retryId = table.remove(self.retries)
        local itemId = retryId

        if itemId == nil and scan.nextId <= self:_GetEnd(scan) then
          itemId = scan.nextId
          scan.nextId = itemId + 1
        end

        if itemId == nil then
          isExhausted = true
          break
        end

        if self:_Request(itemId, scan) and retryId ~= nil then
          self.retried[itemId] = true
        end

        checks = checks + 1
      end
    end

    coroutine.yield()
  end

  db.scan = nil
  db.checkedAt = GetServerTime()
  db.highestId = scan.highestId
  db.build = self.build
end

------------------------------------------
-- Details missing from an older database
------------------------------------------

-- Returns whether an item lacks a detail kept since a later version: the
-- levels, the slots of a bag, or the text of a tooltip
function Scanner:_IsMissing(itemId)
  local db = self.db

  -- Loot only known by the name of the raid data is not asked for, the server
  -- does not answer until it has dropped. The client's own answer fills it.
  if db.quality[itemId] == nil and ns.Data.hiddenNames and ns.Data.hiddenNames[itemId] then
    return false
  end

  if db.level[itemId] == nil or db.itemLevel[itemId] == nil then
    return true
  end

  local classId = select(6, GetItemInfoInstant(itemId))
  return (db.slots[itemId] == nil and SLOT_CLASSES[classId] == true) or
           (db.text[itemId] == nil and TEXT_CLASSES[classId] == true)
end

-- A database built before those details were kept has its items asked for
-- once more, slowly and outside of combat. The answers are added as any other.
-- Which items lack a detail is found out a few at a time, since a login must
-- not wait for every item to be looked at.
function Scanner:StartBackfill()
  local queue = {}

  for index = 1, #self.itemIds do
    queue[index] = self.itemIds[index]
  end

  self.backfill = { pass = 1, queue = queue, index = 1, budget = 0, retry = {} }
  self.backfillFrame:Show()
end

function Scanner:IsBackfilling()
  return self.backfill ~= nil
end

-- Returns how far the missing details have come, between 0 and 1. The first
-- pass, over every item, counts for most of it.
function Scanner:GetBackfillProgress()
  local backfill = self.backfill

  if backfill == nil then
    return 1
  end

  local done = (backfill.index - 1) / math.max(#backfill.queue, 1)

  if backfill.pass == 1 then
    return 0.9 * done
  end

  return 0.9 + 0.1 * (backfill.pass - 2 + done) / math.max(const.backfillPasses - 1, 1)
end

-- Returns whether the client has an item's info, so that it's read without
-- asking the server
local function IsCached(itemId)
  local IsItemDataCachedByID = _G.C_Item and C_Item.IsItemDataCachedByID
  return IsItemDataCachedByID ~= nil and IsItemDataCachedByID(itemId) == true
end

function Scanner:_FinishBackfill()
  self.backfill = nil
  self.backfillFrame:Hide()
  self.db.backfilled = const.backfillVersion
  self.backfillsFinished = (self.backfillsFinished or 0) + 1
end

-- Returns how many backfills have finished since login
function Scanner:CountFinishedBackfills()
  return self.backfillsFinished or 0
end

function Scanner:_OnBackfillUpdate(elapsed)
  local backfill = self.backfill

  -- A scan has the server to itself
  if backfill == nil or self:IsScanning() or InCombatLockdown() then
    return
  end

  backfill.budget = math.min(backfill.budget + elapsed * const.backfillPerSecond, const.backfillPerSecond)

  local clock = _G.debugprofilestop
  local startedAt = clock and clock()
  local count = 0

  while backfill.index <= #backfill.queue do
    if clock and clock() - startedAt >= const.backfillFrameTime or
      not clock and count >= const.backfillFrameItems then
      break
    end

    local itemId = backfill.queue[backfill.index]

    if self:_IsMissing(itemId) then
      -- Only queries to the server wait for their turn
      if not IsCached(itemId) then
        if backfill.budget < 1 then
          break
        end

        backfill.budget = backfill.budget - 1
      end

      self:Add(itemId)
      count = count + 1

      -- The server's answer may still fill it, the next pass looks again
      if self:_IsMissing(itemId) then
        backfill.retry[#backfill.retry + 1] = itemId
      end
    end

    backfill.index = backfill.index + 1
  end

  if backfill.index <= #backfill.queue then
    return
  end

  if #backfill.retry == 0 then
    self:_FinishBackfill()
    return
  end

  -- The answers to the last queries are waited for before the next pass
  backfill.waited = (backfill.waited or 0) + elapsed

  if backfill.waited >= const.timeout then
    if backfill.pass >= const.backfillPasses then
      self:_FinishBackfill()
    else
      backfill.pass = backfill.pass + 1
      backfill.queue, backfill.retry = backfill.retry, {}
      backfill.index, backfill.waited = 1, nil
    end
  end
end
