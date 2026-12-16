local _, ns = ...

-- The crafts a character plans to make, and what it takes to make them: a
-- reagent that is crafted itself is broken down into its own reagents, and
-- what the bags and the bank hold is taken off.
--
-- The list belongs to the character, as the wishlist does.

local DB = ns.DB

local Shopping = {}
ns.Shopping = Shopping

local ALCHEMY, LEATHERWORKING = 4, 3
local MAX_COUNT = 999

local function Owned(itemId)
  local getCount = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
  return getCount and getCount(itemId, true) or 0
end

local function Changed()
  if ns.ShoppingFrame then
    ns.ShoppingFrame:Refresh()
  end

  if ns.UI.OnShoppingChanged then
    ns.UI:OnShoppingChanged()
  end
end

-- Returns the planned crafts: { spell, count } each, in the order added
function Shopping:GetList()
  local list = {}

  for _, entry in ipairs(self.options.list) do
    -- A recipe may be gone after an update of the data
    if DB:GetSpell(entry.spell) ~= nil then
      list[#list + 1] = entry
    end
  end

  return list
end

function Shopping:GetCount()
  return #self:GetList()
end

-- Returns how many crafts of a spell are planned
function Shopping:GetPlanned(spellId)
  for _, entry in ipairs(self.options.list) do
    if entry.spell == spellId then
      return entry.count
    end
  end

  return 0
end

-- Plans more, or with a negative number fewer, crafts of a spell
function Shopping:Change(spellId, delta)
  local list = self.options.list

  for index, entry in ipairs(list) do
    if entry.spell == spellId then
      entry.count = math.min(MAX_COUNT, entry.count + delta)

      if entry.count <= 0 then
        table.remove(list, index)
      end

      Changed()
      return
    end
  end

  if delta > 0 then
    list[#list + 1] = { spell = spellId, count = math.min(MAX_COUNT, delta) }
    Changed()
  end
end

function Shopping:Clear()
  self.options.list = {}
  self.options.buy = {}
  Changed()
end

-- Picks whether a reagent that can be crafted is bought or crafted
function Shopping:SetBought(itemId, isBought)
  self.options.buy[itemId] = isBought and true or false
  Changed()
end

-- Returns the recipe a reagent is made with, or nil to get it as it is.
-- Unless the player picked otherwise, what vendors sell is bought, and so is
-- what a transmute or a conversion of leather would make: those turn one
-- material into another rather than make a part.
function Shopping:_GetRecipe(itemId, making)
  local choice = self.options.buy[itemId]

  if choice == true or (choice == nil and ns.Data.vendors[itemId] ~= nil) then
    return nil
  end

  local found

  for _, spellId in ipairs(DB:GetCreatedBy(itemId) or {}) do
    local profession, _, _, _, reagents = DB:GetSpell(spellId)
    local isUsable = #reagents > 0

    if choice == nil then
      if profession == ALCHEMY then
        -- Only potions and the like, class 0, are parts
        isUsable = isUsable and select(6, ns.GetItemInfoInstant(itemId)) == 0
      elseif profession == LEATHERWORKING then
        isUsable = isUsable and #reagents > 2
      end
    end

    -- A recipe taking what is being made would go round in circles
    for index = 1, #reagents, 2 do
      isUsable = isUsable and not making[reagents[index]]
    end

    if isUsable then
      if ns.Professions:GetStatus(spellId) == 'known' then
        return spellId
      end

      found = found or spellId
    end
  end

  return found
end

-- Returns what the planned crafts take:
--   materials  { itemId, need, have, missing, isCraftable } each, what has to
--              be got
--   parts      { itemId, spellId, crafts, made } each, what to craft first,
--              in the order to craft them
function Shopping:GetMaterials()
  local stock, materials, parts = {}, {}, {}
  local materialOf, partOf, making = {}, {}, {}

  local function Demand(itemId, quantity)
    if stock[itemId] == nil then
      stock[itemId] = Owned(itemId)
    end

    local taken = math.min(stock[itemId], quantity)
    stock[itemId] = stock[itemId] - taken

    local missing = quantity - taken
    making[itemId] = true
    local spellId = missing > 0 and self:_GetRecipe(itemId, making) or nil

    if spellId ~= nil then
      local _, _, _, _, reagents, made = DB:GetSpell(spellId)
      local crafts = math.ceil(missing / made)
      -- What a craft makes beyond the need serves the next one
      stock[itemId] = stock[itemId] + crafts * made - missing

      for index = 1, #reagents, 2 do
        Demand(reagents[index], reagents[index + 1] * crafts)
      end

      local part = partOf[spellId]
      if part == nil then
        part = { itemId = itemId, spellId = spellId, crafts = 0, made = made }
        partOf[spellId] = part
        parts[#parts + 1] = part
      end
      part.crafts = part.crafts + crafts
    else
      local material = materialOf[itemId]
      if material == nil then
        material = { itemId = itemId, need = 0, missing = 0, have = Owned(itemId),
                     isCraftable = DB:GetCreatedBy(itemId) ~= nil }
        materialOf[itemId] = material
        materials[#materials + 1] = material
      end
      material.need = material.need + quantity
      material.missing = material.missing + missing
    end

    making[itemId] = nil
  end

  for _, entry in ipairs(self:GetList()) do
    local _, _, _, _, reagents = DB:GetSpell(entry.spell)

    for index = 1, #reagents, 2 do
      Demand(reagents[index], reagents[index + 1] * entry.count)
    end
  end

  return materials, parts
end

-- Returns what the missing materials cost at the prices known, and whether
-- every one of them has a price
function Shopping:GetCost(materials)
  local cost, isComplete = 0, true

  for _, material in ipairs(materials) do
    if material.missing > 0 then
      local price = ns.Prices:GetPrice(material.itemId)

      if price == nil then
        isComplete = false
      else
        cost = cost + price * material.missing
      end
    end
  end

  return cost, isComplete
end

-- Whether the list opens with the auction house, for every character
function Shopping:OpensAtAuctions()
  return self.account.shoppingAtAuctions ~= false
end

function Shopping:SetOpensAtAuctions(isOpening)
  self.account.shoppingAtAuctions = isOpening and true or false
end

function Shopping:Init(saved, account)
  self.account = account
  saved.shopping = saved.shopping or {}
  saved.shopping.list = saved.shopping.list or {}
  saved.shopping.buy = saved.shopping.buy or {}
  self.options = saved.shopping
end
