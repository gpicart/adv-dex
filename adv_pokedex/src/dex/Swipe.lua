-- The cover sliding off to the left, the entry under it; and back.  Both
-- sides are pictures taken once, so the slide costs the same on any page.
local Swipe = {}

Swipe.SECONDS = 0.4
local WIDTH, HEIGHT, LAG = 240, 160, 48

local function picture(draw)
  local G = love.graphics
  local canvas = G.newCanvas(WIDTH, HEIGHT)
  canvas:setFilter("nearest", "nearest")
  G.push("all")
  G.reset()
  G.setCanvas(canvas)
  G.clear(0, 0, 0, 1)
  draw()
  G.pop()
  return canvas
end

-- How far the cover is, 0 closed to 1 open, `time` (0 to 1) into it.
function Swipe.ease(time) return 1 - (1 - math.min(1, math.max(0, time))) ^ 3 end

-- `opening`: whether the cover leaves or comes back.
function Swipe.new(drawCover, drawEntry, opening)
  return { drawCover = drawCover, drawEntry = drawEntry, opening = opening, time = 0 }
end

-- Whether it is over.
function Swipe.update(swipe, dt)
  swipe.time = swipe.time + dt / Swipe.SECONDS
  return swipe.time >= 1
end

local function shade(alpha, x, w)
  love.graphics.setColor(0, 0, 0, alpha)
  love.graphics.rectangle("fill", x, 0, w, HEIGHT)
end

-- Only what is inside the 240x160 screen is drawn.
function Swipe.draw(swipe)
  local G = love.graphics
  swipe.cover = swipe.cover or picture(swipe.drawCover)
  swipe.entry = swipe.entry or picture(swipe.drawEntry)
  local open = Swipe.ease(swipe.opening and swipe.time or 1 - swipe.time)
  local gone, lag = math.floor(WIDTH * open + 0.5), math.floor(LAG * (1 - open) + 0.5)
  local edge = WIDTH - gone
  shade(1, 0, WIDTH)
  G.setColor(1, 1, 1, 1)
  G.draw(swipe.entry, G.newQuad(0, 0, WIDTH - lag, HEIGHT, WIDTH, HEIGHT), lag, 0)
  shade(0.45 * (1 - open), 0, WIDTH)
  for i = 0, math.min(11, gone - 1) do shade(0.4 * (1 - i / 12), edge + i, 1) end
  if edge > 0 then
    G.setColor(1, 1, 1, 1)
    G.draw(swipe.cover, G.newQuad(gone, 0, edge, HEIGHT, WIDTH, HEIGHT), 0, 0)
  end
  G.setColor(1, 1, 1, 1)
end

return Swipe
