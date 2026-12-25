-- The debug menu's look: its colours, a text cut to a width, the picked
-- row's highlight and the drawing of a draw list.
--
-- A draw list holds { rect = colour, x, y, w, h }, { small = text, x, y,
-- colour } (the small font) and { glyph = rows, x, y, colour } (pixel rows,
-- '#' ink).  Pure but for Look.draw.
local MODULE = ...
local SmallFont = require(MODULE:gsub("Look$", "SmallFont"))

local Look = {}

Look.W, Look.H = 240, 160

Look.COL = {
  paper = { 248, 248, 248 }, white = { 248, 248, 248 }, ink = { 24, 24, 32 },
  grey = { 120, 128, 144 }, rule = { 200, 208, 220 }, panel = { 236, 240, 246 },
  picked = { 255, 232, 160 }, bar = { 32, 36, 56 }, gold = { 232, 176, 48 },
  green = { 40, 152, 96 }, red = { 208, 56, 48 },
}
local COL = Look.COL

Look.CURSOR = { "#...", "##..", "###.", "####", "###.", "##..", "#..." }
Look.DOWN = { "#######", ".#####.", "..###..", "...#..." }
Look.PIP = { "..###..", ".#####.", "#######", "#######", "#######", ".#####.", "..###.." }
Look.PIP_OFF = { "..###..", ".#...#.", "#.....#", "#.....#", "#.....#", ".#...#.", "..###.." }
Look.PIP_STEP = 9
Look.UP = { "...#...", "..###..", ".#####.", "#######" }

-- `text` cut to `max` pixels of the small font, with ".." at its end when
-- it is cut.
function Look.fit(text, max)
  text = tostring(text or "")
  if SmallFont.width(text) <= max then return text end
  local out = {}
  for c in SmallFont.chars(text) do
    out[#out + 1] = c
    if SmallFont.width(table.concat(out) .. "..") > max then
      out[#out] = nil
      break
    end
  end
  return (table.concat(out):gsub("%s+$", "")) .. ".."
end

function Look.rect(out, colour, x, y, w, h)
  out[#out + 1] = { rect = COL[colour], x = x, y = y, w = w, h = h }
end

function Look.text(out, text, x, y, colour)
  out[#out + 1] = { small = text, x = x, y = y, colour = COL[colour] }
end

-- Text that ends at `right`.
function Look.textRight(out, text, right, y, colour)
  Look.text(out, text, right - SmallFont.width(text), y, colour)
end

function Look.glyph(out, rows, x, y)
  out[#out + 1] = { glyph = rows, x = x, y = y, colour = COL.ink }
end

-- A mark for each of `marks`, gold when it is true, in a row that ends at
-- `right`.
function Look.pips(out, marks, right, y)
  local x = right - #marks * Look.PIP_STEP + Look.PIP_STEP - #Look.PIP[1]
  for i, on in ipairs(marks) do
    out[#out + 1] = { glyph = on and Look.PIP or Look.PIP_OFF, x = x + (i - 1) * Look.PIP_STEP, y = y - 1,
      colour = COL[on and "gold" or "grey"] }
  end
end

-- The picked row: the highlight across the screen and the cursor.
function Look.hot(out, y, h)
  Look.rect(out, "picked", 0, y, Look.W, h)
  Look.glyph(out, Look.CURSOR, 1, y + math.floor((h - 7) / 2))
end

local function setColour(G, c) G.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1) end

local function drawGlyph(G, d)
  setColour(G, d.colour)
  for r, line in ipairs(d.glyph) do
    for q = 1, #line do
      if line:sub(q, q) == "#" then G.rectangle("fill", d.x + q - 1, d.y + r - 1, 1, 1) end
    end
  end
end

-- Draws a list with `G` (love.graphics by default).
function Look.draw(list, G)
  G = G or love.graphics
  for _, d in ipairs(list) do
    if d.rect then
      setColour(G, d.rect)
      G.rectangle("fill", d.x, d.y, d.w, d.h)
    elseif d.small then
      SmallFont.print(d.small, d.x, d.y, d.colour)
    else
      drawGlyph(G, d)
    end
  end
  G.setColor(1, 1, 1, 1)
end

return Look
