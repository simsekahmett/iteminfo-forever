local _, ns = ...

-- The herbs and veins: which of them an item is gathered from, the skill that
-- takes and the zones they are found in.

local Data = ns.Data
local DB = ns.DB

-- Indices of a node's fields in 'Data.nodes'
local NAME, PROF, SKILL, ITEMS, ZONES = 1, 2, 3, 4, 5

DB.HERBALISM, DB.MINING = 5, 7

local byItem

-- itemId -> { node, ... }, the nodes by skill as the data lists them
local function ByItem()
  if byItem == nil then
    byItem = {}

    for index, node in ipairs(Data.nodes or {}) do
      for _, itemId in ipairs(node[ITEMS]) do
        byItem[itemId] = byItem[itemId] or {}
        table.insert(byItem[itemId], index)
      end
    end
  end

  return byItem
end

-- Returns the nodes an item is gathered from, or nil
function DB:GetNodes(itemId)
  return ByItem()[itemId]
end

-- Returns a node's name, profession and required skill
function DB:GetNode(index)
  local node = Data.nodes[index]
  local name = Data.nodeNames and Data.nodeNames[node[NAME]] or node[NAME]
  return name, node[PROF], node[SKILL]
end

-- Returns the zones of a node, those with the most of it first:
-- { areaId, name, points = { x, y, ... } }
function DB:GetNodeZones(index)
  local places, zones = Data.nodes[index][ZONES], {}

  for at = 1, #places - 1, 2 do
    local areaId = places[at]
    local name = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(areaId)

    if name ~= nil then
      zones[#zones + 1] = { areaId = areaId, name = name, points = places[at + 1] }
    end
  end

  return zones
end

-- Returns the items gathered with a profession, those of the easiest nodes
-- first, and the skill each takes
function DB:GetGathered(profession)
  local items, skills = {}, {}

  for _, node in ipairs(Data.nodes or {}) do
    if node[PROF] == profession then
      for _, itemId in ipairs(node[ITEMS]) do
        if skills[itemId] == nil then
          items[#items + 1] = itemId
          skills[itemId] = node[SKILL]
        end
      end
    end
  end

  return items, skills
end
