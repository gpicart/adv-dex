-- Floor arrows (the Rocket Hideout, the gym in Mossdeep), for the engine's
-- path finder, which knows the other moving floors only.
local Spinners = {}
local DELTA = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

local function upvalue(fn, wanted)
  for i = 1, 60 do
    local name, value = debug.getupvalue(fn, i)
    if not name then break end
    if name == wanted then return i, value end
  end
  error("the engine's path finder has no " .. wanted .. " any more", 0)
end

local function arrow(Collision, behavior)
  for dir, is in pairs({ up = Collision.isSpinUp, down = Collision.isSpinDown,
    left = Collision.isSpinLeft, right = Collision.isSpinRight }) do
    if is(behavior) then return dir end
  end
end

-- Where someone who steps on x, y ends: on from arrow to arrow, until a
-- stop or something in the way.
function Spinners.slide(x, y, turn, stops, free)
  local dir
  for _ = 1, 200 do
    dir = turn(x, y) or dir
    if not dir or stops(x, y) then break end
    local tx, ty = x + DELTA[dir][1], y + DELTA[dir][2]
    if not free(x, y, tx, ty, dir) then break end
    x, y = tx, ty
  end
  return x, y
end

-- The gym in Mossdeep has arrows of another kind, called slides.
function Spinners.installSlides(S)
  local _, slideEnd = upvalue(S.path, "slideEnd")
  local _, ways = upvalue(slideEnd, "SLIDE_DIR")
  ways.SlideNorth, ways.SlideSouth, ways.SlideWest, ways.SlideEast = "up", "down", "left", "right"
end

function Spinners.install(S)
  local Collision = require("src.core.game3.collision")
  local index, original = upvalue(S.path, "slideEnd")
  local _, passable = upvalue(S.path, "passable")
  local function turn(x, y) return arrow(Collision, Collision.behavior(x, y)) end
  local function stops(x, y) return Collision.isStopSpinning(Collision.behavior(x, y)) end
  debug.setupvalue(S.path, index, function(game, x, y, dir, elevation)
    if not turn(x, y) then return original(game, x, y, dir, elevation) end
    return Spinners.slide(x, y, turn, stops, function(...)
      local fx, fy, tx, ty, way = ...
      return passable(game, fx, fy, tx, ty, way, elevation)
    end)
  end)
end

return Spinners
