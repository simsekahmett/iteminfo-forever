local _, ns = ...

-- The windows of the guild: its professions, who has which and the recipes
-- learnt from an item that none of them knows, and the wishlists of its
-- members. Tabs on the game's guild window open them.

local L = ns.L
local DB = ns.DB
local Guild = ns.Guild

-- What both windows do, each adding its own lines
local Window = {}
Window.__index = Window

local GuildFrame = setmetatable({
  name = 'ItemInfoGuildFrame', title = 'Guild professions', x = -120,
  hint = 'ItemInfo users are listed, for the professions whose window they have opened.',
}, Window)
ns.GuildFrame = GuildFrame

local WishlistFrame = setmetatable({
  name = 'ItemInfoGuildWishlistFrame', title = 'Guild wishlists', x = 120,
  hint = 'The wishlists of the guild members who use ItemInfo.',
}, Window)
ns.GuildWishlistFrame = WishlistFrame

local WIDTH, HEIGHT, PADDING = 420, 460, 12
local ROW_HEIGHT = 18

local GOLD = '|cffffd100'
local GRAY = '|cff909090'

local function ClassColored(name, class)
  local color = _G.RAID_CLASS_COLORS and class and RAID_CLASS_COLORS[class]

  if color ~= nil and color.colorStr ~= nil then
    return '|c' .. color.colorStr .. name .. '|r'
  end

  return name
end

local function Message(text)
  return { text = GRAY .. text .. '|r', static = true }
end

local function Member(member, right)
  local whisper = member.online and member.name or member.by or member.name
  local line = {
    text = (member.online or member.isOwn) and ClassColored(member.name, member.class)
      or GRAY .. member.name .. '|r',
    right = right,
    indent = right and 1 or 0,
    static = true,
  }

  -- Nobody whispers their own characters
  if not member.isOwn then
    line.whisper = whisper
    line.tooltip = L['Click to whisper %s']:format(whisper)
  end

  return line
end

function GuildFrame:_GetLines()
  local lines = {}

  if not IsInGuild() then
    lines[1] = Message(L['You are not in a guild.'])
    return lines
  end

  for _, profession in ipairs(DB:GetProfessions()) do
    local members, unknown = Guild:GetProfession(profession)

    if #members > 0 then
      if #lines > 0 then
        lines[#lines + 1] = { static = true }
      end

      lines[#lines + 1] = {
        text = GOLD .. DB:GetProfessionName(profession) .. '|r',
        icon = DB:GetProfessionIcon(profession),
        header = true,
        static = true,
      }

      for _, member in ipairs(members) do
        lines[#lines + 1] = Member(member, L['%d recipes']:format(member.count))
      end

      if #unknown > 0 then
        local isOpen = self.opened[profession]

        lines[#lines + 1] = {
          text = (isOpen and '- ' or '+ ') .. L['Recipes nobody in your guild knows: %d']:format(#unknown),
          indent = 1,
          action = function()
            self.opened[profession] = not isOpen
            self:Refresh()
          end,
        }

        for _, spellId in ipairs(isOpen and unknown or {}) do
          local ref = DB:GetSpellRef(spellId)
          local _, skill = DB:GetSpell(spellId)

          lines[#lines + 1] = {
            ref = ref,
            text = DB:GetColoredName(ref),
            icon = DB:GetIcon(ref),
            right = GRAY .. skill .. '|r',
            indent = 2,
            action = function()
              ns.UI:ShowItem(ref)
            end,
          }
        end
      end
    end
  end

  if #lines == 0 then
    lines[1] = Message(L['No recipes of your guild are known yet.'])
  end

  return lines
end

function WishlistFrame:_GetLines()
  local lines = {}

  if not IsInGuild() then
    lines[1] = Message(L['You are not in a guild.'])
    return lines
  end

  for _, member in ipairs(Guild:GetWishlists()) do
    if #lines > 0 then
      lines[#lines + 1] = { static = true }
    end

    local line = Member(member)
    line.header = true
    lines[#lines + 1] = line

    for _, itemId in ipairs(member.items) do
      lines[#lines + 1] = {
        ref = itemId,
        text = DB:GetColoredName(itemId),
        icon = DB:GetIcon(itemId),
        indent = 1,
        action = function()
          ns.UI:ShowItem(itemId)
        end,
      }
    end
  end

  if #lines == 0 then
    lines[1] = Message(L['No wishlists of your guild are known yet.'])
  end

  return lines
end

function Window:_Create()
  local frame = ns.Theme:CreateFrame(self.name, UIParent)
  self.frame = frame

  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint('CENTER', self.x, 0)
  frame:SetFrameStrata('HIGH')
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag('LeftButton')
  frame:SetScript('OnDragStart', frame.StartMoving)
  frame:SetScript('OnDragStop', frame.StopMovingOrSizing)
  frame:Hide()

  ns.Theme:Skin(frame, 'window')

  -- Escape closes the window
  table.insert(UISpecialFrames, self.name)

  local logo = frame:CreateTexture(nil, 'ARTWORK')
  logo:SetTexture(ns.LOGO)
  logo:SetSize(22, 22)
  logo:SetPoint('TOPLEFT', PADDING - 2, -8)

  local title = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
  title:SetPoint('LEFT', logo, 'RIGHT', 4, 0)
  title:SetText(L[self.title])

  ns.Theme:PlaceClose(frame, ns.Theme:CloseButton(frame))

  local hint = frame:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  hint:SetPoint('BOTTOMLEFT', PADDING, PADDING)
  hint:SetPoint('BOTTOMRIGHT', -PADDING, PADDING)
  hint:SetJustifyH('LEFT')
  hint:SetText(L[self.hint])

  local listHeight = math.floor((HEIGHT - 36 - 46) / ROW_HEIGHT) * ROW_HEIGHT
  self.list = ns.List.New(frame, WIDTH - PADDING * 2, listHeight, ROW_HEIGHT)
  self.list.frame:SetPoint('TOPLEFT', PADDING, -36)

  -- Recipes received and names of items change what is shown
  ns.On('GET_ITEM_INFO_RECEIVED', function()
    self.isDirty = true
  end)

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

function Window:Refresh()
  if self.frame == nil or not self.frame:IsShown() then
    return
  end

  self.lines = self:_GetLines()
  self.list:SetSource(#self.lines, function(index)
    return self.lines[index]
  end, true)
end

function Window:Show()
  if self.frame == nil then
    -- The professions whose unknown recipes are unfolded
    self.opened = {}
    self:_Create()
  end

  self.frame:Show()
  self.frame:Raise()
  self:Refresh()
end

function Window:Toggle()
  if self.frame ~= nil and self.frame:IsShown() then
    self.frame:Hide()
  else
    self:Show()
  end
end

------------------------------------------
-- The tabs on the game's guild window
------------------------------------------

-- Returns a tab in the style of those of the game's window, below another one
local function CreateTab(parent, above, icon, window)
  local tab = CreateFrame('Button', nil, parent)

  tab:SetSize(32, 32)
  tab:SetPoint('TOPLEFT', above, 'BOTTOMLEFT', 0, -20)

  local border = tab:CreateTexture(nil, 'BACKGROUND')
  border:SetTexture('Interface\\SpellBook\\SpellBook-SkillLineTab')
  border:SetSize(64, 64)
  border:SetPoint('TOPLEFT', -3, 11)

  local texture = tab:CreateTexture(nil, 'ARTWORK')
  texture:SetTexture(icon)
  texture:SetAllPoints()

  tab:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square', 'ADD')

  tab:SetScript('OnClick', function()
    window:Toggle()
  end)
  tab:SetScript('OnEnter', function()
    GameTooltip:SetOwner(tab, 'ANCHOR_RIGHT')
    GameTooltip:SetText(L[window.title])
    GameTooltip:Show()
  end)
  tab:SetScript('OnLeave', function()
    GameTooltip:Hide()
  end)

  return tab
end

-- Adds the tabs below those at the side of the guild window, which the game
-- only loads once it is opened
local function AddTabs()
  local window = _G.CommunitiesFrame

  -- The settings are not there before the login
  if GuildFrame.tab ~= nil or Guild.saved == nil or not Guild:HasTabs() or window == nil or window.RosterTab == nil then
    return
  end

  -- A part of the roster's tab, so that they are hidden along with the tabs
  -- when the window is minimized
  GuildFrame.tab = CreateTab(window.RosterTab, window.GuildInfoTab or window.RosterTab, ns.LOGO, GuildFrame)
  -- The star of the wishlist
  WishlistFrame.tab = CreateTab(window.RosterTab, GuildFrame.tab,
                                'Interface\\TargetingFrame\\UI-RaidTargetingIcon_1', WishlistFrame)
end

-- Shows or hides the tabs, as the settings have it
function GuildFrame:UpdateTabs()
  AddTabs()

  local isShown = Guild:HasTabs()
  for _, window in ipairs({ GuildFrame, WishlistFrame }) do
    if window.tab ~= nil then
      window.tab:SetShown(isShown)
    end
  end
end

ns.On('ADDON_LOADED', function(name)
  if name == 'Blizzard_Communities' then
    AddTabs()
  end
end)
