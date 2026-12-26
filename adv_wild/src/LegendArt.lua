-- How a legendary looks on the map: its party icon, two frames, because the
-- cartridges have no map sprite for most of them.
local LegendArt = {}

-- Objects take a picture by number; past the games' own, a species' number
-- plus this is its icon, up to LAST: the pictures of a region that another mod
-- adds are after it (Johto's people in A Tale Across the Sea, from 30000).
LegendArt.FIRST, LegendArt.LAST = 20000, 29999

local FRAMES_PER_SECOND = 4

function LegendArt.graphicsId(species) return LegendArt.FIRST + species end

local function speciesOf(graphicsId)
  graphicsId = tonumber(graphicsId)
  if not graphicsId or graphicsId <= LegendArt.FIRST or graphicsId > LegendArt.LAST then return nil end
  return graphicsId - LegendArt.FIRST
end

-- The icon as the engine's map sprites are: always "frame 0", which is one
-- or the other of the icon's by the clock.
local function spriteFrom(icon, clock)
  local quads = setmetatable({}, { __index = function(_, frame)
    if frame ~= 0 then return nil end
    return icon.quads[math.floor(clock() * FRAMES_PER_SECOND) % icon.frames]
  end })
  return { image = icon.image, quads = quads, width = icon.w, height = icon.h, frameCount = 1, inanimate = true }
end

-- The engine turns a number past the games' own into a plain person's.
local function keepNumber(Space)
  local resolve = Space.resolveObjectGraphicsId
  function Space.resolveObjectGraphicsId(object, ...)
    local graphicsId = object and object.graphicsId
    if speciesOf(graphicsId) then return graphicsId end
    return resolve(object, ...)
  end
end

-- `engine`: its modules OwSprites, Pokemon and Space.  `clock()` in seconds.
function LegendArt.install(engine, clock)
  keepNumber(engine.Space)
  local OwSprites, made = engine.OwSprites, {}
  local get, prefetch, peek = OwSprites.get, OwSprites.prefetch, OwSprites.peekDraw
  function OwSprites.get(graphicsId)
    local species = speciesOf(graphicsId)
    if not species then return get(graphicsId) end
    local icon = engine.Pokemon.icon(species)
    if not icon then return nil end
    if not made[species] or made[species].image ~= icon.image then made[species] = spriteFrom(icon, clock) end
    return made[species]
  end
  function OwSprites.prefetch(graphicsId, ...)
    if not speciesOf(graphicsId) then return prefetch(graphicsId, ...) end
  end
  function OwSprites.peekDraw(graphicsId)
    if speciesOf(graphicsId) then return OwSprites.get(graphicsId) end
    return peek(graphicsId)
  end
end

return LegendArt
