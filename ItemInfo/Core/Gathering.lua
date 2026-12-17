local _, ns = ...

-- The herbs and veins: which of them an item is gathered from, the skill that
-- takes and the zones they are found in. Also the other objects that hold an
-- item, such as what lies on the ground.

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

-- { areaId, { x, y, ... }, ... } -> { { areaId, name, points }, ... }
local function Zones(places)
  local zones = {}

  for at = 1, #places - 1, 2 do
    local areaId = places[at]
    local name = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(areaId)

    if name ~= nil then
      zones[#zones + 1] = { areaId = areaId, name = name, points = places[at + 1] }
    end
  end

  return zones
end

-- Returns the zones of a node, those with the most of it first:
-- { areaId, name, points = { x, y, ... } }
function DB:GetNodeZones(index)
  return Zones(Data.nodes[index][ZONES])
end

-- Indices of an object's fields in 'Data.objects'
local OBJECT_NAME, OBJECT_ITEMS, OBJECT_ZONES = 1, 2, 3

local objectsByItem

-- Returns the objects other than herbs and veins holding an item, or nil
function DB:GetObjects(itemId)
  if objectsByItem == nil then
    objectsByItem = {}

    for index, object in ipairs(Data.objects or {}) do
      for _, held in ipairs(object[OBJECT_ITEMS]) do
        objectsByItem[held] = objectsByItem[held] or {}
        table.insert(objectsByItem[held], index)
      end
    end
  end

  return objectsByItem[itemId]
end

function DB:GetObjectName(index)
  local name = Data.objects[index][OBJECT_NAME]
  return Data.nodeNames and Data.nodeNames[name] or name
end

-- Returns the zones of an object, as 'GetNodeZones' does
function DB:GetObjectZones(index)
  return Zones(Data.objects[index][OBJECT_ZONES])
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
