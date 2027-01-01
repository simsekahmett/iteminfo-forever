local _, ns = ...

-- What crafting an item costs, from the auction house prices Auctionator
-- keeps from its scans and the prices vendors ask.
--
-- Each reagent is counted at its auction price, and only when it has none at
-- its vendor price: what the market asks is what it costs to get, whatever a
-- vendor that is out of stock or far away asks. What the player already has is taken off what is left to buy, but
-- not off the cost: a reagent in the bags could be sold instead.
--
-- Only Auctionator's public API is used, every call guarded: without
-- Auctionator, or should its API change, there are no prices and the
-- tooltips show no cost.

local DB = ns.DB

local Prices = {}
ns.Prices = Prices

local CALLER = 'ItemInfo'

-- The share of a sale the auction house keeps
Prices.AUCTION_CUT = 0.05
-- Auction prices older than this many days are shown as stale
Prices.STALE_DAYS = 3

local function GetApi()
  local auctionator = _G.Auctionator
  local api = type(auctionator) == 'table' and type(auctionator.API) == 'table' and auctionator.API.v1

  if type(api) == 'table' and type(api.GetAuctionPriceByItemID) == 'function' then
    return api
  end
end

-- Returns a positive number an Auctionator function returns, or nil
local function Call(api, name, itemId)
  local call = api[name]

  if type(call) ~= 'function' then
    return nil
  end

  local success, value = pcall(call, CALLER, itemId)
  if success and type(value) == 'number' and value == value and value > 0 and value < math.huge then
    return value
  end
end

-- Whether auction prices can be read
function Prices:IsAvailable()
  return GetApi() ~= nil
end

-- Returns the auction price of an item, and whether it is stale: seen more
-- than STALE_DAYS ago, or so long ago that Auctionator no longer tells
function Prices:GetAuctionPrice(itemId)
  local api = GetApi()
  local price = api and Call(api, 'GetAuctionPriceByItemID', itemId)

  if price == nil then
    return nil
  end

  local age

  if type(api.GetAuctionAgeByItemID) == 'function' then
    local success, days = pcall(api.GetAuctionAgeByItemID, CALLER, itemId)
    age = success and type(days) == 'number' and days or nil
  end

  local isStale = age == nil or age > self.STALE_DAYS

  return math.floor(price + 0.5), isStale
end

-- Returns what vendors ask of the player for an item, a reputation discount
-- taken off, from ItemInfo's data and the vendors visited, or else from
-- Auctionator. Items only sold in a limited number, such as the Dreamfoil of
-- the Darkmoon Faire, have no vendor price: they can not be bought as many as
-- a craft takes.
function Prices:GetVendorPrice(itemId)
  if DB:GetVendors(itemId) ~= nil and not DB:IsSoldUnlimited(itemId) then
    return nil
  end

  local lowest = DB:GetPlayerPrice(itemId)

  if lowest == nil or lowest <= 0 then
    local api = GetApi()
    lowest = api and Call(api, 'GetVendorPriceByItemID', itemId)
  end

  return lowest and math.floor(lowest + 0.5)
end

-- Returns the price one of an item is counted at, where it comes from
-- ('auction' or 'vendor') and whether that price is stale. The auction price
-- comes first, the vendor price is the one to fall back on.
function Prices:GetPrice(itemId)
  local auction, isStale = self:GetAuctionPrice(itemId)

  if auction ~= nil then
    return auction, 'auction', isStale
  end

  local vendor = self:GetVendorPrice(itemId)

  if vendor ~= nil then
    return vendor, 'vendor', false
  end
end

-- Returns how many of an item the player has, in the bags and, with
-- 'withBank', in the bank as the game last saw it
function Prices:GetOwned(itemId, withBank)
  local getCount = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
  local success, count = pcall(getCount or function() return 0 end, itemId, withBank)
  return success and type(count) == 'number' and count or 0
end

-- Returns what one craft of a spell costs:
--   cost       the reagents at their prices, those without one left out
--   toBuy      the same for what the player is missing of them
--   isComplete whether every reagent has a price
--   hasAll     whether the player has every reagent
--   isStale    whether a price counted is stale
--   reagents   { itemId, count, owned, price (one), source, isStale } each
-- or nil when no reagent has an auction price and some have no price at all
function Prices:GetCraftCost(spellId, withBank)
  local _, _, _, _, reagents = DB:GetSpell(spellId)

  if reagents == nil or not self:IsAvailable() then
    return nil
  end

  local result = { cost = 0, toBuy = 0, isComplete = true, hasAll = true, isStale = false, reagents = {} }
  local hasAuction = false

  for index = 1, #reagents, 2 do
    local itemId, count = reagents[index], reagents[index + 1]
    local price, source, isStale = self:GetPrice(itemId)
    local owned = self:GetOwned(itemId, withBank)

    result.hasAll = result.hasAll and owned >= count

    result.reagents[#result.reagents + 1] = {
      itemId = itemId, count = count, owned = owned, price = price, source = source, isStale = isStale,
    }

    if price ~= nil then
      hasAuction = hasAuction or source == 'auction'
      result.cost = result.cost + price * count
      result.toBuy = result.toBuy + price * math.max(0, count - owned)
      result.isStale = result.isStale or isStale
    else
      result.isComplete = false
    end
  end

  -- A vendor price or two alone, the rest unknown, tells nothing
  return (hasAuction or result.isComplete) and result or nil
end

-- Returns the cheapest way to craft an item with its spell ID, as
-- GetCraftCost tells, preferring the recipes whose reagents all have a price
function Prices:GetCheapestCraft(itemId, withBank)
  local best, bestSpell

  for _, spellId in ipairs(DB:GetCreatedBy(itemId) or {}) do
    local craft = self:GetCraftCost(spellId, withBank)

    if craft ~= nil then
      local _, _, _, _, _, made = DB:GetSpell(spellId)
      craft.made = made
      craft.perItem = craft.cost / made

      if best == nil or craft.isComplete and not best.isComplete
        or craft.isComplete == best.isComplete and craft.perItem < best.perItem then
        best, bestSpell = craft, spellId
      end
    end
  end

  return best, bestSpell
end

-- Returns the bundles of a Waylaid Crate at their prices, the cheapest first,
-- those without a price last: { itemId, count, owned, price (one), cost (all),
-- source, isStale } each. Returns nil for any other item, and when no bundle
-- has a price.
function Prices:GetCrateFills(itemId, withBank)
  local fills = DB:GetCrateFills(itemId)

  if fills == nil or not self:IsAvailable() then
    return nil
  end

  local result = {}

  for index = 1, #fills, 2 do
    local reagentId, count = fills[index], fills[index + 1]
    local price, source, isStale = self:GetPrice(reagentId)

    result[#result + 1] = {
      itemId = reagentId, count = count, owned = self:GetOwned(reagentId, withBank), price = price,
      cost = price and price * count, source = source, isStale = isStale, order = index,
    }
  end

  table.sort(result, function(a, b)
    local first, second = a.cost or math.huge, b.cost or math.huge

    if first ~= second then
      return first < second
    end

    return a.order < b.order
  end)

  return result[1].cost ~= nil and result or nil
end

-- Returns what selling what one craft makes on the auction house brings
-- after its cut, and the profit over the cost of the craft
function Prices:GetProfit(itemId, craft)
  local price, isStale = self:GetAuctionPrice(itemId)

  if price == nil then
    return nil
  end

  local revenue = math.floor(price * craft.made * (1 - self.AUCTION_CUT))
  return revenue - craft.cost, price, isStale
end
