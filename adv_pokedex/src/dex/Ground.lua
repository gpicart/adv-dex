-- Pokemon standing on their shadows.  The game's pictures leave from none to
-- twenty empty rows under the feet, so each one is measured and put down on
-- the floor.  The ones the game keeps in the air in battle hang over it as
-- high as there, with a smaller shadow, and the ones in the ground have none.
local Ground = {}

-- A picture's side, and the row of it where the floor is.
local SIZE, FLOOR = 64, 60
-- Half the shadow of one never measured, and the least and most of any.
local USUAL, LEAST, MOST = 26, 9, 28
-- Diglett and Dugtrio come out of the earth.
Ground.BURIED = { [50] = true, [51] = true }

-- What is drawn of a picture: { left, right, top, bottom, middle }, the last
-- its centre of weight, or nil when it is empty.  `drawn(x, y)` from 0.
function Ground.measure(drawn)
  local seen, sum, count = { left = SIZE, right = 0, top = SIZE, bottom = 0 }, 0, 0
  for y = 0, SIZE - 1 do
    for x = 0, SIZE - 1 do
      if drawn(x, y) then
        seen.left, seen.right = math.min(seen.left, x), math.max(seen.right, x + 1)
        seen.top, seen.bottom = math.min(seen.top, y), y + 1
        sum, count = sum + x + 0.5, count + 1
      end
    end
  end
  if count == 0 then return nil end
  seen.middle = sum / count
  return seen
end

local function clamp(value, least, most) return math.max(least, math.min(value, most)) end

-- How far down a picture goes, never past its own first row, and its shadow:
-- { down, x, w, h }, `w` and `h` half its sides.  `lift`: rows in the air.
function Ground.place(seen, lift)
  if not seen then return { down = 0, x = SIZE / 2, w = USUAL, h = 4 } end
  local w = clamp((seen.right - seen.left) * (lift > 0 and 0.36 or 0.46), LEAST, MOST)
  return { down = math.max(FLOOR - lift - seen.bottom, -seen.top), w = w, h = clamp(w * 0.18, 2.5, 4),
    x = clamp(seen.middle, w - 1, SIZE + 1 - w) }
end

local function pixels(ui, species)
  local G = love.graphics
  local canvas = G.newCanvas(SIZE, SIZE)
  G.push("all")
  G.reset()
  G.setCanvas(canvas)
  G.clear(0, 0, 0, 0)
  ui.picture(species, 0, 0)
  G.pop()
  return canvas:newImageData()
end

-- Gives the brush `ground(species)`, the place above, and
-- `stand(species, x, y, look)`, the picture at x, y on its shadow.  `look`:
--   shade, alpha     the shadow's colour, none without `shade`;
--   unseen, light    as the brush's `picture` takes them;
--   away             only the shadow.
-- `lifts()`: rows in the air by species.
function Ground.install(ui, lifts)
  local places = {}
  function ui.ground(species)
    if places[species] then return places[species] end
    local data = pixels(ui, species)
    local seen = Ground.measure(function(x, y) return select(4, data:getPixel(x, y)) > 0.5 end)
    local place = Ground.place(seen, lifts()[species] or 0)
    if seen then places[species] = place end
    return place
  end
  function ui.stand(species, x, y, look)
    local place, rgb = ui.ground(species), look.shade
    if rgb and not Ground.BURIED[species] then
      love.graphics.setColor(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, look.alpha or 1)
      love.graphics.ellipse("fill", x + place.x, y + FLOOR, place.w, place.h)
    end
    if not look.away then ui.picture(species, x, y + place.down, look.unseen, look.light) end
  end
end

return Ground
