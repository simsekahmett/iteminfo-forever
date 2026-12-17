local _, ns = ...

-- Pins on the world map where the creatures that drop the items on the
-- wishlist are. A zone map shows them where they are, a continent map shows
-- them too, so that the zone to go to is found at a glance.
--
-- A zone map has a star at each of the places a creature spawns at, up to
-- ten of them spread over where it roams. A continent map has one per
-- creature, enough to tell which zone to go to.
--
-- The pins are drawn by the game's own map framework: a data provider added
-- to the world map, and a pin template defined in MapPins.xml.

local L = ns.L
local Data = ns.Data
local DB = ns.DB

local MapPins = {}
ns.MapPins = MapPins

local TEMPLATE = 'ItemInfoMapPinTemplate'
local GRAY = '|cff909090'

-- The map types of Enum.UIMapType, for clients without the enum
local MAP_TYPE = (_G.Enum and Enum.UIMapType) or {}
local CONTINENT = MAP_TYPE.Continent or 2
local ZONE = MAP_TYPE.Zone or 3

-- The highest map ID looked at when matching zones to maps
local maxMapId = 5000

------------------------------------------
-- Pin
------------------------------------------

-- The mixin of the pin template, the XML refers to it by name. What the map
-- framework's own mixin brings is added once the world map is there.
local PinMixin = {}
_G.ItemInfoMapPinMixin = PinMixin

function PinMixin:OnLoad()
  if self.UseFrameLevelType then
    self:UseFrameLevelType(MapPins.frameLevelType)
  end

  -- Pins keep a readable size whatever the zoom
  if self.SetScalingLimits then
    pcall(self.SetScalingLimits, self, 1, 1.0, 1.25)
  end
end

-- Lifts the star above the pins of other addons, whenever the map sets its
-- frame level
function PinMixin:Raise()
  local top = MapPins.topLevel

  if top ~= nil and (self:GetFrameLevel() or 0) < top then
    self:SetFrameLevel(top)
  end
end

function PinMixin:ApplyFrameLevel()
  local base = _G.MapCanvasPinMixin and MapCanvasPinMixin.ApplyFrameLevel

  if base ~= nil then
    base(self)
  end

  self:Raise()
end

-- The icon of each kind of place
local ICONS = {
  drop = 'Interface\\TargetingFrame\\UI-RaidTargetingIcon_1',
  vendor = 'Interface\\GossipFrame\\VendorGossipIcon',
  quest = 'Interface\\GossipFrame\\AvailableQuestIcon',
  node = 'Interface\\TargetingFrame\\UI-RaidTargetingIcon_4',
  object = 'Interface\\TargetingFrame\\UI-RaidTargetingIcon_2',
  shown = 'Interface\\TargetingFrame\\UI-RaidTargetingIcon_7',
}
MapPins.ICONS = ICONS

-- A pin of a place, see MapPins:_GetPlaces
function PinMixin:OnAcquired(place, x, y)
  self.place = place
  self.npcId, self.itemIds = place.npcId, place.itemIds
  self:SetPosition(x, y)

  local icon = ICONS[place.isShown and 'shown' or place.kind]

  if type(self.Icon) == 'table' then
    self.Icon:SetTexture(icon)
    self.Glow:SetTexture(icon)
  end
end

function PinMixin:OnMouseEnter()
  local place = self.place
  local name, zone, x, y

  if place.npcId ~= nil then
    name, zone, x, y = DB:GetNpc(place.npcId)
  else
    name = place.node and DB:GetNode(place.node) or DB:GetObjectName(place.object)
    zone, x = C_Map.GetAreaInfo(place.areaId), -1
  end

  GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
  GameTooltip:AddLine('|T' .. ICONS[place.kind] .. ':0|t ' .. name)

  if zone ~= nil then
    GameTooltip:AddLine(GRAY .. (x >= 0 and string.format('%s (%.1f, %.1f)', zone, x, y) or zone) .. '|r')
  end

  for _, itemId in ipairs(self.itemIds) do
    GameTooltip:AddLine('  ' .. DB:GetColoredName(itemId), 1, 1, 1)
  end

  GameTooltip:Show()
end

function PinMixin:OnMouseLeave()
  GameTooltip:Hide()
end

------------------------------------------
-- Zones
------------------------------------------

-- Returns the map of a zone of the drop data, which knows zones by their
-- area ID. Maps are matched by name, zones first, then other maps.
function MapPins:_GetMapId(areaId)
  if not (C_Map and C_Map.GetMapInfo) then
    return nil
  end

  if self.byName == nil then
    local byName, typeOf = {}, {}

    for mapId = 1, maxMapId do
      local info = C_Map.GetMapInfo(mapId)

      if info ~= nil and info.name ~= nil and info.name ~= '' then
        local known = byName[info.name]
        local isZone = info.mapType == ZONE

        if known == nil or (isZone and typeOf[known] ~= ZONE) then
          byName[info.name] = mapId
          typeOf[mapId] = info.mapType
        end
      end
    end

    self.byName, self.byArea = byName, {}
  end

  local mapId = self.byArea[areaId]

  if mapId == nil then
    local name = C_Map.GetAreaInfo and C_Map.GetAreaInfo(areaId)
    mapId = name ~= nil and self.byName[name] or false
    self.byArea[areaId] = mapId
  end

  return mapId or nil
end

-- Returns the points of an NPC, 0 to 1, or nil if its place is unknown
local function GetNpcPoints(npcId)
  local npc = Data.npcs[npcId]

  if npc == nil or npc[2] <= 0 or npc[3] < 0 or npc[4] < 0 then
    return nil
  end

  local spawns = Data.spawns and Data.spawns[npcId]

  if spawns == nil then
    return { { npc[3] / 100, npc[4] / 100 } }
  end

  local points = {}

  for index = 1, #spawns - 1, 2 do
    points[#points + 1] = { spawns[index] / 100, spawns[index + 1] / 100 }
  end

  return points
end

-- Returns the place of an NPC: its map, points and no items yet
function MapPins:_NpcPlace(npcId, kind)
  local points = GetNpcPoints(npcId)
  local mapId = points and self:_GetMapId(Data.npcs[npcId][2])

  if mapId ~= nil then
    return { key = 'npc' .. npcId, npcId = npcId, kind = kind, mapId = mapId, points = points, itemIds = {} }
  end
end

-- Returns the place of a herb or vein in a zone
function MapPins:_NodePlace(node, zone)
  local mapId = self:_GetMapId(zone.areaId)

  if mapId == nil then
    return nil
  end

  local points = {}

  for index = 1, #zone.points - 1, 2 do
    points[#points + 1] = { zone.points[index] / 100, zone.points[index + 1] / 100 }
  end

  return { key = 'node' .. node .. ':' .. zone.areaId, node = node, areaId = zone.areaId, kind = 'node',
           mapId = mapId, points = points, itemIds = {} }
end

-- Returns the place of another object holding items in a zone
function MapPins:_ObjectPlace(object, zone)
  local place = self:_NodePlace(object, zone)

  if place ~= nil then
    place.key, place.kind = 'object' .. object .. ':' .. zone.areaId, 'object'
    place.node, place.object = nil, object
  end

  return place
end

-- Returns what to pin, by key: where the wishlist items can be got, from
-- creatures, vendors, quest givers, herbs, veins and other objects, and the
-- place shown from the window
function MapPins:_GetPlaces()
  local places = {}

  -- A place known for several reasons keeps the kind it was first added as
  local function Want(key, itemId, Create, ...)
    local place = places[key]

    if place == nil then
      place = Create(self, ...)
      places[key] = place
    end

    if place ~= nil and place.itemIds[#place.itemIds] ~= itemId then
      place.itemIds[#place.itemIds + 1] = itemId
    end
  end

  local function WantNpc(npcId, kind, itemId)
    Want('npc' .. npcId, itemId, self._NpcPlace, npcId, kind)
  end

  for _, itemId in ipairs(self.options.enabled and ns.Wishlist:GetItems() or {}) do
    for _, npcId in ipairs((DB:GetDrops(itemId)) or {}) do
      WantNpc(npcId, 'drop', itemId)
    end

    for _, npcId in ipairs(DB:GetUsableVendors(itemId) or {}) do
      WantNpc(npcId, 'vendor', itemId)
    end

    for _, questId in ipairs(DB:GetUsableQuestRewards(itemId) or {}) do
      local giver = select(6, DB:GetQuest(questId))

      if giver ~= nil then
        WantNpc(giver, 'quest', itemId)
      end
    end

    for _, node in ipairs(DB:GetNodes(itemId) or {}) do
      for _, zone in ipairs(DB:GetNodeZones(node)) do
        Want('node' .. node .. ':' .. zone.areaId, itemId, self._NodePlace, node, zone)
      end
    end

    for _, object in ipairs(DB:GetObjects(itemId) or {}) do
      for _, zone in ipairs(DB:GetObjectZones(object)) do
        Want('object' .. object .. ':' .. zone.areaId, itemId, self._ObjectPlace, object, zone)
      end
    end
  end

  if self.shown ~= nil then
    places[self.shown.key] = places[self.shown.key] or self.shown
  end

  for key, place in pairs(places) do
    place.isShown = self.shown ~= nil and key == self.shown.key
  end

  return places
end

-- Returns where a point of a zone lies on the map shown, if it shows there:
-- on the zone's own map, or on the continent around it
local function Place(place, point, mapId)
  local x, y = point[1], point[2]

  if place.mapId == mapId then
    return x, y
  end

  local info = C_Map.GetMapInfo(mapId)
  if info == nil or info.mapType == nil or info.mapType > CONTINENT or not C_Map.GetMapRectOnMap then
    return nil
  end

  local left, right, top, bottom = C_Map.GetMapRectOnMap(place.mapId, mapId)
  if left == nil or right == nil or right <= left or bottom <= top then
    return nil
  end

  return left + x * (right - left), top + y * (bottom - top)
end

------------------------------------------
-- Data provider
------------------------------------------

local Provider = {}

function Provider:RemoveAllData()
  self:GetMap():RemoveAllPinsByTemplate(TEMPLATE)
end

function Provider:RefreshAllData()
  self:RemoveAllData()

  local map = self:GetMap()
  local mapId = map:GetMapID()
  if mapId == nil then
    return
  end

  MapPins:_FindTopLevel(map)

  local places = MapPins:_GetPlaces()
  local keys = {}

  for key in pairs(places) do
    keys[#keys + 1] = key
  end
  table.sort(keys)

  -- One star failing must not take the others with it
  local pins = {}

  for _, key in ipairs(keys) do
    local place = places[key]
    -- Away from its zone, a single pin tells where the place is
    local count = place.mapId == mapId and #place.points or 1

    for index = 1, count do
      local x, y = Place(place, place.points[index], mapId)

      if x ~= nil then
        local success, result = pcall(map.AcquirePin, map, TEMPLATE, place, x, y)

        if success and result ~= nil then
          result:Raise()
          pins[#pins + 1] = result
        elseif not success and not MapPins.hasFailed then
          MapPins.hasFailed = true
          geterrorhandler()(result)
        end
      end
    end
  end

  -- Other addons may draw their pins right after the map opens, the stars
  -- are lifted above those once they are there
  if #pins > 0 then
    C_Timer.After(0.2, function()
      MapPins:_FindTopLevel(map)

      for _, pin in ipairs(pins) do
        if pin:IsShown() and pin.place ~= nil then
          pin:Raise()
        end
      end
    end)
  end
end

-- Finds the highest frame level of the other pins on the map, and their
-- icons a level below, which the stars go just above
function MapPins:_FindTopLevel(map)
  self.topLevel = nil

  if map.GetCanvas == nil then
    return
  end

  local top = 0

  local function Visit(frame, depth)
    for _, child in ipairs({ frame:GetChildren() }) do
      if child.place == nil and child.GetFrameLevel ~= nil then
        top = math.max(top, child:GetFrameLevel() or 0)

        if depth < 2 then
          Visit(child, depth + 1)
        end
      end
    end
  end

  Visit(map:GetCanvas(), 1)
  self.topLevel = top > 0 and math.min(top + 1, 9999) or nil
end

------------------------------------------
-- Public
------------------------------------------

-- Redraws the pins, after the wishlist changed say
function MapPins:Refresh()
  if self.isAdded and WorldMapFrame:IsShown() then
    local success, message = pcall(Provider.RefreshAllData, Provider)
    if not success then
      geterrorhandler()(message)
    end
  end
end

-- Pins a place and opens the world map on it, with a TomTom waypoint if
-- TomTom is there. The place shown already is taken off instead.
function MapPins:_Show(place, title)
  if place == nil then
    return false
  end

  self:_RemoveWaypoint()

  if self.shown ~= nil and self.shown.key == place.key then
    self.shown = nil
    self:Refresh()
    return false
  end

  self.shown = place

  local tomtom = _G.TomTom
  if tomtom ~= nil and tomtom.AddWaypoint ~= nil then
    local success, waypoint = pcall(tomtom.AddWaypoint, tomtom, place.mapId, place.points[1][1],
                                    place.points[1][2], { title = title, from = 'ItemInfo', persistent = false })
    self.waypoint = success and waypoint or nil
  end

  -- The game keeps addons from opening panels in combat
  if not InCombatLockdown() then
    if _G.OpenWorldMap ~= nil then
      pcall(OpenWorldMap, place.mapId)
    elseif _G.WorldMapFrame ~= nil and WorldMapFrame.SetMapID ~= nil then
      WorldMapFrame:Show()
      WorldMapFrame:SetMapID(place.mapId)
    end
  end

  self:Refresh()
  return true
end

function MapPins:_RemoveWaypoint()
  if self.waypoint ~= nil and _G.TomTom ~= nil and TomTom.RemoveWaypoint ~= nil then
    pcall(TomTom.RemoveWaypoint, TomTom, self.waypoint)
  end

  self.waypoint = nil
end

-- Whether an NPC has a place that can be shown
function MapPins:CanShowNpc(npcId)
  return GetNpcPoints(npcId) ~= nil and self:_GetMapId(Data.npcs[npcId][2]) ~= nil
end

-- Shows an NPC on the map, for an item, returns whether it is shown now
function MapPins:ShowNpc(npcId, itemId, kind)
  local place = self:_NpcPlace(npcId, kind or 'drop')

  if place ~= nil then
    place.itemIds[1] = itemId
  end

  return self:_Show(place, (DB:GetNpc(npcId)))
end

function MapPins:ShowNode(node, zone, itemId)
  local place = self:_NodePlace(node, zone)

  if place ~= nil then
    place.itemIds[1] = itemId
  end

  return self:_Show(place, (DB:GetNode(node)))
end

function MapPins:ShowObject(object, zone, itemId)
  local place = self:_ObjectPlace(object, zone)

  if place ~= nil then
    place.itemIds[1] = itemId
  end

  return self:_Show(place, DB:GetObjectName(object))
end

-- Turns the pins on or off, returns whether they're on
function MapPins:Toggle()
  self.options.enabled = not self.options.enabled
  self:Refresh()
  return self.options.enabled
end

function MapPins:_Add()
  if self.isAdded or _G.WorldMapFrame == nil or WorldMapFrame.AddDataProvider == nil
    or _G.MapCanvasDataProviderMixin == nil then
    return
  end

  -- Inherits from the framework's mixins, keeping what ItemInfo defines
  local function Inherit(target, base)
    for key, value in pairs(base or {}) do
      if target[key] == nil then
        target[key] = value
      end
    end
  end

  Inherit(Provider, MapCanvasDataProviderMixin)
  Inherit(PinMixin, _G.MapCanvasPinMixin)

  -- Stars go above every other pin, those of other addons such as Questie's
  -- creature icons included, which would hide them. A map that doesn't know
  -- the topmost level gets the one of the zones' points of interest.
  self.frameLevelType = 'PIN_FRAME_LEVEL_AREA_POI'

  local manager = WorldMapFrame.GetPinFrameLevelsManager and WorldMapFrame:GetPinFrameLevelsManager()
  if manager ~= nil and manager.GetValidFrameLevel ~= nil then
    local isKnown, level = pcall(manager.GetValidFrameLevel, manager, 'PIN_FRAME_LEVEL_TOPMOST')

    if isKnown and type(level) == 'number' then
      self.frameLevelType = 'PIN_FRAME_LEVEL_TOPMOST'
    end
  end

  self.isAdded = true
  WorldMapFrame:AddDataProvider(Provider)
end

function MapPins:Init(saved)
  saved.mapPins = saved.mapPins or { enabled = true }
  self.options = saved.mapPins
  self.provider = Provider

  self:_Add()

  -- The world map may load after ItemInfo
  if not self.isAdded then
    ns.On('ADDON_LOADED', function(name)
      if name == 'Blizzard_WorldMap' then
        self:_Add()
      end
    end)
  end
end
