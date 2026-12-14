local _, ns = ...

-- The text size and window size the player picked. The windows are laid out
-- in fixed rows, so larger text scales a whole window, its rows and buttons
-- along with the text.

local Window = {}
ns.Window = Window

-- In percent
Window.MIN_TEXT_SIZE, Window.MAX_TEXT_SIZE, Window.TEXT_SIZE_STEP = 100, 150, 10

-- The windows open so far, each with what to do once its scale changes
local frames = {}
local db = {}

function Window:Init(saved)
  db = saved

  for frame, onScale in pairs(frames) do
    self:_Apply(frame, onScale)
  end
end

function Window:GetTextSize()
  return db.textSize or self.MIN_TEXT_SIZE
end

function Window:GetScale()
  return self:GetTextSize() / 100
end

function Window:SetTextSize(size)
  size = math.max(self.MIN_TEXT_SIZE, math.min(size, self.MAX_TEXT_SIZE))

  if size == self:GetTextSize() then
    return
  end

  db.textSize = size

  for frame, onScale in pairs(frames) do
    self:_Apply(frame, onScale)
  end
end

-- Scales a window now and whenever the text size changes
function Window:Register(frame, onScale)
  frames[frame] = onScale or false
  self:_Apply(frame, onScale)
end

-- Scales a window around its center, so that it grows where it is
function Window:_Apply(frame, onScale)
  local x, y = frame:GetCenter()
  local old, scale = frame:GetScale(), self:GetScale()

  if old ~= nil and old ~= scale then
    frame:SetScale(scale)

    if x ~= nil then
      frame:ClearAllPoints()
      frame:SetPoint('CENTER', UIParent, 'BOTTOMLEFT', x * old / scale, y * old / scale)
    end
  end

  if onScale then
    onScale()
  end
end

-- The size of the screen in the units of a scaled window
function Window:GetScreenSize()
  local scale = self:GetScale()
  return (UIParent:GetWidth() or 1024) / scale, (UIParent:GetHeight() or 768) / scale
end

-- Returns the saved size of the main window, or nil
function Window:GetSavedSize()
  return db.windowWidth, db.windowHeight
end

function Window:SaveSize(width, height)
  db.windowWidth, db.windowHeight = math.floor(width + 0.5), math.floor(height + 0.5)
end
