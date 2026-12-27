-- Where the DexNav's cursor is: the area's Pokemon in lines of eight, a new
-- line for each way, and the four lines on screen.  Pure Lua.
local Cursor = {}
Cursor.__index = Cursor

Cursor.PER_LINE, Cursor.ON_SCREEN = 8, 4

-- `ways` as Ways.of gives them.  Each line is { way, first, cells }, where
-- `first` says it opens its way.
function Cursor.new(ways)
  local self = setmetatable({ lines = {}, line = 1, col = 1, top = 0 }, Cursor)
  for _, way in ipairs(ways) do
    for i, row in ipairs(way.rows) do
      if (i - 1) % Cursor.PER_LINE == 0 then
        self.lines[#self.lines + 1] = { way = way, first = i == 1, cells = {} }
      end
      local cells = self.lines[#self.lines].cells
      cells[#cells + 1] = row
    end
  end
  return self
end

-- Keeps the cursor's line among those on screen.
local function scroll(self)
  self.top = math.max(self.line - Cursor.ON_SCREEN, math.min(self.top, self.line - 1))
end

-- Goes to `species` by the way of that key, if it is there.
function Cursor:seek(key, species)
  for n, line in ipairs(self.lines) do
    for col, row in ipairs(line.cells) do
      if line.way.key == key and row.species == species then self.line, self.col = n, col end
    end
  end
  scroll(self)
end

-- The way and the row under the cursor; nil on a map without wild Pokemon.
function Cursor:at()
  local line = self.lines[self.line]
  if line then return line.way, line.cells[self.col] end
end

local function wrap(i, count) return (i - 1) % count + 1 end

-- One Pokemon left (-1) or right (1), through every line and around.
function Cursor:sideways(step)
  if #self.lines == 0 then return end
  self.col = self.col + step
  if self.col < 1 or self.col > #self.lines[self.line].cells then
    self.line = wrap(self.line + step, #self.lines)
    self.col = step > 0 and 1 or #self.lines[self.line].cells
  end
  scroll(self)
end

-- One line up (-1) or down (1), and around.
function Cursor:vertical(step)
  if #self.lines == 0 then return end
  self.line = wrap(self.line + step, #self.lines)
  self.col = math.min(self.col, #self.lines[self.line].cells)
  scroll(self)
end

-- Whether there are lines above and below the ones on screen.
function Cursor:more()
  return self.top > 0, self.top + Cursor.ON_SCREEN < #self.lines
end

return Cursor
