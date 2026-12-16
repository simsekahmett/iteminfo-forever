local _, ns = ...

-- The window of the shopping list: the planned crafts, what to craft first
-- and the materials still to get.

local L = ns.L
local DB = ns.DB
local Shopping = ns.Shopping

local ShoppingFrame = {}
ns.ShoppingFrame = ShoppingFrame

local WIDTH, HEIGHT, PADDING = 420, 460, 12
local ROW_HEIGHT = 18

local GOLD = '|cffffd100'
local GRAY = '|cff909090'
local GREEN = '|cff40c040'

local function Header(lines, text)
  if #lines > 0 then
    lines[#lines + 1] = { static = true }
  end

  lines[#lines + 1] = { text = GOLD .. text .. '|r', header = true, static = true }
end

local function Entry(itemId, text)
  return { ref = itemId, text = text, icon = DB:GetIcon(itemId), indent = 1, static = true }
end

-- Where a material comes from, in a word
local function GetSource(itemId)
  if DB:GetNodes(itemId) ~= nil then
    return L['Gathered']
  elseif ns.Data.vendors[itemId] ~= nil or DB:GetBuyPrice(itemId) ~= nil then
    return L['Vendor']
  elseif DB:GetDrops(itemId) ~= nil then
    return L['Drop']
  end
end

local function Open(itemId)
  ns.UI:ShowItem(itemId)
end

function ShoppingFrame:_GetLines()
  local lines = {}
  local list = Shopping:GetList()

  if #list == 0 then
    lines[1] = { text = GRAY .. L['Add crafts with the line below a recipe in the window.'] .. '|r', static = true }
    return lines
  end

  Header(lines, L['To make'])

  for _, planned in ipairs(list) do
    local ref = DB:GetSpellRef(planned.spell)

    lines[#lines + 1] = {
      ref = ref,
      text = planned.count .. 'x ' .. DB:GetColoredName(ref),
      icon = DB:GetIcon(ref),
      indent = 1,
      right = GRAY .. '+ / -|r',
      action = function()
        Shopping:Change(planned.spell, 1)
      end,
      rightAction = function()
        Shopping:Change(planned.spell, -1)
      end,
    }
  end

  local materials, parts = Shopping:GetMaterials()

  if #parts > 0 then
    Header(lines, L['Craft first'])

    for _, part in ipairs(parts) do
      local line = Entry(part.itemId, part.crafts * part.made .. 'x ' .. DB:GetColoredName(part.itemId))
      line.right = DB:GetProfessionName((DB:GetSpell(part.spellId)))
      line.action = function()
        Open(part.itemId)
      end
      line.rightAction = function()
        Shopping:SetBought(part.itemId, true)
      end
      lines[#lines + 1] = line
    end
  end

  Header(lines, L['Materials'])

  local isMissing = false

  for _, material in ipairs(materials) do
    -- The source goes with the name: beside the numbers it reads as if they
    -- were got from there
    local source = GetSource(material.itemId)
    local line = Entry(material.itemId, DB:GetColoredName(material.itemId) ..
                                          (source and '  ' .. GRAY .. '(' .. source .. ')|r' or ''))

    isMissing = isMissing or material.missing > 0
    line.right = ns.Wishlist:FormatProgress(material.have, material.need)
    line.action = function()
      Open(material.itemId)
    end

    if material.isCraftable then
      line.rightAction = function()
        Shopping:SetBought(material.itemId, false)
      end
    end

    lines[#lines + 1] = line
  end

  local cost, isComplete = Shopping:GetCost(materials)

  lines[#lines + 1] = { static = true }

  if not isMissing then
    lines[#lines + 1] = { text = GREEN .. L['You have every reagent'] .. '|r', static = true }
  elseif cost > 0 then
    local money = ns.FormatMoney(cost)
    lines[#lines + 1] = {
      text = L['To buy'], right = isComplete and money or L['at least %s']:format(money), static = true,
    }
  end

  return lines
end

function ShoppingFrame:_Create()
  local frame = CreateFrame('Frame', 'ItemInfoShoppingFrame', UIParent,
                            _G.BackdropTemplateMixin and 'BackdropTemplate' or nil)
  self.frame = frame

  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint('CENTER', 120, 0)
  frame:SetFrameStrata('HIGH')
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag('LeftButton')
  frame:SetScript('OnDragStart', frame.StartMoving)
  frame:SetScript('OnDragStop', frame.StopMovingOrSizing)
  frame:Hide()

  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark',
      edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
      tile = true,
      tileSize = 32,
      edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(0, 0, 0, 0.95)
  end

  -- Escape closes the window
  table.insert(UISpecialFrames, 'ItemInfoShoppingFrame')

  local logo = frame:CreateTexture(nil, 'ARTWORK')
  logo:SetTexture(ns.LOGO)
  logo:SetSize(22, 22)
  logo:SetPoint('TOPLEFT', PADDING - 2, -8)

  local title = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
  title:SetPoint('LEFT', logo, 'RIGHT', 4, 0)
  title:SetText(L['Shopping list'])

  local close = CreateFrame('Button', nil, frame, 'UIPanelCloseButton')
  close:SetPoint('TOPRIGHT', -2, -2)

  local clear = CreateFrame('Button', nil, frame, 'UIPanelButtonTemplate')
  clear:SetSize(90, 20)
  clear:SetPoint('RIGHT', close, 'LEFT', -2, 0)
  clear:SetText(L['Clear all'])
  clear:SetScript('OnClick', function()
    Shopping:Clear()
  end)

  local hint = frame:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  hint:SetPoint('BOTTOMLEFT', PADDING, PADDING)
  hint:SetPoint('BOTTOMRIGHT', -PADDING, PADDING)
  hint:SetJustifyH('LEFT')
  hint:SetText(L['To make: click for one more, right-click for one less. Below: right-click to buy or craft.'])

  local listHeight = math.floor((HEIGHT - 36 - 46) / ROW_HEIGHT) * ROW_HEIGHT
  self.list = ns.List.New(frame, WIDTH - PADDING * 2, listHeight, ROW_HEIGHT)
  self.list.frame:SetPoint('TOPLEFT', PADDING, -36)

  -- What is in the bags, and the names of items, change what is shown
  local function Update()
    self.isDirty = true
  end
  ns.On('BAG_UPDATE_DELAYED', Update)
  ns.On('GET_ITEM_INFO_RECEIVED', Update)

  self.elapsed = 0
  frame:SetScript('OnUpdate', function(_, elapsed)
    self.elapsed = self.elapsed + elapsed

    if self.elapsed >= 0.5 and self.isDirty then
      self.elapsed, self.isDirty = 0, false
      self:Refresh()
    end
  end)

  ns.Window:Register(frame)
end

function ShoppingFrame:Refresh()
  if self.frame == nil or not self.frame:IsShown() then
    return
  end

  self.lines = self:_GetLines()
  self.list:SetSource(#self.lines, function(index)
    return self.lines[index]
  end, true)
end

function ShoppingFrame:Show()
  if self.frame == nil then
    self:_Create()
  end

  self.frame:Show()
  self.frame:Raise()
  self:Refresh()
end

function ShoppingFrame:Toggle()
  if self.frame ~= nil and self.frame:IsShown() then
    self.frame:Hide()
  else
    self:Show()
  end
end

-- The list opens with the auction house, beside it, when there is something
-- to make, and closes with it unless it was open already
ns.On('AUCTION_HOUSE_SHOW', function()
  if not Shopping:OpensAtAuctions() or Shopping:GetCount() == 0 or (ShoppingFrame.frame ~= nil and ShoppingFrame.frame:IsShown()) then
    return
  end

  ShoppingFrame:Show()
  ShoppingFrame.isForAuctions = true

  local auctions = _G.AuctionHouseFrame or _G.AuctionFrame

  if auctions ~= nil then
    ShoppingFrame.frame:ClearAllPoints()
    ShoppingFrame.frame:SetPoint('TOPLEFT', auctions, 'TOPRIGHT', 8, 0)
  end
end)

ns.On('AUCTION_HOUSE_CLOSED', function()
  if ShoppingFrame.isForAuctions then
    ShoppingFrame.isForAuctions = false
    ShoppingFrame.frame:Hide()
  end
end)
