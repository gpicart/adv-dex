-- The steps for Ruby and Sapphire, and those only Hoenn has.
local EnginePart = require("tools.story.engine_part")
local S = require("tools.story.hoenn.helper")
local Steps = require("tools.story.steps").of(S, S.TRANSLATE.prefix .. "_")

-- A helper of the engine's own story tests, such as a gym's puzzle.
function Steps.engine(number, stop, name)
  return EnginePart.tool(("tests/drivers/em_story_seg%d.lua"):format(number), stop, name, S.TRANSLATE)
end

-- By FLY, from the party menu and the region map.
function Steps.fly(game, town)
  local fly = Steps.engine(3, "magma_hideout", "fly")
  Steps.must(fly(game, town, Steps.map(town)), "fly to " .. town)
end

-- Down near x, y of the sea floor, to the map `under`.
function Steps.dive(game, x, y, under)
  local diveNear = Steps.engine(3, "seafloor_cavern", "diveNear")
  Steps.must(diveNear(game, x, y, Steps.map(under)), "dive to " .. under)
end

-- Up again, wherever the way is clear.
function Steps.surface(game, map)
  local Dive, Collision = require("src.core.game3.dive"), require("src.core.game3.collision")
  local emerge = Steps.engine(3, "seafloor_cavern", "emerge")
  S.goTo(game, function(x, y) return not Dive.isUnableToEmerge(Collision.behavior(x, y)) end,
    { tries = 20, settle = { limit = Steps.PATIENCE } })
  emerge(game)
  Steps.settle(game)
  Steps.must(S.mapNow() == Steps.map(map), "come up in " .. map)
end

-- Through a cave, its rocks and its boulders, to a room of it.
function Steps.seek(game, room, cave)
  local seek = Steps.engine(3, "seafloor_cavern", "seek")
  Steps.must(seek(game, Steps.map(room), Steps.map(cave), { tries = 60 }), "find the way to " .. room)
end

local function beside(x0, y0)
  return function(x, y) return math.abs(x - x0) + math.abs(y - y0) == 1 end
end

-- The switch pressed the fewest times of those within reach.
local function nextSwitch(game, switches, pressed)
  local best
  for i, cell in ipairs(switches) do
    if (not best or pressed[i] < pressed[best]) and S.path(game, beside(cell[1], cell[2]), {}) then best = i end
  end
  return best
end

-- Presses a gym's switches until there is a way to the person `id`.
function Steps.switches(game, switches, id)
  local leader, pressed = S.object(id), {}
  for i in ipairs(switches) do pressed[i] = 0 end
  for _ = 1, 16 do
    if S.path(game, beside(leader.cellX, leader.cellY), {}) then return end
    local i = Steps.must(nextSwitch(game, switches, pressed), "reach a switch")
    pressed[i] = pressed[i] + 1
    Steps.press(game, unpack(switches[i]))
  end
  Steps.must(false, "open the way with the switches")
end

return Steps
