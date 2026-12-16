local _, ns = ...

-- The look of the windows in one place: their frames, controls and colors.
-- Every window asks here for what it draws, so that a theme only has to
-- change this file.
--
-- 'classic' is the game's own frames and buttons, 'modern' is flat and dark,
-- 'forever' is the framed panels of the Forever client's own windows.
-- A theme decides how the widgets are made, so a change shows after a reload.
local Theme = {}
ns.Theme = Theme

Theme.LIST = { 'classic', 'modern', 'forever' }
Theme.DEFAULT = 'classic'

-- How far the title bar of a Forever panel stands above the window's contents
local TITLE_BAR = 20

local db = {}
local active = Theme.DEFAULT

local WHITE = 'Interface\\Buttons\\WHITE8X8'
local HIGHLIGHT = 'Interface\\QuestFrame\\UI-QuestTitleHighlight'

local DIALOG = {
  bgFile = 'Interface\\DialogFrame\\UI-DialogBox-Background-Dark',
  edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
  tile = true,
  tileSize = 32,
  edgeSize = 16,
  insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local TOOLTIP = {
  bgFile = 'Interface\\Tooltips\\UI-Tooltip-Background',
  edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
  tile = true,
  tileSize = 16,
  edgeSize = 16,
  insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local FLAT = {
  bgFile = WHITE,
  edgeFile = WHITE,
  edgeSize = 1,
  insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

-- The kinds of frame: 'window' and 'page' are windows of their own, a page
-- without a title bar; a 'menu' opens below a button; a 'panel' lies over a
-- window's contents
local FRAMES = {
  classic = {
    window = { backdrop = DIALOG, color = { 0, 0, 0, 0.95 } },
    page = { backdrop = DIALOG, color = { 0, 0, 0, 0.95 } },
    menu = { backdrop = DIALOG },
    panel = { backdrop = TOOLTIP, color = { 0.05, 0.05, 0.05, 0.98 } },
  },
  modern = {
    window = { backdrop = FLAT, color = { 0.06, 0.067, 0.082, 0.97 }, border = { 0.2, 0.22, 0.26, 1 }, header = 32 },
    page = { backdrop = FLAT, color = { 0.06, 0.067, 0.082, 0.97 }, border = { 0.2, 0.22, 0.26, 1 } },
    menu = { backdrop = FLAT, color = { 0.09, 0.1, 0.125, 1 }, border = { 0.23, 0.25, 0.3, 1 } },
    panel = { backdrop = FLAT, color = { 0.09, 0.1, 0.125, 0.99 }, border = { 0.23, 0.25, 0.3, 1 } },
  },
}

local COLORS = {
  classic = {
    listBackground = { 0, 0, 0, 0.35 },
    scrollTrack = { 1, 1, 1, 0.05 },
    scrollThumb = { 0.8, 0.7, 0.4, 0.8 },
    rowHover = { 1, 1, 1, 0.12 },
    rowSelected = { 0.9, 0.7, 0.2, 0.25 },
    separator = { 0.6, 0.6, 0.6, 0.45 },
    stripe = { 1, 1, 1, 0.04 },
    columnHover = { 1, 1, 1, 0.08 },
    columnReference = { 0.9, 0.7, 0.2, 0.15 },
    card = { 1, 0.9, 0.7, 0.06 },
    cardHeader = { 0.9, 0.7, 0.2, 0.16 },
    cardBar = { 0.9, 0.7, 0.2, 0.9 },
  },
  modern = {
    listBackground = { 1, 1, 1, 0.035 },
    scrollTrack = { 1, 1, 1, 0.04 },
    scrollThumb = { 0.36, 0.39, 0.46, 0.9 },
    rowHover = { 1, 1, 1, 0.07 },
    rowSelected = { 0.91, 0.77, 0.35, 0.2 },
    separator = { 0.3, 0.33, 0.4, 0.6 },
    stripe = { 1, 1, 1, 0.035 },
    columnHover = { 1, 1, 1, 0.06 },
    columnReference = { 0.91, 0.77, 0.35, 0.14 },
    control = { 0.125, 0.141, 0.173, 1 },
    controlBorder = { 0.23, 0.25, 0.3, 1 },
    controlHover = { 1, 1, 1, 0.08 },
    accent = { 0.91, 0.77, 0.35, 1 },
    header = { 0.105, 0.118, 0.145, 1 },
    textHover = { 0.91, 0.77, 0.35, 0.16 },
    card = { 1, 1, 1, 0.045 },
    cardHeader = { 0.91, 0.77, 0.35, 0.13 },
    cardBar = { 0.91, 0.77, 0.35, 0.9 },
  },
}

-- The Forever client's panels bring their own colors, the rest is as classic
FRAMES.forever = FRAMES.classic
COLORS.forever = COLORS.classic

local function IsTheme(name)
  return name ~= nil and FRAMES[name] ~= nil
end

-- Takes the theme picked last. It stays for as long as the game runs, so that
-- windows made later look like those made before.
function Theme:Init(saved)
  db = saved
  active = IsTheme(db.theme) and db.theme or self.DEFAULT
end

-- The theme picked, which may still wait for a reload
function Theme:Get()
  return IsTheme(db.theme) and db.theme or self.DEFAULT
end

function Theme:Set(name)
  if IsTheme(name) then
    db.theme = name
  end
end

function Theme:NeedsReload()
  return self:Get() ~= active
end

local function IsModern()
  return active == 'modern'
end

local function IsForever()
  return active == 'forever'
end

-- A frame of the game's, drawn behind the contents of a window. Nil when the
-- client doesn't have the template.
local function CreateArt(frame, template)
  local ok, art = pcall(CreateFrame, 'Frame', nil, frame, template)

  if ok and art ~= nil then
    art:SetFrameLevel(frame:GetFrameLevel())
    return art
  end
end

-- The panel of a window, its title bar above the contents, or the dark border
-- of a menu. False when it can't be drawn.
local function SkinForever(frame, kind)
  local isWindow = kind == 'window' or kind == 'page'
  local art = CreateArt(frame, isWindow and 'DefaultPanelTemplate' or 'DialogBorderDarkTemplate')

  if art == nil then
    return false
  end

  art:SetPoint('TOPLEFT', 0, isWindow and TITLE_BAR or 0)
  art:SetPoint('BOTTOMRIGHT')

  if isWindow then
    local container = art.TitleContainer
    local title = type(container) == 'table' and container.TitleText

    if type(title) == 'table' then
      title:SetText('ItemInfo')
    end

    -- The title bar drags the window too, and stays on the screen
    frame:SetHitRectInsets(0, 0, -TITLE_BAR, 0)
    frame:SetClampRectInsets(0, 0, TITLE_BAR, 0)
  end

  return true
end

-- Keeps a control above the border of a Forever panel
function Theme:Raise(frame, control)
  if IsForever() then
    control:SetFrameLevel(frame:GetFrameLevel() + 520)
  end
end

-- Puts a window's close button in its top right corner. Returns what the
-- buttons of the header line up against.
function Theme:PlaceClose(frame, close)
  if not IsForever() then
    close:SetPoint('TOPRIGHT', -2, -2)
    return close
  end

  close:SetSize(24, 24)
  close:SetPoint('TOPRIGHT', 0, TITLE_BAR)
  self:Raise(frame, close)

  local corner = CreateFrame('Frame', nil, frame)
  corner:SetSize(1, 32)
  corner:SetPoint('TOPRIGHT', -4, -2)
  return corner
end

-- Hides a window's own title where the theme's title bar already says it
function Theme:OwnTitle(title)
  if IsForever() then
    title:Hide()
  end
end

-- Fills a texture with one of the named colors
function Theme:Paint(texture, name)
  texture:SetColorTexture(unpack(COLORS[active][name]))
end

-- A frame that can take a backdrop, where the client asks for a template
function Theme:CreateFrame(name, parent)
  return CreateFrame('Frame', name, parent, _G.BackdropTemplateMixin and 'BackdropTemplate' or nil)
end

local function SetFlat(frame, fill, border)
  if frame.SetBackdrop then
    frame:SetBackdrop(FLAT)
    frame:SetBackdropColor(unpack(fill))
    frame:SetBackdropBorderColor(unpack(border))
  end
end

-- Draws the background and border of a kind of frame
function Theme:Skin(frame, kind)
  if IsForever() and SkinForever(frame, kind) then
    return
  end

  local style = FRAMES[active][kind]

  if frame.SetBackdrop then
    frame:SetBackdrop(style.backdrop)

    if style.color then
      frame:SetBackdropColor(unpack(style.color))
    end

    if style.border then
      frame:SetBackdropBorderColor(unpack(style.border))
    end
  else
    local background = frame:CreateTexture(nil, 'BACKGROUND')
    background:SetAllPoints()
    background:SetColorTexture(0.05, 0.05, 0.05, 0.95)
  end

  if style.header then
    local header = frame:CreateTexture(nil, 'BORDER')
    header:SetPoint('TOPLEFT', 1, -1)
    header:SetPoint('TOPRIGHT', -1, -1)
    header:SetHeight(style.header)
    self:Paint(header, 'header')
  end
end

-- A flat button of the modern theme
local function CreateFlatButton(parent)
  local button = CreateFrame('Button', nil, parent, _G.BackdropTemplateMixin and 'BackdropTemplate' or nil)
  local colors = COLORS.modern
  SetFlat(button, colors.control, colors.controlBorder)

  local hover = button:CreateTexture(nil, 'HIGHLIGHT')
  hover:SetPoint('TOPLEFT', 1, -1)
  hover:SetPoint('BOTTOMRIGHT', -1, 1)
  Theme:Paint(hover, 'controlHover')

  return button
end

function Theme:Button(parent)
  if IsForever() then
    return CreateFrame('Button', nil, parent, 'SharedButtonSmallTemplate')
  end

  if not IsModern() then
    return CreateFrame('Button', nil, parent, 'UIPanelButtonTemplate')
  end

  local button = CreateFlatButton(parent)
  local text = button:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
  text:SetPoint('CENTER')
  button:SetFontString(text)
  button:SetNormalFontObject('GameFontNormalSmall')
  button:SetHighlightFontObject('GameFontHighlightSmall')
  button:SetDisabledFontObject('GameFontDisableSmall')
  return button
end

-- Hides its parent, unless the window gives it something else to do
function Theme:CloseButton(parent)
  if not IsModern() then
    return CreateFrame('Button', nil, parent, 'UIPanelCloseButton')
  end

  local button = CreateFrame('Button', nil, parent)
  button:SetSize(32, 32)

  local cross = button:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
  cross:SetPoint('CENTER')
  cross:SetText('\195\151') -- the multiplication sign

  local hover = button:CreateTexture(nil, 'HIGHLIGHT')
  hover:SetPoint('CENTER')
  hover:SetSize(20, 20)
  self:Paint(hover, 'controlHover')

  button:SetScript('OnClick', function()
    button:GetParent():Hide()
  end)
  return button
end

function Theme:CheckButton(parent)
  if IsForever() then
    return CreateFrame('CheckButton', nil, parent, 'MinimalCheckboxTemplate')
  end

  if not IsModern() then
    return CreateFrame('CheckButton', nil, parent, 'UICheckButtonTemplate')
  end

  local check = CreateFrame('CheckButton', nil, parent)

  local border = check:CreateTexture(nil, 'BACKGROUND')
  border:SetPoint('CENTER')
  border:SetSize(14, 14)
  self:Paint(border, 'controlBorder')

  local box = check:CreateTexture(nil, 'BORDER')
  box:SetPoint('CENTER')
  box:SetSize(12, 12)
  self:Paint(box, 'control')

  local mark = check:CreateTexture(nil, 'ARTWORK')
  mark:SetPoint('CENTER')
  mark:SetSize(8, 8)
  self:Paint(mark, 'accent')
  check:SetCheckedTexture(mark)

  local hover = check:CreateTexture(nil, 'HIGHLIGHT')
  hover:SetPoint('CENTER')
  hover:SetSize(14, 14)
  self:Paint(hover, 'controlHover')

  return check
end

function Theme:EditBox(parent)
  if not IsModern() then
    return CreateFrame('EditBox', nil, parent, 'InputBoxTemplate')
  end

  local box = CreateFrame('EditBox', nil, parent, _G.BackdropTemplateMixin and 'BackdropTemplate' or nil)
  SetFlat(box, COLORS.modern.control, COLORS.modern.controlBorder)
  box:SetFontObject('ChatFontNormal')
  box:SetTextInsets(4, 4, 0, 0)
  return box
end

-- The glow of a text row under the mouse
function Theme:Highlight(button)
  if not IsModern() then
    button:SetHighlightTexture(HIGHLIGHT, 'ADD')
    return
  end

  local hover = button:CreateTexture(nil, 'HIGHLIGHT')
  hover:SetAllPoints()
  self:Paint(hover, 'textHover')
end
